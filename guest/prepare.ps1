# Runs as SYSTEM, before the virtual machine is shut down for the UTM changes.
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ProgressPreference = 'SilentlyContinue'

# The virtual power button shuts Windows down instead of suspending it.
powercfg /setacvalueindex SCHEME_CURRENT SUB_BUTTONS PBUTTONACTION 3
powercfg /setdcvalueindex SCHEME_CURRENT SUB_BUTTONS PBUTTONACTION 3
powercfg /setactive SCHEME_CURRENT

# QEMU adds a relative mouse next to the absolute tablet. Only the tablet reaches the whole screen
# without capturing the pointer, so the relative one is turned off.
Get-PnpDevice -PresentOnly | Where-Object InstanceId -like 'USB\VID_0627&PID_0001\89126-*' | ForEach-Object {
    pnputil /disable-device "$($_.InstanceId)" | Out-Null
    "relative mouse: pnputil exit $LASTEXITCODE"
}

# The display-only driver must not load on the next start, so that it can be replaced.
# The installer sets $replaceDriver in the line before this script.
$old = 'HKLM:\SYSTEM\CurrentControlSet\Services\VioGpuDod'
if ($replaceDriver -and (Test-Path $old)) {
    Set-ItemProperty $old -Name Start -Value 4 -Type DWord
    "display-only driver: will not load on the next start"
}
"RESULT=OK"
