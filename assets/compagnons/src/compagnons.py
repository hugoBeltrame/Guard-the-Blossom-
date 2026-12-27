"""Les compagnons des deux box, et le marchand de passage. Mêmes règles que assets/insectes/src/especes.py :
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


# -- box premium -----------------------------------------------------------------
def axolotl():
    m = Insecte({"peau": "#ffd3dc", "peau2": "#ffbccb", "ventre": "#fff4ef", "branchie": "#e8447a", "branchie2": "#ff86a8", "oeil": "#3a1c34",
                 "blanc": "#ffffff", "nageoire": "#ff9db8", "or": "#ffc53d", "algue": "#3fae8a"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 4.4))
    m.ajouter_os("Tete", "Corps", (0, 4.4, 6))
    m.ajouter_os("Oreille_D", "Tete", (5, 4.6, 9))
    m.ajouter_os("Queue1", "Corps", (0, -6, 5))
    m.ajouter_os("Queue2", "Queue1", (0, -11, 5.4))
    peau = _pelage("peau", "peau2", 12, .84)
    m.bulle("Corps", (0, -1, 5), (4.2, 6.6, 3.8), lambda x, y, z: "ventre" if z < 3.4 else peau(x, y, z), exposant=2.4)
    m.bulle("Tete", (0, 7.4, 8), (6.6, 5, 4.6), lambda x, y, z: "ventre" if z < 5.8 else peau(x, y, z), exposant=2.5)
    m.peindre(lambda x, y, z: y > 10 and 5.8 < z < 6.8 and abs(x) < 2.8, "branchie", "Tete")
    m.peindre(lambda x, y, z: y > 10 and 6.6 < z < 7.6 and 2.6 < abs(x) < 3.6, "branchie", "Tete")
    _regard(m, "Tete", 4.2, 11, 8.8, 1.2)
    m.bulle("Tete", (5, 10.4, 6.8), (1.1, 1, .8), "nageoire")
    # trois branchies en plumes de chaque côté
    for a, b in (((10.4, 3, 14.6), 0), ((12.2, 2.6, 10), 1), ((10.6, 3, 5.8), 2)):
        d = (5, 5, 10 - b * 1.6)
        m.tige("Oreille_D", [d, a], [1.3, .8], "branchie")
        for k in (.35, .6, .85):
            q = tuple(d[i] + (a[i] - d[i]) * k for i in range(3))
            m.bulle("Oreille_D", (q[0], q[1] - 1, q[2] + .4), (.9, 1.5, 1.4), "branchie2")
    # la nageoire court du dos au bout de la queue
    m.tige("Queue1", [(0, -6, 5), (0, -11, 5.4)], [3, 2], peau, ecraser=False)
    m.tige("Queue2", [(0, -11, 5.4), (0, -17, 7)], [2, .9], peau, ecraser=False)
    m.remplir("Corps", (0, -3, 9.6), (1, 4, 2), lambda x, y, z: abs(x) < .8 and z < 10.6 - abs(y + 5) * .35, "nageoire")
    m.remplir("Queue1", (0, -9, 9), (1, 3.4, 3), lambda x, y, z: abs(x) < .8 and z < 11 + (-6 - y) * .16, "nageoire")
    m.remplir("Queue2", (0, -15, 7), (1, 6, 6), lambda x, y, z: abs(x) < .8 and math.hypot((y + 14.6) / 5.4, (z - 7) / 5) < 1, lambda x, y, z: "branchie2" if (int(y + 60) + int(z)) % 4 == 0 else "nageoire")
    # une couronne d'algue avec une étoile de mer
    m.bulle("Tete", (0, 6.4, 13), (3.4, 3.2, .9), "algue")
    for i in range(5):
        a = math.radians(90 + 72 * i)
        m.tige("Tete", [(0, 7, 14.6), (math.cos(a) * 2.8, 7, 14.6 + math.sin(a) * 2.8)], [1.1, .6], "or")
    _pattes(m, ((3, 3, 3), (4.8, 4.4, 1.8), (4.8, 5.2, .8)), ((3, -4, 3), (5, -3.2, 1.8), (5, -2.8, .8)), "peau2", "branchie2", 1.3)
    return m.finir()


def loup():
    m = Insecte({"poil": "#4a5a94", "poil2": "#6679b8", "sombre": "#2b3562", "argent": "#dfe8fb", "argent2": "#b4c3e6", "oeil": "#1c1836", "blanc": "#ffffff",
                 "lune": "#ffe9a0", "or": "#f0b93a"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 8))
    m.ajouter_os("Tete", "Corps", (0, 6, 11.4))
    m.ajouter_os("Oreille_D", "Tete", (2.8, 6.6, 16.4))
    m.ajouter_os("Queue1", "Corps", (0, -7.4, 9.4))
    m.ajouter_os("Queue2", "Queue1", (0, -12, 10))
    poil = _pelage("poil", "poil2", 14)
    m.bulle("Corps", (0, -1, 8.6), (4, 7.6, 4), lambda x, y, z: "argent" if z < 6.2 else ("sombre" if z > 11.4 else poil(x, y, z)), exposant=2.6)
    # crinière argentée autour du cou
    for i in range(9):
        a = math.radians(-20 + 27.5 * i)
        m.tige("Corps", [(math.cos(a) * 3, 4.4, 10 + math.sin(a) * 3), (math.cos(a) * 5.8, 2.6, 10 + math.sin(a) * 5.4)], [2, .9], "argent" if i % 2 else "argent2")
    m.bulle("Tete", (0, 8.4, 13.4), (4.7, 3.8, 3.9), lambda x, y, z: "argent" if z < 12 and abs(x) > 1.4 else poil(x, y, z))
    m.tige("Tete", [(0, 11, 12), (0, 15, 11.2)], [2.4, 1.5], lambda x, y, z: "argent" if z < 11.6 else "poil2")
    m.bulle("Tete", (0, 16.2, 12.2), (1, .9, .9), "oeil")
    _regard(m, "Tete", 2.9, 11.6, 14, 1.3)
    # un croissant de lune sur le front
    m.peindre(lambda x, y, z: y > 9 and math.dist((x, z), (0, 16)) < 1.9 and math.dist((x, z), (1, 16.8)) > 1.5, "lune", "Tete")
    m.tige("Oreille_D", [(2.9, 7.2, 16), (3.9, 6.4, 21)], [2.1, .8], lambda x, y, z: "argent2" if y > 7.6 and z < 19.4 else "sombre")
    m.tige("Queue1", [(0, -7.6, 9.4), (0, -12, 10)], [1.8, 2.8], poil, ecraser=False)
    m.tige("Queue2", [(0, -12, 10), (0, -17, 11.6), (0, -21, 14.6)], [2.9, 3, 1.1], lambda x, y, z: "argent" if y < -17 else poil(x, y, z), ecraser=False)
    m.bulle("Corps", (0, 6.6, 7), (1.8, 1.2, 1.8), "or")
    m.bulle("Corps", (0, 7.6, 7), (1, .8, 1), "lune")
    _pattes(m, ((2.4, 4, 6.4), (3, 4.6, 3.6), (2.8, 5.2, .8)), ((2.6, -5, 6.4), (3.4, -5.6, 3.8), (3, -5, .8)), "poil", "argent", 1.5)
    return m.finir()


def carpe():
    m = Insecte({"blanc2": "#fff7ec", "ivoire": "#f0dfcc", "rouge": "#e2442f", "orange": "#ff8a3c", "oeil": "#2a1c2c", "blanc": "#ffffff", "or": "#ffc53d",
                 "voile": "#ffc9b4", "voile2": "#ff9a7c", "encre": "#33304a"}, T)
    Z = 12
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 4, Z))
    m.ajouter_os("Machoire", "Tete", (0, 8, Z - 1.6))
    m.ajouter_os("Aile_D1", "Corps", (3.6, 2, Z - 1))
    m.ajouter_os("Queue1", "Corps", (0, -5, Z))
    m.ajouter_os("Queue2", "Queue1", (0, -10.6, Z + .6))

    def ecailles(x, y, z):
        t = math.sin(x * .55 + 1.3) * math.cos(y * .42 + .6) + .35 * math.sin(z * .7)
        c = "blanc2" if (int(y + 60) + int(z)) % 4 else "ivoire"
        if z > Z - 1 and t > .28:
            c = "rouge" if (int(y + 60) + int(z)) % 4 else "orange"
        if z > Z + 2 and bruit(x, y, z, 23) > .9:
            c = "encre"
        return c
    m.bulle("Corps", (0, 0, Z), (4.2, 7, 5), ecailles)
    m.bulle("Tete", (0, 6.4, Z + .2), (4.3, 4.6, 4.2), lambda x, y, z: "rouge" if z > Z + 1.4 and math.hypot(x, y - 6) < 3.2 else "blanc2")
    m.bulle("Machoire", (0, 9.6, Z - 1.6), (2.4, 2, 1.2), "ivoire")
    m.bulle("Tete", (0, 10.6, Z), (2.6, 1.2, 1), "voile")
    m.bulle("Tete", (3.8, 7.4, Z + 1.2), (.9, 1.3, 1.5), "oeil")
    m.boite("Tete", (4.2, 7.4, Z + 1.4), (5.2, 8.4, Z + 2.4), "blanc")
    m.tige("Tete", [(2, 10.4, Z - .6), (4.6, 12.4, Z - 2), (6.2, 11.4, Z - 5)], [.8, .7, .5], "or")
    # nageoires en voile
    a = [(3, 3), (8, 2.6), (14, -2), (16, -7), (11, -6), (6, -3.4), (3, -1)]
    m.aile("Aile_D1", Z - 1, a, lambda x, y, z: "rouge" if _bord(x, y, a) < .8 and y > -3 else ("voile2" if int(x * 1.2 + y + 60) % 4 == 0 else "voile"), .8)
    m.remplir("Corps", (0, -1, Z + 6), (1, 5, 4), lambda x, y, z: abs(x) < .8 and z < Z + 9.4 - abs(y - .6) * .8, lambda x, y, z: "rouge" if z > Z + 7.4 else "voile2")
    m.tige("Queue1", [(0, -5, Z), (0, -10.6, Z + .6)], [3.7, 1.8], ecailles, ecraser=False)
    for haut in (1, -1):
        m.remplir("Queue2", (0, -16, Z + haut * 4.6), (1, 7, 7), lambda x, y, z, h=haut: abs(x) < .8 and y < -9.6 and abs((z - Z - .6) * h - (-10 - y) * .72) < 1 + (-10 - y) * .3 and y > -21,
                  lambda x, y, z: "rouge" if y < -18.4 else ("voile2" if int(z * 1.4 + y * .5 + 80) % 4 == 0 else "voile"))
    m.bulle("Queue2", (0, -11, Z + .6), (1.4, 1.8, 1.8), "or")
    m.tige("Corps", [(1.6, 1, Z - 4), (3.4, -2, Z - 7.4)], [1.3, .6], "voile2")
    return m.finir()


def grue():
    m = Insecte({"plume": "#fbfaff", "plume2": "#dcdff0", "noir": "#2a2836", "noir2": "#45425a", "rouge": "#e23340", "bec": "#e8b04a", "oeil": "#1c1828",
                 "blanc": "#ffffff", "patte": "#4a4658", "or": "#ffc53d", "fleur": "#ff9fd0"}, T)
    Z = 13
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 5, Z + 2))
    m.ajouter_os("Aile_D1", "Corps", (3, 0, Z + 2))
    m.ajouter_os("Queue", "Corps", (0, -5, Z))
    m.bulle("Corps", (0, 0, Z), (4, 6.6, 4), lambda x, y, z: "plume2" if bruit(x, y, z, 31) > .8 else "plume")
    m.tige("Tete", [(0, 5, Z + 1.4), (0, 8.4, Z + 5), (0, 7.4, Z + 10), (0, 8.6, Z + 13)], [2.2, 1.6, 1.4, 1.6], lambda x, y, z: "noir" if Z + 3.4 < z < Z + 11 else "plume")
    m.bulle("Tete", (0, 9.4, Z + 15), (3.3, 3.3, 3), lambda x, y, z: "rouge" if z > Z + 16.2 else ("noir" if y < 8 and z < Z + 14.6 else "plume"))
    m.tige("Tete", [(0, 12, Z + 14.6), (0, 18.6, Z + 13.6)], [1.2, .6], "bec")
    m.bulle("Tete", (2.5, 10.8, Z + 15.4), (.9, 1.1, 1.2), "oeil")
    m.boite("Tete", (2.8, 11, Z + 15.6), (3.8, 12, Z + 16.6), "blanc")
    # une fleur de cerisier à l'oreille
    for i in range(5):
        b = math.radians(72 * i)
        m.bulle("Tete", (3.2, 8 + math.cos(b) * 1.4, Z + 17.4 + math.sin(b) * 1.4), (.8, .9, .9), "fleur")
    m.bulle("Tete", (3.8, 8, Z + 17.4), (.7, .7, .7), "or")
    a = [(3, 4), (10, 6), (17, 4), (20, -2), (16, -6), (10, -6.6), (3, -4)]
    m.aile("Aile_D1", Z + 2, a, lambda x, y, z: "noir" if y < -3 or x > 16.4 else ("plume2" if (int(x) % 4 == 0 and y < 1) or _bord(x, y, a) < .7 else "plume"), .8)
    for x, l in ((0, 13), (1.8, 11)):
        m.tige("Queue", [(x, -5, Z + .6), (x * 1.5, -9, Z), (x * 1.9, -l, Z - 2.6)], [1.6, 1.4, .7], "noir" if x else "noir2")
    m.bulle("Corps", (0, 5.4, Z - 1.6), (1.2, 1, 1.2), "or")
    _pattes(m, ((1.6, -1, Z - 3), (1.8, -3, Z - 7), (1.8, -4, Z - 11.6)), ((1, -2.4, Z - 3), (1, -5, Z - 6), (1, -7.4, Z - 9.4)), "patte", "noir", .75)
    return m.finir()


def kitsune():
    m = Insecte({"neige": "#fff8f2", "neige2": "#eadff0", "rouge": "#d9283c", "rouge2": "#ff6a5c", "violet": "#8a5ad6", "violet2": "#b993f0", "oeil": "#3a1230",
                 "iris": "#ffb52e", "blanc": "#ffffff", "or": "#f6b93b", "or2": "#c4811c", "rose": "#ffa9c0"}, T)
    m.ajouter_os("Corps", "Racine", (0, 0, 7.4))
    m.ajouter_os("Tete", "Corps", (0, 5.6, 10.4))
    m.ajouter_os("Oreille_D", "Tete", (3, 6.6, 15.4))
    queues = [(0, 24), (5.6, 21.6), (9.6, 16)]       # neuf queues dans les légendes, cinq ici
    m.ajouter_os("Queue1", "Corps", (0, -6.4, 8.4))
    m.ajouter_os("Eventail_D", "Queue1", (1, -7, 8.4))
    poil = _pelage("neige", "neige2", 41, .84)
    m.bulle("Corps", (0, -.6, 7.8), (3.7, 6.8, 3.8), poil, exposant=2.6)
    m.peindre(lambda x, y, z: z > 10 and abs(y + 1 - abs(x) * .5) < .8, "rouge", "Corps")
    m.bulle("Tete", (0, 8, 12.4), (4.8, 3.7, 3.9), poil)
    m.tige("Tete", [(0, 10.6, 11.4), (0, 14, 10.8)], [2, 1.1], "neige")
    m.bulle("Tete", (0, 14.8, 11.4), (.8, .8, .8), "rouge")
    m.bulle("Tete", (3, 11, 13), (1.6, .9, 1.3), "iris")
    m.boite("Tete", (2.2, 11.2, 12), (3.6, 12.4, 14), "oeil")
    m.boite("Tete", (3, 11.4, 13.2), (3.9, 12.6, 14.1), "blanc")
    # le maquillage des masques de renard
    m.peindre(lambda x, y, z: y > 9 and abs(x) < 1 and z > 14, "rouge", "Tete")
    m.peindre(lambda x, y, z: y > 8.4 and abs(x) > 3.6 and (10 < z < 10.9 or 11.6 < z < 12.4), "rouge", "Tete")
    m.peindre(lambda x, y, z: y > 9 and 1.4 < abs(x) < 4 and 14.6 < z < 15.5, "rouge", "Tete")
    m.tige("Oreille_D", [(3, 7.2, 15), (4.2, 6.4, 20.6)], [2.1, .7], lambda x, y, z: "rouge" if z > 18.6 else ("rose" if y > 7.4 else "neige"))
    m.tige("Queue1", [(0, -6, 8), (0, -9.4, 11)], [1.8, 2.2], "neige", ecraser=False)
    for i, (x, z) in enumerate(queues):
        os = "Eventail_D" if i else "Queue1"
        y = -11 + i * .9
        m.tige(os, [(x * .1, -8.6, 10), (x * .62, y - 1.2, 10 + (z - 10) * .5), (x, y, z), (x * 1.12, y + 2, z + 3.4)], [1.6, 2.5, 2.7, .9],
               lambda x_, y_, z_, h=z: "violet" if z_ > h + 1.4 else ("violet2" if z_ > h - 1.4 else poil(x_, y_, z_)), ecraser=False)
    # un collier de corde sacrée et son grelot
    m.bulle("Corps", (0, 5, 9.4), (3.8, 1.3, 2.7), lambda x, y, z: "or" if int(x * 1.2 + z + 40) % 3 else "or2")
    m.bulle("Corps", (0, 7, 7.4), (1.6, 1.3, 1.6), "or")
    m.boite("Corps", (0, 7.8, 6.4), (.9, 9, 7.4), "or2")
    _pattes(m, ((2, 4.2, 5.8), (2.6, 4.6, 3.4), (2.4, 5, .8)), ((2.2, -4.4, 5.8), (3, -4.2, 3.4), (2.6, -4.4, .8)), "neige", "rouge", 1.3)
    return m.finir()


def phenix():
    m = Insecte({"feu": "#e23a2a", "feu2": "#ff6a34", "braise": "#a81c30", "or": "#ffb52e", "or2": "#ffd76a", "creme": "#fff0c8", "oeil": "#3a1218",
                 "blanc": "#ffffff", "bec": "#f0a02a", "violet": "#7a2f8f"}, T)
    Z = 13
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 3, Z + 4))
    m.ajouter_os("Aile_D1", "Corps", (3.4, 0, Z + 2.4))
    m.ajouter_os("Queue1", "Corps", (0, -4.6, Z - 1))
    m.ajouter_os("Queue2", "Queue1", (0, -11, Z - 3))
    m.bulle("Corps", (0, 0, Z), (4.2, 5.4, 4.8), lambda x, y, z: ("or2" if (int(x + 40) + int(z)) % 3 == 0 else "or") if y > 1.6 and abs(x) < 3 else ("feu2" if bruit(x, y, z, 51) > .75 else "feu"))
    m.bulle("Tete", (0, 4.6, Z + 7.4), (4, 3.7, 3.7), lambda x, y, z: "creme" if y > 5 and z < Z + 6.6 else ("feu2" if z > Z + 9 else "feu"))
    m.tige("Tete", [(0, 7.8, Z + 7), (0, 11, Z + 6), (0, 11.4, Z + 4.4)], [1.5, 1, .5], "bec")
    _regard(m, "Tete", 2.7, 7.2, Z + 8.2, 1.3)
    m.peindre(lambda x, y, z: y > 5.6 and abs(x) > 1.4 and Z + 9.6 < z < Z + 10.6, "braise", "Tete")
    # la crête : trois plumes d'or
    for x, y, z in ((0, 0, Z + 17), (2.6, -.6, Z + 15.4)):
        m.tige("Tete", [(x * .4, 4, Z + 10), (x * .9, 2.2, Z + 13), (x * 1.3, y, z)], [1.3, 1, .6], "or")
        m.bulle("Tete", (x * 1.3, y, z), (1.2, 1.2, 1.2), "violet")
    a = [(3, 3), (9, 7), (17, 7.6), (21, 3), (18.6, -1), (17, -5), (13.4, -4), (11, -7.4), (8, -4.6), (5.4, -6.4), (3, -3)]
    m.aile("Aile_D1", Z + 2, a, lambda x, y, z: "braise" if _bord(x, y, a) < .8 and y > 2 else ("or2" if y < -3.4 else ("or" if y < -1 else ("feu2" if int(x) % 4 == 0 or y < 1.4 else "feu"))), .8)
    m.tige("Queue1", [(0, -4.4, Z - 1), (0, -11, Z - 3)], [2.6, 1.7], "feu", ecraser=False)
    # trois longues plumes en éventail, un oeil au bout de chacune
    for x, l, z in ((0, 25, Z - 5), (4.6, 21.4, Z - 3.4)):
        m.tige("Queue2", [(x * .2, -10.6, Z - 3), (x * .8, -16, Z - 5.4), (x, -l, z)], [1.7, 1.3, 1], "feu2" if x else "or", ecraser=False)
        m.bulle("Queue2", (x, -l - .6, z), (2.4, 2.8, 1.2), "or2")
        m.bulle("Queue2", (x, -l - .6, z), (1.2, 1.5, 1.6), "violet")
    _pattes(m, ((1.6, 1.4, Z - 4), (1.8, 2.4, Z - 6), (1.8, 3, Z - 7.6)), ((1.6, -.8, Z - 4), (1.8, -.8, Z - 6), (1.8, -1, Z - 7.6)), "bec", "bec", .8)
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
    "Axolotl": axolotl, "Loup": loup, "Carpe": carpe, "Grue": grue, "Kitsune": kitsune, "Phenix": phenix,
}
