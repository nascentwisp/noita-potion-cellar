# Releases the version in files/version.lua to the Steam Workshop (Spellbook's dev/release.ps1,
# for this mod): checks first, then the upload (noita_dev.exe -workshop_upload, with the change
# note "<version>: <notes>"), then a git tag, then the commit and the tag pushed to GitHub, so
# that what is on the Workshop is always there under its version,
# then a release made on GitHub for the tag (gh release create) with dev/potion_cellar.zip attached:
# the mod in a folder named "potion_cellar", for installing by hand (dev/make_zip.ps1). The README's
# Install section links to the newest release's zip, so every release has to have one. The
# release's notes there are the version's part of docs/CHANGELOG.md.
#
# Before it uploads anything it makes sure that: the version has a heading in docs/CHANGELOG.md;
# there is no tag for it yet (raise the version for every release); the notes are one line of
# plain ASCII (what the upload takes); everything is committed, on the branch main, with
# nothing on GitHub's main that isn't here (so the push afterwards can't be refused); the
# tests pass; the changelog's part for the version has text and no longer says "Not released
# yet"; gh is there and logged in to GitHub, and the zip can be made (so the release on GitHub
# can't fail for those afterwards), and the repository is public (a private one's download link
# gives nothing); the game isn't running. Files in the mod's folder that aren't part of the mod (CLAUDE.md) are moved into dev,
# a folder the upload leaves out (workshop.xml), while it runs, and put back after.
#
# The Workshop page's description goes up too. The game's upload takes it from workshop.xml
# when the description there isn't empty (tools_modding/READ_ME_FIRST.txt), so the text of
# dev/workshop_description.txt is put into workshop.xml while the upload runs, and the file is
# put back as it was after. That text is made here from WORKSHOP.md and the parts of README.md
# it shares (dev/workshop_description.lua)
# each time; git doesn't keep it, and it stays in dev/ afterwards to be read or pasted by hand. Afterwards the page's description is read
# back from Steam and compared, and the script says whether it is the same (seen with 1.2.1:
# the same, line ends and all). -NoDescription leaves the page's description as it is.
#
# The tag is made only once the upload is seen to have happened: the script asks Steam (its
# public API) when the Workshop item was last updated, before the upload and after it, and tags
# when that time has moved. The upload's exit code alone doesn't show it. -NoConfirm goes by
# the exit code alone, for when Steam's record can't be read.
#
# The first upload makes the Workshop item: there is no workshop_id.txt before it, and the game
# writes one. The script then stops before the tag: commit workshop_id.txt (and the item's link
# in README.md), then run it again with -NoUpload, which does the rest without uploading.
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/release.ps1 -Notes "What changed"
#        (-CheckOnly: just the checks; -NoUpload: no Workshop upload, the rest as usual).
param([Parameter(Mandatory = $true)][string]$Notes, [switch]$CheckOnly, [switch]$NoDescription, [switch]$NoConfirm, [switch]$NoUpload)

