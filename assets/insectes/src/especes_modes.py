"""Les insectes qu'on découvre en difficulté normale, puis en difficile : six espèces avec leur variante,
et un boss final par difficulté avec sa forme en furie. Mêmes règles que especes.py et especes_boss.py."""
import math

from especes import Insecte, _bord, _oeil
from especes_boss import Boss, _oeil_boss
from especes_boss import _pique as _pique_boss
from especes_renforts import _pique
from voxel import bruit


# -- Cloporte ----------------------------------------------------------------
# anneau -> (centre y, demi-largeur, hauteur)
ANNEAUX = [("Tete", 11.5, 5.6, 7), ("Avant", 6.5, 8.2, 10.5), ("Corps", 1, 9.6, 12.5), ("Arriere1", -4.8, 9.4, 12),
           ("Arriere2", -10.2, 8, 9.8), ("Arriere3", -14.8, 5.4, 6.6)]


def cloporte(elite):
    m = Insecte({
        "corps": "#5d7296", "clair": "#8ea6c9", "sombre": "#3a4866", "noir": "#1b2236", "ventre": "#d9c7b0",
        "bord": "#c3d4ea", "reflet": "#ffffff", "lueur_oeil": "#ffd84a", "lueur_dos": "#ff9a4a",
    } if not elite else {
        "corps": "#3b2b30", "clair": "#61444a", "sombre": "#221719", "noir": "#100a0b", "ventre": "#8a5a4a",
        "bord": "#d8a24a", "reflet": "#ffffff", "lueur_oeil": "#ff6a3a", "lueur_dos": "#ff7a2a",
    }, .3)
    parents = {"Corps": "Racine", "Avant": "Corps", "Tete": "Avant", "Arriere1": "Corps", "Arriere2": "Arriere1", "Arriere3": "Arriere2"}
    fiche = {n: (y, l, h) for n, y, l, h in ANNEAUX}
    for os in ("Corps", "Avant", "Tete", "Arriere1", "Arriere2", "Arriere3"):
        y = fiche[os][0]
        m.ajouter_os(os, parents[os], (0, y + (-3 if os in ("Avant", "Tete") else 0 if os == "Corps" else 3), 5))
    m.ajouter_os("Antenne_D1", "Tete", (3, 15, 7))
    m.ajouter_os("Antenne_D2", "Antenne_D1", (6.5, 19.5, 10))
    for os, y, l, h in ANNEAUX[1:]:
        # chaque anneau est une tuile bombée ; son bord arrière est clair et recouvre le suivant
        def tuile(x, yy, z, y=y, l=l, h=h):
            r = abs(x / l) ** 2.3 + abs((z - 2) / (h - 2)) ** 2.3
            return z > 1.6 and r <= 1 and (r > .5 or z < 5)
        def teinte(x, yy, z, y=y, l=l, h=h):
            if yy < y - 2:
                return "bord"
            if elite and abs(x) < 2.2 and z > h - 2.5 and abs(yy - y) < 1.5:
                return "lueur_dos"
            if z < 3.4:
                return "sombre"
            return "clair" if x > l * .45 and bruit(x, yy, z, 3) > .55 else "corps"
        m.remplir(os, (0, y - .2, h / 2), (l, 3.2, h / 2 + 1), tuile, teinte, ecraser=False)
        m.bulle(os, (0, y, 3.4), (l * .72, 3, 2.2), "ventre", ecraser=False)
    m.bulle("Tete", (0, 12, 5), (5.4, 4, 4.4), lambda x, y, z: "clair" if z > 7 else "corps")
    _oeil(m, "Tete", (3.4, 15, 6), (1.7, 1.5, 2))
    m.tige("Antenne_D1", [(3, 15, 7), (6.5, 19.5, 10)], .9, "sombre")
    m.tige("Antenne_D2", [(6.5, 19.5, 10), (9.5, 24, 6.5)], .85, "sombre")
    for n, (y, yg, yp, os) in enumerate([(6.5, 9, 10.5, "Avant"), (1, 1.5, 1.5, "Corps"), (-6, -8, -10, "Arriere1")], 1):
        m.patte(n, (6, y, 3.4), (10, yg, 5), (12, yp, .8), "ventre", "noir", 1.1, os)
    if elite:
        for os, y, h in (("Avant", 6.5, 9.6), ("Corps", 1, 11.4), ("Arriere1", -4.8, 11), ("Arriere2", -10.2, 8.8)):
            _pique(m, os, (4.6, y, h - 1), (7.4, y - 2.5, h + 4.5), 1.7, "noir", "bord")
    return m.finir()


