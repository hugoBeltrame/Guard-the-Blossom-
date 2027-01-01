"""La mort et l'apparition du joueur : son corps, le bouton qui garde sa place et la fleur dont il ressort.

Le corps est décrit par quelques poses (bassin, buste, tête, mains, pieds) reliées par des courbes
douces ; bras et jambes suivent par cinématique inverse. Unités : un bloc du mannequin = 0,2 stud.
Avant vers +Y, droite vers +X, haut vers +Z ; angles en degrés (X négatif = se penche en avant).
"""
import math
import sys
from pathlib import Path

sys.path[:0] = [str(Path(__file__).resolve().parents[2] / d / "src") for d in ("arsenal", "insectes")]
import base  # noqa: E402
import bpy  # noqa: E402,F401  (donne mathutils)
import perso  # noqa: E402
from animations import Pose, cles, sin  # noqa: E402
from base import PALETTE, Objet, melange  # noqa: E402
from mathutils import Euler, Matrix, Quaternion, Vector  # noqa: E402

IPS = 30
# des noms à part : l'export garde ces trois tons, et le jeu les remplace quand on porte une autre fleur
PALETTE.update({"flor1": "#d768c4", "flor2": "#ff9fe0", "flor3": "#ffd0f3"})
R15 = perso.R15


# -- courbes ---------------------------------------------------------------
def courbe(points, t):
    """Passe par tous les points sans jamais les dépasser (Hermite monotone) : pas d'arrêt à chaque pose."""
    ts, vs = [p[0] for p in points], [p[1] for p in points]
    if t <= ts[0]:
        return vs[0]
    if t >= ts[-1]:
        return vs[-1]
    n = len(ts)
    h = [ts[i + 1] - ts[i] for i in range(n - 1)]
    d = [(vs[i + 1] - vs[i]) / h[i] for i in range(n - 1)]
    m = [0.0] * n
    for i in range(1, n - 1):
        if d[i - 1] * d[i] > 0:
            a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (a + b) / (a / d[i - 1] + b / d[i])
    i = max(k for k in range(n - 1) if ts[k] <= t)
    s = (t - ts[i]) / h[i]
    return ((2 * s**3 - 3 * s**2 + 1) * vs[i] + (s**3 - 2 * s**2 + s) * h[i] * m[i]
            + (3 * s**2 - 2 * s**3) * vs[i + 1] + (s**3 - s**2) * h[i] * m[i + 1])


def rot(x=0, y=0, z=0):
    return Euler([math.radians(a) for a in (x, y, z)], "XYZ").to_matrix()


# -- le corps --------------------------------------------------------------
# Repos : mains le long du corps (repère du buste), pieds au sol (repère du monde)
REPOS = {"bassin": (0, 0, 0), "bassin_r": (0, 0, 0), "buste": (0, 0, 0), "tete": (0, 0, 0),
         "main_d": (8, .6, 10), "main_g": (-8, .6, 10), "pied_d": (2.5, 0, 1.6), "pied_g": (-2.5, 0, 1.6),
         "pied_d_r": (0, 0, 0), "pied_g_r": (0, 0, 0), "coude_d": (.7, -.6, -1), "coude_g": (.7, -.6, -1)}

