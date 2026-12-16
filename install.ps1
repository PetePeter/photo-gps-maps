# Adds "Open in Google Maps" to the right-click menu for photos (current user, no admin needed).
$Extensions = '.jpg', '.jpeg', '.heic', '.heif', '.tif', '.tiff', '.png', '.dng'
$KeyName = 'OpenInGoogleMaps'

$script = Join-Path $PSScriptRoot 'Open-InMaps.ps1'
$cmd = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$script`" `"%1`""

foreach ($ext in $Extensions) {
    $key = "HKCU:\Software\Classes\SystemFileAssociations\$ext\shell\$KeyName"
    New-Item -Path "$key\command" -Force | Out-Null
    Set-ItemProperty -Path $key -Name '(default)' -Value 'Open in Google Maps'
    Set-ItemProperty -Path $key -Name 'Icon' -Value (Join-Path $PSScriptRoot 'assets\icon.ico')
    Set-ItemProperty -Path "$key\command" -Name '(default)' -Value $cmd
}
Write-Host "Classic menu installed for: $($Extensions -join ', ')"

# --- Win11 modern menu: signed sparse package (run build.ps1 first) ---
$msix = Join-Path $PSScriptRoot 'bin\PhotoGpsMaps.msix'
$cer = Join-Path $PSScriptRoot 'bin\PhotoGpsMaps.cer'
if ([Environment]::OSVersion.Version.Build -ge 22000 -and (Test-Path $msix)) {
    $thumb = (New-Object Security.Cryptography.X509Certificates.X509Certificate2 $cer).Thumbprint
    if (-not (Test-Path "Cert:\LocalMachine\TrustedPeople\$thumb")) {
        Write-Host 'Trusting signing certificate (admin prompt)...'
        Start-Process powershell.exe -Verb RunAs -Wait -ArgumentList '-NoProfile', '-Command',
            "Import-Certificate -FilePath '$cer' -CertStoreLocation Cert:\LocalMachine\TrustedPeople"
        if (-not (Test-Path "Cert:\LocalMachine\TrustedPeople\$thumb")) { throw 'Certificate was not trusted; modern menu not installed.' }
    }
    Get-AppxPackage PhotoGpsMaps | Remove-AppxPackage
    Add-AppxPackage -Path $msix -ExternalLocation $PSScriptRoot
    Write-Host 'Modern (Win11) menu installed. Restart Explorer if it does not appear.'
} elseif ([Environment]::OSVersion.Version.Build -ge 22000) {
    Write-Host 'bin\PhotoGpsMaps.msix not found - run build.ps1 for the Win11 modern menu.'
}
Write-Host "Don't move this folder, or re-run install.ps1."
