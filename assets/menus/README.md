# Menus de Guard the Blossom

Toute l'interface du jeu en pixel art, en Luau, sans plugin et sans image à envoyer.

| Écran | Ce qu'on y voit bouger |
|---|---|
| Titre | la caméra descend du ciel, le logo tombe lettre par lettre, le jour et la nuit défilent |
| Groupe | choix du nombre de joueurs, les joueurs tombent sur leur estrade, 3-2-1 |
| Jeu | vie du sakura (l'arbre grisonne), cadran jour et nuit, ressources, barre rapide |
| Sac, atelier, trou | toit de temple qui tombe, panneau qui se déroule, marteau, objets jetés dans le trou |
| Construction | pièces de base à faire défiler, outil « améliorer », coût payé avec le contenu du trou |
| Carnet | les 37 insectes et boss marchent ou volent, rendus depuis `assets/insectes` |
| Annonces | grands bandeaux de jour, de nuit et de boss |
| Fin | victoire au lever du soleil, défaite avec la cendre qui avance des bords vers l'arbre |
| Réglages, pause | curseurs en fleurs, quantité de pétales, secousses |

## Mettre les menus dans Roblox Studio

Pas encore essayé dans Studio : le code est vérifié avec les définitions officielles de l'API et tourne dans l'aperçu.

1. Glisse `roblox/MenusBlossom.rbxmx` dans **StarterPlayer > StarterPlayerScripts**.
2. Dans **Experience Settings > Security**, active **Allow Mesh / Image APIs** : le jeu fabrique ses dessins lui-même.
3. Lance le jeu. Avec `demo = true` dans `Config`, de fausses données font vivre tous les écrans.

Autre possibilité pour les dessins : envoie `atlas/atlas_1.png` et `atlas/atlas_2.png` sur Roblox et mets leurs
identifiants dans `Config.atlas`. L'étape 2 devient inutile. Roblox peut réduire ou compresser ces images sur téléphone.

## Brancher le jeu

Mets `demo = false`, puis passe par le module `Api` :

```lua
local Api = require(game.Players.LocalPlayer.PlayerScripts:WaitForChild("MenusBlossom"):WaitForChild("Api"))
Api.ouvrir("groupe")              -- le joueur entre dans la zone du lobby
Api.partie()                      -- écran de jeu
Api.changer("vie", 0.8)           -- toutes les valeurs sont dans Etat.luau
Api.annoncer("nuit", 3)
Api.fin(true)
Api.actions.Fabriquer:quand(function(id) --[[ demande au serveur ]] end)
```

Les menus demandent, le serveur décide. Ce qui reste à écrire : groupes et serveurs privés, récolte, fabrication et pose côté serveur.

Les recettes, les textes et le butin de `Donnees.luau` sont une première proposition à équilibrer.
Les sons sont prévus mais vides : mets leurs identifiants dans `Config.sons`.

## Modifier et reconstruire

```
pip install pillow numpy
python src/atlas.py       # dessins.py -> pixels pour le jeu et atlas/
python src/paquet.py      # roblox/MenusBlossom/ -> MenusBlossom.rbxmx
python src/insectes.py    # refait les insectes depuis les .blend (demande bpy)
```

`sprites/arsenal/` contient les icônes de l'arsenal réduites à 32 pixels. Quand `assets/arsenal/icones/` est là, il est utilisé à la place.

## Aperçu

`apercu/` fait tourner les vrais scripts dans un navigateur : `roblox.luau` imite la partie de Roblox utilisée, `moteur.js` dessine.
Construire avec `npm i luau-web @fontsource/press-start-2p`, puis `python apercu/construire.py node_modules image_de_fond.png`,
et servir `apercu/site/`. L'imitation n'est pas Roblox : la taille du texte et les arrondis peuvent différer un peu.

Police : Press Start 2P (licence OFL), la même que `Enum.Font.Arcade`.
