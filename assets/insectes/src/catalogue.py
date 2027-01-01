"""La liste de tous les insectes : modèles, durées, impacts et vitesses."""
from mathutils import Quaternion

import animations
import animations_boss
import animations_modes
import animations_renforts
import especes
import especes_boss
import especes_modes
import especes_renforts
import morts

ESPECES = especes.ESPECES | especes_renforts.ESPECES | especes_boss.ESPECES | especes_modes.ESPECES | especes_modes.BOSS
BOSS = (*especes_boss.ESPECES, *especes_modes.BOSS)
_FONCTIONS = vars(animations) | vars(animations_renforts) | vars(animations_boss) | {k: v for k, v in vars(animations_modes).items() if "_" in k}

# Durées en images, à 30 images par seconde.
DUREES = {
    "Fourmi": dict(Repos=60, Marche=16, Attaque=27, Touche=12, Mort=40, Apparition=42),
    "Scarabee": dict(Repos=72, Marche=32, Attaque=42, Touche=12, Mort=54, Apparition=57),
    "Frelon": dict(Repos=60, Marche=20, Attaque=32, Touche=14, Mort=42, Apparition=48),
    "Mante": dict(Repos=80, Marche=22, Attaque=36, Touche=14, Mort=50, Apparition=57),
    "Luciole": dict(Repos=60, Marche=20, Attaque=57, Touche=14, Mort=42, Apparition=48),
    "Phalene": dict(Repos=48, Marche=30, Attaque=60, Touche=16, Mort=96, Apparition=90),
    "Chenille": dict(Repos=70, Marche=30, Attaque=36, Touche=14, Mort=48, Apparition=54),
    "Coccinelle": dict(Repos=60, Marche=16, Attaque=39, Touche=16, Mort=44, Apparition=45),
    "Araignee": dict(Repos=70, Marche=20, Attaque=36, Touche=12, Mort=50, Apparition=54),
    "Scorpion": dict(Repos=72, Marche=24, Attaque=39, Touche=12, Mort=56, Apparition=57),
    "Sauterelle": dict(Repos=64, Marche=24, Attaque=36, Touche=12, Mort=44, Apparition=45),
    "Libellule": dict(Repos=60, Marche=20, Attaque=36, Touche=14, Mort=46, Apparition=48),
    "Moustique": dict(Repos=60, Marche=20, Attaque=45, Touche=14, Mort=44, Apparition=45),
    "Bousier": dict(Repos=64, Marche=80, Attaque=45, Touche=12, Mort=56, Apparition=60),
    "MillePattes": dict(Repos=80, Marche=30, Attaque=42, Touche=14, Mort=64, Apparition=72),
    "Bombardier": dict(Repos=66, Marche=20, Attaque=48, Touche=12, Mort=46, Apparition=48),
    "Reine": dict(Repos=80, Marche=48, Attaque=54, Attaque2=75, Rage=84, Touche=16, Mort=105, Apparition=120),
    "Colosse": dict(Repos=100, Marche=54, Attaque=60, Attaque2=78, Rage=90, Touche=16, Mort=120, Apparition=135),
    "Tisseuse": dict(Repos=90, Marche=36, Attaque=54, Attaque2=66, Rage=84, Touche=14, Mort=110, Apparition=105),
    "VerLotus": dict(Repos=96, Marche=48, Attaque=60, Attaque2=96, Rage=90, Touche=16, Mort=120, Apparition=120),
    "Shogun": dict(Repos=90, Marche=32, Attaque=48, Attaque2=60, Rage=84, Touche=14, Mort=130, Apparition=120),
    "Cloporte": dict(Repos=70, Marche=20, Attaque=48, Touche=12, Mort=52, Apparition=54),
    "PerceOreille": dict(Repos=64, Marche=16, Attaque=36, Touche=12, Mort=48, Apparition=51),
    "Cigale": dict(Repos=60, Marche=20, Attaque=54, Touche=14, Mort=44, Apparition=48),
    "Guepe": dict(Repos=60, Marche=20, Attaque=39, Touche=14, Mort=42, Apparition=45),
    "Phasme": dict(Repos=90, Marche=32, Attaque=48, Touche=14, Mort=60, Apparition=63),
    "Punaise": dict(Repos=66, Marche=20, Attaque=45, Touche=12, Mort=48, Apparition=48),
    "Lucane": dict(Repos=90, Marche=40, Attaque=51, Attaque2=66, Rage=84, Touche=14, Mort=120, Apparition=105),
    "Ryu": dict(Repos=96, Marche=54, Attaque=57, Attaque2=72, Rage=90, Touche=16, Mort=126, Apparition=120),
}
# Les coups selon le côté, pour tous ; les morts selon l'arme, sauf pour les boss qui ont chacun la leur (voir morts.py).
for _nom, _d in DUREES.items():
    _d.update(morts.TOUCHES if _nom in BOSS else morts.TOUCHES | morts.MORTS)
