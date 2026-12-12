param([string]$AndroidResources = (Join-Path $PSScriptRoot '../../Cars365-Android/app/src/main/res'))
$ErrorActionPreference = 'Stop'
function Read-Copy([string]$folder) {
    $copy = @{}
    foreach ($file in Get-ChildItem -LiteralPath (Join-Path $AndroidResources $folder) -Filter '*.xml') {
        [xml]$xml = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
        foreach ($entry in $xml.resources.string) {
            if ($null -eq $entry.name) { continue }
            $copy[[string]$entry.name] = ([string]$entry.InnerText).Replace("\'", "'").Replace('\n', "`n").Replace('\"', '"')
        }
    }
    return ,$copy
}
$english = Read-Copy 'values'
$root = Split-Path $PSScriptRoot
foreach ($item in @(@('en','values'), @('hi','values-hi'), @('te','values-te'))) {
    $translated = Read-Copy $item[1]
    $pairs = @{}
    $named = @{}
    foreach ($key in $english.Keys) {
        $value = if ($translated.ContainsKey($key)) { $translated[$key] } else { $english[$key] }
        $named[$key] = $value
        if (!$english[$key].Contains('%')) { $pairs[$english[$key]] = $value }
    }
    $overlay = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'ios-copy.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($entry in $overlay.PSObject.Properties) {
        $pairs[$entry.Name] = if ($item[0] -eq 'en') { $entry.Name } else { $entry.Value.($item[0]) }
    }
    $folder = Join-Path $root ('iosApp/Resources/' + $item[0] + '.lproj')
    [void](New-Item -ItemType Directory -Path $folder -Force)
    $lines = foreach ($key in ($pairs.Keys | Sort-Object)) {
        [regex]::Replace((($key | ConvertTo-Json -Compress) + ' = ' + ($pairs[$key] | ConvertTo-Json -Compress) + ';'), '\\u([0-9a-fA-F]{4})', '\U$1')
    }
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [IO.File]::WriteAllText((Join-Path $folder 'Localizable.strings'), (($lines -join "`n") + "`n"), $encoding)
    [IO.File]::WriteAllText((Join-Path $folder 'AndroidCopy.json'), ($named | ConvertTo-Json -Depth 3), $encoding)
    Write-Output ($item[0] + ': ' + $pairs.Count + ' Android copy entries')
}

