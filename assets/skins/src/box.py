"""Les box de skins et celles des compagnons : six coffres, un seul squelette, trois animations (Repos, Secoue, Ouvre)."""
import math

import bpy  # noqa: F401  (donne mathutils)
import skins as S  # noqa: F401  (chemins et palette)
from animations import cles, sin
from base import PALETTE, Objet, bois, corde, melange

PALETTE.update({
    "bb.b1": "#6e3f26", "bb.b2": "#94582f", "bb.b3": "#b97a44", "bb.r1": "#e07fcf", "bb.r2": "#ffb3ea", "bb.v": "#6fbf3a", "bb.v2": "#a4e05c",
    "bl.b1": "#2f4f8f", "bl.b2": "#3f74c4", "bl.b3": "#7fb2f0", "bl.o1": "#b98a2a", "bl.o2": "#f2c84b", "bl.p1": "#ff9fe0", "bl.p2": "#ffe0f7",
    "bd.b1": "#5a0d18", "bd.b2": "#a51c28", "bd.b3": "#d6382f", "bd.o1": "#b0741a", "bd.o2": "#f0b32e", "bd.o3": "#ffe27d", "bd.n": "#1d1013",
    "bc.b1": "#c3cfe6", "bc.b2": "#f1f5ff", "bc.o1": "#c79a3a", "bc.o2": "#efc862", "bc.o3": "#fff0b8", "bc.c": "#8fd4ff",
    "bp.b1": "#c86f3a", "bp.b2": "#f09a52", "bp.b3": "#ffbd7a", "bp.o1": "#7a4326", "bp.o2": "#fff0dc", "bp.r": "#ff8fb8", "bp.n": "#3a2024", "bp.v": "#6fbf3a",
    "bq.b1": "#3d1f66", "bq.b2": "#5b2f96", "bq.b3": "#7a46bd", "bq.o1": "#c4811c", "bq.o2": "#f6b93b", "bq.o3": "#ffe08a", "bq.r": "#ff9fc8", "bq.n": "#1f1030", "bq.g": "#d9283c",
    "bx.dedans": "#fff3c4", "bx.fond": "#ffdf7a",
})
IPS = 30


def coffre(m, p, b1, b2, b3, o1, o2, planches=True):
    """Caisse de 20 x 14 x 11 et son couvercle bombé, charnière à l'arrière. L'avant regarde +Y."""
    def mur(x, y, z):
        coin = abs(x) > 8 and abs(y) > 5
        if coin or z < 2 or z > 9:
            return o1 if (z < 1 or z > 10) else o2
        return b1 if planches and int(z + 40) % 3 == 0 else (b3 if int(z + 40) % 3 == 1 and planches else b2)
    m.boite("Caisse", (-10, -7, 0), (10, 7, 11), mur)
    m.creuser((-8, -5, 2), (8, 5, 12))
    m.boite("Caisse", (-8, -5, 1), (8, 5, 3), "bx.fond")
    r = lambda y, z: math.hypot(y / 7.6, (z - 11) / 6.4)

    def dome(x, y, z):
        if abs(x) > 8 or z < 13 or 3 < abs(x) < 5:
            return o2 if int(z) % 2 else o1
        return b1 if planches and int(y + 40) % 3 == 0 else b2
    m.remplir("Couvercle", (0, 0, 14), (10, 8, 4), lambda x, y, z: abs(x) < 10 and z > 11 and r(y, z) < 1, dome)
    m.creuser((-8, -5, 11), (8, 5, 14))


