"""Les skins d'armes : dix thèmes pour chacune des seize armes.

Un skin part de l'arme améliorée, lui donne une matière par partie (lame, manche, métal, poignée...)
puis ajoute des ornements sculptés. Le squelette ne change pas : les animations de l'arme marchent toujours.
"""
import math
import sys
from pathlib import Path

RACINE = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(RACINE / "assets" / d / "src") for d in ("arsenal", "insectes")]
from armes import ARMES  # noqa: E402
from base import PALETTE, bruit  # noqa: E402

# -- matières ---------------------------------------------------------------
ROLES = {"lame": ("petale", "violet", "jade", "pierre", "ivoire", "noir", "champi", "miel", "blanc", "tuile", "coeur"),
         "manche": ("bois", "ecorce", "coupe", "bambou"), "metal": ("or", "corde"), "feuille": ("feuille", "mousse"), "tissu": ("rouge",)}
ROLE = {n: r for r, l in ROLES.items() for n in l}

# thème -> rareté, puis sombre / normal / clair pour chaque partie ; "eclat" = tranchant et petits morceaux qui volent
THEMES = {
    "Erable": dict(nom="Érable", rang=1, lame=("#a82f16", "#e2561f", "#ffa03c"), manche=("#4a2620", "#6e3a28", "#8c4f2b"),
                   metal=("#a8701c", "#e0a030", "#ffd36b"), feuille=("#b3341a", "#ef6a22", "#ffc247"), eclat=("#ef6a22", "#ffc247")),
    "Ocean": dict(nom="Océan", rang=1, lame=("#155a86", "#2795c4", "#8fe3f0"), manche=("#c9a877", "#e6cc9c", "#fff0cf"),
                  metal=("#c4506a", "#f07f8f", "#ffb8b5"), feuille=("#c4506a", "#f07f8f", "#ffc9bf"), eclat=("#8fe3f0", "#e8fdff")),
    "Miel": dict(nom="Miel", rang=1, lame=("#c97810", "#f5ab1e", "#ffdc6b"), manche=("#2a1a1c", "#40282a", "#5c3a35"),
                 metal=("#2a1a1c", "#4a2f2c", "#6b463c"), feuille=("#e08a12", "#ffbe35", "#ffe894"), eclat=("#ffbe35", "#fff0b5")),
    "Givre": dict(nom="Givre", rang=2, lame=("#4d93cc", "#8fcdf0", "#e4f8ff"), manche=("#2b426b", "#3f5f91", "#5b80b5"),
                  metal=("#9fb4cc", "#d3e2f0", "#ffffff"), feuille=("#b9d8ee", "#e2f3fc", "#ffffff"), eclat=("#b8ecff", "#ffffff")),
    "Etoile": dict(nom="Nuit étoilée", rang=2, lame=("#161a45", "#262d6e", "#4a55b0"), manche=("#0f1130", "#1d2150", "#2e3473"),
                   metal=("#b98a2a", "#f2c84b", "#fff0a8"), feuille=("#262d6e", "#3b46a0", "#7f8ae0"), eclat=("#ffe27a", "#fff7cf")),
    "Lave": dict(nom="Lave", rang=3, lame=("#241a20", "#3a2a30", "#5a4146"), manche=("#1a1318", "#2b2026", "#403038"),
                 metal=("#8a2a14", "#c94a18", "#ff8a2e"), feuille=("#3a2a30", "#c94a18", "#ff9a35"), eclat=("#ff6a1c", "#ffc24a")),
    "Cristal": dict(nom="Améthyste", rang=3, lame=("#5a2a9c", "#8f4fd6", "#cf9cff"), manche=("#3d3350", "#5a4d73", "#7d6e99"),
                    metal=("#a9a2bd", "#dcd6ea", "#ffffff"), feuille=("#7038b8", "#a566e8", "#e0bcff"), eclat=("#c98aff", "#f3e0ff")),
    "Dragon": dict(nom="Dragon", rang=4, lame=("#7a1220", "#b81f2a", "#e8483a"), manche=("#2a1418", "#451d22", "#662a2c"),
                   metal=("#b0741a", "#f0b32e", "#ffe27d"), feuille=("#b0741a", "#f0b32e", "#ffe27d"), eclat=("#ffc33a", "#fff0a0")),
    "Celeste": dict(nom="Céleste", rang=4, lame=("#c3cfe6", "#eef3ff", "#ffffff"), manche=("#c79a3a", "#efc862", "#fff0b8"),
                    metal=("#c79a3a", "#efc862", "#fff0b8"), feuille=("#cfe0f7", "#f4f8ff", "#ffffff"), eclat=("#8fd4ff", "#e4f6ff")),
    "Spectre": dict(nom="Spectre", rang=4, lame=("#0f2b33", "#1c4a52", "#3fa39a"), manche=("#15161f", "#262836", "#3a3d50"),
                    metal=("#a9a48c", "#e0dcc4", "#fffbe6"), feuille=("#1f8f83", "#3fd6bd", "#a8ffe9"), eclat=("#3fd6bd", "#c9fff2")),
    # ceux qui ne sortent d'aucune box : le VIP et la passe de saison
    "Royal": dict(nom="Royal", rang=4, lame=("#1d1238", "#33205c", "#f0c04a"), manche=("#4a0f22", "#7a1a30", "#a82c40"),
                  metal=("#b57a1c", "#f2bd3c", "#ffeaa0"), feuille=("#7a1a30", "#c0283c", "#f06a6a"), eclat=("#f2bd3c", "#ffeaa0")),
    "Floraison": dict(nom="Floraison", rang=4, lame=("#e88ab8", "#fbd3e6", "#ffffff"), manche=("#4a2a38", "#6e3f50", "#965a6a"),
                      metal=("#c98a2e", "#f3c55a", "#fff0b0"), feuille=("#d9508f", "#f78fbf", "#ffd6ea"), eclat=("#f78fbf", "#ffe6f2")),
}
for _t, _d in THEMES.items():
    for _r in ("lame", "manche", "metal", "feuille", "eclat"):
        for _i, _c in enumerate(_d[_r], 1):
            PALETTE[f"{_t}.{_r}{_i}"] = _c

