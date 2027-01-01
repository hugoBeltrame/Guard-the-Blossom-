"""Cinq boss, chacun avec sa forme « en furie » pour la deuxième moitié du combat.
Mêmes règles que especes.py, avec des blocs deux fois plus gros."""
import math

from especes import Insecte, _bord
from voxel import bruit


class Boss(Insecte):
    """Les gros membres sont taillés par tranches de `marche` blocs : l'aspect est
    plus massif et le modèle reste sous les 20 000 triangles de Roblox."""
    marche = 3

    def tige(self, os, points, rayons, couleur, tranche=None, **kw):
        if not tranche:
            return super().tige(os, points, rayons, couleur, **kw)
        if not hasattr(rayons, "__len__"):
            rayons = [rayons] * len(points)
        for a, b, ra, rb in zip(points, points[1:], rayons, rayons[1:]):
            axe = max(range(3), key=lambda i: abs(b[i] - a[i]))
            ab = [v - u for u, v in zip(a, b)]
            l2 = sum(v * v for v in ab)

            def test(*p):
                p = list(p)
                p[axe] = (math.floor(p[axe] / tranche) + .5) * tranche
                t = min(1, max(0, sum((q - u) * v for q, u, v in zip(p, a, ab)) / l2))
                d = [abs(q - u - v * t) for q, u, v in zip(p, a, ab)]
                r = ra + (rb - ra) * t
                d[axe] = max(0, d[axe] - tranche * .4)
                return sum(v * v for v in d) <= r * r
            r = max(ra, rb)
            self.remplir(os, [(u + v) / 2 for u, v in zip(a, b)], [abs(v) / 2 + r + tranche / 2 for v in ab], test, couleur, **kw)

    def patte(self, num, hanche, genou, pied, couleur, bout, r=1.0, parent="Corps"):
        nom = f"Patte_D{num}"
        self.pattes[nom] = (hanche, genou, pied)
        self.ajouter_os(nom + "_Haut", parent, hanche)
        self.ajouter_os(nom + "_Bas", nom + "_Haut", genou)
        teinte = couleur if callable(couleur) else lambda x, y, z: couleur
        self.tige(nom + "_Haut", [hanche, genou], [r, r * 1.15], teinte, self.marche, ecraser=False)
        self.tige(nom + "_Bas", [genou, pied], [r * 1.1, r * .75],
                  lambda x, y, z: None if z < 0 else bout if z < genou[2] * .33 else teinte(x, y, z), self.marche, ecraser=False)


def _oeil_boss(m, os, centre, rayons, sourcil="noir", trait=1.3):
    """Oeil fâché : pupille, reflet et sourcil suivent la taille de l'oeil."""
    cx, cy, cz = centre
    rx, ry, rz = rayons
    m.bulle(os, centre, rayons, "lueur_oeil", exposant=3)
    ici = lambda x, y, z: abs(x - cx) <= rx and abs(z - cz) <= rz and y > cy
    m.peindre(lambda x, y, z: ici(x, y, z) and abs(x - cx + rx * .3) < rx * .32 and abs(z - cz + .4) < rz * .62, "noir", os)
    m.peindre(lambda x, y, z: ici(x, y, z) and cx < x < cx + rx * .55 and z > cz + rz * .25, "reflet", os)
    m.tige(os, [(cx - rx - .5, cy + ry * .6, cz + rz * .7), (cx + rx, cy + ry * .3, cz + rz + 1.8)], trait, sourcil)


def _pique(m, os, base, bout, r, couleur, pointe, debut=.55):
    """Épine dont la pointe brille."""
    l = math.dist(base, bout)
    m.tige(os, [base, bout], [r, max(.7, r * .4)],
           lambda x, y, z: pointe if math.dist((x, y, z), base) > l * debut else couleur, 3)


def _fleur(u, v, r):
    """Vrai dans une fleur de cerisier à cinq pétales centrée en (0, 0)."""
    d = math.hypot(u, v)
    return d < r * (.5 + .5 * abs(math.cos(2.5 * (math.atan2(v, u) - math.pi / 2))) ** .6)