# -- Perce-oreille -----------------------------------------------------------
def perceoreille(elite):
    m = Insecte({
        "corps": "#a3432a", "clair": "#e0793a", "sombre": "#5f1f1b", "noir": "#2b0f12", "pince": "#f3c25a",
        "patte": "#f0a23e", "reflet": "#ffffff", "lueur_oeil": "#8cffde", "lueur_pointe": "#fff0a8",
    } if not elite else {
        "corps": "#45307a", "clair": "#7b58c9", "sombre": "#28194d", "noir": "#130a26", "pince": "#ff5f8f",
        "patte": "#b58cff", "reflet": "#ffffff", "lueur_oeil": "#ff9ad0", "lueur_pointe": "#ffd0f3",
    }, .25)
    m.ajouter_os("Corps", "Racine", (0, 0, 7))
    m.ajouter_os("Tete", "Corps", (0, 7, 7.5))
    m.ajouter_os("Machoire_D", "Tete", (1.6, 13.5, 6))
    m.ajouter_os("Antenne_D1", "Tete", (2, 13, 9.5))
    m.ajouter_os("Queue1", "Corps", (0, -5, 7))
    m.ajouter_os("Queue2", "Queue1", (0, -11, 7.4))
    m.ajouter_os("Queue3", "Queue2", (0, -17, 8))
    m.ajouter_os("Pince_D", "Queue3", (2, -21.5, 8.5))
    m.bulle("Corps", (0, 1, 7.4), (4.8, 6.6, 3.8), lambda x, y, z: "sombre" if abs(x) < 1 and z > 8 else ("clair" if z > 9.6 else "corps"), exposant=3)
    m.bulle("Corps", (0, 5.5, 8), (4.2, 2.6, 3.6), "clair", exposant=3)
    m.bulle("Tete", (0, 10.5, 7.6), (4, 3.6, 3.4), lambda x, y, z: "sombre" if z < 6.4 else "corps", exposant=2.8)
    _oeil(m, "Tete", (3, 12.8, 8.4), (1.5, 1.5, 1.9))
    m.tige("Machoire_D", [(1.6, 13.5, 6), (2.8, 15.8, 5.6), (1, 17, 5.4)], [1.2, 1, .7], "pince")
    m.tige("Antenne_D1", [(2, 13, 9.5), (4.5, 18, 13), (8, 23, 12.5)], .8, "patte")
    for os, y, r in (("Queue1", -8, 4.4), ("Queue2", -14, 4.8), ("Queue3", -19.4, 4.2)):
        m.bulle(os, (0, y, 7.6 + (-y - 8) * .06), (r + .4, 3.6, r - .8), lambda x, yy, z, y=y: "sombre" if abs(yy - y) > 2.4 or z < 5.6 else (
            "clair" if z > 10 else "corps"), exposant=3, ecraser=False)
    l = 13 if elite else 10
    Z = 8.6
    m.tige("Pince_D", [(2, -21.5, Z), (5.4, -25, Z), (6.2, -22 - l, Z), (3.4, -25 - l, Z), (.9, -26 - l, Z)], [1.8, 1.9, 1.6, 1.2, .7],
           lambda x, y, z: "lueur_pointe" if y < -23 - l else "pince", ecraser=False)
    if elite:
        for y in (-27, -31):
            _pique(m, "Pince_D", (5, y, Z), (2.6, y - .6, Z), 1, "pince", "lueur_pointe", .3)
        for y in (2.5, -1.5):
            _pique(m, "Corps", (2.6, y, 10), (4, y - 2.2, 14), 1.4, "noir", "lueur_pointe")
        _pique(m, "Queue2", (2, -14, 11), (3.2, -16.5, 14.5), 1.3, "noir", "lueur_pointe")
    for n, (y, yg, yp) in enumerate([(5, 9, 12), (1, 1, 1), (-2.5, -8, -12)], 1):
        m.patte(n, (3.5, y, 6.4), (9, yg, 10.5), (13, yp, .8), "patte", "noir", 1.05)
    return m.finir()


# -- Cigale ------------------------------------------------------------------
def cigale(elite):
    m = Insecte({
        "corps": "#4f8f3a", "clair": "#a5d95a", "sombre": "#2b5a2c", "noir": "#14271a", "aile": "#dff7e0",
        "nervure": "#7cc06a", "ventre": "#f4e2a4", "reflet": "#ffffff", "lueur_oeil": "#ff7a5c", "lueur_tambour": "#fff27a",
    } if not elite else {
        "corps": "#8a5a1c", "clair": "#f3c04a", "sombre": "#4f2f12", "noir": "#241408", "aile": "#ffe9b0",
        "nervure": "#e09a2e", "ventre": "#fff0c4", "reflet": "#ffffff", "lueur_oeil": "#5cf0ff", "lueur_tambour": "#8cf6ff",
    }, .26)
    Z = 15
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 5.5, Z))
    m.ajouter_os("Abdomen", "Corps", (0, -5, Z))
    m.ajouter_os("Tambour_D", "Abdomen", (4, -6, Z - 1))
    m.ajouter_os("Aile_D1", "Corps", (3, 3, Z + 4))
    m.ajouter_os("Aile_D2", "Corps", (3, -2, Z + 3.4))
    m.ajouter_os("Antenne_D1", "Tete", (2, 11, Z + 2))
    m.bulle("Corps", (0, 0, Z), (6.4, 6.6, 5.2), lambda x, y, z: "noir" if z > Z + 3 and abs(abs(x) - 2.5) < .7 else (
        "ventre" if z < Z - 3 else "corps"), exposant=2.8)
    m.bulle("Tete", (0, 8.5, Z + .2), (6, 3.2, 4), lambda x, y, z: "clair" if z > Z + 2 else ("ventre" if z < Z - 1.8 else "corps"), exposant=2.8)
    # de gros yeux tout au bord, comme une vraie cigale
    _oeil(m, "Tete", (6.6, 9.4, Z + 1.2), (2.3, 2.3, 2.5))
    m.tige("Tete", [(0, 11, Z - 2), (0, 11.5, Z - 7)], [1.3, .8], "sombre")
    m.tige("Antenne_D1", [(2, 11, Z + 2), (3.5, 14, Z + 4)], .7, "noir")
    m.tige("Abdomen", [(0, -5, Z), (0, -11, Z - 1), (0, -17, Z - 2.4)], [5.4, 4.8, 2],
           lambda x, y, z: "ventre" if z < Z - 3 else ("sombre" if int(y + 60) % 4 == 0 else "corps"), ecraser=False)
    m.bulle("Tambour_D", (4.4, -7.5, Z - 1.4), (2, 2.8, 2.8), lambda x, y, z: "lueur_tambour" if abs(y + 7.5) < 1.6 and abs(z - Z + 1.4) < 1.6 else "clair")
    a1 = [(3, 5), (12, 6.5), (24, 1), (25, -5), (16, -9), (5, -4), (3, -1)]
    a2 = [(3, -1), (10, -3), (15, -9), (12, -15), (6, -14), (3, -6)]
    m.aile("Aile_D1", Z + 5, a1, lambda x, y, z: "nervure" if _bord(x, y, a1) < 1 or int(x * .5 - y + 60) % 6 == 0 else "aile")
    m.aile("Aile_D2", Z + 3, a2, lambda x, y, z: "nervure" if _bord(x, y, a2) < .9 or int(x - y + 60) % 7 == 0 else "aile")
    for n, (y, yp) in enumerate([(4, 7), (1, 1), (-2.5, -6)], 1):
        m.patte(n, (3, y, Z - 4), (6.4, yp, Z - 6), (5, yp - .5, Z - 11), "clair", "noir", .9)
    if elite:
        for y, h in ((3, 4.4), (-1.5, 5.4)):
            _pique(m, "Corps", (2, y, Z + 4), (2.8, y - 2, Z + 5 + h), 1.5, "noir", "clair")
        _pique(m, "Tete", (1.5, 8.5, Z + 3.4), (2.6, 7.6, Z + 8), 1.4, "noir", "lueur_tambour")
    return m.finir()


