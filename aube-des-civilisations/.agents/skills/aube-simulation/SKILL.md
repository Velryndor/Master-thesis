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

`gather(cell)` réserve et met en file un trajet, puis désigne ce gisement pour les trajets automatiques suivants. Le villageois termine les ordres déjà en file dans leur ordre d’arrivée, puis retourne à la dernière cible acceptée tant qu’il reste des unités et que le stock peut recevoir la prochaine charge. `gather_reason` et `gather_amount` fournissent le motif d’échec et l’aperçu utilisés par l’interface.

`update_harvest(delta)` fait avancer le trajet, le travail et le retour. Le prélèvement a lieu à la fin du travail, et le crédit au retour au camp. Chaque ordre réserve la place nécessaire dans le stock et fixe l’usage de l’outil. La production des bâtiments tient compte de cette place réservée.

`sites` conserve les emplacements d’origine. `deposit_remaining` donne la réserve commune au villageois et à l’extracteur. `deposits` recense les gisements qui ont encore des unités. Le dernier prélèvement est limité au solde et retire le gisement de `deposits` lorsqu’il atteint zéro. Un site épuisé peut accueillir une construction ordinaire.

Un extracteur compatible peut prendre le relais après le prélèvement du villageois ou avant le prélèvement d’un trajet automatique. Une charge déjà prélevée est livrée. Si le villageois revient à vide, la place réservée pour sa charge est libérée dès la construction.

Les trajets utilisent `AStarGrid2D` avec diagonales sûres et distance euclidienne cumulée. Vérifier l’eau, les coins de berge et le passage par le pont lorsqu’un déplacement change. Les cases du pont restent praticables et libres de construction dans le fonctionnement actuel.

`place`, `craft`, `demolish` et `advance` réalisent leurs vérifications et modifications d’état. Utiliser ces entrées pour les actions du jeu. Les méthodes `*_reason` portent les explications affichées au joueur.

`tick()` traite les recettes et fournit les événements avec la case, les quantités produites et l’indication de première production. Un extracteur dont le gisement est vide passe à l’état `exhausted`. Une recette bloquée conserve la réserve et les stocks.

## Vérifier le changement demandé

Choisir une vérification observable adaptée au changement. Pour la récolte, contrôler plusieurs livraisons après un seul ordre, le dernier prélèvement partiel ou le relais par un bâtiment. Pour la production et la progression, vérifier les blocages par manque d’intrants et la dépense des stocks lors d’un changement d’âge. Couvrir la pause et la vitesse si le temps de simulation est modifié.

Le skill [aube-verification](../aube-verification/SKILL.md) décrit l’exécution avec Godot et les limites du mode headless. Les chiffres précis de rendement et de durée sont définis dans le code courant.
