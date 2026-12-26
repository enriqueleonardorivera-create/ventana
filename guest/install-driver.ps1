# Runs as SYSTEM: replaces the display-only driver (viogpudo) with UTM's DirectX driver (viogpu3d).
# The driver files are already in C:\Ventana\viogpu3d and their hashes were checked by the installer.
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ProgressPreference = 'SilentlyContinue'
$dir = 'C:\Ventana\viogpu3d'

$signature = Get-AuthenticodeSignature "$dir\viogpu3d.cat"
if ($signature.Status -ne 'Valid') { "the driver catalog is not validly signed: $($signature.Status)"; "RESULT=FAILED"; exit 1 }

# oemNN.inf names change on every PC, so look inside the files instead of parsing pnputil's translated output.
Get-ChildItem C:\Windows\INF\oem*.inf | Where-Object { Select-String -Path $_ -Pattern 'viogpudo\.sys' -Quiet } | ForEach-Object {
    pnputil /delete-driver $_.Name /uninstall /force | Out-Null
    "removed $($_.Name): exit $LASTEXITCODE"
}
if (Get-Service VioGpuDod -ErrorAction SilentlyContinue) { sc.exe delete VioGpuDod | Out-Null; "removed service VioGpuDod: exit $LASTEXITCODE" }

# pnputil writes in the ANSI code page of the installed Windows language.
[Console]::OutputEncoding = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::InstalledUICulture.TextInfo.ANSICodePage)
$text = pnputil /add-driver "$dir\viogpu3d.inf" /install
$code = $LASTEXITCODE
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$text | Where-Object { $_.Trim() }
for ($i = 0; $i -lt 20 -and (Get-Service VioGpu3D -ErrorAction SilentlyContinue).Status -ne 'Running'; $i++) { Start-Sleep 1 }
"pnputil exit $code, VioGpu3D: " + (Get-Service VioGpu3D -ErrorAction SilentlyContinue).Status
# 3010 = installed, restart needed; the installer restarts Windows anyway.
if ($code -in 0, 3010 -and (Get-Service VioGpu3D -ErrorAction SilentlyContinue)) { "RESULT=OK" } else { "RESULT=FAILED" }
