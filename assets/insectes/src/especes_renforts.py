"""Dix espèces de plus, chacune avec sa variante. Mêmes règles que especes.py."""
import math

from especes import Insecte, _bord, _oeil
from voxel import bruit


def _pique(m, os, base, bout, r, couleur, pointe, debut=.55):
    """Épine dont la pointe change de couleur."""
    l = math.dist(base, bout)
    m.tige(os, [base, bout], [r, max(.6, r * .4)],
           lambda x, y, z: pointe if math.dist((x, y, z), base) > l * debut else couleur)


# --------------------------------------------------------------------------
CHENILLE = [("Tete", 15), ("Avant2", 9), ("Avant1", 3), ("Corps", -3), ("Arriere1", -9), ("Arriere2", -15), ("Arriere3", -21)]


def chenille(elite):
    m = Insecte({
        "corps": "#b6e33a", "clair": "#e6ff7d", "sombre": "#6fae22", "noir": "#26331a", "tete": "#ff7a3c",
        "patte": "#ff9f45", "poil": "#ff5f8f", "reflet": "#ffffff", "lueur_oeil": "#fff27a", "lueur_dos": "#ff5fd2",
    } if not elite else {
        "corps": "#3d2a78", "clair": "#6a4bc0", "sombre": "#271850", "noir": "#130b2b", "tete": "#1d1140",
        "patte": "#8f6bff", "poil": "#20123f", "reflet": "#ffffff", "lueur_oeil": "#7dff6b", "lueur_dos": "#7dff6b",
    }, .26)
    parents = {"Corps": "Racine", "Avant1": "Corps", "Avant2": "Avant1", "Tete": "Avant2",
               "Arriere1": "Corps", "Arriere2": "Arriere1", "Arriere3": "Arriere2"}
    y0 = dict(CHENILLE)
    for os in ("Corps", "Avant1", "Avant2", "Tete", "Arriere1", "Arriere2", "Arriere3"):
        devant = os in ("Avant1", "Avant2", "Tete")
        m.ajouter_os(os, parents[os], (0, y0[os] + (-3 if devant else 0 if os == "Corps" else 3), 6))
    m.ajouter_os("Machoire_D", "Tete", (2, 20, 4))
    m.ajouter_os("Antenne_D1", "Tete", (2.5, 16, 11.5))
    for i, (os, y) in enumerate(CHENILLE[1:]):
        r = (5.4, 5.8, 6, 5.8, 5.2, 4.2)[i]
        m.bulle(os, (0, y, r + .4), (r, 4.2, r), lambda x, yy, z: "clair" if z < 2.6 else (
            "sombre" if abs(yy - y) > 2.6 else "corps"), exposant=2.6, ecraser=False)
        m.tige(os, [(r * .55, y, 2.5), (r * .75, y, .8)], [1.7, 1.3], "patte")
        for x in (1.6, 4.2):       # touffes sur le dos
            h = r * 2 + .3 if x < 2 else r * 1.72
            if elite:
                _pique(m, os, (x, y, h - 1), (x * 1.7, y - 1.5, h + 5.5 - x * .4), 1.3, "poil", "lueur_dos")
            else:
                m.tige(os, [(x, y, h - 1), (x * 1.25, y, h + 1.6)], [1.3, .9], "poil" if x < 2 else "lueur_dos")
    m.bulle("Tete", (0, 16, 6.6), (6.2, 5, 6), lambda x, y, z: "noir" if elite and z < 3 else "tete")
    _oeil(m, "Tete", (3.8, 19.6, 7.4), (2, 1.8, 2.4))
    m.tige("Machoire_D", [(2, 20, 3.8), (3, 22.4, 3.2), (1.2, 23.8, 3)], [1.4, 1.2, .8], "clair")
    m.tige("Antenne_D1", [(2.5, 16, 11.5), (4.5, 17.5, 16)], .85, "noir")
    m.bulle("Antenne_D1", (4.7, 17.7, 16.5), (1.4, 1.4, 1.4), "lueur_dos")
    if elite:
        _pique(m, "Tete", (0, 14, 12), (0, 11.5, 18), 1.8, "poil", "lueur_dos")
        _pique(m, "Arriere3", (0, -24, 6), (0, -30, 10), 1.8, "poil", "lueur_dos")
    return m.finir()


