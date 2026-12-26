# Prints the SHA-256 of each driver file, so that the installer can compare them with the ones on the Mac.
$ProgressPreference = 'SilentlyContinue'
Get-ChildItem C:\Ventana\viogpu3d -File | ForEach-Object { (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower() + ' ' + $_.Name }
