param([string]$Status = "Development prerelease; in-game validation pending")
$ErrorActionPreference = 'Stop'

$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$tocPath = Join-Path $repo 'BarbaCraft.toc'
$corePath = Join-Path $repo 'Core.lua'
$toc = Get-Content -LiteralPath $tocPath -Raw
$core = Get-Content -LiteralPath $corePath -Raw
$tocVersion = [regex]::Match($toc, '(?m)^## Version:\s*(\S+)').Groups[1].Value
$coreVersion = [regex]::Match($core, 'NS\.Version\s*=\s*"([^"]+)"').Groups[1].Value
if ([string]::IsNullOrWhiteSpace($tocVersion) -or $tocVersion -ne $coreVersion) {
    throw "Version mismatch: TOC='$tocVersion', Core='$coreVersion'."
}
if ($tocVersion -notmatch '^0\.5\.0-alpha13-dev\.\d+(?:\.\d+)?$') { throw "Unexpected development version '$tocVersion'." }

$files = @('BarbaCraft.toc')
foreach ($line in ($toc -split "`r?`n")) {
    $item = $line.Trim()
    if ($item -and -not $item.StartsWith('##') -and -not $item.StartsWith('#')) { $files += $item.Replace('/', '\') }
}
# These files are runtime or redistribution dependencies of the add-on.
$files += @('Data\Fonts\Barlow-Italic.ttf', 'Data\Fonts\Barlow-OFL.txt', 'Data\LIBPROFESSIONDB-LICENSE.txt')
$files = @($files | Select-Object -Unique)
$rootPrefix = $repo.TrimEnd('\') + '\'
foreach ($relative in $files) {
    $full = [System.IO.Path]::GetFullPath((Join-Path $repo $relative))
    if (-not $full.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "Path escapes project: $relative" }
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { throw "Required package file is missing: $relative" }
}

$dist = Join-Path $repo 'dist'
New-Item -ItemType Directory -Path $dist -Force | Out-Null
$archiveName = "BarbaCraft_$tocVersion.zip"
$archivePath = Join-Path $dist $archiveName
$manifestPath = Join-Path $dist "BarbaCraft_$tocVersion.sha256.json"
if ((Test-Path -LiteralPath $archivePath) -or (Test-Path -LiteralPath $manifestPath)) {
    throw "Refusing to overwrite an existing archive or manifest for '$tocVersion'."
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$stream = [System.IO.File]::Open($archivePath, [System.IO.FileMode]::CreateNew)
try {
    $zip = [System.IO.Compression.ZipArchive]::new($stream, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($relative in $files) {
            $entryName = ('BarbaCraft/' + $relative.Replace('\', '/'))
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $zip, (Join-Path $repo $relative), $entryName,
                [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
        }
    } finally { $zip.Dispose() }
} finally { $stream.Dispose() }

$fileRecords = foreach ($relative in ($files | Sort-Object)) {
    $full = Join-Path $repo $relative
    [ordered]@{
        path = 'BarbaCraft/' + $relative.Replace('\', '/')
        sha256 = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash.ToUpperInvariant()
        size = (Get-Item -LiteralPath $full).Length
    }
}
$zipHash = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToUpperInvariant()
$manifest = [ordered]@{
    version = $tocVersion
    status = $Status
    archiveSha256 = $zipHash
    files = @($fileRecords)
}
$manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifestPath -Encoding utf8

$check = [System.IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    if ($check.Entries.Count -ne $files.Count) { throw "Archive entry count mismatch: $($check.Entries.Count) != $($files.Count)." }
    $entryNames = @{}
    foreach ($entry in $check.Entries) {
        if (-not $entry.FullName.StartsWith('BarbaCraft/', [System.StringComparison]::Ordinal)) { throw "Unexpected ZIP root: $($entry.FullName)" }
        $entryNames[$entry.FullName] = $true
    }
    foreach ($relative in $files) {
        $entryName = 'BarbaCraft/' + $relative.Replace('\', '/')
        if (-not $entryNames.ContainsKey($entryName)) { throw "Required package entry is missing: $entryName" }
    }
} finally { $check.Dispose() }

[pscustomobject]@{
    Version = $tocVersion
    Files = $files.Count
    Archive = $archivePath
    ArchiveSha256 = $zipHash
    Manifest = $manifestPath
}
