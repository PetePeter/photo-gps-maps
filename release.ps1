# Builds, zips and publishes a GitHub Release. Runs locally so the signing key never leaves this machine.
#   .\release.ps1 -Version 1.0.0
param([Parameter(Mandatory)][string]$Version)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
if (git -C $root status --porcelain) { throw 'Working tree not clean - commit first.' }

& "$root\build.ps1"

$stage = Join-Path $root "bin\release\PhotoGpsMaps"
Remove-Item (Split-Path $stage) -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$stage\assets", "$stage\bin" | Out-Null
Copy-Item "$root\install.ps1", "$root\uninstall.ps1", "$root\Open-InMaps.ps1", "$root\README.md", "$root\LICENSE" $stage
Copy-Item "$root\assets\icon.ico" "$stage\assets"
Copy-Item "$root\bin\PhotoGpsMaps.dll", "$root\bin\PhotoGpsMapsStub.exe", "$root\bin\PhotoGpsMaps.msix", "$root\bin\PhotoGpsMaps.cer" "$stage\bin"

$zip = Join-Path $root "bin\PhotoGpsMaps-$Version.zip"
Compress-Archive -Path $stage -DestinationPath $zip -Force

$thumb = (New-Object Security.Cryptography.X509Certificates.X509Certificate2 "$root\bin\PhotoGpsMaps.cer").Thumbprint
$notes = @"
Unzip, then in PowerShell from the unzipped folder:

``````powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1           # classic menu, no admin
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Modern   # + Win11 top-level menu (trusts self-signed cert, UAC)
``````

Signing certificate thumbprint (``-Modern`` only): ``$thumb``
"@
gh release create "v$Version" $zip --repo (gh repo view --json nameWithOwner -q .nameWithOwner) --title "v$Version" --notes $notes
