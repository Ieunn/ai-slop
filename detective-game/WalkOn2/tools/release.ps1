# Godot 4.8. Run at the project root (the directory containing Game).
param([string]$Engine="",[string]$Template="",[string]$Destination="Build",[switch]$DataOnly,[switch]$BuildOnly)
$ErrorActionPreference="Stop"
$base=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$sheet=Join-Path $base "Game"
$target=[IO.Path]::GetFullPath((Join-Path $base $Destination))
if(!$target.StartsWith($base+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase) -or $target -eq $sheet -or $target -like "$sheet\*"){throw "Choose an output directory inside the project but outside Game."}
[void][IO.Directory]::CreateDirectory($target)
[void][IO.Directory]::CreateDirectory("$base\dev\logs")
if(!$DataOnly) {
 if(!$Engine){$Engine=$env:GODOT4}
 if(!$Engine){$Engine=(Get-Command godot -CommandType Application).Source}
 $preset=Join-Path $sheet "export_presets.cfg"
 $backup=[IO.File]::ReadAllBytes($preset)
 $saved=[IO.File]::ReadAllText($preset)
 $temp=$saved
 if($Template){
  $path=(Resolve-Path -LiteralPath $Template).Path.Replace('\','/')
  $temp=$saved.Replace('custom_template/release=""', ('custom_template/release="{0}"' -f $path))
 }
 $file=Join-Path $target "WalkOn2.exe"
 $log="$base\dev\logs\export.log"
 try {
  if($temp -ne $saved){[IO.File]::WriteAllText($preset,$temp,[Text.UTF8Encoding]::new($false))}
  & $Engine --headless --path $sheet --export-release "Retake" $file *> $log
  $result=$LASTEXITCODE
  $all=Get-Content -LiteralPath $log
  $lines=$all | Where-Object {$_ -match '^ERROR|^WARNING|^SCRIPT ERROR|[Ff]ailed to'}
  if($lines){$lines|Select-Object -First 12}
  if($result -ne 0 -or !(Test-Path -LiteralPath $file) -or $all -match '^ERROR|^SCRIPT ERROR'){Get-Content -LiteralPath $log -Tail 6;throw "Godot export failed. See $log"}
  Write-Output "Exported $file"
 }finally{
  if($temp -ne $saved -and [IO.File]::ReadAllText($preset) -ceq $temp){[IO.File]::WriteAllBytes($preset,$backup)}
 }
}
if(!$BuildOnly) {
 # Only copy authored resources. A later rebuild of the game never removes
 # art, revisions, or other user files. Build to a fresh directory for testing.
 foreach($d in @("art","data","lines","sound")){
  $dest="$target\Book\$d"
  [void][IO.Directory]::CreateDirectory($dest)
  foreach($entry in Get-ChildItem -LiteralPath "$sheet\Book\$d" -Recurse -File){
   if ($entry.Extension.ToLowerInvariant() -notin @(".txt",".png",".jpg",".jpeg",".webp",".json",".wav",".ogg")){continue}
   $src=$entry.FullName
   $relative=$src.Substring(("$sheet\Book\$d").Length+1)
   $path=Join-Path $dest $relative
   [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
   if(Test-Path -LiteralPath $path){
    if((Get-FileHash -LiteralPath $entry.FullName).Hash -eq (Get-FileHash -LiteralPath $path).Hash){continue}
    $b=Join-Path $base ("dev\before-build\"+(Get-Date -Format "yyyyMMdd-HHmmss")+"\"+$d+"\"+$relative)
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($b))
    Copy-Item -LiteralPath $path -Destination $b
   }
   Copy-Item -LiteralPath $src -Destination $path -Force
  }
 }
 [void][IO.Directory]::CreateDirectory("$target\Legal")
 Get-ChildItem -LiteralPath "$base\Legal" -File|Copy-Item -Destination "$target\Legal" -Force
 foreach($book in @("先读我.txt","改图和改字.md")){
  $p=Join-Path "$base\Design" $book
  if(Test-Path -LiteralPath $p){[IO.File]::WriteAllText((Join-Path $target $book),[IO.File]::ReadAllText($p).Replace("`r","").Replace("`n","`r`n"),[Text.UTF8Encoding]::new($true))}
 }
 Write-Output "Book and notices ready in $target"
}
