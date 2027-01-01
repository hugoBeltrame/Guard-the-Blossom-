# Les skins d'armes et les box

Faits dans Blender avec Python, avec le même moteur de blocs que l'arsenal.

- **Skins** (`src/skins.py`) : 12 thèmes pour les 16 armes, donc 192 modèles. Chaque skin garde le squelette et les animations de son arme : seule l'allure change, jamais la force.
  Commun : Érable, Océan, Miel. Rare : Givre, Nuit étoilée. Épique : Lave, Améthyste. Légendaire : Dragon, Céleste, Spectre. Hors box : Royal (VIP) et Floraison (passe de saison 1), qui ne s'échangent pas.
- **Box** (`src/box.py`) : Bourgeon, Lotus, Dragon et Céleste. `Repos` (boucle), `Secoue`, `Ouvre`.

`python src/planche.py sortie.png Lave,Dragon` et `python src/planche_box.py sortie.png` montrent des planches ;
`python src/build.py` refait les fichiers de `blend/` ; `python jeu/outils/modeles.py` les prépare pour le jeu. Rien à envoyer sur Roblox.

Ce que contient chaque box et ses chances : `assets/menus/roblox/MenusBlossom/Skins.luau`.
