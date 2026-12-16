# Removes both menus and %LOCALAPPDATA%\PhotoGpsMaps.
$Extensions = '.jpg', '.jpeg', '.heic', '.heif', '.tif', '.tiff', '.png', '.dng'
foreach ($ext in $Extensions) {
    Remove-Item -Path "HKCU:\Software\Classes\SystemFileAssociations\$ext\shell\OpenInGoogleMaps" -Recurse -Force -ErrorAction SilentlyContinue
}
Get-AppxPackage PhotoGpsMaps | Remove-AppxPackage
$Dest = Join-Path $env:LOCALAPPDATA 'PhotoGpsMaps'
Set-Location $env:TEMP   # in case we're running from inside $Dest
Remove-Item $Dest -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'Uninstalled.'
Write-Host 'If you used -Modern, the signing cert (CN=PhotoGpsMaps) remains in LocalMachine\TrustedPeople - remove via certlm.msc if wanted.'
