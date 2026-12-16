$Extensions = '.jpg', '.jpeg', '.heic', '.heif', '.tif', '.tiff', '.png', '.dng'
foreach ($ext in $Extensions) {
    Remove-Item -Path "HKCU:\Software\Classes\SystemFileAssociations\$ext\shell\OpenInGoogleMaps" -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host 'Uninstalled.'
