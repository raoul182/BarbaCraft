param([string]$RepositoryRoot = $PSScriptRoot)
$ErrorActionPreference = 'Stop'

$objectivePath = Join-Path $RepositoryRoot 'docs/research/alpha12-eglink-item-objectives.jsonl'
$partialPath = Join-Path $RepositoryRoot 'docs/research/alpha12-partial-commission-links.jsonl'
foreach ($path in @($objectivePath, $partialPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required public input is missing: $path" }
}

$objectives = @(Get-Content -LiteralPath $objectivePath | Where-Object { $_ } | ForEach-Object { $_ | ConvertFrom-Json })
$build = '1.60.1.71346'
$classicObjectives = @($objectives | Where-Object {
    $_.kind -eq 'classic_quest' -and $_.sourceBuild -eq $build -and
    $_.itemID -is [long] -and $_.itemID -gt 0
})
$classicItemIDs = @($classicObjectives.itemID | Sort-Object -Unique)
$questObjectivesByItem = @{}
foreach ($group in ($classicObjectives | Group-Object itemID)) {
    $questObjectivesByItem[[int]$group.Name] = @($group.Group | Sort-Object questID | ForEach-Object {
        [pscustomobject]@{
            questID = [int]$_.questID
            amount = if ($_.amount -is [long] -or $_.amount -is [int]) { [int]$_.amount } else { $null }
        }
    })
}
if (-not @($classicObjectives | Where-Object { $_.itemID -eq 3719 -and $_.questID -eq 565 -and $_.amount -eq 1 }).Count) {
    throw 'The verified item 3719 / quest 565 relation is missing from the public input.'
}

$directByCommission = @{}
$commissionRequests = [System.Collections.Generic.List[object]]::new()
foreach ($group in (@($objectives | Where-Object {
    $_.kind -eq 'commission' -and $_.sourceBuild -eq $build
}) | Group-Object questID)) {
    $writItems = @($group.Group | Where-Object { $_.itemID -ge 264011 -and $_.itemID -le 264160 })
    $productItems = @($group.Group | Where-Object { $_.itemID -lt 264011 -or $_.itemID -gt 264160 })
    if ($group.Count -eq 2 -and $writItems.Count -eq 1 -and $productItems.Count -eq 1 -and $productItems[0].amount -gt 0) {
        $directByCommission[[int]$writItems[0].itemID] = [int]$productItems[0].itemID
        $commissionRequests.Add([pscustomobject]@{
            commissionItemID = [int]$writItems[0].itemID
            productItemID = [int]$productItems[0].itemID
            quantity = [int]$productItems[0].amount
            confidence = 'direct'
        })
    }
}

$commissionMap = @{}
foreach ($id in $directByCommission.Keys) { $commissionMap[[int]$id] = [int]$directByCommission[$id] }
$partialLinks = @(Get-Content -LiteralPath $partialPath | Where-Object { $_ } | ForEach-Object { $_ | ConvertFrom-Json })
foreach ($link in $partialLinks) {
    if ($link.build -ne $build -or $link.confidence -ne 'partial_exact_item_name_and_unique_client_recipe' -or
        $link.quantity -ne $null -or $link.commissionItemID -lt 264011 -or $link.commissionItemID -gt 264160 -or
        $link.productItemID -le 0 -or $link.recipeSpellID -le 0) { throw 'A partial commission link failed validation.' }
    if (-not $commissionMap.ContainsKey([int]$link.commissionItemID)) {
        $commissionMap[[int]$link.commissionItemID] = [int]$link.productItemID
        $commissionRequests.Add([pscustomobject]@{
            commissionItemID = [int]$link.commissionItemID
            productItemID = [int]$link.productItemID
            quantity = $null
            confidence = 'partial'
        })
    }
}

$missing = @(264011..264160 | Where-Object { -not $commissionMap.ContainsKey($_) })
if ($commissionMap.Count -ne 150 -or $missing.Count) { throw "Expected 150 product links; found $($commissionMap.Count)." }

$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('local _, NS = ...')
$lines.Add('')
$lines.Add('-- Generated from Foreverhead alpha11 research and the EG Link build 1.60.1.71346 quest objectives dataset.')
$lines.Add('-- Commission links use direct item objectives where available; exact-name/client-recipe fallbacks are used only for missing objective rows.')
$lines.Add('-- Quest objective index: Data from Efficient Games, licensed CC BY 4.0; see docs/research/ALPHA12_DATA_SOURCES.md.')
$lines.Add('NS.RecipeDemandData = {')
$lines.Add('    schemaVersion = 2,')
$lines.Add('    build = "1.60.1.71346",')
$lines.Add('    classicQuestItems = {')
foreach ($itemID in $classicItemIDs) { $lines.Add(('        [{0}] = true,' -f $itemID)) }
$lines.Add('    },')
$lines.Add('    questObjectives = {')
foreach ($itemID in ($questObjectivesByItem.Keys | Sort-Object)) {
    $records = @($questObjectivesByItem[$itemID] | ForEach-Object {
        $amount = if ($_.amount -ne $null) { [string]$_.amount } else { 'nil' }
        ('{{ questID = {0}, amount = {1} }}' -f $_.questID, $amount)
    })
    $lines.Add(('        [{0}] = {{ {1} }},' -f $itemID, ($records -join ', ')))
}
$lines.Add('    },')
$lines.Add('    commissions = {')
foreach ($id in ($commissionMap.Keys | Sort-Object)) { $lines.Add(('        [{0}] = {1},' -f $id, $commissionMap[[int]$id])) }
$lines.Add('    },')
$lines.Add('    commissionRequestsByProduct = {')
foreach ($group in ($commissionRequests | Group-Object productItemID | Sort-Object { [int]$_.Name })) {
    $records = @($group.Group | Sort-Object commissionItemID | ForEach-Object {
        $quantity = if ($_.quantity -ne $null) { [string]$_.quantity } else { 'nil' }
        ('{{ commissionItemID = {0}, quantity = {1}, confidence = "{2}" }}' -f $_.commissionItemID, $quantity, $_.confidence)
    })
    $lines.Add(('        [{0}] = {{ {1} }},' -f $group.Name, ($records -join ', ')))
}
$lines.Add('    },')
$lines.Add('}')
$lines.Add('')
$outputPath = Join-Path $RepositoryRoot 'RecipeDemandData.lua'
[System.IO.File]::WriteAllText($outputPath, ($lines -join "`n"), [System.Text.UTF8Encoding]::new($false))
Write-Output "Generated $($classicItemIDs.Count) classic-quest item IDs and $($commissionMap.Count) commission links."