# --------------------------------------------------------------------------
def coccinelle(elite):
    m = Insecte({
        "carapace": "#e8262f", "carapace2": "#ff4a47", "tache": "#22131c", "corps": "#2a1a24", "sombre": "#1a0f17",
        "blanc": "#fff3e6", "aile": "#ffd9c2", "noir": "#160c13", "reflet": "#ffffff", "lueur_oeil": "#ffe95c",
        "lueur_tache": "#5cf0ff",
    } if not elite else {
        "carapace": "#f0a81c", "carapace2": "#ffcf4a", "tache": "#22131c", "corps": "#33205a", "sombre": "#20123c",
        "blanc": "#ffe9b0", "aile": "#bff6ff", "noir": "#150b28", "reflet": "#ffffff", "lueur_oeil": "#5cf0ff",
        "lueur_tache": "#5cf0ff",
    }, .24)
    m.ajouter_os("Corps", "Racine", (0, 0, 6))
    m.ajouter_os("Tete", "Corps", (0, 8, 6))
    m.ajouter_os("Elytre_D", "Corps", (1, 6, 12))
    m.ajouter_os("Aile_D", "Corps", (2, 4, 11))
    m.ajouter_os("Antenne_D1", "Tete", (2, 12, 9))
    forme = lambda x, y, z, k: abs(x / (9.6 - k)) ** 2.2 + abs((y + 1.5) / (10 - k)) ** 2.2 + abs((z - 3.5) / (10.5 - k)) ** 2.2
    m.remplir("Corps", (0, -1, 6), (10, 11, 8), lambda x, y, z: z > 2 and forme(x, y, z, 1.9) <= 1, "corps")
    m.aile("Aile_D", 11, [(1, 4), (6, 4), (6, -5), (3, -8), (1, -7)], "aile")
    points = [(4.6, 3.5, 2.1), (7.6, -2.5, 2.3), (3.4, -4.5, 2.2), (5.8, -8.5, 1.9)]
    tache = "lueur_tache" if elite else "tache"

    def dos(x, y, z):
        if x < 1:
            return "tache"
        if any(math.dist((x, y), (a, b)) < r for a, b, r in points):
            return tache
        return "carapace2" if z > 11.5 or bruit(x, y, z, 2) > .8 else "carapace"
    m.remplir("Elytre_D", (5, -1.5, 5), (6, 11, 10), lambda x, y, z: x > 0 and z > 3.5 and y < 6.5 and
              forme(x, y, z, 0) <= 1 < forme(x, y, z, 1.8), dos)
    m.bulle("Corps", (0, 7.5, 6.4), (7, 3.2, 5.6), lambda x, y, z: "blanc" if x > 4 and z > 6 else "sombre")
    m.bulle("Tete", (0, 11, 5.8), (4.8, 3.4, 4), "sombre")
    _oeil(m, "Tete", (3.4, 13, 6.6), (1.7, 1.7, 2.1))
    m.tige("Antenne_D1", [(2, 12, 9), (4, 14.5, 12)], .85, "sombre")
    m.bulle("Antenne_D1", (4.3, 15, 12.4), (1.3, 1.3, 1.3), "blanc")
    for n, (y, yg, yp) in enumerate([(5, 8, 10), (0, 0, 0), (-5, -9, -11)], 1):
        m.patte(n, (5, y, 3.6), (9.5, yg, 6), (12, yp, .8), "sombre", "carapace" if elite else "sombre", 1.15)
    if elite:
        for y, h in ((3, 4.5), (-1.5, 6), (-6, 5)):
            _pique(m, "Elytre_D", (2.2, y, 12.5), (3.2, y - 2, 13 + h), 1.6, "carapace2", "lueur_tache")
        _pique(m, "Tete", (2.8, 10, 9), (5, 9.5, 13), 1.3, "carapace2", "lueur_tache")
    return m.finir()


# --------------------------------------------------------------------------
def araignee(elite):
    m = Insecte({
        "corps": "#5b4bb0", "clair": "#8577e0", "sombre": "#382c7a", "noir": "#1b143f", "crochet": "#f7e3b8",
        "motif": "#ffb347", "reflet": "#ffffff", "lueur_oeil": "#ffef6b", "lueur_marque": "#ff3355",
    } if not elite else {
        "corps": "#1f1a26", "clair": "#3a3146", "sombre": "#121017", "noir": "#0a090d", "crochet": "#ff8a94",
        "motif": "#ff3355", "reflet": "#ffffff", "lueur_oeil": "#ff3355", "lueur_marque": "#ff3355",
    }, .24)
    m.ajouter_os("Corps", "Racine", (0, 2, 8))
    m.ajouter_os("Abdomen", "Corps", (0, -3, 8.5))
    m.ajouter_os("Machoire_D", "Corps", (1.8, 9.5, 6.5))
    m.ajouter_os("Palpe_D", "Corps", (3.4, 9, 6))
    m.bulle("Corps", (0, 3, 8), (5.6, 6.6, 4.4), lambda x, y, z: "clair" if z > 10.8 and abs(x) < 3 else "corps")
    m.boite("Corps", (-1.5, -4.5, 7), (1.5, -2, 10), "sombre")

    def dos(x, y, z):
        d = abs(abs(x) - abs((y + 12) * .45))      # sablier
        if z > 12 and d < 1.1 and abs(y + 12) < 5.5:
            return "lueur_marque" if elite else "motif"
        return "sombre" if z < 6.5 else ("clair" if bruit(x, y, z, 4) > .82 else "corps")
    m.bulle("Abdomen", (0, -12, 11), (8, 9, 7.6), dos, exposant=2.2)
    m.tige("Abdomen", [(0, -20, 9), (0, -22.5, 8)], [1.8, 1], "crochet")
    # Huit yeux : deux grands, six petits
    _oeil(m, "Corps", (2, 9, 9.4), (1.6, 1.4, 1.9), "noir")
    for x, y, z in ((4.4, 8, 10), (4.6, 6.4, 11.4), (1, 7.4, 12)):
        m.bulle("Corps", (x, y, z), (.9, .9, .9), "lueur_oeil")
    m.tige("Machoire_D", [(1.8, 9.5, 6.5), (2.4, 11.5, 5), (1.6, 12, 1.8)], [1.6, 1.3, .7],
           lambda x, y, z: "crochet" if z < 4.2 else "sombre", ecraser=False)
    m.tige("Palpe_D", [(3.4, 9, 6), (5.5, 13, 7.5), (5, 15.5, 4.5)], [1.1, 1.1, .9], "clair", ecraser=False)
    for n, (y, yg, yp, xg) in enumerate([(6, 12, 19, 10), (3.5, 5, 8, 12), (1, -4, -5, 12), (-1, -11, -18, 10)], 1):
        m.patte(n, (4, y, 8), (xg, yg, 18), (xg + 6, yp, .8),
                lambda x, yy, z: "motif" if int(z + x * .5) % 6 == 0 else "corps", "noir", 1.15)
    if elite:
        for y, h in ((-7, 5), (-11.5, 6), (-16, 5)):
            _pique(m, "Abdomen", (3.4, y, 16.5), (5, y - 2, 17 + h), 1.6, "noir", "lueur_marque")
        for y in (0, 4):
            _pique(m, "Corps", (2.5, y, 11), (3.6, y - 1.5, 15), 1.3, "noir", "lueur_marque")
    return m.finir()