SOL_G, SOL_D = (-2.8, -5.2, 2.6), (2.8, -5.2, 2.6)          # chevilles quand on est à genoux
MORT = [   # (instant, ce qui change)
    (0, {}),
    # le coup : tout part en arrière
    (.05, dict(bassin=(0, -1.2, -.4), bassin_r=(5, 0, 0), buste=(16, 0, -10), tete=(20, 0, 8), main_d=(11, -1, 15), main_g=(-10.5, 1, 14))),
    # il recule d'un pas et se tient la poitrine
    (.15, dict(bassin=(.6, -3, -1.2), bassin_r=(-6, 0, 8), buste=(-20, 4, 12), tete=(-14, 0, -10), main_d=(1.5, 5.4, 15.5), main_g=(-3, 5.2, 14),
               pied_d=(3.2, -5.4, 1.8), pied_d_r=(-12, 0, -6), pied_g=(-2.8, .6, 1.6))),
    (.25, dict(bassin=(-1.2, -2.8, -1.6), bassin_r=(-4, -5, -6), buste=(-12, -7, -10), tete=(8, 6, 12), main_d=(1.2, 5.4, 15.4), main_g=(-9, 3, 10.5),
               pied_d=(3.2, -5, 1.6), pied_g=(-3, .4, 1.6))),
    # les genoux lâchent
    (.36, dict(bassin=(0, -1, -4.2), bassin_r=(-3, 0, 0), buste=(-22, 0, 4), tete=(-18, 0, 0), main_d=(2, 5.4, 15), main_g=(-9, 3, 9.5),
               pied_d=SOL_D, pied_g=SOL_G, pied_d_r=(-88, 0, 0), pied_g_r=(-88, 0, 0))),
    (.41, dict(bassin=(0, -1, -3.7), bassin_r=(0, 0, 0), buste=(-12, 0, 2), tete=(-22, 0, 0), main_d=(2.4, 5.4, 15), main_g=(-9.4, 1.6, 9.5),
               pied_d=SOL_D, pied_g=SOL_G, pied_d_r=(-88, 0, 0), pied_g_r=(-88, 0, 0))),
    # il tend la main vers le ciel, une dernière fois
    (.55, dict(bassin=(0, -1, -3.6), bassin_r=(4, 0, 0), buste=(10, 0, 8), tete=(24, 0, -6), main_d=(9.4, 6, 23.5), main_g=(-9.2, -.4, 9.6), coude_d=(1, -.2, -.6),
               pied_d=SOL_D, pied_g=SOL_G, pied_d_r=(-88, 0, 0), pied_g_r=(-88, 0, 0))),
    (.63, dict(bassin=(0, -1, -3.6), bassin_r=(5, 0, 0), buste=(11, 0, 9), tete=(27, 0, -7), main_d=(9.8, 5.6, 24.6), main_g=(-9.2, -.6, 9.6), coude_d=(1, -.2, -.6),
               pied_d=SOL_D, pied_g=SOL_G, pied_d_r=(-88, 0, 0), pied_g_r=(-88, 0, 0))),
    # le bras retombe, la tête aussi
    (.74, dict(bassin=(0, -.9, -4.2), bassin_r=(-6, 0, 0), buste=(-20, 0, 0), tete=(-34, 0, 0), main_d=(8.6, 1.6, 9.4), main_g=(-9, 1, 9.4),
               pied_d=SOL_D, pied_g=SOL_G, pied_d_r=(-88, 0, 0), pied_g_r=(-88, 0, 0))),
    # et il s'écroule en avant
    (.86, dict(bassin=(0, 3.4, -7.9), bassin_r=(-80, 0, 4), buste=(-3, 0, 6), tete=(14, 0, 34), main_d=(9.6, 1.4, 21), main_g=(-10, 1.2, 15),
               pied_d=(3, -5.8, 2.4), pied_g=(-3, -5.8, 2.4), pied_d_r=(-88, 0, 0), pied_g_r=(-88, 0, 0))),
    (.90, dict(bassin=(0, 3.5, -7.6), bassin_r=(-85, 0, 5), buste=(3, 0, 6), tete=(18, 0, 38), main_d=(9.9, 1, 21.5), main_g=(-10, .8, 15),
               pied_d=(3, -6, 2.4), pied_g=(-3, -6, 2.4), pied_d_r=(-88, 0, 0), pied_g_r=(-88, 0, 0))),
    (1, dict(bassin=(0, 3.5, -8.4), bassin_r=(-89, 0, 5), buste=(0, 0, 6), tete=(6, 0, 42), main_d=(10, .8, 21.5), main_g=(-10, .6, 15),
             pied_d=(3, -6, 2.4), pied_g=(-3, -6, 2.4), pied_d_r=(-88, 0, 0), pied_g_r=(-88, 0, 0))),
]

BLOTTI = dict(bassin=(0, -2.2, -6.1), bassin_r=(-10, 0, 0), buste=(-34, 0, 0), tete=(-34, 0, 0), main_d=(2.6, 7.2, 10.4), main_g=(-2.6, 7.4, 9.4),
              pied_d=(2.6, 1.2, 1.6), pied_g=(-2.6, 1.2, 1.6))
