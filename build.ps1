# Builds the Win11 modern-menu extension: DLL + stub exe -> bin\, signed sparse package -> bin\PhotoGpsMaps.msix (+ .cer).
# Needs: Visual Studio C++ tools, Windows 10/11 SDK.
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$src = Join-Path $root 'shell-ext'
$bin = Join-Path $root 'bin'
$Subject = 'CN=PhotoGpsMaps'   # must match Publisher in AppxManifest.xml
New-Item -ItemType Directory -Force $bin | Out-Null

# --- compile ---
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * `
      -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { throw 'Visual Studio C++ tools not found.' }
$vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
$cl = 'cl /nologo /O2 /EHsc /std:c++17 /DUNICODE /D_UNICODE'
cmd /c "`"$vcvars`" >nul && cd /d `"$bin`" && $cl /LD `"$src\PhotoGpsMaps.cpp`" /link /DEF:`"$src\exports.def`" shlwapi.lib ole32.lib shell32.lib /OUT:PhotoGpsMaps.dll && $cl `"$src\Stub.cpp`" /link /SUBSYSTEM:WINDOWS /OUT:PhotoGpsMapsStub.exe"
if ($LASTEXITCODE) { throw 'Compile failed.' }
Remove-Item "$bin\*.obj", "$bin\*.exp", "$bin\*.lib" -ErrorAction SilentlyContinue

# --- pack ---
$sdk = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\10.*\x64\makeappx.exe" |
       Sort-Object { [version]$_.Directory.Parent.Name } | Select-Object -Last 1 -ExpandProperty Directory
if (-not $sdk) { throw 'Windows SDK (makeappx) not found.' }
$pkg = Join-Path $bin 'pkg'
Remove-Item $pkg -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $pkg | Out-Null
Copy-Item "$src\AppxManifest.xml" $pkg
Copy-Item "$src\Assets" $pkg -Recurse
$msix = Join-Path $bin 'PhotoGpsMaps.msix'
& "$($sdk.FullName)\makeappx.exe" pack /d $pkg /p $msix /nv /o | Out-Null
if ($LASTEXITCODE) { throw 'makeappx failed.' }

# --- sign (self-signed cert, reused across builds) ---
$cert = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Subject -eq $Subject -and $_.NotAfter -gt (Get-Date) } | Select-Object -First 1
if (-not $cert) {
    $cert = New-SelfSignedCertificate -Type Custom -Subject $Subject -KeyUsage DigitalSignature -FriendlyName 'Photo GPS Maps' `
        -CertStoreLocation Cert:\CurrentUser\My -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
}
Export-Certificate -Cert $cert -FilePath (Join-Path $bin 'PhotoGpsMaps.cer') | Out-Null
& "$($sdk.FullName)\signtool.exe" sign /fd SHA256 /sha1 $cert.Thumbprint /s My $msix | Out-Null
if ($LASTEXITCODE) { throw 'signtool failed.' }
Write-Host "Built $msix"
