$ErrorActionPreference = 'Stop'
$lua = Get-Command lua -ErrorAction SilentlyContinue
if (-not $lua) { throw 'Lua 5.1-compatible interpreter not found. Install nothing automatically; run the test files with your existing Lua interpreter.' }

$testFiles = @(Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot '.') -Filter 'Test*.lua' -File | Sort-Object Name)
if ($testFiles.Count -ne 14) { throw "Expected 14 test suites, found $($testFiles.Count)." }
$repo = Split-Path -Parent $PSScriptRoot
Push-Location $repo
try {
    foreach ($test in $testFiles) {
        & $lua.Source $test.FullName
        if ($LASTEXITCODE -ne 0) { throw "Test suite failed: $($test.Name)" }
    }
} finally {
    Pop-Location
}
Write-Output "All $($testFiles.Count) Lua test suites passed."