APPARITION = [
    (0, BLOTTI),
    (.12, {**BLOTTI, "buste": (-31, 0, 0), "tete": (-31, 0, 0)}),
    (.24, {**BLOTTI, "buste": (-35, 0, 0), "tete": (-36, 0, 0)}),
    # il ouvre les yeux, se ramasse...
    (.32, {**BLOTTI, "buste": (-26, 0, 0), "tete": (-4, 0, 0)}),
    (.39, dict(bassin=(0, -2.4, -6.4), bassin_r=(-14, 0, -14), buste=(-26, 0, -12), tete=(10, 0, 10), main_d=(7.6, -3, 11), main_g=(-7.6, -3, 11),
               pied_d=(2.8, .6, 1.6), pied_g=(-2.8, .6, 1.6))),
    # ...et bondit en tournant sur lui-même
    (.48, dict(bassin=(0, 0, 6), bassin_r=(6, 0, 110), buste=(9, 0, 8), tete=(14, 0, 0), main_d=(10.5, 2, 25), main_g=(-10.5, 2, 25),
               pied_d=(2.6, -1.5, 7), pied_g=(-2.6, 1.6, 9.4), pied_d_r=(-35, 0, 0), pied_g_r=(-20, 0, 0))),
    (.55, dict(bassin=(0, 0, 7.8), bassin_r=(2, 0, 250), buste=(4, 0, 4), tete=(4, 0, 0), main_d=(12, 1, 21), main_g=(-12, 1, 21),
               pied_d=(2.8, -.8, 9.6), pied_g=(-2.8, 1.4, 11.4), pied_d_r=(-35, 0, 0), pied_g_r=(-20, 0, 0))),
    (.62, dict(bassin=(0, 0, 3), bassin_r=(-3, 0, 345), buste=(-6, 0, 0), tete=(-6, 0, 0), main_d=(11.5, 1, 19), main_g=(-11.5, 1, 19),
               pied_d=(3, .4, 4), pied_g=(-3, .8, 4.4), pied_d_r=(-14, 0, 0), pied_g_r=(-14, 0, 0))),
    # l'atterrissage
    (.68, dict(bassin=(0, -1.8, -4.4), bassin_r=(-12, 0, 360), buste=(-24, 0, 0), tete=(-8, 0, 0), main_d=(10, -2.5, 11), main_g=(-10, -2.5, 11),
               pied_d=(3.2, .2, 1.6), pied_g=(-3.2, .2, 1.6))),
    # le poing vers le ciel : il est de retour
    (.78, dict(bassin=(0, 0, .3), bassin_r=(2, 0, 360), buste=(7, 0, 14), tete=(14, 0, -10), main_d=(6.2, 2.2, 26), main_g=(-8.6, 1.6, 12.4), coude_d=(1, .2, 0),
               pied_d=(3.2, .2, 1.6), pied_g=(-3.2, .2, 1.6))),
    (.88, dict(bassin=(0, 0, .1), bassin_r=(1, 0, 360), buste=(6, 0, 13), tete=(12, 0, -9), main_d=(6.2, 2, 25.6), main_g=(-8.6, 1.6, 12.2), coude_d=(1, .2, 0),
               pied_d=(3.2, .2, 1.6), pied_g=(-3.2, .2, 1.6))),
    (1, dict(bassin_r=(0, 0, 360))),
]


# -- la victoire : toute l'équipe devant le grand sakura, chacun sa pose ------
PRET = dict(bassin=(0, -1, -3.2), bassin_r=(-12, 0, 0), buste=(-16, 0, 0), tete=(2, 0, 0), main_d=(8.6, -2.6, 11), main_g=(-8.6, -2.6, 11),
            pied_d=(3.2, .2, 1.6), pied_g=(-3.2, .2, 1.6))
ECART = dict(pied_d=(3.6, .2, 1.6), pied_g=(-3.6, -.4, 1.6), pied_d_r=(0, 0, -14), pied_g_r=(0, 0, 14))


def battements(pose, debut, n, pas, **haut):
    """La même pose qui rebondit en rythme : `haut` est ce qui change au sommet de chaque temps."""
    res = []
    for i in range(n):
        res += [(debut + i * pas, pose), (debut + (i + .5) * pas, {**pose, **haut})]
    return res


POING = dict(ECART, bassin=(0, 0, -.2), bassin_r=(3, 0, 0), buste=(8, -5, 16), tete=(15, 0, -12), main_d=(9.4, -.4, 27.6), main_g=(-7.4, -1.2, 12.2), coude_d=(1, .2, 0), coude_g=(1, -.6, -.2))
VICTOIRE1 = [   # il saute le poing en l'air, puis le brandit en rythme
    (0, {}), (.1, PRET),
    (.2, dict(bassin=(0, 0, 9), bassin_r=(5, 0, 0), buste=(10, 0, 14), tete=(18, 0, -10), main_d=(9.2, -.4, 27.8), main_g=(-9.4, 0, 13), coude_d=(1, .2, 0),
              pied_d=(2.8, -2.8, 11.6), pied_g=(-2.8, 1.8, 8.6), pied_d_r=(-40, 0, 0), pied_g_r=(-18, 0, 0))),
    (.25, dict(bassin=(0, 0, 9.4), bassin_r=(4, 0, 0), buste=(8, 0, 14), tete=(16, 0, -10), main_d=(9.2, -.4, 27.8), main_g=(-9.4, 0, 13), coude_d=(1, .2, 0),
               pied_d=(2.8, -3, 12), pied_g=(-2.8, 1.8, 9.2), pied_d_r=(-42, 0, 0), pied_g_r=(-18, 0, 0))),
    (.36, {**PRET, "main_d": (7.6, 3.6, 18), "buste": (-20, 0, 8)}),
    *battements(POING, .46, 3, .13, main_d=(10.6, 1.4, 22.6), bassin=(0, 0, -1.6), buste=(1, -2, 10), tete=(8, 0, -8)),
    (.87, POING), (1, {**POING, "buste": (10, -5, 17)}),
]
VE = dict(ECART, bassin=(0, 0, 0), bassin_r=(4, 0, 0), buste=(10, 0, 0), tete=(18, 0, 0), main_d=(11.4, -.2, 26.4), main_g=(-11.4, -.2, 26.4), coude_d=(1, -.1, 0), coude_g=(1, -.1, 0))
VICTOIRE2 = [   # les deux bras au ciel, en sautillant
    (0, {}), (.1, {**PRET, "main_d": (5, 4.4, 13), "main_g": (-5, 4.4, 13)}), (.2, VE),
]
for _i in range(3):
    _t = .24 + .2 * _i
    VICTOIRE2 += [(_t, {**VE, "bassin": (0, 0, -2.6), "bassin_r": (-4, 0, 0), "buste": (0, 0, 0), "main_d": (11, 1.6, 21), "main_g": (-11, 1.6, 21)}),
                  (_t + .09, {**VE, "bassin": (0, 0, 5), "pied_d": (3.8, -1, 6.4), "pied_g": (-3.8, -1, 6.4), "pied_d_r": (-32, 0, -14), "pied_g_r": (-32, 0, 14)})]
