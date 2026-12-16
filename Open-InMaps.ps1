# Opens a photo's GPS location in Google Maps.
param(
    [Parameter(Mandatory)][string]$Path,
    [switch]$NoOpen   # print the URL instead of opening it (testing)
)
Add-Type -AssemblyName PresentationFramework
$inv = [Globalization.CultureInfo]::InvariantCulture

# Returns a plain invariant decimal string or $null. Metadata is untrusted: anything that isn't
# a finite number within $limit degrees is rejected, so only digits/'-'/'.' can reach the URL.
function Convert-ToDecimal($dms, $ref, $limit) {
    try {
        $p = @($dms)
        if ($p.Count -ne 3) { return $null }
        $d = [double]$p[0] + [double]$p[1] / 60 + [double]$p[2] / 3600
    } catch { return $null }
    if ([double]::IsNaN($d) -or [double]::IsInfinity($d) -or [math]::Abs($d) -gt $limit) { return $null }
    if ($ref -in 'S', 'W') { $d = -$d }
    [math]::Round($d, 6).ToString('0.######', $inv)
}

# -LiteralPath: names with [ ] ` $ ; ' are data, never wildcards or code.
# GPS is read via the Windows Property System (any format Windows has a metadata handler for).
$lat = $lon = $null
$full = (Resolve-Path -LiteralPath $Path -ErrorAction SilentlyContinue).ProviderPath
if ($full -and (Test-Path -LiteralPath $full -PathType Leaf)) {
    $item = (New-Object -ComObject Shell.Application).Namespace([IO.Path]::GetDirectoryName($full)).ParseName([IO.Path]::GetFileName($full))
    if ($item) {
        $lat = Convert-ToDecimal $item.ExtendedProperty('System.GPS.Latitude')  $item.ExtendedProperty('System.GPS.LatitudeRef')  90
        $lon = Convert-ToDecimal $item.ExtendedProperty('System.GPS.Longitude') $item.ExtendedProperty('System.GPS.LongitudeRef') 180
    }
}

if ($null -eq $lat -or $null -eq $lon) {
    $msg = "No GPS data found in:`n$Path"
    if ($NoOpen) { Write-Host $msg } else { [System.Windows.MessageBox]::Show($msg, 'Open in Google Maps', 'OK', 'Information') | Out-Null }
    exit 1
}

$url = "https://www.google.com/maps?q=$lat,$lon"
if ($NoOpen) { $url } else { Start-Process $url }
