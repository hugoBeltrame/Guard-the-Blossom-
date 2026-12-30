"""Les trois améliorations de chaque tourelle : 36 modèles, chacun avec sa silhouette.

`n` = 1, 2, 3. Mesures en blocs fins de 0,15 stud (deux fois celles de tourelles.py).
"""
from formes import Fin, bruit, feu, lave, math, melange, raye, ton, veines


def cercle(n, r, dec=0.0):
    for i in range(n):
        a = i * math.tau / n + dec
        yield i, math.cos(a) * r, math.sin(a) * r, a


def pied3(m, haut, r, gros, couleur, bague):
    for _, x, y, a in cercle(3, r, -math.pi / 2):
        m.branche("Socle", [(x, y, 4), (x * .9, y * .9, 8), (x * .1, y * .1, haut)], [gros + .6, gros, gros - .4], couleur)
        m.boule("Socle", (x, y, 5.5), gros + 1.2, bague)


def fleche(m, hampe, pointe, empenne, long=52):
    f = "Fleche"
    m.branche(f, [(0, 10, 35), (0, long - 8, 35)], 1.2, hampe)
    m.gemme(f, (0, long - 4, 35), (3.4, 9, 2.4), pointe)
    for s in (-1, 1):
        m.lame(f, [(s, 18, 35.4), (s * 4, 12, 35.4), (s * 4.4, 8, 35.4)], [1.6, 2, .8], (0, 0, 1), empenne)
    m.lame(f, [(0, 18, 36), (0, 12, 39), (0, 8, 39.4)], [1.6, 2, .8], (1, 0, 0), empenne)


def corde_arc(m, couleur):
    for s, c in ((1, "D"), (-1, "G")):
        m.boite(f"Corde_{c}", (0 if s > 0 else -28, 8.5, 34.4), (28 if s > 0 else 0, 9.6, 35.6), couleur)


# -------------------------------------------------------------------------- baliste
def baliste(m, n):
    if n == 1:                                   # royale : laque violette, or, arc de cerisier
        m.socle(1, 6)
        pied3(m, 21, 15, 2.6, ton("violet"), "or")
        m.corde_sacree("Socle", (0, 0, 17), 4.6, papiers=3)
        m.cylindre("Tourelle", 20, 24, 7.6, ton("encre"))
        m.cylindre("Tourelle", 21.4, 22.6, 8.2, "or")
        for s in (-1, 1):
            m.lame("Tourelle", [(s * 7, 0, 22), (s * 7.6, 0, 34)], [6, 4.4], (1, 0, 0), lambda t, l: "or" if l > .82 or t > .97 else "violet", ep=1.2)
            m.sakura("Tourelle", (s * 8.4 + (0 if s > 0 else -0), 0, 28), 4.4, 0, s)
        m.boite("Canon", (-3.6, -27, 24), (3.6, 25, 31), veines("violet"))
        m.boite("Canon", (-2, -24, 31), (2, 26, 33), "encre")
        for y in (-27, -10, 6, 19):
            m.boite("Canon", (-4.6, y, 23), (4.6, y + 3, 32), "or")
            m.boite("Canon", (-4.8, y + 1, 26), (4.8, y + 2, 29), "or_c")
        m.sakura("Canon", (0, 25.2, 27.5), 5.5, 1, 1)
        m.branche("Canon", [(0, -26, 27), (0, -32, 25), (0, -35, 28)], [3, 2.4, 1.8], "or")
        for s, c in ((1, "D"), (-1, "G")):
            b = f"Branche_{c}"
            m.branche(b, [(s * 4, 22, 29), (s * 14, 23, 29), (s * 23, 17, 29), (s * 28, 9, 29), (s * 30, 11, 29)], [3, 2.6, 2.1, 1.7, .8], veines("violet", 0))
            for f in (8, 16):
                m.anneau(b, (s * f, 22.8, 29), 2.8, .9, "or", 0)
            m.boule(b, (s * 28, 9, 30), (1.8, 1.8, 5), "or")
            m.feuillage(b, (s * 13, 25, 31), (7, 4.4, 4.4), "petale", "or_c")
            m.feuillage(b, (s * 22, 20, 31), (4.6, 4, 3.4), "petale")
        corde_arc(m, "neige_c")
        fleche(m, "bois_c", ("lilas", "lilas_c", "lilas_s", "violet"), "petale")
    elif n == 2:                                 # faucon : l'arc est une paire d'ailes
        m.socle(2, 8)
        pied3(m, 22, 14, 2.6, ton("acier"), "or")
        m.cylindre("Tourelle", 20, 24.5, 8, ton("nuit"))
        m.anneau("Tourelle", (0, 0, 22), 8.4, 1.2, "or")
        for s in (-1, 1):
            m.lame("Tourelle", [(s * 7.4, 0, 22), (s * 8, 0, 36)], [6.4, 3.4], (1, 0, 0), lambda t, l: "or" if l > .84 else "nuit", ep=1.3)
            m.gemme("Tourelle", (s * 9, 0, 28), (1.8, 3, 3.6), ("cyan", "cyan_c", "cyan_s"))
        m.boite("Canon", (-4, -26, 24), (4, 22, 31), ton("nuit"))
        m.boite("Canon", (-2, -24, 31), (2, 24, 33), "acier_c")
        for y in (-26, -12, 2, 15):
            m.boite("Canon", (-4.8, y, 23.4), (4.8, y + 2.4, 32), "or")
        # tête du faucon
        m.boule("Canon", (0, 26, 28), (6.4, 7, 6.4), ton("neige"))
        m.boule("Canon", (0, 28, 31.5), (5.4, 5, 3), ton("cyan"))
        m.branche("Canon", [(0, 32, 28.4), (0, 37, 27.4), (0, 39, 24)], [2.6, 2, .5], ton("or"))
        for s in (-1, 1):
            m.boule("Canon", (s * 4.6, 30, 29.4), (1.6, 1.8, 1.8), "or_c")
            m.boule("Canon", (s * 5.3, 30.6, 29.4), (1, 1.2, 1.2), "noir")
            m.lame("Canon", [(s * 2, 25, 33), (s * 4, 18, 38), (s * 4, 12, 39)], [2, 1.8, .4], (1, 0, .3), "cyan_s")
        for k in range(5):                       # queue
            m.lame("Canon", [(0, -25, 27), ((k - 2) * 3.4, -33, 27), ((k - 2) * 5, -39 + abs(k - 2) * 2, 28)], [2, 2.6, 1], (0, 0, 1), lambda t, l: "cyan" if t > .75 else "neige_s" if l < .2 else "neige")
        for s, c in ((1, "D"), (-1, "G")):
            b = f"Branche_{c}"
            m.aile(b, (s * 4, 22, 29), (s * 28, 10, 29.4), 7, "neige", "cyan", (0, -1, -.32), 2.6, 17)
            m.boule(b, (s * 28, 9, 31), (1.8, 1.8, 5), "or")
            m.gemme(b, (s * 9, 22, 32), (2.4, 2.4, 2.4), ("cyan", "cyan_c", "cyan_s"))
        corde_arc(m, "cyan_c")
        fleche(m, "acier_c", ("cyan", "cyan_c", "cyan_s", "neige_c"), "cyan")
    else:                                        # dragon d'or
        m.socle(3, 10)
        for _, x, y, a in cercle(3, 13, -math.pi / 2):
            m.branche("Socle", [(x, y, 8), (x * 1.1, y * 1.1, 14), (0, 0, 22)], [3.2, 2.6, 2.4], ton("laque"))
            for k in range(3):
                m.branche("Socle", [(x, y, 9.4), (x * 1.32 + (k - 1) * 2.6 * math.sin(a), y * 1.32 - (k - 1) * 2.6 * math.cos(a), 9)], [1.6, .7], "or_c")
        m.nuage("Tourelle", (0, 0, 21), 9)
        m.cylindre("Tourelle", 22, 25, 7, "or")
        for s in (-1, 1):
            m.lame("Tourelle", [(s * 7.6, 0, 22), (s * 8.4, 0, 37)], [7, 4], (1, 0, 0), lambda t, l: "or" if l > .82 else "laque", ep=1.4)
            m.sakura("Tourelle", (s * 9.6, 0, 29), 4.6, 0, s, "petale")
        ecaille = lambda x, y, z: "laque_c" if (int(y + 100) + int(abs(x) * 1.2 + z)) % 4 == 0 else "laque" if int(y + 100) % 4 else "laque_s"
        m.branche("Canon", [(0, -27, 27), (0, -10, 27.4), (0, 8, 27.4), (0, 22, 28)], [4, 5, 5.2, 5], ecaille)
        m.boite("Canon", (-2, -22, 31), (2, 22, 33.4), "or")
        for y in (-22, -8, 8):
            m.anneau("Canon", (0, y, 27.4), 5.6, 1.1, "or", 1)
        m.branche("Canon", [(0, -26, 27), (0, -34, 29), (0, -39, 36), (0, -37, 42)], [4, 3, 2.2, 1.2], ecaille)
        for k in range(5):
            m.lame("Canon", [(0, -38, 40), ((k - 2) * 2.4, -39, 46 - abs(k - 2)), ((k - 2) * 4, -36, 50 - abs(k - 2) * 2)], [1.6, 1.8, .3], (0, 1, 0), "or_c" if k % 2 else "or")
        m.dragon("Canon", (0, 20, 26), 1.0, "or", "laque")
        for s, c in ((1, "D"), (-1, "G")):
            b = f"Branche_{c}"
            m.branche(b, [(s * 4, 22, 29), (s * 14, 25, 30), (s * 24, 18, 30), (s * 28, 9, 29.4), (s * 33, 13, 31)], [3, 2.8, 2.2, 1.8, .5], ton("or"))
            for k in range(4):                   # ailes de dragon : membrane et griffes
                f = k / 4
                p = (s * (7 + 18 * f), 24 - 8 * f * f, 30.4)
                q = (s * (11 + 19 * f), 8 - 3 * f, 27)
                m.lame(b, [p, q], [3.8, 2.6], (0, .1, 1), lambda t, l: "laque_c" if l > .7 else "laque", ep=.8)
                m.branche(b, [p, (q[0], q[1] - 2, q[2])], [1.2, .5], "or_c")
            m.boule(b, (s * 28, 9, 31), (1.8, 1.8, 5), "or_c")
        corde_arc(m, "or_c")
        fleche(m, "or", ("braise", "braise_c", "braise_s", "or_c"), "laque_c", 54)