# -- Guêpe -------------------------------------------------------------------
def guepe(elite):
    m = Insecte({
        "corps": "#26222e", "clair": "#ffd23a", "sombre": "#15121c", "noir": "#0b090f", "casque": "#c8d2e0",
        "casque2": "#7f8ba3", "aile": "#e8f0ff", "nervure": "#9fb4dc", "reflet": "#ffffff", "lueur_oeil": "#ff4a5e", "lueur_dard": "#ff7a5c",
    } if not elite else {
        "corps": "#3a0f1c", "clair": "#ff4a4a", "sombre": "#200812", "noir": "#110408", "casque": "#ffcf5a",
        "casque2": "#b9761f", "aile": "#ffd8d0", "nervure": "#ff8a7a", "reflet": "#ffffff", "lueur_oeil": "#ffe95c", "lueur_dard": "#ffe95c",
    }, .23)
    Z = 18
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 5, Z + .6))
    m.ajouter_os("Machoire_D", "Tete", (1.4, 11.6, Z - 2))
    m.ajouter_os("Antenne_D1", "Tete", (2, 11, Z + 4))
    m.ajouter_os("Abdomen", "Corps", (0, -8, Z - .5))
    m.ajouter_os("Abdomen2", "Abdomen", (0, -15, Z - 3))
    m.ajouter_os("Dard", "Abdomen2", (0, -21, Z - 7))
    m.ajouter_os("Aile_D1", "Corps", (2, 2, Z + 4.4))
    m.ajouter_os("Aile_D2", "Corps", (2, -2.5, Z + 4))
    m.bulle("Corps", (0, 0, Z), (4.4, 5.6, 4.4), lambda x, y, z: "clair" if z > Z + 2.6 and 1 < abs(x) < 3 else "corps")
    # plaques d'épaule, comme un petit guerrier
    m.bulle("Corps", (4.6, 1.5, Z + 1.6), (2, 3.4, 3), lambda x, y, z: "casque2" if z < Z else "casque", exposant=3)
    m.tige("Corps", [(0, -4.5, Z), (0, -8.5, Z - .5)], [1.5, 1.2], "clair")
    m.bulle("Tete", (0, 8.4, Z + .6), (4, 3.4, 3.8), "corps")
    _oeil(m, "Tete", (3.1, 10.4, Z + .8), (1.8, 1.8, 2.2))
    m.bulle("Tete", (0, 7.8, Z + 2.6), (4.9, 4.2, 3), lambda x, y, z: None if z < Z + 2 else ("casque2" if z < Z + 3 else "casque"))
    m.boite("Tete", (0, 11, Z + 2.6), (1, 12.4, Z + 6.6), "clair")
    m.tige("Tete", [(1.4, 11, Z + 4.4), (4.4, 11.4, Z + 7.6), (5.4, 11, Z + 11)], [1.1, 1, .6], "clair")   # cornes du casque
    m.tige("Machoire_D", [(1.4, 11.6, Z - 2), (2.4, 13.6, Z - 3), (1, 14.6, Z - 3.6)], [1.1, .9, .6], "clair")
    m.tige("Antenne_D1", [(2.6, 10.6, Z + 2.6), (5.6, 15, Z + 4), (6.8, 19, Z + 1.6)], .7, "noir")
    raies = lambda x, y, z: "clair" if int((y - z * .55) * .5 + 60) % 2 == 0 else "corps"
    m.tige("Abdomen", [(0, -8.5, Z - .5), (0, -12, Z - 1.6), (0, -16, Z - 3.6)], [2, 4.2, 4.2], raies, ecraser=False)
    m.tige("Abdomen2", [(0, -16, Z - 3.6), (0, -21, Z - 7), (0, -23, Z - 9)], [4.2, 2.8, 1.4], raies, ecraser=False)
    m.tige("Dard", [(0, -23, Z - 9), (0, -24.6, Z - 13), (0, -24, Z - 17)], [1.2, 1, .6], "lueur_dard", ecraser=False)
    a1 = [(2, 3.5), (8, 5), (19, 1), (20, -3), (12, -4.5), (2, 0)]
    a2 = [(2, -1.5), (9, -4), (13, -9), (9, -11), (3, -6)]
    m.aile("Aile_D1", Z + 5, a1, lambda x, y, z: "nervure" if _bord(x, y, a1) < .9 or int(x + 40) % 6 == 0 else "aile")
    m.aile("Aile_D2", Z + 4, a2, lambda x, y, z: "nervure" if _bord(x, y, a2) < .8 else "aile")
    for n, (y, yp) in enumerate([(3, 5), (.5, 0), (-2.5, -5)], 1):
        m.patte(n, (2.4, y, Z - 3.4), (5.6, yp, Z - 6), (4.4, yp - 1.5, Z - 13), "corps", "clair", .85)
    if elite:
        _pique(m, "Corps", (3.6, 0, Z + 3.4), (7.6, -2, Z + 8), 1.4, "casque2", "casque")
        for i, (y, z) in enumerate(((-11, 1.6), (-15, .4))):
            _pique(m, "Abdomen", (0, y, Z + z), (0, y - 3, Z + z + 4.4), 1.4, "noir", "clair")
    return m.finir()


