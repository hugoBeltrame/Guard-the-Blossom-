# Insectes de Guard the Blossom

Six espèces, chacune avec une variante renforcée, et six animations par espèce.
Une espèce et sa variante ont le même squelette : les animations servent aux deux.

| Espèce | Variante | Triangles | Envergure × longueur × hauteur (studs) | Vitesse de marche | Impact de l'attaque |
|---|---|---|---|---|---|
| Fourmi | FourmiBraise | 3034 / 3464 | 5,2 × 7,6 × 4,2 | 5,62 | 0,441 s |
| Scarabee | ScarabeeCristal | 6310 / 7274 | 10,8 × 14,1 × 6,6 | 3,96 | 0,812 s |
| Frelon | FrelonRoyal | 2952 / 3598 | 9,2 × 7,6 × 4,6 | vole | 0,555 s |
| Mante | ManteOrchidee | 4340 / 5024 | 7,7 × 12,0 × 10,1 | 6,55 | 0,408 s puis 0,72 s |
| Luciole | LucioleToxique | 2548 / 3344 | 7,6 × 6,2 × 3,8 | vole | 1,672 s |
| Phalene | PhaleneSang | 5892 / 6206 | 36,1 × 22,7 × 14,3 | vole | 1,2 s |

## Contenu

- `blend/` : un fichier Blender par espèce, avec les deux modèles et toutes les animations.
- `fbx/<Espece>/` : les deux modèles à importer, et `animations/` avec un FBX par animation.
- `textures/` : `_Couleur` (déjà dans le FBX) et `_Lueur` (ce qui brille la nuit).
- `insectes.json` : durées, boucles, moment des impacts et vitesses, pour le code du jeu.
- `apercus/` : image de groupe, à la même échelle.
- `src/` : les scripts qui fabriquent tout.

Animations : `Repos` et `Marche` (vol pour les volants) tournent en boucle ;
`Attaque`, `Touche`, `Mort` et `Apparition` se jouent une fois.
Elles sont toutes sur place : c'est le jeu qui déplace l'insecte.

## Importer dans Roblox Studio

L'import n'a pas encore été essayé dans Studio. Commencer par la fourmi.

1. **Import 3D** > `fbx/Fourmi/Fourmi.fbx`. Garder *Scale Unit* sur **Stud**,
   mettre *Rig Type* sur **Custom** et activer *Keep Zero Influence Bones*
   (l'os `Racine` ne déforme rien, exprès).
2. Animations : ouvrir l'**éditeur d'animation** sur le modèle, puis *From File* et
   choisir un FBX de `animations/`. Type de rig : **Custom** ; pose de repos : **Imported Rig**.
   Cocher la boucle pour `Repos` et `Marche`, puis publier.
3. Lueur la nuit : ajouter une **SurfaceAppearance** au mesh avec `_Couleur` en *ColorMap*
   et `_Lueur` en *EmissiveMask*, puis régler *EmissiveStrength*.

## Modifier et reconstruire

```
pip install bpy numpy
python src/build.py            # ou : python src/build.py Fourmi
python src/verifier.py         # relit les FBX et les compare aux .blend
```

Les formes et couleurs sont dans `src/especes.py`, les mouvements dans `src/animations.py`.
`build.py` réécrit `blend/`, `fbx/` et `textures/` : une retouche faite à la main dans un
.blend serait écrasée.
