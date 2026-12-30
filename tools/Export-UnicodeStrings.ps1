param(
    [Parameter(Mandatory)]
    [string] $Path,
    [int] $MinLength = 6,
    [string] $OutFile
)

if (-not (Test-Path -LiteralPath $Path)) {
    Write-Error "File not found: $Path"
    exit 1
}

$bytes = [System.IO.File]::ReadAllBytes($Path)
$sha = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
$results = [System.Collections.Generic.HashSet[string]]::new()

function Add-StringsFromAscii([byte[]] $buf, [int] $min) {
    $sb = [System.Text.StringBuilder]::new()
    for ($i = 0; $i -lt $buf.Length; $i++) {
        $b = $buf[$i]
        if ($b -ge 0x20 -and $b -le 0x7E) {
            [void]$sb.Append([char]$b)
        }
        else {
            if ($sb.Length -ge $min) { [void]$results.Add($sb.ToString()) }
            $sb.Clear() | Out-Null
        }
    }
    if ($sb.Length -ge $min) { [void]$results.Add($sb.ToString()) }
}

function Add-StringsFromUtf16([byte[]] $buf, [int] $min) {
    $sb = [System.Text.StringBuilder]::new()
    for ($i = 0; $i -lt $buf.Length - 1; $i += 2) {
        $ch = [BitConverter]::ToUInt16($buf, $i)
        if ($ch -ge 0x20 -and $ch -le 0x7E) {
            [void]$sb.Append([char]$ch)
        }
        else {
            if ($sb.Length -ge $min) { [void]$results.Add($sb.ToString()) }
            $sb.Clear() | Out-Null
        }
    }
    if ($sb.Length -ge $min) { [void]$results.Add($sb.ToString()) }
}

Add-StringsFromAscii $bytes $MinLength
Add-StringsFromUtf16 $bytes $MinLength

$sorted = $results | Sort-Object
$header = "# Strings from: $Path`n# SHA256: $sha`n# Count: $($sorted.Count)`n"

if ($OutFile) {
    $header + ($sorted -join "`n") | Set-Content -LiteralPath $OutFile -Encoding UTF8
    Write-Host "Wrote $($sorted.Count) strings to $OutFile"
}
else {
    Write-Host $header
    $sorted | ForEach-Object { Write-Host $_ }
}