$mod = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$gameDir = (Resolve-Path (Join-Path $mod "..\..")).Path
Set-Location $mod
function Fail($why) { Write-Output "Not released: $why"; exit 1 }
# The Workshop item as Steam reports it, or nothing when it can't be read.
$idFile = Join-Path $mod "workshop_id.txt"
$itemId = if (Test-Path $idFile) { (Get-Content $idFile -Raw).Trim() } else { $null }
$firstUpload = -not $itemId
if ($NoUpload -and $firstUpload) { Fail "-NoUpload, but there is no workshop_id.txt: the mod isn't on the Workshop yet" }
function Get-WorkshopItem {
	if (-not $itemId) { return }
	try {
		$r = Invoke-RestMethod -Method Post -Uri "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/" `
			-Body @{ itemcount = 1; "publishedfileids[0]" = $itemId } -TimeoutSec 30
		$item = $r.response.publishedfiledetails[0]
		if ($item -and $item.time_updated) { $item }
	} catch { }
}
function TimeOf($item) { [DateTimeOffset]::FromUnixTimeSeconds([long]$item.time_updated).LocalDateTime.ToString("yyyy-MM-dd HH:mm:ss") }

# (an earlier release that was stopped half way left CLAUDE.md in dev/)
if ((Test-Path "dev/CLAUDE.md") -and -not (Test-Path "CLAUDE.md")) {
	Move-Item "dev/CLAUDE.md" "CLAUDE.md"
	Write-Output "CLAUDE.md put back from dev/, where an earlier release that was stopped left it."
}

$m = [regex]::Match((Get-Content "files/version.lua" -Raw), 'POTION_CELLAR_VERSION\s*=\s*"(\d+\.\d+\.\d+)"')
if (-not $m.Success) { Fail "no version found in files/version.lua" }
$version = $m.Groups[1].Value
if (-not (Select-String -Path "docs/CHANGELOG.md" -Pattern ("^## " + [regex]::Escape($version) + "\s*$") -Quiet)) {
	Fail "docs/CHANGELOG.md has no heading for $version"
}
if ($Notes -notmatch '^[\x20-\x7E]+$' -or $Notes.Contains('"')) { Fail "the notes must be one line of plain ASCII, without double quotes" }
if (git tag --list "v$version") { Fail "there is already a tag v$version; raise the version in files/version.lua" }
if (git status --porcelain) { Fail "there are changes that aren't committed" }
# (the release is pushed afterwards, as main and the tag)
if ((git rev-parse --abbrev-ref HEAD) -ne "main") { Fail "the branch isn't main (the release is pushed as main)" }
git fetch --quiet origin main
if ($LASTEXITCODE -ne 0) { Fail "GitHub couldn't be reached (git fetch origin main): the release is pushed there afterwards" }
if ([int](git rev-list --count HEAD..origin/main) -ne 0) { Fail "GitHub's main has commits that aren't here: bring them in first, or the push afterwards would be refused" }
# (the tests: tests/run_tests.sh, run with the sh that comes with Git when PowerShell doesn't know one)
if (-not (Get-Command luajit -ErrorAction SilentlyContinue)) { Fail "LuaJIT not found (it runs the tests)" }
$sh = (Get-Command sh -ErrorAction SilentlyContinue).Source
if (-not $sh) { $sh = Join-Path (Split-Path (Split-Path (Get-Command git).Source)) "bin\sh.exe" }
if (-not (Test-Path $sh)) { Fail "sh not found (it runs tests/run_tests.sh)" }
$failed = & $sh tests/run_tests.sh | Where-Object { $_ -notmatch '^pass' }
if ($LASTEXITCODE -ne 0) { Fail ("the tests fail:`n" + ($failed -join "`n")) }

# For the release on GitHub afterwards: its notes (the version's part of the changelog), gh
# logged in, and the zip, made now from the commit that will be tagged
$log = [IO.File]::ReadAllText((Join-Path $mod "docs\CHANGELOG.md")) -replace "`r`n", "`n"
$part = [regex]::Match($log, "(?ms)^## " + [regex]::Escape($version) + "[ \t]*\n(.*?)(?=^## |\z)")
$changes = $part.Groups[1].Value.Trim()
if (-not $changes) { Fail "docs/CHANGELOG.md has nothing under its heading for $version" }
if ($changes -match "(?m)^Not released yet") { Fail "docs/CHANGELOG.md still says 'Not released yet' under $version" }
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { Fail "gh (GitHub's command line) not found: it makes the release on GitHub" }
gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { Fail "gh isn't logged in to GitHub (gh auth login): it makes the release on GitHub" }
$visibility = (gh repo view nascentwisp/noita-potion-cellar --json visibility --jq .visibility 2>$null)
if ($visibility -ne "PUBLIC") { Fail "the repository is $visibility, not public: the README's download link would give nothing to players" }
$made = & powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "make_zip.ps1")
if ($LASTEXITCODE -ne 0) { Fail "dev/make_zip.ps1 couldn't make the zip for GitHub: $($made -join ' ')" }
$zip = Join-Path $mod "dev\potion_cellar.zip"

$note = "${version}: $Notes"

# workshop.xml with the description in it, for the upload (line ends as "`n", no byte order mark)
$xmlPath = Join-Path $mod "workshop.xml"
$xmlBytes = [IO.File]::ReadAllBytes($xmlPath)
$description = $null
$filled = $null
if (-not $NoDescription) {
	& luajit dev/workshop_description.lua | Out-Null
	if ($LASTEXITCODE -ne 0) { Fail "dev/workshop_description.lua couldn't make the Workshop page's text from WORKSHOP.md and README.md" }
	$description = ([IO.File]::ReadAllText((Join-Path $mod "dev\workshop_description.txt")) -replace "`r`n", "`n").Trim()
	if ($description -match '["<>&]') { Fail "the Workshop page's text, made from WORKSHOP.md and README.md, has a character that can't go inside workshop.xml (a double quote, <, > or &)" }
	$xml = [Text.Encoding]::UTF8.GetString($xmlBytes)
	if (([regex]::Matches($xml, 'description=""')).Count -ne 1) { Fail "workshop.xml should have description=`"`" once (the text is put there for the upload)" }
	$filled = $xml.Replace('description=""', 'description="' + $description + '"')
	try { [void][xml]$filled } catch { Fail "workshop.xml with the description in it isn't well-formed XML: $($_.Exception.Message)" }
}
$before = $null
if (-not $NoConfirm -and -not $NoUpload -and -not $firstUpload) {
	$before = Get-WorkshopItem
	if (-not $before) { Fail "Steam's record of the Workshop item couldn't be read, so the upload couldn't be confirmed afterwards. Try again, or use -NoConfirm to go by the upload's exit code alone" }
}
if ($CheckOnly) {
	if ($NoUpload) { Write-Output "No Workshop upload (-NoUpload)." } elseif ($firstUpload) { Write-Output "The first upload: it makes the Workshop item, and the script stops after it." }
	Write-Output "Ready to release $version with the note: $note"
	if ($description) { Write-Output "The Workshop page's description would be uploaded too ($($description.Length) characters)." }
	Write-Output "A release would be made on GitHub for v$version, with its part of the changelog ($($changes.Length) characters) and the zip: $($made -join ' ')"
	if ($before) { Write-Output "Steam has the Workshop item as last updated $(TimeOf $before); after the upload that time has to have moved." }
	exit 0
}
$after = $null
if (-not $NoUpload) {
if (Get-Process noita, noita_dev -ErrorAction SilentlyContinue) { Fail "the game is running; close it first" }

$kept = @("CLAUDE.md") | Where-Object { Test-Path $_ }
foreach ($f in $kept) { Move-Item $f "dev/$f" }
try {
	if ($filled) { [IO.File]::WriteAllText($xmlPath, $filled, (New-Object Text.UTF8Encoding $false)) }
	$p = Start-Process -FilePath (Join-Path $gameDir "noita_dev.exe") -WorkingDirectory $gameDir `
		-ArgumentList "-workshop_upload", "potion_cellar", "-workshop_upload_change_notes", ('"' + $note + '"') -PassThru
	$done = $p.WaitForExit(300000)
} finally {
	[IO.File]::WriteAllBytes($xmlPath, $xmlBytes)
	foreach ($f in $kept) { Move-Item "dev/$f" $f }
}
if (-not $done) { Fail "the upload was still running after 5 minutes" }
if ($p.ExitCode -ne 0) { Fail "the upload ended with exit code $($p.ExitCode)" }
if ($firstUpload) {
	if (-not (Test-Path $idFile)) { Fail "the first upload ended without an error, but the game wrote no workshop_id.txt: look at the Workshop" }
	$itemId = (Get-Content $idFile -Raw).Trim()
	Write-Output "Uploaded $version ($note) as a new Workshop item: $itemId (https://steamcommunity.com/sharedfiles/filedetails/?id=$itemId)."
	Write-Output "Not tagged yet: commit workshop_id.txt (and the item's link in README.md), then run this again with -NoUpload."
	exit 0
}

# Did it go up? Steam's time for the item's last update has to have moved (asked for a minute:
# its record can be a little behind).
if ($before) {
	foreach ($try in 1..12) {
		$after = Get-WorkshopItem
		if ($after -and [long]$after.time_updated -gt [long]$before.time_updated) { break }
		$after = $null
		Start-Sleep -Seconds 5
	}
	if (-not $after) {
		Write-Output "Not tagged: the upload ended without an error, but Steam still has the Workshop item as last updated $(TimeOf $before)."
		Write-Output "Look at the item's change notes on the Workshop. If $version is there, tag and push it by hand: git tag v$version; git push origin main v$version"
		exit 1
	}
}
}
git tag "v$version"
if ($NoUpload) { Write-Output "Tagged v$version (no upload)." } else { Write-Output "Uploaded $version ($note) and tagged v$version." }
git push --quiet origin main "v$version"
$byHand = "gh release create v$version dev/potion_cellar.zip --verify-tag --title `"Potion Cellar Inventory $version`" --notes `"See docs/CHANGELOG.md`""
if ($LASTEXITCODE -eq 0) {
	Write-Output "Pushed main and the tag v$version to GitHub."
	# The release on GitHub, with the zip (the README's Install section links to the newest one)
	$notesFile = [IO.Path]::GetTempFileName()
	[IO.File]::WriteAllText($notesFile, $changes + "`n", (New-Object Text.UTF8Encoding $false))
	gh release create "v$version" $zip --verify-tag --title "Potion Cellar Inventory $version" --notes-file $notesFile
	$released = $LASTEXITCODE -eq 0
	Remove-Item $notesFile
	if ($released) {
		Write-Output "Made the release v$version on GitHub, with potion_cellar.zip."
	} else {
		Write-Output "NO RELEASE ON GITHUB: the tag is there, but the release with potion_cellar.zip wasn't made, so the README's download link gives an older version or none. Make it by hand: $byHand"
	}
} else {
	Write-Output "NOT PUSHED: the release is on the Workshop and tagged here, but GitHub doesn't have it. Push by hand: git push origin main v$version"
	Write-Output "Then make the release there, for the README's download link: $byHand"
}
if ($after) { Write-Output "Steam has the Workshop item as updated $(TimeOf $after)." }

# The page's description, read back from Steam (the page can be a little behind)
if ($description -and -not $NoUpload) {
	function Flat($s) { (($s -replace "\s+", " ")).Trim() }
	$item = $after
	if (-not $item) { $item = Get-WorkshopItem }
	if (-not $item) {
		Write-Output "The Workshop page's description couldn't be read back from Steam: look at the page."
	} else {
		$live = ([string]$item.description -replace "`r`n", "`n").Trim()
		if ($live -eq $description) {
			Write-Output "The Workshop page's description is now the text of dev/workshop_description.txt."
		} elseif ((Flat $live) -eq (Flat $description)) {
			Write-Output "The Workshop page's description has the right words but not the line ends: paste dev/workshop_description.txt into the page by hand, and release with -NoDescription until this is solved."
		} else {
			Write-Output "The Workshop page's description is not (or not yet) the text of dev/workshop_description.txt: look at the page, and paste the file in by hand if it is wrong."
		}
	}
}
