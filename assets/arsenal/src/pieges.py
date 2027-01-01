"""Six pièges à poser au sol, chacun avec une version améliorée. Une case = 8 studs."""
import math

from base import Objet, bambou, bois, bruit, corde, lianes, melange, or_, pierre, rose, violet

T = .32


def nouveau():
    m = Objet(T)
    m.joint("Socle", "Racine", (0, 0, 0))
    return m


def tapis(m, r=11, noms=("mousse", "mousse_s", "feuille_c"), os="Socle"):
    m.remplir(os, (0, 0, .5), (r + 1, r + 1, .5), lambda x, y, z: 0 < z < 1 and
              math.hypot(x, y) < r - 1.6 * bruit(x // 2, y // 2, 0, 4), melange(noms, 6))


def pics(e):
    m = nouveau()
    m.boite("Socle", (-12, -12, 0), (12, 12, 1), bois(0, True))
    for s in (-12, 10):
        m.boite("Socle", (-12, s, 0), (12, s + 2, 2), violet if e else bois(0))
        m.boite("Socle", (s, -12, 0), (s + 2, 12, 2), violet if e else bois(1))
    for a in (-12, 10):
        for b in (-12, 10):
            m.boite("Socle", (a, b, 2), (a + 2, b + 2, 3), or_ if e else corde())
    for i, y in enumerate((-7, 0, 7), 1):
        o = m.joint(f"Rang{i}", "Socle", (0, y, 0))
        for x in (-7, 0, 7):
            h = 12 + int(3 * bruit(x, y, 0))
            m.cylindre(o, 1, h - 4, 1.6, bambou(2, 5), centre=(x, y))
            m.cylindre(o, h - 4, h, 1.6, "lueur_violet" if e else "bambou_c", centre=(x, y), rayon2=.5)
    m.infos["sortie"] = 11
    return m


def machoires(e):
    """Dionée au sol : deux feuilles à dents qui claquent."""
    m = nouveau()
    tapis(m)
    t = violet if e else melange(("mousse", "feuille_c", "mousse_s"))
    for s, n in ((1, "D"), (-1, "G")):
        o = m.joint(f"Feuille_{n}", "Socle", (0, 0, 2))

        def test(x, y, z, s=s):
            u = x * s
            return 0 < u and (u / 11.5) ** 2 + (y / 10) ** 2 < 1 and 0 <= z - 1 - u * u * .035 < 2
        m.remplir(o, (s * 6, 0, 3), (6, 10, 4), test, lambda x, y, z: ("lueur_rose" if e else "champi") if (abs(x) / 8.5) ** 2 + (y / 7.4) ** 2 < 1
                  and z - 1 - x * x * .035 > .9 else t(x, y, z))
        for k in range(-3, 4):
            x = 11 * math.sqrt(1 - (k * 2.7 / 10) ** 2)
            z = 2 + x * x * .035
            m.tige(o, [(s * x, k * 2.7, z), (s * (x + 1.4), k * 2.7, z + 4)], [1, .6], "ivoire")
    m.bulle("Socle", (0, 0, 2), (1.6, 9, 1.6), lianes)
    return m


def ronces(e):
    m = nouveau()
    tapis(m, 11, ("feuille_s", "feuille", "mousse_s"))
    for i in range(1, 5):
        a = i * math.pi / 2 + .5
        c, s = math.cos(a), math.sin(a)
        o = m.joint(f"Tige{i}", "Socle", (c * 9, s * 9, 0))
        pts = [(c * 9, s * 9, 0), (c * 7 - s * 3, s * 7 + c * 3, 6), (-s * 5, c * 5, 9), (-c * 5 - s * 5, -s * 5 + c * 5, 7), (-c * 7 - s * 2, -s * 7 + c * 2, 1)]
        m.tige(o, pts, [1.7, 1.6, 1.5, 1.4, 1.2], rose if e else melange(("feuille", "feuille_s", "feuille")), ecraser=False)
        for (x0, y0, z0), (x1, y1, z1) in zip(pts, pts[1:]):
            for f in (.25, .7):
                x, y, z = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, z0 + (z1 - z0) * f
                r = math.hypot(x, y) or 1
                m.tige(o, [(x, y, z), (x + 3.4 * x / r, y + 3.4 * y / r, z + 2)], [1, .5], "lueur_rose" if e else "ivoire", ecraser=False)
        m.fleur(o, (pts[2][0], pts[2][1], pts[2][2] + 1.6), 2, 1, True, "petale")
    return m


def tronc(e):
    """Rondin à pointes suspendu entre deux poteaux."""
    m = nouveau()
    for s in (-1, 1):
        m.boite("Socle", (s * 10 - 2, -6, 0), (s * 10 + 2, 6, 2), pierre)
        m.tige("Socle", [(s * 10, -5, 1), (s * 10, 0, 24)], 1.5, bois(2, True))
        m.tige("Socle", [(s * 10, 5, 1), (s * 10, 0, 24)], 1.5, bois(2, True))
        m.touffe("Socle", (s * 10, 0, 26), (2.6, 2.6, 2), ("petale", "petale_c") if e else ("feuille", "feuille_c", "mousse"))
    m.boite("Socle", (-13, -1, 23), (13, 1, 25), violet if e else bois(0))
    b = m.joint("Balancier", "Socle", (0, 0, 24))
    for s in (-1, 1):
        m.boite(b, (s * 5 - 1, -1, 9), (s * 5 + 1, 1, 26), corde())
    m.cylindre(b, -8, 8, 4, lambda x, y, z: "coupe" if abs(x) > 7 and int(math.hypot(y, z - 8)) % 2 else bois(0)(x, y, z), 0, (0, 8))
    for x in (-6, 0, 6):
        for a in range(6):
            c, s = math.cos(a * math.tau / 6 + .5), math.sin(a * math.tau / 6 + .5)
            m.tige(b, [(x, c * 4, 8 + s * 4), (x, c * 7, 8 + s * 7)], [1.3, .5], "lueur_braise" if e else "ivoire")
    for x in (-5, 4):
        m.cylindre(b, x - .5, x + 1.5, 4.6, or_ if e else corde(0), 0, (0, 8))
    return m


def rebond(e):
    """Champignon trampoline : il renvoie les insectes en arrière."""
    m = nouveau()
    tapis(m, 10)
    m.cylindre("Socle", 0, 5, 4.6, melange(("champi_c", "ivoire_s", "champi_c")), rayon2=3.8)
    o = m.joint("Chapeau", "Socle", (0, 0, 5))
    noms = ("violet", "violet_c") if e else ("champi", "champi_s")

    def teinte(x, y, z):
        if z < 6:
            return "ivoire_s" if int(math.atan2(y, x) * 7) % 2 else "champi_c"
        for a, r in ((0, 0), (.4, 7), (1.7, 7.4), (2.9, 7), (4.1, 7.4), (5.3, 7)):
            if math.hypot(x - r * math.cos(a), y - r * math.sin(a)) < 2.3:
                return "lueur_cyan" if e else "champi_c"
        return noms[0] if bruit(x // 1, y // 1, z // 1, 3) > .25 else noms[1]
    m.remplir(o, (0, 0, 8), (12, 12, 4), lambda x, y, z: z > 5 and (math.hypot(x, y) / 11.6) ** 2.6 + ((z - 5) / 6) ** 2.6 < 1, teinte)
    m.cylindre("Socle", 5, 9, 3.6, "champi_c")          # le pied coulisse dans le chapeau
    for i, (x, y) in enumerate(((9, 7), (-8, 8), (7, -9)), 1):
        p = m.joint(f"Spore{i}", "Socle", (x, y, 2))
        m.bulle(p, (x, y, 2), (1.4, 1.4, 1.4), "lueur_cyan" if e else "lueur_rose")
    return m


def miel(e):
    """Flaque de miel collante : elle ralentit."""
    m = nouveau()
    c = melange(("miel", "lueur_or", "miel")) if not e else melange(("lueur_rose", "petale_s", "lueur_rose"))
    m.remplir("Socle", (0, 0, 1), (13, 13, 1), lambda x, y, z: 0 < z < 1.6 and
              math.hypot(x, y) < 10 + 1.8 * math.sin(3 * math.atan2(y, x) + 1) + .9 * math.sin(7 * math.atan2(y, x)), c)
    for i, (x, y, r) in enumerate(((4, 3, 2.4), (-5, 1, 2), (0, -6, 1.8), (-3, 6, 1.5), (7, -3, 1.6)), 1):
        o = m.joint(f"Bulle{i}", "Socle", (x, y, 1))
        m.bulle(o, (x, y, 1.6), (r, r, r), "lueur_or" if not e else "lueur_rose_c")
    for x, y in ((-9, -8), (9, 8)):    # rayons de cire
        for k in range(3):
            m.cylindre("Socle", 0, 5 - k, 2.4, "miel_s" if k % 2 else "or", centre=(x + (k - 1) * 3, y + (k % 2) * 2))
    return m


PIEGES = {
    "PicsBambou": (pics, ["PicsBambou", "PicsViolets"]),
    "MachoireVerte": (machoires, ["MachoireVerte", "MachoireViolette"]),
    "Ronces": (ronces, ["Ronces", "RoncesRoses"]),
    "TroncBalancier": (tronc, ["TroncBalancier", "TroncBraise"]),
    "ChampignonRebond": (rebond, ["ChampignonRebond", "RebondLunaire"]),
    "FlaqueMiel": (miel, ["FlaqueMiel", "FlaqueSeve"]),
}
