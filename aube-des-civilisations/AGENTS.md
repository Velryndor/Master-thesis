# Repères pour les agents

Ce fichier s’applique au projet Aube des civilisations et à ses sous-dossiers.

## Mise à jour obligatoire de la documentation

La mise à jour de la documentation fait partie de toute modification du projet. Effectuer les corrections au fur et à mesure, dans la même intervention que les changements concernés.

- Mettre à jour le [README](README.md) dès qu’une modification change une fonctionnalité, un choix technique, une commande ou une vérification qu’il documente.
- Vérifier les `SKILL.md` applicables, les fichiers `AGENTS.md` et tout autre document destiné aux agents IA. Corriger toutes les consignes, descriptions, procédures et exemples touchés par la modification.
- Avant de considérer le travail terminé, vérifier que la documentation décrit fidèlement l’état actuel du projet et que les anciens comportements conservés dans l’historique sont identifiés comme tels.

## Repérer les guides du projet

Lire [README.md](README.md) pour la chronologie, les choix actuels, les corrections déjà réalisées et les limites des vérifications. Le code installé et la demande en cours déterminent la modification à effectuer.

Les skills du projet sont disponibles dans `.agents/skills/`.

| Demande | Skill à consulter |
| --- | --- |
| Récolte, villageois, trajets, économie, bâtiments ou progression | [aube-simulation](.agents/skills/aube-simulation/SKILL.md) |
| HUD, placement sur la carte, gains flottants, catalogues, coûts, infobulles, icônes ou dimensionnement | [aube-interface](.agents/skills/aube-interface/SKILL.md) |
| Reproduction d’un bug ou vérification du jeu avec Godot | [aube-verification](.agents/skills/aube-verification/SKILL.md) |

Les chemins mentionnés dans ces skills sont relatifs au dossier contenant `project.godot`. Le jeu se lance par `main.tscn` et son code est en GDScript.

Les versions de sauvegarde décrites dans l’historique ont été supprimées. Le comportement actuel initialise une nouvelle partie à chaque lancement. Le bâton de fouille est facultatif. Ces repères servent à préserver le comportement existant lorsque la demande porte sur une autre fonctionnalité.
