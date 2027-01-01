# Insectes de Guard the Blossom

Vingt-deux espèces, chacune avec une variante renforcée, et six animations par espèce.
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
| Cloporte | CloporteObsidienne | 2248 / 2960 | 7,8 × 13,5 × 3,6 | 5,25 | 0,832 s |
| PerceOreille | PerceOreilleRoyal | 3112 / 3410 | 7,0 × 15,2 × 3,5 | 7,81 | 0,648 s |
| Cigale | CigaleDoree | 2802 / 3084 | 13,0 × 8,6 × 4,4 | vole | 0,972 s |
| Guepe | GuepeRonin | 2940 / 3128 | 9,2 × 10,4 × 6,4 | vole | 0,364 s puis 0,572 s puis 0,806 s |
| Phasme | PhasmeFantome | 4498 / 4628 | 12,0 × 21,3 × 11,7 | 6,8 | 0,88 s |
| Punaise | PunaiseVenin | 3006 / 3256 | 9,2 × 10,0 × 3,0 | 6,08 | 0,75 s |

## Boss

Sept boss, chacun avec une forme en furie pour la deuxième moitié du combat. En plus des six
animations habituelles, ils ont `Attaque2` et `Rage`. Pendant `Rage`, le jeu remplace le modèle
par sa forme en furie au moment indiqué (`bascule_s` dans `insectes.json`).

| Boss | En furie | Triangles | Envergure × longueur × hauteur (studs) | Vitesse de marche | Impact de l'attaque | Impact de l'attaque 2 | Bascule |
|---|---|---|---|---|---|---|---|
| Reine | ReineFurie | 15420 / 16158 | 59,0 × 36,5 × 31,0 | vole | 0,972 s | 1,55 s | 1,232 s |
| Colosse | ColosseFurie | 17714 / 18922 | 43,2 × 54,6 × 49,2 | 8,59 | 1,12 s | 1,56 s | 1,32 s |
| Tisseuse | TisseuseFurie | 18158 / 19546 | 49,0 × 45,0 × 28,0 | 15,28 | 0,684 s puis 1,152 s | 1,21 s | 1,232 s |
| VerLotus | VerLotusFurie | 17532 / 18306 | 30,0 × 45,0 × 59,4 | libre, sous terre | 1,12 s | 1,344 s puis 2,56 s | 1,32 s |
| Shogun | ShogunFurie | 15602 / 16256 | 29,0 × 50,0 × 41,5 | 15,62 | 0,528 s puis 0,912 s | 0,72 s puis 0,96 s puis 1,2 s | 1,232 s |
| Lucane | LucaneFurie | 16236 / 17776 | 35,0 × 48,5 × 34,0 | 10,89 | 0,901 s | 1,276 s | 1,232 s |
| Ryu | RyuFurie | 14680 / 16042 | 62,0 × 64,0 × 31,0 | vole | 1,045 s | 1,344 s | 1,32 s |

- **Reine** (Reine de la ruche) : plante son dard, puis appelle son essaim. Elle vole.
- **Colosse** (Colosse des racines) : soulève tout avec sa corne, puis provoque un séisme.
- **Tisseuse** (Tisseuse aux mille fils) : deux coups de lance avec ses pattes, puis un jet de toile.
- **VerLotus** (Ver-lotus) : s'abat pour mordre, puis souffle du pollen de gauche à droite. Le bas
  de son corps descend 12,6 studs sous le sol, exprès : il faut le poser à hauteur du sol.
- **Shogun** (Shogun mante) : deux coupes croisées, puis un tourbillon de lames.
- **Lucane** (Lucane daimyo) : le dernier boss de la difficulté normale.
- **Ryu** (Dragon Ryu) : le dernier boss de la difficulté difficile. Il vole.

Cloporte, PerceOreille et Cigale arrivent en normale ; Guepe, Phasme et Punaise en difficile.

## Contenu

- `blend/` : un fichier Blender par espèce, avec les deux modèles et toutes les animations.
- `fbx/<Espece>/` : les deux modèles à importer, et `animations/` avec un FBX par animation.
- `textures/` : `_Couleur` (déjà dans le FBX) et `_Lueur` (ce qui brille la nuit).
- `insectes.json` : durées, boucles, moment des impacts et vitesses, pour le code du jeu.
- `apercus/` : images de groupe, à la même échelle (`groupe.jpg` pour les six premières espèces, `groupe-renforts.jpg` pour les dix suivantes, `boss.jpg` pour les boss).
- `src/` : les scripts qui fabriquent tout.

Animations : `Repos` et `Marche` (vol pour les volants) tournent en boucle ;
les autres se jouent une fois.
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
`src/especes_renforts.py` (dix suivantes) et `src/especes_boss.py` (boss). Les mouvements sont
dans les trois fichiers `src/animations*.py` du même nom. `src/catalogue.py` réunit le tout : liste des espèces, durées,
moments d'impact et vitesses.

`build.py` réécrit `blend/`, `fbx/` et `textures/` : une retouche faite à la main dans un
.blend serait écrasée.

## Coups et morts selon l'arme

`src/morts.py` fabrique, pour chaque espèce, trois réactions (`ToucheDos`, `ToucheDroite`, `ToucheGauche`) et neuf morts :
`MortCoupe`, `MortEcrase`, `MortPerce`, `MortPerceDos`, `MortExplose`, `MortGel`, `MortFeu`, `MortPoison` et `MortVent`. Les boss gardent leur propre mort.
Le choix de la mort selon l'arme est dans `jeu/src/partage/Equilibrage.luau` (`E.mort`).
Pour les voir en planche : `python src/voir.py planche.png Scarabee MortCoupe,MortGel`.
