param(
    [string]$RepositoryRoot = $PSScriptRoot,
    [string]$Build = '1.60.1.71346'
)

$ErrorActionPreference = 'Stop'
$sourceCommit = 'e71b7c8871241cdbdfca149fbffeb488b1cb8dfc'
$uri = "https://raw.githubusercontent.com/JIVESCORP/eg-link-output-wowf/$sourceCommit/data/wowf/$Build/quests.enUS.json"
$dataset = Invoke-RestMethod -Uri $uri -Headers @{ 'User-Agent' = 'BarbaCraft-read-only-catalog-builder' }
if ($dataset.meta.dataset -ne 'quests' -or $dataset.meta.clientBuild -ne $Build) {
    throw "EG Link returned an unexpected dataset or build for $Build."
}

# Only numeric objective relations and attribution are retained. Quest titles and
# localized game text from the source response are deliberately not redistributed.
$sealedCrateIDs = @(248765, 248766, 248767, 248768, 248769, 248770, 248771, 248772, 248773, 248774, 248775, 248776, 248777, 248778, 248779)
$rows = [System.Collections.Generic.List[object]]::new()
foreach ($property in $dataset.quests.PSObject.Properties) {
    $questID = [long]$property.Name
    foreach ($objective in $property.Value.objectives) {
        if ($objective.type -ne 'item' -or $objective.objectId -isnot [long] -or $objective.objectId -le 0 -or
            $objective.amount -isnot [long] -or $objective.amount -le 0) { continue }
        $kind = if ($objective.objectId -ge 264011 -and $objective.objectId -le 264160) {
            'commission'
        } elseif ($sealedCrateIDs -contains $objective.objectId) {
            'crate'
        } else {
            'classic_quest'
        }
        $rows.Add([pscustomobject]@{
            itemID = $objective.objectId
            questID = $questID
            amount = $objective.amount
            objectiveID = $objective.id
            sourceCount = $property.Value.sources
            questType = $property.Value.questType
            kind = $kind
            sourceBuild = $Build
            source = 'EG Link / Efficient Games'
            license = 'CC BY 4.0'
        })
    }
}
if (-not @($rows | Where-Object { $_.itemID -eq 3719 -and $_.questID -eq 565 -and $_.amount -eq 1 }).Count) {
    throw 'The target-build data no longer contains the validated item 3719 / quest 565 relation.'
}
$lines = foreach ($row in ($rows | Sort-Object itemID, questID, objectiveID)) {
    $row | ConvertTo-Json -Compress -Depth 4
}
$output = Join-Path $RepositoryRoot 'docs/research/alpha12-eglink-item-objectives.jsonl'
[System.IO.File]::WriteAllLines($output, [string[]]$lines, [System.Text.UTF8Encoding]::new($false))
Write-Output "Imported $($rows.Count) numeric item objectives from EG Link build $Build."
