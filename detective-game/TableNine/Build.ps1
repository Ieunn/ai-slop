#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$Godot = "godot",
    [string]$Output,
    [switch]$CheckOnly,
    [switch]$Test
)
$ErrorActionPreference = "Stop"
$project = Join-Path $PSScriptRoot "Game"
$engine = (Get-Command -Name $Godot -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$versionString = (& $engine --version | Select-Object -First 1)
if ($versionString -notmatch '^4\.8([.\-]|$)') {
    throw "Expected Godot 4.8. Found $versionString at $engine."
}
function Invoke-TableNineEngine {
    param([string[]]$Arguments)
    & $engine --headless --path $project @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Godot failed ($LASTEXITCODE). Check the messages above."
    }
}
Invoke-TableNineEngine -Arguments @("--import")
Invoke-TableNineEngine -Arguments @("--", "--check-book")
if ($Test) {
    $testResults = Join-Path $PSScriptRoot "Build/checks"
    Invoke-TableNineEngine -Arguments @("--", "--test=wander-all", "--out=$testResults")
}
if ($CheckOnly) { return }
if (-not $Output) {
    $Output = Join-Path $PSScriptRoot ("Build/Windows-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
if (Test-Path -LiteralPath $Output) {
    if (-not (Test-Path -LiteralPath $Output -PathType Container) -or (Get-ChildItem -LiteralPath $Output -Force)) {
        throw "Please select a new or empty output folder. No existing files were removed."
    }
}
$target = (New-Item -Path $Output -ItemType Directory -Force).FullName
$exe = Join-Path $target "TableNine.exe"
Invoke-TableNineEngine -Arguments @("--export-release", "Windows", $exe)
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw "The export template did not produce TableNine.exe." }
$source = Join-Path $project "book"
$data = (New-Item -ItemType Directory -Path (Join-Path $target "book")).FullName
# Ship the public book only. Never scoop up local reference plates, saves or proofs.
foreach ($stem in @("associations","cast","clues","colors","house","images","music","places","plates","print","recall","traits")) {
    Copy-Item -LiteralPath (Join-Path $source "$stem.json") -Destination $data
}
foreach ($folder in @("ink","score","words")) {
    [void](New-Item -Path (Join-Path $data $folder) -ItemType Directory)
}
$words = Get-ChildItem -LiteralPath (Join-Path $source "words") -Filter "*.txt" -File
foreach ($page in $words) {
    if ($page.Name -notmatch '^[0-9]{2}_.+\.txt$') { throw "Unexpected page in the public script. Check $($page.Name) before publishing." }
    Copy-Item -LiteralPath $page.FullName -Destination (Join-Path $data "words")
}
foreach ($list in @("images","music")) {
    $manifest = Get-Content -LiteralPath (Join-Path $source "$list.json") -Raw -Encoding utf8 | ConvertFrom-Json
    foreach ($entry in $manifest.PSObject.Properties) {
        $rel = [string]$entry.Value
        if ($list -eq "music") { $rel = "score/$rel" }
        if ($rel -cnotmatch '^(ink/[a-z0-9_-]+\.png|score/[a-z0-9_-]+\.ogg)$') {
            throw "The public asset list includes an unexpected path ($rel)."
        }
        Copy-Item -LiteralPath (Join-Path $source $rel) -Destination (Join-Path $data $rel)
    }
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "Legal") -Destination $target -Recurse
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "Readme.txt") -Destination $target
Write-Output "Windows x64 ready at $target"
