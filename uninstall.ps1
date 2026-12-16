$Extensions = '.jpg', '.jpeg', '.heic', '.heif', '.tif', '.tiff', '.png', '.dng'
foreach ($ext in $Extensions) {
    Remove-Item -Path "HKCU:\Software\Classes\SystemFileAssociations\$ext\shell\OpenInGoogleMaps" -Recurse -Force -ErrorAction SilentlyContinue
}
Get-AppxPackage PhotoGpsMaps | Remove-AppxPackage
Write-Host 'Uninstalled. (Signing cert left in LocalMachine\TrustedPeople; remove via certlm.msc if wanted.)'
