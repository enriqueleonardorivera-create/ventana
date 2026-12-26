# Runs as SYSTEM: puts a "Mac" folder on the user's desktop that opens the folder shared in UTM.
# It is a link to the live files, not a copy.
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ProgressPreference = 'SilentlyContinue'
$share = '\\localhost@9843\DavWWWRoot'
if (-not (Get-Service spice-webdavd -ErrorAction SilentlyContinue)) { "UTM's guest tools (spice-webdavd) are not installed"; "RESULT=FAILED"; exit 1 }
Set-Service WebClient -StartupType Automatic
Start-Service WebClient -ErrorAction SilentlyContinue

$user = (Get-CimInstance Win32_ComputerSystem).UserName
if (-not $user) { "nobody is signed in to Windows"; "RESULT=FAILED"; exit 1 }
$sid = (New-Object Security.Principal.NTAccount $user).Translate([Security.Principal.SecurityIdentifier]).Value
$desktop = (Get-ItemProperty "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders").Desktop
$link = Join-Path $desktop 'Mac'
if (Get-Item $link -Force -ErrorAction SilentlyContinue) { "there is already a 'Mac' on the desktop; left as it is" }
else { cmd /c mklink /D "$link" "$share" | Out-Null }
if (Get-Item $link -Force -ErrorAction SilentlyContinue) { "RESULT=OK" } else { "RESULT=FAILED" }
