# Le jeu

Le code de Guard the Blossom pour Roblox : lobby, partie, insectes, armes, constructions, et le lien avec les menus.
La même place sert de lobby (serveur public) et de partie (serveur privé, un par groupe).

## Où régler quoi

- `src/partage/Equilibrage.luau` : tous les chiffres (durée des jours, vagues et force de chaque difficulté, vie de l'arbre, armes, tourelles, pièges, insectes).
- `src/serveur/` : les règles. `Partie` fait tourner les jours et les nuits, `Lobby` les groupes, `Insectes` et `Combat` les attaques.
- `src/serveur/Tuto.luau` : les étapes de la partie guidée. `Ile` pose le lobby modélisé dans Blender, sur le serveur public ; la map n'est construite que dans les parties.
- `src/serveur/Marchand.luau` : le marchand de passage et l'effet de ses bonus ; ses échanges sont dans `Donnees.troc`.
- `src/serveur/Compagnon.luau` : ce que l'animal ramasse et ses coups ; ses chiffres sont dans `Styles` (flair, griffe, pause).
- `src/partage/Grille.luau` : les cases. Les murs vont sur les bords, les piliers aux coins, le reste au milieu.
- `src/client/` : ce que voit le joueur. `Decor` règle la lumière, la nuit et la cendre.
- `src/modeles/` : squelettes, animations et blocs simples, fabriqués par `outils/modeles.py`. Ne pas modifier à la main.
- Les menus restent dans `assets/menus/`.

## Mettre le jeu dans Studio

1. `python outils/paquet.py DOSSIER_DE_LA_MAP`, puis `python outils/assembler.py DOSSIER_DE_LA_MAP` (Python avec `bpy numpy pillow`, et Rojo 7.6).
   La map n'est pas dans ce dépôt tant qu'elle n'est pas validée.
2. Envoyer les fichiers de `construit/envoi/` sur le compte Roblox, comme modèles privés.
3. Lancer les étapes de `studio/Monter.luau` dans l'ordre écrit en haut du fichier.

`construit/blossom.rbxlx` s'ouvre aussi directement : tout y est en blocs simples, sans rien envoyer.

## Essayer vite

Dans Studio, pendant une partie, côté serveur :

```lua
local essai = game.ServerScriptService.Serveur.Essai
essai:Invoke("jour", 15)            -- jours de 15 secondes
essai:Invoke("lancer", "normal")    -- saute le lobby (facile, normal, difficile ou sansFin)
essai:Invoke("marchand")            -- fait venir le marchand
essai:Invoke("insecte", "Reine", 1) -- fait sortir un insecte du terrier 1
essai:Invoke("tuer")                -- tue la vague
```

Le départ d'un groupe vers un serveur privé ne se teste qu'avec le jeu publié : dans Studio, la partie se joue sur place.
Les sons sont des audios gratuits de la boutique Roblox, listés dans `src/partage/Audios.luau`.
