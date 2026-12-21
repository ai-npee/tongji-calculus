# Local xdvipdfmx Unicode aliases for size-specific extensible math glyphs.
# Writes a temporary overlay only; the installed map and font bytes are untouched.
function New-TongjiLinearCMEXUnicodeMap {
 [CmdletBinding()]
 param([Parameter(Mandatory)][string]$OutputDirectory)
 $ErrorActionPreference='Stop'
 $kpse=(Get-Command kpsewhich -ErrorAction Stop).Source
 $installed=( & $kpse '-progname=xdvipdfmx' '-format=map' 'texglyphlist.txt' | Select-Object -First 1 )
 if(-not $installed -or -not (Test-Path -LiteralPath $installed -PathType Leaf)){throw 'Cannot locate the installed TeX glyph list'}
 $s=[IO.File]::ReadAllText($installed)
 $maps=[System.Collections.Generic.List[string]]::new()
 foreach ($size in @('big','Big','bigg','Bigg')) {
   foreach ($stem in @(
    @('parenleft','0028'),@('parenright','0029'),@('bracketleft','005B'),@('bracketright','005D'),
    @('floorleft','230A'),@('floorright','230B'),@('ceilingleft','2308'),@('ceilingright','2309'),
    @('braceleft','007B'),@('braceright','007D'),@('angbracketleft','27E8'),@('angbracketright','27E9'),
    @('slash','002F'),@('backslash','005C'),@('radical','221A')
   )) { $maps.Add($stem[0]+$size+';'+$stem[1]) }
 }
 foreach ($m in @('vextendsingle;23D0','vextenddouble;2016','parenlefttp;239B','parenleftex;239C',
    'parenleftbt;239D','parenrighttp;239E','parenrightex;239F','parenrightbt;23A0',
    'bracketlefttp;23A1','bracketleftex;23A2','bracketleftbt;23A3','bracketrighttp;23A4',
    'bracketrightex;23A5','bracketrightbt;23A6','bracelefttp;23A7','braceleftmid;23A8',
    'braceleftbt;23A9','braceex;23AA','bracerighttp;23AB','bracerightmid;23AC','bracerightbt;23AD',
    'summationtext;2211','summationdisplay;2211','integraltext;222B','integraldisplay;222B',
    'producttext;220F','productdisplay;220F','tildewide;0303','tildewider;0303','tildewidest;0303',
    'hatwide;0302','hatwider;0302','hatwidest;0302',
    'logicalortext;2228','uniondisplay;22C3','radicalbt;23B7','radicalvertex;23D0','radicaltp;203E')) { $maps.Add($m) }
 # Horizontal brace tips observed in the embedded CMEX subset (original print 15).
 foreach ($m in @('bracehtipdownleft;23DF','bracehtipdownright;23DF',
                  'bracehtipupleft;23DE','bracehtipupright;23DE')) { $maps.Add($m) }
 # The book's pifont digit glyphs; preserve the original outlined font.
 # Their Type 1 charset names have no default text map (original prints 71, 112, etc.).
 for($i=0; $i -lt 8; $i++){
   $maps.Add(('a{0};{1:X4}' -f (120+$i),(0x2460+$i)))
 }
 foreach($m in $maps) {
   $glyph,$hex=$m.Split(';')
   $hit=[Regex]::Match($s,('(?m)^\s*'+[Regex]::Escape($glyph)+';\s*([0-9A-Fa-f]+)\s*$'))
   if($hit.Success){if($hit.Groups[1].Value -ne $hex){throw "Conflicting mapping for $glyph"}}
   else { $s=$s.TrimEnd()+"`n"+$glyph+";"+$hex+"`n" }
 }
 $d=Join-Path $OutputDirectory 'local-cmex-unicode'
 [void][IO.Directory]::CreateDirectory($d)
 $p=Join-Path $d 'texglyphlist.txt'
 [IO.File]::WriteAllText($p,$s,[Text.UTF8Encoding]::new($false))
 return $p
}

# Compose a process-local search path without hiding the installed TeX maps.
function Get-TongjiLinearCMEXSearchPath {
 [CmdletBinding()]
 param([Parameter(Mandatory)][string]$MapFile,
       [AllowNull()][AllowEmptyString()][string]$Previous)
 $sep=[string][IO.Path]::PathSeparator
 $parent=[IO.Path]::GetDirectoryName($MapFile)
 $suffix=if([string]::IsNullOrEmpty($Previous)){''}
         elseif($Previous.EndsWith($sep,[StringComparison]::Ordinal)){$Previous}
         else{$Previous+$sep}
 return ($parent+$sep+$suffix)
}
