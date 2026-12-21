# BarbaCraft 0.5.0-alpha13-dev.17 — plafonds de métier et panneau marchand

## Base et restauration

- Base de travail : commit GitHub `80ee381adca8e57ea694da974e7c8145141da382` (dev.16 publiée).
- La dev.16 publiée reste le point de restauration immuable; son ZIP vérifié a pour empreinte `EB373607C34CD04B381EA75E2FBB3575F662EF3C4049C0A54977EA8C3E9D6870`.

## Progression effective

La contradiction observée au Secourisme 225 venait de deux raccourcis dans `ComponentUtility.lua` : `ClassifyComponentRecipePotential` et `FormatComponentRecipeProgression` retournaient gris dès que `skill >= skillCap`, avant d'examiner la difficulté propre à la recette. Le plafond de rang était donc confondu avec le seuil gris de la recette.

La dev.17 fait passer le résumé, le classement et le texte de détail par `EvaluateComponentRecipeProgression`. Une recette apprise, accessible et encore colorée au rang maximum reçoit l'état distinct `capped`; une recette dont son propre seuil gris est franchi reste `gray`. Les états de données incohérents ou inconnus ne deviennent pas des absences de progression. Le tri conserve orange, jaune, vert, plafond atteint, gris, inaccessible et indéterminé.

Le test reproduit l'exemple connu : bandage épais en soie (recette 7929, seuil gris 240) à 225/225, comparé au bandage en soie (recette 7928, seuil gris 210). Le premier est affiché avant le second et le résumé précise que le rang supérieur doit être appris. Lorsque le plafond est relevé et les seuils vérifiés, le détail reprend le rang actuel et le seuil de couleur suivant. La formulation n'affirme pas qu'une série de fabrications donnera forcément un point à chaque fois.

Les métiers non pratiqués utilisent une phrase directe « Ce composant est utilisé en [métier]. » Le nom du skill-line 129 est affiché comme « Secourisme ».

## Panneau marchand

Les cadres principaux sont déjà ancrés à `CraftingPage` et `SchematicForm`. La texture d'ornement `common-insideframe` était en revanche demandée avec `useAtlasSize = true` et n'avait pas de points d'ancrage : `SetAtlas` demande alors les dimensions intrinsèques de l'atlas, ce qui peut dépasser le panneau responsive. Elle est maintenant ancrée aux quatre coins du panneau et étirée dans ses dimensions réelles; les panneaux et leur logique n'ont pas été reconstruits ni redimensionnés arbitrairement.

## Contrôles

- 26 suites Lua passent sous LuaJIT.
- Syntaxe Lua vérifiée pour les 53 fichiers; `git diff --check` propre.
- Les captures réelles, l'affichage du panneau marchand, les calculs avec le build en jeu et l'absence de taint ne sont pas prouvés par les tests automatisés; ils restent à valider dans WoW.
- Aucune installation automatique. Les calculs de banque, caisses, commissions, restrictions de livraison et récompenses n'ont pas été validés en jeu dans cette étape.