# --------------------------------------------------------------------------
QUEUE = [(0, -9, 8), (0, -15, 11), (0, -18.5, 17), (0, -17.5, 23.5), (0, -12.5, 28), (0, -6.5, 28)]


def scorpion(elite):
    m = Insecte({
        "corps": "#e0913a", "clair": "#ffc46b", "sombre": "#a3592a", "noir": "#3a1c1a", "pince": "#d1622d",
        "reflet": "#ffffff", "lueur_oeil": "#6bf0ff", "lueur_venin": "#8cff4a",
    } if not elite else {
        "corps": "#17594f", "clair": "#2b8f78", "sombre": "#0e3a38", "noir": "#07201f", "pince": "#0f4a45",
        "reflet": "#ffffff", "lueur_oeil": "#ffe14a", "lueur_venin": "#5cffb0",
    }, .28)
    m.ajouter_os("Corps", "Racine", (0, 0, 6))
    m.ajouter_os("Machoire_D", "Corps", (1.5, 9.5, 5.5))
    m.ajouter_os("Bras_D1", "Corps", (5, 7, 6))
    m.ajouter_os("Bras_D2", "Bras_D1", (11, 13, 7.5))
    m.ajouter_os("Pince_D", "Bras_D2", (9.8, 19, 8))
    plaques = lambda x, y, z: "sombre" if z < 4 else ("clair" if int(y + 40) % 4 == 0 else "corps")
    m.bulle("Corps", (0, 0, 6.2), (6.4, 10.4, 3.9), plaques, exposant=2.8)
    m.bulle("Corps", (0, 6.5, 7), (5.4, 4.2, 3.9), lambda x, y, z: "clair" if z > 9.6 else "corps")
    _oeil(m, "Corps", (2.8, 9.6, 8.6), (1.6, 1.5, 1.9), "noir")
    m.tige("Machoire_D", [(1.5, 10, 5.5), (2.2, 12.2, 5), (1, 13.4, 4.6)], [1.3, 1.1, .7], "sombre")
    # Pinces
    m.tige("Bras_D1", [(5, 7, 6), (11, 13, 7.5)], [1.5, 1.8], "corps", ecraser=False)
    m.bulle("Bras_D2", (10.6, 17, 7.8), (4, 4.6, 3.4), lambda x, y, z: "clair" if z > 10 else "pince", ecraser=False)
    m.tige("Bras_D2", [(12.6, 19.5, 7.8), (13, 24, 7.8), (10.8, 27.5, 7.8)], [2, 1.7, .9],
           lambda x, y, z: "lueur_venin" if elite and y > 25.5 else "pince", ecraser=False)
    m.tige("Pince_D", [(9, 19.5, 7.8), (7.6, 23.5, 7.8), (9, 27, 7.8)], [1.6, 1.4, .8],
           lambda x, y, z: "lueur_venin" if elite and y > 25.5 else "clair")
    # Queue articulée
    parent = "Corps"
    for i, (a, b) in enumerate(zip(QUEUE, QUEUE[1:]), 1):
        os = f"Queue{i}"
        m.ajouter_os(os, parent, a)
        parent = os
        c = tuple((u + v) / 2 for u, v in zip(a, b))
        m.tige(os, [a, b], [2.7 - i * .1, 2.9 - i * .1], lambda x, y, z: "clair" if math.dist((0, y, z), a) < 1.7 else (
            "sombre" if abs(x) > 1.8 else "corps"), ecraser=False)
    m.ajouter_os("Dard", "Queue5", (0, -6.5, 28))
    m.bulle("Dard", (0, -4.6, 27.4), (3, 3.2, 3), "sombre", ecraser=False)
    m.tige("Dard", [(0, -3, 26), (0, -.6, 23.5), (0, -.8, 20)], [1.8, 1.4, .7], "lueur_venin")
    for n, (y, yg, yp) in enumerate([(4.5, 7, 9), (1.5, 1, 1), (-2, -6, -8), (-5, -12, -16)], 1):
        m.patte(n, (5, y, 5), (10.5, yg, 9), (15, yp, .8), "sombre", "noir", 1.1)
    if elite:
        for y in (3, -1.5, -6):
            _pique(m, "Corps", (2.8, y, 9), (4.6, y - 2, 14), 1.5, "noir", "lueur_venin")
        for i, a in enumerate(QUEUE[1:5], 2):
            _pique(m, f"Queue{i}", (0, a[1] - 1.5, a[2] + 1), (0, a[1] - 5, a[2] + 3), 1.4, "noir", "lueur_venin", .4)
    return m.finir()