# -------------------------------------------------------------------------- catapulte
def catapulte(m, n):
    bois_, metal, deco = (("bois", "or", "laque"), ("encre", "acier", "laque"), ("encre", "or", "braise"))[n - 1]
    m.socle(n, 5, "pierre" if n < 3 else "encre", "or", "mousse")
    m.cylindre("Socle", 4, 6.4, 11, ton("encre"))
    b = veines(bois_, 1)
    for s in (-1, 1):
        m.boite("Tourelle", (s * 12 - 2.4, -24, 6), (s * 12 + 2.4, 23, 12), b)
        for y in (-24, -2, 19):
            m.boite("Tourelle", (s * 12 - 3, y, 5.4), (s * 12 + 3, y + 3, 12.6), metal)
        for y in (-9, 18):
            m.branche("Tourelle", [(s * 12, y, 11), (s * 12, 7, 38)], [2.4, 2], b)
        m.boule("Tourelle", (s * 12, 7, 38), 3.4, metal)
        for y in (-17, 15):                      # roues
            r = 9
            m.anneau("Tourelle", (s * 17, y, 9), r - 1.6, 1.8, metal, 0)
            m.cylindre("Tourelle", s * 17 - 1, s * 17 + 1, 2.8, metal + "_c", 0, (y, 9))
            for i, c, d, _ in cercle(8, r - 2):
                m.branche("Tourelle", [(s * 17, y, 9), (s * 17, y + c, 9 + d)], 1, bois_ + "_c")
            if n == 3:
                m.pointes_roue = None
                for i, c, d, _ in cercle(8, 1, .39):
                    m.branche("Tourelle", [(s * 17, y + c * 8, 9 + d * 8), (s * 17, y + c * 11, 9 + d * 11)], [1.3, .4], "or_c")
    for y in (-22, 17):
        m.boite("Tourelle", (-12, y, 6.4), (12, y + 4, 10), veines(bois_, 0))
    m.branche("Tourelle", [(-13, 9, 36), (13, 9, 36)], 2.6, "laque" if n == 1 else metal)
    if n == 1:                                   # braise : bois rouge, bagues de cuivre, brasier
        for s in (-1, 1):
            m.lanterne("Tourelle", (s * 12, 12, 29), 3, "laque")
            m.lame("Tourelle", [(s * 14.4, -20, 12), (s * 14.4, 0, 22), (s * 14.4, 5, 32)], [2, 3, 1], (1, 0, 0), lambda t, l: "braise_c" if l < .4 else "braise")
        m.corde_sacree("Tourelle", (0, 9, 36), 3.4, 0, 0)
        for k in (-1, 0, 1):
            m.boite("Tourelle", (k * 6 - 2, 11.4, 26), (k * 6 + 2, 12.2, 34), "neige" if k else "laque_c")
    elif n == 2:                                 # oni : le masque garde la machine
        m.oni("Tourelle", (0, 14, 31), 1.15, "laque")
        for s in (-1, 1):
            m.pointes("Tourelle", (s * 14, 7, 38), 1, 5, 5, "acier_c", 2)
            for y in (-14, -6, 2, 10):
                m.branche("Tourelle", [(s * 14, y, 12), (s * 17, y - 1, 17)], [1.5, .4], "ivoire")
    else:                                        # volcan : roche fendue de lave
        for s in (-1, 1):
            m.branche("Tourelle", [(s * 12, 8, 36), (s * 16, 10, 44), (s * 13, 13, 51)], [3.2, 2.4, .5], lambda x, y, z: "or" if int(z) % 4 else "or_s")
            m.boule("Tourelle", (s * 11, -8, 13), (5, 8, 5), lave())
            m.boule("Tourelle", (s * 12, 12, 13), (4.6, 7, 5), lave())
        m.oni("Tourelle", (0, 15, 31), 1.15, "braise", "encre")
    # bras
    m.branche("Canon", [(0, -4, 16), (0, -20, 25), (0, -30, 31)], [3.6, 3, 2.8], veines(bois_ if n < 3 else "laque", 1))
    for y, z in ((-9, 19), (-16, 23), (-23, 27)):
        m.anneau("Canon", (0, y, z), 3.4, 1.1, metal, 1)
    m.branche("Canon", [(-13, -4, 16), (13, -4, 16)], 2.4, metal)
    c = (0, -36, 37)
    fond = {1: ton("bois"), 2: ton("acier"), 3: ton("or")}[n]
    m.remplir("Canon", c, (10, 10, 8), lambda x, y, z: z < 39 and 6.6 < math.dist((x, y, z), (0, -36, 40)) < 9.4, fond)
    m.anneau("Canon", (0, -36, 39), 8.6, 1.2, metal + "_c")
    if n >= 2:
        for i, x, y, a in cercle(5, 9.4, .3):
            m.branche("Canon", [(x, y - 36, 36), (x * 1.15, y * 1.15 - 36, 41), (x * .95, y * .95 - 36, 46)], [1.7, 1.4, .4], "ivoire" if n == 2 else "or_c")
    p = "Projectile"
    if n == 1:
        m.boule(p, (0, -36, 42), 6.6, lave("pierre"))
    elif n == 2:
        m.boule(p, (0, -36, 42), 6.4, lave("encre"))
        m.pointes(p, (0, -36, 42), 5.6, 8, 4, "acier_c", 0)
        m.branche(p, [(0, -36, 47), (0, -36, 52)], [1.5, .4], "acier_c")
    else:
        m.boule(p, (0, -36, 42.6), 7.4, lave("laque_s"[:5]))
        for i, x, y, a in cercle(6, 5):
            m.lame(p, [(x, y - 36, 45), (x * .9, y * .9 - 36, 50), (x * .4, y * .4 - 36, 55 + i % 2 * 2)], [2.6, 2, .3], (x, y, 0), lambda t, l: "braise_c" if t < .5 else "braise")


# -------------------------------------------------------------------------- tournesol
def coeur_fleur(m, r, fond, clair, bord):
    """Coeur de tournesol : graines en spirale."""
    def f(x, y, z):
        q = math.hypot(x, z - 48)
        if q > r - 1.3:
            return bord
        a = math.atan2(z - 48, x)
        return clair if math.sin(a * 13 + q * 1.1) * math.sin(a * 8 - q * 1.5) > .28 else fond
    m.remplir("Canon", (0, 1, 48), (r, 5, r), lambda x, y, z: math.hypot(x, z - 48) < r and -2 < y < 2 + 3 * (1 - (math.hypot(x, z - 48) / r) ** 2), f)


