param(
    [string]$Godot = 'godot',
    [string]$Python = 'python',
    [switch]$SkipTests,
    [switch]$NoNetwork
)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$root = (Get-Location).Path
$wk = Join-Path $root '.work'
New-Item -Path $wk, "$root\dist\PaperRumble" -ItemType Directory -Force | Out-Null
$env:PYTHONUTF8 = '1'
$env:PYTHONIOENCODING = 'utf-8'
$env:LOCALAPPDATA = Join-Path $wk 'local'
$oldData = $env:APPDATA
$env:APPDATA = Join-Path $wk 'appdata'
$env:GODOT_SILENCE_ROOT_WARNING = '1'

function Invoke-RumbleEngine([string]$Label, [string[]]$Options) {
    $log = Join-Path $wk "$Label.log"
    $out = Join-Path $wk "$Label.out"
    & $Godot --headless --path game --log-file $log @Options *> $out
    $result = $LASTEXITCODE
    $bad = Select-String -Path $out -Pattern '^ERROR:|SCRIPT ERROR:|Parse Error:|Compile Error:'
    if ($result -ne 0 -or $bad) {
        $bad | Select-Object -First 8
        Get-Content -LiteralPath $out -Tail 12
        throw "Failed $Label. See $out"
    }
    Write-Host "Passed $Label"
    if ($Label -notin @('import','export')) {
        Get-Content -LiteralPath $out -Tail 6
    }
}

try {
    Invoke-RumbleEngine 'import' @('--editor','--quit')
    if (-not $SkipTests) {
        Invoke-RumbleEngine 'tech' @('--script', "$root\tests\tech.gd")
        Invoke-RumbleEngine 'systems' @('--script', "$root\tests\systems.gd")
        Invoke-RumbleEngine 'lessons' @('--script', "$root\tests\lessons.gd")
        Invoke-RumbleEngine 'shows' @('--script', "$root\tests\shows.gd")
        Invoke-RumbleEngine 'combat' @('--script', "$root\tests\combat.gd")
        if ($NoNetwork) {
            Invoke-RumbleEngine 'network' @('--script', "$root\tests\network.gd",'--','jitter')
        } else {
            Invoke-RumbleEngine 'network' @('--script', "$root\tests\network.gd",'--','jitter','lan')
            Invoke-RumbleEngine 'flow' @('--script', "$root\tests\flow.gd")
            & $Python tests/relay_test.py $Godot
            if ($LASTEXITCODE -ne 0) { throw 'Failed relay test' }
        }
        Invoke-RumbleEngine 'mix' @('--audio-driver','Dummy','--script', "$root\tests\mix.gd")
        Invoke-RumbleEngine 'smoke' @('--','--smoke')
    }
    $templates = "$wk\appdata\Godot\export_templates"
    if (-not (Get-ChildItem -LiteralPath $templates -Recurse -File -Filter 'windows_release_x86_64.exe' -ErrorAction SilentlyContinue)) {
        $env:APPDATA = $oldData
    }
    Invoke-RumbleEngine 'export' @('--export-release','Windows')
    & $Python tools/package.py --unpack-test
    if ($LASTEXITCODE -ne 0) { throw 'Packaging failed' }
    $env:APPDATA = Join-Path $wk 'appdata'
    $game = Join-Path $wk 'unpacked\PaperRumble\PaperRumble.exe'
    $testlog = Join-Path $wk 'archive-smoke.log'
    $proc = Start-Process -FilePath $game -ArgumentList @('--headless','--log-file',('"' + $testlog + '"'),'--','--smoke') -PassThru -WindowStyle Hidden
    if (-not $proc.WaitForExit(45000)) {
        $proc.Kill()
        throw 'Release did not finish within 45 seconds'
    }
    if ($proc.ExitCode -ne 0 -or !(Select-String 'PAPER_SMOKE result' -LiteralPath $testlog) -or (Select-String 'ERROR:' -LiteralPath $testlog)) {
        Get-Content -LiteralPath $testlog -Tail 14
        throw 'Release smoke failed'
    }
    Get-Content -LiteralPath $testlog -Tail 3
    Write-Host "Archive tested. Packages are in $root\dist"
} finally {
    $env:APPDATA = $oldData
}