# --------------------------------------------------------------------------
def sauterelle(elite):
    m = Insecte({
        "corps": "#3fc6a0", "clair": "#a4f2cc", "sombre": "#1f8271", "noir": "#12403e", "genou": "#ff8a3c",
        "aile": "#6fe0b4", "aile2": "#2fa588", "reflet": "#ffffff", "lueur_oeil": "#ff5a5a", "lueur_ligne": "#fff27a",
    } if not elite else {
        "corps": "#a8702a", "clair": "#e6b25a", "sombre": "#6a3f1c", "noir": "#2f1a10", "genou": "#3a1f14",
        "aile": "#d9a04a", "aile2": "#7f4e20", "reflet": "#ffffff", "lueur_oeil": "#ff3b2f", "lueur_ligne": "#ff5a2e",
    }, .25)
    m.ajouter_os("Corps", "Racine", (0, 0, 9))
    m.ajouter_os("Tete", "Corps", (0, 6, 11))
    m.ajouter_os("Machoire_D", "Tete", (1.2, 10.5, 7))
    m.ajouter_os("Antenne_D1", "Tete", (1.5, 9.5, 15.5))
    m.ajouter_os("Abdomen", "Corps", (0, -5, 9))
    m.ajouter_os("Aile_D", "Corps", (1.5, 1, 13.5))
    m.bulle("Corps", (0, 1, 10), (4.6, 6.4, 4.6), lambda x, y, z: "clair" if z < 7.5 else "corps", exposant=2.8)
    m.tige("Corps", [(0, 6, 13), (0, -1, 14.5)], [2.4, 1.6], "sombre")
    m.tige("Abdomen", [(0, -5, 9), (0, -12, 9), (0, -20, 10)], [4.2, 3.8, 1.8],
           lambda x, y, z: "clair" if z < 7.5 else ("sombre" if int(y + 40) % 4 == 0 else "corps"))
    m.bulle("Tete", (0, 9, 11), (4.2, 3.6, 5.4), lambda x, y, z: "clair" if z < 7.6 else "corps", exposant=2.8)
    _oeil(m, "Tete", (3.6, 10.8, 13), (1.6, 1.9, 2.4), "noir")
    m.tige("Machoire_D", [(1.4, 11, 7), (1.6, 12.4, 5.2)], [1.2, .8], "noir")
    m.tige("Antenne_D1", [(1.5, 9.5, 15.5), (3.5, 14, 20), (6, 20, 21)], .8, "genou")
    a = [(0, 2), (3.4, 1), (4.6, -8), (4, -18), (2, -24), (0, -23)]
    m.aile("Aile_D", 14, a, lambda x, y, z: "aile2" if x < 1 or int(y + 60) % 5 == 0 or _bord(x, y, a) < .9 else "aile")
    m.patte(1, (3, 5, 7.5), (7.5, 8, 9), (10, 11, .8), "corps", "genou", .95)
    m.patte(2, (3.4, 1, 7), (8.5, 2, 9), (11.5, 3, .8), "corps", "genou", .95)
    # Grande patte sauteuse
    h, g, p = (4, -2, 9.5), (8, -13, 21), (10, -17, .8)
    m.pattes["Patte_D3"] = (h, g, p)
    m.ajouter_os("Patte_D3_Haut", "Corps", h)
    m.ajouter_os("Patte_D3_Bas", "Patte_D3_Haut", g)
    m.tige("Patte_D3_Haut", [h, (6, -7, 14.5), g], [2.2, 3, 1.5],
           lambda x, y, z: "genou" if z > 19.5 else ("sombre" if int(z - y) % 4 == 0 else "corps"), ecraser=False)
    m.tige("Patte_D3_Bas", [g, p], [1.4, 1], lambda x, y, z: "genou" if z < 4 or z > 18.5 else "sombre", ecraser=False)
    m.tige("Patte_D3_Bas", [(10, -17, 1), (10, -13.5, .9)], [1, .8], "genou", ecraser=False)
    if elite:
        for z in (6, 9, 12, 15):       # scies sur les tibias
            _pique(m, "Patte_D3_Bas", (9.3, -15.5, z), (9.8, -19, z + 1), 1.1, "noir", "lueur_ligne", .4)
        _pique(m, "Tete", (0, 9, 16), (0, 5.5, 21), 1.7, "noir", "lueur_ligne")
        for y in (3, -1):
            _pique(m, "Corps", (3, y, 13), (6.5, y - 2, 16.5), 1.5, "noir", "lueur_ligne")
        m.peindre(lambda x, y, z: 8.5 < z < 9.5 and int(y + 40) % 4 in (1, 2), "lueur_ligne", "Abdomen")
    return m.finir()


