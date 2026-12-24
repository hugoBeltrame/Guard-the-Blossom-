"""Constructions et objets du decor. L'avant regarde -Y. Chaque fabrique renvoie [(role, Geo)]."""
import math
import numpy as np
from meshkit import Geo


def torii():
    g = Geo()
    for x in (-9, 9):
        g.box("Noir", (x, 0, .9), (3.6, 3.6, 2.2), .9, .3)
        g.box("Rouge", (x, 0, 9), (2.4, 2.4, 16), .95, .4)
        g.box("Or", (x, 0, 2.4), (2.8, 2.8, .7), 1, .1)
    g.box("Rouge", (0, 0, 13), (23, 1.7, 1.9), .9, .3)
    g.box("Rouge", (0, 0, 17.6), (26, 2.4, 2), 1, .3)
    g.box("Noir", (0, 0, 19.2), (28, 3.6, 1.5), 1, .3)
    for s in (-1, 1):
        g.box("Noir", (s * 14.6, 0, 19.9), (3.4, 3.6, 1.5), 1, .3)
        g.box("Noir", (s * 16.8, 0, 20.9), (2.4, 3.4, 1.4), 1, .3)
    g.box("Marine", (0, -.3, 15.3), (3.4, 1.4, 3.4), 1, .15)
    g.box("Or", (0, -1.05, 15.3), (2.2, .3, 2.2), 1, .1)
    return [("bois", g)]


