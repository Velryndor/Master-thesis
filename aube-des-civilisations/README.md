# Aube des civilisations

Ce README rassemble la chronologie de création du jeu et les repères nécessaires à sa reprise par un autre agent IA. Il remplace l’ancien guide de jeu à la demande de l’utilisateur. État documenté au 3 décembre 2026.

Toute modification du projet doit inclure la mise à jour du README, des skills et des autres guides concernés pour les agents IA. Cette vérification fait partie des conditions de fin du travail. Voir [AGENTS.md](AGENTS.md#mise-à-jour-obligatoire-de-la-documentation).

Le projet se trouve dans `/home/velryndor/Documents/CUI/Master-thesis/aube-des-civilisations`. Le dossier parent contenait déjà `arena-fps` et `beam-godot` lors de la demande initiale. Aube des civilisations a été créé comme projet Godot dédié dans son propre sous-dossier.

## Demande fondatrice

L’utilisateur voulait un jeu de gestion de civilisation en 2D pixel art sous Godot. Le joueur devait commencer avec des moyens très primitifs, construire des bâtiments, récolter et raffiner des ressources, puis progresser à travers les âges de l’humanité. Le jeu devait se contrôler principalement à la souris, avec une caméra déplaçable en WASD. Le « bout de bois » cité dans la demande servait d’exemple d’outil primitif.

L’implémentation a retenu sept âges, du Paléolithique à une première mission orbitale, avec une interface en français et une carte de vallée traversée par une rivière.

## Chronologie des réalisations et des corrections

### 1. Première version jouable, en novembre 2026

Le projet a été créé à partir de la demande du 12 novembre. La première version comprenait une carte fixe de 48 × 38 cases, des ressources, un campement, des bâtiments de collecte et de raffinage, des conditions de changement d’âge et une victoire au lancement orbital. La production des bâtiments était traitée par cycles. Le joueur pouvait placer et démolir des bâtiments à la souris, déplacer et zoomer la caméra, mettre la simulation en pause et changer sa vitesse.

Les visuels ont été construits avec une carte pixel art, un atlas de sprites, des icônes et une interface vert sombre avec des accents dorés. La police des titres est Noto Serif Display, accompagnée de sa licence dans `assets/ui/NOTO-LICENSE.txt`.

Cette première interprétation créditait directement les stocks lors d’un clic de récolte. Elle imposait aussi un « Bâton taillé » coûtant 3 bois avant de construire ou de changer d’âge. Ces deux choix ont ensuite été remplacés à la suite des retours de l’utilisateur.

Une sauvegarde JSON locale, manuelle et automatique, avait également été ajoutée. Elle était chargée au démarrage. Son évolution puis sa suppression sont décrites plus bas.

### 2. Récolte exécutée par un villageois

L’utilisateur a demandé qu’un villageois se rende réellement sur le gisement et que la ressource disparaisse. La simulation a donc reçu une file d’ordres de récolte et quatre états du villageois, `idle`, `outbound`, `working` et `returning`.

Dans cette version, un clic assignait un seul trajet. Le villageois marchait jusqu’à la cible, faisait disparaître la ressource de surface à la fin du travail, puis revenait au camp avec une charge visible. Les stocks étaient crédités à son arrivée. Plusieurs ressources distinctes pouvaient être mises en file et chaque cible restait réservée pendant son ordre.

La capacité des stocks est réservée pour les chargements attendus. Les bâtiments producteurs tiennent compte de cette réservation afin que le retour du villageois puisse être crédité intégralement.

La simulation distinguait déjà les emplacements d’origine dans `sites` et les ressources de surface dans `deposits`. Une fois sa ressource de surface récoltée, un site pouvait encore accueillir un extracteur ou une construction ordinaire. L’étape 13 introduit une réserve commune à la récolte manuelle et aux extracteurs.

Un pont en bois a été ajouté à la carte pour relier les deux rives. Ses cases sont praticables et doivent rester libres de bâtiments.

### 3. Utilité du bâton et durée visible de récolte

L’utilisateur a précisé que le bâton était un exemple et que son utilité lui semblait peu claire. L’outil obligatoire a été remplacé par le **Bâton de fouille**, facultatif, coûtant 2 bois. Il accélère la collecte des plantes et fait passer leur rendement de 2 à 4 vivres. La construction et les changements d’âge fonctionnent avant sa fabrication.

L’utilisateur a aussi insisté sur le temps de travail sur place. Une animation et une barre de progression rendent cette phase visible. À vitesse normale, les durées sont de 2 secondes pour le bois et la pierre, de 2,6 secondes pour les autres gisements, de 1,8 seconde pour les vivres à la main et de 1,1 seconde avec le bâton de fouille.

Chaque ordre fixe la charge et l’usage du bâton à son attribution. Fabriquer le bâton pendant qu’une récolte attend en file prend effet sur les ordres suivants.

### 4. Déplacements diagonaux et traversée de la rivière

L’utilisateur a demandé des déplacements en diagonale. Les trajets utilisent désormais `AStarGrid2D` avec `DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES`. Les parcours évitent l’eau et empruntent le pont pour traverser la rivière.

La distance parcourue est calculée en distance euclidienne cumulée. La vitesse du villageois reste donc de 5 cases par seconde sur les segments droits comme sur les diagonales. Le travail et les trajets suivent la pause et la vitesse de simulation.

À cette époque, le format de sauvegarde avait évolué de v1 à v2 pour conserver les ressources épuisées, les ordres et la phase du trajet. La v3 a ensuite permis de convertir la fraction d’un ancien trajet cardinal vers le nouveau trajet diagonal. Ces formats appartiennent à une étape historique du développement. Leurs fonctions ont été retirées lors de la suppression de la sauvegarde.

### 5. Interface allégée, rôle des bâtiments et plein écran

L’utilisateur trouvait l’écran trop chargé, les possibilités trop nombreuses et le rôle des bâtiments peu visible. L’interface a été simplifiée autour des stocks, d’un objectif courant et des constructions de l’âge actuel. Les constructions précédentes sont accessibles dans un catalogue séparé. Le bouton de passage d’âge apparaît lorsque ses conditions sont réunies.

Les cartes de construction affichent les rendements par cycle. Cliquer sur un bâtiment placé ouvre sa recette et son état, notamment sa production ou les intrants manquants. À cette étape, les gains flottaient au-dessus du bâtiment au premier cycle, puis lors des cycles suivants s’il était sélectionné. De légers effets de fumée ou de poussière indiquent l’activité des bâtiments concernés. L’abri sert à satisfaire une condition de passage au Néolithique.

Les messages de gain ont été raccourcis à un nombre, par exemple `+2`, accompagné de l’icône de la ressource. Le survol d’une ressource et le dépôt au camp utilisent cette présentation.

À la demande de l’utilisateur, le lancement a été configuré en plein écran avec une référence de 1920 × 1080. L’interface utilise `canvas_items`, l’aspect `expand` et une échelle de 1,5. F11 permet de basculer en mode fenêtré. WASD et ZQSD déplacent la caméra, la molette règle le zoom et le bouton central permet de faire glisser la vue.

### 6. Catalogue des anciens âges et coûts visibles, le 1er décembre

Une capture montrait un catalogue contenant seulement les noms des anciens bâtiments. L’utilisateur a demandé leurs coûts et leurs apports. Chaque carte du catalogue a reçu le coût complet avec quantités et icônes, la production par cycle ou l’utilité du bâtiment, puis les consommations par cycle pour le raffinage. Toute la carte reste cliquable pour sélectionner la construction.

L’utilisateur a ensuite signalé les icônes manquantes dans les infobulles et les coûts absents des boutons de construction du bas. Les boutons des deux catalogues utilisent maintenant `building_tooltip_button.gd`, qui fabrique une véritable infobulle avec titre, description, coût, production, consommation et emplacement.

Les coûts ont aussi été ajoutés directement sur les cartes du bas. À la demande suivante, chaque quantité de construction est devenue verte lorsque le stock correspondant suffit et rouge lorsqu’il en manque. Les couleurs sont actualisées avec les stocks, y compris dans une infobulle déjà ouverte ou après le remplacement du dictionnaire de ressources.

Les premiers tests des infobulles ont révélé une hauteur excessive calculée avant que le texte ait une largeur utile. Des largeurs initiales explicites ont été définies pour que le panneau soit correctement mesuré dès sa création. Le test a ensuite porté sur une infobulle réellement générée par le survol dans Godot.

### 7. Céramique manquante et en-tête des ressources

L’utilisateur a signalé que la céramique avait disparu de la barre supérieure après un changement d’âge. Le filtre affichait seulement les ressources de départ et celles de l’âge courant.

La barre affiche désormais toutes les ressources dont l’âge de déblocage est atteint, soit jusqu’à 17 ressources. Une grille adapte son nombre de colonnes à la largeur disponible et peut passer sur plusieurs lignes. La hauteur de l’en-tête et la position des panneaux situés dessous suivent cette disposition. Les compteurs ont été vérifiés avec des stocks à quatre chiffres et après réduction puis agrandissement de la fenêtre.

### 8. Notification et objectif surdimensionnés

Une capture montrait la notification « Une nouvelle vallée vous attend. » dans un panneau presque aussi haut que l’écran. Le journal à droite présentait le même problème.

Le positionnement conservait la hauteur transitoire calculée avant l’agencement définitif du texte. La correction conserve la largeur des panneaux et recalcule leur hauteur à partir du contenu. Elle est déclenchée après les changements de taille minimale, de largeur des textes, de contenu, d’icône et d’en-tête. Le cas de l’objectif « Abri de branchages », dont l’icône modifie la largeur disponible pour le texte, a également été corrigé.

La reproduction initiale mesurait une notification de 402 × 684 et un journal de 250 × 1002 en coordonnées logiques. Après correction, le cas court testé mesurait 402 × 40 et 250 × 99. Les notifications longues puis courtes peuvent rétrécir, la souris traverse la notification et sa disparition automatique fonctionne.

### 9. Suppression complète de la sauvegarde

L’utilisateur a explicitement demandé de supprimer le système de sauvegarde. Le chargement au démarrage, les sauvegardes automatiques et manuelles, les boutons du menu, les signaux associés, les opérations de lecture et d’écriture, le suivi d’état modifié et les fonctions de sérialisation ont été retirés.

Les méthodes `export_state`, `import_state` et les migrations v1/v2/v3 ont été supprimées de la simulation. Chaque ouverture du jeu initialise une nouvelle partie. Le menu permet toujours de recommencer la partie en cours, avec confirmation de la perte de sa progression.

La vérification a placé un ancien fichier `vallee.json` dans un profil de test isolé. Il est resté intact pendant le démarrage, les actions, la production, le redémarrage de partie, la fermeture et la réouverture. Le jeu actuel l’ignore.

### 10. Refonte des icônes de ressources

L’utilisateur trouvait les ressources trop difficiles à reconnaître et à distinguer. Les anciennes miniatures provenant de l’atlas ont été remplacées par 17 dessins pixel art de 24 × 24, définis dans `resource_icons.gd`.

Les formes différencient notamment les bûches, la pierre, les épis de vivres, la poterie, les minerais, les lingots, le charbon, la goutte de pétrole, l’éclair d’énergie, l’engrenage, les cristaux de silice, la puce électronique, la plaque de titane et le module spatial. Les textures sont partagées et mises en cache par `WorldView.resource_icon(id)`.

Les tailles d’affichage ont été augmentées selon leur contexte, avec 24 pixels dans l’en-tête, 16 dans les cartes de l’âge courant, 20 dans celles des âges précédents et des icônes carrées de 12 × 12 pour les gains flottants. Les infobulles et l’inventaire utilisent la même source d’icônes.

### 11. Icônes dépassant des cartes, reprise achevée le 3 décembre

L’utilisateur a signalé que le rendement du Camp de bûcherons dépassait du cadre de son bouton lorsque le titre occupait deux lignes. La première tentative a été interrompue par une limite d’usage. L’utilisateur a demandé de réessayer le 3 décembre.

Le bouton avait une hauteur minimale fixe de 76 pixels et son contenu était un conteneur ancré avec 4 pixels de marge. Le minimum du contenu n’était pas propagé automatiquement au bouton. Le débordement a été reproduit avec le texte et l’icône de production.

La carte calcule maintenant sa hauteur minimale à partir du contenu réel, avec 8 pixels de marge verticale totale. Le calcul est relancé quand le minimum du contenu ou la taille du titre change. Les callbacks tiennent compte des cartes libérées lors d’un changement d’âge.

Le panneau de construction s’ajuste aussi en hauteur, grandit et rétrécit vers le haut, et reste à 13 pixels du bas de la fenêtre. L’indication de placement est repositionnée 4 pixels au-dessus du panneau. Les tests enregistrés couvrent les 19 cartes sur les sept âges, les états normal, survolé et sélectionné, les caractères, les icônes et les cibles de clic.

### 12. Skills et mémoire du projet

La demande du 3 décembre 2026 ajoute trois skills locaux dans `.agents/skills/`, consacrés à la simulation, à l’interface et à la vérification dans Godot. Un `AGENTS.md` sert de point d’entrée pour les retrouver. Ce README rassemble l’historique à la place de l’ancien contenu, afin qu’un nouvel agent puisse distinguer les comportements actuels des étapes remplacées.

### 13. Placement plus lisible et gisements finis, le 3 décembre 2026

Cette version ajoutait des cadres verts sur les parcelles libres et des cadres dorés sur les gisements compatibles. La case sous le pointeur affichait aussi une coche ou une croix au-dessus du bâtiment. Le panneau de placement explique les refus et affiche la réserve d’un gisement constructible.

La carte passe de 523 à 395 gisements. La génération retire un site sur quatre pour chaque type de ressource dans l’ordre de lecture de la carte.

Chaque site possède une réserve commune à la récolte manuelle et à l’extraction. Les capacités définies dans `Catalog.DEPOSIT_CAPACITY` sont de 80 bois, 120 pierres, 24 vivres, 240 unités de pétrole et 180 unités pour les autres ressources brutes. La dernière récolte ou le dernier cycle prélève le reliquat. Une ressource non bâtie disparaît à zéro et la case redevient constructible pour un bâtiment ordinaire.

À zéro, chacun des neuf extracteurs affiche le même point d’exclamation orange. L’inspection indique « Gisement épuisé · production arrêtée » et donne la réserve restante sur la capacité initiale. La démolition conserve le solde restant du site.

Ces règles remplacent la récolte unique décrite aux étapes 2 et 3. La simulation conserve les emplacements d’origine dans `sites`, les réserves dans `deposit_remaining` et les gisements actifs dans `deposits`.

### 14. Récolte continue et placement simplifié

Chaque cycle productif affiche le gain au-dessus du bâtiment, même sans sélection. En mode construction, la silhouette et un carré vert ou rouge indiquent la case visée et sa validité. Les extracteurs affichent aussi des repères dorés sur les gisements compatibles, même avant de réunir le coût du bâtiment.

Après une livraison au camp et une fois les ordres manuels en file terminés, le villageois retourne au dernier gisement dont l’ordre a été accepté. La collecte s’arrête à l’épuisement ou quand le stock ne peut plus recevoir la prochaine charge. Après avoir libéré de la place, cliquer de nouveau sur le gisement relance la collecte. Un extracteur peut prendre le relais pendant une tournée automatique. Le villageois livre au camp toute charge déjà récoltée.

Les tests couvrent la récolte répétée, les réserves, le placement, les gains hors sélection et la progression jusqu’à l’orbite. Ils s’exécutent depuis la racine du projet après l’import des ressources.

```bash
godot --headless --path . --fixed-fps 60 --script res://tests/finite_resources.gd
godot --headless --path . --fixed-fps 60 --script res://tests/placement_ui.gd
```

## État du jeu à la fin de cette chronologie

Le projet comprend 17 ressources, sept âges et 20 définitions de bâtiments, dont le campement initial et 19 constructions disponibles au joueur. La progression et les coûts exacts sont définis dans `scripts/catalog.gd`.

| Âge | Principales chaînes ajoutées |
| --- | --- |
| Paléolithique | Récolte manuelle, abri, camp de bûcherons et carrière |
| Néolithique | Ferme et céramique produite par le four de potier |
| Âge du bronze | Cuivre et étain transformés en bronze |
| Âge du fer | Minerai de fer et charbon transformés en acier |
| Ère industrielle | Pétrole, énergie et mécanismes |
| Ère numérique | Silice et circuits électroniques |
| Ère spatiale | Titane, modules orbitaux et pas de tir |

Le villageois effectue les récoltes manuelles. Les bâtiments produisent automatiquement par cycles de 2,4 secondes à vitesse 1×, avec des réglages 1×, 2× et 4×. Chaque récolte manuelle rapporte jusqu’à 4 unités de bois ou de pierre, 2 unités des autres gisements bruts, et 2 ou 4 vivres selon l’outil, dans la limite de la réserve du site. Les gisements sont finis et la carte en contient 395. Les stocks sont plafonnés à 9999.

Le jeu commence au Paléolithique avec un campement et des stocks vides à chaque lancement. La partie peut continuer après le premier lancement orbital.

## Organisation du code

| Fichier | Responsabilité actuelle |
| --- | --- |
| `project.godot` et `main.tscn` | Configuration Godot et scène de lancement |
| `scripts/main.gd` | Entrées utilisateur, caméra, orchestration, cycles de production, nouvelle partie et HUD |
| `scripts/sim.gd` | Stocks, constructions, recettes, âges, ordres de récolte, trajet, travail et livraison |
| `scripts/catalog.gd` | Définitions des ressources, bâtiments, coûts, recettes et objectifs d’âge |
| `scripts/world_layout.gd` | Carte fixe, terrains, pont et sites de ressources initiaux |
| `scripts/world_view.gd` | Dessin de la carte, sprites, villageois, curseur, placement, effets et gains |
| `scripts/world_atlas.gd` | Correspondance des sprites dans l’atlas |
| `scripts/resource_icons.gd` | Dessins et cache des 17 icônes de ressources |
| `scripts/building_tooltip_button.gd` | Infobulles de bâtiments et mise à jour des couleurs des coûts |
| `scripts/hud.gd` | Barre de ressources, objectif, construction, catalogues, inspection, menus et dimensionnement |
| `assets/` | Carte, atlas de sprites, éléments graphiques et police avec sa licence |

Les opérations de simulation passent notamment par `new_game`, `gather`, `update_harvest`, `craft`, `place`, `demolish`, `tick` et `advance`. Les méthodes comme `gather_reason`, `place_reason` et `advance_reason` expliquent pourquoi une action est bloquée et fournissent le message utilisé par l’interface. `tick()` fournit les événements de production et `update_harvest(delta)` les événements de récolte et de dépôt.

## Vérifications réalisées et reprise du travail

Les vérifications enregistrées ont utilisé le moteur Godot 4.7.2 installé sur la machine, principalement en mode headless. Elles ont couvert la progression des sept âges jusqu’à l’orbite, les recettes, les trajets, la disparition et la livraison des ressources, la pause, les entrées souris et clavier, les infobulles, les couleurs de coût, le retrait de la sauvegarde et les limites géométriques de l’interface.

Les tests de sauvegarde anciens documentaient l’état de cette fonctionnalité avant sa suppression. Les tests actuels pertinents portent sur le démarrage neuf et l’absence d’opérations de persistance.

La dernière vérification de cartes a couvert 171 états, 5229 limites de caractères, 765 contrôles d’icônes et 204 cibles souris. Des périodes de 40 images au repos ont confirmé la stabilité du dimensionnement. Les démarrages du projet installé ont terminé avec un code de sortie nul et sans erreur de script.

La validation du rendu à l’écran et de la bascule plein écran native reste à compléter dans une session graphique. La couverture headless permet de vérifier les événements et les dimensions des contrôles.

Les scripts et journaux de vérification historiques ont été produits dans `/home/velryndor/Documents/Codex/2026-11-12/dans-le-dossier-home-velryndor-documents/work/`, à côté de la conversation. Certains ciblent des étapes antérieures du code, en particulier les anciens formats de sauvegarde. Pour une nouvelle modification, adapter les vérifications au comportement demandé et au code installé.

Sur la machine d’origine, le binaire testé est `/snap/godot-4/current/godot-4`. Son exécution directe utilise `DOTNET_ROOT=/snap/godot-4/current/usr/lib/dotnet`. Les profils XDG de test ont été isolés dans des dossiers temporaires pour séparer les essais des données de la session utilisateur.

Une difficulté d’outillage a aussi affecté cette conversation. Une autorisation d’écriture demandée sur le fichier README seul a entraîné une erreur de montage `bwrap` cherchant `README.md/.git` et `README.md/.aws`. L’installation a été menée avec un agent disposant d’un profil d’exécution valide et d’une autorisation sur le dossier du projet. Cette observation décrit l’environnement de cette session. Les besoins d’accès doivent être vérifiés dans le contexte réel de la prochaine intervention.

Pour reprendre, lire les skills pertinents via `AGENTS.md`, examiner les fichiers actuels et le diff local, puis cibler le changement demandé. Les constantes, noms et recettes du code courant permettent de vérifier les chiffres résumés ici.
