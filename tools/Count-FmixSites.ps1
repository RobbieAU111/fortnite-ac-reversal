param(
    [Parameter(Mandatory)]
    [string] $Path
)

if (-not (Test-Path -LiteralPath $Path)) {
    Write-Error "File not found: $Path"
    exit 1
}

$bytes = [System.IO.File]::ReadAllBytes($Path)
# M1 0xFF51AFD7ED558CCD as LE bytes in image
$pat = [byte[]](0xCD, 0x8C, 0x55, 0xED, 0xD7, 0xAF, 0x51, 0xFF)
$count = 0
$offsets = [System.Collections.Generic.List[int]]::new()
for ($i = 0; $i -le $bytes.Length - $pat.Length; $i++) {
    $ok = $true
    for ($j = 0; $j -lt $pat.Length; $j++) {
        if ($bytes[$i + $j] -ne $pat[$j]) { $ok = $false; break }
    }
    if ($ok) {
        $count++
        if ($offsets.Count -lt 20) { $offsets.Add($i) }
    }
}

$sha = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
Write-Host "File: $Path"
Write-Host "SHA256: $sha"
Write-Host "Size: $($bytes.Length) bytes"
Write-Host "fmix M1 site count: $count"
if ($offsets.Count -gt 0) {
    $offStr = ($offsets | ForEach-Object { '0x{0:X}' -f $_ }) -join ', '
    Write-Host "First offsets (file): $offStr"
}