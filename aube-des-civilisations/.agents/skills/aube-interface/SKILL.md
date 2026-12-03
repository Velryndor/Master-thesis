---
name: aube-interface
description: "Modifier le HUD, les cartes de construction, les catalogues, les infobulles et les icônes pixel art d’Aube des civilisations, avec un dimensionnement adapté au contenu."
---

# Modifier l’interface et les icônes

Les chemins sont relatifs au dossier contenant `project.godot`. Lire le [README](../../../README.md) pour les choix d’interface et les régressions de disposition déjà corrigées.

## Repérer les sources

[HUD](../../../scripts/hud.gd) construit les contrôles. Les cartes courantes passent par `_building_card()` et celles des anciens âges par `_earlier_building_card()`. [BuildingTooltipButton](../../../scripts/building_tooltip_button.gd) crée les infobulles et actualise la disponibilité des coûts. [Main](../../../scripts/main.gd) relie les signaux aux actions.

Les quantités, les ressources et les recettes proviennent de [catalog.gd](../../../scripts/catalog.gd) et des stocks de la simulation. Les couleurs des coûts sont calculées par ressource, vert si le stock suffit et rouge s’il manque une quantité. Leur actualisation doit aussi fonctionner après remplacement du dictionnaire de stocks et dans une infobulle ouverte.

Les cartes courantes montrent coût et rendement. Le catalogue des anciens âges montre aussi les consommations par cycle. L’en-tête affiche toutes les ressources dont l’âge de déblocage est atteint.

## Placement sur la carte

Le carré vert ou rouge et l’aperçu du bâtiment suivent la case visée. Les cadres dorés sont réservés aux gisements compatibles avec le bâtiment d’extraction choisi. Le survol et le clic de construction utilisent la même case de grille. Le placement passe par [Main](../../../scripts/main.gd) et [WorldView](../../../scripts/world_view.gd).

## Adapter la disposition au contenu réel

Un `Button` contenant un enfant ancré ne propage pas automatiquement le minimum de cet enfant. Dans les cartes actuelles, la hauteur minimale découle du contenu et de ses marges. Examiner le texte sur deux lignes, les quantités et les icônes, y compris aux états survolé et sélectionné.

La taille d’un texte avec retour à la ligne dépend de sa largeur après agencement. Les notifications, l’objectif, l’inspection et les cartes doivent pouvoir grandir puis rétrécir lorsque le contenu change. Les callbacks différés et les signaux de taille présents dans le HUD traitent cette dépendance. Vérifier leur stabilité lors d’un changement d’âge et la validité des contrôles libérés.

La disposition actuelle maintient le panneau de construction à 13 pixels du bas et l’indication de placement 4 pixels au-dessus. Si la demande change ces dimensions, adapter également les contrôles et la zone de caméra concernés.

Les infobulles donnent une largeur utile aux textes avant le calcul de leur hauteur initiale. Vérifier l’infobulle générée par le survol naturel dans Godot, car un panneau ajusté manuellement après sa création peut masquer ce problème.

## Employer les icônes communes

Utiliser `WorldView.resource_icon(id)` pour les stocks, les coûts, les recettes et les aperçus. `flash_resource` affiche la quantité réellement produite à chaque cycle, même hors sélection. Les dessins pixel art de 24 × 24 et le cache des textures se trouvent dans [resource_icons.gd](../../../scripts/resource_icons.gd).

Pour faire évoluer une icône, privilégier une silhouette reconnaissable à sa taille d’affichage, un contour lisible et des détails adaptés aux petits formats. Comparer les minerais, les métaux raffinés et les ressources proches. Les tailles actuelles vont de 12 pixels pour les gains à 24 pour l’en-tête et les infobulles.

Les sprites du terrain et des bâtiments utilisent l’atlas et `world_atlas.gd`. Choisir la source graphique correspondant réellement à l’élément modifié.

## Valider la présentation et l’interaction

Contrôler les limites de chaque texte et de chaque icône dans sa carte, puis celles du panneau dans la fenêtre. Vérifier les clics sur les zones du contenu, les coûts comportant plusieurs ressources, les noms sur deux lignes et les redimensionnements.

Le skill [aube-verification](../aube-verification/SKILL.md) donne les repères d’exécution. Pour une modification visuelle, inspecter le rendu graphique lorsqu’un affichage est disponible et préciser la couverture effectivement obtenue.