# Moment où l'attaque touche, entre 0 et 1.
IMPACTS = {
    "Fourmi": [.49], "Scarabee": [.58], "Frelon": [.52], "Mante": [.34, .60], "Luciole": [.88], "Phalene": [.6],
    "Chenille": [.52], "Coccinelle": [.56], "Araignee": [.5], "Scorpion": [.32, .62], "Sauterelle": [.64],
    "Libellule": [.5], "Moustique": [.42], "Bousier": [.5], "MillePattes": [.54], "Bombardier": [.55],
    "Reine": [.54], "Colosse": [.56], "Tisseuse": [.38, .64], "VerLotus": [.56], "Shogun": [.33, .57],
    "Cloporte": [.52], "PerceOreille": [.54], "Cigale": [.54], "Guepe": [.28, .44, .62], "Phasme": [.55], "Punaise": [.5],
    "Lucane": [.53], "Ryu": [.55],
}
IMPACTS2 = {"Reine": [.62], "Colosse": [.6], "Tisseuse": [.55], "VerLotus": [.42, .8], "Shogun": [.36, .48, .6], "Lucane": [.58], "Ryu": [.56]}
# Moment de la rage où remplacer le modèle par sa forme en furie.
BASCULE = .44
# (pas en blocs, part du cycle où le pied touche le sol, nombre de pas dans
# l'animation) : donne la vitesse pour laquelle les pieds ne glissent pas.
PAS = {
    "Fourmi": (9, .6, 1), "Scarabee": (9, .64, 1), "Mante": (12, .6, 1), "Chenille": (8, .6, 1),
    "Coccinelle": (7, .6, 1), "Araignee": (11, .6, 1), "Scorpion": (8, .62, 1), "Sauterelle": (8, .36, 1),
    "Bousier": animations_renforts.PAS_BOUSIER, "MillePattes": (6.5, .5, 2), "Bombardier": (9, .6, 1),
    "Colosse": (17, .66, 1), "Tisseuse": (22, .6, 1), "Shogun": (20, .6, 1),
    "Cloporte": (7, .6, 1), "PerceOreille": (10, .6, 1), "Phasme": (15, .62, 1), "Punaise": (9, .6, 1), "Lucane": (18, .62, 1),
}


SOUPLES = ("Antenne", "Tete", "Abdomen", "Queue", "Trompe", "Palpe", "Moustache", "Etendard", "Drapeau", "Lanterne", "Petale", "Anneau")


def echantillonner(ins, espece, anim):
    """Renvoie [(image, {os: (décalage, quaternion)})], de l'image 1 à la fin."""
    n = DUREES[espece][anim]
    if anim in morts.FONCTIONS:
        poses = morts.jouer(ins, anim, n)
    else:
        f = _FONCTIONS[f"{espece.lower()}_{anim.lower()}"]
        poses = []
        for i in range(n + 1):
            p = animations.Pose(ins)
            f(p, i / n)
            poses.append(p.resoudre())
    avant, res = {}, []
    for i, r in enumerate(poses):
        for os, (l, q) in r.items():   # évite les demi-tours entre deux images
            if os in avant and avant[os].dot(q) < 0:
                q = -q
                r[os] = (l, q)
            avant[os] = Quaternion(q)
        res.append((i + 1, r))
    if anim in morts.MORTS:
        return res                     # des morceaux détachés : ils ont déjà leur propre élan
    # antennes, tête, abdomen et queue suivent le corps avec un temps de retard ; les pattes restent exactes
    return animations.elan(ins, res, lambda os: os.startswith(SOUPLES), anim in ("Repos", "Marche"))