# -- Phasme ------------------------------------------------------------------
def phasme(elite):
    m = Insecte({
        "corps": "#8a5f3a", "clair": "#b98a55", "sombre": "#573a24", "noir": "#2e1d14", "feuille": "#5fbf3a",
        "feuille2": "#a6e05a", "fleur": "#ff8fcf", "reflet": "#ffffff", "lueur_oeil": "#ffef6b", "lueur_seve": "#a6e05a",
    } if not elite else {
        "corps": "#cfc9d8", "clair": "#f2eefa", "sombre": "#8d86a3", "noir": "#3b3550", "feuille": "#5b3f9c",
        "feuille2": "#8f6bdf", "fleur": "#ff5f8f", "reflet": "#ffffff", "lueur_oeil": "#ff5f8f", "lueur_seve": "#c07bff",
    }, .3)
    Z = 26
    noeud = lambda x, y, z: "sombre" if int(y * .5 + 60) % 5 == 0 else ("clair" if bruit(x, y, z, 6) > .7 else "corps")
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Cou", "Corps", (0, 8, Z))
    m.ajouter_os("Tete", "Cou", (0, 18, Z + 5))
    m.ajouter_os("Machoire_D", "Tete", (1.2, 23.5, Z + 3.6))
    m.ajouter_os("Antenne_D1", "Tete", (1.6, 23, Z + 8))
    m.ajouter_os("Abdomen", "Corps", (0, -8, Z))
    m.ajouter_os("Abdomen2", "Abdomen", (0, -19, Z - 1))
    m.tige("Corps", [(0, 8, Z), (0, -8, Z)], [2.6, 2.8], noeud)
    m.tige("Cou", [(0, 8, Z), (0, 18, Z + 5)], [2.6, 2.1], noeud, ecraser=False)
    m.bulle("Tete", (0, 20.4, Z + 6), (3.2, 3.8, 3.2), "corps", ecraser=False)
    _oeil(m, "Tete", (2.5, 22.4, Z + 6.8), (1.4, 1.6, 1.8))
    m.tige("Machoire_D", [(1.2, 23.5, Z + 3.8), (2.2, 25.6, Z + 2.6), (.9, 26.4, Z + 1.8)], [1, .9, .6], "noir")
    m.tige("Antenne_D1", [(1.6, 23, Z + 8), (4, 28, Z + 12), (7, 34, Z + 12)], .75, "sombre")
    m.tige("Abdomen", [(0, -8, Z), (0, -19, Z - 1)], [2.8, 2.5], noeud, ecraser=False)
    m.tige("Abdomen2", [(0, -19, Z - 1), (0, -30, Z - 1), (0, -36, Z + 1)], [2.5, 2, 1], noeud, ecraser=False)
    # des feuilles poussent dessus : de loin, c'est une branche
    for os, x, y, z, dx, dy in (("Corps", 1.5, 4, Z + 2, 6, 2), ("Corps", 1.5, -4, Z + 2, 5, -4), ("Abdomen", 1.5, -13, Z + 1.6, 6, -2),
                                ("Abdomen2", 1.2, -25, Z + 1, 5, -4), ("Cou", 1, 13, Z + 5, 5, 0)):
        m.bulle(os, (x + dx * .55, y + dy * .55, z + 1.6), (3.6, 2.2, .9), lambda a, b, c, y=y, dy=dy: "feuille2" if abs(b - y - dy * .55) < .8 else "feuille")
    m.bulle("Cou", (0, 12, Z + 6.4), (2, 2, 1.4), "fleur")
    m.bulle("Abdomen2", (0, -31, Z + 2), (1.8, 1.8, 1.4), "fleur")
    for n, (y, yg, yp, xg, zg) in enumerate([(7, 16, 21, 8, Z + 9), (0, 1, 2, 12, Z + 8), (-7, -15, -21, 10, Z + 9)], 1):
        m.patte(n, (2, y, Z - 1), (xg, yg, zg), (xg + 7, yp, .8),
                lambda x, yy, z: "sombre" if int(z) % 7 == 0 else ("clair" if bruit(x, yy, z, 8) > .75 else "corps"), "noir", 1.25)
    if elite:
        for y in (5, -1, -7):
            _pique(m, "Corps", (0, y, Z + 2), (0, y - 1.5, Z + 7.5), 1.5, "sombre", "fleur")
        for y in (-13, -18):
            _pique(m, "Abdomen", (0, y, Z + 2), (0, y - 1.5, Z + 6.5), 1.4, "sombre", "fleur")
    return m.finir()


