# Arsenal de Guard the Blossom

Armes, murs, tourelles et pièges en blocs, dans le même style et à la même échelle que les insectes
et la map : 1 unité Blender = 1 stud, l'avant vers +Y (-Z dans Roblox), le sol à 0.

43 objets, 119 modèles, 149 animations d'objets et 15 gestes de personnage.
Les niveaux d'un même objet ont le même squelette : les animations servent à tous.

### Armes

| Objet | Version améliorée | Triangles | Largeur × profondeur × hauteur (studs) | Geste | Impact |
|---|---|---|---|---|---|
| EpeePetale | EpeeGrandSakura | 292 / 472 | 1,6 × 1,8 × 8,5 | Epee | 0,264 s |
| HachePierre | HacheCristal | 538 / 674 | 1,0 × 3,2 × 6,2 | Recolte | 0,4 s |
| PiochePierre | PiocheJade | 542 / 638 | 1,3 × 4,8 × 6,1 | Recolte | 0,4 s |
| MasseTronc | MasseBraise | 842 / 938 | 2,6 × 3,6 × 7,3 | Lourd | 0,5 s |
| LanceBambou | LanceFrelon | 318 / 510 | 1,0 × 1,8 × 10,4 | Estoc | 0,252 s |
| FauxMante | FauxOrchidee | 662 / 770 | 1,0 × 4,8 × 9,1 | Faux | 0,416 s |
| DagueDard | DagueVenin | 174 / 174 | 0,8 × 1,4 × 5,6 | Dagues | 0,224 s, 0,528 s |
| BouclierScarabee | BouclierCristal | 1398 / 1448 | 4,2 × 3,2 × 5,3 | Parade | 0,2 s |
| SceptreFleur | SceptreCristal | 1264 / 1712 | 2,7 × 3,0 × 10,1 | Sort | 0,533 s |
| ArcBranche | ArcFleuri | 870 / 970 | 1,0 × 4,5 × 8,0 | TirArc | 0,68 s |
| ArbaleteBambou | ArbaleteViolette | 632 / 728 | 5,1 × 7,0 × 2,4 | TirArbalete | 0,213 s |
| FrondeFourche | FrondeDoree | 680 / 680 | 2,4 × 0,8 × 4,2 | TirFronde | 0,541 s |
| CanonGraines | CanonBraise | 1132 / 1228 | 1,9 × 6,4 × 3,5 | TirCanon | 0,139 s |
| BombeLuciole | BombeToxique | 610 / 610 | 3,6 × 2,5 × 4,3 | Lancer | 0,368 s |
| FouetLiane | FouetRose | 666 / 666 | 0,6 × 1,3 × 11,5 | Fouet | 0,477 s |
| EventailPetale | EventailTempete | 1324 / 1468 | 1,0 × 7,7 × 6,6 | Eventail | 0,433 s |

### Murs

| Objet | Triangles (bois / pierre / sakura) | Largeur × profondeur × hauteur (studs) | S'ouvre |
|---|---|---|---|
| Mur | 970 / 1418 / 1074 | 8,0 × 2,4 × 8,8 |  |
| Muret | 856 / 818 / 734 | 8,0 × 2,4 × 4,4 |  |
| Meurtriere | 1044 / 1340 / 1236 | 8,0 × 2,4 × 8,8 | oui |
| MurPorte | 710 / 1076 / 824 | 8,0 × 3,6 × 9,6 | oui |
| Portail | 3054 / 3132 / 3260 | 24,0 × 3,6 × 16,4 | oui |
| Pilier | 368 / 368 / 368 | 3,2 × 3,2 × 12,4 |  |
| Rempart | 1112 / 1634 / 1316 | 8,0 × 5,2 × 8,8 |  |
| Escalier | 614 / 614 / 614 | 8,0 × 8,0 × 6,8 |  |
| Socle | 440 / 440 / 440 | 8,0 × 8,0 × 4,8 |  |

### Tourelles

Chaque tourelle a trois améliorations (`src/ameliorees.py`), deux fois plus fines que la base (blocs de 0,15 stud, formes dans `src/formes.py`)
et posées sur le même squelette. Entre parenthèses : les triangles (20 000 au plus par maillage dans Roblox).

| Base | Amélioration 1 | Amélioration 2 | Amélioration 3 |
|---|---|---|---|
| Baliste (2038) | BalisteRoyale (4946) | BalisteFaucon (6738) | BalisteDragon (9712) |
| Catapulte (2052) | CatapulteBraise (7864) | CatapulteOni (9532) | CatapulteVolcan (11526) |
| Tournesol (2022) | TournesolRose (8278) | TournesolImperial (10962) | TournesolLevant (12496) |
| MortierChampignon (2866) | MortierLunaire (10100) | MortierRoyal (11328) | MortierCeleste (12222) |
| CracheGraines (4020) | CracheOrchidee (13186) | CracheTriple (16004) | CracheHydre (19450) |
| TotemLucioles (1144) | TotemToxique (5624) | TotemHibou (7350) | TotemPhenix (10558) |
| Ruche (3876) | RucheRoyale (12614) | RucheFrelon (12748) | RucheImperiale (12682) |
| CristalSakura (3100) | CristalGivre (8938) | CristalOrage (10754) | CristalCeleste (18514) |
| Dionee (4068) | DioneeVorace (17344) | DioneeCornue (17504) | DioneeDragon (19734) |
| MoulinPetales (1626) | MoulinTempete (9422) | MoulinPagode (8644) | MoulinTyphon (11006) |
| LotusSoigneur (2516) | LotusSacre (14684) | LotusKoi (15954) | LotusLune (17240) |
| PommeDePin (2538) | PommeDeBraise (8688) | PommeSamourai (8842) | PommeTonnerre (11012) |

