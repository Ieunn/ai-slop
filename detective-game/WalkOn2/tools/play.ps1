# Run in the WalkOn2 folder. Set GODOT4 to your Godot 4.8 editor.
param([string]$Mode="proof",[string]$ArgsText="",[string]$Folder="frames",[string]$Size="1600x900",[int]$Hz=60,[int]$Timeout=180,[switch]$Movie,[switch]$OpenGL,[switch]$Headless,[string]$Engine="")
$ErrorActionPreference="Stop"
$dir=(Get-Location).Path
$proj=(Resolve-Path -LiteralPath "Game").Path
$output=[IO.Path]::GetFullPath((Join-Path "$dir\dev" $Folder))
if(!$output.StartsWith("$dir\dev\",[StringComparison]::OrdinalIgnoreCase)){throw "Use a folder within dev."}
if($Mode -eq "edit"){
 # The edit rehearsal intentionally damages its private files. Keep every
 # source and release copy untouched, including when run more than once.
 $output=Join-Path $output ("edit-"+[guid]::NewGuid().ToString("N").Substring(0,8)+"\dev\edit")
 [void][System.IO.Directory]::CreateDirectory($output)
 Copy-Item -LiteralPath "$proj\Book" -Destination "$output\Book" -Recurse
 Write-Output "Isolated rehearsal: $output"
}
[void][System.IO.Directory]::CreateDirectory($output)
[void][System.IO.Directory]::CreateDirectory("$dir\dev\logs")
if(!$Engine){$Engine=$env:GODOT4}
if(!$Engine -and $god){$Engine=$god}
if(!$Engine){$Engine=(Get-Command godot -CommandType Application).Source}
$player=$Engine.Replace('_console.exe','.exe')
if(!(Test-Path -LiteralPath $player)){$player=$Engine}
$log="$dir\dev\logs\$Mode.log"
$extra=@('--path',('"{0}"' -f $proj),'--fixed-fps',$Hz,'--disable-vsync','--resolution',$Size,'--max-fps','0','--log-file',('"{0}"' -f $log))
if($OpenGL){$extra+=@('--rendering-method','gl_compatibility','--rendering-driver','opengl3')}
if($Headless){$extra+='--headless'}
if($Movie){$extra+=@('--write-movie',('"{0}\{1}.avi"' -f $output,$Mode))}else{$extra+=@('--audio-driver','Dummy')}
$extra+=@('--','--test',$Mode,('"{0}"' -f $output))
if($ArgsText){$extra+=$ArgsText.Split(" ")}
$test=Start-Process -FilePath $player -ArgumentList $extra -WorkingDirectory $proj -PassThru -RedirectStandardError ($log+'.err') -RedirectStandardOutput ($log+'.out') -WindowStyle Hidden
$timer=[Diagnostics.Stopwatch]::StartNew()
$stop=$false
while(!$test.WaitForExit(700) -and $timer.Elapsed.TotalSeconds -lt $Timeout){
 if((Test-Path -LiteralPath $log) -and $timer.Elapsed.TotalSeconds -gt 2 -and (Select-String -Path $log -Pattern '^SCRIPT ERROR|^ERROR: TEST|Failed to load script' -Quiet)){$stop=$true;break}
}
if(!$test.HasExited){
 $test.Kill()
 $test.WaitForExit()
 if(!$stop){Write-Output "Timed out $Mode"}
 $stop=$true
}
$test.Refresh()
if(Test-Path $log){
 $out=Get-Content -LiteralPath $log
 if($out.Count -gt 36){$out|Select-Object -First 9;$out|Select-Object -Last 11}else{$out}
 $issues=$out|Where-Object{$_ -match '^SCRIPT ERROR|^ERROR|Failed to load script|WARNING|^ +at:'}
 if($issues){$issues|Select-Object -Unique -First 13}
 if(@($out -match '^SCRIPT ERROR|^ERROR|Leaked|ObjectDB instances').Count -gt 0 -or @($out -match 'CHECK PASSED').Count -eq 0){$stop=$true}
}else{$stop=$true}
if(Test-Path -LiteralPath ($log+'.err')){
 $errTxt=Get-Content -LiteralPath ($log+'.err')
 $errTxt|Select-Object -First 7
 if(@($errTxt -match '^SCRIPT ERROR|^ERROR|leaked|ObjectDB instances').Count -gt 0){$stop=$true}
}
if ($test.ExitCode -ne 0 -or $stop){throw "Check failed in $log"}
Write-Output "$Mode verified."