VOISINS = ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))


def role(nom, p):
    if nom.startswith("lueur"):
        return "eclat"
    x, y, z = p
    r = ROLE.get(nom.split("_")[0], "lame")
    if r in ("lame", "tissu", "metal") and abs(x + .5) < 2.6 and abs(y + .5) < 2.6 and -9 <= z < 5:
        return "poignee"
    return {"tissu": "metal"}.get(r, r)


def dessin(theme, r, x, y, z, bord):
    """Le ton d'un bloc, 1 à 3. Des zones nettes plutôt que du bruit : c'est plus beau et bien plus léger."""
    if r == "poignee":
        return ("manche", 1) if (z + 90) // 2 % 2 else ("metal", 2)
    if r == "eclat":
        return "eclat", 2 if bord else 1
    if r == "lame":
        if bord:
            return "lame", 3
        if theme == "Lave" and (abs((z * 2 + y * 3) % 13 - 6) < 1 or (z - 2 * y) % 17 == 0):
            return "eclat", 1                                       # la roche se fend
        if theme == "Miel" and (z % 4 == 0 or (y + (2 if z // 4 % 2 else 0)) % 4 == 0):
            return "lame", 1                                        # alvéoles
        if theme == "Dragon" and (z + abs(y)) % 5 == 0:
            return "lame", 1                                        # écailles
        if theme == "Etoile" and bruit(0, y, z, 7) > .93:
            return "metal", 3
        if theme == "Spectre" and (z + y) % 7 == 0:
            return "lame", 3                                        # veines
        if theme == "Celeste" and y % 6 == 0:
            return "metal", 2                                       # filets d'or
        if theme == "Cristal" and (z - y) % 8 < 2:
            return "lame", 3                                        # facettes
        if theme == "Givre" and (z + 2 * y) % 9 < 2:
            return "lame", 3
        if theme == "Ocean" and (z + round(1.6 * math.sin(y * .9))) % 7 == 0:
            return "lame", 3                                        # vagues
        if theme == "Royal" and ((z + abs(y)) % 9 == 0 or (z - abs(y)) % 9 == 0):
            return "metal", 2                                       # losanges d'or sur la laque
        if theme == "Floraison" and (z // 6 * 7 + (y + 60) // 5 * 3) % 5 == 0 and (z % 6, y % 5) in ((2, 1), (1, 2), (2, 2), (3, 2), (2, 3)):
            return "feuille", 3 if (z % 6, y % 5) == (2, 2) else 1  # petites fleurs peintes
        if theme == "Erable" and (y == 0 or (z - abs(y)) % 7 == 0):
            return "lame", 1                                        # nervures
        return "lame", 2
    if r == "manche":
        return "manche", 3 if z % 11 == 0 else 2
    if r == "metal":
        return "metal", 3 if bord and z % 2 else 2
    return r, 3 if bruit(x // 2, y // 2, z // 2, 3) > .6 else 2


def habiller(m, theme, arme):
    plat = arme != "BouclierScarabee"              # le bouclier est bombé : ses marches ne sont pas des bords
    neuf = {}
    for p, (os, c) in m.blocs.items():
        r = role(c, p)
        bord = plat and r in ("lame", "metal", "eclat") and sum((p[0], p[1] + b, p[2] + d) not in m.blocs for b, d in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 0
        n, k = dessin(theme, r, *p, bord)
        neuf[p] = (os, f"{theme}.{n}{k}")
    m.blocs = neuf


# -- ornements ---------------------------------------------------------------
def unite(v):
    n = math.sqrt(sum(a * a for a in v)) or 1
    return tuple(a / n for a in v)


def plus(p, *termes):
    for v, k in termes:
        p = tuple(a + b * k for a, b in zip(p, v))
    return p


def pointe(m, os, p, d, long, gros, bas, haut):
    """Cône : `bas` jusqu'aux trois quarts, `haut` au bout."""
    m.tige(os, [p, plus(p, (d, long * .65))], [gros, gros * .6], bas)
    m.tige(os, [plus(p, (d, long * .65)), plus(p, (d, long))], [gros * .6, .5], haut)


def corne(m, os, p, d, u, long, gros, bas, haut):
    """Corne courbée vers `u`."""
    a, b = plus(p, (d, long * .5)), plus(p, (d, long * .85), (u, long * .35))
    m.tige(os, [p, a], [gros, gros * .8], bas)
    m.tige(os, [a, b], [gros * .8, .55], haut)


def ornement(m, theme, os, p, d, u, k):
    """Un ornement posé en `p`, dirigé vers `d`, étalé vers `u`, de taille `k`."""
    c = lambda r, n: f"{theme}.{r}{n}"
    if theme == "Erable":                                       # une feuille d'érable à cinq pointes
        for a, l in ((0, 6), (52, 5), (-52, 5), (100, 3.4), (-100, 3.4)):
            r = math.radians(a)
            v = plus((0, 0, 0), (d, math.cos(r)), (u, math.sin(r)))
            m.tige(os, [p, plus(p, (v, l * k))], [1.3 * k, .55], c("feuille", 3 if a == 0 else 2))
    elif theme == "Ocean":                                      # corail et perle
        for a, l in ((20, 6), (-35, 5), (70, 3.5)):
            r = math.radians(a)
            v = plus((0, 0, 0), (d, math.cos(r)), (u, math.sin(r)))
            q = plus(p, (v, l * k))
            m.tige(os, [p, q], [1.1, .8], c("feuille", 2))
            m.tige(os, [plus(p, (v, l * k * .6)), plus(q, (d, 1.2 * k), (u, -1.5 * k))], [.8, .7], c("feuille", 3))
        m.bulle(os, plus(p, (d, 1)), (1.7 * k,) * 3, c("eclat", 2))
    elif theme == "Miel":                                       # rayon et gouttes
        m.bulle(os, plus(p, (d, 1.5 * k)), (2.6 * k,) * 3, c("feuille", 2))
        for s, l in ((-1.6, 5), (.4, 7), (2, 3.6)):
            q = plus(p, (u, s * k))
            m.tige(os, [q, plus(q, ((0, 0, -1), l * k))], [.9, 1.05], c("feuille", 3 if s > 0 and s < 1 else 2))
    elif theme in ("Givre", "Cristal"):                         # bouquet d'éclats
        for a, l, g in ((0, 8, 1.7), (32, 6, 1.4), (-36, 5.4, 1.3), (66, 3.8, 1)):
            r = math.radians(a)
            v = plus((0, 0, 0), (d, math.cos(r)), (u, math.sin(r)))
            pointe(m, os, p, v, l * k, g * k, c("lame", 2 if a else 3), c("eclat", 2 if a == 0 else 1))
    elif theme == "Etoile":                                     # une étoile et un croissant
        q = plus(p, (d, 3.4 * k))
        for a in range(5):
            r = math.radians(a * 72)
            v = plus((0, 0, 0), (d, math.cos(r)), (u, math.sin(r)))
            m.tige(os, [q, plus(q, (v, 4 * k))], [1.4 * k, .5], c("metal", 2))
        m.bulle(os, q, (1.3 * k,) * 3, c("metal", 3))
    elif theme == "Lave":                                       # rochers pointus, magma au coeur
        for a, l, g in ((0, 6.4, 2), (42, 4.6, 1.6), (-44, 4.8, 1.6)):
            r = math.radians(a)
            v = plus((0, 0, 0), (d, math.cos(r)), (u, math.sin(r)))
            pointe(m, os, p, v, l * k, g * k, c("lame", 2), c("eclat", 1))
        m.bulle(os, plus(p, (d, .8)), (1.6 * k,) * 3, c("eclat", 2))
    elif theme == "Dragon":                                     # deux cornes et un oeil
        for s in (-1, 1):
            corne(m, os, plus(p, (u, s * 1.5 * k)), unite(plus(d, (u, s * .55))), (0, 0, 1), 8 * k, 1.5 * k, c("metal", 2), c("metal", 3))
        m.bulle(os, plus(p, (d, 1.2 * k)), (1.9 * k,) * 3, c("lame", 3))
        m.bulle(os, plus(p, (d, 2.4 * k)), (1.1 * k,) * 3, c("eclat", 2))
    elif theme == "Celeste":                                    # une aile de chaque côté
        for s in (-1, 1):
            for n in range(4):
                v = unite(plus((0, 0, 0), (u, s * (1 - .12 * n)), (d, .75 - .42 * n)))
                a = plus(p, (u, s * .8), (d, 1.5 - n * .9))
                m.tige(os, [a, plus(a, (v, (9 - 1.7 * n) * k))], [1.2, .6], c("lame", 3 if n % 2 else 2))
        m.bulle(os, p, (1.7 * k,) * 3, c("metal", 2))
    elif theme == "Royal":                                      # une couronne à cinq pointes et son rubis
        for s in range(-2, 3):
            q = plus(p, (u, s * 1.9 * k), (d, .6 * k))
            pointe(m, os, q, unite(plus(d, (u, s * .16))), (6.4 - abs(s) * 1.1) * k, 1.25 * k, c("metal", 2), c("metal", 3))
        m.tige(os, [plus(p, (u, -4.6 * k)), plus(p, (u, 4.6 * k))], [1.5 * k, 1.5 * k], c("metal", 1))
        m.bulle(os, plus(p, (d, 1.4 * k)), (1.7 * k,) * 3, c("feuille", 2))
        for s in (-1, 1):
            m.bulle(os, plus(p, (u, s * 3.4 * k), (d, .4 * k)), (1 * k,) * 3, c("feuille", 3))
    elif theme == "Floraison":                                  # une fleur de cerisier ouverte et deux boutons
        q = plus(p, (d, 3.2 * k))
        for a in range(5):
            r = math.radians(a * 72)
            v = plus((0, 0, 0), (d, math.cos(r)), (u, math.sin(r)))
            m.tige(os, [plus(q, (v, .8 * k)), plus(q, (v, 3.6 * k))], [1.1 * k, 1.9 * k], c("feuille", 2))
            m.tige(os, [plus(q, (v, 3.4 * k)), plus(q, (v, 4.6 * k))], [1.7 * k, .8], c("feuille", 3))
        m.bulle(os, q, (1.5 * k,) * 3, c("metal", 2))
        for s in (-1, 1):
            b = plus(p, (u, s * 5.4 * k), (d, 1.5 * k))
            m.tige(os, [p, b], [.8, .7], c("manche", 2))
            m.bulle(os, b, (1.5 * k,) * 3, c("feuille", 1))
    elif theme == "Spectre":                                    # flammes froides et os
        for a, l in ((0, 8), (30, 5.6), (-30, 6), (62, 3.4)):
            r = math.radians(a)
            v = plus((0, 0, 0), (d, math.cos(r)), (u, math.sin(r)))
            b = plus(p, (v, l * k * .55), (u, (1 if a <= 0 else -1) * .9 * k))
            m.tige(os, [p, b], [1.6 * k, 1.2 * k], c("feuille", 2))
            m.tige(os, [b, plus(p, (v, l * k))], [1.1 * k, .5], c("feuille", 3))
        m.bulle(os, plus(p, (d, .4)), (1.8 * k,) * 3, c("metal", 2))


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
HY, BZ = (0, -1, 0), (0, 0, -1)
# où poser les ornements : (os, place, direction, étalement, taille)
ANCRES = {
    "EpeePetale": [("Arme", (0, -5, 8), HY, Z, .8), ("Arme", (0, 5, 8), Y, Z, .8)],
    "HachePierre": [("Arme", (0, -4, 20), HY, Z, 1.05), ("Arme", (0, 0, 28), Z, Y, .8)],
    "PiochePierre": [("Arme", (0, 0, 27), Z, Y, 1.05)],
    "MasseTronc": [("Arme", (0, 1, 30), Z, Y, 1.3), ("Arme", (6, 0, 24), X, Y, .8), ("Arme", (-7, 0, 24), (-1, 0, 0), Y, .8)],
    "LanceBambou": [("Arme", (0, 0, 28), (0, .7, .7), Z, .75), ("Arme", (0, 0, 28), (0, -.7, .7), Z, .75)],
    "FauxMante": [("Arme", (0, -4, 28), (0, -.8, .6), Z, 1.05)],
    "DagueDard": [("Arme", (0, 4, 5), Y, Z, .55), ("Arme", (0, -4, 5), HY, Z, .55)],
    "BouclierScarabee": [("Arme", (0, 5, 13), Z, X, 1.1), ("Arme", (9, 5, 0), X, Z, .8), ("Arme", (-10, 5, 0), (-1, 0, 0), Z, .8)],
    "SceptreFleur": [("Arme", (0, 5, 28), (0, .8, .6), Z, .8), ("Arme", (0, -5, 28), (0, -.8, .6), Z, .8)],
    "ArcBranche": [("Branche_H", (0, 1, 14), (0, .8, .6), Z, .7), ("Branche_B", (0, 1, -14), (0, .8, -.6), Z, .7)],
    "ArbaleteBambou": [("Arme", (0, 17, 5), (0, .8, .6), X, .85)],
    "FrondeFourche": [("Arme", (5, 0, 17), Z, X, .55), ("Arme", (-6, 0, 17), Z, X, .55)],
    "CanonGraines": [("Canon", (0, 19, 11), (0, .5, .85), X, .75), ("Canon", (0, -4, 9), (0, -.7, .7), X, .7)],
    "BombeLuciole": [("Arme", (0, 0, 9), Z, X, .75)],
    "FouetLiane": [("Lien9", (0, 0, 60), Z, Y, .75), ("Arme", (0, 0, 5), Y, Z, .5)],
    "EventailPetale": [("Arme", (0, 0, 0), BZ, Y, .7)],
}
# les morceaux qui volent autour : (décalages, couleur)
VOL = {
    "Erable": [((0, 0, 0), 1), ((0, 1, 0), 1), ((0, -1, 0), 1), ((0, 0, 1), 2), ((0, 0, -1), 1)],
    "Ocean": [((0, 0, 0), 2), ((0, 1, 0), 1), ((0, 0, 1), 1), ((0, 1, 1), 1)],
    "Miel": [((0, 0, 0), 1), ((0, 1, 0), 1), ((0, 0, -1), 1), ((0, 0, 1), 2)],
    "Etoile": [((0, 0, 0), 2), ((0, 1, 0), 1), ((0, -1, 0), 1), ((0, 0, 1), 1), ((0, 0, -1), 1)],
    "Floraison": [((0, 0, 0), 2), ((0, 1, 0), 1), ((0, -1, 0), 1), ((0, 0, 1), 1), ((0, 0, -1), 1)],
    "Celeste": [((0, 0, 0), 2), ((0, 1, 1), 2), ((0, -1, -1), 1), ((0, 0, 1), 2)],
}
CLOU = [((0, 0, 0), 1), ((0, 0, 1), 2), ((0, 0, -1), 1), ((0, 1, 0), 1)]


def skin(arme, theme):
    m = ARMES[arme][0](1)
    vols = [o for o in m.os if o.startswith("Eclat")]
    m.blocs = {p: v for p, v in m.blocs.items() if v[0] not in vols}
    habiller(m, theme, arme)
    for a in ANCRES[arme]:
        ornement(m, theme, *a)
    for o in vols:
        x, y, z = (int(v) for v in m.os[o][1])
        for (a, b, c), k in VOL.get(theme, CLOU):
            m.blocs[(x + a, y + b, z + c)] = (o, f"{theme}.eclat{k}")
    return m