def box(n):
    m = Objet(.2)
    m.joint("Caisse", "Racine", (0, 0, 0))
    m.joint("Couvercle", "Caisse", (0, -7, 11))
    m.joint("Serrure", "Couvercle", (0, 8, 11))
    for i in range(6):
        a = i * math.tau / 6
        m.joint(f"Eclat{i + 1}", "Racine", (math.cos(a) * 14, math.sin(a) * 14, 10))
    if n == 0:                                              # Bourgeon : bois, lianes et fleurs
        coffre(m, "bb", "bb.b1", "bb.b2", "bb.b3", "bb.b1", "bb.b3")
        for x in (-9, 8):
            m.liane("Caisse", x, 7, 10, 7, "bb.v")
        m.touffe("Couvercle", (-7, 0, 17), (4, 4, 2.4), ("bb.v", "bb.v2"))
        m.touffe("Couvercle", (7, -1, 17), (3, 4, 2), ("bb.v2", "bb.v"))
        m.tige("Couvercle", [(0, 0, 16), (0, 0, 20)], 1.2, "bb.v")
        m.bulle("Couvercle", (0, 0, 22), (3, 3, 3.6), lambda x, y, z: "bb.r2" if z > 23 else "bb.r1")
        eclat, serrure = ("bb.r1", "bb.r2"), ("bb.r1", "bb.r2")
    elif n == 1:                                            # Lotus : laque bleue, or, grand lotus
        coffre(m, "bl", "bl.b1", "bl.b2", "bl.b3", "bl.o1", "bl.o2", False)
        for rang, (r, h, k, c) in enumerate(((6.5, 1.5, 8, "bl.p1"), (4, 4, 6, "bl.p2"))):
            for i in range(k):
                a = i * math.tau / k + rang * .3
                m.tige("Couvercle", [(0, 0, 17), (math.cos(a) * r, math.sin(a) * r, 17 + h)], [1.7, .8], c)
        m.bulle("Couvercle", (0, 0, 19), (1.8, 1.8, 2.2), "bl.o2")
        for x in range(-7, 8, 3):                           # vagues dorées sur la face
            m.boite("Caisse", (x, 6, 4 + abs(x) % 2), (x + 2, 8, 5 + abs(x) % 2), "bl.o2")
        eclat, serrure = ("bl.p1", "bl.p2"), ("bl.o1", "bl.o2")
    elif n == 2:                                            # Dragon : écailles, cornes, griffes
        coffre(m, "bd", "bd.b1", "bd.b2", "bd.b3", "bd.o1", "bd.o2")
        for s in (-1, 1):
            m.tige("Couvercle", [(s * 6, 0, 16), (s * 9, -2, 20), (s * 8, -4, 25)], [2.2, 1.7, .6], "bd.o3")
            m.bulle("Couvercle", (s * 4.5, 6.2, 14.4), (1.9, 1.4, 1.5), "bd.o3")
            m.boite("Couvercle", (s * 4.5 - .5, 6.5, 13.5), (s * 4.5 + .5, 8, 15.5), "bd.n")
            for y in (-5, 5):
                m.tige("Caisse", [(s * 10, y, 3), (s * 12.5, y * 1.2, 1), (s * 13, y * 1.3, 0)], [1.8, 1.4, .8], "bd.o2")
        for x in (-6, -3, 0, 3, 6):                         # les dents, de haut et de bas
            m.tige("Couvercle", [(x, 7.6, 12), (x, 7.9, 9.4)], [1, .5], "bc.o3")
        for z in range(3):
            m.tige("Couvercle", [(0, -4 + z * 4, 17), (0, -5 + z * 4, 20)], [1.6, .6], "bd.o2")
        eclat, serrure = ("bd.o2", "bd.o3"), ("bd.o1", "bd.o3")
    elif n == 4:                                            # Compagnon : une petite niche en fourrure, oreilles et patte
        coffre(m, "bp", "bp.b1", "bp.b2", "bp.b3", "bp.o1", "bp.o2", False)
        for s in (-1, 1):
            m.tige("Couvercle", [(s * 6, 1, 16), (s * 7.4, .6, 23)], [3, 1], lambda x, y, z: "bp.r" if y > 1.4 and z < 21 else ("bp.o1" if z > 21 else "bp.b2"))
            m.bulle("Couvercle", (s * 4.4, 6.6, 14.6), (1.7, 1.3, 2), "bp.n")
            m.boite("Couvercle", (s * 4.4 - .4, 7.4, 15), (s * 4.4 + 1, 8.6, 16.2), "bp.o2")
            for x, z in ((s * 5 - 2, 6.2), (s * 5, 7.2), (s * 5 + 2, 6.2)):       # empreintes sur la face
                m.boite("Caisse", (x - .9, 6, z - .9), (x + .9, 8, z + .9), "bp.o1")
            m.bulle("Caisse", (s * 5, 7, 3.6), (2.4, 1, 1.8), "bp.o1")
            for y in (-5, 5):
                m.bulle("Caisse", (s * 9.4, y, 1.4), (2.6, 2.8, 1.8), "bp.o2")
        m.tige("Caisse", [(0, -7, 5), (0, -12, 7), (0, -13, 13)], [2, 2.6, 1.6], lambda x, y, z: "bp.o2" if z > 11 else "bp.b2")
        m.touffe("Couvercle", (0, -1, 17), (3, 3, 2), ("bp.v", "bp.v"))
        m.bulle("Couvercle", (0, -1, 19), (2, 2, 1.6), "bp.r")
        eclat, serrure = ("bp.r", "bp.o2"), ("bp.n", "bp.r")
    elif n == 5:                                            # Premium : velours violet, oreilles d'or, couronne et queue de kitsune
        coffre(m, "bq", "bq.b1", "bq.b2", "bq.b3", "bq.o1", "bq.o2", False)
        for s in (-1, 1):
            m.tige("Couvercle", [(s * 6.4, 1, 16), (s * 8.4, .4, 24)], [3, .9], lambda x, y, z: "bq.r" if y > 1.4 and z < 21.4 else ("bq.o2" if z > 21.4 else "bq.b3"))
            m.bulle("Couvercle", (s * 4.4, 6.6, 14.6), (1.9, 1.3, 1.5), "bq.o3")
            m.boite("Couvercle", (s * 4.4 - .5, 7.2, 13.4), (s * 4.4 + .5, 8.6, 15.8), "bq.n")
            for x, z in ((s * 5 - 2, 6.2), (s * 5, 7.2), (s * 5 + 2, 6.2)):       # empreintes d'or
                m.boite("Caisse", (x - .9, 6, z - .9), (x + .9, 8, z + .9), "bq.o2")
            m.bulle("Caisse", (s * 5, 7, 3.6), (2.4, 1, 1.8), "bq.o2")
            for y in (-5, 5):
                m.bulle("Caisse", (s * 9.4, y, 1.4), (2.6, 2.8, 1.8), "bq.o3")
            m.tige("Caisse", [(s * 2, -7, 5), (s * 6, -12, 9), (s * 9, -12, 16)], [2, 2.6, 1.2], lambda x, y, z: "bq.o3" if z > 13 else "bq.b3")
        m.tige("Caisse", [(0, -7, 5), (0, -13, 10), (0, -13, 19)], [2, 2.8, 1.3], lambda x, y, z: "bq.o3" if z > 15.6 else "bq.b3")
        m.remplir("Couvercle", (0, 0, 19), (5, 5, 2), lambda x, y, z: 2.6 < math.hypot(x, y) < 4.6 and 17 < z < 20.4, "bq.o2")
        for i in range(6):
            a = math.tau * (i + .5) / 6
            m.tige("Couvercle", [(math.cos(a) * 3.6, math.sin(a) * 3.6, 20), (math.cos(a) * 4.4, math.sin(a) * 4.4, 23)], [1.2, .6], "bq.o3" if i % 2 else "bq.o2")
        m.bulle("Couvercle", (0, 0, 19.6), (2.2, 2.2, 2.6), "bq.g")
        eclat, serrure = ("bq.r", "bq.o3"), ("bq.o1", "bq.g")
    else:                                                   # Céleste : marbre blanc, ailes et auréole
        coffre(m, "bc", "bc.b1", "bc.b2", "bc.b2", "bc.o1", "bc.o2", False)
        for s in (-1, 1):
            for k in range(5):
                m.tige("Caisse", [(s * 10, -1, 8 - k), (s * (19 - 2 * k), -3, 17 - 3.4 * k)], [1.7, .8], "bc.b2" if k % 2 else "bc.b1")
        m.remplir("Couvercle", (0, 0, 22), (6, 6, 1), lambda x, y, z: 3.6 < math.hypot(x, y) < 5.6 and 21 < z < 23, "bc.o3")
        m.tige("Couvercle", [(0, 0, 16), (0, 0, 19)], [2.4, .8], "bc.c")
        eclat, serrure = ("bc.c", "bc.o3"), ("bc.o1", "bc.c")
    m.boite("Serrure", (-2, 7, 8), (2, 9, 13), serrure[0])
    m.boite("Serrure", (-1, 8, 9), (1, 10, 12), serrure[1])
    for i in range(6):
        os = f"Eclat{i + 1}"
        x, y, z = (math.floor(v) for v in m.os[os][1])
        for a, b, c in ((0, 0, 0), (1, 0, 0), (0, 0, 1), (-1, 0, 0), (0, 0, -1)):
            m.blocs[(x + a, y + b, z + c)] = (os, eclat[1] if (a, b, c) == (0, 0, 0) else eclat[0])
    return m


