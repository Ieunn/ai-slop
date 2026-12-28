# Test an exported game without touching the normal playthrough.
param([string]$Executable="Build/WalkOn2.exe",[switch]$OpenGL,[int]$Timeout=225,[string]$Size="1280x720")
$ErrorActionPreference="Stop"
$exe=(Resolve-Path -LiteralPath $Executable).Path
$base=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$temp="$base\dev\ship"
[void][IO.Directory]::CreateDirectory($temp)
$env:APPDATA="$temp\profiles"
$env:LOCALAPPDATA="$temp\cache"
[void][IO.Directory]::CreateDirectory($env:APPDATA)
[void][IO.Directory]::CreateDirectory($env:LOCALAPPDATA)
$log="$temp\test.log"
$args0=@('--fixed-fps',60,'--disable-vsync','--resolution',$Size,'--max-fps',0,'--log-file',('"{0}"' -f $log),'--audio-driver','Dummy')
if($OpenGL){$args0+=@('--rendering-method','gl_compatibility','--rendering-driver','opengl3')}
# Exercise a normal stand-alone launch first. An engine-requested stop does
# not go through the in-game quit menu, so it also tests the audio fallback.
$bootLog="$temp\startup.log"
$bootArgs=$args0.Clone()
$bootArgs[$bootArgs.IndexOf('--log-file')+1]=('"{0}"' -f $bootLog)
$bootArgs+=@('--quit-after','120')
$boot=Start-Process -FilePath $exe -WorkingDirectory $temp -PassThru -ArgumentList $bootArgs -WindowStyle Hidden -RedirectStandardError "$temp\boot.err" -RedirectStandardOutput "$temp\boot.out"
if(!$boot.WaitForExit($Timeout*1000)){
 $boot.Kill()
 $boot.WaitForExit()
 throw "Standalone startup did not finish"
}
$boot.Refresh()
$first=Get-Content -LiteralPath $bootLog,"$temp\boot.err"
if($boot.ExitCode -ne 0 -or $first -match '^SCRIPT ERROR|^ERROR:|ObjectDB instances|resources still in use'){
 $first|Select-Object -Last 10
 throw "Standalone startup failed"
}
Write-Output "Standalone title and audio shutdown verified"
$args0+=@('--','--check-book')
$proc=Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe) -PassThru -ArgumentList $args0 -WindowStyle Hidden -RedirectStandardError "$temp\stderr.txt" -RedirectStandardOutput "$temp\stdout.txt"
$watch=[Diagnostics.Stopwatch]::StartNew()
$halt=$false
while(!$proc.WaitForExit(875) -and $watch.Elapsed.TotalSeconds -lt $Timeout) {
 if((Test-Path -LiteralPath $log) -and $watch.Elapsed.TotalSeconds -gt 3 -and (Select-String -LiteralPath $log -Pattern '^ERROR: TEST|^SCRIPT ERROR|Failed to load script' -Quiet)){$halt=$true;break}
}
if(!$proc.HasExited){$proc.Kill();$proc.WaitForExit();$halt=$true}
$proc.Refresh()
if(Test-Path -LiteralPath $log){
 $content=Get-Content -LiteralPath $log
 $content|Select-Object -First 9
 if(-not ($content -match 'CHECK PASSED packaged') -or $content -match '^ERROR|^SCRIPT ERROR|Leaked|ObjectDB instances'){$halt=$true}
}else{$halt=$true}
if(Test-Path -LiteralPath "$temp\stderr.txt"){
 $err=Get-Content -LiteralPath "$temp\stderr.txt"
 $err|Select-Object -First 9
 if($err -match '^ERROR|^SCRIPT ERROR|leaked|ObjectDB instances'){$halt=$true}
}
if($halt -or $proc.ExitCode -ne 0){throw "The exported game did not complete the test. See $temp"}
Write-Output "Verified $exe"
