param(
    [Parameter(Mandatory = $true)][string]$Version,
    [string]$SourceRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$OutputDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) 'dist')
)

$ErrorActionPreference = 'Stop'
$SourceRoot = (Resolve-Path -LiteralPath $SourceRoot).Path
& (Join-Path $PSScriptRoot 'Assert-VersionMetadata.ps1') -SourceRoot $SourceRoot -ExpectedVersion $Version

$tocPath = Join-Path $SourceRoot 'BarbaCraft.toc'
$tocFiles = @(Get-Content -LiteralPath $tocPath | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
$packagePaths = @('BarbaCraft.toc') + $tocFiles + @(
    'Data\LIBPROFESSIONDB-LICENSE.txt',
    'Data\Fonts\Barlow-Italic.ttf',
    'Data\Fonts\Barlow-OFL.txt'
)
$packagePaths = @($packagePaths | ForEach-Object { $_.Replace('/', '\') } | Select-Object -Unique)
if ($packagePaths.Count -ne 28) { throw "Expected 28 package files, found $($packagePaths.Count). Review the TOC and distribution assets." }
foreach ($relativePath in $packagePaths) {
    if ([IO.Path]::IsPathRooted($relativePath) -or $relativePath.Split('\') -contains '..') {
        throw "Unsafe package path: $relativePath"
    }
    if (-not (Test-Path -LiteralPath (Join-Path $SourceRoot $relativePath) -PathType Leaf)) {
        throw "Package source file is missing: $relativePath"
    }
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveName = "BarbaCraft_$Version.zip"
$archivePath = Join-Path $OutputDirectory $archiveName
$manifestPath = Join-Path $OutputDirectory "BarbaCraft_$Version.sha256.json"
if ((Test-Path -LiteralPath $archivePath) -or (Test-Path -LiteralPath $manifestPath)) {
    throw "Distribution output already exists: $archivePath or $manifestPath"
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$fileRecords = @()
$fileStream = [IO.File]::Open($archivePath, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
try {
    $archive = [IO.Compression.ZipArchive]::new($fileStream, [IO.Compression.ZipArchiveMode]::Create, $true)
    try {
        foreach ($relativePath in $packagePaths) {
            $sourcePath = Join-Path $SourceRoot $relativePath
            $entryName = 'BarbaCraft/' + $relativePath.Replace('\', '/')
            $entry = $archive.CreateEntry($entryName, [IO.Compression.CompressionLevel]::Optimal)
            $entryStream = $entry.Open()
            $inputStream = [IO.File]::OpenRead($sourcePath)
            try { $inputStream.CopyTo($entryStream) }
            finally { $inputStream.Dispose(); $entryStream.Dispose() }
            $fileRecords += [pscustomobject]@{
                path = $entryName
                sha256 = (Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash.ToUpperInvariant()
            }
        }
    } finally { $archive.Dispose() }
} finally { $fileStream.Dispose() }

$archiveHash = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToUpperInvariant()
$manifest = [ordered]@{ version = $Version; archiveSha256 = $archiveHash; files = $fileRecords }
$manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifestPath -Encoding utf8

$checkArchive = [IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    if ($checkArchive.Entries.Count -ne $fileRecords.Count) { throw 'Archive entry count does not match the manifest.' }
    foreach ($record in $fileRecords) {
        $entry = $checkArchive.GetEntry($record.path)
        if ($null -eq $entry) { throw "Archive entry missing: $($record.path)" }
        $entryStream = $entry.Open()
        $sha = [Security.Cryptography.SHA256]::Create()
        try { $entryHash = ([BitConverter]::ToString($sha.ComputeHash($entryStream))).Replace('-', '') }
        finally { $sha.Dispose(); $entryStream.Dispose() }
        if ($entryHash -ne $record.sha256) { throw "Archive content mismatch: $($record.path)" }
    }
} finally { $checkArchive.Dispose() }

Write-Output "Archive created: $archivePath"
Write-Output "Manifest created: $manifestPath"
Write-Output "Archive SHA-256: $archiveHash"
Write-Output "Verified entries: $($fileRecords.Count)"
