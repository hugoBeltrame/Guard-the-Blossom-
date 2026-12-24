# Insectes de Guard the Blossom

Seize espèces, chacune avec une variante renforcée, et six animations par espèce.
Une espèce et sa variante ont le même squelette : les animations servent aux deux.

| Espèce | Variante | Triangles | Envergure × longueur × hauteur (studs) | Vitesse de marche | Impact de l'attaque |
|---|---|---|---|---|---|
| Fourmi | FourmiBraise | 3034 / 3464 | 5,2 × 7,6 × 4,2 | 5,62 | 0,441 s |
| Scarabee | ScarabeeCristal | 6310 / 7274 | 10,8 × 14,1 × 6,6 | 3,96 | 0,812 s |
| Frelon | FrelonRoyal | 2952 / 3598 | 9,2 × 7,6 × 4,6 | vole | 0,555 s |
| Mante | ManteOrchidee | 4340 / 5024 | 7,7 × 12,0 × 10,1 | 6,55 | 0,408 s puis 0,72 s |
| Luciole | LucioleToxique | 2548 / 3344 | 7,6 × 6,2 × 3,8 | vole | 1,672 s |
| Phalene | PhaleneSang | 5892 / 6206 | 36,1 × 22,7 × 14,3 | vole | 1,2 s |
| Chenille | ChenilleEpineuse | 3250 / 4314 | 3,1 × 12,7 × 4,7 | 3,47 | 0,624 s |
| Coccinelle | CoccinelleDoree | 3396 / 3912 | 6,2 × 6,7 × 3,4 | 5,25 | 0,728 s |
| Araignee | AraigneeVeuve | 4972 / 5388 | 9,1 × 10,3 × 4,6 | 6,6 | 0,6 s |
| Scorpion | ScorpionJade | 4832 / 5278 | 9,0 × 13,7 × 8,4 | 4,52 | 0,416 s puis 0,806 s |
| Sauterelle | SauterelleCriquet | 3284 / 3762 | 6,0 × 11,0 × 5,5 | 6,94 | 0,768 s |
| Libellule | LibelluleFeu | 2132 / 2452 | 15,4 × 12,5 × 3,8 | vole | 0,6 s |
| Moustique | MoustiqueToxique | 2950 / 3360 | 9,2 × 8,8 × 4,8 | vole | 0,63 s |
| Bousier | BousierMagma | 5286 / 5712 | 8,4 × 13,4 × 5,6 | 6,6 | 0,75 s |
| MillePattes | MillePattesSpectral | 5740 / 6458 | 8,3 × 25,6 × 4,8 | 8,32 | 0,756 s |
| Bombardier | BombardierAcide | 4168 / 4884 | 7,3 × 11,4 × 4,2 | 5,85 | 0,88 s |

## Contenu

- `blend/` : un fichier Blender par espèce, avec les deux modèles et toutes les animations.
- `fbx/<Espece>/` : les deux modèles à importer, et `animations/` avec un FBX par animation.
- `textures/` : `_Couleur` (déjà dans le FBX) et `_Lueur` (ce qui brille la nuit).
- `insectes.json` : durées, boucles, moment des impacts et vitesses, pour le code du jeu.
- `apercus/` : images de groupe, à la même échelle (`groupe.jpg` pour les six premières espèces, `groupe-renforts.jpg` pour les dix suivantes).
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

Les formes et couleurs sont dans `src/especes.py` (six premières espèces) et
`src/especes_renforts.py` (dix suivantes), les mouvements dans `src/animations.py` et
`src/animations_renforts.py`. `src/catalogue.py` réunit le tout : liste des espèces, durées,
moments d'impact et vitesses.

`build.py` réécrit `blend/`, `fbx/` et `textures/` : une retouche faite à la main dans un
.blend serait écrasée.
