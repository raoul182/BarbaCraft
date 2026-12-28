param([string]$LuaExecutable)
$ErrorActionPreference = 'Stop'
if ($LuaExecutable) {
    if (-not (Test-Path -LiteralPath $LuaExecutable -PathType Leaf)) { throw "Lua interpreter not found: $LuaExecutable" }
    $luaPath = (Resolve-Path -LiteralPath $LuaExecutable).Path
} else {
    $lua = Get-Command lua -ErrorAction SilentlyContinue
    if (-not $lua) { $lua = Get-Command luajit -ErrorAction SilentlyContinue }
    if (-not $lua) { throw 'Lua 5.1-compatible interpreter not found. Install nothing automatically; pass -LuaExecutable with an existing Lua or LuaJIT binary.' }
    $luaPath = $lua.Source
}

$testFiles = @(Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot '.') -Filter 'Test*.lua' -File | Sort-Object Name)
if ($testFiles.Count -ne 34) { throw "Expected 34 Lua test suites for the dev.24.3 compatibility set, found $($testFiles.Count)." }
$repo = Split-Path -Parent $PSScriptRoot
& (Join-Path $PSScriptRoot 'TestReleasePackage.ps1') -RepoRoot $repo
Push-Location $repo
try {
    foreach ($test in $testFiles) {
        & $luaPath $test.FullName
        if ($LASTEXITCODE -ne 0) { throw "Test suite failed: $($test.Name)" }
    }
} finally {
    Pop-Location
}
Write-Output "All $($testFiles.Count) Lua test suites passed."