# --------------------------------------------------------------------------
def libellule(elite):
    m = Insecte({
        "corps": "#1f9bd6", "clair": "#6fe0ff", "sombre": "#135a92", "noir": "#0e2747", "aile": "#d5f4ff",
        "nervure": "#6fb8e8", "reflet": "#ffffff", "lueur_oeil": "#5dffc0", "lueur_queue": "#ffe14a",
    } if not elite else {
        "corps": "#c2321f", "clair": "#ff7a3a", "sombre": "#6e1520", "noir": "#2a0a14", "aile": "#ffd0a0",
        "nervure": "#ff8a4a", "reflet": "#ffffff", "lueur_oeil": "#ffd83a", "lueur_queue": "#ff7a1f",
    }, .24)
    Z = 17
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 5, Z))
    m.ajouter_os("Machoire_D", "Tete", (1.2, 11, Z - 3))
    m.ajouter_os("Aile_D1", "Corps", (2, 3, Z + 4.5))
    m.ajouter_os("Aile_D2", "Corps", (2, -2, Z + 4))
    m.bulle("Corps", (0, 0, Z), (4.6, 5.8, 4.8), lambda x, y, z: "clair" if int(abs(x) + (z - Z) * .8 + 40) % 5 == 0 else "corps")
    m.bulle("Tete", (0, 8, Z), (4, 3.4, 3.8), "sombre")
    _oeil(m, "Tete", (3.6, 8.8, Z + 1), (2.9, 3, 3.3), "noir")
    m.tige("Machoire_D", [(1.4, 11, Z - 3), (1.8, 12.6, Z - 4.4)], [1.2, .8], "clair")
    parent, y = "Corps", -5
    for i in range(1, 5):      # longue queue en quatre morceaux
        os = f"Queue{i}"
        m.ajouter_os(os, parent, (0, y, Z))
        parent = os
        m.tige(os, [(0, y, Z), (0, y - 6.6, Z)], [2.3 - (i == 3) * .3, 2.1],
               lambda x, yy, z: "clair" if y - yy < 1.3 else ("sombre" if abs(x) < 1 and z > Z else "corps"), ecraser=False)
        y -= 7
    m.bulle("Queue4", (0, y + .5, Z), (2.7, 2.4, 2.7), "lueur_queue")
    m.tige("Queue4", [(1.4, y - 1, Z), (2.8, y - 5, Z + .5)], [1, .7], "noir")
    a1 = [(2, 5), (10, 7.5), (22, 9), (30, 8), (32, 5), (29, 2.5), (18, 1.5), (2, 2)]
    a2 = [(2, 0), (12, .5), (24, 0), (30, -3), (29, -6.5), (22, -8.5), (10, -7), (2, -3.5)]
    for n, (z, c) in enumerate(((Z + 5, a1), (Z + 4, a2)), 1):
        def couleur(x, y, zz, c=c):
            if 25 < x < 29 and _bord(x, y, c) < 2.6:
                return "lueur_queue"
            return "nervure" if _bord(x, y, c) < 1 or int(x) % 6 == 0 or int(y + x * .1 + 40) % 4 == 0 else "aile"
        m.aile(f"Aile_D{n}", z, c, couleur)
    for n, y in enumerate((4, 2, 0), 1):
        m.ajouter_os(f"Patte_D{n}", "Corps", (2.4, y, Z - 3.5))
        m.tige(f"Patte_D{n}", [(2.4, y, Z - 3.5), (5, y + 2, Z - 6), (3.5, y + 3.5, Z - 9)], [1, .9, .75], "noir")
    if elite:
        _pique(m, "Tete", (0, 8, Z + 3), (0, 5.5, Z + 9), 1.6, "noir", "lueur_queue")
        for i, y in enumerate((-8.5, -15.5, -22.5), 1):
            _pique(m, f"Queue{i}", (0, y, Z + 1.5), (0, y - 3, Z + 6.5), 1.5, "noir", "lueur_queue")
        _pique(m, "Corps", (3.5, -1, Z + 2), (7.5, -3.5, Z + 3), 1.5, "noir", "lueur_queue")
    return m.finir()