# -- Punaise -----------------------------------------------------------------
def punaise(elite):
    m = Insecte({
        "corps": "#2f9a86", "clair": "#62d6b4", "sombre": "#1a5a56", "noir": "#0d2a2e", "motif": "#ff8a4a",
        "motif2": "#ffd06a", "patte": "#1f6f6a", "reflet": "#ffffff", "lueur_oeil": "#fff27a", "lueur_gaz": "#b9ff5a",
    } if not elite else {
        "corps": "#5c1f5e", "clair": "#a03ea0", "sombre": "#36103c", "noir": "#1a0720", "motif": "#8cff4a",
        "motif2": "#d9ff9a", "patte": "#45164a", "reflet": "#ffffff", "lueur_oeil": "#8cff4a", "lueur_gaz": "#8cff4a",
    }, .27)
    m.ajouter_os("Corps", "Racine", (0, 0, 6))
    m.ajouter_os("Tete", "Corps", (0, 8, 6))
    m.ajouter_os("Antenne_D1", "Tete", (2, 12.5, 7))
    m.ajouter_os("Antenne_D2", "Antenne_D1", (6, 17, 9.5))
    m.ajouter_os("Elytre_D", "Corps", (1, 4, 9.5))
    m.ajouter_os("Glande_D", "Corps", (4, -13, 6))
    # un écusson : large aux épaules, pointu derrière
    ecu = [(0, 9), (6, 8.6), (12.6, 5), (11.4, -1), (8, -9), (3, -15), (0, -16)]
    from especes import _dedans
    def plein(x, y, z, bas, haut):
        d = _bord(x, y, ecu)
        return x >= 0 and _dedans(x, y, ecu) and bas <= z <= haut - max(0, 3 - d) * .8
    m.remplir("Corps", (6, -3, 5.5), (7.5, 13.5, 4), lambda x, y, z: plein(x, y, z, 3, 8.4), lambda x, y, z: "sombre" if z < 5 else "corps")
    dessin = lambda x, y: math.dist((x, y), (5.4, .5)) < 2.6
    def dos(x, y, z):
        b = _bord(x, y, ecu)
        if b < 1.3:
            return "clair" if int(y + 60) % 4 < 2 else "motif"
        if abs(x) + max(0, y + 2) * .55 < 3.4 and y > -6:
            return "clair"          # le petit triangle du dos
        if dessin(x, y):
            return "motif2" if math.dist((x, y), (5.4, .5)) < 1.3 else "motif"
        return "clair" if bruit(x, y, z, 5) > .86 else "corps"
    m.remplir("Elytre_D", (6, -3, 9.5), (7.5, 13.5, 2.5), lambda x, y, z: plein(x, y, z, 8.4, 11.4) and y < 6.4, dos)
    m.remplir("Corps", (6, 7, 9), (7.5, 2.5, 2.5), lambda x, y, z: plein(x, y, z, 8.4, 10.8) and y >= 6.4, "sombre")
    _pique(m, "Corps", (11, 5, 7), (15.4, 6.6, 9), 1.9, "corps", "motif")
    m.bulle("Tete", (0, 10.6, 6), (4, 3.4, 3), lambda x, y, z: "clair" if z > 7.6 else "corps", exposant=2.8)
    _oeil(m, "Tete", (3.2, 12.2, 6.8), (1.5, 1.5, 1.9))
    m.tige("Tete", [(0, 13.5, 5), (0, 15, 2)], [1, .7], "noir")
    m.tige("Antenne_D1", [(2, 12.5, 7), (6, 17, 9.5)], .8, "motif")
    m.tige("Antenne_D2", [(6, 17, 9.5), (10, 20, 7.5)], .8, "noir")
    m.bulle("Glande_D", (3.6, -13.4, 5.6), (2.2, 2.4, 2.2), "lueur_gaz", ecraser=False)
    for n, (y, yg, yp) in enumerate([(6, 10, 12.5), (0, 0, 0), (-6, -11, -15)], 1):
        m.patte(n, (6.5, y, 4), (13.5, yg, 6.6), (16.5, yp, .8), "patte", "motif", 1.15)
    if elite:
        for x, y in ((3, 3.4), (7.6, -4), (4, -9.5)):
            _pique(m, "Elytre_D", (x, y, 10.5), (x * 1.15, y - 2, 15), 1.5, "noir", "lueur_gaz")
    return m.finir()