VICTOIRE2 += [(.84, {**VE, "bassin": (0, 0, -2.4), "bassin_r": (-4, 0, 0), "buste": (0, 0, 0)}), (.92, VE), (1, {**VE, "buste": (12, 0, 0)})]
FIER = dict(ECART, bassin=(.8, 0, -.1), bassin_r=(2, 4, 0), buste=(9, -4, -8), tete=(10, 0, 12), main_d=(5.4, -1, 9.6), main_g=(-5.4, -1, 9.6), coude_d=(1, -.5, .2), coude_g=(1, -.5, .2))
VICTOIRE3 = [   # les mains sur les hanches, puis le doigt pointé vers le ciel
    (0, {}), (.12, {**FIER, "bassin": (0, 0, -1), "buste": (-6, 0, 0), "tete": (-10, 0, 0)}), (.26, FIER), (.42, {**FIER, "buste": (11, -4, -8), "tete": (13, 0, 14)}),
    (.5, {**FIER, "main_d": (4, 5.4, 12), "buste": (-6, 2, -14), "bassin": (-.6, 0, -1.4)}),
    (.62, {**FIER, "main_d": (10.4, 1, 27.4), "coude_d": (1, 0, 0), "buste": (10, 7, 18), "tete": (18, 0, -14), "bassin": (-.8, 0, 0), "bassin_r": (3, -4, 0)}),
    (.72, {**FIER, "main_d": (10.6, 1.2, 26.6), "coude_d": (1, 0, 0), "buste": (8, 6, 16), "tete": (15, 0, -12), "bassin": (-.8, 0, -.2), "bassin_r": (3, -4, 0)}),
    (1, {**FIER, "main_d": (10.4, 1, 27.2), "coude_d": (1, 0, 0), "buste": (10, 7, 18), "tete": (18, 0, -14), "bassin": (-.8, 0, 0), "bassin_r": (3, -4, 0)}),
]


def _tour(z, haut, bras=1.0):
    """En l'air, à `z` degrés du départ : les pieds tournent avec lui (voir pose_corps)."""
    return dict(bassin=(0, 0, haut), bassin_r=(3, 0, z), buste=(5, 0, 6), tete=(4, 0, 0), main_d=(12 * bras, 2, 18), main_g=(-12 * bras, 2, 18),
                pied_d=(2.6, -1, 1.6 + max(0, haut)), pied_g=(-2.6, 1.4, 1.6 + max(0, haut) * 1.2), pied_d_r=(-25, 0, 0), pied_g_r=(-10, 0, 0))


OUVERT = dict(ECART, bassin=(0, 0, -.6), bassin_r=(2, 0, 360), buste=(9, 0, 0), tete=(12, 0, 0), main_d=(13.4, 3, 19), main_g=(-13.4, 3, 19), coude_d=(.4, -.4, -1), coude_g=(.4, -.4, -1))
VICTOIRE4 = [   # une pirouette, puis les bras grands ouverts et un salut
    (0, {}), (.1, {**PRET, "bassin_r": (-10, 0, -24), "buste": (-10, 0, -24)}), (.19, _tour(120, 7, .6)), (.26, _tour(250, 7.4, .5)), (.33, _tour(345, 2.6, .9)),
    (.4, {**PRET, "bassin_r": (-10, 0, 360), "main_d": (12, 0, 14), "main_g": (-12, 0, 14)}), (.5, OUVERT), (.6, {**OUVERT, "buste": (11, 0, 0), "tete": (16, 0, 0)}),
    (.72, {**OUVERT, "bassin": (0, -1.6, -1.2), "bassin_r": (-16, 0, 360), "buste": (-30, 0, 0), "tete": (-16, 0, 0), "main_d": (2, 5.6, 10), "main_g": (-10.4, -3.6, 14)}),
    (.8, {**OUVERT, "bassin": (0, -1.6, -1.2), "bassin_r": (-16, 0, 360), "buste": (-31, 0, 0), "tete": (-14, 0, 0), "main_d": (2, 5.6, 10), "main_g": (-10.4, -3.6, 14)}),
    (.91, OUVERT), (1, {**OUVERT, "buste": (11, 0, 0), "tete": (15, 0, 0)}),
]
TOURNANTES = (APPARITION, VICTOIRE4)                        # celles où les pieds suivent le tour du corps
VICTOIRES = (VICTOIRE1, VICTOIRE2, VICTOIRE3, VICTOIRE4)