### Pièges

| Objet | Version améliorée | Triangles | Largeur × profondeur × hauteur (studs) | Impact |
|---|---|---|---|---|
| PicsBambou | PicsViolets | 500 / 500 | 7,7 × 7,7 × 4,2 | 0,168 s |
| MachoireVerte | MachoireViolette | 948 / 948 | 8,3 × 7,0 × 3,5 | 0,192 s |
| Ronces | RoncesRoses | 2570 / 2570 | 7,0 × 7,0 × 4,5 | 0,36 s |
| TroncBalancier | TroncBraise | 1442 / 1442 | 8,3 × 3,8 × 9,0 | 0,264 s, 0,66 s |
| ChampignonRebond | RebondLunaire | 1148 / 1148 | 7,7 × 7,7 × 3,5 | 0,192 s |
| FlaqueMiel | FlaqueSeve | 650 / 650 | 9,0 × 7,7 × 1,9 | 0,24 s |

## Contenu

- `blend/` : un fichier Blender par objet, avec tous ses niveaux et ses animations. `Personnage.blend` contient les gestes.
- `fbx/<famille>/<Objet>/` : les modèles à importer, et `animations/` avec un FBX par animation.
- `gestes/` : les gestes du personnage (R15), au format Roblox `.rbxmx`.
- `icones/` : une image transparente de 256 pixels par modèle, pour les menus de fabrication.
- `textures/` : `_Couleur` (déjà dans le FBX) et `_Lueur` (ce qui brille la nuit).
- `arsenal.json` : durées, boucles, moments des impacts, tailles, pour le code du jeu.
- `src/` : les scripts qui fabriquent tout.

| Famille | Animations |
|---|---|
| Armes | `Repos` (boucle), `Action` (corde qui se tend, éventail qui s'ouvre…), à jouer en même temps que le geste |
| Murs | `Construction`, `Touche`, `Destruction`, et `Ouvrir` / `Fermer` pour les portes et les volets |
| Tourelles | `Repos` (boucle), `Tir`, `Touche`, `Construction`, `Destruction` |
| Pièges | `Repos` (boucle), `Declenche`, `Construction`, `Destruction` |

## Placer et viser

- **Grille** : 8 studs. Un mur occupe une case, le portail trois. L'escalier se pose sur la case derrière le rempart.
- **Portes** : l'animation ne déplace que l'image. Le code doit aussi enlever la collision quand la porte est ouverte.
- **Tourelles** : tourner l'os `Tourelle` (axe vertical) puis `Canon` (haut et bas) pour viser.
- **Projectiles** : dans `Tir` et `Action`, le projectile du modèle part puis revient chargé. C'est un effet visuel :
  le vrai projectile est à créer par le code au moment `impacts_s`.
- **Construction et destruction** : les pièces sortent du sol et y retournent, il faut donc un sol opaque dessous.

## Importer dans Roblox Studio

**L'import n'a pas encore été essayé dans Studio.** Commencer par `Mur`, `Baliste` et `EpeePetale`.

1. **Import 3D** > le FBX du modèle. Garder *Scale Unit* sur **Stud**, *Rig Type* sur **Custom**,
   et activer *Keep Zero Influence Bones* (certains os sont vides dans la version de base, exprès).
2. Animations des objets : **éditeur d'animation** sur le modèle, puis *From File* et un FBX de `animations/`.
   Type de rig : **Custom** ; pose de repos : **Imported Rig**. Cocher la boucle pour `Repos`, puis publier.
3. Armes : mettre le modèle dans un **Tool**, avec une pièce `Handle` à l'origine du modèle (la poignée est au point 0).
   La prise par défaut du Tool oriente l'arme dans le bon sens. Les dagues vont par paire : une copie dans chaque main.
4. Gestes : glisser le `.rbxmx` dans Studio, puis clic droit > *Save to Roblox* pour obtenir son identifiant.
   Seuls le buste, la tête et les bras bougent, le joueur peut donc courir en frappant. Le marqueur `Impact` donne le moment du coup.
5. Lueur la nuit : **SurfaceAppearance** avec `_Couleur` en *ColorMap* et `_Lueur` en *EmissiveMask*.

## Modifier et reconstruire

```
pip install bpy numpy
python src/build.py                  # tout, ou : python src/build.py Baliste
python src/verifier.py               # relit les FBX et les compare aux .blend
python src/icones.py                 # les icônes
python src/apercus.py                # l'image de groupe
python src/poses.py planche.png Baliste:Tir EpeePetale:Action    # contrôle d'une animation
```

Les formes sont dans `src/armes.py`, `murs.py`, `tourelles.py` et `pieges.py`, les couleurs dans `base.py`,
les mouvements dans `mouvements.py` et les gestes dans `perso.py`. Le moteur voxel est celui de `assets/insectes/src`.
`build.py` réécrit `blend/`, `fbx/`, `gestes/` et `textures/` : une retouche faite à la main dans un .blend serait écrasée.