def tournesol(m, n):
    m.socle(n, 8, "pierre" if n < 3 else "neige", "or", "mousse")
    tige = ("feuille", "bambou", "jade")[n - 1]
    m.branche("Tourelle", [(0, 0, 6), (2, -2, 20), (-2, -4, 34), (0, -3, 48)], [4.4, 3.6, 3.2, 3.4], ton(tige))
    for k in range(9):                           # liane enroulée
        z = 8 + k * 4
        a = k * 1.5
        m.branche("Tourelle", [(math.cos(a) * 4.6, math.sin(a) * 4.6 - 2, z), (math.cos(a + 1.5) * 4.6, math.sin(a + 1.5) * 4.6 - 2, z + 4)], 1.1, ("mousse", "or", "or_c")[n - 1])
    for i, s in ((1, -1), (2, 1)):
        f, z = f"Feuille{i}", 20 + i * 4
        for dz, l, ang in ((0, 24, 0), (-7, 17, 7)) if n > 1 else ((0, 24, 0),):
            m.lame(f, [(s * 2, 0, z + dz), (s * l * .5, ang, z + dz + 5), (s * l, ang * 1.3, z + dz)], [2.4, 6.4, .6], (-s * .2, 0, 1), lambda t, l: tige + "_c" if l < .16 else tige + "_s" if l > .8 else tige, ep=1)
    r = 12.4
    cour = (("petale", "petale_c", "petale_s"), ("or", "or_c", "or_s"), ("braise", "or_c", "laque"))[n - 1]
    coeur_fleur(m, r, ("bois_s", "encre", "or")[n - 1], ("petale_c", "or_c", "or_c")[n - 1], ("bois", "or", "neige")[n - 1])
    m.cylindre("Canon", -5, -1, 9, ton(tige), 1, (0, 48))
    lon = (27, 28, 29)[n - 1]
    for i in range(10):
        a = i * math.tau / 10 + math.pi / 2
        c, s = math.cos(a), math.sin(a)
        for couche, dec, l, y in ((0, 0, lon, 0), (1, math.pi / 10, lon * .8, 2.4)):
            c2, s2 = math.cos(a + dec), math.sin(a + dec)
            pts = [(c2 * 10.5, y, 48 + s2 * 10.5), (c2 * l * .7, y + 1.5, 48 + s2 * l * .7), (c2 * l, y + 4.5, 48 + s2 * l)]
            t0 = cour[0] if couche == 0 else cour[1]
            m.lame(f"Petale{i + 1}", pts, [2.6, 4.6, .4], (0, 1, 0), lambda t, l2, t0=t0, k=couche: cour[2] if (l2 < .16 and t < .7 and k == 0) or t < .2 else t0, ep=1.2)
        if n == 3:                               # rayons d'or entre les pétales
            m.branche(f"Petale{i + 1}", [(c * 26, 3, 48 + s * 26), (c * 34, 4, 48 + s * 34)], [1.7, .4], "or_c")
    if n >= 2:
        m.anneau("Canon", (0, 1.5, 48), 13, 1.3, "or_c", 1)
    if n == 1:
        m.sakura("Tourelle", (0, 3, 14), 5, 1, 1)
    if n == 2:                                   # miroir de temple et rubans
        for s in (-1, 1):
            m.lame("Tourelle", [(s * 2, -4, 36), (s * 9, -8, 30), (s * 7, -11, 20), (s * 11, -12, 12)], [1.8, 2.2, 2.2, 1], (0, 1, .2), lambda t, l: "or" if l > .75 else "laque")
    if n == 3:                                   # torii derrière la fleur
        for s in (-1, 1):
            m.branche("Tourelle", [(s * 20, -9, 9), (s * 18, -9, 70)], [2.4, 2], ton("laque"))
            m.cylindre("Tourelle", 9, 13, 3.4, "encre", centre=(s * 20, -9))
        m.boite("Tourelle", (-22, -10.6, 60), (22, -7.4, 63.4), ton("laque"))
        m.remplir("Tourelle", (0, -9, 73), (28, 3, 5), lambda x, y, z: abs(x) < 27 and abs(y + 9) < 2.6 and 0 < z - 70 - (x / 27) ** 2 * 4 < 4, lambda x, y, z: "encre" if z - 70 - (x / 27) ** 2 * 4 > 2 else "laque")
        m.boite("Tourelle", (-3, -7.4, 62), (3, -6, 71), "or")
    noms = (("petale", "petale_c", "petale_s"), ("or", "or_c", "or_s"), ("braise", "braise_c", "or_c"))[n - 1]
    for i, p in enumerate(((20, 6, 68), (-20, 6, 68), (0, 6, 80)), 1):
        if n < 3 or i < 3:
            m.gemme(f"Eclat{i}", p, (2.6, 2.6, 4.6), noms)
        else:
            m.boule(f"Eclat{i}", p, 3.4, feu)


