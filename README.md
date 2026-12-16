# photo-gps-maps

Right-click a photo in Windows Explorer → **Open in Google Maps** → opens the photo's GPS location in your browser.

- No dependencies — uses the Windows Property System to read EXIF GPS.
- Per-user install, no admin required.
- Supports .jpg .jpeg .heic .heif .tif .tiff .png .dng (HEIC needs the HEIF Image Extensions from the Store).

On Windows 11 the entry is under **Show more options** (or Shift+Right-click).

## Install
```powershell
git clone <this repo>
powershell -ExecutionPolicy Bypass -File .\install.ps1
```
Keep the folder where it is; the menu entry points at `Open-InMaps.ps1`.

## Uninstall
```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

## License
MIT
