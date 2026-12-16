# Installs "Open in Google Maps" for photos into %LOCALAPPDATA%\PhotoGpsMaps.
#   .\install.ps1           classic menu (Win10 / Win11 "Show more options"), no admin
#   .\install.ps1 -Modern   + Win11 modern menu: trusts the bundled self-signed cert (one UAC prompt)
param([switch]$Modern)
$ErrorActionPreference = 'Stop'
$Extensions = '.jpg', '.jpeg', '.heic', '.heif', '.tif', '.tiff', '.png', '.dng'
$Dest = Join-Path $env:LOCALAPPDATA 'PhotoGpsMaps'

$ClassicClsid = '{CABBB5D5-5B43-4A6F-8AF9-0518175EE34A}'   # must match shell-ext\PhotoGpsMaps.cpp

# Unregister the package first so its DLL isn't locked while we overwrite it.
Get-AppxPackage PhotoGpsMaps | Remove-AppxPackage

# --- copy payload ---
New-Item -ItemType Directory -Force "$Dest\assets", "$Dest\bin" | Out-Null
Copy-Item "$PSScriptRoot\Open-InMaps.ps1", "$PSScriptRoot\uninstall.ps1" $Dest -Force
Copy-Item "$PSScriptRoot\assets\icon.ico" "$Dest\assets" -Force
$hasDll = Test-Path "$PSScriptRoot\bin\PhotoGpsMaps.dll"
if ($hasDll) {
    # Explorer may hold the DLL (classic handler); a loaded DLL can be renamed but not overwritten.
    $dll = "$Dest\bin\PhotoGpsMaps.dll"
    Remove-Item "$dll.*.old" -ErrorAction SilentlyContinue
    if (Test-Path $dll) { Rename-Item $dll "PhotoGpsMaps.dll.$(Get-Random).old" }
    Copy-Item "$PSScriptRoot\bin\PhotoGpsMaps.dll", "$PSScriptRoot\bin\PhotoGpsMapsStub.exe",
              "$PSScriptRoot\bin\PhotoGpsMaps.msix", "$PSScriptRoot\bin\PhotoGpsMaps.cer" "$Dest\bin" -Force
}
Get-ChildItem $Dest -Recurse -File | Unblock-File

# --- classic menu ---
# With the DLL: one invocation for the whole selection (ExplorerCommandHandler). Without: per-file command.
if ($hasDll) {
    $clsKey = "HKCU:\Software\Classes\CLSID\$ClassicClsid\InprocServer32"
    New-Item -Path $clsKey -Force | Out-Null
    Set-ItemProperty -Path $clsKey -Name '(default)' -Value "$Dest\bin\PhotoGpsMaps.dll"
    Set-ItemProperty -Path $clsKey -Name 'ThreadingModel' -Value 'Apartment'
}
$psExe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"   # absolute: no search-path planting
# "%1" is safe: Windows file names cannot contain '"', and -File passes args literally (never evaluated).
$cmd = "`"$psExe`" -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Dest\Open-InMaps.ps1`" `"%1`""
foreach ($ext in $Extensions) {
    $key = "HKCU:\Software\Classes\SystemFileAssociations\$ext\shell\OpenInGoogleMaps"
    New-Item -Path "$key\command" -Force | Out-Null
    Set-ItemProperty -Path $key -Name '(default)' -Value 'Open in Google Maps'
    Set-ItemProperty -Path $key -Name 'Icon' -Value "$Dest\assets\icon.ico"
    Set-ItemProperty -Path "$key\command" -Name '(default)' -Value $cmd
    if ($hasDll) {
        Set-ItemProperty -Path $key -Name 'ExplorerCommandHandler' -Value $ClassicClsid
        Set-ItemProperty -Path $key -Name 'MultiSelectModel' -Value 'Player'
    }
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

$thumb = (New-Object Security.Cryptography.X509Certificates.X509Certificate2 (,[IO.File]::ReadAllBytes($cer))).Thumbprint
if (-not (Test-Path "Cert:\LocalMachine\TrustedPeople\$thumb")) {
    Write-Host "Trusting signing certificate $thumb (admin prompt)..."
    # Elevated step gets only base64 data (no path/quote injection), re-checks the thumbprint on the exact
    # bytes it imports (no swap between check and import), and only touches TrustedPeople.
    $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($cer))
    $elevated = @"
`$c = New-Object Security.Cryptography.X509Certificates.X509Certificate2 (,[Convert]::FromBase64String('$b64'))
if (`$c.Thumbprint -ne '$thumb') { exit 1 }
`$s = New-Object Security.Cryptography.X509Certificates.X509Store 'TrustedPeople', 'LocalMachine'
`$s.Open('ReadWrite'); `$s.Add(`$c); `$s.Close()
"@
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($elevated))
    Start-Process $psExe -Verb RunAs -Wait -ArgumentList '-NoProfile', '-EncodedCommand', $enc
    if (-not (Test-Path "Cert:\LocalMachine\TrustedPeople\$thumb")) { throw 'Certificate was not trusted; modern menu not installed.' }
}
Add-AppxPackage -Path $msix -ExternalLocation $Dest
Write-Host 'Modern menu installed. Restart Explorer if it does not appear.'