def roof(g, z, w, d, key="Marine"):
    """Toit de pagode en marches, coins releves, bord dore."""
    for k in range(4):
        q = 1 - k * .2
        g.box(key, (0, 0, z + k * 1.3), (w * q, d * q, 1.5), .85 + .05 * k, .25)
    g.box("Or", (0, 0, z - .8), (w + .8, d + .8, .5), .95, .1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k in range(3):
                g.box(key if k < 2 else "Or", (sx * (w / 2 + k * .9), sy * (d / 2 + k * .9), z + .5 + k * .9),
                      (2.4 - k * .4, 2.4 - k * .4, 1.3), 1, .2)


def shrine():
    g = Geo()
    g.box("Pierre", (0, 0, .8), (30, 24, 2.4), .9, .4)
    g.box("Pierre", (0, -13.2, .3), (10, 3.4, 1.4), .85, .3)
    g.box("BoisSombre", (0, 1, 8), (20, 14, 13), .9, .4)
    for x in (-11.5, -4.2, 4.2, 11.5):
        g.box("Rouge", (x, -8, 8), (1.8, 1.8, 13), .95, .3)
        g.box("Or", (x, -8, 13.8), (2.4, 2.4, .8), 1, .1)
        g.box("Rouge", (x, 8.5, 8), (1.8, 1.8, 13), .9, .3)
    for x in (-7.8, 7.8):
        g.box("Lumiere", (x, -6.2, 8), (4.4, .5, 7), .9, .1)
        for k in (-1.2, 1.2):
            g.box("BoisSombre", (x + k, -6.6, 8), (.4, .4, 7.2), 1, .05)
        g.box("BoisSombre", (x, -6.6, 8), (4.8, .4, .4), 1, .05)
    g.box("Noir", (0, -6.2, 7), (5.6, .6, 9.6), 1, .1)
    g.box("Or", (0, -8.2, 12.4), (4.2, .5, 2.2), 1, .15)
    roof(g, 15.6, 32, 26)
    g.box("Rouge", (0, 1, 22), (15, 11, 5), .95, .3)
    roof(g, 25.3, 20, 16)
    for k, w in enumerate((2.2, 1.6, 2.4, 1.3)):
        g.box("Or", (0, 0, 31 + k * 1.3), (w, w, 1.5), 1, .3)
    for x in (-13.5, 13.5):                            # etendards
        g.box("BoisSombre", (x, -12, 7), (.6, .6, 15), 1, .1)
        g.box("Tissu", (x, -12.2, 9), (3.4, .3, 9), 1, .08)
        g.box("Or", (x, -12.45, 10), (1.6, .2, 1.6), 1, .05)
    return [("bois", g)]


def bridge(L=74, w=11, rise=7):
    """Pont rouge arque, le long de Y."""
    g = Geo()
    n = 24
    z = lambda t: rise * (1 - (2 * t - 1) ** 2)
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        a = np.array([0, (t0 - .5) * L, z(t0)])
        b = np.array([0, (t1 - .5) * L, z(t1)])
        ang = math.atan2(b[2] - a[2], b[1] - a[1])
        from meshkit import euler
        g.box("Bois", (a + b) / 2, (w, L / n * .94, .9), .8 + .15 * (i % 3) / 2, .15, euler(rx=ang))
        for s in (-1, 1):
            c = (a + b) / 2 + [s * w / 2, 0, 0]
            g.box("Rouge", c + [0, 0, -.7], (1.2, L / n * 1.06, 1.5), .85, .1, euler(rx=ang))
            g.box("Rouge", c + [0, 0, 3.6], (.8, L / n * 1.08, .8), 1, .1, euler(rx=ang))
            g.box("Rouge", c + [0, 0, 2.1], (.5, L / n * 1.06, .5), .9, .05, euler(rx=ang))
            if i % 3 == 0 or i == n - 1:
                g.box("Rouge", c + [0, 0, 2.2], (1.2, 1.2, 5), .95, .15)
                g.box("Or", c + [0, 0, 4.9], (1.4, 1.4, .8), 1, .2)
    for t in (.28, .72):
        for s in (-1, 1):
            g.box("Rouge", (s * (w / 2 - .6), (t - .5) * L, z(t) / 2 - 5), (1.6, 1.6, z(t) + 9), .8, .2)
    return [("bois", g)]


def lantern_post():
    g = Geo()
    g.box("Pierre", (0, 0, .3), (2.4, 2.4, 1.2), .9, .25)
    g.box("BoisSombre", (0, 0, 4.6), (.9, .9, 9), .9, .15)
    g.box("BoisSombre", (1, 0, 8.6), (3.2, .7, .7), 1, .1)
    g.box("BoisSombre", (2, 0, 7.8), (2, 2, .5), 1, .12)
    g.box("Lumiere", (2, 0, 6.4), (1.6, 1.6, 2.2), 1, .25)
    g.box("BoisSombre", (2, 0, 5.1), (1.9, 1.9, .4), 1, .1)
    return [("bois", g)]


def stone_lantern():
    g = Geo()
    for s, z, h in ((3.2, .5, 1.2), (1.4, 2.4, 3), (2.8, 4.2, .9)):
        g.box("Pierre", (0, 0, z), (s, s, h), .9, .2)
    g.box("Lumiere", (0, 0, 5.5), (1.7, 1.7, 1.7), 1, .1)
    for x in (-.95, .95):
        for y in (-.95, .95):
            g.box("Pierre", (x, y, 5.5), (.45, .45, 1.9), .85, .05)
    for s, z in ((4, 6.8), (2.8, 7.6), (1.2, 8.4)):
        g.box("Pierre", (0, 0, z), (s, s, .9), 1, .2)
    return [("bois", g)]


def fence():
    """Module de 8 studs le long de X."""
    g = Geo()
    for x in (-4, 0):
        g.box("BoisSombre", (x, 0, 1.6), (.9, .9, 4), .95, .15)
        g.box("Or", (x, 0, 3.8), (1.1, 1.1, .6), 1, .12)
    for z in (1.4, 2.8):
        g.box("Bois", (0, 0, z), (8.2, .45, .6), .85, .08)
    return [("bois", g)]


def sign():
    g = Geo()
    for x in (-3.4, 3.4):
        g.box("BoisSombre", (x, 0, 4.5), (.9, .9, 10), .9, .15)
    g.box("Marine", (0, 0, 6), (6.4, .7, 5.6), 1, .12)
    g.box("Or", (0, 0, 9.2), (8.6, 1.3, .7), 1, .15)
    for k in range(4):
        g.box("Blanc", (-.4 + .4 * (k % 2), -.42, 7.8 - k * 1.1), (3.8 - k * .5, .15, .4), 1, .04)
    return [("bois", g)]


def workbench():
    """Table d'assemblage."""
    g = Geo()
    g.box("Pierre", (0, 0, .1), (15, 11, .8), .9, .2)
    for x in (-4.6, 4.6):
        for y in (-2, 2):
            g.box("BoisSombre", (x, y, 2), (1.3, 1.3, 3.4), .9, .2)
    g.box("Bois", (0, 0, 4), (12, 6.4, 1.2), 1, .3)
    g.box("BoisClair", (-3.5, .2, 4.9), (3.4, 2.6, .7), 1, .15, .2)
    g.box("Pierre", (.6, .8, 5.3), (2.2, 1.6, 1.4), 1, .25)
    g.beam("BoisClair", (2.8, -1.5, 4.9), (4.8, .8, 4.9), .45)
    g.box("Pierre", (4.8, .8, 5), (1.2, 2, 1.1), .9, .15, .85)
    for x in (-5.6, 5.6):
        g.box("BoisSombre", (x, 2.8, 6.6), (.9, .9, 12), .9, .15)
    g.box("Bois", (0, 3, 7.4), (10.4, .5, 4.4), .85, .1)
    for x, k in ((-3, "Liane"), (0, "Corde"), (3, "Rouge")):
        g.box(k, (x, 2.6, 7.4), (1.6, .4, 2.6), 1, .1)
    for k in range(4):
        g.box("Tissu" if k % 2 else "CerisierRose", (0, 2.4 - k * 1.9, 13 - k * .5), (14, 2.1, .8), 1, .15)
    g.box("Lumiere", (-5.6, 1.4, 10.6), (1.3, 1.3, 1.8), 1, .2)
    return [("bois", g)]


def resource_pit():
    """Trou ou l'on jette les ressources : margelle de pierre et lueur au fond."""
    g = Geo()
    for ring, (r, z, h, n) in enumerate(((8.4, .5, 2.4, 14), (7.4, 1.6, 1.8, 12))):
        for k in range(n):
            a = k * math.tau / n + ring * .2
            g.box("Pierre", (math.cos(a) * r, math.sin(a) * r, z), (2.5, r * math.tau / n * .93, h), .78 + .2 * ((k * 7) % 5) / 5, .3, a)
    for k in range(18):
        a = k * math.tau / 18
        g.box("Noir", (math.cos(a) * 6, math.sin(a) * 6, .6), (1, 2.3, 1.6), 1, .05, a)
    g.box("Noir", (0, 0, .15), (11.4, 11.4, .3), 1, .1)
    for r, s in ((4.6, .9), (2.4, 1)):
        for k in range(10):
            a = k * math.tau / 10 + r
            g.box("Magie", (math.cos(a) * r, math.sin(a) * r, .4), (.9, 1.5 * s, .25), 1, .05, a + .5)
    for k in range(4):
        a = k * math.pi / 2 + .785
        x, y = math.cos(a) * 9.6, math.sin(a) * 9.6
        g.box("Rouge", (x, y, 3), (1.2, 1.2, 6.4), 1, .2)
        g.box("Or", (x, y, 6.4), (1.6, 1.6, .7), 1, .15)
        g.box("Magie", (x, y, 7.4), (.9, .9, .9), 1, .2)
    return [("bois", g)]


def burrow():
    """Terrier d'ou sortent les insectes. L'ouverture regarde -Y."""
    rng, g = np.random.default_rng(8), Geo()
    for lay, (y, r) in enumerate(((0, 13), (7, 15), (15, 17))):
        for k in range(9):
            a = math.pi * k / 8
            s = rng.uniform(6.5, 8.5)
            g.box("Roche" if (k + lay) % 3 else "RocheOrange", (math.cos(a) * r, y + rng.uniform(-1, 1), math.sin(a) * r + 1),
                  (s, 9, s), rng.uniform(.75, .95), .9, None)
            if math.sin(a) > .6 and lay:
                g.box("Herbe", (math.cos(a) * r, y, math.sin(a) * r + 1 + s / 2), (s + 1.4, 10, 2.4), .9, .6)
    g.box("Noir", (0, 9, 6), (23, 4, 17), 1, .1)
    g.box("Terre", (0, -1, .1), (18, 16, .5), .75, .1)
    for x, z, h in ((-7, 14.5, 5), (-3, 15.5, 6.5), (1.5, 16, 5), (6, 14.5, 7)):       # racines pendantes
        g.beam("BoisSombre", (x, -4.2, z), (x + rng.uniform(-1, 1), -4.6, z - h), 1, .9)
    for x, z in ((-4.6, 5), (-2.2, 6.2), (3, 4.4), (5.4, 6)):                      # yeux dans le noir
        g.box("Magie", (x, 6.8, z), (1.0, .4, .7), .9, .1)
        g.box("Magie", (x + 1.5, 6.8, z), (1.0, .4, .7), .9, .1)
    return [("bois", g)]


def hut():
    g = Geo()
    g.box("Pierre", (0, 0, .6), (19, 16, 2), .85, .3)
    g.box("BoisClair", (0, 0, 6), (15, 12, 10), .85, .3)
    for x in (-7.5, 7.5):
        for y in (-6, 6):
            g.box("BoisSombre", (x, y, 6), (1.5, 1.5, 10.6), .95, .2)
    g.box("BoisSombre", (0, -6.1, 4.6), (4, .6, 7), 1, .1)
    for x in (-5, 5):
        g.box("Lumiere", (x, -6.05, 6.4), (2.6, .5, 2.6), .9, .08)
    from meshkit import euler
    for s in (-1, 1):
        for k in range(6):
            g.box("Rouge" if k % 2 else "FeuilleRouge", (0, s * (9.4 - k * 1.75), 10.6 + k * 1.35), (20.5, 2.6, 1), .72 + .03 * k, .12, euler(rx=-s * .5))
    g.box("BoisSombre", (0, 0, 18.4), (22, 1.7, 1.4), 1, .2)
    return [("bois", g)]


def rock(seed):
    rng, g = np.random.default_rng(seed), Geo()
    for k in range(4 + seed % 3):
        s = rng.uniform(2, 4.4) * (1.3 if k == 0 else 1)
        a, d = rng.uniform(0, 6.28), 0 if k == 0 else rng.uniform(1.8, 3.2)
        g.box("Pierre" if rng.random() < .75 else "RocheLilas", (math.cos(a) * d, math.sin(a) * d, s * .36), (s, s * rng.uniform(.8, 1.2), s * .95), rng.uniform(.75, 1), .4, rng.uniform(0, 1.5))
    return [("bois", g)]


def crates():
    g = Geo()
    for x, y, z, s, r in ((0, 0, 1.6, 3.2, .1), (3.4, .6, 1.3, 2.6, .5), (.4, .1, 4.4, 2.4, .4)):
        g.box("BoisClair", (x, y, z), (s, s, s), .9, .15, r)
        for q in (-.36, .36):
            g.box("BoisSombre", (x, y, z + q * s), (s * 1.05, s * 1.05, s * .15), 1, .05, r)
    g.box("Bois", (-2.8, .4, 1.7), (2.3, 2.3, 3.4), .9, .5)
    for z in (.8, 2.6):
        g.box("Noir", (-2.8, .4, z), (2.45, 2.45, .35), 1, .1)
    return [("bois", g)]


def lily(seed):
    rng, g = np.random.default_rng(seed), Geo()
    for k in range(3):
        x, y, s = rng.uniform(-3, 3), rng.uniform(-3, 3), rng.uniform(1.8, 3)
        g.box("Liane", (x, y, 0), (s, s, .3), rng.uniform(.85, 1), .1, rng.uniform(0, 1.5))
    g.box("CerisierRose", (x, y, .5), (1.1, 1.1, .8), 1, .2)
    g.box("FleurCreme", (x, y, .95), (.5, .5, .3), 1, .05)
    return [("eau", g)]


def koi(seed):
    g = Geo()
    a, b = ("Koi", "Blanc") if seed % 2 else ("Blanc", "Koi")
    for y, s, k in ((1.3, .8, a), (.5, 1, b), (-.4, .9, a), (-1.2, .55, b)):
        g.box(k, (0, y, 0), (s, 1, s * .8), 1, .15)
    g.box(a, (0, -2, 0), (.25, .9, .9), 1, .05)
    return [("eau", g)]


def cloud(seed):
    rng, g = np.random.default_rng(seed), Geo()
    for k in range(5):
        g.box("Blanc", (k * 9 - 18, rng.uniform(-4, 4), rng.uniform(-1, 2)), (rng.uniform(12, 18), rng.uniform(9, 16), rng.uniform(4, 8)), 1, 1)
    return [("ciel", g)]


def foam(seed):
    rng, g = np.random.default_rng(seed), Geo()
    for k in range(11):
        a, d, s = rng.uniform(0, 6.28), rng.uniform(1, 7), rng.uniform(1.2, 3)
        g.box("Ecume", (math.cos(a) * d, math.sin(a) * d, 0), (s, s, s * .8), rng.uniform(.9, 1), .25, rng.uniform(0, 1.5))
    return [("eau", g)]


def platform(n=4):
    """Escalier de bois, comme sur les terrasses du screen."""
    g = Geo()
    for k in range(n):
        g.box("BoisClair", (0, -k * 2.2, (n - k) - .5), (12, 2.4, 1.1), .9, .15)
        g.box("Bois", (0, -k * 2.2, (n - k) / 2 - .6), (11.4, 2, n - k), .8, .1)
    return [("bois", g)]
