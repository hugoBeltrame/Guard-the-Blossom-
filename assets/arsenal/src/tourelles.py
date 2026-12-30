"""Douze tourelles végétales, chacune avec une version améliorée.

Squelette commun : Racine > Socle > Tourelle (tourne sur Z pour viser) > Canon (se lève sur X).
Elles visent vers +Y et tiennent sur une case de 8 studs.
"""
import math

from base import (Objet, bambou, bois, bruit, corde, jade, lianes, melange, or_, pierre, rose, violet)
from armes import cristal

T = .3
feu = melange(("lueur_braise", "lueur_or", "lueur_braise"))


def nouvelle(pivot_z, canon=(0, 0, None), taille=T):
    m = Objet(taille)
    m.joint("Socle", "Racine", (0, 0, 0))
    m.joint("Tourelle", "Socle", (0, 0, pivot_z))
    x, y, z = canon
    m.joint("Canon", "Tourelle", (x, y, pivot_z if z is None else z))
    return m


def rocher(m, r=10, h=4, herbe=True):
    """Socle de pierre moussue."""
    m.remplir("Socle", (0, 0, h / 2), (r + 1, r + 1, h / 2), lambda x, y, z: 0 < z < h - (bruit(x // 2, y // 2, 0, 3) > .7) and
              math.hypot(x, y) + bruit(x // 3, y // 3, 0, 5) * 2 < r + 1 - z * .3, pierre)
    if herbe:
        m.surface("Socle", lambda x, y, z: bruit(x // 2, y // 2, 1, 5) > .35, melange(("mousse", "mousse_s", "mousse", "feuille_c")))


def souche(m, r=8, h=6):
    """Socle en souche d'arbre avec ses racines."""
    m.cylindre("Socle", 0, h, r, bois(2, True), rayon2=r - 1)
    m.cylindre("Socle", h - 1, h, r - 1.5, lambda x, y, z: "coupe" if int(math.hypot(x, y)) % 2 else "bois_c")
    for a in range(6):
        c, s = math.cos(a * math.tau / 6 + .4), math.sin(a * math.tau / 6 + .4)
        m.tige("Socle", [(c * (r - 1), s * (r - 1), h * .55), (c * (r + 3), s * (r + 3), .8)], [2, 1.2], bois(2, True))
        m.touffe("Socle", (c * (r + 1.5), s * (r + 1.5), 1), (1.8, 1.8, 1.4), ("mousse", "mousse_s"), ecraser=False)


def petales(m, os, centre, rayon, n, largeur, noms, y=0, courbe=0.0, dedans_r=0):
    """Couronne de pétales face à +Y, chaque pétale est un os si `os` contient {}."""
    cx, cz = centre
    for i in range(n):
        a = i * math.tau / n + math.pi / 2
        nom = os.format(i + 1)
        if nom != os:
            m.joint(nom, m.infos.get("parent_petales", "Canon"), (cx + math.cos(a) * dedans_r, y, cz + math.sin(a) * dedans_r))
        col = noms[i % len(noms)]

        def test(x, yy, z, a=a):
            dx, dz = x - cx, z - cz
            r, t = dx * math.cos(a) + dz * math.sin(a), -dx * math.sin(a) + dz * math.cos(a)
            if not dedans_r - .5 < r < rayon:
                return False
            f = (r - dedans_r) / (rayon - dedans_r)
            return abs(t) < largeur * math.sin(math.pi * min(1, .22 + f * .8)) ** .6 and 0 <= yy - (y + courbe * f * f) < 1.5
        m.remplir(nom, (cx, y + courbe / 2, cz), (rayon, abs(courbe) + 2, rayon), test,
                  lambda x, yy, z, c=col: c if bruit(x // 1, 0, z // 1, 3) > .07 else noms[(noms.index(c) + 1) % len(noms)], ecraser=False)


def eclats(m, e, places, parent="Canon", nom="lueur_rose", toujours=False):
    for n, p in enumerate(places, 1):
        os = m.joint(f"Eclat{n}", parent, p)
        if e or toujours:
            m.bulle(os, p, (1.3, 1.3, 2.4), melange((nom, nom, "lueur_rose_c")), exposant=1.2)


# --------------------------------------------------------------------------
def baliste(e):
    m = nouvelle(10, (0, 0, 14))
    rocher(m, 10, 3)
    for a in range(3):
        c, s = math.cos(a * math.tau / 3 - math.pi / 2), math.sin(a * math.tau / 3 - math.pi / 2)
        m.tige("Socle", [(c * 8, s * 8, 2), (0, 0, 10)], 1.7, violet if e else bambou(2, 6))
    m.cylindre("Socle", 8, 10, 3.2, corde())
    m.cylindre("Tourelle", 10, 12, 4, "bois_s")
    for s in (-1, 1):
        m.boite("Tourelle", (s * 4 - 1, -3, 11), (s * 4 + 1, 3, 17), bois(2, True))
        m.fleur("Tourelle", (s * 5 - (s < 0), 0, 15), 0, s, True)
    m.boite("Canon", (-2, -14, 12), (2, 13, 16), violet if e else bois(1))
    m.boite("Canon", (-1, -11, 16), (1, 13, 17), "ecorce")
    for y in (-13, -4, 8):
        m.boite("Canon", (-3, y, 11), (3, y + 2, 17), or_ if e else corde())
    for s, n in ((1, "D"), (-1, "G")):
        br = m.joint(f"Branche_{n}", "Canon", (s * 2, 11, 14.5))
        m.tige(br, [(s * 2, 11, 14.5), (s * 8, 10, 14.5), (s * 14, 5, 14.5)], [2.5, 2, 1.3], rose if e else bambou(0, 6))
        m.touffe(br, (s * 7, 11, 15.5), (3, 2, 2.4), ("petale", "petale_c", "petale_s") if e else ("feuille", "feuille_c", "mousse"))
        co = m.joint(f"Corde_{n}", br, (s * 14, 4.5, 17.5))
        m.boite(co, (0 if s > 0 else -14, 4, 17), (14 if s > 0 else 0, 5, 18), "lueur_rose_c" if e else "ivoire")
    m.infos["arc"] = {"plan": "xy", "pivot": (2, 11), "bout": (14, 4.5), "tir": 13}
    f = m.joint("Fleche", "Canon", (0, 4.5, 17.5))
    m.boite(f, (-1, 5, 17), (1, 20, 19), "bois_c")
    m.plaque(f, [(-3, 19), (3, 19), (0, 26)], "lueur_violet" if e else "pierre_c", 1, axe=2, centre=18)
    m.plaque(f, [(-2.6, 5), (2.6, 5), (2.6, 8), (-2.6, 8)], "petale", .6, axe=2, centre=18.5)
    return m


def catapulte(e):
    m = nouvelle(3, (0, -2, 8))
    rocher(m, 9, 2)
    m.cylindre("Socle", 2, 3, 6, "bois_s")
    b = bois(1)
    for s in (-1, 1):
        m.boite("Tourelle", (s * 6 - 1, -12, 3), (s * 6 + 1, 11, 6), b)
        m.tige("Tourelle", [(s * 6, -4, 5), (s * 6, 4, 18)], 1.4, bois(2, True))
        m.tige("Tourelle", [(s * 6, 10, 5), (s * 6, 4, 18)], 1.4, bois(2, True))
        for y in (-9, 8):              # roues en rondelles
            m.cylindre("Tourelle", s * 8 - 1, s * 8 + 1, 4, lambda x, yy, z, y=y: "coupe" if int(math.hypot(yy - y, z - 4)) % 2 == 0
                       else "bois_s", 0, (y, 4))
    for y in (-11, 8):
        m.boite("Tourelle", (-6, y, 3), (6, y + 2, 5), bois(0))
    m.boite("Tourelle", (-7, 3, 16), (7, 6, 19), rose if e else corde(0))
    m.touffe("Tourelle", (-6, 4, 20), (2.6, 2.4, 2), ("petale", "petale_c") if e else ("feuille", "feuille_c"))
    m.touffe("Tourelle", (6, 4, 20), (2.6, 2.4, 2), ("petale", "petale_c") if e else ("feuille", "feuille_c"))
    m.tige("Canon", [(0, -2, 8), (0, -11, 13), (0, -17, 17)], [1.8, 1.6, 1.6], bois(2))
    m.boite("Canon", (-6, -3, 7), (6, -1, 9), or_ if e else corde(0))
    m.bulle("Canon", (0, -18, 18), (4.4, 4.4, 3), lambda x, y, z: "bois_s" if z < 19 else None)
    p = m.joint("Projectile", "Canon", (0, -18, 20))
    m.bulle(p, (0, -18, 21), (3.4, 3.4, 3.4), feu if e else (lambda x, y, z: "mousse" if z > 22.5 else pierre(x, y, z)))
    return m


def tournesol(e):
    m = nouvelle(4, (0, 0, 24))
    rocher(m, 9, 4)
    m.tige("Tourelle", [(0, 0, 3), (1, -1, 10), (-1, -1.5, 17), (0, 0, 24)], [2.2, 1.9, 1.7, 1.8], lianes)
    for n, s in enumerate((-1, 1), 1):
        f = m.joint(f"Feuille{n}", "Tourelle", (s, 0, 9 + n * 2))
        m.plaque(f, [(s, -1), (s * 5, -4), (s * 11, 0), (s * 5, 4), (s, 1)], lianes, 1, axe=2, centre=10 + n * 2)
    noms = ("lueur_or", "miel", "or_c") if not e else ("lueur_rose", "petale_c", "petale_s")
    m.cylindre("Canon", -1, 2, 6.2, lambda x, y, z: ("bois_s" if (int(x + 40) + int(z)) % 2 else "ecorce") if math.hypot(x, z - 24) > 3
               else ("lueur_or" if not e else "lueur_rose_c"), 1, (0, 24))
    m.cylindre("Canon", -3, -1, 4.5, lianes, 1, (0, 24))
    m.infos["parent_petales"] = "Canon"
    petales(m, "Petale{}", (0, 24), 13.5 if not e else 14.5, 10, 2.7, noms, 0, 2, 5.6)
    eclats(m, e, [(10, 3, 34), (-10, 3, 34), (0, 3, 40)])
    return m


def mortier(e):
    m = nouvelle(5, (0, 0, 12))
    souche(m, 8, 5)
    m.cylindre("Tourelle", 5, 14, 5, lambda x, y, z: "champi_c" if bruit(x // 1, y // 1, z // 3, 2) > .2 else "ivoire_s", rayon2=3.8)
    for a in range(10):                # collerette
        c, s = math.cos(a * math.tau / 10), math.sin(a * math.tau / 10)
        m.tige("Tourelle", [(c * 4, s * 4, 11), (c * 6.4, s * 6.4, 9)], 1, "ivoire_s")
    cap = ("champi", "champi_s") if not e else ("violet", "violet_s")

    def chapeau(x, y, z):
        r = math.hypot(x, y)
        return 13 < z and (r / 11.5) ** 2 + ((z - 13) / 10) ** 2 < 1 and not (r < 3.6 and z > 17)

    def teinte(x, y, z):
        if z < 14:
            return "ivoire_s" if int(math.atan2(y, x) * 8) % 2 else "champi_c"
        r = math.hypot(x, y)
        if r < 4.8 and z > 20:
            return "or" if e else "champi_c"
        for a, zz in ((.3, 17), (1.5, 18), (2.7, 17), (3.9, 18), (5.1, 17)):
            rr = 11 * math.sqrt(max(0, 1 - ((zz - 13) / 10) ** 2))
            if (x - rr * math.cos(a)) ** 2 + (y - rr * math.sin(a)) ** 2 + (z - zz) ** 2 < 7:
                return "lueur_cyan" if e else "champi_c"
        return cap[0] if bruit(x // 1, y // 1, z // 1, 4) > .25 else cap[1]
    m.remplir("Canon", (0, 0, 18), (12, 12, 6), chapeau, teinte)
    m.cylindre("Canon", 16, 18, 3.6, "noir")
    m.cylindre("Tourelle", 13, 16, 3.4, "champi_c")     # le pied coulisse dans le chapeau
    p = m.joint("Projectile", "Canon", (0, 0, 20))
    m.bulle(p, (0, 0, 20), (2.8, 2.8, 2.8), melange(("lueur_cyan", "lueur_violet")) if e else melange(("lueur_vert", "mousse")))
    for n, (x, y, h) in enumerate(((9, 6, 5), (-9, 5, 6), (8, -7, 4)), 1):   # petits champignons
        o = m.joint(f"Petit{n}", "Socle", (x, y, 0))
        m.cylindre(o, 0, h, 1.2, "champi_c", centre=(x, y))
        m.bulle(o, (x, y, h + .5), (2.6, 2.6, 1.8), "lueur_cyan" if e else "champi")
    return m


def crache_graines(e):
    """Fleur-trompette posée sur ses vrilles : elle souffle des graines en rafale."""
    m = nouvelle(3, (0, -2, 17))
    rocher(m, 9, 3)
    for a in range(6):
        c, s = math.cos(a * math.tau / 6), math.sin(a * math.tau / 6)
        m.tige("Socle", [(0, 0, 4), (c * 6, s * 6, 7), (c * 11, s * 11, 4)], [1.8, 2, .8], lianes)
    for s in (-1, 1):                  # deux tiges tressées
        m.tige("Tourelle", [(s * 2, 0, 3), (-s * 2, -2, 8), (s * 2, -3, 13), (0, -2, 17)], [1.7, 1.5, 1.4, 1.6], lianes if s > 0 else melange(("mousse", "mousse_s")))
    tube = ("miel", "or_c", "lueur_braise") if not e else ("violet", "violet_c", "lueur_cyan")
    m.remplir("Canon", (0, 3, 18), (9, 12, 9), lambda x, y, z: -8 < y < 14 and
              (0 if y < 2 else 2.6) <= math.hypot(x, z - 18) < 3 + max(0, (y + 2) / 16) ** 1.6 * 5,
              lambda x, y, z: tube[2] if y > 12 else tube[int(math.atan2(z - 18, x) * 12 / math.tau + 24) % 2])
    m.infos["parent_petales"] = "Canon"
    petales(m, "Canon", (0, 18), 11, 6, 3.4, ("petale", "petale_c") if not e else ("lueur_cyan", "violet_c"), 11, 2.5, 6)
    m.bulle("Canon", (0, -8, 18), (4.4, 4, 4.4), lianes)
    for n, a in enumerate((90, 210, 330), 1):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        f = m.joint(f"Feuille{n}", "Canon", (c * 3, -8, 18 + s * 3))
        m.tige(f, [(c * 3, -8, 18 + s * 3), (c * 7, -5, 18 + s * 7), (c * 10, -9, 18 + s * 10)], [1.9, 1.7, .7], rose if e else lianes)
    p = m.joint("Projectile", "Canon", (0, 9, 18))
    m.bulle(p, (0, 9, 18), (2, 2.4, 2), "lueur_rose" if e else "bois_s")
    return m


def totem(e):
    """Lanterne-totem : les lucioles enfermées envoient des éclairs."""
    m = nouvelle(5, (0, 0, 24))
    rocher(m, 9, 3)
    m.boite("Socle", (-5, -5, 2), (5, 5, 5), pierre)
    for k, (z, c) in enumerate(((5, "rouge"), (12, "tuile_c"))):
        m.boite("Tourelle", (-4, -4, z), (4, 4, z + 7), bois(2) if not e else violet)
        m.boite("Tourelle", (-5, -5, z + 6), (5, 5, z + 7), "or" if e else c)
        for s in (-1, 1):              # visage sculpté
            m.boite("Tourelle", (s * 2 - 1, 4, z + 3), (s * 2 + 1, 5, z + 5), "lueur_vert" if e else "lueur_or")
        m.boite("Tourelle", (-2, 4, z + 1), (2, 5, z + 2), "noir")
        m.boite("Tourelle", (-1, 4, z + 2), (1, 6, z + 4), "bois_c")
        for s in (-1, 1):
            m.plaque("Tourelle", [(s * 4, z + 2), (s * 9, z + 5), (s * 8, z + 1)] if k else [(s * 4, z + 4), (s * 7, z + 5), (s * 6, z + 1)], c, 1, axe=1)
    m.boite("Canon", (-4, -4, 20), (4, 4, 28), lambda x, y, z: "lueur_vert" if e else "lueur_or")
    for a in (-5, 4):
        for b in (-5, 4):
            m.boite("Canon", (a, b, 19), (a + 1, b + 1, 29), "tuile")
    m.boite("Canon", (-5, -5, 19), (5, 5, 20), "tuile")
    for k, r in enumerate((8, 6, 4, 2)):
        m.boite("Canon", (-r, -r, 28 + k), (r, r, 29 + k), "or" if k == 3 else ("tuile_c" if k % 2 else "tuile"))
    for a in (-8, 7):
        for b in (-8, 7):
            m.boite("Canon", (a, b, 29), (a + 1, b + 1, 31), "or")
    for n, (x, y, z) in enumerate(((9, 4, 25), (-9, -3, 27), (3, 9, 22), (-4, -9, 23)), 1):
        o = m.joint(f"Luciole{n}", "Tourelle", (0, 0, z))
        m.bulle(o, (x, y, z), (1.3, 1.3, 1.3), "lueur_vert" if e else "lueur_or")
        m.boite(o, (x - 2, y - .5, z + 1), (x + 2, y + .5, z + 2), "ivoire")
    return m


def ruche(e):
    m = nouvelle(20, (0, 0, 30))
    rocher(m, 9, 3)
    m.tige("Socle", [(-8, -4, 2), (-8, -4, 18), (-6, -3, 28), (0, 0, 32)], [2.6, 2.2, 1.9, 1.7], bois(2, True))
    m.tige("Socle", [(-8, -4, 14), (-12, -2, 20)], [1.6, 1], bois(2, True))
    m.touffe("Socle", (-8, -4, 31), (6.5, 6, 4), ("petale", "petale_c", "petale", "petale_s") if e else ("miel", "or", "lueur_or"))
    m.touffe("Socle", (-12, -2, 22), (3.2, 3.2, 2.4), ("petale", "petale_c") if e else ("miel", "or"))
    m.boite("Canon", (-1, -1, 26), (1, 1, 31), corde())

    def corps(x, y, z):
        f = (z - 9) / 18
        return 0 < f < 1 and math.hypot(x, y) < 8.2 * math.sin(math.pi * (.12 + f * .8)) ** .7 + (.8 if int(z) % 4 < 2 else 0) and \
            not (y > 4 and math.hypot(x, z - 16) < 2.6)
    noms = ("miel", "or", "miel_s") if not e else ("violet", "violet_c", "violet_s")
    m.remplir("Canon", (0, 0, 18), (10, 10, 10), corps, lambda x, y, z: noms[2] if int(z) % 4 > 1 else melange(noms[:2], 2)(x, y, z))
    m.cylindre("Canon", 3, 5, 2.8, "noir" if not e else "lueur_rose", 1, (0, 16))
    m.cylindre("Canon", 7, 9, 3.6, lambda x, y, z: "bois_s" if math.hypot(x, z - 16) > 2.4 else None, 1, (0, 16))
    for x, l in ((-4, 5), (3, 3), (0, 7)):
        m.boite("Canon", (x - 1, -2, 10 - l), (x + 1, 0, 12), "lueur_or")
    for n, (x, y, z) in enumerate(((11, 5, 20), (4, 12, 24), (10, -7, 14), (-3, 11, 12)), 1):   # abeilles amies
        o = m.joint(f"Abeille{n}", "Tourelle", (x, y, z))
        m.boite(o, (x - 1, y - 2, z - 1), (x + 1, y + 3, z + 1), lambda a, b, c, y=y: "noir" if int(b - y + 8) % 2 else ("lueur_rose" if e else "miel"))
        for s in (-1, 1):
            a = m.joint(f"Aile{n}{'D' if s > 0 else 'G'}", o, (x + s * .5, y, z + 1))
            m.plaque(a, [(x + (0 if s > 0 else -3), y - 1), (x + (3 if s > 0 else 0), y - 1), (x + (3 if s > 0 else 0), y + 1), (x + (0 if s > 0 else -3), y + 1)],
                     "blanc", .6, axe=2, centre=z + 1.5)
    return m


def cristal_sakura(e):
    m = nouvelle(6, (0, 0, 24))
    rocher(m, 9, 3)
    for k, r in enumerate((6, 5, 4)):
        m.boite("Socle", (-r, -r, 2 + k), (r, r, 3 + k), "tuile" if k % 2 else pierre)
    for a in range(4):
        c, s = math.cos(a * math.pi / 2 + math.pi / 4), math.sin(a * math.pi / 2 + math.pi / 4)
        m.tige("Tourelle", [(c * 5, s * 5, 5), (c * 9, s * 9, 12), (c * 7, s * 7, 19)], [2, 1.7, .9], or_ if e else bois(2, True))
        m.touffe("Tourelle", (c * 7.6, s * 7.6, 18), (2.3, 2.3, 2), ("petale", "petale_c", "petale_s"))
    noms = ("lueur_rose", "lueur_rose_c", "lueur_violet") if not e else ("lueur_cyan", "blanc", "lueur_violet")

    def gemme(x, y, z):
        h = (z - 24) / (13 if z > 24 else 9)
        return abs(x) + abs(y) * .9 < 6.8 * (1 - abs(h)) + .4 and abs(h) < 1
    m.remplir("Canon", (0, 0, 26), (7, 7, 13), gemme, lambda x, y, z: noms[int((x > 0) + (y > 0) + (z > 24)) % 3])
    eclats(m, e, [(11, 0, 24), (-11, 0, 26), (0, 11, 22), (0, -11, 27)], "Tourelle", noms[0], True)
    return m


def dionee(e):
    """Attrape-insectes au long cou : elle mord ce qui passe près d'elle."""
    m = nouvelle(3, (0, 5, 26))
    rocher(m, 9, 3)
    for a in range(7):
        c, s = math.cos(a * math.tau / 7 + .3), math.sin(a * math.tau / 7 + .3)
        m.tige("Socle", [(0, 0, 3), (c * 7, s * 7, 6), (c * 12, s * 12, 2.5)], [1.8, 2.2, .8], lianes)
    pts = [(0, 0, 3), (0, -4, 9), (0, -5, 15), (0, -2, 21), (0, 5, 26)]
    parent = "Tourelle"
    for i, (a, b) in enumerate(zip(pts, pts[1:]), 1):
        parent = m.joint(f"Cou{i}", parent, a)
        m.tige(parent, [a, b], [2.2, 2], lianes)
        if i > 1:
            m.tige(parent, [a, (a[0], a[1] - 3.5, a[2] + 1)], [1, .5], "ivoire")
    m.os["Canon"] = (parent, pts[-1])
    ordre = {k: m.os[k] for k in m.os if k != "Canon"}
    ordre["Canon"] = m.os["Canon"]
    m.os = ordre
    dehors = violet if e else melange(("mousse", "feuille_c", "mousse_s", "mousse"))
    dans = melange(("lueur_rose", "petale_s")) if e else melange(("champi", "petale_s", "champi"))
    m.bulle("Canon", (0, 6, 26), (3, 3, 3), dehors)
    for s, n in ((1, "Haut"), (-1, "Bas")):
        o = m.joint(f"Machoire_{n}", "Canon", (0, 7, 26))

        def test(x, y, z, s=s):
            h = (z - 26) * s
            return h > 0 and (x / 7.5) ** 2 + ((y - 15) / 9.5) ** 2 + (h / 6) ** 2 < 1 and \
                not (h < 2.4 and (x / 5.8) ** 2 + ((y - 15.5) / 7.8) ** 2 < 1)
        m.remplir(o, (0, 15, 26 + 3 * s), (8, 10, 4), test, lambda x, y, z, s=s: "petale_s" if (z - 26) * s < 1 else dehors(x, y, z))
        m.remplir(o, (0, 15, 26 + 2.5 * s), (6, 8, 1), lambda x, y, z, s=s: 2 < (z - 26) * s < 3 and (x / 6) ** 2 + ((y - 15.5) / 8) ** 2 < 1, dans)
        for a in range(7):             # dents
            t = math.radians(-10 + a * 200 / 6)
            x, y = 7 * math.cos(t), 15 + 9 * math.sin(t)
            m.boite(o, (math.floor(x), math.floor(y), 26 - (2 if s > 0 else 0)), (math.floor(x) + 1, math.floor(y) + 1, 26 + (0 if s > 0 else 2)), "ivoire")
        if s > 0:
            for k in (-1, 1):
                m.bulle(o, (k * 4.5, 12, 31), (1.6, 1.6, 1.6), "lueur_or")
                m.boite(o, (k * 4.5 - .5, 13, 30.4), (k * 4.5 + .5, 14, 31.6), "noir")
    m.fleur("Cou2", (0, -6, 16), 1, -1)
    return m


def moulin(e):
    """Moulin à vent : ses pales lancent des pétales tranchants."""
    m = nouvelle(4, (0, 4, 25))
    rocher(m, 9, 4)
    m.cylindre("Tourelle", 4, 25, 5.2, violet if e else bambou(2, 7), rayon2=3.4)
    for z in (9, 18):
        m.cylindre("Tourelle", z, z + 2, 5.6 - z * .06, or_ if e else corde())
    m.boite("Tourelle", (-2, 4, 5), (2, 6, 10), "bois_s")
    m.boite("Tourelle", (-1, 5, 6), (1, 6, 9), "lueur_or")
    for k, r in enumerate((6, 5, 4, 2)):
        m.boite("Tourelle", (-r, -r, 25 + k * 2), (r, r, 27 + k * 2), "tuile" if e else ("rouge" if k % 2 else "rouge_s"))
    m.boite("Tourelle", (-1, -1, 33), (1, 1, 36), "or")
    m.boite("Canon", (-1, 3, 24), (1, 9, 26), "bois_s")
    h = m.joint("Helice", "Canon", (0, 8, 25))
    n = 6 if e else 5
    m.infos["parent_petales"] = h
    petales(m, "Helice", (0, 25), 14, n, 4, ("petale", "petale_c", "petale_s") if not e else ("lueur_rose", "violet_c", "petale_c"), 7, -1.5, 2)
    m.cylindre(h, 6, 10, 2.4, "coeur", 1, (0, 25))
    eclats(m, True, [(12, 9, 34), (-12, 9, 32), (0, 9, 12)], "Tourelle", "lueur_rose" if e else "petale", True)
    return m


def lotus(e):
    """Lotus soigneur : il ne tire pas, il rend de la vie aux murs et à l'arbre."""
    m = nouvelle(5, (0, 0, 8))
    m.cylindre("Socle", 0, 3, 12, lambda x, y, z: "jade" if math.hypot(x, y) > 10.6 else ("jade_c" if abs(math.sin(4 * math.atan2(y, x))) < .16 or
               math.hypot(x, y) > 9.8 else jade(x, y, z)))
    m.cylindre("Socle", 3, 5, 5, lianes)
    for cou, n, r, h, noms in ((1, 8, 10, 6, ("petale_s", "petale")), (2, 6, 7.5, 10, ("petale", "petale_c"))):
        for i in range(n):
            a = i * math.tau / n + cou * .3
            c, s = math.cos(a), math.sin(a)
            o = m.joint(f"Petale{cou}_{i + 1}", "Tourelle", (c * 3, s * 3, 5))
            if e and cou == 2:
                noms = ("lueur_rose", "lueur_rose_c")

            def test(x, y, z, c=c, s=s, r=r, h=h):
                u, v = x * c + y * s, -x * s + y * c
                f = (u - 2.5) / (r - 2.5)
                return 0 < f < 1 and abs(v) < 3 * math.sin(math.pi * (.2 + .75 * f)) and 0 <= z - 5 - h * f * f < 1.8
            m.remplir(o, (c * r / 2, s * r / 2, 5 + h / 2), (r / 2 + 4, r / 2 + 4, h / 2 + 2), test,
                      lambda x, y, z, noms=noms, z1=5 + h * .55: noms[1] if z > z1 else noms[0], ecraser=False)
    m.bulle("Canon", (0, 0, 10), (3, 3, 3.6), "lueur_or" if not e else "lueur_vert")
    eclats(m, e, [(5, 0, 20), (-4, 4, 24), (0, -5, 28)], "Tourelle", "lueur_vert", True)
    return m


def gatling(e):
    """Pomme de pin rotative."""
    m = nouvelle(9, (0, 0, 15))
    souche(m, 8, 6)
    m.cylindre("Tourelle", 6, 11, 4, "bois_s")
    for s in (-1, 1):
        m.plaque("Tourelle", [(-4, 9), (4, 9), (3, 17), (-3, 17)], bois(2), 1.1, axe=0, centre=s * 7)
        m.fleur("Tourelle", (s * 8 - (s < 0), 0, 14), 0, s)
    m.boite("Tourelle", (-7, -2, 9), (7, 2, 11), bois(0))
    m.bulle("Canon", (0, -5, 15), (5.4, 6, 5.4), melange(("feuille", "feuille_s", "feuille_c")) if not e else violet)
    for a in range(-2, 3):             # aiguilles de pin
        m.tige("Canon", [(a * 1.8, -9, 16), (a * 3.4, -15, 19 - abs(a))], [1.2, .6], lianes)
    r = m.joint("Rotor", "Canon", (0, 0, 15))
    m.remplir(r, (0, 7, 15), (6, 8, 6), lambda x, y, z: 0 < y < 13 and math.hypot(x, z - 15) < 5.6 - y * .16 + (.7 if int(y) % 3 == 0 else 0),
              lambda x, y, z: "coupe" if int(y) % 3 == 0 and int(math.atan2(z - 15, x) * 3.2 + 40) % 2 else ("bois_s" if int(y) % 3 else "bois"))
    for i in range(6):
        c, s = 3.2 * math.cos(i * math.tau / 6), 3.2 * math.sin(i * math.tau / 6)
        m.cylindre(r, 12, 18, 1.3, "lueur_braise" if e else "ecorce", 1, (c, 15 + s))
    m.cylindre(r, 12, 14, 5.2, or_ if e else corde(0), 1, (0, 15))
    return m


def niveaux(nom, base):
    """Rang 0 : le modèle de base. Rangs 1 à 3 : les améliorations, plus fines (ameliorees.py), sur le même squelette."""
    def fabrique(rang):
        if rang == 0:
            return base(0)
        from ameliorees import amelioree
        return amelioree(nom, base(0), rang)
    return fabrique


TOURELLES = {nom: (niveaux(nom, f), [nom, *suite]) for nom, (f, suite) in {
    "Baliste": (baliste, ["BalisteRoyale", "BalisteFaucon", "BalisteDragon"]),
    "Catapulte": (catapulte, ["CatapulteBraise", "CatapulteOni", "CatapulteVolcan"]),
    "Tournesol": (tournesol, ["TournesolRose", "TournesolImperial", "TournesolLevant"]),
    "MortierChampignon": (mortier, ["MortierLunaire", "MortierRoyal", "MortierCeleste"]),
    "CracheGraines": (crache_graines, ["CracheOrchidee", "CracheTriple", "CracheHydre"]),
    "TotemLucioles": (totem, ["TotemToxique", "TotemHibou", "TotemPhenix"]),
    "Ruche": (ruche, ["RucheRoyale", "RucheFrelon", "RucheImperiale"]),
    "CristalSakura": (cristal_sakura, ["CristalGivre", "CristalOrage", "CristalCeleste"]),
    "Dionee": (dionee, ["DioneeVorace", "DioneeCornue", "DioneeDragon"]),
    "MoulinPetales": (moulin, ["MoulinTempete", "MoulinPagode", "MoulinTyphon"]),
    "LotusSoigneur": (lotus, ["LotusSacre", "LotusKoi", "LotusLune"]),
    "PommeDePin": (gatling, ["PommeDeBraise", "PommeSamourai", "PommeTonnerre"]),
}.items()}
