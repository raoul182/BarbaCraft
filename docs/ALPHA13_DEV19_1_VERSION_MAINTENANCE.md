# BarbaCraft 0.5.0-alpha13-dev.19.1 — maintenance des métadonnées

La dev.19 publiée avait deux chaînes de version différentes : le TOC indiquait `0.5.0-alpha13-dev.18`, tandis que `Core.lua` indiquait `0.5.0-alpha13-dev.19`. La dev.19.1 harmonise les deux en `0.5.0-alpha13-dev.19.1`.

## Conséquences sur les données

Le numéro de version de l'addon n'est pas consulté par la migration bancaire. `BarbaCraftDB` est déclarée en SavedVariables par personnage; `Bank.lua` conserve un schéma de données `2`. Les décisions de migration reposent sur ce schéma, l'identité personnage/royaume/GUID et la validité du snapshot, pas sur `NS.Version`. Le changement de version n'efface ni ne transforme les SavedVariables.

## Garde-fou de distribution

`tools/Assert-VersionMetadata.ps1` compare les versions du TOC, de `Core.lua` et du premier titre du CHANGELOG; il accepte aussi une version attendue fournie par l'appelant. `tests/run-tests.ps1` exécute ce contrôle avant les suites Lua. `tools/New-ReleaseArchive.ps1` l'exécute avant la création du ZIP et refuse de générer une archive si les métadonnées ne concordent pas.

## Portée

Aucune logique métier, migration, calcul, interaction ou présentation graphique n'a été modifiée. La version installée nécessite toujours une validation en jeu pour le rendu et le taint.