def _plaque(m, os, mini, maxi, couleur, pente=0, **kw):
    """Plaque d'armure suspendue ; `pente` l'écarte vers l'extérieur en descendant."""
    (x0, y0, z0), (x1, y1, z1) = mini, maxi
    l = abs(pente) * (z1 - z0)
    m.remplir(os, ((x0 + x1 + l) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ((x1 - x0 + l) / 2, (y1 - y0) / 2, (z1 - z0) / 2),
              lambda x, y, z: x0 <= x - pente * (z1 - z) <= x1 and y0 <= y <= y1 and z0 <= z <= z1, couleur, **kw)


# -- Reine de la ruche -------------------------------------------------------
def reine(furie):
    m = Boss({
        "corps": "#5a2c18", "poil": "#ffc53d", "poil2": "#ff9f1c", "sombre": "#34170f", "noir": "#1e0d0b",
        "cire": "#d98a1a", "miel": "#8a4a12", "or": "#ffe07a", "aile": "#ffeec2", "nervure": "#f2ab3a",
        "reflet": "#ffffff", "lueur_oeil": "#ff5a8a", "lueur_miel": "#ffb81f", "lueur_joyau": "#ff5fd2",
    } if not furie else {
        "corps": "#2f1147", "poil": "#8b3fd6", "poil2": "#5d22a3", "sombre": "#1d0a30", "noir": "#10051c",
        "cire": "#3b1d63", "miel": "#1f0f38", "or": "#c9ff6a", "aile": "#d7b8ff", "nervure": "#7bff4a",
        "reflet": "#ffffff", "lueur_oeil": "#c9ff3a", "lueur_miel": "#7bff3a", "lueur_joyau": "#c9ff3a",
    }, .5)
    Z = 42
    m.ajouter_os("Corps", "Racine", (0, 0, Z))
    m.ajouter_os("Tete", "Corps", (0, 10, Z + 2))
    m.ajouter_os("Machoire_D", "Tete", (3, 23, Z - 4))
    m.ajouter_os("Antenne_D1", "Tete", (5, 20, Z + 9))
    m.ajouter_os("Antenne_D2", "Antenne_D1", (11, 24, Z + 19))
    m.ajouter_os("Abdomen", "Corps", (0, -8, Z - 2))
    m.ajouter_os("Abdomen2", "Abdomen", (0, -21, Z - 13))
    m.ajouter_os("Dard", "Abdomen2", (0, -28, Z - 25))
    m.ajouter_os("Aile_D1", "Corps", (6, 4, Z + 9))
    m.ajouter_os("Aile_D2", "Corps", (6, -3, Z + 7))

    fourrure = lambda x, y, z: "poil" if bruit(x, y, z, 1) > .45 else "poil2"
    m.bulle("Corps", (0, 0, Z), (11, 10.5, 10), lambda x, y, z: "corps" if z < Z - 5 or abs(y + 1) < 2 else fourrure(x, y, z))
    m.bulle("Corps", (0, 8.5, Z + 1), (13, 4, 11.5), lambda x, y, z: "or" if bruit(x, y, z, 2) > .5 else "poil", exposant=2.1)
    m.bulle("Tete", (0, 17, Z + 2), (10.5, 8, 9.5), lambda x, y, z: "sombre" if z > Z + 7 or abs(x) < 1.5 and z > Z else (
        "poil2" if z < Z - 3 else "corps"))
    _oeil_boss(m, "Tete", (7.5, 22.4, Z + 3.2), (4, 3.4, 5), "noir")
    m.tige("Machoire_D", [(3, 23, Z - 4), (6, 27, Z - 6), (2, 30, Z - 8)], [2.6, 2.2, 1.2], "or")
    m.tige("Antenne_D1", [(5, 20, Z + 9), (11, 24, Z + 19)], [1.6, 1.4], "sombre")
    m.tige("Antenne_D2", [(11, 24, Z + 19), (17, 33, Z + 21)], [1.4, 1.4], "sombre", ecraser=False)
    m.bulle("Antenne_D2", (17.5, 34, Z + 21), (2.8, 2.8, 2.8), "lueur_joyau")
    # Couronne
    anneau = lambda x, y: math.hypot(x / 8.5, (y - 15) / 7)
    m.remplir("Tete", (0, 15, Z + 12), (9, 8, 3), lambda x, y, z: .74 < anneau(x, y) <= 1 and Z + 9 < z < Z + 14, "or")
    for a in (90, 38, -14, -60, -90):
        x, y = 7.4 * math.cos(math.radians(a)), 15 + 6 * math.sin(math.radians(a))
        h = 11 if a == 90 else 8
        m.tige("Tete", [(x, y, Z + 13), (x * 1.25, 15 + (y - 15) * 1.25, Z + 14 + h)], [1.9, .8], "or")
        m.bulle("Tete", (x * 1.06, 15 + (y - 15) * 1.1, Z + 13), (1.5, 1.5, 1.6), "lueur_joyau")

    # Ruche : des alvéoles en quinconce autour de l'axe de l'abdomen
    a, b = (0, -8, Z - 2), (0, -29, Z - 27)
    long = math.dist(a, b)
    dy, dz = (b[1] - a[1]) / long, (b[2] - a[2]) / long

    def alveoles(x, y, z):
        s = (y - a[1]) * dy + (z - a[2]) * dz
        w = -(y - a[1]) * dz + (z - a[2]) * dy
        rang = math.floor(s / 4.6)
        tour = (math.atan2(x, w) / math.tau * 16 + (rang % 2) * .5)
        case = abs(tour - math.floor(tour) - .5)
        if s % 4.6 < 1.1 or case > .38 or s < 3:
            return "cire"
        return "lueur_miel" if bruit(math.floor(tour) % 16, rang, 3, 5) > (.25 if furie else .5) else "miel"
    pts = [(0, a[1] + dy * long * f, a[2] + dz * long * f) for f in (0, .2, .5, .8, 1)]
    m.tige("Abdomen", pts[:3], [6, 12.5, 14.5], alveoles, ecraser=False)
    m.tige("Abdomen2", pts[2:], [14.5, 11.5, 5.5], alveoles, ecraser=False)
    m.tige("Dard", [(0, -28, Z - 27), (0, -28, Z - 33), (0, -25, Z - 39)] if furie else
           [(0, -28, Z - 27), (0, -28, Z - 32), (0, -26, Z - 36)], [3.6, 2.6, .8],
           lambda x, y, z: "lueur_joyau" if z < Z - 32 else "sombre", ecraser=False)
    for x, y, z, l in ((8, -14, Z - 17, 6), (4, -9, Z - 14, 5)):       # coulures de miel
        m.tige("Abdomen", [(x, y, z), (x, y, z - l)], [1.7, 1.5], "lueur_miel", ecraser=False)

    a1 = [(5, 7), (20, 17), (40, 22), (54, 20), (59, 13), (57, 6), (46, 1), (28, -2), (5, 0)]
    a2 = [(5, 0), (22, -3), (38, -6), (45, -13), (42, -21), (31, -25), (18, -18), (5, -7)]
    for n, (z, c) in enumerate(((Z + 10, a1), (Z + 8, a2)), 1):
        def couleur(x, y, zz, c=c):
            if _bord(x, y, c) < 1.4:
                return "nervure"
            rang = math.floor(y / 6)
            u = (x + (rang % 2) * 4) % 8
            if y % 6 < 1 or u < 1:
                return "nervure"
            return "lueur_miel" if x > 36 and bruit((x + (rang % 2) * 4) // 8, rang, n) > .55 else "aile"
        m.aile(f"Aile_D{n}", z, c, couleur, .6)
    for n, y in enumerate((5, 0, -5), 1):
        m.ajouter_os(f"Patte_D{n}", "Corps", (6, y, Z - 7))
        m.tige(f"Patte_D{n}", [(6, y, Z - 7), (14, y + 2, Z - 10), (14, y + 1, Z - 21)], [2.2, 2, 1.3],
               lambda x, yy, z: "poil2" if z < Z - 16 else "sombre")
    if furie:
        for y, h in ((4, 9), (-3, 10)):
            _pique(m, "Corps", (5, y, Z + 8), (9, y - 5, Z + 9 + h), 2.6, "noir", "lueur_miel")
        for f, k in ((.25, 12), (.48, 14)):
            y, z = a[1] + dy * long * f, a[2] + dz * long * f
            _pique(m, "Abdomen", (4, y - k * .6, z + k * .6), (7, y - k * 1.15, z + k * 1.1), 2.6, "noir", "lueur_miel")
    return m.finir()


# -- Colosse des racines -------------------------------------------------------
def colosse(furie):
    m = Boss({
        "corps": "#54614f", "clair": "#73836a", "sombre": "#3a4438", "noir": "#1d231f", "roche": "#8b8f93",
        "roche2": "#a7abad", "roche3": "#6b7076", "mousse": "#6fd12c", "mousse2": "#4fae22", "tronc": "#5a4438",
        "corne": "#d8c9a4", "corne2": "#a08e6c", "reflet": "#ffffff", "feuille": "#a39aa8", "feuille2": "#c3bac6",
        "lueur_oeil": "#ffc93a", "lueur_fissure": "#c86bff", "lueur_fleur": "#ff8fe6",
    } if not furie else {
        "corps": "#33222a", "clair": "#4c323a", "sombre": "#22161d", "noir": "#120b10", "roche": "#3d3038",
        "roche2": "#54434c", "roche3": "#2a2028", "mousse": "#5c2a2a", "mousse2": "#442025", "tronc": "#1e1216",
        "corne": "#ff9a2e", "corne2": "#6b2b22", "reflet": "#ffffff", "feuille": "#d62f1f", "feuille2": "#ff5a1f",
        "lueur_oeil": "#ff4a1f", "lueur_fissure": "#ff7a1a", "lueur_fleur": "#ffd23a",
    }, .6)
    m.ajouter_os("Corps", "Racine", (0, -4, 18))
    m.ajouter_os("Tete", "Corps", (0, 17, 17))
    m.ajouter_os("Machoire_D", "Tete", (5, 32, 11))
    m.ajouter_os("Arbre", "Corps", (0, -8, 40))
    m.ajouter_os("Arbre2", "Arbre", (0, -8, 55))

    m.bulle("Corps", (0, -4, 17), (18, 23, 9.5), lambda x, y, z: "sombre" if int(y + 80) % 7 < 2 else "corps", exposant=2.8)
    creux = lambda x, y, z: abs(math.sin(x * .32 + math.sin(y * .21) * 1.8 + z * .35)) < (.17 if furie else .09)

    def falaise(x, y, z):
        """Carapace de roche en terrasses de quatre blocs."""
        e = math.floor(z / 4) * 4
        b = 1 + .22 * (bruit(math.floor(x / 5), math.floor(y / 5), e, 9) - .5)
        return abs(x / 20.5) ** 2.6 + abs((y + 5) / 25) ** 2.6 + abs((e - 14) / 27) ** 2.1 <= b and z > 15

    def roche(x, y, z):
        if creux(x, y, z) and z < 38:
            return "lueur_fissure"
        return ("roche", "roche2", "roche3", "roche")[int(bruit(math.floor(x / 3), math.floor(y / 3), math.floor(z / 4), 4) * 3.99)]
    m.remplir("Corps", (0, -5, 28), (24, 29, 15), falaise, roche)
    m.surface("Corps", lambda x, y, z: z > 20 and falaise(x, y, z) and not falaise(x, y, z + 1) and bruit(x // 4, y // 4, 1, 6) > .22,
              lambda x, y, z: "mousse" if bruit(x, y, 2) > .4 else "mousse2")
    # Cerisier volé, gris et presque mort
    m.tige("Arbre", [(0, -8, 38), (0, -9, 46), (0, -8, 56)], [4.6, 3.4, 3], "tronc", ecraser=False)
    for x, y in ((5, -4), (5, -13), (1, -2)):
        m.tige("Arbre", [(x * .3, -8 + (y + 8) * .3, 42), (x, y, 38)], [2, 1.4], "tronc", ecraser=False)
    branches = [((0, -8, 55), (9, -4, 63), (15, -2, 67)), ((0, -8, 56), (6, -14, 65), (11, -19, 69)), ((0, -8, 56), (0, -6, 68), (0, -4, 74))]
    for br in branches:
        m.tige("Arbre2", list(br), [2.6, 1.9, 1.4], "tronc", ecraser=False)
    feuillage = lambda x, y, z: ("lueur_fleur" if bruit(x // 2, y // 2, z // 2, 8) > (.8 if furie else .9) else
                                 "feuille" if bruit(x // 2, y // 2, z // 2, 3) > .45 else "feuille2")
    for (x, y, z), r in (((16, -1, 69), 6.5), ((11.5, -19, 71), 6), ((0, -3, 76), 7.5), ((5, -11, 73), 5.5)):
        q = lambda v: math.floor(v / 2) * 2 + 1
        m.remplir("Arbre2", (x, y, z), (r, r, r * .7), lambda a, b, c: (
            ((q(a) - x) / r) ** 2 + ((q(b) - y) / r) ** 2 + ((q(c) - z) / (r * .7)) ** 2 <= 1
            and bruit(a // 2, b // 2, c // 2, 12) > .12), feuillage, ecraser=False)
    # Tête basse et grande corne fourchue
    m.bulle("Tete", (0, 25, 17), (12, 10, 9), lambda x, y, z: "sombre" if z < 12 else (
        "roche2" if z > 23 else "clair" if bruit(x // 2, y // 2, z // 2, 2) > .7 else "corps"), exposant=2.8)
    m.bulle("Tete", (0, 21, 24), (9, 8, 5), roche, exposant=3)
    _oeil_boss(m, "Tete", (8.4, 32.6, 18.5), (3, 2.8, 3.4), "roche3")
    corne = lambda x, y, z: "lueur_fissure" if furie and (z > 40 or creux(x, y, z)) else ("corne" if z > 25 else "corne2")
    m.tige("Tete", [(0, 32, 20), (0, 43, 23), (0, 51, 32), (0, 52, 42)], [5.4, 4.6, 3.6, 2.6], corne, 2)
    m.tige("Tete", [(0, 52, 39), (5, 54, 45), (7, 53, 51)], [2.6, 2.2, 1], corne)
    m.tige("Tete", [(8, 23, 25), (15, 25, 31), (16, 30, 38)], [3, 2.4, 1], corne)
    m.tige("Machoire_D", [(5, 32, 11), (10, 39, 9), (6, 45, 8.5), (2, 46, 8.5)], [3.2, 3, 2.2, 1.2], "corne2")
    for n, (y, yg, yp) in enumerate([(9, 15, 19), (-6, -6, -6), (-19, -27, -32)], 1):
        m.patte(n, (14, y, 17), (27, yg, 24), (32, yp, 3.4), lambda x, yy, z: "lueur_fissure" if furie and creux(x, yy, z) else (
            "roche" if z > 21 else "corps"), "sombre", 4.2)
        m.tige(f"Patte_D{n}_Bas", [(31, yp + 1, 2.6), (34, yp + 5, 2)], [2.8, 1.8], "corne2", ecraser=False)
        if furie:
            _pique(m, f"Patte_D{n}_Haut", (25, yg, 26), (30, yg - 2, 35), 3, "noir", "lueur_fissure")
    if furie:
        for x, y, z, h in ((14, 2, 29, 12), (17, -9, 27, 11), (13, -20, 27, 12)):
            _pique(m, "Corps", (x, y, z), (x + 6, y - 3, z + h), 3.6, "roche3", "lueur_fissure", .45)
    return m.finir()


# -- Tisseuse aux mille fils ---------------------------------------------------
def tisseuse(furie):
    m = Boss({
        "corps": "#4a1f3d", "clair": "#7c3a63", "sombre": "#2e1227", "noir": "#170812", "masque": "#fff1e0",
        "rouge": "#e0244a", "soie": "#c42a55", "soie2": "#a51d47", "or": "#ffcb52", "crochet": "#f3dcae",
        "reflet": "#ffffff", "lueur_oeil": "#ffe14a", "lueur_fleur": "#ffb0e6", "lueur_oeuf": "#ffa63a",
    } if not furie else {
        "corps": "#1b1f45", "clair": "#343c80", "sombre": "#10132e", "noir": "#070817", "masque": "#cfe4ff",
        "rouge": "#4a2cff", "soie": "#23235a", "soie2": "#1a1946", "or": "#8f7bff", "crochet": "#9ff3ff",
        "reflet": "#ffffff", "lueur_oeil": "#ff3b6b", "lueur_fleur": "#3ff0ff", "lueur_oeuf": "#3ff0ff",
    }, .5)
    m.marche = 4
    m.ajouter_os("Corps", "Racine", (0, 4, 27))
    m.ajouter_os("Tete", "Corps", (0, 14, 28))
    m.ajouter_os("Machoire_D", "Tete", (3.5, 23, 21))
    m.ajouter_os("Palpe_D", "Corps", (8, 15, 24))
    m.ajouter_os("Abdomen", "Corps", (0, -7, 29))

    m.bulle("Corps", (0, 4, 27), (11.5, 13, 9), lambda x, y, z: "sombre" if z < 23 else (
        "or" if abs(abs(x) - 5 - (y - 4) * .25) < .8 and z > 32 else "corps"))
    m.boite("Corps", (-4, -10, 25), (4, -7, 33), "sombre")
    # Masque de théâtre : porcelaine, marques rouges, quatre petits yeux au front
    m.bulle("Tete", (0, 17, 29), (9.5, 7, 10), "sombre")

    def masque(x, y, z):
        if z < 24 and abs(x) < 4.5 and abs(z - 22.5) < 1.1:
            return "rouge"
        if abs(x) > 5 and z < 29 and (z + x * .8) % 4 < 1.6:
            return "rouge"
        if abs(x) < 1.2 and z > 34:
            return "rouge"
        return "masque"
    m.remplir("Tete", (0, 23, 28.5), (10, 5, 11), lambda x, y, z: y > 19 and (
        abs(x / 9.6) ** 2.4 + abs((y - 18) / 7) ** 2.4 + abs((z - 28.5) / (10.6 + (z < 28.5))) ** 2.4) <= 1, masque)
    _oeil_boss(m, "Tete", (4.8, 23.6, 29.4), (2.7, 2.4, 2.9), "noir", .8)
    for x, z in ((3.2, 35.6), (6.4, 34.6)):
        m.bulle("Tete", (x, 22.4, z), (1.3, 1.6, 1.3), "lueur_oeil")
    m.tige("Machoire_D", [(3.5, 23, 21), (6, 27, 17), (4.5, 28, 9)], [2.8, 2.4, 1],
           lambda x, y, z: "crochet" if z < 15.5 else "sombre")
    m.tige("Palpe_D", [(8, 15, 24), (14, 24, 27), (13, 31, 18)], [2, 2, 1.5], "clair", 2, ecraser=False)
    # Épingles à cheveux en éventail
    for a, l in ((90, 19), (66, 18), (42, 17), (18, 14)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        bout = (c * l * 1.05, 13, 33 + s * l)
        m.tige("Tete", [(c * 6, 15, 33 + s * 4), bout], [1.5, 1.1], "or")
        m.bulle("Tete", bout, (2.3, 1.8, 2.3), "lueur_fleur")
    m.bulle("Tete", (0, 14, 38), (6, 4.5, 4), "noir")

    # Abdomen drapé d'un kimono à fleurs de cerisier
    fleurs = [(0, 0, 7), (13, 7, 4.8), (9, -14, 5), (0, 17, 4.6), (22, -4, 4.6), (17, 20, 4.4), (0, -25, 4.6)]

    def kimono(x, y, z):
        if z < 25:
            return "sombre"
        if 25 <= z < 28:
            return "or"
        dx, dy, dz = x / 18, (y + 24) / 19, (z - 34) / 16      # carte posée sur l'arrondi
        d = math.hypot(dx, dy) or 1e-6
        k = math.atan2(d, dz) * 17 / d
        u, v = dx * k, dy * k
        for a, b, r in fleurs:
            if _fleur(u - a, v - b, r):
                return "or" if math.hypot(u - a, v - b) < r * .26 else "lueur_fleur"
        return "soie2" if int(z + 200) % 6 < 2 else "soie"
    m.bulle("Abdomen", (0, -24, 34), (18, 19, 16), kimono, exposant=2.2)
    m.bulle("Abdomen", (0, -9, 30), (6, 5, 6), "sombre", ecraser=False)
    m.tige("Abdomen", [(0, -41, 31), (0, -47, 28)], [3.6, 1.6], "crochet", ecraser=False)
    for x, y, r in ((5, -17, 5), (7, -27, 5.4), (3, -35, 4.2)):        # oeufs suspendus
        m.bulle("Abdomen", (x, y, 19), (r, r, r * 1.25), lambda a, b, c: "lueur_oeuf" if bruit(a // 2, b // 2, c // 2, 7) > .35 else "masque",
                ecraser=False)
    for n, (y, yg, yp, xg, xp) in enumerate([(12, 25, 40, 23, 34), (7, 11, 16, 30, 47), (1, -9, -14, 30, 47), (-4, -26, -42, 23, 36)], 1):
        m.patte(n, (9, y, 27), (xg, yg, 53), (xp, yp, 1.6),
                lambda x, yy, z: "or" if int(z) % 11 == 0 else ("rouge" if int(z) % 11 < 4 else "corps"), "noir", 2.3)
        m.bulle(f"Patte_D{n}_Haut", (xg, yg, 53), (3, 3, 3), "or", ecraser=False)
        if furie:
            _pique(m, f"Patte_D{n}_Haut", (xg, yg, 55), (xg + 3, yg, 66), 2.4, "noir", "lueur_fleur", .4)
    if furie:
        for y, h in ((-13, 11), (-24, 14), (-35, 11)):
            _pique(m, "Abdomen", (6, y, 46), (10, y - 4, 48 + h), 2.8, "noir", "lueur_fleur", .45)
        m.peindre(lambda x, y, z: abs(x) > 5 and z < 29 and y > 20 and (z + abs(x) * .8) % 4 < 1.6, "lueur_oeil", "Tete")
    return m.finir()


# -- Ver-lotus ---------------------------------------------------------------
TIGE = [(0, 0, 0), (0, -5, 10), (0, -8, 20), (0, -8, 30), (0, -4, 40), (0, 3, 48), (0, 11, 54)]
PETALES = {"Petale_H": 90, "Petale_D1": 30, "Petale_D2": -30, "Petale_B": -90}


def verlotus(furie):
    m = Boss({
        "corps": "#2f9c8f", "clair": "#b9f0c8", "sombre": "#1c6a68", "noir": "#0f3338", "epine": "#e9f7b0",
        "petale": "#ff8fd0", "petale2": "#ff5fb4", "petale3": "#ffd0ee", "chair": "#a3215f", "dent": "#fff6d8",
        "terre": "#8a5233", "terre2": "#6d3f28", "terre3": "#a7693f", "herbe": "#55c81f", "reflet": "#ffffff",
        "lueur_oeil": "#ffe44a", "lueur_gorge": "#ffb52e", "lueur_ligne": "#6bffd2",
    } if not furie else {
        "corps": "#5a1440", "clair": "#e0567a", "sombre": "#3a0c2e", "noir": "#1c0518", "epine": "#2a0a20",
        "petale": "#8f0f2c", "petale2": "#5f0a24", "petale3": "#ff3b3b", "chair": "#ff7a1f", "dent": "#fff0a8",
        "terre": "#5b3434", "terre2": "#432527", "terre3": "#7a4540", "herbe": "#8a4a2a", "reflet": "#ffffff",
        "lueur_oeil": "#ffd21f", "lueur_gorge": "#ffe14a", "lueur_ligne": "#ff7a1f",
    }, .6)
    noms = ["Corps", "Anneau1", "Anneau2", "Anneau3", "Anneau4", "Anneau5"]
    m.ajouter_os("Terre", "Racine", (0, 0, 0))
    parent = "Racine"
    for os, tete in zip(noms, TIGE):
        m.ajouter_os(os, parent, tete)
        parent = os
    m.ajouter_os("Tete", "Anneau5", TIGE[6])
    m.ajouter_os("Langue", "Tete", (0, 22, 57))
    for nom, a in PETALES.items():
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.ajouter_os(nom, "Tete", (9 * c if abs(c) > .01 else 0, 23, 58 + 9 * s))

    # Monticule de terre soulevée
    def tas(x, y, z):
        x, y = (math.floor(x / 3) + .5) * 3, (math.floor(y / 3) + .5) * 3
        z = math.floor(z / 2) * 2 + 1
        d = math.hypot(x, y * .92)
        b = bruit(math.floor(x / 3), math.floor(y / 3), 0, 11)
        return 9 < d < 19 + 4 * b and z < (1 - abs(d - 13.5) / (6 + 4 * b)) * (5 + 5 * b)
    m.remplir("Terre", (0, 0, 4), (25, 26, 7), lambda x, y, z: z > 0 and tas(x, y, z),
              lambda x, y, z: "herbe" if z > 3 and bruit(x // 3, y // 3, 1, 5) > .72 else
              ("terre", "terre2", "terre3")[int(bruit(x // 2, y // 2, z // 2, 3) * 2.99)])
    for x, y, h in ((17, 9, 9), (19, -8, 7), (9, 18, 7)):        # racines arrachées
        m.tige("Terre", [(x * .8, y * .8, 1), (x, y, h), (x * 1.25, y * 1.25, h * .6)], [1.8, 1.5, 1], "terre2")

    def anneau(a, b):
        def couleur(x, y, z):
            f = ((y - a[1]) * (b[1] - a[1]) + (z - a[2]) * (b[2] - a[2])) / math.dist(a, b) ** 2
            milieu = a[1] + (b[1] - a[1]) * f
            if f < .16 or f > .95:
                return "noir" if furie else "sombre"
            if y > milieu + 3.6 and abs(x) < 6.5:
                return "clair" if f > .34 else "corps"
            if abs(abs(x) - 7.5) < 1.1 and .35 < f < .8:
                return "lueur_ligne"
            return "sombre" if bruit(x // 2, y // 2, z // 2, 6) > .8 else "corps"
        return couleur
    for i, os in enumerate(noms):
        a, b = TIGE[i], TIGE[i + 1]
        r = 9.4 - i * .35
        if i == 0:
            m.tige(os, [(0, 2, -9), a], [r, r], "sombre", 3)
        m.tige(os, [a, b], [r, r - .2], anneau(a, b), 3, ecraser=False)
        c = [(u + v) / 2 for u, v in zip(a, b)]
        if i:
            m.tige(os, [(7, c[1] + 4, c[2]), (12, c[1] + 9, c[2] - 1), (10, c[1] + 13, c[2] - 3)], [2, 1.7, .9], "epine", ecraser=False)
            if furie:
                _pique(m, os, (4, c[1] - 7, c[2]), (7, c[1] - 17, c[2] + 6), 2.6, "epine", "lueur_ligne", .4)
            else:       # feuilles le long du dos
                m.tige(os, [(4, c[1] - 7, c[2]), (8, c[1] - 13, c[2] + 3)], [2.2, 1], "corps", ecraser=False)
    # Tête : une fleur fermée dont les pétales sont des mâchoires
    m.bulle("Tete", (0, 17, 58), (10, 8, 10), lambda x, y, z: "clair" if z < 51 else (
        "sombre" if bruit(x // 2, y // 2, z // 2, 6) > .8 else "corps"), exposant=2.6, ecraser=False)
    m.bulle("Tete", (0, 22.5, 58), (7, 2.6, 7), lambda x, y, z: "lueur_gorge" if math.hypot(x, z - 58) < 5 else "chair")
    _oeil_boss(m, "Tete", (9.4, 19.5, 64), (3, 3.4, 3.4), "noir")
    m.tige("Langue", [(0, 23, 57), (0, 30, 56), (0, 36, 57)], [2.2, 1.8, 1.6], "chair")
    m.bulle("Langue", (0, 37, 57), (2.4, 2.6, 2.4), "lueur_gorge")
    
    def R(s):       # profil du bouton, par tranches de deux blocs
        s = math.floor(s * 14) / 14
        return 10.2 * (1 - s ** 1.9) * (1 + .3 * math.sin(math.pi * s)) + .9


    def ou(x, z):
        a = math.degrees(math.atan2(z - 58, x))
        return min(PETALES, key=lambda n: abs((a - PETALES[n] + 180) % 360 - 180))
    for nom, a0 in PETALES.items():
        def test(x, y, z, nom=nom):
            s = (y - 23) / 28
            return 0 <= s <= 1 and x > 0 and ou(x, z) == nom and R(s) - 2.6 < math.hypot(x, z - 58) <= R(s)

        def teinte(x, y, z, a0=a0):
            s, d = (y - 23) / 28, math.hypot(x, z - 58)
            ecart = abs((math.degrees(math.atan2(z - 58, x)) - a0 + 180) % 360 - 180)
            if d < R(s) - 1.3:
                return "dent" if ecart > 19 and int(y) % 4 < 2 else "chair"
            if furie and ecart < 3:
                return "lueur_ligne"
            return "petale3" if s > .78 or ecart < 4 else ("petale2" if ecart > 21 or s < .12 else "petale")
        m.remplir(nom, (6, 37, 58), (7, 15, 14), test, teinte, ecraser=False)
    for a in (75, 20, -25, -75):        # sépales derrière la fleur
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.tige("Tete", [(c * 9, 19, 58 + s * 9), (c * 17, 14, 58 + s * 17), (c * 20, 7, 58 + s * 20)], [3, 2.4, 1],
               lambda x, y, z: "lueur_ligne" if furie and y < 10 else ("noir" if furie else "herbe" if y > 11 else "corps"), ecraser=False)
    return m.finir()


# -- Shogun mante --------------------------------------------------------------
LAME = [(18.5, 29, 44), (18.5, 38, 45), (18.5, 48, 39), (18.5, 55, 28), (18.5, 57, 15)]


def shogun(furie):
    m = Boss({
        "corps": "#6cbf3a", "clair": "#b5ec5c", "sombre": "#3b7f2c", "noir": "#1a1420", "armure": "#a81f36",
        "armure2": "#7f1530", "lacet": "#ffd25a", "or": "#ffc53d", "or2": "#d18f1f", "acier": "#e8edf7",
        "acier2": "#a9b4cc", "tissu": "#fff0f7", "rose": "#ff7fc4", "reflet": "#ffffff",
        "lueur_oeil": "#ffef6b", "lueur_embleme": "#ff9be0", "lueur_lame": "#ff9be0",
    } if not furie else {
        "corps": "#4a4360", "clair": "#7d73a0", "sombre": "#2b2540", "noir": "#0d0a16", "armure": "#1d1a33",
        "armure2": "#141126", "lacet": "#ff3d6e", "or": "#ff5a4a", "or2": "#a8203c", "acier": "#ffb0d8",
        "acier2": "#ff4f9a", "tissu": "#2a1030", "rose": "#ff2f6a", "reflet": "#ffffff",
        "lueur_oeil": "#ff3b4a", "lueur_embleme": "#ff3d6e", "lueur_lame": "#ff3d8a",
    }, .5)
    m.ajouter_os("Corps", "Racine", (0, -2, 21))
    m.ajouter_os("Abdomen", "Corps", (0, -8, 21))
    m.ajouter_os("Abdomen2", "Abdomen", (0, -22, 21))
    m.ajouter_os("Thorax", "Corps", (0, 0, 24))
    m.ajouter_os("Tete", "Thorax", (0, 8, 44))
    m.ajouter_os("Machoire_D", "Tete", (2.5, 16, 44))
    m.ajouter_os("Epaule_D", "Thorax", (8, 5, 42))
    m.ajouter_os("Bras_D1", "Thorax", (7, 8, 38))
    m.ajouter_os("Bras_D2", "Bras_D1", (17, 16, 30))
    m.ajouter_os("Lame_D", "Bras_D2", (18.5, 28, 43))
    m.ajouter_os("Hampe_D", "Thorax", (5, -3, 38))
    m.ajouter_os("Drapeau_D", "Hampe_D", (10, -10, 74))

    lames = lambda x, y, z: "lacet" if int(z) % 4 == 0 else ("armure2" if int(z) % 4 == 1 else "armure")
    m.bulle("Corps", (0, -2, 21), (7.5, 9, 6.5), "corps")
    for x0, x1, y0, y1, p in ((0, 3.5, 6, 8, 0), (4.5, 7.5, 4, 6, .1), (7, 9, -3, 3, .28), (7, 9, -11, -5, .28)):      # jupe
        _plaque(m, "Corps", (x0, y0, 10), (x1, y1, 22), lames, p)
    m.remplir("Corps", (0, -2, 23), (9, 10, 2), lambda x, y, z: 21.5 < z < 25 and (x / 8.6) ** 2 + ((y + 2) / 9.6) ** 2 <= 1, "or")
    m.tige("Abdomen", [(0, -8, 21), (0, -15, 20), (0, -23, 21)], [6, 8, 7.4],
           lambda x, y, z: ("lacet" if int(-y) % 5 == 0 else "armure" if int(-y) % 5 < 3 else "armure2") if z > 22 else (
               "sombre" if int(-y) % 5 == 0 else "clair"), ecraser=False)
    m.tige("Abdomen2", [(0, -23, 21), (0, -32, 24), (0, -40, 30)], [7.2, 5.4, 1.8],
           lambda x, y, z: "sombre" if int(-y) % 5 == 0 else ("clair" if z < 19 else "corps"), ecraser=False)
    m.tige("Thorax", [(0, 0, 24), (0, 4, 33), (0, 7, 43)], [6, 5.4, 4.4], "corps", ecraser=False)

    def plastron(x, y, z):
        if y > 7 and _fleur(x, z - 34, 5):
            return "or" if math.hypot(x, z - 34) < 1.4 else "lueur_embleme"
        return "or" if z > 41 or z < 26.5 else lames(x, y, z)
    m.bulle("Thorax", (0, 4.5, 34), (9.5, 7.5, 9.5), plastron, exposant=3.2)
    _plaque(m, "Epaule_D", (8, -2, 28), (10.5, 12, 43), lambda x, y, z: "or" if z > 41.5 or z < 29 or y < -1 or y > 11 else lames(x, y, z), .42)
    # Tête en triangle, demi-masque et casque
    m.remplir("Tete", (0, 13, 50), (11, 6, 8), lambda x, y, z: (
        42.5 < z < 57 and abs(x) < 3 + (z - 42.5) * .52 and abs(y - 13) < 4 + (z - 42.5) * .15),
        lambda x, y, z: ("armure" if z > 45.5 else "or") if z < 49 else ("clair" if abs(x) < 1.6 else "corps"))
    m.peindre(lambda x, y, z: y > 15.5 and abs(z - 46.5) < .6 and abs(x) < 4 and int(abs(x)) % 2 == 0, "tissu", "Tete")
    _oeil_boss(m, "Tete", (7.4, 16.4, 52.6), (3.4, 3, 3.6), "noir")
    m.tige("Machoire_D", [(2.5, 17, 44), (4, 20, 42), (2, 21, 39.5)], [1.7, 1.5, .8], "or2")
    m.remplir("Tete", (0, 11, 60), (13, 11, 8), lambda x, y, z: z > 56 and (
        abs(x / 12) ** 2.3 + abs((y - 11) / 10.4) ** 2.3 + abs((z - 55.5) / 10.5) ** 2.3) <= 1,
        lambda x, y, z: "or" if z < 58 or int(abs(x)) % 4 == 0 and z > 59 else "armure")

    def nuque(x, y, z):        # couvre-nuque évasé
        r = math.hypot(x / (11.5 + (57 - z) * .55), (y - 11) / (10 + (57 - z) * .55))
        return 45 < z < 57 and y < 12.5 and .86 < r <= 1
    m.remplir("Tete", (0, 6, 51), (19, 13, 7), nuque, lames, ecraser=False)
    m.tige("Tete", [(2.5, 21, 59), (8, 22.5, 66), (13, 21, 74), (13.5, 19, 82)], [1.8, 2, 1.7, .8],
           lambda x, y, z: "lueur_embleme" if furie and z > 70 else "or")
    m.remplir("Tete", (0, 21.5, 62), (5, 1.6, 5), lambda x, y, z: 20.4 < y < 22.6 and _fleur(x, z - 62, 4.8),
              lambda x, y, z: "or" if math.hypot(x, z - 62) < 1.4 else "lueur_embleme")
    m.tige("Tete", [(0, 11, 65), (0, 10, 70)], [2, 1], "or")
    # Bras-lames
    m.tige("Bras_D1", [(7, 8, 38), (17, 16, 30)], [2.8, 3.4], "corps", ecraser=False)
    m.tige("Bras_D2", [(17, 16, 30), (18.5, 28, 43)], [3.8, 2.8],
           lambda x, y, z: "lacet" if int(z) % 4 == 0 else ("armure" if x > 17 or z > 38 else "corps"), ecraser=False)
    m.remplir("Lame_D", (18.5, 29, 44), (5, 3, 5), lambda x, y, z: abs(x - 18.5) < 4.2 and abs(z - 44) < 4.2 and 28 < y < 30.2, "or", ecraser=False)
    n = len(LAME) - 1
    for i, (a, b) in enumerate(zip(LAME, LAME[1:])):
        w0, w1 = 3.4 - i * .55, 3.4 - (i + 1) * .55

        def coupe(x, y, z, a=a, b=b, w0=w0, w1=w1):
            dy, dz = b[1] - a[1], b[2] - a[2]
            t = min(1, max(0, ((y - a[1]) * dy + (z - a[2]) * dz) / (dy * dy + dz * dz)))
            return abs(x - 18.5) < 1.1 and math.hypot(y - a[1] - dy * t, z - a[2] - dz * t) <= w0 + (w1 - w0) * t

        def fil(x, y, z, a=a, b=b):     # tranchant à l'intérieur de la courbe
            dy, dz = b[1] - a[1], b[2] - a[2]
            cote = ((y - a[1]) * dz - (z - a[2]) * dy) / math.hypot(dy, dz)
            return "lueur_lame" if cote < (-.2 if furie else -1.4) else ("acier2" if cote > 1.2 else "acier")
        c = [(u + v) / 2 for u, v in zip(a, b)]
        m.remplir("Lame_D", c, [1.5, abs(b[1] - a[1]) / 2 + 4, abs(b[2] - a[2]) / 2 + 4], coupe, fil, ecraser=False)
    # Étendards dans le dos
    m.tige("Hampe_D", [(5, -3, 36), (10, -10, 78)], [1.6, 1.2], "noir", ecraser=False)
    m.bulle("Hampe_D", (10, -10, 79), (2, 2, 2), "or")

    def etendard(x, y, z):
        if _fleur(x - 17.5, z - 63, 5.6):
            return "or" if math.hypot(x - 17.5, z - 63) < 1.6 else ("lueur_embleme" if furie else "armure")
        return "rose" if z > 73 or z < 50 or x > 23.4 else "tissu"
    m.remplir("Drapeau_D", (17, -10.5, 61), (8, .4, 16), lambda x, y, z: -11 < y < -10 and 11 < x < 25 and
              46 + (3 if int(x) % 6 < 3 else 0) < z < 76, etendard, ecraser=False)
    m.minces["Drapeau_D"] = (1, .6, -10.5)
    for num, (y, yg, yp) in enumerate([(2, 9, 14), (-7, -16, -24)], 1):
        m.patte(num, (5.5, y, 20), (18, yg, 31), (27, yp, 1.6), "corps", "sombre", 2.2)
        gx, gy = 13, (y + 2 * yg) / 3
        m.bulle(f"Patte_D{num}_Haut", (gx, gy, 30), (3.6, 3.6, 3), lambda x, yy, z: "or" if z < 28.6 else "armure")
        if furie:
            _pique(m, f"Patte_D{num}_Haut", (18, yg, 32), (22, yg, 41), 2.2, "noir", "lueur_lame", .4)
    if furie:
        for z, y in ((40, -4), (32, -7)):
            _pique(m, "Thorax", (3, y + 4, z), (6, y - 8, z + 5), 2.4, "noir", "lueur_lame", .45)
        m.peindre(lambda x, y, z: z < 49 and y > 16 and (z + abs(x)) % 4 < 1.2, "lueur_oeil", "Tete")
    return m.finir()


ESPECES = {
    "Reine": (reine, "ReineFurie"),
    "Colosse": (colosse, "ColosseFurie"),
    "Tisseuse": (tisseuse, "TisseuseFurie"),
    "VerLotus": (verlotus, "VerLotusFurie"),
    "Shogun": (shogun, "ShogunFurie"),
}