def _jambe(cote, cible, orient, bassin):
    s = 1 if cote == "Right" else -1
    a, b = Vector((0, 0, -4)), Vector((0, 0, -4.4))
    inv = bassin.inverted()
    d = inv @ Vector(cible) - Vector((s * 2.5, 0, 10))
    la, lb = a.length, b.length
    lg = min(max(d.length, 2.2), (la + lb) * .998)
    u = d.normalized()
    devant = Vector((s * .12, 1, 0))                      # le genou plie vers l'avant
    p = devant - u * devant.dot(u)
    if p.length < .15:
        p = Vector((0, 0, 1)) - u * u.z
    p.normalize()
    x = (la * la - lb * lb + lg * lg) / (2 * lg)
    a2 = u * x + p * math.sqrt(max(0, la * la - x * x))
    b2 = u * lg - a2
    n0 = Vector((-1, 0, 0))
    n1 = a2.cross(b2)
    n1 = n1.normalized() if n1.length > 1e-4 else n0
    r1 = perso._repere(a2, n1) @ perso._repere(a, n0).transposed()
    r2 = perso._repere(b2, n1) @ perso._repere(b, n0).transposed()
    pied = inv.to_3x3() @ orient
    return r1.to_quaternion(), (r1.transposed() @ r2).to_quaternion(), (r2.transposed() @ pied).to_quaternion()


def pose_corps(images, t):
    v = {k: [courbe([(i, {**REPOS, **c}[k][a]) for i, c in images], t) for a in range(3)] for k in REPOS}
    pivot = Vector(R15["LowerTorso"][1])
    rb = rot(*v["bassin_r"])
    bassin = Matrix.Translation(pivot + Vector(v["bassin"])) @ rb.to_4x4() @ Matrix.Translation(-pivot)
    pose = {os: (Vector(), Quaternion()) for os in ["Racine", *R15]}
    pose["LowerTorso"] = (Vector(v["bassin"]), rb.to_quaternion())
    pose["UpperTorso"] = (Vector(), rot(*v["buste"]).to_quaternion())
    pose["Head"] = (Vector(), rot(*v["tete"]).to_quaternion())
    lacet = rot(z=v["bassin_r"][2]) if any(images is x for x in TOURNANTES) else Matrix.Identity(3)   # en vol, les pieds tournent avec lui
    for c, k in (("Right", "d"), ("Left", "g")):
        for os, q in zip(("UpperArm", "LowerArm", "Hand"), perso.bras(c, Vector(v["main_" + k]), v["coude_" + k], None, Matrix.Identity(4))):
            pose[c + os] = (Vector(), q)
        for os, q in zip(("UpperLeg", "LowerLeg", "Foot"), _jambe(c, lacet @ Vector(v["pied_" + k]), lacet @ rot(*v[f"pied_{k}_r"]), bassin)):
            pose[c + os] = (Vector(), q)
    return pose


