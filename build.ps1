# 同济高数第七版：从上/下册的独立入口生成普通书或做题本。
[CmdletBinding()]
param(
    [Alias('Volume')][ValidateSet('upper','lower','all')][string] $Book = 'all',
    [ValidateSet('book','workbook')][string] $Mode = 'book',
    [switch] $CheckOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Book = $Book.ToLowerInvariant()
$Mode = $Mode.ToLowerInvariant()
$Root = (Resolve-Path -LiteralPath $PSScriptRoot).ProviderPath
$Volumes = if ($Book -eq 'all') { @('upper','lower') } else { @($Book) }
$Names = @{
    book = @{upper='同济大学《高等数学》（第7版）上册.pdf';lower='同济大学《高等数学》（第7版）下册.pdf'}
    workbook = @{upper='[做题本] 同济大学《高等数学》（第7版）上册.pdf';lower='[做题本] 同济大学《高等数学》（第7版）下册.pdf'}
}
$Entry = if ($Mode -eq 'book') { 'main.tex' } else { 'workbook.tex' }
function Full-Path([string] $Base, [string] $Child) {
    [IO.Path]::GetFullPath((Join-Path $Base $Child))
}
function Assert-PlainPath([string] $Path) {
    $P = [IO.Path]::GetFullPath($Path)
    while ($P) {
        if (Test-Path -LiteralPath $P) {
            $Obj = Get-Item -LiteralPath $P -Force
            if ($Obj.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "不使用重解析点：$P" }
        }
        $Parent = Split-Path -Parent $P
        if (-not $Parent -or $Parent -eq $P) { break }
        $P = $Parent
    }
}
function Assert-Under([string] $Base,[string] $Candidate) {
    $Prefix = [IO.Path]::GetFullPath($Base).TrimEnd([char[]]@('\','/')) + [IO.Path]::DirectorySeparatorChar
    if (-not $Candidate.StartsWith($Prefix,[StringComparison]::OrdinalIgnoreCase)) { throw "路径超出应有范围：$Candidate" }
    Assert-PlainPath $Candidate
}
$Native = if ($Mode -eq 'book') {
    (Get-Command latexmk -CommandType Application | Select-Object -First 1).Source
} else {
    (Get-Command xelatex -CommandType Application | Select-Object -First 1).Source
}
$null = Get-Command xelatex -CommandType Application
foreach ($V in $Volumes) {
    $Source = Full-Path (Full-Path $Root $V) $Entry
    Assert-Under $Root $Source
    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) { throw "缺少 $V/$Entry；未开始编译。" }
    $Folder = Full-Path (Full-Path $Root $V) $(if ($Mode -eq 'book') { 'pages' } else { 'questions' })
    Assert-Under $Root $Folder
    if (-not (Test-Path -LiteralPath $Folder -PathType Container)) { throw "缺少 $Folder；未开始编译。" }
}
$Theme = Full-Path $Root 'shared/classical.sty'
if (-not (Test-Path -LiteralPath $Theme -PathType Leaf)) { throw '缺少共享普通样式。' }
if ($Mode -eq 'workbook' -and -not (Test-Path -LiteralPath (Full-Path $Root 'shared/tongji-workbook.sty') -PathType Leaf)) { throw '缺少共享做题本样式。' }
$TempParent = Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())
$Tag = ('{0}-{1}-{2}' -f (Get-Date -Format 'yyyyMMdd-HHmmss'),$PID,[guid]::NewGuid().ToString('N').Substring(0,8))
$Workspace = Full-Path $TempParent.ProviderPath ("Tongji-7e-$Mode-$Tag")
Assert-Under $TempParent.ProviderPath $Workspace
if (Test-Path -LiteralPath $Workspace) { throw '临时输出重名。' }
[void][IO.Directory]::CreateDirectory($Workspace)
$EnvBefore = [Environment]::GetEnvironmentVariable('TEXINPUTS','Process')
$Verified = @{}
try {
    [Environment]::SetEnvironmentVariable('TEXINPUTS',$null,'Process')
    foreach ($V in $Volumes) {
        $Out = Full-Path $Workspace $V
        Assert-Under $Workspace $Out
        [void][IO.Directory]::CreateDirectory($Out)
        Push-Location -LiteralPath (Full-Path $Root $V)
        try {
            if ($Mode -eq 'book') {
                & $Native '-xelatex' '-latexoption=-no-shell-escape' '-interaction=nonstopmode' '-file-line-error' '-halt-on-error' "-outdir=$Out" $Entry *> (Full-Path $Out 'compile.log')
                if ($LASTEXITCODE -ne 0) { throw "$V 普通版未编过；日志：$Out。未发布。" }
            } else {
                foreach ($Pass in 1..3) {
                    & $Native '-no-shell-escape' '-halt-on-error' '-interaction=nonstopmode' '-file-line-error' '-recorder' '-jobname=main' "-output-directory=$Out" $Entry *> (Full-Path $Out "pass-$Pass.log")
                    if ($LASTEXITCODE -ne 0) { throw "$V 做题本第 $Pass 遍未编过；日志：$Out。未发布。" }
                }
            }
        } finally { Pop-Location }
        $Pdf = Full-Path $Out 'main.pdf'
        $Fls = Full-Path $Out 'main.fls'
        if (-not (Test-Path -LiteralPath $Pdf -PathType Leaf) -or (Get-Item -LiteralPath $Pdf).Length -lt 1024) { throw "未生成 $V PDF：$Out" }
        $InputLines = @(Get-Content -LiteralPath $Fls -Encoding UTF8 | Where-Object { $_ -like 'INPUT *' } | ForEach-Object { $_.Substring(6).Replace('\','/') })
        if ($InputLines -match '(?i)(?:general-book|gmathbook)') { throw "发现非原生模板依赖：$V" }
        if ($Mode -eq 'workbook') {
            if ($InputLines -match '(?i)(?:^|/)(?:back/|pages/pages-)' -or -not ($InputLines -match '(?i)(?:^|/)questions/[^/]+\.tex$')) {
                throw "做题本读到了普通正文或书后内容，或缺少题干源：$V"
            }
        } else {
            if (-not ($InputLines -match '(?i)(?:^|/)back/answers/exercise-answers\.tex$')) { throw "普通合订版缺少答案入口：$V" }
        }
        $TypedLog = Full-Path $Out 'main.log'
        if (Select-String -LiteralPath $TypedLog -Pattern '^Missing character:' -Quiet) { throw "检测到 $V 缺字体字形：$Out" }
        $Verified[$V] = $Pdf
    }
    if ($CheckOnly) {
        foreach ($V in $Volumes) { Write-Output $Verified[$V] }
        return
    }
    $Builds = Full-Path $Root '编译输出'
    $ModeDir = Full-Path $Builds $Mode
    $Ready = Full-Path $ModeDir $Tag
    $Pending = Full-Path $ModeDir ('.pending-'+$Tag)
    foreach ($P in @($Builds,$ModeDir,$Ready,$Pending)) { Assert-Under $Root $P }
    if ((Test-Path -LiteralPath $Ready) -or (Test-Path -LiteralPath $Pending)) { throw '输出批次重名。' }
    [void][IO.Directory]::CreateDirectory($Pending)
    $Rows = foreach ($V in $Volumes) {
        $Name = $Names[$Mode][$V]
        $Target = Full-Path $Pending $Name
        Assert-Under $Pending $Target
        [IO.File]::Copy($Verified[$V],$Target,$false)
        $Digest = (Get-FileHash -LiteralPath $Target -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($Digest -ne (Get-FileHash -LiteralPath $Verified[$V] -Algorithm SHA256).Hash.ToLowerInvariant()) { throw "输出校验失败：$Target" }
        "$Digest  $Name"
    }
    [IO.File]::WriteAllLines((Full-Path $Pending 'PDF-SHA256.txt'),[string[]]@($Rows),[Text.UTF8Encoding]::new($false))
    Assert-Under $Root $Ready
    Assert-Under $Root $Pending
    # 两卷都成功后再原子发布同一批次，绝不覆盖 dist 的固定成品。
    [IO.Directory]::Move($Pending,$Ready)
    foreach ($V in $Volumes) { Write-Output (Full-Path $Ready $Names[$Mode][$V]) }
} finally {
    [Environment]::SetEnvironmentVariable('TEXINPUTS',$EnvBefore,'Process')
}
