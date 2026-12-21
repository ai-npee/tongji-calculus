# 同济数学教材：普通书和做题本，只有已验收目标加入批量编译。
[CmdletBinding()]
param(
    [Alias('Volume')][ValidateSet('upper','lower','linear-algebra','all')][string] $Book = 'all',
    [ValidateSet('book','workbook')][string] $Mode = 'book',
    [switch] $CheckOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Book = $Book.ToLowerInvariant()
$Mode = $Mode.ToLowerInvariant()
$Root = (Resolve-Path -LiteralPath $PSScriptRoot).ProviderPath
# Register a target only after its actual editable source and compiled PDF pass review.
# A work-in-progress driver cannot activate a final build.
$Enabled = @{
    book = @('upper','lower','linear-algebra')
    workbook = @('upper','lower','linear-algebra')
}
if ($Book -ne 'all' -and $Enabled[$Mode] -notcontains $Book) {
    throw "当前未验收或未提供该编译目标：$Mode / $Book。不编译占位卷。"
}
$Volumes = if ($Book -eq 'all') { @($Enabled[$Mode]) } else { @($Book) }
$Names = @{
    book = @{upper='同济大学《高等数学》（第7版）上册.pdf';lower='同济大学《高等数学》（第7版）下册.pdf';'linear-algebra'='同济大学《工程数学·线性代数》（第6版）.pdf'}
    workbook = @{upper='[做题本] 同济大学《高等数学》（第7版）上册.pdf';lower='[做题本] 同济大学《高等数学》（第7版）下册.pdf';'linear-algebra'='[做题本] 同济大学《工程数学·线性代数》（第6版）.pdf'}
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
    $Folder = Full-Path (Full-Path $Root $V) $(if ($Mode -eq 'book') { 'pages' } elseif ($V -eq 'linear-algebra') { 'workbook/questions' } else { 'questions' })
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
        $UseLinearCMEX = ($V -eq 'linear-algebra')
        $BeforeCMEX = [Environment]::GetEnvironmentVariable('TEXFONTMAPS','Process')
        $WorkbookTEXINPUTS = ($V -eq 'linear-algebra' -and $Mode -eq 'workbook')
        $PriorWorkbookTEXINPUTS = [Environment]::GetEnvironmentVariable('TEXINPUTS','Process')
        Push-Location -LiteralPath (Full-Path $Root $V)
        try {
            if ($WorkbookTEXINPUTS) {
                # Load the workbook-local packages by basename without enabling external source paths.
                $WorkbookSearch = (@('.', '../shared', './front', './workbook', '') -join [IO.Path]::PathSeparator)
                [Environment]::SetEnvironmentVariable('TEXINPUTS',$WorkbookSearch,'Process')
            }
            if ($UseLinearCMEX) {
                $CMEXHelper = Full-Path $Root 'linear-algebra/tools/math-unicode.ps1'
                Assert-Under $Root $CMEXHelper
                if (-not (Test-Path -LiteralPath $CMEXHelper -PathType Leaf)) { throw '缺少线代可检索数学符号的本地映射工具。' }
                . $CMEXHelper
                $UnicodeMap = New-TongjiLinearCMEXUnicodeMap -OutputDirectory $Out
                Assert-Under $Out $UnicodeMap
                $ScopedCMEX = Get-TongjiLinearCMEXSearchPath -MapFile $UnicodeMap -Previous $BeforeCMEX
                [Environment]::SetEnvironmentVariable('TEXFONTMAPS',$ScopedCMEX,'Process')
            }
            if ($Mode -eq 'book') {
                & $Native '-xelatex' '-latexoption=-no-shell-escape' '-interaction=nonstopmode' '-file-line-error' '-halt-on-error' "-outdir=$Out" $Entry *> (Full-Path $Out 'compile.log')
                if ($LASTEXITCODE -ne 0) { throw "$V 普通版未编过；日志：$Out。未发布。" }
            } else {
                foreach ($Pass in 1..3) {
                    & $Native '-no-shell-escape' '-halt-on-error' '-interaction=nonstopmode' '-file-line-error' '-recorder' '-jobname=main' "-output-directory=$Out" $Entry *> (Full-Path $Out "pass-$Pass.log")
                    if ($LASTEXITCODE -ne 0) { throw "$V 做题本第 $Pass 遍未编过；日志：$Out。未发布。" }
                }
            }
        } finally {
            if ($UseLinearCMEX) {
                if ($null -eq $BeforeCMEX) {
                    # PowerShell on .NET 9+ otherwise coerces null to a distinct empty variable.
                    [Environment]::SetEnvironmentVariable('TEXFONTMAPS',[NullString]::Value,'Process')
                } else {
                    [Environment]::SetEnvironmentVariable('TEXFONTMAPS',$BeforeCMEX,'Process')
                }
            }
            if ($WorkbookTEXINPUTS) {
                if ($null -eq $PriorWorkbookTEXINPUTS) {
                    [Environment]::SetEnvironmentVariable('TEXINPUTS',[NullString]::Value,'Process')
                } else {
                    [Environment]::SetEnvironmentVariable('TEXINPUTS',$PriorWorkbookTEXINPUTS,'Process')
                }
            }
            Pop-Location
        }
        $Pdf = Full-Path $Out 'main.pdf'
        $Fls = Full-Path $Out 'main.fls'
        if (-not (Test-Path -LiteralPath $Pdf -PathType Leaf) -or (Get-Item -LiteralPath $Pdf).Length -lt 1024) { throw "未生成 $V PDF：$Out" }
        $InputLines = @(Get-Content -LiteralPath $Fls -Encoding UTF8 | Where-Object { $_ -like 'INPUT *' } | ForEach-Object { $_.Substring(6).Replace('\','/') })
        if ($InputLines -match '(?i)(?:general-book|gmathbook)') { throw "发现非原生模板依赖：$V" }
        $VRoot = Full-Path $Root $V
        $LoadedTheme = @($InputLines | Where-Object { $_ -match '(?i)(?:^|/)shared/classical\.sty$' } | ForEach-Object {
            if ([IO.Path]::IsPathRooted($_)) { [IO.Path]::GetFullPath($_) } else { Full-Path $VRoot $_ }
        })
        if ($LoadedTheme -notcontains $Theme) { throw "未实际读取本项目共有样式：$V" }
        if ($V -eq 'linear-algebra' -and $Mode -eq 'book') {
            $LinearStyle = Full-Path $VRoot 'tongji-linear-algebra.sty'
            $LoadedLinearStyle = @($InputLines | Where-Object { $_ -match '(?i)(?:^|/)tongji-linear-algebra\.sty$' } | ForEach-Object {
                if ([IO.Path]::IsPathRooted($_)) { [IO.Path]::GetFullPath($_) } else { Full-Path $VRoot $_ }
            })
            if ($LoadedLinearStyle -notcontains $LinearStyle) { throw '线代普通卷未实际加载本册样式。' }
            $SeenLinearPages = @($InputLines | ForEach-Object {
                if ($_ -match '(?i)(?:^|/)pages/pages-(\d{3})\.tex$') { [int]$Matches[1] }
            } | Sort-Object -Unique)
            if ($SeenLinearPages.Count -ne 169 -or $null -ne (Compare-Object @(1..169) $SeenLinearPages)) { throw '线代普通卷未逐叶载入原印 1–169（正文和部分习题答案）或意外多载入其他逐叶源。' }
        }
        if ($V -eq 'linear-algebra') {
            $Info = Full-Path $Root 'shared/book-project-info.sty'
            $LoadedInfo = @($InputLines | Where-Object { $_ -match '(?i)(?:^|/)shared/book-project-info\.sty$' } | ForEach-Object {
                if ([IO.Path]::IsPathRooted($_)) { [IO.Path]::GetFullPath($_) } else { Full-Path $VRoot $_ }
            })
            if ($LoadedInfo -notcontains $Info) { throw '线代未实际加载本项目开源信息样式。' }
        }
        if ($Mode -eq 'workbook') {
            $QuestionSources = if ($V -eq 'linear-algebra') { '(?i)(?:^|/)workbook/questions/.+\.tex$' } else { '(?i)(?:^|/)questions/[^/]+\.tex$' }
            if ($InputLines -match '(?i)(?:^|/)(?:back/|pages/pages-)' -or -not ($InputLines -match $QuestionSources)) {
                throw "做题本读到了普通正文或书后内容，或缺少题干源：$V"
            }
            if ($V -eq 'linear-algebra') {
                $Stems = @($InputLines | Where-Object { $_ -match '(?i)(?:^|/)workbook/questions/stems/[^/]+\.tex$' } | ForEach-Object { if ([IO.Path]::IsPathRooted($_)) { [IO.Path]::GetFullPath($_) } else { Full-Path $VRoot $_ } } | Sort-Object -Unique)
                if ($Stems.Count -ne 226) { throw "线代做题本未完整加载核对的 226 道原题：$($Stems.Count)" }
            }
        } else {
            if (-not ($InputLines -match '(?i)(?:^|/)back/answers/exercise-answers\.tex$')) { throw "普通合订版缺少答案入口：$V" }
        }
        $TypedLog = Full-Path $Out 'main.log'
        if (Select-String -LiteralPath $TypedLog -Pattern '^Missing character:' -Quiet) { throw "检测到 $V 缺字体字形：$Out" }
        if ($UseLinearCMEX -and (Select-String -LiteralPath $TypedLog -Pattern '^Overfull|undefined references|destination with the same identifier' -Quiet)) { throw "线代合订需先修复溢出或未定义引用：$Out" }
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
    # 所选卷都成功后再原子写入同一批次，绝不覆盖 dist 的固定成品。
    [IO.Directory]::Move($Pending,$Ready)
    foreach ($V in $Volumes) { Write-Output (Full-Path $Ready $Names[$Mode][$V]) }
} finally {
    [Environment]::SetEnvironmentVariable('TEXINPUTS',$EnvBefore,'Process')
}