# -- le bouton : il pousse là où le joueur est tombé -----------------------
def bouton(_=0):
    m = Objet(.16)
    tige = [(0, 0, 0), (0, 0, 5), (0, 0, 10), (0, 0, 15)]
    parent = "Racine"
    for i, p in enumerate(tige):
        parent = m.joint(f"Tige{i + 1}", parent, p)
        m.cylindre(parent, p[2] - (4 if i == 0 else 0), p[2] + 5, 1.6 if i < 2 else 1.2, melange(("feuille", "feuille_c", "feuille_s"), i))
    m.joint("Tete", parent, (0, 0, 20))
    m.joint("Coeur", "Tete", (0, 0, 24))
    m.bulle("Coeur", (0, 0, 24.5), (2.4, 2.4, 3.2), "lueur_rose_c")
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        os = m.joint(f"Petale{i + 1}", "Tete", (c * 1.6, s * 1.6, 20.5))
        for z in range(20, 31):
            f = (z - 20) / 10
            r = 1.2 + 3.6 * math.sin(min(1, f * 1.15) * math.pi * .86) ** .8
            for x in range(-6, 6):
                for y in range(-6, 6):
                    px, py = x + .5, y + .5
                    if r - 1.5 < math.hypot(px, py) <= r and px * c > 0 and py * s > 0:
                        m.blocs[(x, y, z)] = (os, "flor1" if f < .25 else ("flor3" if f > .75 else "flor2"))
    for i, (s, z) in enumerate(((1, 6), (-1, 10))):
        os = m.joint(f"Feuille{i + 1}", "Tige2" if i == 0 else "Tige3", (s * 1.2, 0, z))
        for k in range(1, 8):
            large = [1, 2, 2, 3, 2, 1, 1][k - 1]
            for y in range(-large, large):
                m.blocs[(s * k if s > 0 else -k - 1, y, z + (k + 1) // 3)] = (os, "feuille_c" if y in (-1, 0) else "mousse")
    for i in range(5):
        a = i * math.tau / 5
        os = m.joint(f"Motte{i + 1}", "Racine", (math.cos(a) * 3, math.sin(a) * 3, 0))
        m.bulle(os, (math.cos(a) * 3.4, math.sin(a) * 3.4, .4), (1.9, 1.9, 1.7), melange(("bois_s", "bois", "mousse"), i))
    return m


def bouton_pose(p, t, repos):
    vent = sin(t) if repos else 0
    for i in range(1, 5):
        p.tourner(f"Tige{i}", x=-13 + (2.5 * vent if repos else 0), y=2.5 * (sin(t + .1 * i) if repos else 0))
    p.tourner("Tete", x=-38 + (4 * sin(t - .1) if repos else 0))
    for i, s in ((1, 1), (2, -1)):
        p.tourner(f"Feuille{i}", y=s * (6 + (6 * sin(t * 2 + i * .2) if repos else 0)))


def ouvrir_bouton(p, k):
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        p.tourner(f"Petale{i + 1}", x=-math.sin(a) * k, y=math.cos(a) * k)


def bouton_pousse(p, t):
    bouton_pose(p, 0, False)
    p.bouger("Tige1", z=cles(t, (0, -42), (.12, -40), (.62, 1.6), (.78, -.8), (.9, 0)))
    for i in range(1, 5):                                  # la tige se déroule
        p.tourner(f"Tige{i}", x=cles(t, (0, -34), (.45, -30), (.8, 5), (1, 0)), y=9 * math.sin(i) * cles(t, (.2, 1), (.9, 0)))
    ouvrir_bouton(p, cles(t, (.6, 0), (.78, 26), (.92, 8), (1, 10)))
    for i in range(5):
        p.bouger(f"Motte{i + 1}", z=cles(t, (0, -5), (.1 + i * .02, 1.6), (.3, 0)))
        p.tourner(f"Motte{i + 1}", z=60 * cles(t, (0, 1), (.3, 0)))
    for i, s in ((1, 1), (2, -1)):
        p.tourner(f"Feuille{i}", y=-s * cles(t, (.4, 95), (.75, -14), (.95, 0)))


def bouton_repos(p, t):
    bouton_pose(p, t, True)
    bat = max(0, math.sin(math.tau * t * 2)) ** 3           # il respire comme un coeur
    ouvrir_bouton(p, 10 + 9 * bat)
    p.bouger("Coeur", z=.8 * bat)
    p.tourner("Coeur", z=360 * t)


def bouton_attente(p, t):
    """Toute l'attente avant le retour : la pousse perce, grandit d'un cran à chaque grand battement, gonfle, puis tremble."""
    crans = (.09, .3, .5, .7, .88)
    haut = cles(t, (0, -46), (.03, -42), (.075, -17), (.095, -20), (.3, -20), (.325, -11.5), (.345, -14), (.5, -14), (.525, -6), (.545, -8.5),
                (.7, -8.5), (.725, -1.5), (.745, -3.5), (.88, -3.5), (.905, 1.6), (.925, 0))
    plie = max(0, min(1, (haut + 20) / 17))                 # il sort bien droit de terre, puis il penche la tête
    p.bouger("Tige1", z=haut)
    # le coeur bat de plus en plus vite, de plus en plus fort
    bat = max(0, math.sin(math.tau * (9 * t + 14 * t * t))) ** 3 * min(1, t * 8)
    fort = .35 + .65 * t
    vent = sin(6 * t)
    peur = max(0, (t - .9) / .1)                            # la fin : il tremble, il va s'ouvrir
    for i in range(1, 5):
        p.tourner(f"Tige{i}", x=plie * (-13 * (1 - .75 * peur) + 2.5 * vent), y=(.3 + .7 * plie) * 3 * sin(5 * t + .1 * i) + 2.2 * peur * sin(46 * t + i * .3))
    p.tourner("Tete", x=plie * (-38 * (1 - .9 * peur) + 4 * sin(6 * t - .1)), z=40 * cles(t, (.5, 0), (.56, 1), (1, 1)))
    ouvrir_bouton(p, 2 + 12 * bat * fort + 5 * cles(t, (.45, 0), (.9, 1)) - 6 * peur)
    p.bouger("Coeur", z=(1.2 * bat + 1.4 * peur) * fort)
    p.tourner("Coeur", z=360 * (2 * t + 5 * t * t))
    for i in range(5):
        saut = sum(cles(t, (d - .004, 0), (d + .012, 1.8), (d + .04, 0)) for d in crans)
        p.bouger(f"Motte{i + 1}", z=cles(t, (0, -5), (.03 + i * .004, 1.6), (.06, 0)) + saut)
        p.tourner(f"Motte{i + 1}", z=60 * cles(t, (0, 1), (.06, 0)))
    for i, s in ((1, 1), (2, -1)):
        d = (.5, .7)[i - 1]                                 # une feuille se déplie, puis l'autre
        p.tourner(f"Feuille{i}", y=-s * (cles(t, (d, 95), (d + .04, -18), (d + .09, 0)) - 6 - 6 * sin(8 * t + i * .2)))


def bouton_eclot(p, t):
    bouton_pose(p, 0, False)
    k = cles(t, (0, 0), (.25, 1), (1, 1))
    for i in range(1, 5):
        p.tourner(f"Tige{i}", x=13 * k)
    p.tourner("Tete", x=38 * k)
    ouvrir_bouton(p, cles(t, (0, 10), (.2, -4), (.5, 118), (.7, 104), (1, 110)))
    p.bouger("Coeur", z=cles(t, (.25, 0), (.8, 46)))
    p.bouger("Tige1", z=cles(t, (.6, 0), (1, -44)))
    for i in range(5):
        p.bouger(f"Motte{i + 1}", z=cles(t, (.7, 0), (1, -5)))


# -- la grande fleur : le joueur en ressort --------------------------------
PETALES = 6


def fleur(_=0):
    m = Objet(.25)
    m.joint("Calice", "Racine", (0, 0, 0))
    m.cylindre("Calice", -2, 1, 7.4, melange(("feuille", "mousse", "feuille_c"), 2), rayon2=8.4)
    m.joint("Disque", "Calice", (0, 0, 1))
    m.cylindre("Disque", 1, 2, 5.6, lambda x, y, z: "coeur" if (int(x + 40) + int(y + 40)) % 3 else "or")
    for i in range(PETALES):
        a = i * math.tau / PETALES
        u = Vector((math.cos(a), math.sin(a), 0))
        bas = m.joint(f"Petale{i + 1}_Bas", "Calice", tuple(u * 6 + Vector((0, 0, 1))))
        haut = m.joint(f"Petale{i + 1}_Haut", bas, tuple(u * 10 + Vector((0, 0, 12))))
        demi = math.pi / PETALES
        for z in range(1, 27):
            f = (z - 1) / 25
            r = 6 + 4.6 * math.sin(min(1, f * 1.35) * math.pi / 2) - 9.6 * max(0, f - .45) ** 1.25 / .55**1.25
            r = max(r, 1.2)
            n = int(r) + 2
            for x in range(-n, n):
                for y in range(-n, n):
                    px, py = x + .5, y + .5
                    d = math.hypot(px, py)
                    e = (math.atan2(py, px) - a + math.pi) % math.tau - math.pi
                    if r - 1.35 < d <= r and abs(e) <= demi:
                        nervure = abs(e) * d < .8
                        c = "flor1" if f < .14 else ("flor3" if f > .82 or nervure else "flor2")
                        m.blocs[(x, y, z)] = (haut if z >= 12 else bas, c)
    for i in range(7):                                      # étamines qui brillent
        a = i * math.tau / 7 + .3
        x, y = math.cos(a) * 4.2, math.sin(a) * 4.2
        os = m.joint(f"Etamine{i + 1}", "Disque", (x, y, 2))
        for z in range(2, 7 + i % 2):
            m.blocs[(math.floor(x), math.floor(y), z)] = (os, "flor3")
        m.blocs[(math.floor(x), math.floor(y), 7 + i % 2)] = (os, "lueur_or")
    for i in range(6):                                      # racines qui percent la terre
        a = i * math.tau / 6 + math.pi / 6
        u = Vector((math.cos(a), math.sin(a), 0))
        parent = "Racine"
        for k in range(3):
            c = u * (8.5 + 3.6 * k) + Vector((0, 0, [.5, 1.6, .2][k]))
            parent = m.joint(f"Racine{i + 1}_{k + 1}", parent, tuple(c - u * 1.8))
            m.bulle(parent, tuple(c), (2.6 - .5 * k, 2.6 - .5 * k, 1.9 - .4 * k), melange(("bois_s", "ecorce", "bois", "mousse"), i * 3 + k))
    for i in range(10):                                     # pétales qui s'envolent
        os = m.joint(f"Vol{i + 1}", "Racine", (0, 0, 6))
        for x, y in ((0, 0), (1, 0), (0, 1), (-1, 0)):
            m.blocs[(x, y, 6)] = (os, "flor3" if i % 2 else "flor2")
    return m


def petale(p, i, bas, haut):
    """bas, haut : ouverture en degrés, 0 = bouton fermé."""
    a = i * math.tau / PETALES
    p.tourner(f"Petale{i + 1}_Bas", x=-math.sin(a) * bas, y=math.cos(a) * bas)
    p.tourner(f"Petale{i + 1}_Haut", x=-math.sin(a) * haut, y=math.cos(a) * haut)


def fleur_eclosion(p, t):
    fond = -36
    # le bouton jaillit en vrillant, tremble, puis chaque pétale s'ouvre à son tour
    monte = cles(t, (.02, fond), (.17, 2.4), (.22, -1.2), (.27, 0), (.86, 0), (1, fond))
    p.bouger("Calice", z=monte)
    p.tourner("Calice", z=cles(t, (.02, -150), (.24, 0)))
    tremble = cles(t, (.24, 0), (.3, 1), (.37, 1.6), (.4, 0)) * sin(t * 26)
    p.tourner("Calice", x=2.4 * tremble, y=1.8 * tremble * sin(t * 9))
    serre = cles(t, (.27, 0), (.37, -7), (.4, 0))           # il se serre juste avant d'éclater
    for i in range(PETALES):
        d = .37 + .018 * i
        o = cles(t, (d, 0), (d + .11, 1.14), (d + .17, .94), (d + .22, 1), (.84, 1), (.95, 1.32))
        petale(p, i, 62 * o + serre, 34 * o + 5 * sin(t * 3 - i * .15) * cles(t, (.6, 0), (.7, 1)) + serre * .6)
    for i in range(7):
        a = i * math.tau / 7 + .3
        k = cles(t, (.4, 0), (.5, 36), (.58, 22), (.8, 26))
        p.tourner(f"Etamine{i + 1}", x=-math.sin(a) * k + 5 * sin(t * 4 + i * .2), y=math.cos(a) * k)
    for i in range(6):
        a = i * math.tau / 6 + math.pi / 6
        d = .012 * i
        for k in range(3):
            q = cles(t, (d + .03 * k, 1), (d + .1 + .03 * k, -.2), (d + .16 + .03 * k, 0), (.86, 0), (.97, 1))
            p.bouger(f"Racine{i + 1}_{k + 1}", z=(-9 if k == 0 else -2) * q)
            p.tourner(f"Racine{i + 1}_{k + 1}", x=math.sin(a) * 50 * q, y=-math.cos(a) * 50 * q)
    for i in range(10):
        d = .4 + .012 * i
        f = max(0, min(1, (t - d) / (.98 - d)))
        a = i * 2.4 + 2.6 * f
        r = 3 + (13 + 4 * (i % 3)) * (1 - (1 - f) ** 2)
        haut = (21 + 5 * (i % 4)) * math.sin(math.pi * min(1, f * 1.02)) if f > 0 else -20
        p.bouger(f"Vol{i + 1}", x=r * math.cos(a), y=r * math.sin(a), z=haut - (12 * max(0, f - .9) * 10 if f > .9 else 0) - 2)
        p.tourner(f"Vol{i + 1}", x=520 * f + i * 40, y=300 * f, z=260 * f)


def echantillonner(m, n, fn):
    res, avant = [], {}
    for i in range(n + 1):
        if isinstance(fn, list):
            pose = pose_corps(fn, i / n)
        else:
            p = Pose(m)
            fn(p, i / n)
            pose = p.resoudre()
        for os, (_, q) in pose.items():
            if os in avant and avant[os].dot(q) < 0:
                q.negate()
            avant[os] = q
        res.append((i + 1, pose))
    return res


# nom -> (fabrique, {animation: (images, fonction, boucle)})
CATALOGUE = {
    "Corps": (perso.mannequin, {"Mort": (78, MORT, False), "Apparition": (78, APPARITION, False),
                               **{f"Victoire{i + 1}": (114, v, False) for i, v in enumerate(VICTOIRES)}}),
    "Bouton": (bouton, {"Pousse": (36, bouton_pousse, False), "Repos": (60, bouton_repos, True), "Attente": (360, bouton_attente, False), "Eclot": (24, bouton_eclot, False)}),
    "Fleur": (fleur, {"Eclosion": (84, fleur_eclosion, False)}),
}
