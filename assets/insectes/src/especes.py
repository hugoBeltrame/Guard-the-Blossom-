"""Les six insectes et leur variante renforcée.

Unités : 1 = un bloc. Avant de l'insecte vers +Y, sol à z = 0, droite vers +X.
On dessine le côté droit (_D), `miroir()` fabrique le gauche (_G).
Une espèce et sa variante partagent exactement le même squelette, donc les
mêmes animations.
"""
import math

from voxel import Modele, bruit


class Insecte(Modele):
    def __init__(self, palette, taille_bloc):
        super().__init__(palette)
        self.taille = taille_bloc
        self.os = {"Racine": (None, (0, 0, 0))}
        self.pattes = {}  # nom -> (hanche, genou, pied)

    def ajouter_os(self, nom, parent, tete):
        self.os[nom] = (parent, tuple(float(v) for v in tete))

    def patte(self, num, hanche, genou, pied, couleur, bout, r=1.0, parent="Corps"):
        """Patte articulée : cuisse + tibia, posée au sol par l'animation."""
        nom = f"Patte_D{num}"
        self.pattes[nom] = (hanche, genou, pied)
        self.ajouter_os(nom + "_Haut", parent, hanche)
        self.ajouter_os(nom + "_Bas", nom + "_Haut", genou)
        self.tige(nom + "_Haut", [hanche, genou], [r, r * 1.15], couleur, ecraser=False)
        self.tige(nom + "_Bas", [genou, pied], [r * 1.1, r * .75],
                  lambda x, y, z: bout if z < genou[2] * .33 else (
                      couleur(x, y, z) if callable(couleur) else couleur), ecraser=False)

    def aile(self, os, z, contour, couleur, epaisseur=.5):
        """Plaque horizontale d'un bloc d'épaisseur, découpée par un polygone."""
        xs, ys = [p[0] for p in contour], [p[1] for p in contour]
        c = ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, z + .5)
        d = ((max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2, .4)
        choisir = os if callable(os) else (lambda x: os)
        for nom in {choisir(x) for x in range(int(min(xs)), int(max(xs)) + 1)}:
            self.remplir(nom, c, d, lambda x, y, zz: (
                abs(zz - c[2]) < .1 and choisir(x) == nom and _dedans(x, y, contour)), couleur)
            self.minces[nom] = (2, epaisseur, z + .5)

    def finir(self):
        self.miroir()
        for nom, (parent, (x, y, z)) in list(self.os.items()):
            if "_D" in nom:
                self.os[nom.replace("_D", "_G")] = (parent.replace("_D", "_G"), (-x, y, z))
        for nom, pts in list(self.pattes.items()):
            self.pattes[nom.replace("_D", "_G")] = tuple((-x, y, z) for x, y, z in pts)
        return self


def _dedans(x, y, poly):
    ok = False
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            ok = not ok
    return ok


def _bord(x, y, poly):
    """Distance d'un point au contour."""
    m = 1e9
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        dx, dy = x2 - x1, y2 - y1
        t = min(1, max(0, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy or 1)))
        m = min(m, math.hypot(x - x1 - dx * t, y - y1 - dy * t))
    return m


def _oeil(m, os, centre, rayons, sourcil="noir"):
    """Gros oeil lumineux avec un reflet et un sourcil fâché."""
    cx, cy, cz = centre
    m.bulle(os, centre, rayons, "lueur_oeil", exposant=3)
    m.peindre(lambda x, y, z: x > cx and z > cz + rayons[2] * .25 and y > cy and x < cx + 1.1, "reflet", os)
    m.peindre(lambda x, y, z: cx - 1.1 < x < cx and abs(z - cz + .4) < rayons[2] * .62 and y > cy,
              "noir", os)
    m.tige(os, [(cx - rayons[0] - .3, cy + rayons[1] * .55, cz + rayons[2] * .75),
                (cx + rayons[0], cy + rayons[1] * .25, cz + rayons[2] + 1.2)], .8, sourcil)


