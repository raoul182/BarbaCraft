param(
    [Parameter(Mandatory = $true)][string]$RepoRoot,
    [string]$ArchivePath,
    [string]$ManifestPath
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$repo = (Resolve-Path -LiteralPath $RepoRoot).Path
$tocPath = Join-Path $repo 'BarbaCraft.toc'
$corePath = Join-Path $repo 'Core.lua'
if (-not (Test-Path -LiteralPath $tocPath -PathType Leaf)) { throw 'Required package root file BarbaCraft.toc is missing.' }
$toc = Get-Content -LiteralPath $tocPath -Raw
$core = Get-Content -LiteralPath $corePath -Raw
$tocVersion = [regex]::Match($toc, '(?m)^## Version:\s*(\S+)').Groups[1].Value
$coreVersion = [regex]::Match($core, 'NS\.Version\s*=\s*"([^"]+)"').Groups[1].Value
if ([string]::IsNullOrWhiteSpace($tocVersion) -or $tocVersion -ne $coreVersion) {
    throw "Version mismatch: TOC='$tocVersion', Core='$coreVersion'."
}

$tocFiles = @()
foreach ($line in ($toc -split "`r?`n")) {
    $item = $line.Trim()
    if ($item -and -not $item.StartsWith('##') -and -not $item.StartsWith('#')) {
        $tocFiles += $item.Replace('/', '\')
    }
}
$requiredResources = @('Data\Fonts\Barlow-Italic.ttf', 'Data\Fonts\Barlow-OFL.txt', 'Data\LIBPROFESSIONDB-LICENSE.txt')
$obsoleteModules = @('CampfireView.lua', 'ProfessionFilters.lua')
foreach ($obsolete in $obsoleteModules) {
    if ($tocFiles -contains $obsolete) { throw "Retired dev.23 module is still referenced by TOC: $obsolete" }
    if (Test-Path -LiteralPath (Join-Path $repo $obsolete) -PathType Leaf) { throw "Retired dev.23 module remains in source: $obsolete" }
}
if ($tocFiles -notcontains 'UnlearnedRecipes.lua') { throw 'Native unlearned-recipe integration is not referenced by the TOC.' }
$expected = @('BarbaCraft.toc') + $tocFiles + $requiredResources
$expected = @($expected | Select-Object -Unique)
$rootPrefix = $repo.TrimEnd('\') + '\'
foreach ($relative in $expected) {
    $full = [System.IO.Path]::GetFullPath((Join-Path $repo $relative))
    if (-not $full.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "Package path escapes the repository: $relative" }
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { throw "Required package file is missing: $relative" }
}

if ([string]::IsNullOrWhiteSpace($ArchivePath)) {
    $ArchivePath = Join-Path (Join-Path $repo 'dist') "BarbaCraft_$tocVersion.zip"
}
if (Test-Path -LiteralPath $ArchivePath -PathType Leaf) {
    if ([string]::IsNullOrWhiteSpace($ManifestPath)) {
        $ManifestPath = [System.IO.Path]::ChangeExtension($ArchivePath, '.sha256.json')
    }
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "Package manifest is missing: $ManifestPath" }
    $manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
    if ($manifest.version -ne $tocVersion) { throw "Manifest version '$($manifest.version)' differs from '$tocVersion'." }
    $archiveSha = (Get-FileHash -LiteralPath $ArchivePath -Algorithm SHA256).Hash.ToUpperInvariant()
    if ($archiveSha -ne $manifest.archiveSha256.ToUpperInvariant()) { throw 'Archive SHA-256 does not match its manifest.' }
    $zip = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $ArchivePath).Path)
    try {
        if ($zip.Entries.Count -ne $expected.Count) { throw "Archive has $($zip.Entries.Count) files; expected $($expected.Count)." }
        $entries = @{}
        foreach ($entry in $zip.Entries) {
            if (-not $entry.FullName.StartsWith('BarbaCraft/', [System.StringComparison]::Ordinal)) { throw "Unexpected ZIP root: $($entry.FullName)" }
            $entries[$entry.FullName] = $entry
        }
        if (-not $entries.ContainsKey('BarbaCraft/BarbaCraft.toc')) { throw 'Archive is missing BarbaCraft/BarbaCraft.toc.' }
        if ($manifest.files.Count -ne $expected.Count) { throw "Manifest has $($manifest.files.Count) records; expected $($expected.Count)." }
        foreach ($relative in $expected) {
            $entryName = 'BarbaCraft/' + $relative.Replace('\', '/')
            if (-not $entries.ContainsKey($entryName)) { throw "Archive is missing required TOC/resource entry: $entryName" }
            $record = @($manifest.files | Where-Object { $_.path -eq $entryName })
            if ($record.Count -ne 1) { throw "Manifest must contain exactly one record for $entryName." }
            $stream = $entries[$entryName].Open()
            try {
                $sha = [System.Security.Cryptography.SHA256]::Create()
                try { $actual = ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-', '') }
                finally { $sha.Dispose() }
            } finally { $stream.Dispose() }
            if ($actual -ne $record[0].sha256.ToUpperInvariant()) { throw "File hash mismatch: $entryName" }
        }
    } finally { $zip.Dispose() }
    Write-Output "Release package test passed: TOC + $($tocFiles.Count) TOC references + $($requiredResources.Count) required resources; $($expected.Count) archive entries verified."
} else {
    Write-Output "Release package source test passed: TOC + $($tocFiles.Count) references + $($requiredResources.Count) resources exist; Core/TOC version is $tocVersion."
}
