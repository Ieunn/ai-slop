$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$wk = (Resolve-Path '.work').Path
$exe = (Resolve-Path '.work/unpacked/PaperRumble/PaperRumble.exe').Path
$env:APPDATA = Join-Path $wk 'release-check'
$env:LOCALAPPDATA = Join-Path $wk 'release-local'
$log = Join-Path $wk 'release-gpu.log'
$params = @('--position','-3500,35','--resolution','1280x720','--audio-driver','Dummy','--disable-vsync','--verbose','--quit-after','180','--log-file',('"' + $log + '"'))
$params += @('--','--verify-graphics')
$test = Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe) -ArgumentList $params -WindowStyle Hidden -PassThru -RedirectStandardOutput "$wk\release-gpu.out" -RedirectStandardError "$wk\release-gpu.err"
if (-not $test.WaitForExit(45000)) {
    $test.Kill()
    throw 'Graphics check did not finish'
}
Select-String -LiteralPath $log -Pattern 'RELEASE_|[Ee]rror|[Ll]eak|[Ss]till in use' | Select-Object -Last 15 | ForEach-Object { $_.Line }
Get-Content -LiteralPath "$wk\release-gpu.err" -TotalCount 15
if ($test.ExitCode -ne 0 -or (Select-String 'ERROR:' -LiteralPath $log,"$wk\release-gpu.err") -or !(Select-String 'RELEASE_GRAPHICS PASS' -LiteralPath $log)) {
    throw 'Unpacked graphics test failed'
}
