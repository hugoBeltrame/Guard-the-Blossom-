"""La liste de tous les insectes : modèles, durées, impacts et vitesses."""
from mathutils import Quaternion

import animations
import animations_renforts
import especes
import especes_renforts

ESPECES = especes.ESPECES | especes_renforts.ESPECES
_FONCTIONS = vars(animations) | vars(animations_renforts)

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
}
# Moment où l'attaque touche, entre 0 et 1.
IMPACTS = {
    "Fourmi": [.49], "Scarabee": [.58], "Frelon": [.52], "Mante": [.34, .60], "Luciole": [.88], "Phalene": [.6],
    "Chenille": [.52], "Coccinelle": [.56], "Araignee": [.5], "Scorpion": [.32, .62], "Sauterelle": [.64],
    "Libellule": [.5], "Moustique": [.42], "Bousier": [.5], "MillePattes": [.54], "Bombardier": [.55],
}
# (pas en blocs, part du cycle où le pied touche le sol, nombre de pas dans
# l'animation) : donne la vitesse pour laquelle les pieds ne glissent pas.
PAS = {
    "Fourmi": (9, .6, 1), "Scarabee": (9, .64, 1), "Mante": (12, .6, 1), "Chenille": (8, .6, 1),
    "Coccinelle": (7, .6, 1), "Araignee": (11, .6, 1), "Scorpion": (8, .62, 1), "Sauterelle": (8, .36, 1),
    "Bousier": animations_renforts.PAS_BOUSIER, "MillePattes": (6.5, .5, 2), "Bombardier": (9, .6, 1),
}


def echantillonner(ins, espece, anim):
    """Renvoie [(image, {os: (décalage, quaternion)})], de l'image 1 à la fin."""
    n = DUREES[espece][anim]
    f = _FONCTIONS[f"{espece.lower()}_{anim.lower()}"]
    avant, res = {}, []
    for i in range(n + 1):
        p = animations.Pose(ins)
        f(p, i / n)
        r = p.resoudre()
        for os, (l, q) in r.items():   # évite les demi-tours entre deux images
            if os in avant and avant[os].dot(q) < 0:
                q = -q
                r[os] = (l, q)
            avant[os] = Quaternion(q)
        res.append((i + 1, r))
    return res
