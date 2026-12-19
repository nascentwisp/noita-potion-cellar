# Makes dev/potion_cellar.zip: the mod as someone installing it by hand needs it, in a folder
# named "potion_cellar" (the name the mod's files are asked for by), to be unzipped into Noita's
# mods folder. dev/release.ps1 attaches it to the version's release on GitHub, where the
# README's Install section links to the newest one:
#   https://github.com/nascentwisp/noita-potion-cellar/releases/latest/download/potion_cellar.zip
#
# It holds what git has at a commit (HEAD unless -Ref names another), so nothing uncommitted
# and nothing git ignores, without what the mod doesn't need to run: tests, dev, docs, the
# Workshop's files and .gitignore. Anything new in the repository is in the zip unless it is
# added to $leftOut. The script checks what it made and says what is in it. Git ignores the zip.
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/make_zip.ps1 [-Ref v1.0.0]
param([string]$Ref = "HEAD")

$mod = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $mod
$leftOut = @("tests", "dev", "docs", ".gitignore", "WORKSHOP.md", "workshop.xml", "workshop_id.txt", "workshop_preview_image.png")
$zip = Join-Path $mod "dev\potion_cellar.zip"
if (Test-Path $zip) { Remove-Item $zip }
# (a zip that isn't right isn't left behind: git archive leaves an empty file when it fails)
function Fail($why) {
	if (Test-Path $zip) { Remove-Item $zip }
	Write-Output "No zip made: $why"
	exit 1
}
$paths = @(".") + ($leftOut | ForEach-Object { ":(exclude)$_" })
git archive --format=zip --prefix=potion_cellar/ -o $zip $Ref -- $paths
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $zip)) { Fail "git archive couldn't make it from $Ref" }

# What is in it: everything under potion_cellar/, the files the game loads, none of what is left out
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead($zip)
try { $names = @($archive.Entries | Where-Object { -not $_.FullName.EndsWith("/") } | ForEach-Object { $_.FullName }) } finally { $archive.Dispose() }
$outside = @($names | Where-Object { -not $_.StartsWith("potion_cellar/") })
if ($outside.Count -gt 0) { Fail ("it has files outside the folder potion_cellar: " + ($outside -join ", ")) }
foreach ($needed in "init.lua", "settings.lua", "mod.xml", "files/version.lua", "LICENSE") {
	if ($names -notcontains "potion_cellar/$needed") { Fail "it has no potion_cellar/$needed" }
}
foreach ($out in $leftOut) {
	$found = @($names | Where-Object { $_ -eq "potion_cellar/$out" -or $_.StartsWith("potion_cellar/$out/") })
	if ($found.Count -gt 0) { Fail "it has $($found[0]), which is left out" }
}
$kb = [math]::Round((Get-Item $zip).Length / 1KB)
Write-Output "dev/potion_cellar.zip made from ${Ref}: $($names.Count) files in the folder potion_cellar, $kb KB"