# -- Lucane daimyo : boss final de la difficulté normale ----------------------
def lucane(furie):
    m = Boss({
        "coque": "#1f2f5c", "coque2": "#33509a", "coque3": "#5d82d6", "corps": "#141b38", "noir": "#0a0d1c", "or": "#ffc53d",
        "or2": "#c98518", "corde": "#d9283c", "corde2": "#8d1628", "corne": "#e9edf8", "corne2": "#a7b1d0",
        "reflet": "#ffffff", "lueur_oeil": "#ffd84a", "lueur_joyau": "#6ff2ff",
    } if not furie else {
        "coque": "#5a0f1c", "coque2": "#9a1f28", "coque3": "#e0503a", "corps": "#2a0810", "noir": "#140408", "or": "#ffd86a",
        "or2": "#d9892a", "corde": "#2f2440", "corde2": "#1a1326", "corne": "#ffb04a", "corne2": "#e0662a",
        "reflet": "#ffffff", "lueur_oeil": "#fff27a", "lueur_joyau": "#ffe14a",
    }, .5)
    Z = 17
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 17, Z))
    m.ajouter_os("Pince_D", "Tete", (7, 29, Z + 1))
    m.ajouter_os("Antenne_D1", "Tete", (10, 26, Z + 1))
    m.ajouter_os("Elytre_D", "Corps", (1, 6, Z + 15))
    m.ajouter_os("Aile_D", "Corps", (4, 4, Z + 11))
    m.ajouter_os("Etendard", "Corps", (0, -10, Z + 14))
    forme = lambda x, y, z, k: abs(x / (18 - k)) ** 2.5 + abs((y + 8) / (23 - k)) ** 2.5 + abs((z - Z + 5) / (20.5 - k)) ** 2.4
    m.remplir("Corps", (0, -7, Z), (18, 23, 15), lambda x, y, z: z > Z - 9 and forme(x, y, z, 3.4) <= 1, "corps")
    def dos(x, y, z):
        if x < 1.6:
            return "or"
        s = (abs(x) * .6 + y) % 11
        if s < 1.4:
            return "or2"
        return "coque3" if z > Z + 12 and bruit(x // 2, y // 2, z // 2, 3) > .6 else ("coque" if z < Z + 1 else "coque2")
    m.remplir("Elytre_D", (9, -8, Z), (10, 24, 16), lambda x, y, z: x > 0 and z > Z - 5 and y < 8 and forme(x, y, z, 0) <= 1 < forme(x, y, z, 3), dos)
    a = [(3, 6), (22, 2), (34, -14), (30, -26), (14, -22), (4, -8)]
    m.aile("Aile_D", Z + 10, a, lambda x, y, z: "or" if _bord(x, y, a) < 1.5 or int(x * .5 - y * .5 + 90) % 8 == 0 else "corne", .6)
    # plastron et cordes tressées
    m.bulle("Corps", (0, 11, Z + 1), (17, 9, 12), lambda x, y, z: "coque3" if z > Z + 9 else ("or" if abs(z - Z - 2) < 1 or abs(z - Z + 5) < 1 else "coque2"), exposant=3)
    m.tige("Corps", [(0, 19.6, Z + 6), (9, 18, Z + 8), (16, 12, Z + 8)], 2, lambda x, y, z: "corde" if int(x + y + 60) % 4 < 2 else "corde2", 2)
    # grandes épaulières en lamelles
    for i in range(3):
        m.boite("Corps", (15 + i * 1.6, 3, Z + 5 - i * 5), (19 + i * 1.6, 17, Z + 9.4 - i * 5), "or" if i == 0 else ("coque3" if i == 1 else "coque2"))
        m.boite("Corps", (15 + i * 1.6, 3, Z + 4 - i * 5), (19 + i * 1.6, 17, Z + 5 - i * 5), "corde")
    # tête, casque et croissant
    m.bulle("Tete", (0, 23, Z), (12.5, 8, 9.5), lambda x, y, z: "corps" if z < Z - 3 else "coque", exposant=3)
    _oeil_boss(m, "Tete", (8.6, 28.6, Z - .4), (3.6, 3.4, 4.2))
    m.bulle("Tete", (0, 21.6, Z + 6), (14, 9.6, 7), lambda x, y, z: None if z < Z + 4 else ("or" if z < Z + 6 else "coque3" if int(math.degrees(math.atan2(x, y - 21)) + 360) % 30 < 5 else "coque2"), exposant=2.6)
    lune = lambda x, z: math.hypot(x, z - Z - 22) < 11 and math.hypot(x, z - Z - 26) > 10 and z < Z + 27
    m.remplir("Tete", (0, 29, Z + 18), (12, 1.6, 12), lambda x, y, z: abs(y - 29) < 1.6 and lune(x, z), "or")
    m.bulle("Tete", (0, 30.6, Z + 10), (2.6, 1.8, 2.6), "lueur_joyau")
    m.tige("Tete", [(0, 29, Z + 9), (0, 29, Z + 14)], 1.6, "or2")
    # mandibules géantes, en forme de sabres dentés
    pts = [(7, 29, Z + 1), (16, 36, Z + 3), (19, 48, Z + 6), (14, 59, Z + 8), (6, 65, Z + 9)]
    m.tige("Pince_D", pts, [4.6, 4.6, 4, 3, 1.4], lambda x, y, z: "or" if y < 33 else ("corne2" if z < Z + 3.6 + (y - 36) * .16 else "corne"), 2, ecraser=False)
    for (x, y, z), (u, v, w) in (((17, 44, Z + 5), (9, 48, Z + 5)), ((17, 53, Z + 7), (9.6, 55, Z + 7))):
        m.tige("Pince_D", [(x, y, z), (u, v, w)], [2.8, .9], "corne", 2)
    m.tige("Antenne_D1", [(11, 27, Z + 1), (19, 31, Z + 5), (25, 30, Z + 9)], [1.5, 1.4, 1.4], "noir", 2)
    m.bulle("Antenne_D1", (26, 30, Z + 10), (3, 3, 3), "corde")
    # étendard dans le dos
    m.tige("Etendard", [(0, -10, Z + 14), (0, -13, Z + 48)], 1.4, "or2", 2)
    m.remplir("Etendard", (6, -13, Z + 34), (8, 1.4, 13), lambda x, y, z: 0 < x < 13 and abs(y + 12.5) < 1.2 and Z + 22 < z < Z + 47, lambda x, y, z: (
        "or" if x > 11.6 or z > Z + 45 or z < Z + 23.4 or math.hypot(x, z - Z - 35) < 5 else "corde"))
    for n, (y, yg, yp) in enumerate([(11, 19, 25), (0, 0, 0), (-12, -21, -29)], 1):
        m.patte(n, (12, y, Z - 5), (27, yg, Z + 3), (33, yp, 1), lambda x, y, z: "or" if abs(z - Z + 4) < 1.4 else "coque", "noir", 2.7)
    if furie:
        for y, h in ((2, 9), (-8, 12), (-18, 9)):
            _pique_boss(m, "Elytre_D", (9, y, Z + 13), (14, y - 4, Z + 15 + h), 3, "noir", "corne")
        _pique_boss(m, "Tete", (11, 21, Z + 10), (20, 17, Z + 20), 2.6, "or2", "corne")
        for y in (40, 50, 58):
            _pique_boss(m, "Pince_D", (17.5 if y < 55 else 13, y, Z + 6), (23 if y < 55 else 18, y + 3, Z + 9), 2, "corne2", "corne")
    return m.finir()


# -- Ryu, la libellule-dragon : boss final de la difficulté difficile ---------
RQ = [(0, -10, 40), (0, -21, 39), (0, -32, 37), (0, -43, 36), (0, -54, 37), (0, -64, 40)]


def ryu(furie):
    m = Boss({
        "ecaille": "#1f8f78", "ecaille2": "#39c79a", "ecaille3": "#9af0c0", "ventre": "#ffe9b8", "corps": "#0f4a48", "noir": "#08201f",
        "criniere": "#ff8fcf", "criniere2": "#ffc9ea", "or": "#ffc53d", "corne": "#fff2d0", "aile": "#e6fff2", "nervure": "#6fe0b4",
        "reflet": "#ffffff", "lueur_oeil": "#ffef6b", "lueur_perle": "#ffb0e0",
    } if not furie else {
        "ecaille": "#3a1f7a", "ecaille2": "#6a35c4", "ecaille3": "#b58cff", "ventre": "#ffd0b0", "corps": "#1d0f45", "noir": "#0d0622",
        "criniere": "#ff4a2a", "criniere2": "#ffc04a", "or": "#ffe07a", "corne": "#ffd9a0", "aile": "#ffd9c8", "nervure": "#ff7a4a",
        "reflet": "#ffffff", "lueur_oeil": "#ff5a2a", "lueur_perle": "#ffd84a",
    }, .5)
    Z = 40
    def ecailles(x, y, z):
        if z < Z - 6:
            return "ventre" if int(y + 90) % 5 > 0 else "or"
        d = (int(y + 90) + (int(abs(x) + z) // 2 % 2) * 2) % 5
        return "ecaille3" if d == 0 else ("ecaille2" if z > Z + 3 else "ecaille")
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Cou", "Corps", (0, 9, Z + 2))
    m.ajouter_os("Tete", "Cou", (0, 18, Z + 10))
    m.ajouter_os("Machoire", "Tete", (0, 22, Z + 7))
    m.ajouter_os("Moustache_D", "Tete", (5, 37, Z + 11))
    m.ajouter_os("Aile_D1", "Corps", (7, 6, Z + 8))
    m.ajouter_os("Aile_D2", "Corps", (7, -5, Z + 7))
    m.ajouter_os("Perle", "Corps", (0, 17, Z - 13))
    m.bulle("Corps", (0, 0, Z), (11, 12, 10.5), ecailles)
    m.tige("Cou", [(0, 8, Z + 2), (0, 14, Z + 6), (0, 20, Z + 11)], [8.4, 7.4, 6.8], ecailles, 2, ecraser=False)
    # tête de dragon : museau, crocs, cornes ramifiées, moustaches
    m.bulle("Tete", (0, 24, Z + 14), (9.6, 8.6, 8), lambda x, y, z: "ecaille3" if z > Z + 19 else "ecaille2", exposant=2.8)
    m.bulle("Tete", (0, 35, Z + 11.4), (6.6, 8, 4.4), lambda x, y, z: "ecaille3" if z > Z + 14 else "ecaille2", exposant=3)
    m.bulle("Tete", (4, 41.4, Z + 14.6), (2.4, 2, 2), "ecaille3")
    m.bulle("Tete", (4.2, 43, Z + 14.4), (.9, .8, .9), "noir")
    for x, y in ((5, 40), (5.6, 35), (5.8, 30)):
        m.tige("Tete", [(x, y, Z + 8), (x, y + .5, Z + 4 if y > 38 else Z + 5.4)], [1.5, .7], "corne")
    m.bulle("Machoire", (0, 33, Z + 4.4), (5.4, 8.6, 2.6), lambda x, y, z: "ventre" if z < Z + 4 else "criniere", exposant=3)
    m.bulle("Machoire", (0, 24, Z + 5.6), (7, 5, 3), "ecaille")
    m.tige("Machoire", [(4, 39, Z + 6), (4, 39.6, Z + 9)], [1.3, .6], "corne")
    m.tige("Machoire", [(0, 38, Z + 3), (0, 39, Z - 5)], [2.4, .9], "criniere2")
    _oeil_boss(m, "Tete", (6.8, 31, Z + 17), (3, 3, 3.6), "or")
    for pts, r in (([(5, 20, Z + 20), (10, 14, Z + 29), (13, 6, Z + 36)], [2.6, 2.2, 1]), ([(9, 15, Z + 27.5), (17, 14, Z + 33)], [1.8, .8])):
        m.tige("Tete", pts, r, "corne", 2)
    m.tige("Moustache_D", [(5, 40, Z + 11), (13, 45, Z + 9), (20, 42, Z + 2), (24, 38, Z - 5)], [1.3, 1.2, 1.1, .8], "or", 2)
    # crinière du crâne jusqu'au bout de la queue
    def meche(os, x, y, z, l, w=3):
        m.tige(os, [(x, y, z), (x * 1.5, y - l * .55, z + l * .5), (x * 1.8, y - l, z + l * .45)], [w, w * .75, .9],
               lambda a, b, c: "criniere2" if b < y - l * .62 else "criniere", 2)
    for x, y, z, l in ((0, 22, Z + 21, 13), (5, 18, Z + 19, 12), (9, 18, Z + 13, 12), (9, 18, Z + 7, 10)):
        meche("Tete", x, y, z, l)
    meche("Cou", 0, 14, Z + 11, 11)
    for y in (6, -3):
        meche("Corps", 0, y, Z + 9.4, 10)
    parent, rayons = "Corps", [8.4, 7.6, 6.8, 6, 5, 3.4]
    for i, (a, b) in enumerate(zip(RQ, RQ[1:]), 1):
        os = f"Queue{i}"
        m.ajouter_os(os, parent, a)
        parent = os
        m.tige(os, [a, b], [rayons[i - 1], rayons[i]], lambda x, y, z, a=a: ("ventre" if z < a[2] - rayons[i - 1] * .55 else ecailles(x, y, max(z, Z - 5))), 2, ecraser=False)
        meche(os, 0, (a[1] + b[1]) / 2 + 2, a[2] + rayons[i] + .6, 8, 2.4)
    for x, l in ((0, 18), (4, 15), (7.5, 11)):          # panache
        m.tige("Queue5", [(x * .4, -63, 40), (x, -63 - l * .6, 43 + l * .2), (x * 1.4, -63 - l, 42 + l * .5)], [3, 2.6, 1],
               lambda a, b, c, l=l: "criniere2" if b < -63 - l * .6 else "criniere", 2)
    a1 = [(6, 10), (30, 18), (58, 12), (62, 3), (42, -2), (8, 1)]
    a2 = [(6, -2), (30, -5), (50, -16), (48, -25), (30, -22), (8, -9)]
    dessin = lambda c: lambda x, y, z: "or" if _bord(x, y, c) < 1.6 else ("nervure" if int(x * .5 + y * .35 + 90) % 6 == 0 or int(y - x * .1 + 90) % 9 == 0 else "aile")
    m.aile("Aile_D1", Z + 9, a1, dessin(a1), .7)
    m.aile("Aile_D2", Z + 7, a2, dessin(a2), .7)
    # pattes griffues ; celles de devant tiennent la perle
    for n, (y, yg, yp) in enumerate([(7, 12, 14), (-6, -10, -8)], 1):
        m.patte(n, (7, y, Z - 6), (13, yg, Z - 11), (7 if n == 1 else 12, yp, Z - (18 if n == 1 else 22)), lambda x, y, z: "ecaille2" if int(z) % 4 else "ecaille3", "corne", 2.4)
    m.bulle("Perle", (0, 17, Z - 17), (5, 5, 5), lambda x, y, z: "reflet" if x > 1 and z > Z - 15 and y > 18 else "lueur_perle", exposant=2.1)
    if furie:
        for y in (8, 0, -8):
            _pique_boss(m, "Corps", (8, y, Z + 5), (16, y - 4, Z + 13), 2.4, "or", "criniere2")
        for i, a in enumerate(RQ[1:4], 2):
            _pique_boss(m, f"Queue{i}", (5, a[1] - 4, a[2] + 3), (13, a[1] - 9, a[2] + 9), 2.2, "or", "criniere2")
        _pique_boss(m, "Tete", (9, 24, Z + 14), (18, 18, Z + 18), 2.4, "or", "criniere2")
    return m.finir()


ESPECES = {
    "Cloporte": (cloporte, "CloporteObsidienne"),
    "PerceOreille": (perceoreille, "PerceOreilleRoyal"),
    "Cigale": (cigale, "CigaleDoree"),
    "Guepe": (guepe, "GuepeRonin"),
    "Phasme": (phasme, "PhasmeFantome"),
    "Punaise": (punaise, "PunaiseVenin"),
}
BOSS = {
    "Lucane": (lucane, "LucaneFurie"),
    "Ryu": (ryu, "RyuFurie"),
}