# -------------------------------------------------------------------------- mortier champignon
def mortier(m, n):
    m.octo("Socle", 0, 3, 19, ton("pierre"), 18)
    ecorce = veines(("bois", "encre", "neige")[n - 1], 2)
    m.cylindre("Socle", 0, 10, 15.5, ecorce, rayon2=13)
    m.cylindre("Socle", 9, 10.6, 13.4, lambda x, y, z: "or" if math.hypot(x, y) > 11.8 else ("coupe" if int(math.hypot(x, y)) % 3 else "bois_c"))
    for i, x, y, a in cercle(7, 1, .4):
        m.branche("Socle", [(x * 13, y * 13, 6), (x * 18, y * 18, 3), (x * 23, y * 23, 1)], [3.2, 2.4, 1.2], ecorce)
        m.feuillage("Socle", (x * 18, y * 18, 4), (4, 4, 2), "mousse", "petale_c" if n > 1 else None)
    if n > 1:
        m.corde_sacree("Socle", (0, 0, 6), 15, papiers=6, dec=.1)
    m.cylindre("Tourelle", 10, 28, 9.6, lambda x, y, z: "ivoire" if int(math.atan2(y, x) * 9 + 60) % 3 else "ivoire_s", rayon2=7.4)
    for i, x, y, a in cercle(16, 1):             # collerette en dentelle
        m.lame("Tourelle", [(x * 7, y * 7, 23), (x * 12, y * 12, 20), (x * 14, y * 14, 16)], [2, 2.6, 1.2], (x, y, 1.4), lambda t, l: "ivoire" if t < .8 else ("petale", "or", "cyan")[n - 1])
    cap, tache, bord = (("violet", "cyan_c", "lilas"), ("laque", "or_c", "or"), ("nuit", "or_c", "cyan"))[n - 1]
    etages = ((26, 23, 20),) if n == 1 else ((24, 24, 17), (39, 15, 12)) if n == 2 else ((24, 25, 14), (36, 18, 12), (47, 11, 9))
    centres = [(.3, .5), (1.5, .75), (2.6, .45), (3.7, .8), (4.9, .5), (5.7, .85), (.9, .95), (3.1, 1.0), (4.3, 1.05), (2.1, 1.0)]
    for e, (z0, r, h) in enumerate(etages):
        trou = 7.4

        def test(x, y, z):
            q = math.hypot(x, y)
            f = (q / r) ** 2.4 + (max(0, z - z0) / h) ** 2
            return z > z0 - 2.4 * (q / r) ** 3 and f < 1 and not (q < trou and z > (34 if n == 1 else z0 + 2))

        def col(x, y, z):
            q = math.hypot(x, y)
            if q < trou + 2 and z > z0 + h * .55:
                return "or"
            if z < z0 + .6:
                return "ivoire" if int(math.atan2(y, x) * 12 + 60) % 2 else "ivoire_s"
            if q > r * .93:
                return bord
            a = math.atan2(y, x) % math.tau
            for ca, cq in centres:
                d = math.hypot((((a - ca - e + math.pi) % math.tau) - math.pi) * q, (q / r - cq) * r * 1.5)
                if d < 2.6:
                    return tache
                if d < 3.4:
                    return cap + "_s"
            b = bruit(x // 2, y // 2, z // 2, 4)
            return cap + ("_c" if b > .84 or z > z0 + h * .8 else "_s" if b < .12 else "")
        m.remplir("Canon", (0, 0, z0 + h / 2 - 1), (r + 1, r + 1, h / 2 + 2), test, col)
    haut = {1: 43, 2: 48, 3: 52}[n]
    m.remplir("Canon", (0, 0, haut - 6), (10, 10, 8), lambda x, y, z: 32 < z < haut and 5.6 < math.hypot(x, y) < 8.2, lambda x, y, z: "or_c" if z > haut - 2 else "or" if int(z) % 5 == 0 else cap + "_s")
    m.cylindre("Canon", 32, 34, 7, "noir")
    if n == 3:                                   # croissant de lune
        m.remplir("Canon", (0, -8, 60), (12, 2, 12), lambda x, y, z: abs(y + 8) < 1.4 and math.hypot(x, z - 58) < 11 and math.hypot(x, z - 62) > 9, ton("or"))
        for i, x, y, a in cercle(5, 22, .2):
            m.lanterne("Canon", (x, y, 19), 2.2, "lilas")
    if n == 2:
        for i, x, y, a in cercle(4, 21, .78):
            m.lanterne("Canon", (x, y, 18), 2.4, "braise")
    noms = ((("lilas", "cyan", "lilas_c"), ("braise", "or_c", "laque_c"), ("cyan", "cyan_c", "or_c")))[n - 1]
    m.boule("Projectile", (0, 0, 40), 5.4, lambda x, y, z: noms[int(bruit(x // 2, y // 2, z // 2, 6) * 2.99)])
    for i, (x, y, h) in enumerate(((18, 12, 10), (-18, 10, 13), (16, -14, 9)), 1):
        o = f"Petit{i}"
        m.cylindre(o, 0, h, 2.2, "ivoire", centre=(x, y))
        m.remplir(o, (x, y, h + 1), (6, 6, 5), lambda a, b, z: z > h - 1 and ((a - x) ** 2 + (b - y) ** 2) / 30 + ((z - h + 1) / 6) ** 2 < 1,
                  lambda a, b, z: "ivoire_s" if z < h else tache if bruit(a // 2, b // 2, z // 2, 7) > .82 else cap)


# -------------------------------------------------------------------------- crache-graines
def crache(m, n):
    m.socle(n, 6, "pierre" if n < 3 else "jade", "or")
    tige = ("feuille", "jade", "jade")[n - 1]
    for i, x, y, a in cercle(6, 1):
        m.branche("Socle", [(0, 0, 8), (x * 10, y * 10, 13), (x * 19, y * 19, 9), (x * 24, y * 24, 5), (x * 25 + y * 3, y * 25 - x * 3, 9)], [3.4, 3.2, 2.2, 1.4, .7], ton(tige))
        if i % 2:
            m.corolle("Socle", (x * 15, y * 15, 12), 5, 6, ("petale", "or", "cyan")[n - 1], .5)
    for s in (-1, 1):
        m.branche("Tourelle", [(s * 4, 0, 6), (-s * 4, -4, 15), (s * 4, -6, 24), (0, -5, 33)], [3.2, 2.8, 2.6, 3], ton(tige if s > 0 else ("mousse", "or", "or")[n - 1]))
    lieux = (((0, 0, 36, 1),), ((0, 0, 36, 1), (-15, -2, 44, .55), (15, -2, 44, .55)), ((0, 0, 36, 1), (-18, 0, 40, .6), (18, 0, 40, .6), (0, -3, 58, .6)))[n - 1]
    teintes = (("violet", "lilas", "cyan"), ("laque", "or", "or_c"), ("nuit", "cyan", "or_c"))[n - 1]
    for X, Y, Z, e in lieux:
        if e < 1:
            m.branche("Canon", [(0, -14, 36), (X * .7, -16, (Z + 36) / 2), (X, Y - 10 * e, Z)], [2.6, 2.2, 2], ton(tige))
        lon = 28 * e

        def rayon(t):
            return (5.5 + max(0, t - .25) ** 1.7 * 19) * e

        def test(x, y, z):
            t = (y - Y + 14 * e) / (lon + 14 * e)
            if not 0 < t < 1:
                return False
            q = math.hypot(x - X, z - Z)
            return (0 if t < (.55 if e == 1 else .8) else rayon(t) - 2.4) <= q < rayon(t)

        def col(x, y, z):
            t = (y - Y + 14 * e) / (lon + 14 * e)
            if t > .93:
                return teintes[2]
            if t > .5 and math.hypot(x - X, z - Z) < rayon(t) - 2.4:
                return "encre"
            a = math.atan2(z - Z, x - X)
            return teintes[1] if abs(math.sin(a * 3)) > .86 else teintes[0] + ("_s" if t < .3 or math.hypot(x - X, z - Z) < rayon(t) - 1 else "")
        m.remplir("Canon", (X, Y + 7 * e, Z), (19 * e, 22 * e, 19 * e), test, col)
        for i in range(6):
            a = i * math.tau / 6 + .3
            c, s = math.cos(a), math.sin(a)
            y1 = Y + 26 * e
            for k, dy in ((0, 0), (1, -2)):      # deux rangs de pétales plats qui se chevauchent
                a2 = a + k * math.pi / 6
                c, s = math.cos(a2), math.sin(a2)
                r1, r2, w = (14, 27, 9) if k == 0 else (14, 24, 8)
                m.lame("Canon", [(X + c * r1 * e, y1 + dy, Z + s * r1 * e), (X + c * r2 * .78 * e, y1 + dy, Z + s * r2 * .78 * e), (X + c * r2 * e, y1 + dy, Z + s * r2 * e)], [w * .7 * e, w * e, w * .3 * e], (0, 1, 0),
                       lambda t, l, k=k: teintes[2] if l > .84 else teintes[1] + "_s" if k or l < .12 else teintes[1] + "_c" if t > .55 else teintes[1], ep=1, ecraser=k == 0)
        m.boule("Canon", (X, Y - 14 * e, Z), (7.4 * e, 6.6 * e, 7.4 * e), ton(tige))
        if e < 1:
            m.boule("Canon", (X, Y + 6 * e, Z), 3 * e, "or_c")
    for i, a in enumerate((90, 210, 330), 1):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.lame(f"Feuille{i}", [(c * 6, -16, 36 + s * 6), (c * 15, -11, 36 + s * 15), (c * 21, -19, 36 + s * 21)], [3, 5, .6], (0, 1, .1), lambda t, l: tige + ("_c" if l < .16 else "_s" if l > .82 else ""), ep=1)
    if n == 3:
        for i in range(5):                       # crête d'or
            m.lame("Canon", [(0, -14 - i * 2, 44), (0, -20 - i * 3, 50 - i * 5), (0, -27 - i * 2, 52 - i * 7)], [2.4, 2.2, .3], (1, 0, 0), "or_c" if i % 2 else "or")
    m.boule("Projectile", (0, 18, 36), (4, 4.8, 4), (("venin", "bois_s", "cyan"))[n - 1])


# -------------------------------------------------------------------------- totem
def totem(m, n):
    m.socle(n, 8)
    m.octo("Socle", 7, 10, 11, ton("pierre"))
    corps = (("violet", "encre"), ("bois", "neige"), ("laque", "or"))[n - 1]
    oeil = ("venin_c", "or_c", "neige_c")[n - 1]
    for k, z in enumerate((10, 25)):
        c = corps[k]
        p = veines(c, 2) if c != "or" else ton("or")
        m.octo("Tourelle", z, z + 13.4, 9.6 - k, p)
        m.octo("Tourelle", z + 12.6, z + 15, 11 - k, "or" if c != "or" else "laque")
        for s in (-1, 1):                        # visage sculpté
            m.boule("Tourelle", (s * 4, 9.4 - k, z + 8), (3.2, 1.8, 3), "encre" if c != "encre" else "violet")
            m.boule("Tourelle", (s * 4, 10.6 - k, z + 8), (2, 1.4, 2), oeil)
            m.boule("Tourelle", (s * 3.6, 11.8 - k, z + 8), (.9, .8, 1.1), "noir")
            m.branche("Tourelle", [(s * 1.6, 11 - k, z + 10.6), (s * 7.4, 9.4 - k, z + 12)], [1.3, .9], "or_c" if c != "or" else "laque")
        if n == 1:                               # crapauds à dents
            m.boite("Tourelle", (-6, 8 - k, z + 1.4), (6, 10.4 - k, z + 4), "noir")
            for q in range(-2, 3):
                m.boite("Tourelle", (q * 2.4 - .7, 9.6 - k, z + (1.4 if q % 2 else 2.8)), (q * 2.4 + .7, 11 - k, z + (2.8 if q % 2 else 4)), "ivoire")
            for s in (-1, 1):
                m.lame("Tourelle", [(s * 8, 0, z + 5), (s * 15, 0, z + 11), (s * 21, 0, z + (18 if k else 6))], [3, 4.4, .5], (0, 1, 0), lambda t, l: "venin" if l > .72 else "lilas_s" if k else "violet_c", ep=1.2)
        elif n == 2:                             # hiboux
            m.branche("Tourelle", [(0, 11 - k, z + 7), (0, 13 - k, z + 4)], [1.8, .4], "or")
            for s in (-1, 1):
                m.aile("Tourelle", (s * 8, 0, z + 11), (s * 14, -2, z + 13), 4, "neige" if k else "bois", "or" if k else "bois_c", (s * .35, 0, -1), 2.4, 14, (0, 1, 0))
                m.lame("Tourelle", [(s * 5, 3, z + 13), (s * 8, 3, z + 19)], [2.6, .4], (0, 1, 0), "or_c", ep=1)
            for q in range(3):
                for s in range(-2 + q % 2, 3 - q % 2):
                    m.lame("Tourelle", [(s * 3, 9.6 - k, z + 5.5 - q * 1.8), (s * 3, 10 - k, z + 2.6 - q * 1.8)], [1.6, .6], (0, 1, 0), "coupe" if k == 0 else "neige_s")
        else:                                    # phénix
            m.branche("Tourelle", [(0, 11 - k, z + 7.4), (0, 15 - k, z + 5.6), (0, 15.4 - k, z + 3)], [2.2, 1.6, .4], "or_c" if k == 0 else "laque_c")
            for s in (-1, 1):
                if k:
                    m.aile("Tourelle", (s * 8, -2, z + 10), (s * 27, -4, z + 22), 7, "braise", "laque_c", (s * .3, 0, -1), 2.6, 20, (0, 1, 0))
                    m.aile("Tourelle", (s * 8, -3.4, z + 10), (s * 22, -5, z + 20), 5, "or", "braise_c", (s * .3, 0, -1), 2.2, 13, (0, 1, 0))
                else:
                    m.lame("Tourelle", [(s * 8, 0, z + 8), (s * 13, 0, z + 5), (s * 17, 0, z + 9)], [2.6, 3, .4], (0, 1, 0), "or", ep=1.1)
    if n == 3:
        for i in range(5):                       # queue de feu
            m.lame("Tourelle", [((i - 2) * 2, -9, 26), ((i - 2) * 5, -17, 20), ((i - 2) * 7, -24, 24 + abs(i - 2) * 3), ((i - 2) * 8, -25, 31 + abs(i - 2) * 3)], [2, 2.6, 2.4, .4], (0, .4, 1),
                   lambda t, l, i=i: "or_c" if t > .8 else "braise" if i % 2 else "laque_c")
    # lanterne
    feu_ = ("venin", "braise_c", "or_c")[n - 1]
    m.boite("Canon", (-7, -7, 40), (7, 7, 56), lambda x, y, z: feu_ + ("_c" if feu_ == "venin" and math.hypot(x if abs(y) > 6 else y, z - 48) < 4 else ""))
    cadre = ("encre", "laque", "encre")[n - 1]
    for a in (-1, 1):
        for b in (-1, 1):
            m.boite("Canon", (a * 7.4 - 1.2, b * 7.4 - 1.2, 38), (a * 7.4 + 1.2, b * 7.4 + 1.2, 57), cadre)
    for k in range(4):                           # croisillons
        s = 1 if k % 2 else -1
        axe = k // 2
        for t in (-3.4, 0, 3.4):
            a, b = [0, 0, 40], [0, 0, 56]
            a[axe], b[axe] = t - .5, t + .5
            a[1 - axe], b[1 - axe] = (6.6, 8) if s > 0 else (-8, -6.6)
            m.boite("Canon", a, b, cadre)
        a, b = [-7, -7, 47.4], [7, 7, 48.6]
        a[1 - axe], b[1 - axe] = (6.6, 8) if s > 0 else (-8, -6.6)
        m.boite("Canon", a, b, cadre)
    m.boite("Canon", (-9, -9, 38), (9, 9, 40), "or")
    m.toit("Canon", (0, 0, 57), 15 if n < 3 else 16, 9, ("tuile", "nuit", "laque")[n - 1], "or", 5)
    if n > 1:
        m.octo("Canon", 63, 68, 5, cadre)
        m.toit("Canon", (0, 0, 68), 10, 8, ("tuile", "nuit", "laque")[n - 1], "or", 4)
    z = 64 if n == 1 else 74
    m.gemme("Canon", (0, 0, z + 4), (2.6, 2.6, 6), ("or", "or_c", "or_s"))
    for a in (-1, 1):
        for b in (-1, 1):
            m.lanterne("Canon", (a * 13, b * 13, 55), 1.9, ("venin", "laque", "braise")[n - 1])
    for i, (x, y, zz) in enumerate(((18, 8, 50), (-18, -6, 54), (6, 18, 44), (-8, -18, 46)), 1):
        o = f"Luciole{i}"
        m.boule(o, (x, y, zz), (2.2, 3, 2.2), feu_)
        m.boule(o, (x, y + 3, zz + .4), 1.7, "encre")
        for s in (-1, 1):
            m.lame(o, [(x, y, zz + 2), (x + s * 4.6, y - 1.4, zz + 4)], [1.4, 2], (0, .3, 1), "neige_c", ep=.6)


# -------------------------------------------------------------------------- ruche
def ruche(m, n):
    m.socle(n, 6)
    tronc = veines(("bois", "encre", "bois")[n - 1], 2)
    m.branche("Socle", [(-15, -8, 5), (-17, -9, 20), (-16, -8, 38), (-11, -6, 56), (0, 0, 64), (8, 3, 64)], [5.4, 4.4, 4, 3.6, 3, 1.4], tronc)
    m.branche("Socle", [(-17, -9, 28), (-25, -5, 38)], [3, 1.6], tronc)
    for i, x, y, a in cercle(5, 1):
        m.branche("Socle", [(-15, -8, 8), (-15 + x * 7, -8 + y * 7, 5)], [3.4, 1.4], tronc)
    houppe = ("petale", "miel", "petale")[n - 1]
    fl = ("or_c", "or_c", "neige_c")[n - 1]
    for c, r in (((-15, -8, 66), (13, 11, 7)), ((-2, -3, 71), (12, 10, 6.4)), ((-25, -4, 43), (7, 7, 5)), ((-19, 2, 57), (7, 6, 5))) + ((((9, 2, 69), (8, 7, 5)),) if n == 3 else ()):
        m.feuillage("Socle", c, r, houppe, fl)
    for x, y, z in ((-23, -12, 58), (9, -8, 64), (-28, -2, 38)):
        m.lame("Socle", [(x, y, z), (x, y, z - 9)], [1.2, .4], (0, 1, 0), houppe + "_s")
    m.branche("Canon", [(0, 0, 52), (0, 0, 62)], 1.8, "corde")
    peau = (("miel", "miel_s", "lilas"), ("miel", "encre", "or_c"), ("or", "laque", "or_c"))[n - 1]
    if n < 3:                                    # panier tressé à bourrelets
        def corps(x, y, z):
            f = (z - 17) / 37
            if not 0 < f < 1:
                return False
            r = 16.6 * math.sin(math.pi * (.13 + f * .79)) ** .7 + 1.5 * abs(math.sin(z * math.pi / 5.2))
            return math.hypot(x, y) < r and not (y > 8 and math.hypot(x, z - 32) < 5.4)

        def col(x, y, z):
            a = math.atan2(y, x)
            if abs(math.sin(z * math.pi / 5.2)) < .3:
                return peau[1]
            return peau[2] if math.sin(a * 14 + (z // 5.2) * 1.6) > .8 else peau[0]
        m.remplir("Canon", (0, 0, 36), (19, 19, 20), corps, col)
        m.anneau("Canon", (0, 15, 32), 6, 1.6, "or", 1)
        m.cylindre("Canon", 7, 10, 5.6, "noir", 1, (0, 32))
    else:                                        # château-ruche à trois toits
        for k, (z, r) in enumerate(((18, 15), (31, 11.6), (43, 8.4))):
            m.octo("Canon", z, z + 9, r - 1.4, lambda x, y, zz: "or_c" if (int(math.atan2(y, x) * 7 + 50) + int(zz / 3)) % 2 else "miel")
            m.toit("Canon", (0, 0, z + 9), r + 5, 6, "laque", "or", 4)
            for i, x, y, a in cercle(4, r - .4, 0):
                m.bulle("Canon", (x, y, z + 4.6), (2.6 if abs(x) < 3 else 1.6, 2.6 if abs(y) < 3 else 1.6, 3), "noir", exposant=2)
        m.gemme("Canon", (0, 0, 60), (2.4, 2.4, 5), ("or", "or_c", "or_s"))
        m.octo("Canon", 15.6, 18, 15, "or")
    if n == 2:                                   # visage de frelon
        for s in (-1, 1):
            m.boule("Canon", (s * 8, 13, 41), (4, 3, 4.6), "laque")
            m.boule("Canon", (s * 8, 15, 42), (1.6, 1.6, 1.8), "neige_c")
            m.branche("Canon", [(s * 5, 11, 48), (s * 9, 16, 56), (s * 14, 18, 57)], [1.5, 1.2, 1.4], "encre")
            m.branche("Canon", [(s * 5, 15, 27), (s * 7, 20, 23), (s * 2.4, 22, 21)], [2, 1.6, .5], "encre")
        m.branche("Canon", [(0, 0, 18), (0, 2, 8)], [4, .5], "encre")
    if n == 1:
        for s in (-1, 1):                        # couronne et rubans
            m.lame("Canon", [(s * 4, 15, 47), (s * 11, 15, 44), (s * 13, 14, 37)], [1.8, 2.4, 1], (0, 1, 0), lambda t, l: "or" if l > .75 else "violet")
        m.octo("Canon", 51, 54, 7, "or")
        m.pointes("Canon", (0, 0, 53), 6, 8, 2, "or_c", 5)
        m.sakura("Canon", (0, 15.5, 45), 4.2, 1, 1)
    for x, y, l in ((-7, 2, 7), (5, -3, 4), (1, 4, 10)):
        m.branche("Canon", [(x, y, 19), (x, y, 17 - l)], [2, 1.3], "miel")
        m.boule("Canon", (x, y, 16 - l), 1.7, "or_c")
    ab = (("miel", "petale"), ("braise", "laque"), ("or_c", "laque"))[n - 1]
    for i, (x, y, z) in enumerate(((22, 10, 40), (8, 24, 48), (20, -14, 28), (-6, 22, 24)), 1):
        o = f"Abeille{i}"
        m.boule(o, (x, y, z), (2.8, 4.2, 2.8), lambda a, b, c, y=y: "encre" if int(b - y + 21) % 3 == 0 else ab[0])
        m.boule(o, (x, y + 4.4, z + .4), 2.2, "encre")
        m.branche(o, [(x, y - 4, z), (x, y - 7.6, z - .6)], [1.2, .3], "encre")
        if n == 3:
            m.pointes(o, (x, y + 4, z + 2), .8, 4, .6, "or", 2.4)
        for s, c in ((1, "D"), (-1, "G")):
            m.lame(f"Aile{i}{c}", [(x + s, y, z + 2.4), (x + s * 7, y - 2, z + 3.4)], [1.2, 2.4], (0, 0, 1), lambda t, l: "neige_c" if l < .75 else ab[1] + "_c", ep=.6)


# -------------------------------------------------------------------------- cristal
def cristal(m, n):
    m.socle(n, 6, ("pierre", "encre", "neige")[n - 1])
    pal = (("cyan", "cyan_c", "neige_c", "cyan_s"), ("lilas", "or_c", "violet", "lilas_c"), ("petale", "petale_c", "neige_c", "lilas_c"))[n - 1]
    for k, r in enumerate((12, 10, 8)):
        m.octo("Socle", 5 + k * 2, 7 + k * 2, r, "or" if k == 1 else ton(("nuit", "encre", "nuit")[n - 1]))
    nb = (5, 4, 6)[n - 1]
    for i, x, y, a in cercle(nb, 1, math.pi / 4):
        if n == 1:                               # griffes de glace
            m.branche("Tourelle", [(x * 9, y * 9, 10), (x * 18, y * 18, 22), (x * 16, y * 16, 38), (x * 11, y * 11, 46)], [3.4, 2.8, 2, .5], lambda px, py, pz: "neige_c" if pz > 34 else ton("cyan")(px, py, pz) if pz > 20 else ton("nuit")(px, py, pz))
            for k in (1, 2):
                m.gemme("Tourelle", (x * (17 + k), y * (17 + k), 12 + k * 8), (2.6, 2.6, 5), pal)
        elif n == 2:                             # paratonnerres d'or
            m.branche("Tourelle", [(x * 9, y * 9, 10), (x * 19, y * 19, 20), (x * 19, y * 19, 44)], [3, 2.4, 1.8], ton("encre"))
            for z in (24, 30, 36):
                m.anneau("Tourelle", (x * 19, y * 19, z), 3, 1.2, "or")
            m.boule("Tourelle", (x * 19, y * 19, 47), 3.6, ton("or"))
            zig = [(x * 19, y * 19, 48), (x * 16 - y * 4, y * 16 + x * 4, 54), (x * 14 + y * 3, y * 14 - x * 3, 57), (x * 9, y * 9, 64)]
            m.branche("Tourelle", zig, [1.3, 1.2, 1.1, .5], "or_c")
        else:                                    # lotus et ailes de cristal
            m.lame("Tourelle", [(x * 7, y * 7, 11), (x * 20, y * 20, 17), (x * 23, y * 23, 31)], [4, 7, .5], (-x, -y, 1), lambda t, l: "petale_c" if l > .8 or t > .85 else "petale", ep=1.4)
            if i % 2:
                m.lame("Tourelle", [(x * 5 - y * 3, y * 5 + x * 3, 12), (x * 13 - y * 7, y * 13 + x * 7, 22), (x * 13 - y * 7, y * 13 + x * 7, 34)], [3.4, 5.4, .4], (-x, -y, .6), lambda t, l: "neige_c" if l > .8 else "petale_c", ep=1.4)
    # gemme taillée
    m.remplir("Canon", (0, 0, 52), (14, 14, 27), lambda x, y, z: (abs(x) + abs(y) * .55 if abs(x) > abs(y) else abs(y) + abs(x) * .55) < (14.4 - n % 2) * (1 - abs(z - 48) / (27 if z > 48 else 19)) + .6 and 29 < z < 75,
              lambda x, y, z: pal[2] if abs(abs(x) - abs(y)) < 1 or abs(z - 48) < 1 else pal[((x > 0) + (y > 0) * 2 + (z > 48) * 1 + (abs(x) > abs(y))) % 2 + (0 if (z > 48) == (x > 0) else 0)] if bruit(x // 3, y // 3, z // 3, 2) < .86 else pal[3])
    if n >= 2:
        m.anneau("Canon", (0, 0, 48), 16, 1.3, "or")
        for i, x, y, a in cercle(8, 16):
            m.boule("Canon", (x, y, 48), 2, "or_c")
    if n == 1:
        for i, x, y, a in cercle(4, 7, .4):
            m.gemme("Canon", (x, y, 40 + i * 3), (3, 3, 9), pal)
    if n == 3:
        m.anneau("Canon", (0, 0, 58), 11, 1, "or_c")
        m.sakura("Canon", (0, 9, 48), 6, 1, 1)
        m.sakura("Canon", (0, -9, 48), 6, 1, -1)
        for s in (-1, 1):
            m.aile("Canon", (s * 8, -7, 50), (s * 25, -7, 66), 5, "neige", "petale", (s * .3, 0, -1), 2.4, 17, (0, 1, 0))
        m.pointes("Canon", (0, 0, 74), 3, 6, 3, "or", 6)
    for i, p in enumerate(((22, 0, 48), (-22, 0, 52), (0, 22, 44), (0, -22, 54)), 1):
        if n == 3:
            m.sakura(f"Eclat{i}", p, 4, 0 if i < 3 else 1, 1)
        else:
            m.gemme(f"Eclat{i}", p, (3, 3, 6), pal)


# -------------------------------------------------------------------------- dionée
def dionee(m, n):
    m.socle(n, 6, "pierre" if n < 3 else "encre")
    tige = ("violet", "jade", "laque")[n - 1]
    f1, f2 = (("feuille", "petale"), ("feuille", "laque"), ("encre", "or"))[n - 1]
    for i, x, y, a in cercle(7 if n < 3 else 5, 1, .3):
        m.lame("Socle", [(x * 3, y * 3, 7), (x * 14, y * 14, 14), (x * 26, y * 26, 5)], [3, 6.4, .8], (0, 0, 1), lambda t, l: f2 if l > .84 else f1 + "_c" if l < .15 else f1, ep=1.3)
        if n == 2 or n == 3 and i % 2:
            m.branche("Socle", [(x * 9, y * 9, 8), (x * 16, y * 16, 14), (x * 17, y * 17, 21)], [2, 1.4, .4], "ivoire")
    pts = [(0, 0, 6), (0, -8, 18), (0, -10, 30), (0, -4, 42), (0, 10, 52)]
    ecaille = lambda x, y, z: tige + ("_c" if (int(x + 60) + int(z)) % 5 == 0 else "_s" if int(z + y * .3 + 60) % 4 == 0 else "")
    for i, (a, b) in enumerate(zip(pts, pts[1:]), 1):
        o = f"Cou{i}"
        m.branche(o, [a, b], [5.2 - i * .3, 4.9 - i * .3], ecaille)
        mi = [(p + q) / 2 for p, q in zip(a, b)]
        if i > 1:
            for k, c in enumerate((a, mi)):
                m.branche(o, [c, (c[0], c[1] - 9, c[2] + 3)], [2.2, .4], "ivoire" if n < 3 else "or_c")
        if n == 1:
            m.corolle(o, (mi[0] + 4, mi[1] + 1, mi[2]), 4, 5, "petale", .5)
        elif n == 2:
            m.anneau(o, mi, 5.4, 1.2, "or")
        else:
            for s in (-1, 1) if i % 2 else ():
                m.lame(o, [(s * 4, mi[1], mi[2]), (s * 9, mi[1] - 4, mi[2] + 1), (s * 12, mi[1] - 9, mi[2] + 5)], [1.8, 2.4, .4], (0, .6, 1), "braise" if i % 2 else "braise_c")
    peau = ("violet", "jade", "laque")[n - 1]
    dans = ("petale", "laque", "braise")[n - 1]
    m.boule("Canon", (0, 13, 52), 6.6, ton(peau))
    for s, c in ((1, "Haut"), (-1, "Bas")):
        o = f"Machoire_{c}"
        R = (16, 20, 13)

        def test(x, y, z):
            h = (z - 52) * s
            return h > 0 and (x / R[0]) ** 2 + ((y - 31) / R[1]) ** 2 + (h / R[2]) ** 2 < 1 and not (h < 8 and (x / 12.6) ** 2 + ((y - 32.5) / 16.4) ** 2 + (h / 8.4) ** 2 < 1)

        def col(x, y, z):
            h = (z - 52) * s
            if (x / 13) ** 2 + ((y - 32.5) / 16.8) ** 2 + (h / 8.8) ** 2 < 1:
                return dans + ("_s" if bruit(x // 2, y // 2, z // 2, 3) < .3 else "_c" if int(x + 60) % 6 == 0 else "")
            if h < 2:
                return dans + "_c" if n < 3 else "or"
            if n == 3 and (int(y + 60) + int(abs(x))) % 5 == 0:
                return "laque_s"
            return ton(peau)(x, y, z) if (abs(x) > 1.4 or n == 2) else "or" if n > 1 else "petale"
        m.remplir(o, (0, 31, 52 + 6.5 * s), (17, 21, 8), test, col)
        for k in range(9):                       # dents
            t = math.radians(-22 + k * 224 / 8)
            x, y = 14.4 * math.cos(t), 31 + 18.4 * math.sin(t)
            g = 1.5 if k % 2 else 2.2
            m.branche(o, [(x, y, 52 + s), (x * 1.03, 31 + (y - 31) * 1.03, 52 - s * (4 if k % 2 else 7))], [g, .3], "ivoire" if n < 3 else "or_c")
        for k in range(7 if n < 3 else 5):       # cils
            t = math.radians(-10 + k * 200 / (6 if n < 3 else 4))
            x, y = 15.6 * math.cos(t), 31 + 19.6 * math.sin(t)
            m.branche(o, [(x, y, 52 + s * 2), (x * 1.32, 31 + (y - 31) * 1.3, 52 + s * 7)], [1.2, .4], (f2, "or", "braise_c")[n - 1])
    H = "Machoire_Haut"
    for s in (-1, 1):
        m.boule(H, (s * 9, 26, 62), (4, 4, 3.8), "or_c")
        m.boule(H, (s * 9.6, 28.6, 62.6), (1.5, 2.2, 2.8), "noir")
        m.branche(H, [(s * 5, 28.5, 66), (s * 13, 23, 66.6)], [1.5, 1.8], peau + "_s")
        if n == 1:
            m.corolle(H, (s * 6, 17, 63), 6, 6, "petale", .6)
        elif n == 2:
            m.branche(H, [(s * 9, 18, 61), (s * 15, 12, 70), (s * 12, 9, 77)], [3, 2.2, .4], "ivoire")
        else:
            m.branche(H, [(s * 7, 17, 63), (s * 12, 6, 71), (s * 11, -4, 74), (s * 15, -10, 81)], [3, 2.4, 1.8, .4], ton("or"))
            m.branche(H, [(s * 11, 2, 72), (s * 18, 3, 79)], [1.8, .4], "or_c")
            m.branche(H, [(s * 10, 46, 57), (s * 20, 50, 58), (s * 24, 40, 62), (s * 28, 34, 60)], [1.4, 1.1, .9, .4], "or_c")
            for k in (0, 3):
                m.lame(H, [(s * 10, 15 - k, 60 - k * 2), (s * 17, 6, 61 - k * 3), (s * 20, -3, 65 - k * 5)], [2.4, 2.8, .4], (0, .4, 1), "braise" if k % 2 else "braise_c")
    if n == 3:
        for s in (-1, 1):
            m.boule(H, (s * 4, 49, 58), (2.4, 2.4, 2), ton("laque"))
        for k in (0, 2, 4):
            m.lame(H, [(0, 30 - k * 5, 64), (0, 26 - k * 5, 71 - k)], [2.6, .4], (1, 0, 0), "or", ep=1)
    m.lame("Machoire_Bas", [(0, 20, 47), (0, 40, 47), (0, 56, 47), (0, 60, 41)], [4, 4.6, 3.4, 1], (0, 0, 1), lambda t, l: "petale_s" if l < .14 else "petale", ep=1.3)


# -------------------------------------------------------------------------- moulin
def moulin(m, n):
    m.socle(n, 8)
    mur, cadre, tuile = (("violet", "or", "tuile"), ("neige", "laque", "nuit"), ("encre", "or", "laque"))[n - 1]

    def tour(z0, z1, r0, r1, fen=True):
        def col(x, y, z):
            a, b = abs(x), abs(y)
            r = r0 + (r1 - r0) * (z - z0) / (z1 - z0)
            coin = (a + b) * .72 > r - 1 or abs(max(a, b) - r) > 99
            return cadre if coin and int(a * 9) % 9 < 7 and min(a, b) > r * .36 and abs(a - b) < r * .24 else ton(mur)(x, y, z)
        m.octo("Tourelle", z0, z1, r0, col, r1)
    tour(8, 44, 12, 8.6)
    for z in ((14, 28) if n == 1 else (13, 25, 36)):
        m.octo("Tourelle", z, z + 1.8, 12.6 - (z - 8) * .09, cadre)
    if n > 1:
        m.toit("Tourelle", (0, 0, 27), 17, 6, tuile, "or", 4, 8)
    m.remplir("Tourelle", (0, 11, 13), (4, 3, 7), lambda x, y, z: abs(x) < 4 and 9 < y < 12.4 and z < 17 + math.sqrt(max(0, 16 - x * x)) and z > 8, lambda x, y, z: "or" if abs(x) > 2.8 or z > 18.6 else "bois_s")
    m.boite("Tourelle", (-2.4, 8, 33), (2.4, 10.4, 39), "braise_c")
    m.boite("Tourelle", (-.5, 8, 33), (.5, 11, 39), "encre")
    m.toit("Tourelle", (0, 0, 44), 16, 9, tuile, "or", 5)
    m.octo("Tourelle", 50, 56, 7, ton(mur))
    m.toit("Tourelle", (0, 0, 56), 12, 10, tuile, "or", 4)
    m.gemme("Tourelle", (0, 0, 70), (2.4, 2.4, 7), ("or", "or_c", "or_s"))
    for a in (-1, 1):
        for b in (-1, 1):
            m.lanterne("Tourelle", (a * 14, b * 14, 41), 2.2, ("petale", "laque", "braise")[n - 1])
    m.branche("Canon", [(0, 5, 50), (0, 19, 50)], 2.4, ton("encre"))
    h = "Helice"
    nb = (6, 6, 8)[n - 1]
    for i in range(nb):
        a = i * math.tau / nb + math.pi / 2
        c, s = math.cos(a), math.sin(a)
        L = 28
        if n == 1:                               # pétales de cerisier
            m.lame(h, [(c * 4, 16, 50 + s * 4), (c * 17, 14.5, 50 + s * 17), (c * L, 12.5, 50 + s * L)], [2.4, 7, 2.6], (-s * .35, 1, c * .35), lambda t, l: "petale_c" if l > .82 or t > .92 else "petale_s" if t < .3 or l < .1 else "petale", ep=1)
        elif n == 2:                             # voiles de papier tendues
            m.branche(h, [(c * 3, 16, 50 + s * 3), (c * L, 14, 50 + s * L)], [1.5, 1], ton("laque"))
            px, pz = -s, c
            for k in range(6, 28):
                q = 2 + (k - 6) * .3
                m.lame(h, [(c * k, 15.4, 50 + s * k), (c * k + px * q, 13.4, 50 + s * k + pz * q)], .9, (0, 1, 0), "laque_c" if k in (6, 7, 26, 27) else "or" if k in (15, 16) else "neige", ep=.7)
        else:                                    # lames d'éventail du typhon
            m.lame(h, [(c * 4, 16, 50 + s * 4), (c * 14 - s * 3, 15, 50 + s * 14 + c * 3), (c * 25 - s * 10, 13, 50 + s * 25 + c * 10)], [2.4, 5, .5], (0, 1, 0), lambda t, l: "or" if l > .74 else "cyan_c" if t > .7 else "cyan" if i % 2 else "cyan_s", ep=1)
    m.cylindre(h, 13, 19, 5, "or", 1, (0, 50))
    m.sakura(h, (0, 19.4, 50), 4.6, 1, 1, ("petale", "laque", "neige")[n - 1])
    if n == 3:
        m.anneau(h, (0, 15, 50), 20, 1, "or_c", 1)
        for i, x, y, a in cercle(4, 18, .4):
            m.nuage("Tourelle", (x, y, 24 + i * 3), 6)
    for i, p in enumerate(((24, 18, 68), (-24, 18, 64), (0, 18, 24)), 1):
        if n < 3:
            m.sakura(f"Eclat{i}", p, 4, 1, 1, ("petale", "laque")[n - 1])
        else:
            m.nuage(f"Eclat{i}", p, 4)


# -------------------------------------------------------------------------- lotus
def lotus(m, n):
    eau = ("jade", "jade", "nuit")[n - 1]
    m.octo("Socle", 0, 5, 25, ton(("pierre", "neige", "neige")[n - 1]), 24)
    m.octo("Socle", 4, 6, 24.6, ("mousse", "or", "or")[n - 1])
    m.octo("Socle", 4, 6, 22.4, lambda x, y, z: ("cyan_c" if math.sin(math.hypot(x, y) * .9) > .86 else "cyan_s" if bruit(x // 3, y // 3, 0, 4) > .5 else "cyan") if n < 3 else ("nuit_c" if bruit(x // 1, y // 1, 0, 4) > .1 else "or_c"))
    for i, x, y, a in cercle(5, 17, .5):         # feuilles de nénuphar
        m.remplir("Socle", (x, y, 6.5), (6, 6, 1), lambda px, py, z: 6 < z < 7 and math.hypot(px - x, py - y) < 5.6 and abs(math.atan2(py - y, px - x)) > .3, lambda px, py, z: eau + "_c" if math.hypot(px - x, py - y) > 4.6 or abs(math.sin(4 * math.atan2(py - y, px - x))) < .2 else eau)
    m.cylindre("Socle", 5, 10, 8, ton("jade"), rayon2=10)
    cols = (("petale", "petale_c"), ("jade", "or"), ("lilas", "neige"))[n - 1]
    for cou, nb, r, h, w in ((1, 8, 22, 13, 6.4), (2, 6, 16, 22, 6)):
        for i in range(nb):
            a = i * math.tau / nb + cou * .3
            c, s = math.cos(a), math.sin(a)
            o = f"Petale{cou}_{i + 1}"
            t0 = cols[cou - 1]
            pal = lambda t, l, t0=t0: "or" if n == 3 and (l > .86 or t > .95) else t0 + "_c" if t > .78 or l > .84 else t0 + "_s" if t < .22 or l < .08 else t0
            if "petale_c" == t0:
                pal = lambda t, l: "neige_c" if t > .8 or l > .84 else "petale" if t < .3 or l < .1 else "petale_c"
            m.lame(o, [(c * 5, s * 5, 10), (c * r * .62, s * r * .62, 11 + h * .22), (c * r * .95, s * r * .95, 10 + h * .7), (c * r, s * r, 11 + h)], [3, w, w * .7, .4], (-c * h / r, -s * h / r, 1), pal, ep=1)
            if n == 2 and cou == 1:
                m.boule(o, (c * r, s * r, 12 + h), 1.6, "or_c")
    if n == 1:                                   # coeur doré à étamines
        m.boule("Canon", (0, 0, 20), (6, 6, 7), ton("or"))
        for i, x, y, a in cercle(10, 1):
            m.branche("Canon", [(x * 5, y * 5, 20), (x * 8, y * 8, 29)], [.9, .7], "or_c")
            m.boule("Canon", (x * 8, y * 8, 30), 1.5, "petale_s")
        m.gemme("Canon", (0, 0, 34), (4.4, 4.4, 8), ("petale", "petale_c", "neige_c"))
    elif n == 2:                                 # carpe koï de jade
        m.boule("Canon", (0, 0, 19), (6, 6, 5), ton("or"))
        pts = [(0, 0, 22), (0, -6, 30), (0, -3, 40), (0, 6, 45)]
        m.branche("Canon", pts, [3, 5, 5.6, 4], lambda x, y, z: "laque_c" if bruit(x // 4, y // 4, z // 4, 5) > .55 else "neige_c" if (int(z) + int(x + 50)) % 3 else "neige")
        m.boule("Canon", (0, 9, 45.4), (4, 4.4, 3.8), "neige_c")
        for s in (-1, 1):
            m.boule("Canon", (s * 3.6, 10, 46.6), 1.3, "noir")
            m.lame("Canon", [(s * 4, 0, 40), (s * 11, -3, 37), (s * 14, -6, 32)], [2.4, 4, .8], (.2 * s, 1, .4), lambda t, l: "laque_c" if l > .7 else "neige_c")
            m.lame("Canon", [(0, 0, 23), (s * 6, 3, 18), (s * 11, 5, 21)], [2, 4, .8], (0, 1, .3), "laque_c")
            m.branche("Canon", [(s * 2.6, 13, 44.6), (s * 5, 16, 42)], [.8, .4], "or")
        m.lame("Canon", [(0, -9, 32), (0, -13, 40), (0, -7, 47)], [2, 4, .5], (1, 0, 0), "laque_c")
    else:                                        # lune et couronne céleste
        m.boule("Canon", (0, 0, 20), (6.6, 6.6, 6), ton("or"))
        for i, x, y, a in cercle(6, 1, .2):
            m.lame("Canon", [(x * 3, y * 3, 22), (x * 9, y * 9, 30), (x * 8, y * 8, 40)], [2.4, 4, .4], (-x, -y, .4), lambda t, l: "or" if l > .8 else "petale_c", ep=.9)
        m.boule("Canon", (0, 0, 40), 8.4, lambda x, y, z: "neige_s" if bruit(x // 3, y // 3, z // 3, 8) > .74 else "neige_c" if bruit(x // 2, y // 2, z // 2, 3) > .4 else "neige")
        m.remplir("Canon", (0, 0, 42), (18, 2, 18), lambda x, y, z: abs(y) < 1.3 and math.hypot(x, z - 41) < 17 and math.hypot(x, z - 46) > 14.4, ton("or"))
        for i in range(5):
            a = math.radians(-160 + i * 35)
            m.sakura("Canon", (math.cos(a) * 15.6, 1.4, 41 + math.sin(a) * 15.6), 3, 1, 1)
    for i, p in enumerate(((10, 0, 40), (-8, 8, 48), (0, -10, 56)), 1):
        q = (p[0] * 1.7, p[1] * 1.7, p[2]) if n > 1 else p
        m.gemme(f"Eclat{i}", q, (2.4, 2.4, 4.4), (("venin", "venin_c", "feuille_c"), ("jade", "jade_c", "or_c"), ("or", "or_c", "neige_c"))[n - 1])


# -------------------------------------------------------------------------- pomme de pin
def pomme(m, n):
    m.octo("Socle", 0, 3, 19, ton("pierre"), 18)
    if n == 1:
        m.cylindre("Socle", 0, 13, 15, veines("bois", 2), rayon2=12.6)
        m.cylindre("Socle", 12, 13.6, 13, lambda x, y, z: "or" if math.hypot(x, y) > 11.6 else "coupe" if int(math.hypot(x, y)) % 3 else "bois_c")
        for i, x, y, a in cercle(6, 1, .4):
            m.branche("Socle", [(x * 13, y * 13, 6), (x * 22, y * 22, 1.4)], [3, 1.3], veines("bois", 2))
            m.feuillage("Socle", (x * 18, y * 18, 4), (4, 4, 2.2), "mousse")
    else:
        m.socle(n, 9, "pierre" if n == 2 else "encre", "or", r=19)
        m.octo("Socle", 8, 13, 12, ton("encre"), 10)
        m.octo("Socle", 11, 12.6, 11.4, "or")
    metal = ("or", "acier", "or")[n - 1]
    peau = ("laque", "nuit", "encre")[n - 1]
    m.cylindre("Tourelle", 13, 21, 8.4, ton("encre"))
    m.anneau("Tourelle", (0, 0, 18), 8.8, 1.4, metal)
    m.boite("Tourelle", (-14, -4, 17), (14, 4, 21), ton(peau))
    for s in (-1, 1):
        m.lame("Tourelle", [(s * 14, 0, 18), (s * 14, 0, 35)], [8, 6], (1, 0, 0), lambda t, l: metal if l > .84 else peau, ep=1.5)
        m.cylindre("Tourelle", s * 15.6 - 1, s * 15.6 + 1, 4.4, metal, 0, (0, 30))
        if n == 1:
            m.sakura("Tourelle", (s * 16.8, 0, 30), 4.4, 0, s)
        elif n == 2:                             # épaulières de samouraï
            for k in range(3):
                m.lame("Tourelle", [(s * (15 + k * 1.6), -8, 38 - k * 5), (s * (15 + k * 1.6), 8, 38 - k * 5)], 3, (1, 0, .35 * s), lambda t, l, k=k: "or" if l > .8 else "laque" if k % 2 else "nuit", ep=1.1)
        else:                                    # tambours du tonnerre
            m.cylindre("Tourelle", s * 19 - 3, s * 19 + 3, 7.6, lambda x, y, z: "laque" if abs(abs(x) - 19) < 2 else "ivoire", 0, (0, 34))
            m.anneau("Tourelle", (s * 22, 0, 34), 7.2, 1, "or", 0)
            m.anneau("Tourelle", (s * 16, 0, 34), 7.2, 1, "or", 0)
            m.remplir("Tourelle", (s * 22.6, 0, 34), (1, 5, 5), lambda x, y, z: abs(x - s * 22.4) < 1 and abs(math.hypot(y, z - 34) - 3.6 - 1.4 * math.sin(3 * math.atan2(z - 34, y))) < 1, "encre")
    m.boule("Canon", (0, -10, 30), (11, 12, 11), ton(("feuille", "nuit", "encre")[n - 1]))
    m.anneau("Canon", (0, -3, 30), 11, 1.6, metal, 1)
    for a in range(-3, 4):                       # aiguilles, panache ou éclairs
        c = ("feuille_c" if a % 2 else "mousse", "laque_c" if a % 2 else "laque", "or_c" if a % 2 else "braise_c")[n - 1]
        m.lame("Canon", [(a * 2.4, -17, 33), (a * 5, -27, 38 - abs(a)), (a * 7, -33, 46 - abs(a) * 3)], [2, 2.2, .4], (0, .6, 1), c)
    r = "Rotor"

    def pin(x, y, z):
        q = math.hypot(x, z - 30)
        k = y / 26
        return 0 < y < 26 and q < 11.4 - k * 3.6 + 1.5 * ((y % 5.2) / 5.2)

    def col(x, y, z):
        a = math.atan2(z - 30, x)
        k = int(y / 5.2)
        f = (a * 8 / math.tau + k * .5) % 1
        base = ("braise", "acier", "laque")[n - 1]
        if y % 5.2 > 4 or abs(f - .5) > .42:
            return ("or", "acier_c", "or")[n - 1] if y % 5.2 > 4 else "encre"
        return base + ("_c" if abs(f - .5) < .14 else "_s" if y % 5.2 < 1.2 else "")
    m.remplir(r, (0, 13, 30), (13, 14, 13), pin, col)
    for i in range(6):
        a = i * math.tau / 6
        x, z = 6.4 * math.cos(a), 30 + 6.4 * math.sin(a)
        m.cylindre(r, 24, 38, 2.6, ton(("bois", "acier", "encre")[n - 1]), 1, (x, z))
        m.cylindre(r, 35, 38.6, 3.1, metal, 1, (x, z))
        m.cylindre(r, 37, 38.8, 1.7, ("braise_c", "noir", "cyan_c")[n - 1], 1, (x, z))
    m.cylindre(r, 26, 29, 10, metal, 1, (0, 30))
    m.gemme(r, (0, 31, 30), (3, 6, 3), (("braise", "braise_c", "or_c"), ("cyan", "cyan_c", "cyan_s"), ("cyan", "cyan_c", "neige_c"))[n - 1])
    if n == 2:                                   # casque kabuto
        m.remplir("Canon", (0, -8, 32), (14, 14, 14), lambda x, y, z: z > 31 and math.dist((x, y, z), (0, -8, 30)) < 13.4, lambda x, y, z: "or" if abs(math.sin(math.atan2(x, y + 8) * 4)) < .16 else "nuit")
        for s in (-1, 1):
            m.lame("Canon", [(s * 2, 1, 41), (s * 9, 1, 48), (s * 11, 0, 58)], [2.4, 2.6, .4], (0, 1, 0), "or_c", ep=1)
        m.boule("Canon", (0, 3, 40), (2.6, 2, 2.6), "laque_c")
    if n == 3:                                   # cornes de Raijin
        for s in (-1, 1):
            m.branche("Canon", [(s * 6, -10, 39), (s * 11, -9, 46), (s * 9, -6, 54)], [3, 2.2, .4], lambda x, y, z: "or" if int(z) % 4 else "or_s")
            m.branche("Canon", [(s * 7, 0, 41), (s * 11, 2, 47), (s * 7, 4, 50), (s * 12, 6, 58)], [1.6, 1.4, 1.2, .3], "cyan_c")


FORMES = {
    "Baliste": baliste, "Catapulte": catapulte, "Tournesol": tournesol, "MortierChampignon": mortier, "CracheGraines": crache, "TotemLucioles": totem,
    "Ruche": ruche, "CristalSakura": cristal, "Dionee": dionee, "MoulinPetales": moulin, "LotusSoigneur": lotus, "PommeDePin": pomme,
}


def amelioree(nom, base, n):
    m = Fin(base)
    FORMES[nom](m, n)
    # rien sous le sol : la tourelle est posée sur sa case
    for p in [p for p in m.blocs if p[2] < 0]:
        del m.blocs[p]
    return m
