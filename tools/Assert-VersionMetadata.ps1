param(
    [string]$SourceRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$ExpectedVersion
)

$ErrorActionPreference = 'Stop'
$tocPath = Join-Path $SourceRoot 'BarbaCraft.toc'
$corePath = Join-Path $SourceRoot 'Core.lua'
$changelogPath = Join-Path $SourceRoot 'CHANGELOG.md'
foreach ($path in @($tocPath, $corePath, $changelogPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Version metadata file is missing: $path"
    }
}

$toc = Get-Content -LiteralPath $tocPath -Raw
$core = Get-Content -LiteralPath $corePath -Raw
$changelog = Get-Content -LiteralPath $changelogPath -Raw
$tocMatches = [regex]::Matches($toc, '(?m)^## Version:\s*(\S+)\s*$')
$coreMatches = [regex]::Matches($core, '(?m)^NS\.Version\s*=\s*"([^"]+)"\s*$')
$changelogMatches = [regex]::Matches($changelog, '(?m)^#\s+(0\.5\.0-alpha13-dev\.\d+(?:\.\d+)?)\s*$')
if ($tocMatches.Count -ne 1) { throw "Expected exactly one ## Version field in $tocPath." }
if ($coreMatches.Count -ne 1) { throw "Expected exactly one NS.Version assignment in $corePath." }
if ($changelogMatches.Count -lt 1) { throw "No semantic BarbaCraft version heading found in $changelogPath." }

$tocVersion = $tocMatches[0].Groups[1].Value
$coreVersion = $coreMatches[0].Groups[1].Value
$changelogVersion = $changelogMatches[0].Groups[1].Value
if ($tocVersion -cne $coreVersion -or $tocVersion -cne $changelogVersion) {
    throw "Version mismatch: TOC=$tocVersion, Core.lua=$coreVersion, CHANGELOG.md=$changelogVersion."
}
if ($ExpectedVersion -and $tocVersion -cne $ExpectedVersion) {
    throw "Version mismatch: expected $ExpectedVersion, found $tocVersion."
}
Write-Output "Version metadata consistent: $tocVersion"
