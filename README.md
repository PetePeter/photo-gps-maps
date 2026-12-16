# photo-gps-maps

Right-click a photo in Windows Explorer → **Open in Google Maps** → opens the photo's GPS location in your browser.

- No dependencies — uses the Windows Property System to read EXIF GPS.
- Per-user install, no admin required.
- Supports .jpg .jpeg .heic .heif .tif .tiff .png .dng (HEIC needs the HEIF Image Extensions from the Store).

## Install
```powershell
git clone <this repo>
powershell -ExecutionPolicy Bypass -File .\build.ps1     # Win11 modern menu only; needs VS C++ tools + Windows SDK
powershell -ExecutionPolicy Bypass -File .\install.ps1
```
- **Classic menu** (Win10, and Win11 "Show more options"): registry verb, no admin.
- **Win11 modern menu**: `shell-ext/` is a small `IExplorerCommand` DLL registered via a signed sparse package.
  `build.ps1` compiles it and signs with a self-signed cert (`CN=PhotoGpsMaps`); `install.ps1` trusts that cert
  (one UAC prompt) and registers the package with this folder as its external location. Restart Explorer if it doesn't show.
Keep the folder where it is; the menu entry points at `Open-InMaps.ps1`.

## Uninstall
```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

## License
MIT
