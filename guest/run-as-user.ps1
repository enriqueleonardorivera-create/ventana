# Runs C:\Ventana\user.ps1 in the session of the person signed in, through a one-shot scheduled task,
# and prints its output. The installer sets $arguments in the line before this one.
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ProgressPreference = 'SilentlyContinue'
$out = 'C:\Users\Public\ventana.out'; $done = 'C:\Users\Public\ventana.done'
Remove-Item $out, $done -ErrorAction SilentlyContinue
$user = (Get-CimInstance Win32_ComputerSystem).UserName
if (-not $user) { "nobody is signed in to Windows"; "RESULT=FAILED"; exit 1 }
$command = "& { & C:\Ventana\user.ps1 $arguments *> $out; New-Item $done -Force | Out-Null }"
$action = New-ScheduledTaskAction -Execute powershell.exe -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command `"$command`""
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName Ventana -Action $action -Principal $principal -Settings $settings -Force | Out-Null
Start-ScheduledTask -TaskName Ventana
for ($i = 0; $i -lt 60 -and -not (Test-Path $done); $i++) { Start-Sleep 1 }
if (-not (Test-Path $done)) {
    # Windows holds every scheduled task until its first-time setup is finished.
    "Windows did not run the task in 60 s (state: $((Get-ScheduledTask Ventana).State)). Finish setting Windows up, up to the desktop, and try again."
    "RESULT=FAILED"
}
Unregister-ScheduledTask -TaskName Ventana -Confirm:$false
Get-Content $out -ErrorAction SilentlyContinue
Remove-Item $out, $done, C:\Ventana\user.ps1 -ErrorAction SilentlyContinue
