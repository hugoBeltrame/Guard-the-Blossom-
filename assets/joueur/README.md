# La mort et l'apparition du joueur

Faites dans Blender avec Python (`src/joueur.py`), avec le même moteur de blocs que l'arsenal.

- **Corps** : `Mort` (il titube, tombe à genoux, tend la main puis s'écroule) et `Apparition` (blotti dans la fleur, il bondit en tournant et lève le poing). `Victoire1` à `Victoire4` : les poses de l'équipe devant le sakura à la fin d'une partie gagnée. Le squelette est celui des avatars R15.
- **Bouton** : il pousse là où un joueur est tombé et garde son coeur. `Pousse`, `Repos` (boucle), `Eclot`.
- **Fleur** : la grande fleur de sakura dont le joueur ressort. `Eclosion`.

`python src/voir.py planche.png mort` montre une planche ; `python src/build.py` refait les fichiers de `blend/` ;
`python jeu/outils/modeles.py Corps Bouton Fleur` les prépare pour le jeu. Rien à envoyer sur Roblox.

Pour marcher, courir et sauter, le jeu garde les animations de base de Roblox.
