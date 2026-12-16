param([Parameter(Mandatory)][string]$Path)

# Reads GPS via the Windows Property System (works for any format Windows can read metadata from: JPEG, TIFF, HEIC w/ codec, etc.)
Add-Type -AssemblyName PresentationFramework

function Convert-ToDecimal($dms, $ref) {
    if (-not $dms) { return $null }
    $parts = @($dms)
    $d = [double]$parts[0] + [double]$parts[1] / 60 + [double]$parts[2] / 3600
    if ($ref -in 'S', 'W') { $d = -$d }
    [math]::Round($d, 6)
}

$full = (Resolve-Path -LiteralPath $Path).ProviderPath
$shell = New-Object -ComObject Shell.Application
$item = $shell.Namespace((Split-Path $full)).ParseName((Split-Path $full -Leaf))

$lat = Convert-ToDecimal $item.ExtendedProperty('System.GPS.Latitude')  $item.ExtendedProperty('System.GPS.LatitudeRef')
$lon = Convert-ToDecimal $item.ExtendedProperty('System.GPS.Longitude') $item.ExtendedProperty('System.GPS.LongitudeRef')

if ($null -eq $lat -or $null -eq $lon) {
    [System.Windows.MessageBox]::Show("No GPS data found in:`n$full", 'Open in Google Maps', 'OK', 'Information') | Out-Null
    exit 1
}

$inv = [Globalization.CultureInfo]::InvariantCulture
Start-Process ("https://www.google.com/maps?q={0},{1}" -f $lat.ToString($inv), $lon.ToString($inv))
