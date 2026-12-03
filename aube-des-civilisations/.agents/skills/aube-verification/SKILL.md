---
name: aube-verification
description: "Reproduire et vérifier un comportement d’Aube des civilisations avec le vrai moteur Godot, notamment les entrées souris, les trajets, la production et les limites de l’interface."
---

# Vérifier un changement dans Godot

Lire le [README](../../../README.md) pour l’état actuel et les preuves historiques. Choisir des contrôles proportionnés au changement demandé. Les scripts historiques peuvent viser un ancien état du jeu, notamment des fonctions de sauvegarde supprimées.

## Exécuter le projet

Identifier la racine par `project.godot`, la scène `main.tscn` et le moteur installé. Importer les ressources si le dossier `.godot` du checkout de test est absent. Le jeu utilise GDScript et le moteur de compatibilité GL.

Sur la machine décrite dans le README, le binaire Snap direct est `/snap/godot-4/current/godot-4` et son runtime utilise `DOTNET_ROOT=/snap/godot-4/current/usr/lib/dotnet`. Vérifier la disponibilité de ces chemins dans l’environnement effectif.

Pour cette installation, le démarrage suivant utilise un profil isolé. Lancer depuis la racine du projet.

```bash
AUBE_PROJECT="$PWD"
AUBE_CHECKS="$(mktemp -d /tmp/aube-checks.XXXXXX)"
env DOTNET_ROOT=/snap/godot-4/current/usr/lib/dotnet \
  XDG_DATA_HOME="$AUBE_CHECKS/data" \
  XDG_CONFIG_HOME="$AUBE_CHECKS/config" \
  XDG_CACHE_HOME="$AUBE_CHECKS/cache" \
  /snap/godot-4/current/godot-4 --headless \
  --path "$AUBE_PROJECT" --quit-after 30
```

Examiner le code de sortie et les erreurs de script. Un test ciblé peut être lancé avec `--script` et `--fixed-fps 60` pour les scénarios dépendant du temps.

## Vérifier le comportement observable

Utiliser les opérations de simulation et les entrées normales du jeu. Pour une récolte, distinguer le prélèvement sur place du crédit au camp. Vérifier qu’un seul ordre déclenche plusieurs livraisons, que la dernière charge est limitée au solde et que la ressource disparaît à l’épuisement. Pour un extracteur, vérifier aussi le partage de la réserve, le relais du villageois et l’arrêt de la production à l’épuisement. Les scénarios sont dans [finite_resources.gd](../../../tests/finite_resources.gd).

Pour le placement, comparer le survol et la case effectivement construite. L’abri affiche sa case visée et la carrière signale aussi les gisements compatibles. Pour les gains, vérifier plusieurs cycles successifs avec un bâtiment hors sélection. Les interactions sont couvertes par [placement_ui.gd](../../../tests/placement_ui.gd).

Dans un test d’interface headless, les événements peuvent être envoyés au viewport par `push_input`. Pour un survol lu par `Main._process` dans la fenêtre principale, appliquer la transformation de la fenêtre aux coordonnées logiques, appeler `Input.parse_input_event`, puis `Input.flush_buffered_events`. La configuration de référence 1920 × 1080 utilise une échelle d’interface de 1,5.

Pour une carte ou un panneau, contrôler les descendants visibles et les caractères lorsque nécessaire. Tester la création naturelle, le texte long puis court et le redimensionnement. Attendre la stabilisation des conteneurs sans remplacer artificiellement leur disposition dans le test. Une séquence au repos aide à détecter une boucle de recalcul.

Pour les infobulles, déclencher le survol réel en plus de contrôler leur contenu. Pour une action à la souris, cliquer sur ses zones de texte et d’icône si le changement affecte la hiérarchie des contrôles.

## Rendre compte des résultats

Distinguer le comportement vérifié dans le moteur, les dimensions mesurées et l’inspection visuelle à l’écran. Le mode headless couvre la simulation et la géométrie des contrôles. La bascule plein écran native et la lisibilité graphique se vérifient avec un affichage utilisable. Une confirmation sur l’écran de l’utilisateur demande une observation de cet écran et de cette session.

Conserver les profils et scripts temporaires dans un emplacement de travail adapté. Les accès et exécutables disponibles se vérifient dans la session courante. Une panne de montage ou une autorisation manquante doit être diagnostiquée à partir de son erreur effective.

Exécuter les contrôles ciblés nécessaires dans le checkout modifié. Pour une modification du code exécutable, vérifier aussi le démarrage du jeu. Réserver les parcours complets aux modifications qui touchent réellement la progression ou à une régression qui le justifie.
