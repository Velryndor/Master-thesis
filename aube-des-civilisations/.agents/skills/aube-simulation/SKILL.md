---
name: aube-simulation
description: "Modifier la simulation Godot d’Aube des civilisations, notamment la récolte, les déplacements du villageois, les chaînes de production et les conditions de progression."
---

# Modifier la simulation

Les chemins ci-dessous sont relatifs au dossier contenant `project.godot`. Consulter le [README du projet](../../../README.md) pour distinguer les comportements actuels des versions remplacées.

## Trouver le point de modification

- Lire [catalog.gd](../../../scripts/catalog.gd) pour les ressources, les coûts, les recettes, les déblocages et les objectifs.
- Lire [sim.gd](../../../scripts/sim.gd) pour les opérations et l’état du jeu, notamment `_produce()` et `tick()` pour les recettes, puis leurs appelants dans [main.gd](../../../scripts/main.gd).
- Examiner [world_layout.gd](../../../scripts/world_layout.gd) et [world_view.gd](../../../scripts/world_view.gd) lorsqu’une modification affecte un site, le trajet ou sa représentation.

Faire évoluer les définitions existantes et les opérations de simulation utilisées par le jeu. Une ressource ou une recette ajoutée doit être accessible par ses déblocages et ses producteurs, puis visible dans les écrans concernés.

## Respecter les contrats utiles

L’âge est un indice à partir de zéro. `new_game()` initialise la carte, le campement, les stocks et le villageois. Le jeu courant commence une nouvelle partie à chaque lancement et le bâton de fouille est facultatif. Une demande portant sur une autre fonctionnalité doit conserver ces comportements.

`gather(cell)` réserve et met en file une récolte. `gather_reason` et `gather_amount` fournissent le motif d’échec et l’aperçu utilisés par l’interface. `update_harvest(delta)` fait avancer le trajet, le travail et le retour. Ses événements distinguent la fin du travail et le dépôt au camp. Le stock augmente au dépôt.

Les cibles actives ou en attente sont réservées contre les doublons et les constructions incompatibles. La capacité de stock réservée pour les chargements intervient également dans la production des bâtiments. Préserver la cohérence des ordres, des réservations et des rendements si une action est modifiée.

`deposits` contient les ressources de surface encore visibles. `sites` conserve les emplacements d’origine utilisables pour l’extraction. Une récolte efface sa surface et laisse le site disponible pour le bâtiment prévu.

Les trajets utilisent `AStarGrid2D` avec diagonales sûres et distance euclidienne cumulée. Vérifier l’eau, les coins de berge et le passage par le pont lorsqu’un déplacement change. Les cases du pont restent praticables et libres de construction dans le fonctionnement actuel.

`place`, `craft`, `demolish` et `advance` réalisent leurs vérifications et modifications d’état. Utiliser ces entrées pour les actions du jeu. Les méthodes `*_reason` portent les explications affichées au joueur.

`tick()` traite les recettes et fournit les événements de production avec la case, les sorties et l’indication de première production. Le code d’interface s’en sert pour les gains et l’inspection. Une recette bloquée doit conserver des stocks cohérents.

## Vérifier le changement demandé

Choisir une vérification observable adaptée au changement, par exemple une cible récoltée une seule fois, une livraison créditée au retour, une recette avec intrants manquants ou un passage d’âge dont les stocks sont dépensés. Couvrir la pause et la vitesse si le temps de simulation est modifié.

Le skill [aube-verification](../aube-verification/SKILL.md) décrit l’exécution avec Godot et les limites du mode headless. Les chiffres précis de rendement et de durée sont définis dans le code courant.
