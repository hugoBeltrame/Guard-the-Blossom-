# Map du grand sakura

Échelle : 1 unité Blender = 1 stud. Le sakura est à l'origine, sur un plateau à 16 studs de haut. La zone de jeu fait environ 285 studs de rayon.

| Dossier | Contenu |
| --- | --- |
| `guard_the_blossom_map.blend` | la scène Blender complète et animée |
| `blender/` | les scripts qui génèrent la scène, les textures et l'export |
| `export/` | les maillages à importer dans Roblox (`.glb`) |
| `roblox/` | `MapData.luau` (plan de placement) et `MapBuilder.luau` (pose, animation, cendre) |
| `textures/` | la cascade, le ciel, et les 6 faces de skybox pour la map vivante et la map morte |
| `rendus/` | images et vidéo (à venir) |

## Voir la map dans Blender

Ouvre `guard_the_blossom_map.blend` et lance la lecture :

- images 1 à 240 : la map vivante, en boucle ;
- images 241 à 600 : la cendre avance des bords jusqu'à l'arbre ;
- images 601 à 720 : la map morte.

Pour régler la cendre à la main, sélectionne l'objet `CORRUPTION`, supprime les clés de sa propriété `corruption`, puis change sa valeur (0 = vivante, 1 = morte).

## Mettre la map dans Roblox Studio

L'import n'a pas encore été essayé dans Studio.

1. Importe les 3 fichiers de `export/` avec le 3D Importer, sans fusionner les maillages (« Merge Meshes » décoché) et en gardant les couleurs de sommets. Il y a 703 maillages.
2. Range tout ce qui est importé dans un dossier `ReplicatedStorage.MapMaillages`.
3. Crée deux ModuleScripts dans `ReplicatedStorage`, `MapData` et `MapBuilder`, avec le contenu des fichiers de `roblox/`.
4. Envoie `textures/cascade.png` sur Roblox et mets son identifiant dans `Map.TextureCascade`.
5. Lance `require(game.ReplicatedStorage.MapBuilder).Construire(game.ReplicatedStorage.MapMaillages)`.

Ensuite, `Map.Animer(dossier)` anime le décor côté client et `Map.SetCorruption(dossier, c)` fait avancer la cendre, avec `c` de 0 à 1.

À vérifier dans Studio : l'orientation des faces de la skybox et le sens de défilement des cascades. Les pétales et les braises qui volent ne sont pas exportés : ils se feront avec des ParticleEmitter.

## Repères pour le code du jeu

Les modèles posés portent des tags CollectionService : `Bois`, `Pierre`, `Feuille`, `Corde` (ressources), `TableAssemblage`, `TrouRessources`, `Terrier` (sortie des insectes), `Sakura`.
`MapData.Chemins` donne les points de passage de chaque terrier jusqu'à l'arbre.

## Régénérer

Avec Python 3.13 et `pip install bpy==5.3.1 numpy pillow`, dans `blender/` :

```
python sky.py              # ciels et texture de cascade
python build_map.py        # la scène .blend
python export_roblox.py    # les .glb et MapData.luau
```