# --------------------------------------------------------------------------
def moustique(elite):
    m = Insecte({
        "corps": "#7a6f9c", "clair": "#c3b8e6", "sombre": "#4b4169", "noir": "#241d38", "aile": "#ece6ff",
        "nervure": "#a99ad6", "trompe": "#f0d9ff", "reflet": "#ffffff", "lueur_oeil": "#7dffea", "lueur_sang": "#ff2f4f",
    } if not elite else {
        "corps": "#4b6b1f", "clair": "#8fb83a", "sombre": "#2c4214", "noir": "#15210b", "aile": "#e4ffc2",
        "nervure": "#94c94a", "trompe": "#e9ffb0", "reflet": "#ffffff", "lueur_oeil": "#ff5ad9", "lueur_sang": "#b6ff2e",
    }, .2)
    Z = 20
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 5, Z - .5))
    m.ajouter_os("Trompe", "Tete", (0, 11, Z - 2))
    m.ajouter_os("Antenne_D1", "Tete", (1.5, 10, Z + 3))
    m.ajouter_os("Abdomen", "Corps", (0, -4, Z))
    m.ajouter_os("Aile_D", "Corps", (2, 0, Z + 4.5))
    m.bulle("Corps", (0, 0, Z + .5), (4.4, 5.2, 5), lambda x, y, z: "sombre" if abs(x) < 1 and z > Z + 2 else "corps")
    m.bulle("Tete", (0, 8, Z - .5), (3.8, 3.4, 3.8), "sombre")
    _oeil(m, "Tete", (3, 9.4, Z + .4), (2, 2, 2.5), "noir")
    m.tige("Trompe", [(0, 11, Z - 2), (0, 18, Z - 7), (0, 23, Z - 11)], [1.5, 1, .75],
           lambda x, y, z: "lueur_sang" if y > 20 else "trompe")
    m.tige("Antenne_D1", [(1.5, 10, Z + 3), (3.5, 14, Z + 5.5), (5, 18, Z + 5)], .75, "clair")
    for y in (13, 15.5):
        m.tige("Antenne_D1", [(3.4, y, Z + 5), (6.5, y, Z + 6.5)], .6, "clair", ecraser=False)
    bande = lambda x, y, z: "noir" if int(-y + 40) % 5 == 0 else "lueur_sang"
    m.tige("Abdomen", [(0, -4, Z), (0, -10, Z - 1.5), (0, -17, Z - 4), (0, -20, Z - 5)], [2.8, 5 if elite else 4.4, 3.6, 1.4], bande)
    m.peindre(lambda x, y, z: z > Z - (-y - 4) * .28 + 1.5, "corps", "Abdomen")
    a = [(2, 1.5), (8, 3), (18, 1.5), (23, -2), (21, -5.5), (13, -5.5), (5, -3), (2, -1.5)]
    m.aile("Aile_D", Z + 4, a, lambda x, y, z: "nervure" if _bord(x, y, a) < 1 or int(x + y) % 6 == 0 else "aile")
    for n, (y, dy) in enumerate(((2.5, 5), (0, 0), (-2.5, -6)), 1):     # très longues pattes
        m.ajouter_os(f"Patte_D{n}", "Corps", (2.6, y, Z - 3))
        m.tige(f"Patte_D{n}", [(2.6, y, Z - 3), (9, y + dy * .6, Z + 1), (12, y + dy, Z - 8), (13.5, y + dy * 1.4, Z - 16)], .8,
               lambda x, yy, z: "clair" if int(z + 40) % 6 == 0 else "noir")
    if elite:
        for y in (-7, -11, -15):
            _pique(m, "Abdomen", (1.5, y, Z + 2.5 + (y + 7) * .35), (2.6, y - 3, Z + 7.5 + (y + 7) * .35), 1.3, "noir", "lueur_sang")
        _pique(m, "Tete", (2, 7, Z + 2.5), (4, 4.5, Z + 7), 1.3, "noir", "lueur_sang")
    return m.finir()


# --------------------------------------------------------------------------
BOULE = (0, 19, 10)
RAYON_BOULE = 10