# --------------------------------------------------------------------------
def fourmi(elite):
    m = Insecte({
        "corps": "#a8451f", "clair": "#d9742f", "sombre": "#6b2413", "noir": "#2b1218",
        "machoire": "#f0c46a", "reflet": "#ffffff", "lueur_oeil": "#ffe95c", "lueur_fissure": "#ff7a1a",
    } if not elite else {
        "corps": "#3a2430", "clair": "#5a3440", "sombre": "#22141f", "noir": "#140b12",
        "machoire": "#ff9a2e", "reflet": "#ffffff", "lueur_oeil": "#ff5a1f", "lueur_fissure": "#ff7a1a",
    }, .2)
    m.ajouter_os("Corps", "Racine", (0, 2, 8))
    m.ajouter_os("Tete", "Corps", (0, 6, 9))
    m.ajouter_os("Abdomen", "Corps", (0, -2, 8))
    m.ajouter_os("Machoire_D", "Tete", (2.5, 13.5, 7))
    m.ajouter_os("Antenne_D1", "Tete", (2.5, 11.5, 13))
    m.ajouter_os("Antenne_D2", "Antenne_D1", (5.5, 13.5, 19))

    m.bulle("Corps", (0, 2.5, 8.5), (3.6, 4.6, 3.4), "corps")
    m.bulle("Corps", (0, 4, 10.5), (2.6, 2.6, 2.4), "clair")
    m.boite("Corps", (-1, -3, 7), (1, 0, 10), "sombre")
    m.bulle("Abdomen", (0, -9, 9.5), (6, 7, 5.6),
            lambda x, y, z: "sombre" if z < 6 else ("clair" if int(-y + 40) % 5 == 0 else "corps"))
    m.bulle("Abdomen", (0, -15.5, 8.5), (2, 2, 2), "sombre")
    m.bulle("Tete", (0, 10, 10), (5.8, 4.8, 4.9), lambda x, y, z: "sombre" if z < 7 else "corps")
    m.boite("Tete", (-1, 8, 14), (1, 13, 15.5), "clair")
    _oeil(m, "Tete", (3.9, 13.2, 10.5), (1.9, 1.5, 2.1))
    long = 5 if elite else 3
    m.tige("Machoire_D", [(2.5, 13.5, 6.8), (4.6, 16, 6.8), (3.2, 16 + long, 6.8), (1.2, 17 + long, 6.8)],
           [1.4, 1.4, 1.1, .8], "machoire")
    m.tige("Antenne_D1", [(2.5, 11.5, 13), (5.5, 13.5, 19)], .8, "sombre")
    m.tige("Antenne_D2", [(5.5, 13.5, 19), (7.5, 19.5, 20)], [.8, .9], "sombre")
    m.bulle("Antenne_D2", (7.6, 20, 20), (1.3, 1.4, 1.3), "lueur_fissure" if elite else "clair")
    for n, (y, yg, yp) in enumerate([(5, 8, 11), (2.5, 2.5, 2.5), (0, -4, -8)], 1):
        m.patte(n, (2.5, y, 7.5), (8, yg, 11.5), (12, yp, .8), "corps", "sombre", 1.0)
    if elite:
        m.peindre(lambda x, y, z: z > 6 and abs(math.sin(y * .9 + math.sin(abs(x) * 1.1) * 1.4)) < .20,
                  "lueur_fissure", "Abdomen")
        m.peindre(lambda x, y, z: z > 12.5 and abs(x) < 1, "lueur_fissure", "Tete")
        for y, h in ((-4.5, 4), (-8.5, 5), (-12.5, 4)):
            m.tige("Abdomen", [(2.2, y, 14), (3.2, y - 1.5, 14 + h)], [1.5, .6],
                   lambda x, yy, z: "lueur_fissure" if z > 16.5 else "noir")
        m.tige("Corps", [(1.5, 3, 12), (2.5, 1.5, 16)], [1.3, .6], "noir")
        m.tige("Tete", [(3.5, 9, 14), (6, 7.5, 18)], [1.4, .6], "noir")
    return m.finir()


