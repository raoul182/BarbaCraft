# Correctif de compatibilité alpha13-dev.2

## Client et sources consultées

- Build installé au moment du correctif : WoW Forever `1.60.1.71427`, lu dans le champ `Version` de `D:\World of Warcraft\.build.info`.
- Le dump Blizzard Forever consultable le plus récent est `1.60.1.71346` ([WoWBlzCode](https://github.com/reckhou/WoWBlzCode)); il est postérieur au build initial de dev.1 mais ne correspond pas exactement à 71427. Les erreurs rapportées en jeu proviennent directement du client 71427.
- Le client est sur la génération d’interface 16001. La documentation Forever décrit `SKILL_LINES_CHANGED` dans `C_SkillInfo` ([API Forever](https://wowaddons.gg/forever-api/C_SkillInfo)), et `NEW_RECIPE_LEARNED`, `TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE`, `TRADE_SKILL_DATA_SOURCE_CHANGED` et `TRADE_SKILL_CLOSE` dans `C_TradeSkillUI` ([API Forever](https://wowaddons.gg/forever-api/C_TradeSkillUI)).
- `GLOBAL_MOUSE_UP` et `PLAYER_LOGIN` sont des événements système reconnus dans l’export Blizzard. `GLOBAL_MOUSE_UP` fournit le bouton relâché.
- La documentation et les usages Blizzard/Forever indiquent que les callbacks de données d’infobulle passent par `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, callback)`. La migration des scripts d’infobulle retirés vers cette API est décrite dans la [discussion API Blizzard](https://us.forums.blizzard.com/en/wow/t/ontooltipsetitem/1405311) et la [documentation du hook HookScript](https://warcraft.wiki.gg/wiki/API%3AScriptRegion_HookScript).

## Causes exactes

1. `PLAYER_SKILL_UPDATE` n’est pas un événement de WoW Forever. Son enregistrement direct par `ComponentUtilityScanner.lua` échoue immédiatement et empêche le chargement du scanner. Le remplacement adapté est `SKILL_LINES_CHANGED` pour les changements de compétence; `NEW_RECIPE_LEARNED` couvre l’apprentissage d’une recette. Les quatre événements `TRADE_SKILL_*` conservés sont documentés par `C_TradeSkillUI`.
2. `OnTooltipSetItem` n’est pas un script assignable de GameTooltip sur cette génération de client. L’appel `GameTooltip:HookScript("OnTooltipSetItem", ...)` échoue donc avant d’installer le callback. Dev.1 avait en outre posé `__BarbaCraftComponentHook` avant cet appel; après l’erreur, une nouvelle tentative était ignorée. Dev.2 utilise l’API native de post-traitement des données d’infobulle et ne pose le marqueur de hook `OnHide` qu’après un retour `true` de `HookScript`.

## Raccourcis, taint et périmètre

`TooltipUtil.GetDisplayedItem` identifie l’objet affiché sur les clients modernes; le chemin `GetItem` ne sert que de repli quand `TooltipUtil` est absent. `GLOBAL_MOUSE_UP` n’annule ni ne remplace le clic natif. Le détail s’ouvre seulement pour Alt + clic gauche; si Maj est également maintenue, le handler laisse le geste au raccourci natif, notamment l’insertion de lien. Aucun script de bouton natif n’est remplacé et aucune protection du client n’est contournée. La surveillance du taint existante n’est pas modifiée.

La présentation et la conception visuelle sont inchangées. L’icône Hôtel des ventes reste désactivée tant que les données ne permettent pas une conclusion fiable.

## Tests ajoutés

- `TestComponentUtilityEventCompatibility.lua` reproduit le refus de `PLAYER_SKILL_UPDATE`, puis vérifie que le scanner n’enregistre que les événements attendus et utilise les deux événements de remplacement.
- `TestComponentUtilityTooltipCompatibility.lua` reproduit le rejet de `OnTooltipSetItem`, puis vérifie le callback natif, le retour de succès avant le marqueur, l’absence de doublons et Alt/Maj + clic gauche.
