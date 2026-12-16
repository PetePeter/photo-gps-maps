# Installs "Open in Google Maps" for photos into %LOCALAPPDATA%\PhotoGpsMaps.
#   .\install.ps1           classic menu (Win10 / Win11 "Show more options"), no admin
#   .\install.ps1 -Modern   + Win11 modern menu: trusts the bundled self-signed cert (one UAC prompt)
param([switch]$Modern)
$ErrorActionPreference = 'Stop'
$Extensions = '.jpg', '.jpeg', '.heic', '.heif', '.tif', '.tiff', '.png', '.dng'
$Dest = Join-Path $env:LOCALAPPDATA 'PhotoGpsMaps'

# Unregister the package first so its DLL isn't locked while we overwrite it.
Get-AppxPackage PhotoGpsMaps | Remove-AppxPackage

# --- copy payload ---
New-Item -ItemType Directory -Force "$Dest\assets", "$Dest\bin" | Out-Null
Copy-Item "$PSScriptRoot\Open-InMaps.ps1", "$PSScriptRoot\uninstall.ps1" $Dest -Force
Copy-Item "$PSScriptRoot\assets\icon.ico" "$Dest\assets" -Force
if (Test-Path "$PSScriptRoot\bin\PhotoGpsMaps.msix") {
    Copy-Item "$PSScriptRoot\bin\PhotoGpsMaps.dll", "$PSScriptRoot\bin\PhotoGpsMapsStub.exe",
              "$PSScriptRoot\bin\PhotoGpsMaps.msix", "$PSScriptRoot\bin\PhotoGpsMaps.cer" "$Dest\bin" -Force
}
Get-ChildItem $Dest -Recurse -File | Unblock-File

# --- classic menu ---
$cmd = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Dest\Open-InMaps.ps1`" `"%1`""
foreach ($ext in $Extensions) {
    $key = "HKCU:\Software\Classes\SystemFileAssociations\$ext\shell\OpenInGoogleMaps"
    New-Item -Path "$key\command" -Force | Out-Null
    Set-ItemProperty -Path $key -Name '(default)' -Value 'Open in Google Maps'
    Set-ItemProperty -Path $key -Name 'Icon' -Value "$Dest\assets\icon.ico"
    Set-ItemProperty -Path "$key\command" -Name '(default)' -Value $cmd
}
Write-Host "Classic menu installed to $Dest"

# --- modern menu (opt-in) ---
if (-not $Modern) {
    Write-Host 'Tip: re-run with -Modern for the Windows 11 top-level menu.'
    return
}
if ([Environment]::OSVersion.Version.Build -lt 22000) { throw '-Modern requires Windows 11.' }
$msix = "$Dest\bin\PhotoGpsMaps.msix"
$cer = "$Dest\bin\PhotoGpsMaps.cer"
if (-not (Test-Path $msix)) { throw 'bin\PhotoGpsMaps.msix missing - use a release zip or run build.ps1 first.' }

$thumb = (New-Object Security.Cryptography.X509Certificates.X509Certificate2 $cer).Thumbprint
if (-not (Test-Path "Cert:\LocalMachine\TrustedPeople\$thumb")) {
    Write-Host "Trusting signing certificate $thumb (admin prompt)..."
    Start-Process powershell.exe -Verb RunAs -Wait -ArgumentList '-NoProfile', '-Command',
        "Import-Certificate -FilePath '$cer' -CertStoreLocation Cert:\LocalMachine\TrustedPeople"
    if (-not (Test-Path "Cert:\LocalMachine\TrustedPeople\$thumb")) { throw 'Certificate was not trusted; modern menu not installed.' }
}
Add-AppxPackage -Path $msix -ExternalLocation $Dest
Write-Host 'Modern menu installed. Restart Explorer if it does not appear.'