# --------------------------------------------------------------------------
def scarabee(elite):
    m = Insecte({
        "carapace": "#2f8f6b", "carapace2": "#46b583", "dessous": "#4a2f24", "sombre": "#33211d",
        "corne": "#e8c07a", "corne2": "#b8803f", "mousse": "#6fd12c", "mousse2": "#4fae22",
        "fleur": "#ff9be0", "coeur": "#ffe36b", "noir": "#1f1518", "reflet": "#ffffff",
        "lueur_oeil": "#ffd23f", "lueur_cristal": "#c86bff", "aile": "#ffb46b",
    } if not elite else {
        "carapace": "#3b2a5e", "carapace2": "#553c86", "dessous": "#241a38", "sombre": "#181127",
        "corne": "#8f7bd1", "corne2": "#5a4796", "mousse": "#6fd12c", "mousse2": "#4fae22",
        "fleur": "#ff9be0", "coeur": "#ffe36b", "noir": "#120c1d", "reflet": "#ffffff",
        "lueur_oeil": "#ff5ce1", "lueur_cristal": "#c86bff", "aile": "#e9a3ff",
    }, .3)
    m.ajouter_os("Corps", "Racine", (0, 0, 9))
    m.ajouter_os("Thorax", "Corps", (0, 5, 10))
    m.ajouter_os("Tete", "Thorax", (0, 13, 8))
    m.ajouter_os("Elytre_D", "Corps", (1, 4, 17))
    m.ajouter_os("Aile_D", "Corps", (2, 2, 16))
    m.ajouter_os("Antenne_D1", "Tete", (4, 17, 8))

    rayon = lambda x, y, z, k: (abs(x / (11 - k)) ** 2.4 + abs((y + 5) / (12.5 - k)) ** 2.4
                                + abs((z - 8.5) / (9.5 - k)) ** 2.4)
    m.remplir("Corps", (0, -5, 9), (12, 14, 10), lambda x, y, z: rayon(x, y, z, 2) <= 1 and z > 3.5 and y < 6,
              lambda x, y, z: "dessous" if int(y + 50) % 4 else "sombre")
    m.aile("Aile_D", 16, [(1, 2), (6, 3), (7, -6), (5, -13), (1, -12)], "aile")
    m.remplir("Elytre_D", (6, -5, 9), (7, 14, 10),
              lambda x, y, z: x > 0 and rayon(x, y, z, 0) <= 1 < rayon(x, y, z, 1.9) and z > 7 and y < 5,
              lambda x, y, z: "sombre" if x < 1 else ("carapace2" if int(x + .5) % 4 == 0 or z < 8 else "carapace"))
    m.bulle("Thorax", (0, 8.5, 10), (9.2, 5.6, 7.6),
            lambda x, y, z: "dessous" if z < 5.5 else ("carapace2" if y > 11 or z < 7 else "carapace"))
    m.tige("Thorax", [(0, 10, 16), (0, 14, 20), (0, 19, 21)], [2.6, 2, 1.5],
           lambda x, y, z: "corne" if y > 15 else "corne2")
    m.tige("Thorax", [(0, 18, 21), (2.6, 21.5, 21)], [1.4, .9], "corne")
    m.bulle("Tete", (0, 15.5, 7.5), (5.6, 4.2, 4.4), lambda x, y, z: "dessous" if z < 5.5 else "carapace")
    m.tige("Tete", [(0, 18, 9), (0, 24, 10.5), (0, 28, 15), (0, 29, 19)], [2.4, 2, 1.7, 1.3],
           lambda x, y, z: "corne" if y > 22 else "corne2")
    m.tige("Tete", [(0, 28.5, 17.5), (3.6, 29.5, 21.5)], [1.4, .8], "corne")
    _oeil(m, "Tete", (4.6, 17.6, 8.4), (1.7, 1.7, 1.9))
    m.tige("Antenne_D1", [(4, 17.5, 6), (7.5, 21, 6)], .8, "corne2")
    m.bulle("Antenne_D1", (8, 21.6, 6), (1.6, 1.4, 1.4), "corne")
    for n, (y, yg, yp) in enumerate([(9, 13, 16), (1, 1, 1), (-7, -12, -16)], 1):
        m.patte(n, (6, y, 6), (13.5, yg, 9.5), (17, yp, 1.2), "dessous", "sombre", 1.7)
    if not elite:
        tache = lambda x, y, z: bruit(x // 3, y // 3, 0, 3) > .42 and rayon(x, y, z, 0) < 1.2 and z > 13
        m.surface("Elytre_D", tache, lambda x, y, z: "mousse" if bruit(x, y, 1) > .4 else "mousse2")
        for fx, fy, os in ((5, -3, "Elytre_D"), (4, -10, "Elytre_D"), (6, 8, "Thorax")):
            h = max(k for (i, j, k), (o, _) in m.blocs.items() if i == fx and j == fy and o == os)
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                m.blocs[(fx + dx, fy + dy, h + 1)] = (os, "fleur")
            m.blocs[(fx, fy, h + 1)] = m.blocs[(fx, fy, h + 2)] = (os, "coeur")
    else:
        for x, y, h, pen, r in ((4, 0, 9, 1.5, 2.1), (7, -5, 7, 3.5, 1.8), (3.5, -9, 10, 1, 2.2),
                                (6.5, -12, 5, 3, 1.5)):
            m.tige("Elytre_D", [(x, y, 14), (x + pen, y - 1.5, 15 + h)], [r, .7], "lueur_cristal")
        m.tige("Thorax", [(6, 8, 14), (9.5, 7, 21)], [1.8, .7], "lueur_cristal")
        m.peindre(lambda x, y, z: y > 27 and z > 18.5, "lueur_cristal", "Tete")
        m.peindre(lambda x, y, z: y > 20 and z > 18, "lueur_cristal", "Thorax")
        m.peindre(lambda x, y, z: z > 7 and int(x + .5) % 4 == 0 and int(y + 40) % 6 < 3, "lueur_cristal", "Elytre_D")
    return m.finir()


# --------------------------------------------------------------------------
def frelon(elite):
    m = Insecte({
        "jaune": "#ffb81f", "jaune2": "#ffd65a", "noir": "#2a1a2e", "sombre": "#1c1020",
        "aile": "#d9ccff", "nervure": "#9f86e8", "reflet": "#ffffff", "dard": "#f4ecff",
        "lueur_oeil": "#ff4d2e", "lueur_dard": "#ff5ce1",
    } if not elite else {
        "jaune": "#d11f4a", "jaune2": "#ff5a6e", "noir": "#241038", "sombre": "#160a24",
        "aile": "#ff9ad8", "nervure": "#c43fae", "reflet": "#ffffff", "dard": "#ff5ce1",
        "lueur_oeil": "#ffe14a", "lueur_dard": "#ff5ce1",
    }, .2)
    Z = 17
    m.ajouter_os("Corps", "Racine", (0, 1, Z))
    m.ajouter_os("Tete", "Corps", (0, 5, Z + 1))
    m.ajouter_os("Abdomen", "Corps", (0, -4, Z))
    m.ajouter_os("Abdomen2", "Abdomen", (0, -12, Z - 2.5))
    m.ajouter_os("Dard", "Abdomen2", (0, -17, Z - 8))
    m.ajouter_os("Aile_D1", "Corps", (2.5, 2, Z + 4.5))
    m.ajouter_os("Aile_D2", "Corps", (2.5, -1, Z + 3.5))
    m.ajouter_os("Machoire_D", "Tete", (1.5, 12, Z - 2.5))
    m.ajouter_os("Antenne_D1", "Tete", (2, 11.5, Z + 4.5))

    m.bulle("Corps", (0, 1, Z), (5, 5.6, 4.8), lambda x, y, z: "jaune" if y > 3.6 else "noir")
    m.surface("Corps", lambda x, y, z: abs(x) < 3 and abs(y - 1) < 3, "jaune2")
    m.bulle("Tete", (0, 9, Z + .8), (5.6, 4, 4.8), lambda x, y, z: "noir" if z > Z + 4 else "jaune")
    _oeil(m, "Tete", (4.4, 11, Z + 1.6), (1.8, 2, 2.6), "sombre")
    m.tige("Machoire_D", [(2, 12.2, Z - 2.4), (3, 14, Z - 3), (1.2, 15.4, Z - 3.4)], [1.2, 1.1, .8], "sombre")
    m.tige("Antenne_D1", [(2, 11.5, Z + 4.5), (4, 14, Z + 8.5), (6, 18, Z + 8.5)], .8, "sombre")
    rayures = lambda x, y, z: "jaune" if int((-y + (Z - z) * .45 + 60) / 2.4) % 2 else "noir"
    m.tige("Abdomen", [(0, -4, Z), (0, -7, Z), (0, -12, Z - 2)], [2.4, 4.8, 5.4], rayures)
    m.tige("Abdomen2", [(0, -12, Z - 2), (0, -15.5, Z - 6), (0, -16.8, Z - 9)], [5.4, 3.8, 2], rayures, ecraser=False)
    l = 5 if elite else 3.5
    m.tige("Dard", [(0, -17, Z - 10), (0, -16, Z - 10 - l)], [1.5, .75],
           "lueur_dard" if elite else "dard", ecraser=False)
    a1 = [(2, 3.5), (10, 8), (19, 9), (23, 5), (21, 0), (12, -2), (2, 0)]
    a2 = [(2, 0), (9, -2), (15, -4), (16, -8), (12, -11), (6, -8), (2, -3)]
    if elite:
        a1 = [(2, 3.5), (12, 10), (23, 13), (27, 9), (24, 6), (25, 2), (19, 1), (13, -2), (2, 0)]
        a2 = [(2, 0), (10, -2), (18, -4), (20, -9), (15, -9), (14, -14), (7, -9), (2, -3)]
    for n, (z, c) in enumerate(((Z + 5, a1), (Z + 4, a2)), 1):
        m.aile(f"Aile_D{n}", z, c, lambda x, y, zz, c=c: "nervure" if _bord(x, y, c) < 1.1 or (
            int(x) % 6 == 0) or abs(y - c[0][1] + 1 - x * (.22 if c is a1 else -.35)) < .5 else "aile")
    for n, y in enumerate((4, 1.5, -1), 1):
        m.ajouter_os(f"Patte_D{n}", "Corps", (2.8, y, Z - 3.5))
        m.tige(f"Patte_D{n}", [(2.8, y, Z - 3.5), (6, y + .5, Z - 5), (6.5, y - 1.5, Z - 10)], [1, .9, .75],
               lambda x, yy, z: "jaune" if z < Z - 8 else "sombre")
    if elite:
        for x, h in ((0, 5.5), (2.6, 4.5), (4.6, 3)):   # couronne
            m.tige("Tete", [(x, 8, Z + 5), (x * 1.3, 7.5, Z + 5 + h)], [1.1, .7],
                   lambda xx, y, z: "lueur_oeil" if z > Z + 7 else "jaune2")
        m.tige("Corps", [(4, 2, Z + 2), (8, 0, Z + 4)], [1.6, .7], "jaune2")
        for y in (-7, -11):
            m.tige("Abdomen", [(4, y, Z), (7.5, y - 2, Z + 1.5)], [1.5, .7], "lueur_dard")
    return m.finir()


# --------------------------------------------------------------------------
def mante(elite):
    m = Insecte({
        "corps": "#58b52c", "clair": "#9be04a", "sombre": "#2f7a2a", "noir": "#17351d",
        "faux": "#e6f7a0", "pic": "#ff6f3c", "aile": "#7fd13f", "reflet": "#ffffff",
        "petale": "#ffb3e6", "lueur_oeil": "#ff4f7b", "lueur_faux": "#ff4fd0",
    } if not elite else {
        "corps": "#ff9ddc", "clair": "#ffe3f6", "sombre": "#d455b0", "noir": "#5a1d5c",
        "faux": "#ff4fd0", "pic": "#ffffff", "aile": "#ffc9ee", "reflet": "#ffffff",
        "petale": "#fff0fa", "lueur_oeil": "#9b4dff", "lueur_faux": "#ff4fd0",
    }, .24)
    m.ajouter_os("Corps", "Racine", (0, -2, 13))
    m.ajouter_os("Abdomen", "Corps", (0, -4, 13))
    m.ajouter_os("Thorax", "Corps", (0, 0, 14))
    m.ajouter_os("Tete", "Thorax", (0, 7, 27))
    m.ajouter_os("Antenne_D1", "Tete", (1.5, 10, 32))
    m.ajouter_os("Machoire_D", "Tete", (1, 11, 26))
    m.ajouter_os("Aile_D", "Corps", (1.5, -3, 16.5))
    m.ajouter_os("Bras_D1", "Thorax", (3, 5.5, 22))
    m.ajouter_os("Bras_D2", "Bras_D1", (6.5, 9.5, 16))
    m.ajouter_os("Faux_D", "Bras_D2", (7.5, 16.5, 23))

    m.bulle("Corps", (0, -1.5, 13), (3.6, 4.4, 3.4), "corps")
    m.tige("Abdomen", [(0, -4, 13), (0, -12, 13), (0, -21, 15.5), (0, -24, 17)], [3, 4.8, 3.4, 1.4],
           lambda x, y, z: "sombre" if int(y + 60) % 4 == 0 else ("clair" if z < 11.5 else "corps"))
    m.tige("Thorax", [(0, 0, 14), (0, 4, 20), (0, 6.5, 25.5)], [3.3, 2.5, 2.3],
           lambda x, y, z: "clair" if y - (z - 14) * .55 > 1.4 else "corps")
    # Tête triangulaire
    m.remplir("Tete", (0, 9, 29), (7, 4, 5), lambda x, y, z: (
        24.5 < z < 32.2 and abs(x) < 1.4 + (z - 24.5) * .62 and abs(y - 9) < 2.2 + (z - 24.5) * .12), "corps")
    m.boite("Tete", (-1, 11, 25), (1, 13, 31), "clair")
    _oeil(m, "Tete", (5.6, 10, 30.5), (2.3, 2.6, 2.7), "sombre")
    m.tige("Machoire_D", [(1, 11.5, 25.5), (1.6, 13, 24)], [1.1, .7], "sombre")
    m.tige("Antenne_D1", [(1.5, 10, 32), (3.5, 12, 38), (6, 17, 42)], .75, "sombre")
    m.aile("Aile_D", 18, [(0, -2), (4, -3), (6, -10), (4.5, -21), (2, -26), (0, -24)],
           lambda x, y, z: "sombre" if x < 1 or int(y - x + 60) % 6 == 0 else "aile")
    # Bras-faux
    m.tige("Bras_D1", [(3, 5.5, 22), (6.5, 9.5, 16)], [1.5, 1.7], "corps", ecraser=False)
    m.tige("Bras_D2", [(6.5, 9.5, 16), (7.5, 16.5, 23)], [1.9, 1.7],
           lambda x, y, z: "clair" if y > 13 and z < 20 else "corps", ecraser=False)
    lame = "lueur_faux" if elite else "faux"
    pts = [(7.5, 16.5, 23.5), (7.5, 21, 21), (7.5, 22.5, 15), (7.5, 20, 8.5)]
    m.tige("Faux_D", pts, [1.8, 1.7, 1.4, .7], lambda x, y, z: lame if z < 21 else "sombre", ecraser=False)
    for z, y in ((19, 19.5), (15.5, 20), (12, 19)):
        m.boite("Faux_D", (7, y - 1.5, z - .6), (8, y, z + .6), "pic")
    for n, (y, yg, yp) in enumerate([(1, 4, 6), (-4, -9, -13)], 1):
        m.patte(n, (2.6, y, 12.5), (10, yg, 18), (15, yp, .8), "corps", "sombre", 1.05)
        if elite:   # pétales sur les cuisses
            hx, hy, hz = 7.5, (y + yg * 2) / 3, 16.5
            m.bulle(f"Patte_D{n}_Haut", (hx, hy, hz - 1.5), (1.4, 3.4, 3.4),
                    lambda x, yy, z: "sombre" if z < hz - 3.4 else "petale", ecraser=False)
    if elite:
        for x, y, z in ((2.5, 7, 32), (0, 6, 33.5)):    # couronne de pétales
            m.tige("Tete", [(x, y, z - 1), (x * 1.9, y - 2, z + 4)], [1.7, 1.2],
                   lambda xx, yy, zz: "petale" if zz > z + 1 else "sombre")
        m.bulle("Thorax", (4, 2.5, 20), (2.6, 1.6, 3.6), lambda x, y, z: "sombre" if x < 3 else "petale", ecraser=False)
    else:
        m.tige("Tete", [(0, 8, 32), (0, 7, 35)], [1.4, .7], "clair")
    return m.finir()


# --------------------------------------------------------------------------
def luciole(elite):
    m = Insecte({
        "corps": "#4a2b52", "clair": "#7a4a80", "sombre": "#2c1836", "noir": "#1b0f22",
        "collier": "#ff6b4a", "aile": "#cfe6ff", "nervure": "#8fb4ee", "coque": "#5c3566",
        "reflet": "#ffffff", "lueur_oeil": "#fff27a", "lueur_lanterne": "#d8ff3c", "lueur_coeur": "#f2ff8a",
    } if not elite else {
        "corps": "#17405a", "clair": "#2a6f8f", "sombre": "#0e2738", "noir": "#081824",
        "collier": "#a45cff", "aile": "#c9b8ff", "nervure": "#8a6cf0", "coque": "#1d4f70",
        "reflet": "#ffffff", "lueur_oeil": "#ff7ae6", "lueur_lanterne": "#2ee6ff", "lueur_coeur": "#d9fcff",
    }, .2)
    Z = 15
    m.ajouter_os("Corps", "Racine", (0, 3, Z))
    m.ajouter_os("Tete", "Corps", (0, 6, Z))
    m.ajouter_os("Antenne_D1", "Tete", (2, 11, Z + 4))
    m.ajouter_os("Lanterne", "Corps", (0, -1, Z))
    m.ajouter_os("Coque_Haut", "Lanterne", (0, -7, Z + 4))
    m.ajouter_os("Coque_Bas", "Lanterne", (0, -7, Z - 5))
    m.ajouter_os("Coque_D", "Lanterne", (5, -7, Z - .5))
    m.ajouter_os("Elytre_D", "Corps", (1.5, 3, Z + 4.5))
    m.ajouter_os("Aile_D", "Corps", (2, 1, Z + 3.5))

    m.bulle("Corps", (0, 3, Z), (4.6, 4.2, 4.4), "corps")
    m.bulle("Corps", (0, 5.5, Z + .8), (5.8, 1.7, 5.2), "collier", exposant=2.2)
    m.bulle("Tete", (0, 9, Z), (4.9, 3.8, 4.4), lambda x, y, z: "clair" if z < Z - 1.5 else "corps")
    _oeil(m, "Tete", (3.5, 11.6, Z + .8), (1.9, 1.6, 2.2))
    m.tige("Antenne_D1", [(2, 11, Z + 4), (4.5, 13, Z + 8), (7.5, 15, Z + 9)], .8, "sombre")
    m.bulle("Antenne_D1", (8, 15.4, Z + 9), (1.4, 1.4, 1.4), "lueur_lanterne")
    cz = Z - .5
    m.bulle("Lanterne", (0, -7, cz), (6, 6.8, 5.8),
            lambda x, y, z: "lueur_coeur" if (abs(x) + abs(z - cz)) < 3 else "lueur_lanterne", exposant=2.2)

    def coque(x, y, z):
        r = (abs(x) / 7.3) ** 2.2 + (abs(y + 7) / 7.6) ** 2.2 + (abs(z - cz) / 7.1) ** 2.2
        return r <= 1 and y < 0 and int(-y + 20) % 5 < 2
    for os, zone in (("Coque_Haut", lambda x, z: z - cz > abs(x) + 2), ("Coque_Bas", lambda x, z: cz - z > abs(x) + 2),
                     ("Coque_D", lambda x, z: x > abs(z - cz) + 2)):
        m.remplir(os, (0, -7, cz), (8, 8, 8), lambda x, y, z: coque(x, y, z) and zone(x, z), "coque", ecraser=False)
    e = [(1, 4), (5, 5), (12, 3), (15, 0), (12, -2), (5, -1), (1, 0)]
    m.aile("Elytre_D", Z + 6, e, lambda x, y, z: "collier" if _bord(x, y, e) < 1.1 else "corps", .9)
    a = [(1, 2), (8, 1), (17, -2), (19, -6), (15, -9), (7, -6), (1, -2)]
    m.aile("Aile_D", Z + 4, a, lambda x, y, z: "nervure" if _bord(x, y, a) < 1.1 or int(x) % 5 == 0 else "aile")
    for n, y in enumerate((5, 3, 1), 1):
        m.ajouter_os(f"Patte_D{n}", "Corps", (2.5, y, Z - 3.5))
        m.tige(f"Patte_D{n}", [(2.5, y, Z - 3.5), (5, y, Z - 5.5), (4.5, y - 1, Z - 8.5)], .8, "sombre")
    if elite:
        for os, a, b in (("Coque_Haut", (0, -7, cz + 6), (0, -8, cz + 11)), ("Coque_Haut", (2.5, -11, cz + 5), (3.5, -13, cz + 9)),
                         ("Coque_D", (6, -7, cz), (11, -8, cz)), ("Coque_D", (5.5, -11, cz), (9.5, -14, cz)),
                         ("Coque_Bas", (0, -7, cz - 6), (0, -8, cz - 11))):
            m.tige(os, [a, b], [1.7, .7], lambda x, y, z: "lueur_lanterne" if math.dist((x, y, z), a) > 3 else "sombre")
        m.tige("Tete", [(2.5, 8, Z + 3.5), (4, 6.5, Z + 8)], [1.4, .7], "collier")
    return m.finir()


# --------------------------------------------------------------------------
def phalene(elite):
    m = Insecte({
        "velours": "#43257a", "velours2": "#5b35a0", "sombre": "#24123f", "noir": "#150a28",
        "fourrure": "#f3e6ff", "fourrure2": "#cdb0f2", "bord": "#ff8fdc", "reflet": "#ffffff",
        "corne": "#ffd98a", "lune": "#ffe9b0",
        "lueur_oeil": "#7af5ff", "lueur_lune": "#ffe27a", "lueur_rune": "#ff6be0",
    } if not elite else {
        "velours": "#5c1029", "velours2": "#86183a", "sombre": "#2c0817", "noir": "#19040d",
        "fourrure": "#3a2636", "fourrure2": "#251521", "bord": "#ff7a2e", "reflet": "#ffffff",
        "corne": "#e8dccb", "lune": "#ffb199",
        "lueur_oeil": "#ffd21f", "lueur_lune": "#ff2e3f", "lueur_rune": "#ff7a2e",
    }, .42)
    Z = 30
    m.ajouter_os("Corps", "Racine", (0, 1, Z))
    m.ajouter_os("Tete", "Corps", (0, 7, Z + 1))
    m.ajouter_os("Abdomen", "Corps", (0, -5, Z))
    m.ajouter_os("Abdomen2", "Abdomen", (0, -14, Z - 3))
    m.ajouter_os("Machoire_D", "Tete", (1.5, 14, Z - 2))
    m.ajouter_os("Antenne_D1", "Tete", (2.5, 12, Z + 5))
    m.ajouter_os("Aile_D1", "Corps", (4, 4, Z + 3.5))
    m.ajouter_os("Aile_D1b", "Aile_D1", (22, 6, Z + 3.5))
    m.ajouter_os("Aile_D2", "Corps", (4, -2, Z + 2.5))

    m.bulle("Corps", (0, 1, Z), (6.4, 7.4, 6.2), "velours")
    m.bulle("Corps", (0, 6, Z + .5), (7.6, 3.4, 7), lambda x, y, z: (
        "fourrure" if bruit(x, y, z) > .35 else "fourrure2"), exposant=2)
    for a in range(0, 360, 30):   # mèches du col
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        if c >= -.1:
            m.tige("Corps", [(c * 5.5, 6.5, Z + .5 + s * 5.5), (c * 9.2, 5, Z + .5 + s * 8.8)], [1.9, .8], "fourrure")
    m.bulle("Tete", (0, 11, Z + 1), (5.8, 4.4, 5), lambda x, y, z: "sombre" if z < Z - 1 else "velours2")
    _oeil(m, "Tete", (4.4, 13.6, Z + 1.8), (2.3, 2.2, 2.8))
    m.tige("Machoire_D", [(1.8, 14, Z - 2), (3.4, 16.5, Z - 3.5), (1.6, 18, Z - 6)], [1.4, 1.2, .7], "corne")
    # Antennes en plume
    axe = [(2.5, 12, Z + 5), (6, 15, Z + 11), (12, 17, Z + 15), (17, 16, Z + 16.5)]
    m.tige("Antenne_D1", axe, .8, "corne")
    for i in range(1, 11):
        t = i / 10 * 3
        a, b = axe[min(2, int(t))], axe[min(2, int(t)) + 1]
        f = t - min(2, int(t))
        p = [u + (v - u) * f for u, v in zip(a, b)]
        l = 5.2 * math.sin(math.pi * (.22 + i / 14))
        m.tige("Antenne_D1", [p, (p[0] + l * .25, p[1] + 1, p[2] - l)], .62, "bord", ecraser=False)
        m.tige("Antenne_D1", [p, (p[0] - l * .5, p[1] - .5, p[2] + l * .7)], .62, "bord", ecraser=False)
    anneaux = lambda x, y, z: "fourrure2" if int(-y + 40) % 5 == 0 else (
        "lueur_rune" if abs(x) < 1 and z > Z - 4 and int(-y + 40) % 5 in (2, 3) else "velours")
    m.tige("Abdomen", [(0, -5, Z), (0, -9, Z - .5), (0, -14, Z - 3)], [4, 5.4, 4.9], anneaux)
    m.tige("Abdomen2", [(0, -14, Z - 3), (0, -20, Z - 7), (0, -24, Z - 11)], [4.8, 3.6, 1.6], anneaux, ecraser=False)

    a1 = [(3, 7), (12, 14), (24, 20), (36, 23), (43, 22), (41, 16), (43, 11), (38, 6), (38, 1), (32, -2),
          (22, -3), (12, -2), (3, 0)]
    a2 = [(3, 0), (14, -2), (26, -3), (31, -7), (29, -13), (30, -18), (24, -20), (23, -27), (18, -31),
          (15, -24), (10, -20), (6, -12), (3, -6)]

    def motif(contour, oeil, r):
        def couleur(x, y, z):
            b = _bord(x, y, contour)
            d = math.dist((x, y), oeil)
            if d < r:   # lune en croissant au centre de l'aile
                if math.dist((x, y), (oeil[0] + r * .32, oeil[1] + r * .22)) < r * .55:
                    return "noir"
                return "lueur_lune" if d < r * .82 else "lune"
            if d < r + 1.6:
                return "noir"
            if b < 1.3:
                return "bord"
            if b < 2.6:
                return "sombre"
            if b < 4.2 and int((x + y) * .5) % 3 == 0:
                return "lueur_rune"
            ang = math.atan2(y - 2, x - 3)
            return "sombre" if abs(math.sin(ang * 9)) < .22 else ("velours2" if bruit(x, y, 5) > .55 else "velours")
        return couleur
    m.aile("Aile_D2", Z + 2, a2, motif(a2, (19, -12), 5), .7)
    m.aile(lambda x: "Aile_D1" if x < 22 else "Aile_D1b", Z + 3, a1, motif(a1, (29, 10), 6.2), .7)
    for n, y in enumerate((5, 1.5, -2), 1):
        m.ajouter_os(f"Patte_D{n}", "Corps", (3.5, y, Z - 5))
        m.tige(f"Patte_D{n}", [(3.5, y, Z - 5), (8, y + 1.5, Z - 7), (8.5, y, Z - 14)], [1.3, 1.1, .8],
               lambda x, yy, z: "corne" if z < Z - 11.5 else "sombre")
    if elite:
        for x, h, e in ((0, 9, 0), (3, 7, 3)):   # bois / cornes
            m.tige("Tete", [(x, 10, Z + 5), (x + e, 8, Z + 5 + h)], [1.7, .8], "corne")
        for y in (-1, -7, -12):
            os = "Corps" if y > -4 else "Abdomen"
            m.tige(os, [(0, y, Z + 3), (0, y - 3, Z + 10)], [1.9, .7],
                   lambda x, yy, z: "lueur_rune" if z > Z + 7 else "noir")
    else:
        m.tige("Tete", [(0, 11, Z + 5), (0, 10, Z + 9)], [1.6, .8], "lueur_lune")
    return m.finir()


ESPECES = {
    "Fourmi": (fourmi, "FourmiBraise"),
    "Scarabee": (scarabee, "ScarabeeCristal"),
    "Frelon": (frelon, "FrelonRoyal"),
    "Mante": (mante, "ManteOrchidee"),
    "Luciole": (luciole, "LucioleToxique"),
    "Phalene": (phalene, "PhaleneSang"),
}
