# Opens photo GPS location(s) in Google Maps.
#   1 photo  -> pin
#   2+ photos -> route through them in date-taken order (Google allows max 10 stops; evenly sampled beyond that)
# Paths come as arguments, or via -ListFile (one path per line; used by the shell extension, deleted after reading).
param(
    [Parameter(Position = 0, ValueFromRemainingArguments)][string[]]$Path,
    [string]$ListFile,
    [switch]$NoOpen   # print the URL instead of opening it (testing)
)
Add-Type -AssemblyName PresentationFramework
$MaxStops = 10
$inv = [Globalization.CultureInfo]::InvariantCulture

if ($ListFile) {
    $Path += Get-Content -LiteralPath $ListFile | Where-Object { $_ }
    Remove-Item -LiteralPath $ListFile -ErrorAction SilentlyContinue
}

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

function Show-Info($msg) {
    if ($NoOpen) { Write-Host $msg } else { [System.Windows.MessageBox]::Show($msg, 'Open in Google Maps', 'OK', 'Information') | Out-Null }
}

# Reads GPS via the Windows Property System (any format Windows has a metadata handler for).
$shell = New-Object -ComObject Shell.Application
$points = foreach ($p in $Path) {
    # -LiteralPath everywhere: names with [ ] * ? ` $ ; ' are data, never wildcards or code.
    $full = (Resolve-Path -LiteralPath $p -ErrorAction SilentlyContinue).ProviderPath
    if (-not $full -or -not (Test-Path -LiteralPath $full -PathType Leaf)) { continue }
    $item = $shell.Namespace([IO.Path]::GetDirectoryName($full)).ParseName([IO.Path]::GetFileName($full))
    if (-not $item) { continue }
    $lat = Convert-ToDecimal $item.ExtendedProperty('System.GPS.Latitude')  $item.ExtendedProperty('System.GPS.LatitudeRef')  90
    $lon = Convert-ToDecimal $item.ExtendedProperty('System.GPS.Longitude') $item.ExtendedProperty('System.GPS.LongitudeRef') 180
    if ($null -ne $lat -and $null -ne $lon) {
        $taken = $item.ExtendedProperty('System.Photo.DateTaken')   # capture time; fall back to file mtime
        if (-not $taken) { $taken = (Get-Item -LiteralPath $full).LastWriteTime }
        [pscustomobject]@{ Coord = "$lat,$lon"; Taken = [datetime]$taken; Name = $full }
    }
}
$points = @($points | Sort-Object Taken, Name)
$skipped = $Path.Count - $points.Count
# Collapse consecutive duplicates (burst shots) so they don't waste route stops.
$prev = $null
$points = @(foreach ($pt in $points) { if ($pt.Coord -ne $prev) { $pt }; $prev = $pt.Coord })

if ($points.Count -eq 0) {
    Show-Info ("No GPS data found in:`n" + ($Path -join "`n"))
    exit 1
}

if ($points.Count -eq 1) {
    $url = "https://www.google.com/maps?q=$($points[0].Coord)"
} else {
    $stops = $points
    if ($points.Count -gt $MaxStops) {  # evenly sample, always keeping first and last
        $stops = 0..($MaxStops - 1) | ForEach-Object { $points[[math]::Round($_ * ($points.Count - 1) / ($MaxStops - 1))] }
    }
    $url = 'https://www.google.com/maps/dir/' + (($stops | ForEach-Object Coord) -join '/')
}

if ($NoOpen) { $url } else { Start-Process $url }

$notes = @()
if ($points.Count -gt $MaxStops) { $notes += "Google Maps routes allow $MaxStops stops: showing $MaxStops of $($points.Count) photos, evenly spaced by date." }
if ($skipped -gt 0) { $notes += "$skipped photo(s) had no GPS data and were skipped." }
if ($notes) { Show-Info ($notes -join "`n`n") }
