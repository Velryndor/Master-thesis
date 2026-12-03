# Repères pour les agents

Ce fichier s’applique au projet Aube des civilisations et à ses sous-dossiers.

Lire [README.md](README.md) pour la chronologie, les choix actuels, les corrections déjà réalisées et les limites des vérifications. Le code installé et la demande en cours déterminent la modification à effectuer.

Les skills du projet sont disponibles dans `.agents/skills/`.

| Demande | Skill à consulter |
| --- | --- |
| Récolte, villageois, trajets, économie, bâtiments ou progression | [aube-simulation](.agents/skills/aube-simulation/SKILL.md) |
| HUD, catalogues, coûts, infobulles, icônes ou dimensionnement | [aube-interface](.agents/skills/aube-interface/SKILL.md) |
| Reproduction d’un bug ou vérification du jeu avec Godot | [aube-verification](.agents/skills/aube-verification/SKILL.md) |

Les chemins mentionnés dans ces skills sont relatifs au dossier contenant `project.godot`. Le jeu se lance par `main.tscn` et son code est en GDScript.

Les versions de sauvegarde décrites dans l’historique ont été supprimées. Le comportement actuel initialise une nouvelle partie à chaque lancement. Le bâton de fouille est facultatif. Ces repères servent à préserver le comportement existant lorsque la demande porte sur une autre fonctionnalité.
