# Releases the version in files/version.lua on GitHub: checks first, then a git tag, then the
# commit and the tag pushed to GitHub, then a release made there for the tag (gh release
# create) with dev/potion_cellar.zip attached: the mod in a folder named "potion_cellar", for
# installing by hand (dev/make_zip.ps1). The README's Install section links to the newest
# release's zip, so every release has to have one. The release's notes are the version's part
# of docs/CHANGELOG.md. (Spellbook's dev/release.ps1 does the same after a Workshop upload;
# this mod isn't on the Workshop.)
#
# Before it tags anything it makes sure that: the version has a heading in docs/CHANGELOG.md,
# with text under it and no "Not released yet"; there is no tag for it yet (raise the version
# for every release); everything is committed, on the branch main, with nothing on GitHub's
# main that isn't here (so the push afterwards can't be refused); the tests pass; gh is there
# and logged in, and the repository is public (a private one's download link gives nothing);
# the zip can be made.
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/release.ps1 [-CheckOnly]
param([switch]$CheckOnly)

$mod = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $mod
function Fail($why) { Write-Output "Not released: $why"; exit 1 }
$repo = "nascentwisp/noita-potion-cellar"

$m = [regex]::Match((Get-Content "files/version.lua" -Raw), 'POTION_CELLAR_VERSION\s*=\s*"(\d+\.\d+\.\d+)"')
if (-not $m.Success) { Fail "no version found in files/version.lua" }
$version = $m.Groups[1].Value
$log = [IO.File]::ReadAllText((Join-Path $mod "docs\CHANGELOG.md")) -replace "`r`n", "`n"
$part = [regex]::Match($log, "(?ms)^## " + [regex]::Escape($version) + "[ \t]*\n(.*?)(?=^## |\z)")
if (-not $part.Success) { Fail "docs/CHANGELOG.md has no heading for $version" }
$changes = $part.Groups[1].Value.Trim()
if (-not $changes) { Fail "docs/CHANGELOG.md has nothing under its heading for $version" }
if ($changes -match "(?m)^Not released yet") { Fail "docs/CHANGELOG.md still says 'Not released yet' under $version" }
if (git tag --list "v$version") { Fail "there is already a tag v$version; raise the version in files/version.lua" }
if (git status --porcelain) { Fail "there are changes that aren't committed" }
if ((git rev-parse --abbrev-ref HEAD) -ne "main") { Fail "the branch isn't main (the release is pushed as main)" }
git fetch --quiet origin main
if ($LASTEXITCODE -ne 0) { Fail "GitHub couldn't be reached (git fetch origin main)" }
if ([int](git rev-list --count HEAD..origin/main) -ne 0) { Fail "GitHub's main has commits that aren't here: bring them in first, or the push would be refused" }
# (the tests: tests/run_tests.sh, run with the sh that comes with Git when PowerShell doesn't know one)
if (-not (Get-Command luajit -ErrorAction SilentlyContinue)) { Fail "LuaJIT not found (it runs the tests)" }
$sh = (Get-Command sh -ErrorAction SilentlyContinue).Source
if (-not $sh) { $sh = Join-Path (Split-Path (Split-Path (Get-Command git).Source)) "bin\sh.exe" }
if (-not (Test-Path $sh)) { Fail "sh not found (it runs tests/run_tests.sh)" }
$failed = & $sh tests/run_tests.sh | Where-Object { $_ -notmatch '^pass' }
if ($LASTEXITCODE -ne 0) { Fail ("the tests fail:`n" + ($failed -join "`n")) }
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { Fail "gh (GitHub's command line) not found: it makes the release" }
gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { Fail "gh isn't logged in to GitHub (gh auth login)" }
$visibility = (gh repo view $repo --json visibility --jq .visibility 2>$null)
if ($visibility -ne "PUBLIC") { Fail "the repository $repo is $visibility, not public: the README's download link would give nothing to players" }
$made = & powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "make_zip.ps1")
if ($LASTEXITCODE -ne 0) { Fail "dev/make_zip.ps1 couldn't make the zip: $($made -join ' ')" }
$zip = Join-Path $mod "dev\potion_cellar.zip"
if ($CheckOnly) {
	Write-Output "Ready to release ${version}: a tag v$version, main and the tag pushed, and a release on GitHub with its part of the changelog ($($changes.Length) characters) and the zip: $($made -join ' ')"
	exit 0
}

git tag "v$version"
Write-Output "Tagged v$version."
git push --quiet origin main "v$version"
$byHand = "gh release create v$version dev/potion_cellar.zip --verify-tag --title `"Potion Cellar Inventory $version`" --notes-file <the version's part of docs/CHANGELOG.md>"
if ($LASTEXITCODE -ne 0) {
	Write-Output "NOT PUSHED: tagged here, but GitHub doesn't have it. Push by hand: git push origin main v$version"
	Write-Output "Then make the release there, for the README's download link: $byHand"
	exit 1
}
Write-Output "Pushed main and the tag v$version to GitHub."
$notesFile = [IO.Path]::GetTempFileName()
[IO.File]::WriteAllText($notesFile, $changes + "`n", (New-Object Text.UTF8Encoding $false))
gh release create "v$version" $zip --verify-tag --title "Potion Cellar Inventory $version" --notes-file $notesFile
$released = $LASTEXITCODE -eq 0
Remove-Item $notesFile
if ($released) {
	Write-Output "Made the release v$version on GitHub, with potion_cellar.zip."
} else {
	Write-Output "NO RELEASE ON GITHUB: the tag is there, but the release with the zip wasn't made, so the README's download link gives nothing. Make it by hand: $byHand"
	exit 1
}
