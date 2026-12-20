param(
    [ValidateSet('menu','game','online','effects','all','fight','audit','timing','chart','guide','controls','title','cinema','throws','systems','finish','signatures')]
    [string]$Set = 'audit',
    [ValidateSet('1600x900','1280x720','1920x1080','960x540')]
    [string]$Resolution = '1600x900',
    [string]$Godot = 'godot'
)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$engine = (Get-Command -Name $Godot -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
New-Item -ItemType Directory -Force -Path '.work/evidence' | Out-Null
$wk = (Resolve-Path '.work').Path
$env:APPDATA = Join-Path $wk 'appdata'
$env:LOCALAPPDATA = Join-Path $wk 'local'
$scene = (Resolve-Path 'tests/capture.gd').Path
$log = Join-Path $wk 'capture.log'
$params = @('--path','game','--quit-after','2500','--position','-3500,35','--resolution',$Resolution,'--audio-driver','Dummy','--disable-vsync','--log-file',('"' + $log + '"'))

$params += @('--script',('"' + $scene + '"'),'--',$Set)
$test = Start-Process -FilePath $engine -ArgumentList $params -WindowStyle Hidden -PassThru -Wait -RedirectStandardOutput "$wk\render.out" -RedirectStandardError "$wk\render.err"
Get-Content -LiteralPath "$wk\render.out" -Tail 25
Get-Content -LiteralPath "$wk\render.err" -TotalCount 22
if ($test.ExitCode -ne 0 -or (Select-String -LiteralPath "$wk\render.err",$log -Pattern '^ERROR:|SCRIPT ERROR:')) {
    throw 'Rendering check failed'
}
