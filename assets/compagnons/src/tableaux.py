"""Les deux tableaux des meilleurs joueurs, dans le lobby. Ils regardent vers +Y.

TableauNuits : un petit temple de nuit, avec la lune qui dort sur le toit, un cerisier et des insectes qui grimpent.
TableauTemps : un atelier d'horloger, avec une grosse horloge qui tourne, des rouages et deux sabliers.
Le jeu écrit les noms sur le panneau : largeur et hauteur dans PANNEAU, en blocs.
"""
import math

import astres
import compagnons  # noqa: F401  (ajoute le chemin de assets/insectes/src)
from animations import cles, sin
from especes import Insecte, fourmi
from especes_renforts import araignee
from voxel import bruit

T = .25
PANNEAU = (22, 9, 45, 4)     # demi-largeur, bas, haut, profondeur de la face


def _reprendre(m, autre, os, ou, prefixe, gros=False, garder=None):
    """Colle un autre modèle dans celui-ci. `ou(x, y, z)` donne la nouvelle place de chaque bloc."""
    cases = {}
    for (i, j, k), (o, c) in autre.blocs.items():
        if garder and not garder(o):
            continue
        p = (i // 2, j // 2, k // 2) if gros else (i, j, k)
        cases.setdefault(p, []).append(c)
    for nom, rvb in autre.palette.items():
        m.palette[prefixe + nom] = rvb
    for p, l in cases.items():
        m.blocs[tuple(math.floor(v) for v in ou(*p))] = (os, prefixe + max(sorted(set(l)), key=l.count))


def _socle(m, demi, prof, clair, moyen, sombre):
    """Deux marches de pierre taillée."""
    m.boite("Corps", (0, -prof, 0), (demi, prof, 3), lambda x, y, z: sombre if z < 1 or int(x + (4 if y > 0 else 0)) % 11 == 0 else moyen)
    m.boite("Corps", (0, -prof + 2, 3), (demi - 2, prof - 2, 5), clair)
    m.boite("Corps", (demi - 3, prof - 3, 3), (demi, prof, 4), clair)


# -- le plus de nuits --------------------------------------------------------
def nuits():
    m = Insecte({
        "pierre": "#b4adc4", "pierre2": "#9189a8", "pierre3": "#6c6488", "mousse": "#6fbf3a", "mousse2": "#4f9a30",
        "nuit": "#1d1648", "nuit2": "#2b2068", "bois": "#4a2f96", "bois2": "#35206f", "bois3": "#6a48c4",
        "or": "#ffc53a", "or2": "#d9922a", "toit": "#262a5c", "toit2": "#343a7c", "toit3": "#191c42",
        "tronc": "#6a3c38", "tronc2": "#4e2a2c", "rose": "#ffa3e2", "rose2": "#ffd4fa", "rose3": "#e066d8",
        "rouge": "#e5322d", "papier": "#ffe9b0", "papier2": "#ffd27a", "noir": "#2b1c22", "blanc": "#ffffff",
    }, T)
    L, B, H, F = PANNEAU
    m.ajouter_os("Corps", "Racine", (0, 0, 0))
    m.ajouter_os("Lune", "Racine", (0, 0, 60))
    m.ajouter_os("Lanterne_D", "Racine", (32, 3, 50))
    m.ajouter_os("Etoile_D", "Racine", (12, 7, 52))
    _socle(m, 32, 9, "pierre", "pierre2", "pierre3")
    # deux gros poteaux laqués, bagués d'or
    m.boite("Corps", (23, -3, 5), (28, 4, 50), lambda x, y, z: "bois3" if x < 24 else ("bois2" if x > 27 else "bois"))
    for z in (5, 47):
        m.boite("Corps", (22, -4, z), (29, 5, z + 3), "or")
        m.boite("Corps", (22, -4, z + (3 if z == 5 else -1)), (29, 5, z + (4 if z == 5 else 0)), "or2")
    # le panneau, son cadre et son filet d'or
    m.boite("Corps", (0, -2, B - 3), (23, 3, H + 3), "bois2")
    m.boite("Corps", (0, 3, B - 3), (23, 4, H + 3), lambda x, y, z: "or" if x > L or z < B - 1 or z > H + 1 else "nuit")
    m.boite("Corps", (0, 3, B - 1), (L, 4, H + 1), "nuit")
    m.boite("Corps", (0, 4, H + 1), (23, 6, H + 4), "bois")
    m.boite("Corps", (0, -2, H + 3), (23, 5, 50), "bois2")
    m.boite("Corps", (0, 4, B - 4), (23, 6, B - 1), "bois")
    # une frise de croissants et de losanges d'or
    for x in (6, 13, 19):
        m.boite("Corps", (x - .5, 5, H + 2), (x + 1, 7, H + 3), "or")
        m.boite("Corps", (x - .5, 5, B - 3), (x + 1, 7, B - 2), "or")
    # poutre et toit relevé aux coins
    m.boite("Corps", (0, -4, 50), (33, 5, 52), "bois")
    m.boite("Corps", (31, -3, 49.9), (33, 4, 52), "or")
    for z, large, prof, haut in ((52, 38, 11, 2), (54, 33, 8.6, 2), (56, 27, 6, 2), (58, 20, 3.6, 2)):
        for a, b, plus in ((0, large - 9, 0), (large - 9, large - 4, 1), (large - 4, large, 2.01)):
            m.boite("Corps", (a, -prof, z + plus), (b, prof, z + haut + plus),
                    lambda x, y, z_, z=z, plus=plus: "toit3" if z_ < z + plus + 1 else ("toit2" if int(x) % 6 > 3 else "toit"))
        m.boite("Corps", (large - 1.01, -prof, z + 2), (large, prof, z + haut + 2), "or")
    m.boite("Corps", (0, -2, 60), (17, 2, 62), "toit3")
    m.boite("Corps", (17, -2.01, 60), (20, 2, 64), "or")
    # lanternes de papier pendues aux coins du toit
    m.boite("Lanterne_D", (31.5, 7, 49), (32.5, 8, 54), "noir")
    m.boite("Lanterne_D", (29, 5, 47), (35, 11, 49), "rouge")
    m.boite("Lanterne_D", (29, 5, 41), (35, 11, 47), lambda x, y, z: "papier" if 43 < z < 45 else "papier2")
    m.boite("Lanterne_D", (29, 5, 39), (35, 11, 41), "rouge")
    m.boite("Lanterne_D", (31, 7, 36), (33, 9, 39), "or")
    m.finir()
    # un croissant d'or et ses étoiles sur le pignon
    m.remplir("Corps", (0, 11, 56), (5, 1, 5), lambda x, y, z: 10 < y < 12 and math.hypot(x, z - 56) < 5 and math.hypot(x - 2, z - 57) > 3.8, "or")
    m.boite("Corps", (-5, 5, 50), (5, 10.1, 54), "toit3", ecraser=False)
    # la lune qui dort, assise sur le faîte
    _reprendre(m, astres.lune(), "Lune", lambda i, j, k: (i, j, k + 57), "l_", garder=lambda o: o == "Corps")
    # un vieux cerisier s'enroule autour du poteau : c'est la fleur qu'on protège
    m.tige("Corps", [(-35, 5, 0), (-31, 7, 10), (-24, 6.4, 18), (-29, 6, 28), (-33, 3, 36), (-37, 3, 46)], [3.4, 2.6, 2.1, 1.9, 1.6, 1.2],
           lambda x, y, z: "tronc2" if int(z) % 5 == 0 else "tronc", ecraser=False)
    m.tige("Corps", [(-30, 6, 27), (-37, 9, 31)], [1.5, 1], "tronc", ecraser=False)
    for (x, y, z), g in (((-37, 3, 48), 1.1), ((-38, 8, 31), .9), ((-35, 7, 11), .7)):
        for (a, b, c), r, coul in (((0, 0, 0), 5, "rose"), ((-5, 1, -2), 3.6, "rose3"), ((5, 2, -1.5), 3.8, "rose2"), ((-1, 1, 4), 3.8, "rose2"), ((1, 4, -2), 3.4, "rose"), ((4, -2, 3), 3, "rose3")):
            m.bulle("Corps", (x + a * g, y + b * g, z + c * g), (r * g * 1.15, r * g, r * g * .85), coul, exposant=3.6)
    # les insectes montent à l'assaut de l'autre poteau
    _reprendre(m, fourmi(False), "Insecte1", lambda i, j, k: (30 + i, 4 + k, 30 + j), "f_", True)
    _reprendre(m, araignee(False), "Insecte2", lambda i, j, k: (34 + i, 8 + j, 5 + k), "a_", True)
    m.ajouter_os("Insecte1", "Racine", (30, 6, 30))
    m.ajouter_os("Insecte2", "Racine", (34, 8, 5))
    # de la mousse et des pétales sur la pierre
    m.surface("Corps", lambda x, y, z: z < 6 and y > 3 and bruit(x // 4, y // 3, 1, 5) > .7 and abs(x) > 6, "mousse")
    for i in range(12):
        x, y = -28 + 45 * bruit(i, 2, 3), 5 + 3 * bruit(i, 5, 1)
        m.boite("Corps", (x, y, 3), (x + 2, y + 1.5, 6), lambda x, y, z: None if z < 5 and y < 7 else "rose", ecraser=False)
    return m


def nuits_repos(p, t):
    p.bouger("Lune", z=.5 * sin(t * 2) + .4)
    p.tourner("Lune", y=4 * sin(t))
    p.tourner("Lanterne_D", y=5 * sin(t * 2), x=3 * sin(t * 2 + .2))
    p.tourner("Lanterne_G", y=5 * sin(t * 2 + .15), x=3 * sin(t * 2 + .4))
    monte = cles(t, (0, 0), (.12, 1.2), (.24, 2), (.4, 2), (.52, 3.4), (.7, 3.4), (.8, 0), (1, 0))     # elle grimpe, puis glisse
    p.bouger("Insecte1", z=monte)
    p.tourner("Insecte1", y=5 * sin(t * 6) * cles(t, (0, 1), (.7, 1), (.78, 0), (.94, 0), (1, 1)))
    p.bouger("Insecte2", z=.3 * abs(sin(t * 2)))
    p.tourner("Insecte2", z=6 * sin(t * 2) - 14)


# -- le plus de temps de jeu -------------------------------------------------
def _rouage(m, os, centre, rayon, dents, ep, clair, sombre):
    cx, cy, cz = centre

    def test(x, y, z):
        d, a = math.hypot(x - cx, z - cz), math.atan2(z - cz, x - cx)
        return abs(y - cy) < ep and d > rayon * .24 and (d < rayon * .8 or (d < rayon and math.cos(a * dents) > 0))
    m.remplir(os, centre, (rayon, ep, rayon), test, lambda x, y, z: sombre if .5 < math.hypot(x - cx, z - cz) / rayon < .66 else clair, ecraser=False)


def temps():
    m = Insecte({
        "pierre": "#f0dfc4", "pierre2": "#dcc4a0", "pierre3": "#b0906c",
        "bois": "#b06640", "bois2": "#87482e", "bois3": "#d08a58", "or": "#ffc53a", "or2": "#dc9428", "or3": "#ffe08a",
        "parchemin": "#fff2d2", "turq": "#1f9a96", "turq2": "#15706f", "turq3": "#38bdb4",
        "verre": "#cfeef2", "verre2": "#a9dbe4", "sable": "#ffb23e", "sable2": "#ff9a2c", "cuivre": "#e07a45", "cuivre2": "#b9552e",
        "creme": "#fffaf0", "encre": "#4a2618", "joue": "#ff9d86", "rouge": "#e5493a", "blanc": "#ffffff", "feuille": "#6fbf3a", "feuille2": "#4f9a30",
    }, T)
    L, B, H, F = PANNEAU
    Z = 66                                   # le centre de l'horloge
    m.ajouter_os("Corps", "Racine", (0, 0, 0))
    m.ajouter_os("Horloge", "Racine", (0, 0, 52))
    m.ajouter_os("Petite", "Horloge", (0, 7, Z))
    m.ajouter_os("Grande", "Horloge", (0, 8, Z))
    m.ajouter_os("Marteau", "Horloge", (0, 0, Z + 14))
    m.ajouter_os("Cloche_D", "Horloge", (9, 0, Z + 13))
    m.ajouter_os("Sablier_D", "Racine", (31, 2, 25))
    m.ajouter_os("Rouage_D", "Racine", (21, -1, 58))
    _socle(m, 38, 9, "pierre", "pierre2", "pierre3")
    # le cadre de bois, ses coins de laiton et le parchemin
    m.boite("Corps", (0, -3, 5), (24, 3, 52), "bois2")
    m.boite("Corps", (0, 3, 5), (24, 6, 52), lambda x, y, z: "bois3" if x > 23 or z > 51 else "bois")
    m.boite("Corps", (0, 3.9, B - 2), (L + 1, 7, H + 2), "or2")
    for i in list(m.blocs):                   # on creuse la place du parchemin
        if abs(i[0] + .5) < L and B - 1 < i[2] + .5 < H + 1 and i[1] >= 4:
            del m.blocs[i]
    m.boite("Corps", (0, 3, B - 1), (L, 4, H + 1), "parchemin")
    for z in (5, 48):
        m.boite("Corps", (20, 5, z), (25, 7, z + 4), "or")
        m.boite("Corps", (22, 6.9, z + 1), (23.5, 8, z + 2.5), "or2")
    # la corniche turquoise
    m.boite("Corps", (0, -5, 52), (30, 8, 54), "turq")
    m.boite("Corps", (0, -4, 54), (27, 7, 55), "turq3")
    m.boite("Corps", (28, -5.01, 51), (31, 8, 55), "or")
    # les sabliers
    cx, cy, cz = 31, 2, 25
    for s in (-1, 1):
        z0, z1 = sorted((cz + s * 15, cz + s * 18))
        m.boite("Sablier_D", (cx - 6, cy - 6, z0), (cx + 6, cy + 6, z1), "bois")
        z0, z1 = sorted((cz + s * 14, cz + s * 15))
        m.boite("Sablier_D", (cx - 5, cy - 5, z0), (cx + 5, cy + 5, z1), "or")
    for dx in (-5, 5):
        for dy in (-5, 5):
            m.boite("Sablier_D", (cx + dx - .9, cy + dy - .9, cz - 14), (cx + dx + .9, cy + dy + .9, cz + 14), "or2")
    for z in range(-14, 14):
        r = max(1.2, min(4.2, (abs(z + .5) - 1) * .62 + 1))
        plein = z < -5 or 0 <= z < 5          # presque tout le sable est déjà tombé
        m.boite("Sablier_D", (cx - r, cy - r, cz + z), (cx + r, cy + r, cz + z + 1), ("sable2" if z in (-6, 4) else "sable") if plein else "verre")
    m.boite("Corps", (cx - 7, cy - 7, 3), (cx + 7, cy + 7, 6), "turq")
    # les rouages, derrière la corniche
    _rouage(m, "Rouage_D", (21, -1, 58), 9, 9, 1.6, "cuivre", "cuivre2")
    # le gros réveil
    m.remplir("Horloge", (0, 0, Z), (15, 6, 15), lambda x, y, z: math.hypot(x, z - Z) < 14.6 and -5 < y < 6, lambda x, y, z: "turq2" if y < -3 else "turq")
    m.remplir("Horloge", (0, 5, Z), (15, 2, 15), lambda x, y, z: 12 < math.hypot(x, z - Z) < 14.6 and 4 < y < 8, lambda x, y, z: "or3" if z > Z + 9 else "or")
    m.remplir("Horloge", (0, 5, Z), (13, 1, 13), lambda x, y, z: math.hypot(x, z - Z) <= 12.2 and 5 < y < 7, "creme")
    m.tige("Horloge", [(7, 1, Z - 11), (11, 1, 55)], [2.2, 1.8], "or2", ecraser=False)
    m.bulle("Cloche_D", (9, 0, Z + 16), (5, 5, 4), lambda x, y, z: None if z < Z + 13.5 else ("or3" if z > Z + 18 else "or"))
    m.boite("Cloche_D", (8, -1, Z + 19), (10, 1, Z + 21), "or2")
    m.boite("Marteau", (0, -1, Z + 14), (1, 1, Z + 19), "bois2")
    m.boite("Marteau", (0, -2, Z + 18), (3, 2, Z + 21), "rouge")
    # son visage
    m.boite("Horloge", (4, 6.9, Z + 1), (7, 8, Z + 5), "encre")
    m.boite("Horloge", (5.9, 6.9, Z + 3.9), (7, 8, Z + 5), "blanc")
    m.boite("Horloge", (7, 6.9, Z - 3), (9.5, 8, Z - 1), "joue")
    m.boite("Horloge", (0, 6.9, Z - 6), (2, 8, Z - 5), "encre")
    m.boite("Horloge", (2, 6.9, Z - 5), (3, 8, Z - 4), "encre")
    m.finir()
    for i in range(12):                       # les heures
        a = i * math.tau / 12
        x, z = math.sin(a) * 10.4, Z + math.cos(a) * 10.4
        g = 1 if i % 3 == 0 else .6
        m.boite("Horloge", (x - g, 6.9, z - g), (x + g, 8, z + g), "rouge" if i == 0 else "encre")
    # les aiguilles, à midi : l'animation les fait tourner
    m.boite("Petite", (-1, 8, Z - 1), (1, 9, Z + 6), "encre")
    m.boite("Grande", (-1, 9, Z - 2), (1, 10, Z + 9), "rouge")
    m.boite("Grande", (-2, 9, Z - 2), (2, 11, Z + 2), "or")
    # un petit rouage de laiton posé contre le socle, et du lierre
    _rouage(m, "Corps", (-17, 8.5, 5), 5, 7, 1, "or", "or2")
    m.ajouter_os("RouageB", "Racine", (-33, -1, 57))
    _rouage(m, "RouageB", (-33, -1, 57), 6, 7, 1.6, "or", "or2")
    m.ajouter_os("RouageC", "Racine", (33, -1, 57))
    _rouage(m, "RouageC", (33, -1, 57), 6, 7, 1.6, "or", "or2")
    m.surface("Corps", lambda x, y, z: z < 6 and y > 2 and bruit(x // 4, y // 3, 1, 8) > .72 and 6 < abs(x) < 24, lambda x, y, z: "feuille2" if int(x) % 3 == 0 else "feuille")
    return m


def temps_repos(p, t):
    p.tourner("Grande", y=360 * t)
    p.tourner("Petite", y=360 * t)
    p.tourner("Rouage_D", y=360 * t)
    p.tourner("Rouage_G", y=-360 * t)
    p.tourner("RouageB", y=360 * t)
    p.tourner("RouageC", y=-360 * t)
    sonne = cles(t, (.76, 0), (.78, 1), (.9, 1), (.93, 0))
    p.tourner("Horloge", y=3 * sin(t * 24) * sonne + 1.5 * sin(t * 2))
    p.tourner("Marteau", y=26 * sin(t * 24) * sonne)
    p.tourner("Cloche_D", y=7 * sin(t * 24) * sonne)
    p.tourner("Cloche_G", y=7 * sin(t * 24) * sonne)
    for os, d in (("Sablier_D", 0), ("Sablier_G", .06)):      # deux demi-tours vers l'avant, loin du panneau : le sable repasse en haut
        p.tourner(os, x=cles(t, (.4 + d, 0), (.48 + d, 180), (.84 + d, 180), (.92 + d, 360)))


TABLEAUX = {"TableauNuits": (nuits, {"Repos": (180, nuits_repos, True)}), "TableauTemps": (temps, {"Repos": (240, temps_repos, True)})}