def bousier(elite):
    m = Insecte({
        "carapace": "#33407a", "carapace2": "#5566b8", "corps": "#262147", "sombre": "#17142e", "corne": "#ffcf6b",
        "terre": "#8a5a34", "terre2": "#6e4427", "terre3": "#a8733f", "feuille": "#6fd12c", "fleur": "#ff9be0",
        "noir": "#120f24", "reflet": "#ffffff", "lueur_oeil": "#ffb52e", "lueur_lave": "#ff7a1a", "lueur_coeur": "#ffd24a",
    } if not elite else {
        "carapace": "#5a1f1c", "carapace2": "#8c3324", "corps": "#2a1418", "sombre": "#190b0f", "corne": "#ff9a2e",
        "terre": "#3a2a30", "terre2": "#2a1d23", "terre3": "#4a3840", "feuille": "#6fd12c", "fleur": "#ff9be0",
        "noir": "#120709", "reflet": "#ffffff", "lueur_oeil": "#ffe14a", "lueur_lave": "#ff7a1a", "lueur_coeur": "#ffd24a",
    }, .28)
    m.ajouter_os("Corps", "Racine", (0, -5, 8))
    m.ajouter_os("Tete", "Corps", (0, 2, 8))
    m.ajouter_os("Elytre_D", "Corps", (1, -2, 14))
    m.ajouter_os("Antenne_D1", "Tete", (3.4, 5.5, 8))
    m.ajouter_os("Boule", "Racine", BOULE)
    coque = lambda x, y, z, k: abs(x / (8.6 - k)) ** 2.5 + abs((y + 9) / (9 - k)) ** 2.5 + abs((z - 7) / (8.4 - k)) ** 2.5
    m.remplir("Corps", (0, -9, 8), (9, 10, 9), lambda x, y, z: z > 3 and y < 0 and coque(x, y, z, 1.8) <= 1, "corps")
    m.remplir("Elytre_D", (5, -9, 8), (6, 10, 9), lambda x, y, z: x > 0 and z > 6 and y < -1.5 and
              coque(x, y, z, 0) <= 1 < coque(x, y, z, 1.7),
              lambda x, y, z: "sombre" if x < 1 else ("carapace2" if int(x) % 3 == 0 else "carapace"))
    m.bulle("Corps", (0, -.5, 8.4), (7.8, 3.8, 6.6), lambda x, y, z: "corps" if z < 5 else "carapace")
    m.bulle("Tete", (0, 4, 7.4), (5.2, 3.6, 3.8), lambda x, y, z: "carapace2" if y > 5.5 else "carapace")
    _oeil(m, "Tete", (3.6, 6, 9), (1.6, 1.6, 1.9), "noir")
    m.tige("Tete", [(0, 4, 10), (0, 3.5, 15), (0, 1, 18)], [1.8, 1.4, .8], "corne")
    m.tige("Antenne_D1", [(4, 5.5, 6.5), (7.5, 7.5, 6.5)], [.8, 1.3], "corne")
    # La boule : terre, feuilles et fleurs, ou roche en fusion
    bx, by, bz = BOULE

    def sol(x, y, z):
        d = math.dist((x, y, z), BOULE)
        if elite:
            f = math.sin(x * .55 + math.sin(z * .5) * 1.6) + math.sin(y * .5 + math.sin(x * .6) * 1.5) + math.sin(z * .55)
            if abs(f) < .3:
                return "lueur_coeur" if abs(f) < .1 else "lueur_lave"
        else:
            t = bruit(x // 3, y // 3, z // 3, 9)
            if t > .86:
                return "feuille"
            if t < .05 and d > RAYON_BOULE - 1.2:
                return "fleur"
        return ("terre", "terre2", "terre3")[int(bruit(x // 2, y // 2, z // 2, 5) * 3) % 3]
    m.bulle("Boule", BOULE, (RAYON_BOULE,) * 3, sol, exposant=2)
    m.patte(1, (4.5, 1, 6.5), (9, 2.5, 13), (7.5, 11.5, 14), "corps", "corne", 1.2)
    m.patte(2, (5.5, -4, 5.5), (11, -4, 9), (14, -3, .8), "corps", "corne", 1.3)
    m.patte(3, (5, -10, 5.5), (10.5, -14, 9), (13.5, -18, .8), "corps", "corne", 1.3)
    if elite:
        for y, h in ((-4.5, 5), (-9, 6), (-13.5, 5)):
            _pique(m, "Elytre_D", (3.2, y, 14), (4.8, y - 2, 15 + h), 1.7, "noir", "lueur_lave")
    return m.finir()


# --------------------------------------------------------------------------
ANNEAUX = ["Tete", "Avant4", "Avant3", "Avant2", "Avant1", "Corps", "Arriere1", "Arriere2", "Arriere3", "Arriere4", "Arriere5"]


def millepattes(elite):
    m = Insecte({
        "corps": "#d8402a", "clair": "#ff8a3c", "sombre": "#8a2222", "noir": "#3a1018", "patte": "#ffcc4a",
        "crochet": "#fff0c2", "reflet": "#ffffff", "lueur_oeil": "#8dff5a", "lueur_dos": "#ffd23f",
    } if not elite else {
        "corps": "#2b4f8f", "clair": "#5d8fe0", "sombre": "#1a2f61", "noir": "#0d1838", "patte": "#d9ecff",
        "crochet": "#e9f6ff", "reflet": "#ffffff", "lueur_oeil": "#ff5a7a", "lueur_dos": "#6ff0ff",
    }, .32)
    pas = 5.6
    for i in list(range(5, 11)) + [4, 3, 2, 1, 0]:
        os, y = ANNEAUX[i], (5 - i) * pas
        parent = "Racine" if i == 5 else ANNEAUX[i - 1] if i > 5 else ANNEAUX[i + 1]
        m.ajouter_os(os, parent, (0, y + (0 if i == 5 else pas / 2 if i > 5 else -pas / 2), 6))
    for i, os in enumerate(ANNEAUX):
        if i == 0:
            continue
        y, r = (5 - i) * pas, 5.6 - max(0, i - 6) * .5
        m.bulle(os, (0, y, 6), (r, 3.6, 3.9), lambda x, yy, z: "sombre" if z < 4 else (
            "lueur_dos" if elite and abs(x) < 1 and z > 8 else "clair" if yy - y > 1.4 else "corps"), exposant=2.9, ecraser=False)
        m.ajouter_os(f"Patte_D{i - 1}", os, (r - 1, y, 5))
        m.tige(f"Patte_D{i - 1}", [(r - 1, y, 5), (r + 4, y, 7.5), (r + 7, y - 1, .8)], [1.1, 1.1, .75],
               lambda x, yy, z: "noir" if z < 2 else "patte", ecraser=False)
        if elite and i % 2 == 0:
            _pique(m, os, (2.6, y, 9), (4.4, y - 2, 14), 1.5, "noir", "lueur_dos")
    ty = 5 * pas
    m.bulle("Tete", (0, ty + 1, 6.6), (6.2, 5, 4.8), lambda x, y, z: "sombre" if z < 4.4 else "corps", exposant=2.7)
    _oeil(m, "Tete", (3.8, ty + 5, 8.2), (1.9, 1.7, 2.1), "noir")
    m.ajouter_os("Machoire_D", "Tete", (4, ty + 4.5, 4.6))
    m.tige("Machoire_D", [(4, ty + 4.5, 4.6), (6.4, ty + 8.5, 4.4), (4.6, ty + 12, 4.2), (1.8, ty + 13, 4)], [1.8, 1.7, 1.3, .8],
           lambda x, y, z: "crochet" if y > ty + 9 else "sombre")
    m.ajouter_os("Antenne_D1", "Tete", (2.4, ty + 4, 10.5))
    m.tige("Antenne_D1", [(2.4, ty + 4, 10.5), (6, ty + 9, 14.5), (11, ty + 13, 14)], .85, "patte")
    fin = -5 * pas
    m.tige("Arriere5", [(2, fin - 2, 6), (5, fin - 10, 8)], [1.3, .8], "patte", ecraser=False)
    if elite:
        _pique(m, "Tete", (3, ty, 10.5), (6.5, ty - 4, 16), 1.8, "noir", "lueur_dos")
    return m.finir()


# --------------------------------------------------------------------------
def bombardier(elite):
    m = Insecte({
        "carapace": "#2456c9", "carapace2": "#4f86f5", "corps": "#ff8a2e", "clair": "#ffb867", "sombre": "#a34a18",
        "noir": "#1c1430", "buse": "#3a2a4a", "reflet": "#ffffff", "lueur_oeil": "#fff27a", "lueur_acide": "#9dff2e",
    } if not elite else {
        "carapace": "#54208f", "carapace2": "#8440d6", "corps": "#2a1740", "clair": "#4b2c70", "sombre": "#180c27",
        "noir": "#0f071a", "buse": "#c9ff5a", "reflet": "#ffffff", "lueur_oeil": "#c6ff2e", "lueur_acide": "#c6ff2e",
    }, .26)
    m.ajouter_os("Corps", "Racine", (0, 0, 8))
    m.ajouter_os("Tete", "Corps", (0, 7, 8))
    m.ajouter_os("Machoire_D", "Tete", (1.8, 13.5, 6.5))
    m.ajouter_os("Antenne_D1", "Tete", (2.6, 12, 10))
    m.ajouter_os("Abdomen", "Corps", (0, -3, 8))
    m.ajouter_os("Elytre_D", "Abdomen", (1, -3, 14))
    m.ajouter_os("Buse", "Abdomen", (0, -17, 9))
    m.bulle("Corps", (0, 3, 8), (5.2, 5.4, 4.6), lambda x, y, z: "sombre" if z < 5.5 else ("clair" if z > 11 else "corps"))
    m.bulle("Tete", (0, 10.5, 8), (4.4, 3.8, 4), lambda x, y, z: "sombre" if z < 5.8 else "corps")
    _oeil(m, "Tete", (3.2, 12.8, 8.8), (1.7, 1.6, 2.1))
    m.tige("Machoire_D", [(1.8, 13.5, 6.4), (2.8, 15.6, 6), (1.2, 17, 5.8)], [1.3, 1.1, .7], "noir")
    m.tige("Antenne_D1", [(2.6, 12, 10), (5.5, 15, 14), (9, 20, 15)], .85, "sombre")
    f = lambda x, y, z, k: abs(x / (8.6 - k)) ** 2.4 + abs((y + 10) / (9.6 - k)) ** 2.4 + abs((z - 8) / (7.4 - k)) ** 2.4
    m.remplir("Abdomen", (0, -10, 8), (9, 10, 8), lambda x, y, z: f(x, y, z, 1.6) <= 1,
              lambda x, y, z: "lueur_acide" if int(-y + 40) % 4 == 0 else "sombre")
    m.remplir("Elytre_D", (4.5, -10, 9), (5, 10, 8), lambda x, y, z: x > 0 and z > 6.5 and y > -17.5 and
              f(x, y, z, 0) <= 1 < f(x, y, z, 1.6),
              lambda x, y, z: "noir" if x < 1 else ("carapace2" if int(x) % 3 == 0 else "carapace"))
    m.tige("Buse", [(0, -17, 9), (0, -21.5, 10)], [3, 2.4], "buse", ecraser=False)
    m.bulle("Buse", (0, -22.4, 10), (2.2, 1.4, 2.2), "lueur_acide")
    for n, (y, yg, yp) in enumerate([(6, 9, 12), (2, 1, 1), (-2, -8, -12)], 1):
        m.patte(n, (4, y, 6), (10, yg, 10), (13.5, yp, .8), "corps", "noir", 1.15)
    if elite:
        for y, h in ((-6, 5), (-11, 6), (-15, 4)):
            _pique(m, "Elytre_D", (4, y, 13.5), (6, y - 2.5, 14.5 + h), 1.7, "noir", "lueur_acide")
        for s in (3.5, 0):
            _pique(m, "Buse", (s, -19, 10.5), (s * 1.7, -23.5, 14 if s else 16), 1.3, "noir", "lueur_acide")
        _pique(m, "Tete", (2.4, 9.5, 11), (4.4, 8, 15.5), 1.3, "noir", "lueur_acide")
    return m.finir()


ESPECES = {
    "Chenille": (chenille, "ChenilleEpineuse"),
    "Coccinelle": (coccinelle, "CoccinelleDoree"),
    "Araignee": (araignee, "AraigneeVeuve"),
    "Scorpion": (scorpion, "ScorpionJade"),
    "Sauterelle": (sauterelle, "SauterelleCriquet"),
    "Libellule": (libellule, "LibelluleFeu"),
    "Moustique": (moustique, "MoustiqueToxique"),
    "Bousier": (bousier, "BousierMagma"),
    "MillePattes": (millepattes, "MillePattesSpectral"),
    "Bombardier": (bombardier, "BombardierAcide"),
}
