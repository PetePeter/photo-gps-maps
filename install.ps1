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
Write-Host "Installed for: $($Extensions -join ', ')"
Write-Host "Script path: $script (don't move it, or re-run install.ps1)"