def tourne(p, t, r, h, tours=1.0):
    """Les six éclats font la ronde ; rangés dans la caisse quand r = 0."""
    for i in range(6):
        a0 = i * math.tau / 6
        a = a0 + math.tau * t * tours
        p.bouger(f"Eclat{i + 1}", x=14 * (r * math.cos(a) - math.cos(a0)), y=14 * (r * math.sin(a) - math.sin(a0)), z=h + 1.5 * sin(2 * t + i / 6))
        p.tourner(f"Eclat{i + 1}", z=360 * t)


def repos(p, t):
    p.tourner("Caisse", y=1.5 * sin(t))
    p.bouger("Caisse", z=.5 + .5 * sin(t))
    p.tourner("Couvercle", x=2 + 2 * max(0, sin(2 * t)))
    tourne(p, t, 1, 0)


def secoue(p, t):
    """Trois secousses, chacune plus forte : quelque chose veut sortir."""
    for d, k in ((.0, .5), (.3, .8), (.6, 1.25)):
        u = (t - d) / .26
        if 0 <= u <= 1:
            f = math.sin(math.pi * u) * k
            p.bouger("Caisse", z=5 * f)
            p.tourner("Caisse", y=11 * f * math.sin(u * 26), x=5 * f * math.sin(u * 19))
            p.tourner("Couvercle", x=16 * f * abs(math.sin(u * 12)))
            p.tourner("Serrure", y=30 * f * math.sin(u * 30))
    tourne(p, t, cles(t, (0, 1), (1, .45)), 4 * t, 2)


