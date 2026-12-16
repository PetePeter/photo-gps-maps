# photo-gps-maps

Right-click a photo in Windows Explorer → **Open in Google Maps** → opens the photo's GPS location in your browser.

- No dependencies — uses the Windows Property System to read EXIF GPS.
- Per-user install; admin only for the optional Win11 modern menu.
- Supports .jpg .jpeg .heic .heif .tif .tiff .png .dng (HEIC needs the HEIF Image Extensions from the Store).

## Install
Download the latest `PhotoGpsMaps-x.y.z.zip` from **Releases**, unzip, then in that folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1           # classic menu, no admin
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Modern   # + Windows 11 top-level menu
```
Files are copied to `%LOCALAPPDATA%\PhotoGpsMaps`; you can delete the zip afterwards.

- **Classic** (default): shows on Win10, and on Win11 under **Show more options**. Registry only, no admin.
- **`-Modern`** (Win11): adds the item to the top-level menu. This uses a small shell-extension DLL in a
  **self-signed** sparse package, so the installer asks (UAC) to add the bundled cert `CN=PhotoGpsMaps` to
  `LocalMachine\TrustedPeople`. Only do this if you trust this repo - or build it yourself (below).
  Restart Explorer if it doesn't appear.

## Uninstall
```powershell
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\PhotoGpsMaps\uninstall.ps1"
```

## Build from source
Needs Visual Studio C++ tools and the Windows 10/11 SDK.
```powershell
.\build.ps1          # compiles shell-ext\, packs + signs bin\PhotoGpsMaps.msix with your own self-signed cert
.\install.ps1 -Modern
```
Maintainers: `.\release.ps1 -Version 1.0.0` builds, zips and publishes a GitHub Release (signing key stays local).

## License
MIT
