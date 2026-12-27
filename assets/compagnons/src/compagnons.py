"""Les huit compagnons de la box, et le marchand de passage. Mêmes règles que assets/insectes/src/especes.py :
avant vers +Y, sol à z = 0, on dessine le côté droit et `finir()` fabrique le gauche."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "insectes" / "src"))
from especes import Insecte, _bord  # noqa: E402
from voxel import bruit  # noqa: E402

T = .17     # un compagnon fait deux à trois studs de haut


def _regard(m, os, x, y, z, r=1.5):
    """Grand oeil rond et doux : noir, avec deux reflets."""
    m.bulle(os, (x, y, z), (r, .9, r * 1.25), "oeil", exposant=2.6)
    m.peindre(lambda a, b, c: abs(a - x - .4) < .7 and abs(c - z - r * .55) < .7 and b > y - .2, "blanc", os)


def _pattes(m, avant, arriere, couleur, bout, r=1.3, parent="Corps"):
    for n, (h, g, p) in enumerate((avant, arriere), 1):
        m.patte(n, h, g, p, couleur, bout, r, parent)


def _pelage(a, b, graine=1, seuil=.78):
    return lambda x, y, z: b if bruit(x, y, z, graine) > seuil else a


# -- communs -----------------------------------------------------------------
def lapin():
    m = Insecte({"poil": "#fff3ea", "poil2": "#f3dccf", "rose": "#ffa9c9", "rose2": "#ff7fb0", "oeil": "#3a2440", "blanc": "#ffffff",
                 "ruban": "#8b3ff0", "or": "#ffc53d"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 5))
    m.ajouter_os("Tete", "Corps", (0, 4, 8))
    m.ajouter_os("Oreille_D", "Tete", (1.8, 5, 14))
    m.ajouter_os("Queue", "Corps", (0, -6, 5))
    poil = _pelage("poil", "poil2")
    m.bulle("Corps", (0, -1, 5.4), (4.6, 6, 4.6), poil)
    m.bulle("Queue", (0, -7.4, 6), (2.2, 2, 2.2), "blanc")
    m.bulle("Tete", (0, 6.4, 10.6), (4.6, 4, 4.2), poil)
    m.bulle("Tete", (0, 9.8, 9.2), (2, 1.4, 1.4), "blanc")
    m.boite("Tete", (0, 10.6, 9.4), (1, 11.6, 10.4), "rose2")
    _regard(m, "Tete", 2.9, 9.6, 11.2)
    m.bulle("Tete", (3.9, 9, 9), (1, .9, .8), "rose")
    m.tige("Oreille_D", [(1.8, 5.4, 14), (2.6, 4.6, 19), (3.2, 3.6, 23)], [1.3, 1.7, .9],
           lambda x, y, z: "rose" if y > 4.4 + (20 - z) * .12 and 15 < z < 22 and abs(x - 2.6) < 1 else "poil")
    m.bulle("Corps", (0, 4, 6.6), (3.9, 1.3, 2), "ruban")
    m.bulle("Corps", (0, 5.6, 6), (1.1, .9, 1.1), "or")
    _pattes(m, ((2.4, 3, 3), (2.8, 3.8, 2), (2.6, 4.4, .8)), ((3.4, -3, 4), (4.6, -2, 2.4), (3.8, -1.4, .8)), "poil", "poil2", 1.4)
    return m.finir()


def grenouille():
    m = Insecte({"peau": "#5fc93f", "peau2": "#8fe35a", "sombre": "#3a9430", "ventre": "#f7f3c0", "oeil": "#2a2138", "blanc": "#ffffff",
                 "jaune": "#ffd84a", "rose": "#ff9fb8", "feuille": "#2f8f4a", "fleur": "#ff9fe0"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 4))
    m.ajouter_os("Tete", "Corps", (0, 3, 6))
    m.ajouter_os("Gorge", "Tete", (0, 7, 5.4))
    m.bulle("Corps", (0, -1.4, 4.8), (5.8, 6, 4), lambda x, y, z: "ventre" if z < 3 else ("sombre" if math.dist((x, y), (2.6, -2.6)) < 1.5 else "peau"))
    m.bulle("Tete", (0, 4, 7), (6.2, 5, 3.6), lambda x, y, z: "ventre" if z < 6 else ("peau2" if z > 9.4 else "peau"), exposant=2.6)
    m.peindre(lambda x, y, z: y > 6.6 and 5.6 < z < 6.8 and abs(x) < 4.6, "sombre", "Tete")
    m.bulle("Tete", (3.7, 4.6, 10.6), (2.1, 2, 2.1), "peau2")
    m.bulle("Tete", (3.9, 6.2, 10.8), (1.5, .9, 1.5), "jaune")
    m.boite("Tete", (3.2, 6.4, 10), (4.6, 7.4, 11.8), "oeil")
    m.boite("Tete", (4, 6.6, 11), (4.9, 7.6, 11.9), "blanc")
    m.bulle("Tete", (4.9, 7, 7.4), (.9, .9, .7), "rose")
    m.bulle("Gorge", (0, 6.6, 4.6), (3, 2, 1.5), "ventre")
    # un nénuphar en guise de chapeau
    m.remplir("Tete", (0, 2, 11), (4.6, 4.6, 1), lambda x, y, z: 10.4 < z < 11.6 and math.hypot(x, y - 2) < 4.2 and not (abs(x) < .6 and y < 1), "feuille")
    m.bulle("Tete", (0, 2, 12.6), (1.6, 1.6, 1.2), "fleur")
    m.bulle("Tete", (0, 2, 13.8), (.7, .7, .7), "jaune")
    _pattes(m, ((3.4, 3, 3.4), (5, 4.2, 2.6), (4.8, 5, .8)), ((4.6, -3.4, 4), (8, -1.6, 4.4), (7, -3, .8)), "peau", "peau2", 1.4)
    return m.finir()


def herisson():
    m = Insecte({"pique": "#6b4a3a", "pique2": "#a37a5c", "bout": "#f0d8b4", "peau": "#f3cfa4", "peau2": "#dcae80", "oeil": "#2a1c24",
                 "blanc": "#ffffff", "nez": "#2a1c24", "rose": "#ff9f9f", "champi": "#e8362f"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 4))
    m.ajouter_os("Tete", "Corps", (0, 4.5, 5))
    m.ajouter_os("Oreille_D", "Tete", (3, 5.4, 9))
    m.bulle("Corps", (0, -.6, 5), (5.4, 6.4, 4.4), lambda x, y, z: "peau" if z < 2.8 else "pique")
    for i in range(7):                    # des rangées de piquants
        for j in range(6):
            a, b = math.radians(-6 + 16.5 * i), math.radians(-82 + 28 * j)
            n = (math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b))
            if n[0] < -.02 or n[1] > .8:
                continue
            p = (n[0] * 5, n[1] * 6 - .6, 5 + n[2] * 4)
            if p[2] < 3.4:
                continue
            m.tige("Corps", [p, (p[0] + n[0] * 2.8, p[1] + n[1] * 2.6 - 1, p[2] + n[2] * 2.8)], [.95, .6],
                   lambda x, y, z, p=p: "bout" if math.dist((x, y, z), p) > 2.3 else "pique2", ecraser=False)
    m.bulle("Tete", (0, 6.6, 4.8), (4, 3, 3.6), "peau")
    m.tige("Tete", [(0, 8.4, 4.4), (0, 11.6, 4.8)], [2.2, 1.1], "peau")
    m.bulle("Tete", (0, 12.2, 5.2), (1.1, 1, 1), "nez")
    _regard(m, "Tete", 2.6, 9, 6.2, 1.2)
    m.bulle("Tete", (3, 9, 3.9), (.9, .9, .7), "rose")
    m.bulle("Oreille_D", (3.2, 5.6, 9), (1.5, .9, 1.5), "peau2")
    # il porte un petit champignon
    m.tige("Corps", [(0, -1, 10), (0, -1, 13)], 1, "bout")
    m.remplir("Corps", (0, -1, 14), (3.4, 3.4, 2), lambda x, y, z: z > 12.6 and math.hypot(x, y + 1) ** 2 + ((z - 12.6) * 1.5) ** 2 < 11,
              lambda x, y, z: "blanc" if bruit(x, y, z, 4) > .78 else "champi")
    _pattes(m, ((2.8, 3, 2.6), (3.2, 3.6, 1.8), (3, 4, .8)), ((3, -3, 2.6), (3.4, -2.6, 1.8), (3.2, -2.8, .8)), "peau2", "peau2", 1.2)
    return m.finir()


# -- rares ---------------------------------------------------------------------
def renard():
    m = Insecte({"roux": "#f2792b", "roux2": "#ff9d4a", "creme": "#fff0dc", "sombre": "#5a2a2a", "oeil": "#2a1c24", "blanc": "#ffffff",
                 "masque": "#d9283c", "or": "#ffc53d"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 6.6))
    m.ajouter_os("Tete", "Corps", (0, 5, 9))
    m.ajouter_os("Oreille_D", "Tete", (3, 6, 14))
    m.ajouter_os("Queue1", "Corps", (0, -6.4, 7.6))
    m.ajouter_os("Queue2", "Queue1", (0, -11, 11))
    poil = _pelage("roux", "roux2", 2)
    m.bulle("Corps", (0, -.6, 7), (3.7, 6.6, 3.8), lambda x, y, z: "creme" if z < 4.8 or y > 4.6 and z < 8 else poil(x, y, z), exposant=2.6)
    m.bulle("Tete", (0, 7.4, 11), (4.6, 3.6, 3.7), lambda x, y, z: "creme" if z < 9.8 and abs(x) > 1 or z < 8.8 else poil(x, y, z))
    m.tige("Tete", [(0, 10, 10), (0, 13, 9.6)], [2, 1.2], lambda x, y, z: "creme" if z < 10 else "roux2")
    m.bulle("Tete", (0, 14, 10.2), (.9, .9, .9), "sombre")
    _regard(m, "Tete", 2.9, 10.2, 11.7, 1.3)
    # marques rouges de renard des temples
    m.peindre(lambda x, y, z: y > 9 and abs(x) < 1 and z > 12.4, "masque", "Tete")
    m.peindre(lambda x, y, z: 3.4 < abs(x) and y > 8 and 9.4 < z < 10.6, "masque", "Tete")
    m.tige("Oreille_D", [(3, 6.6, 13.4), (3.7, 6, 17.6)], [2, .8], lambda x, y, z: "sombre" if z > 16.2 else ("creme" if y > 7 else "roux"))
    m.tige("Queue1", [(0, -6.4, 7.6), (0, -11, 11)], [1.6, 2.7], poil, ecraser=False)
    m.tige("Queue2", [(0, -11, 11), (0, -12.6, 16), (0, -10.6, 20)], [2.8, 3.2, 1.2], lambda x, y, z: "creme" if z > 16.4 else poil(x, y, z), ecraser=False)
    m.bulle("Corps", (0, 4.6, 8.4), (3.7, 1.2, 2.6), "masque")
    m.bulle("Corps", (0, 6.4, 7), (1.2, 1, 1.2), "or")
    _pattes(m, ((2, 4, 5), (2.6, 4.4, 3), (2.4, 4.8, .8)), ((2.2, -4.4, 5), (3, -4, 3), (2.6, -4.4, .8)), "roux", "sombre", 1.25)
    return m.finir()


def ecureuil():
    m = Insecte({"poil": "#9a5a3c", "poil2": "#bd7a50", "creme": "#ffe6c4", "sombre": "#5e3325", "oeil": "#2a1c24", "blanc": "#ffffff",
                 "gland": "#c98a3a", "chapeau": "#6b4526", "foulard": "#2fa58f"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 4))
    m.ajouter_os("Tete", "Corps", (0, 2.4, 9.6))
    m.ajouter_os("Oreille_D", "Tete", (2.6, 2, 15))
    m.ajouter_os("Queue1", "Corps", (0, -4, 4))
    m.ajouter_os("Queue2", "Queue1", (0, -7.6, 10))
    poil = _pelage("poil", "poil2", 3)
    m.bulle("Corps", (0, -.4, 5.6), (4, 4.2, 5), lambda x, y, z: "creme" if y > 1.6 and abs(x) < 2.6 else poil(x, y, z))
    m.bulle("Tete", (0, 3.4, 12), (4.2, 3.6, 3.5), lambda x, y, z: "creme" if z < 11 and y > 4 else poil(x, y, z))
    m.bulle("Tete", (0, 6.8, 11), (1.6, 1.2, 1.2), "creme")
    m.bulle("Tete", (0, 8, 11.6), (.8, .7, .7), "sombre")
    _regard(m, "Tete", 2.7, 6, 12.8, 1.3)
    m.tige("Oreille_D", [(2.6, 2.6, 14.6), (3.2, 2, 18.6)], [1.4, .7], lambda x, y, z: "sombre" if z > 17 else "poil")
    m.tige("Queue1", [(0, -4, 3.4), (0, -8, 5), (0, -8.4, 10)], [1.6, 2.6, 3.2], poil, ecraser=False)
    m.tige("Queue2", [(0, -8.4, 10), (0, -7.6, 16), (0, -10.6, 19.4)], [3.3, 3.6, 1.8], lambda x, y, z: "poil2" if y < -9 or z > 18 else poil(x, y, z), ecraser=False)
    m.bulle("Corps", (0, 1, 9.4), (3.7, 3.4, 1.2), "foulard")
    # son gland, serré contre lui
    m.bulle("Corps", (0, 5.4, 5.4), (1.7, 1.7, 2), "gland")
    m.bulle("Corps", (0, 5.4, 7.2), (2.1, 2.1, 1), "chapeau")
    m.tige("Corps", [(3.6, 1.4, 7), (2.4, 5, 5.8)], 1.1, "poil")
    _pattes(m, ((2.4, 1.6, 2.6), (3, 2.6, 1.8), (2.8, 3.4, .8)), ((2.8, -2, 3), (4, -1.4, 2), (3.6, -1.6, .8)), "poil", "sombre", 1.4)
    return m.finir()


# -- épiques -------------------------------------------------------------------
def panda_roux():
    m = Insecte({"roux": "#c4472a", "roux2": "#e0653a", "sombre": "#3a1c1e", "creme": "#fff0dc", "oeil": "#1c1218", "blanc": "#ffffff",
                 "chapeau": "#e6c07a", "chapeau2": "#b98a4a", "corde": "#d9283c"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 6))
    m.ajouter_os("Tete", "Corps", (0, 5, 8.6))
    m.ajouter_os("Oreille_D", "Tete", (4, 5.6, 13))
    m.ajouter_os("Queue1", "Corps", (0, -7, 7))
    m.ajouter_os("Queue2", "Queue1", (0, -12, 8.6))
    poil = _pelage("roux", "roux2", 4)
    m.bulle("Corps", (0, -.8, 6.8), (4.6, 7, 4.4), lambda x, y, z: "sombre" if z < 4.4 else poil(x, y, z), exposant=2.6)
    m.bulle("Tete", (0, 7.4, 10.6), (5.4, 3.8, 4.1), poil)
    m.peindre(lambda x, y, z: y > 8.6 and (z < 9.2 or math.dist((x, z), (4, 10)) < 1.8 or math.dist((x, z), (2.6, 13.4)) < 1.1), "creme", "Tete")
    m.peindre(lambda x, y, z: y > 8 and abs(x - 4.2 + (z - 7) * .2) < .7 and z < 10, "roux", "Tete")
    m.bulle("Tete", (0, 11, 9), (2, 1.4, 1.5), "creme")
    m.bulle("Tete", (0, 12.2, 9.8), (.9, .7, .7), "sombre")
    _regard(m, "Tete", 2.7, 10.6, 11.2, 1.2)
    m.bulle("Oreille_D", (4.6, 6, 14), (1.9, 1.1, 1.9), lambda x, y, z: "creme" if y > 6.4 else "sombre")
    for a, b, os, r in (((0, -7, 7), (0, -12, 8.6), "Queue1", (2, 2.8)), ((0, -12, 8.6), (0, -17.6, 13), "Queue2", (2.9, 2))):
        m.tige(os, [a, b], list(r), lambda x, y, z: "sombre" if z > 12.6 else ("creme" if int(y + 60) % 4 == 0 else "roux"), ecraser=False)
    # petit chapeau de voyage, attaché par une corde
    m.remplir("Tete", (0, 6.4, 16), (6.4, 6.4, 3), lambda x, y, z: 14.4 < z < 18 and math.hypot(x, y - 6.4) < 6.2 - (z - 14.4) * 1.75,
              lambda x, y, z: "corde" if 15.4 < z < 16.4 and math.hypot(x, y - 6.4) > 3.4 else ("chapeau2" if int(math.degrees(math.atan2(x, y - 6.4)) + 360) % 40 < 8 else "chapeau"))
    _pattes(m, ((2.8, 4, 4.6), (3.6, 4.6, 2.8), (3.2, 5, .8)), ((3, -4.6, 4.6), (4, -4.2, 2.8), (3.4, -4.6, .8)), "sombre", "sombre", 1.6)
    return m.finir()


def chouette():
    m = Insecte({"plume": "#6a5bb8", "plume2": "#8d7fe0", "sombre": "#443a86", "ventre": "#efe6ff", "ventre2": "#cbbcf0", "oeil": "#2a1c3a",
                 "jaune": "#ffd84a", "bec": "#ff9d3c", "blanc": "#ffffff", "etoile": "#ffe58a"}, T)
    Z = 13
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 1, Z + 4))
    m.ajouter_os("Aile_D1", "Corps", (4.4, 0, Z + 2.4))
    m.ajouter_os("Queue", "Corps", (0, -3.6, Z - 3))
    m.bulle("Corps", (0, 0, Z), (4.8, 4.2, 5.6), lambda x, y, z: ("ventre2" if (int(x + 40) + int(z)) % 3 == 0 else "ventre") if y > 1.2 and abs(x) < 3.6 else (
        "plume2" if bruit(x, y, z, 5) > .75 else "plume"))
    m.bulle("Tete", (0, 1, Z + 7), (5.4, 4.2, 4.1), lambda x, y, z: "etoile" if y < 2 and z > Z + 8 and bruit(x, y, z, 9) > .94 else "plume")
    m.bulle("Tete", (2.6, 4.6, Z + 7.2), (2.8, 1.3, 2.9), "ventre")
    m.bulle("Tete", (2.5, 5.8, Z + 7.2), (1.9, .9, 1.9), "jaune")
    m.bulle("Tete", (2.3, 6.6, Z + 7.2), (1.1, .8, 1.2), "oeil")
    m.boite("Tete", (2.4, 7, Z + 7.6), (3.4, 7.8, Z + 8.4), "blanc")
    m.tige("Tete", [(0, 6.4, Z + 6.4), (0, 7.2, Z + 4.6)], [1.1, .6], "bec")
    m.tige("Tete", [(3.6, 2, Z + 10), (5.2, 1.4, Z + 13.6)], [1.6, .7], "sombre")
    a = [(4, 3), (12, 3.6), (16.6, 0), (15, -4), (11, -5.4), (4, -3.4)]
    m.aile("Aile_D1", Z + 2, a, lambda x, y, z: "sombre" if y < -2 and int(x) % 3 == 0 or _bord(x, y, a) < .8 else ("plume2" if y > 0 else "plume"), .8)
    m.remplir("Queue", (0, -6, Z - 4), (3, 3, 1), lambda x, y, z: abs(z - Z + 4 - (y + 6) * .3) < .8 and abs(x) < 2.6 and -9 < y < -3, lambda x, y, z: "sombre" if y < -7 else "plume")
    _pattes(m, ((1.6, 1.4, Z - 5), (1.8, 2.2, Z - 6.4), (1.8, 2.8, Z - 7.6)), ((1.6, -.6, Z - 5), (1.8, -.6, Z - 6.4), (1.8, -.8, Z - 7.6)), "bec", "bec", .8)
    return m.finir()


# -- légendaire ----------------------------------------------------------------
def dragonnet():
    m = Insecte({"ecaille": "#ff7fb8", "ecaille2": "#ffb3d6", "sombre": "#c23f86", "ventre": "#fff2d0", "or": "#ffc53d", "or2": "#e0931f",
                 "aile": "#ffe1f0", "nervure": "#ff9fcb", "oeil": "#3a1440", "blanc": "#ffffff", "perle": "#8cf0ff"}, T)
    Z = 13
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 4.6, Z + 3.6))
    m.ajouter_os("Machoire", "Tete", (0, 8, Z + 4.6))
    m.ajouter_os("Aile_D1", "Corps", (3, -.6, Z + 3.6))
    m.ajouter_os("Queue1", "Corps", (0, -4.6, Z - 1))
    m.ajouter_os("Queue2", "Queue1", (0, -10, Z - 2.6))
    m.ajouter_os("Queue3", "Queue2", (0, -15, Z - 1))
    ec = lambda x, y, z: "ecaille2" if (int(y + 60) + int(z)) % 4 == 0 else "ecaille"
    m.bulle("Corps", (0, 0, Z), (4.2, 5, 4.4), lambda x, y, z: ("or" if int(z * 1.01) % 3 == 0 else "ventre") if y > 1.4 and abs(x) < 2.6 else ec(x, y, z))
    m.bulle("Tete", (0, 6.4, Z + 7.4), (5, 4.4, 4.2), lambda x, y, z: "ecaille2" if z > Z + 10 else ec(x, y, z))
    m.bulle("Tete", (0, 11, Z + 6.2), (3, 2.6, 2), "ecaille2")
    m.boite("Tete", (1.2, 13, Z + 6.8), (2.2, 14, Z + 7.8), "sombre")
    m.bulle("Machoire", (0, 10, Z + 4.3), (2.7, 3, 1), "ventre")
    _regard(m, "Tete", 3.2, 10, Z + 8.6, 1.5)
    m.bulle("Tete", (4.4, 9.4, Z + 6), (.9, .9, .7), "sombre")
    m.tige("Tete", [(2.6, 5, Z + 11), (3.6, 2.6, Z + 14), (5.6, 1.6, Z + 16)], [1.3, 1, .6], lambda x, y, z: "or" if z < Z + 14 else "or2")
    m.tige("Tete", [(4.6, 5, Z + 8), (7.4, 3, Z + 9.4)], [1.4, .7], "sombre")
    for y, z, os in ((3, Z + 11.4, "Tete"), (-1.6, Z + 4.4, "Corps"), (-4, Z + 3, "Corps"), (-8, Z - 0, "Queue1"), (-13, Z - 0, "Queue2")):
        m.tige(os, [(0, y, z), (0, y - 1.6, z + 2.4)], [1.2, .6], "or")
    m.tige("Queue1", [(0, -4.6, Z - 1), (0, -10, Z - 2.6)], [3, 2.3], ec, ecraser=False)
    m.tige("Queue2", [(0, -10, Z - 2.6), (0, -15, Z - 1)], [2.3, 1.7], ec, ecraser=False)
    m.tige("Queue3", [(0, -15, Z - 1), (0, -18, Z + 2.4)], [1.7, 1.1], ec, ecraser=False)
    for x, l in ((0, 4.6), (2.2, 3.4)):       # une fleur de cerisier au bout de la queue
        m.tige("Queue3", [(x * .4, -18, Z + 2.6), (x * 1.7, -19, Z + 2.6 + l)], [1.3, 1], "aile" if x else "nervure")
    m.bulle("Queue3", (0, -17.4, Z + 3.6), (1.1, 1.1, 1.1), "or")
    a = [(3, 1), (9, 6), (17, 5), (15.6, 0), (12, -3), (8, -2.4), (5, -5), (3, -3)]
    m.aile("Aile_D1", Z + 4, a, lambda x, y, z: "sombre" if _bord(x, y, a) < .9 and y > 0 else ("nervure" if int(x + y * .5 + 60) % 5 == 0 else "aile"), .7)
    m.bulle("Corps", (0, 5, Z - 3.6), (1.9, 1.9, 1.9), "perle")
    _pattes(m, ((2.4, 2.4, Z - 2.4), (3.4, 4.6, Z - 3.6), (1.6, 6, Z - 4)), ((2.6, -2.4, Z - 3), (3.6, -1.4, Z - 5), (3, -.4, Z - 7)), "ecaille", "or", 1.3)
    return m.finir()


# -- le marchand de passage ------------------------------------------------------
def marchand():
    """Un tanuki voyageur : chapeau de paille, cape, et toute sa boutique sur le dos."""
    m = Insecte({
        "poil": "#8a6248", "poil2": "#a37a5a", "sombre": "#3e2a24", "creme": "#f3dfc0", "oeil": "#1c1218", "blanc": "#ffffff",
        "paille": "#e8c27a", "paille2": "#bd8f48", "corde": "#d9283c", "cape": "#3f6fa8", "cape2": "#2b4d7c", "cape3": "#8fb7e0",
        "bois": "#9a6236", "bois2": "#6b4022", "bois3": "#c08650", "papier": "#ffe9b0", "papier2": "#ffb95a", "or": "#ffc53d", "or2": "#c98518",
        "rose": "#ff9fe0", "rose2": "#e060b0", "vert": "#5fae3a", "bleu": "#5fc9e8", "violet": "#8b3ff0", "tapis": "#c2342e",
    }, .3)
    m.ajouter_os("Corps", "Racine", (0, 0, 7))
    m.ajouter_os("Jambe_D", "Corps", (3.4, 0, 7))
    m.ajouter_os("Tete", "Corps", (0, 1.6, 19))
    m.ajouter_os("Bras_D1", "Corps", (6, 1.6, 17))
    m.ajouter_os("Bras_D2", "Bras_D1", (8.6, 2.6, 11.4))
    m.ajouter_os("Queue", "Corps", (0, -5, 8))
    m.ajouter_os("Sac", "Corps", (0, -6, 12))
    m.ajouter_os("Lanterne_D", "Sac", (9.4, -7, 33))
    poil = _pelage("poil", "poil2", 6)
    # jambes et sandales
    m.tige("Jambe_D", [(3.4, 0, 8), (3.6, .4, 2.4)], [2.4, 2.2], "sombre")
    m.boite("Jambe_D", (1.4, -2.4, 0), (6, 5, 1), "bois2")
    m.boite("Jambe_D", (1.6, -1.6, 1), (5.6, 4.4, 2.6), "sombre")
    m.boite("Jambe_D", (1.6, 1, 2.4), (5.6, 2, 3.4), "corde")
    # gros ventre rond sous la cape
    m.bulle("Corps", (0, 1, 12.4), (7.4, 6.2, 7), lambda x, y, z: "creme" if y > 3 and abs(x) < 4.6 and z < 16 else poil(x, y, z))
    def cape(x, y, z):
        if z < 11.4:
            return "cape3"
        return "cape2" if (int(x + 60) // 2 + int(z) // 2) % 4 == 0 else "cape"
    m.remplir("Corps", (0, 0, 15), (8.8, 7.8, 5.6), lambda x, y, z: 10.4 < z < 20 and .8 < (abs(x) / (9 - (z - 10) * .42)) ** 2.2 + (abs(y - .4) / (7.8 - (z - 10) * .34)) ** 2.2 <= 1.12
              and not (y > 3 and abs(x) < 3 + (14 - z) * .3), cape)
    m.bulle("Corps", (0, 5.6, 18), (2, 1.6, 1.6), "corde")
    m.bulle("Queue", (0, -8.4, 6.4), (3, 4.6, 3), lambda x, y, z: "sombre" if int(y + 60) % 4 < 1 or y < -11.4 else poil(x, y, z))
    # tête de tanuki, masque sombre autour des yeux
    m.bulle("Tete", (0, 2.6, 23.4), (6.2, 5, 5.2), lambda x, y, z: poil(x, y, z))
    m.peindre(lambda x, y, z: y > 3.6 and math.dist((x, z), (3.6, 23)) < 2.7, "sombre", "Tete")
    m.peindre(lambda x, y, z: y > 3.6 and (z < 21 or abs(x) < 1 or math.dist((x, z), (6, 20.6)) < 1.8), "creme", "Tete")
    m.bulle("Tete", (0, 7.4, 21.2), (2.6, 2.2, 1.9), "creme")
    m.bulle("Tete", (0, 9.4, 22.4), (1.2, .9, .9), "sombre")
    m.bulle("Tete", (3.2, 7, 23.6), (1.4, .9, 1.7), "oeil")
    m.boite("Tete", (3.4, 7.2, 24), (4.4, 8.4, 25), "blanc")
    m.bulle("Tete", (5.2, 2, 27.6), (1.8, 1.4, 1.8), lambda x, y, z: "creme" if y > 2.4 else "sombre")
    # grand chapeau de paille
    def paille(x, y, z):
        if 29.6 < z < 30.8 and math.hypot(x, y - 2) > 5:
            return "corde"
        return "paille2" if int(math.degrees(math.atan2(x, y - 2)) + 360) % 30 < 7 or math.hypot(x, y - 2) > 11.4 else "paille"
    m.remplir("Tete", (0, 2, 30), (12.6, 12.6, 5), lambda x, y, z: 27 < z < 34.6 and 0 <= (12.4 - (z - 27) * 1.66) - math.hypot(x, y - 2) < 3.4, paille)
    m.bulle("Tete", (0, 2, 34), (1.6, 1.6, 1.4), "paille2")
    # bras
    m.tige("Bras_D1", [(6.4, 1.6, 17), (8.8, 2.6, 11.4)], [2.2, 1.9], lambda x, y, z: "cape3" if z < 12.6 else "cape")
    m.tige("Bras_D2", [(8.8, 2.6, 11.4), (8, 6.4, 8.6)], [1.7, 1.6], poil, ecraser=False)
    m.bulle("Bras_D2", (7.9, 7, 8.2), (1.8, 1.8, 1.8), "sombre", ecraser=False)
    # la boutique sur le dos : une armoire en bois pleine de choses
    m.boite("Sac", (0, -13, 9), (8, -6.4, 32), lambda x, y, z: "bois2" if x > 7 or z < 10 or z > 31 or abs(z - 17) < .6 or abs(z - 24.4) < .6 or abs(x) < .8 and z < 17 else (
        "bois" if bruit(x, 1, z, 7) > .3 else "bois3"))
    for x, z in ((4, 13), ):
        m.boite("Sac", (x - 1, -14, z), (x + 1, -13, z + 1), "or")
    for x, z, c in ((2, 19, "bleu"), (5.4, 19, "rose2"), (2, 26.4, "vert"), (5.4, 26.4, "or")):       # fioles sur les étagères
        m.boite("Sac", (x - 1, -14.6, z - 1.4), (x + 1, -13, z + 1.4), c)
        m.boite("Sac", (x - .5, -14.6, z + 1.4), (x + .5, -13.4, z + 2.6), "papier")
    # toit de temple
    for i in range(5):
        m.boite("Sac", (0, -15.6 + i * .8, 32 + i), (11.4 - i * 2.1, -4 - i * .8, 33 + i), "tapis" if i < 4 else "or")
    m.boite("Sac", (10, -16, 32), (12.4, -3.6, 33), "or")
    m.boite("Sac", (11.4, -16, 33), (13, -3.6, 34), "or2")
    m.tige("Sac", [(0, -13.6, 37), (0, -6, 37)], 1.2, "or2")
    # tapis roulé, parchemins et couverture
    m.tige("Sac", [(0, -9.6, 7), (9.6, -9.6, 7)], 2.6, lambda x, y, z: "or" if x > 8.8 or 5 < x < 6.2 else "violet")
    m.tige("Sac", [(9.6, -9, 18), (10.4, -9, 28)], 1.5, lambda x, y, z: "corde" if abs(z - 23) < 1 else "papier")
    m.tige("Corps", [(4, 5.2, 18.6), (4.6, 6, 13), (5.6, 1, 9.4)], .8, "bois2")
    m.tige("Lanterne_D", [(11.8, -5, 32), (11.8, -5, 29.6)], .7, "sombre")
    m.bulle("Lanterne_D", (11.8, -5, 26.6), (2.7, 2.7, 3.2), lambda x, y, z: "tapis" if abs(z - 26.6) > 2.4 else ("papier2" if int(z) % 2 else "papier"), exposant=3)
    m.tige("Lanterne_D", [(11.8, -5, 23.4), (11.8, -5, 21.4)], .7, "corde")
    m.finir()
    # un bâton de marche dans la main droite seulement
    m.tige("Bras_D2", [(8, 8.6, 1), (8, 8.6, 24)], .9, "bois2", ecraser=False)
    m.bulle("Bras_D2", (8, 8.6, 25), (1.8, 1.8, 1.8), "rose")
    m.bulle("Bras_D2", (8, 8.6, 25), (.9, 2.2, .9), "or")
    return m


COMPAGNONS = {
    "Lapin": lapin, "Grenouille": grenouille, "Herisson": herisson, "Renard": renard, "Ecureuil": ecureuil,
    "PandaRoux": panda_roux, "Chouette": chouette, "Dragonnet": dragonnet,
}