def ouvre(p, t):
    # elle se tasse, puis le couvercle claque en arrière et la serrure saute
    p.bouger("Caisse", z=cles(t, (0, 0), (.14, -1.2), (.24, 4.5), (.4, 0), (.47, .8), (.55, 0)))
    p.tourner("Caisse", x=cles(t, (0, 0), (.14, -5), (.24, 7), (.45, 0)))
    p.tourner("Couvercle", x=cles(t, (.1, 0), (.17, -3), (.34, 128), (.48, 104), (.6, 113), (.75, 110)))
    p.bouger("Serrure", y=cles(t, (.15, 0), (.8, 26)), z=cles(t, (.15, 0), (.35, 14), (.8, -30)))
    p.tourner("Serrure", x=-540 * cles(t, (.15, 0), (.8, 1)))
    tourne(p, t, cles(t, (0, .45), (.15, .2), (.5, 1.9), (1, 2.6)), cles(t, (0, 4), (.15, 0), (.55, 22), (1, 8)), 1)


BOX = ["BoxBourgeon", "BoxLotus", "BoxDragon", "BoxCeleste", "BoxCompagnon", "BoxPremium"]
ANIMS = {"Repos": (90, repos, True), "Secoue": (48, secoue, False), "Ouvre": (45, ouvre, False)}
