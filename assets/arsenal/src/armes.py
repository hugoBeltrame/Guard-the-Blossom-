"""Seize armes, chacune avec une version améliorée fabriquée avec le butin des insectes.

La poignée est à l'origine : la lame monte vers +Z, le tranchant (ou le tir) va vers +Y.
Dans Roblox, la prise par défaut d'un Tool la tient donc dans le bon sens.
"""
import math

from base import (Objet, bambou, bois, bruit, corde, jade, lianes, melange, or_, pierre, rose, violet)

T = .16


def manche(m, bas, haut, couleur, r=1.6, os="Arme"):
    m.cylindre(os, bas, haut, r, couleur)


def grip(m, a=-4, b=4, noms=("violet", "violet_s"), r=1.6):
    m.cylindre("Arme", a, b, r, lambda x, y, z: noms[int(z + 90) // 2 % 2])


def nouvel(taille=T):
    m = Objet(taille)
    m.joint("Arme", "Racine", (0, 0, 0))
    return m


def petales_volants(m, e, places):
    """Pétales (ou éclats) détachés qui flottent autour de la version améliorée."""
    for n, (x, y, z) in enumerate(places, 1):
        os = m.joint(f"Eclat{n}", "Arme", (x, y, z))
        if e:
            s = 1 if n % 2 else -1             # un pétale plat, échancré au bout
            for a, b, c in ((0, -1, 0), (0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (-1, 1, 1), (1, 2, 1), (-1, 0, 0)):
                m.blocs[(x, y + a * s, z + b)] = (os, "lueur_rose_c" if c else "lueur_rose")


def pompon(m, z, coul="rouge"):
    os = m.joint("Pompon", "Arme", (0, 0, z))
    m.boite(os, (-1, -1, z - 4), (0, 0, z), "corde")
    m.boite(os, (-1, -1, z - 8), (1, 1, z - 4), coul)
    m.boite(os, (-1, -1, z - 5), (1, 1, z - 4), "or")


def cristal(m, os, centre, rayons, noms=("lueur_violet", "lueur_rose", "lueur_violet")):
    m.bulle(os, centre, rayons, melange(noms, 31), exposant=1.15)


def epee(e):
    m = nouvel()
    grip(m, -6, 6, ("tuile_c", "tuile") if e else ("violet", "violet_s"))
    m.bulle("Arme", (0, 0, -7.5), (2.2, 2.2, 1.7), or_)
    pompon(m, -8, "petale_s" if e else "rouge")

    def garde(x, y, z):
        r = math.hypot(x, y)
        return r < (6.6 if e else 5.4) * (.62 + .38 * abs(math.cos(2.5 * math.atan2(y, x)))) and 6 < z < 8
    m.remplir("Arme", (0, 0, 7), (7, 7, 1), garde, lambda x, y, z: "or" if math.hypot(x, y) < 2 else rose(x, y, z))
    fin = 42 if e else 37

    def lame(x, y, z):
        c = -(z - 8) ** 2 * .0055
        l = 2.6 * min(1, (fin - z) / 6 + .15) + (.9 if e and 9 < z < 13 else 0)
        return abs(x) < 1 and 8 < z < fin and -l + c < y < l + c

    def teinte(x, y, z):
        d = y + (z - 8) ** 2 * .0055
        if d > 1.2:
            return "lueur_rose_c" if e else "blanc"
        if d > -.8:
            return "lueur_rose" if e else "petale_c"
        return "petale_s" if bruit(0, y // 1, z // 1) > .3 else "petale"
    m.remplir("Arme", (0, -3, 24), (1, 9, 20), lame, teinte)
    petales_volants(m, e, [(5, 2, 18), (-5, -4, 26), (4, -7, 34)])
    return m


def hache(e):
    m = nouvel()
    m.tige("Arme", [(0, 1, -9), (0, 0, 0), (0, 0, 14), (0, .5, 27)], 1.6, bois(2))
    grip(m, -7, 4, ("corde", "corde_s"), 1.9)
    c = [(-3, 17), (3, 17), (8, 13), (13, 11), (14.5, 19), (13, 27), (8, 25), (3, 22), (-3, 23), (-6, 20)]
    m.plaque("Arme", c, (lambda x, y, z: "lueur_violet" if y > 11.8 - ((z - 19) / 8) ** 2 else violet(x, y, z)) if e
             else (lambda x, y, z: "ivoire" if y > 12 - ((z - 19) / 8) ** 2 else pierre(x, y, z)), 1.9)
    m.creuser((-2, 13, 0), (-1, 15, 40))
    m.creuser((1, 13, 0), (2, 15, 40))
    for z in (16, 23):
        m.boite("Arme", (-3, -3, z), (3, 3, z + 2), corde())
    m.touffe("Arme", (0, -2, 27), (3.2, 3.2, 2.2), ("petale", "petale_c") if e else ("feuille_c", "mousse"))
    if e:
        cristal(m, "Arme", (0, -7, 20), (2, 4.5, 2.6))
    petales_volants(m, e, [(4, 15, 28), (-4, 17, 10), (3, -8, 27)])
    return m


def pioche(e):
    m = nouvel()
    m.tige("Arme", [(0, 0, -9), (0, 0, 27)], 1.6, bois(2))
    grip(m, -7, 4, ("corde", "corde_s"), 1.9)
    m.tige("Arme", [(0, -15, 16), (0, -8, 22), (0, 0, 24), (0, 8, 22), (0, 15, 16)], [.7, 2, 2.7, 2, .7],
           (lambda x, y, z: "lueur_cyan" if abs(y) > 9 else jade(x, y, z)) if e
           else (lambda x, y, z: "pierre_c" if abs(y) > 10 else pierre(x, y, z)))
    m.boite("Arme", (-3, -3, 21), (3, 3, 27), corde())
    m.fleur("Arme", (3, 0, 24), 0, 1)
    m.fleur("Arme", (-4, 0, 24), 0, -1)
    petales_volants(m, e, [(4, 13, 22), (-4, -13, 22), (0, 0, 31)])
    return m


def masse(e):
    m = nouvel(.17)
    manche(m, -11, 22, bois(2, True))
    grip(m, -9, 4, ("corde", "corde_s"), 1.9)
    m.cylindre("Arme", -10, 11, 6, lambda x, y, z: "coupe" if (y < -9 or y > 10) and math.hypot(x, z - 24) < 5 and
               int(math.hypot(x, z - 24)) % 2 == 0 else ("bois_c" if y < -9 or y > 10 else bois(1)(x, y, z)), 1, (0, 24))
    for y in (-7, 6):
        m.cylindre("Arme", y, y + 2, 6.7, or_ if e else corde(), 1, (0, 24))
    m.surface("Arme", lambda x, y, z: z > 28 and bruit(x // 1, y // 1, 0, 2) > .25 and abs(y) < 6,
              melange(("petale", "petale_c") if e else ("mousse", "mousse_s", "mousse")))
    if e:
        for x, z in ((0, 24), (3.5, 27), (-3.5, 27), (3.5, 21), (-3.5, 21)):
            m.tige("Arme", [(x, 10, z), (x, 15, z)], [1.8, .5], "lueur_braise")
    else:
        m.fleur("Arme", (5, 0, 25), 0, 1, True)
        m.fleur("Arme", (-7, 0, 25), 0, -1, True)
    petales_volants(m, e, [(9, 4, 30), (-9, -3, 32), (0, -14, 25)])
    return m


def lance(e):
    m = nouvel()
    manche(m, -24, 27, bambou(2, 9))
    grip(m, -4, 4, ("rouge", "rouge_s"), 1.9)
    m.cylindre("Arme", 25, 29, 2.6, or_ if e else corde())
    c = [(-4, 30), (0, 27.5), (4, 30), (3, 36), (0, 46 if e else 42), (-3, 36)]
    m.plaque("Arme", c, (lambda x, y, z: "lueur_or" if abs(y) < 1 or z > 40 else "noir") if e
             else (lambda x, y, z: "pierre_c" if abs(y) > 1.5 or z > 38 else "pierre"), 1.2)
    if e:
        for s in (-1, 1):
            m.tige("Arme", [(0, s * 3, 28), (0, s * 7, 31), (0, s * 6, 36)], [1.3, 1.1, .6], "miel")
    for s in (-1, 1):
        os = m.joint("Ruban_A" if s > 0 else "Ruban_B", "Arme", (0, s * 2, 26))
        m.plaque(os, [(s * 2, 26), (s * 4, 25), (s * 6, 15), (s * 4, 17), (s * 3, 14)] if s > 0 else
                 [(-2, 26), (-4, 25), (-5, 18), (-4, 19), (-3, 17)], "petale" if e else "rouge", .6, centre=.5)
    m.touffe("Arme", (0, 0, 24), (2.8, 2.8, 1.6), ("petale", "petale_c") if e else ("feuille", "feuille_c"))
    petales_volants(m, e, [(4, 3, 34), (-4, -3, 38), (3, -5, 30)])
    return m


def faux(e):
    m = nouvel()
    m.tige("Arme", [(0, 2, -22), (0, -1, -6), (0, 0, 8), (0, -2, 28)], 1.6, rose if e else bois(2, True))
    grip(m, -4, 4, ("corde", "corde_s"), 2)
    m.tige("Arme", [(0, 0, 13), (0, 5, 14)], [1.4, 1.1], bois(2, True))
    lame = [(-4, 26), (-3, 32), (6, 34), (15, 31), (22, 24), (25, 14), (20, 21), (13, 26), (5, 28), (0, 27)]
    m.plaque("Arme", lame, lambda x, y, z: ("lueur_rose_c" if e else "bambou_c") if z < 33 - (max(0, y) / 9) ** 2 * 1.75 - 3
             else (rose(x, y, z) if e else lianes(x, y, z)), 1.2)
    for y, z in ((6, 25.5), (11, 24.5), (16, 21.5), (20, 17)):   # dents de la patte de mante
        m.tige("Arme", [(0, y, z + 2), (0, y - 1.5, z - 1.5)], [1.1, .5], "ivoire")
    m.boite("Arme", (-2, -5, 25), (2, 1, 29), corde())
    m.fleur("Arme", (2, -2, 27), 0, 1, e)
    m.fleur("Arme", (-3, -2, 27), 0, -1, e)
    petales_volants(m, e, [(4, 10, 36), (-4, 18, 32), (3, 24, 26)])
    return m


def dague(e):
    """Se porte par paire : une copie dans chaque main."""
    m = nouvel(.15)
    grip(m, -5, 4, ("miel", "noir"))
    m.bulle("Arme", (0, 0, -6), (2, 2, 1.5), "or")
    m.boite("Arme", (-2, -4, 4), (2, 5, 6), or_)
    c = [(-2.5, 6), (3, 6), (4, 12), (2.6, 19), (0, 27 if e else 23), (-1.5, 14)]
    m.plaque("Arme", c, lambda x, y, z: ("lueur_vert" if e else "ivoire") if y > 1 else ("noir" if int(z) % 5 < 2 else "miel"), 1.1)
    m.fleur("Arme", (2, 0, 5), 0, 1)
    pompon(m, -7, "lueur_vert" if e else "miel")
    return m


def bouclier(e):
    m = nouvel(.19)
    grip(m, -3, 3, ("corde", "corde_s"))
    m.boite("Arme", (-1, 0, 3), (1, 4, 5), "bois_s")
    m.boite("Arme", (-1, 0, -5), (1, 4, -3), "bois_s")
    r = lambda x, z: abs(x / 11) ** 2.3 + abs(z / 14.5) ** 2.3
    teinte = violet if e else jade
    m.remplir("Arme", (0, 5, 0), (12, 4, 15), lambda x, y, z: r(x, z) < 1 and 0 <= y - 3 - 3.4 * (1 - r(x, z)) < 2.2,
              lambda x, y, z: "or" if r(x, z) > .74 else ("noir" if abs(x) < 1 or (abs(z - 5) < 1) else teinte(x, y, z)))
    m.tige("Arme", [(0, 7, 5), (0, 12, 7), (0, 14, 12)], [2.4, 1.8, .9], "ivoire" if not e else "lueur_violet")
    for s in (-1, 1):
        m.tige("Arme", [(s * 8, 5, 10), (s * 11, 7, 14)], [1.5, .6], "ivoire")
        if e:
            cristal(m, "Arme", (s * 6, 8, -4), (1.6, 3, 3.6))
        else:
            m.fleur("Arme", (s * 5.5, 7.6, -5), 1, 1, True)
    if not e:
        m.touffe("Arme", (0, 5, -12), (5, 2, 2), ("mousse", "mousse_s", "feuille_c"))
    petales_volants(m, e, [(13, 6, 8), (-13, 6, 2), (0, 8, 18)])
    return m


def sceptre(e):
    m = nouvel()
    m.tige("Arme", [(0, 0, -20), (.6, .6, -8), (0, 0, 4), (-.6, 0, 16), (0, 0, 25)], [1.2, 1.5, 1.6, 1.6, 2], violet if e else bois(2, True))
    grip(m, -4, 4, ("petale_s", "violet"), 2)
    for a in range(4):                         # branches qui enserrent la fleur
        c, s = math.cos(a * math.pi / 2 + .8), math.sin(a * math.pi / 2 + .8)
        m.tige("Arme", [(0, 0, 24), (6 * c, 6 * s, 28), (6.6 * c, 6.6 * s, 34), (3.4 * c, 3.4 * s, 40)], [1.8, 1.4, 1.2, .7], bois(2, True))
        m.touffe("Arme", (6.6 * c, 6.6 * s, 34), (2, 2, 2), ("petale", "petale_c", "petale_s"))
    coeur = m.joint("Coeur", "Arme", (0, 0, 33))
    if e:
        cristal(m, coeur, (0, 0, 37), (5, 5, 11), ("lueur_violet", "lueur_cyan", "lueur_violet"))
    else:
        m.bulle(coeur, (0, 0, 33), (3.2, 3.2, 3.2), melange(("lueur_rose", "lueur_rose_c")))
    petales_volants(m, True, [(9, 0, 36), (-6, 8, 31), (-5, -8, 39)])
    return m


def arc(e):
    m = nouvel()
    long, creux = 24, 8
    y = lambda z: 2 - (z / long) ** 2 * creux
    grip(m, -4, 4, ("corde", "corde_s"), 2)
    for s, n in ((1, "H"), (-1, "B")):
        br = m.joint(f"Branche_{n}", "Arme", (0, y(4), s * 4))
        m.tige(br, [(0, y(z), s * z) for z in (4, 10, 16, 21, 24)], [2, 1.9, 1.6, 1.3, 1], rose if e else bois(2))
        m.touffe(br, (0, y(12) + 1, s * 12), (2.6, 2.6, 2), ("petale", "petale_c", "petale_s") if e else ("feuille", "feuille_c"))
        if e:
            m.tige(br, [(0, y(18), s * 18), (0, y(18) + 5, s * 21)], [1.2, .5], "lueur_rose")
        else:
            m.fleur(br, (1.6, y(17), s * 17), 0, 1)
        co = m.joint(f"Corde_{n}", br, (0, y(long), s * long))
        a, b = (0, s * long) if s > 0 else (s * long, 0)
        m.boite(co, (-1, y(long) - .5, a), (0, y(long) + .5, b), "lueur_rose_c" if e else "ivoire")
    m.infos["arc"] = {"plan": "zy", "pivot": (4, y(4)), "bout": (long, y(long)), "tir": 12}
    f = m.joint("Fleche", "Arme", (0, y(long), 0))
    m.boite(f, (-1, y(long), -1), (0, y(long) + 22, 0), "bambou")
    m.plaque(f, [(y(long) + 21, -2.6), (y(long) + 27, -.5), (y(long) + 21, 1.6)], "lueur_rose" if e else "pierre_c", 1, centre=-.5)
    m.plaque(f, [(y(long), -2.6), (y(long) + 5, -2.6), (y(long) + 5, 1.6), (y(long), 1.6)], "petale", .6, centre=-.5)
    petales_volants(m, e, [(4, 3, 14), (-4, 3, -14), (3, 6, 22)])
    return m


def arbalete(e):
    m = nouvel()
    grip(m, -5, 3, ("corde", "corde_s"))
    m.boite("Arme", (-2, -13, 3), (2, 17, 7), bambou(1, 8) if not e else violet)
    m.boite("Arme", (-1, -9, 7), (1, 17, 8), "bois_s")
    m.plaque("Arme", [(-13, 7), (-18, 8), (-18, 0), (-12, 3)], bois(1, True), 2)
    m.boite("Arme", (-3, 13, 2), (3, 17, 8), or_ if e else corde())
    for s, n in ((1, "D"), (-1, "G")):
        br = m.joint(f"Branche_{n}", "Arme", (s * 2, 16, 6))
        m.tige(br, [(s * 2, 16, 6), (s * 9, 14, 6), (s * 15, 9, 6)], [2, 1.7, 1], rose if e else bambou(0, 6))
        m.touffe(br, (s * 6, 16, 6), (2.4, 1.8, 2.2), ("petale", "petale_c") if e else ("feuille", "feuille_c"))
        co = m.joint(f"Corde_{n}", br, (s * 15, 8.5, 8.5))
        m.boite(co, (0 if s > 0 else -15, 8, 8), (15 if s > 0 else 0, 9, 9), "lueur_rose_c" if e else "ivoire")
    m.infos["arc"] = {"plan": "xy", "pivot": (2, 16), "bout": (15, 8.5), "tir": 11}
    f = m.joint("Fleche", "Arme", (0, 8.5, 8.5))
    m.boite(f, (-1, 9, 8), (1, 22, 10), "bois_c")
    m.plaque(f, [(-2.2, 21), (2.2, 21), (0, 27)], "lueur_violet" if e else "pierre_c", 1, axe=2, centre=9)
    m.fleur("Arme", (0, 17.4, 5), 1, 1, True)
    petales_volants(m, e, [(7, 18, 12), (-7, 18, 12), (0, -12, 12)])
    return m


def fronde(e):
    m = nouvel(.15)
    grip(m, -7, 4, ("corde", "corde_s"), 1.9)
    m.tige("Arme", [(0, 0, -8), (0, 0, 6)], 1.6, bois(2))
    for s, n in ((1, "D"), (-1, "G")):
        m.tige("Arme", [(0, 0, 5), (s * 5, 0, 10), (s * 6, 0, 18)], [1.8, 1.7, 1.4], rose if e else bois(2))
        m.cylindre("Arme", 15, 17, 2.1, "lueur_or" if e else "corde", centre=(s * 6, 0))
        el = m.joint(f"Elastique_{n}", "Arme", (s * 6, -1, 16))
        m.tige(el, [(s * 6, -1.5, 16), (s * 1.5, -1.5, 6)], .75, "champi")
    m.touffe("Arme", (3.5, 0, 9), (2, 2, 1.6))
    p = m.joint("Poche", "Arme", (0, -1.5, 5))
    m.bulle(p, (0, -1.5, 5), (2.6, 1.6, 2.2), "bois_s")
    b = m.joint("Caillou", "Poche", (0, -1.5, 5))
    m.bulle(b, (0, 0, 5.5), (2, 2, 2), "lueur_or" if e else pierre)
    return m


def canon(e):
    """Tromblon : un gros bambou qui crache des graines."""
    m = nouvel()
    grip(m, -6, 3, ("corde", "corde_s"))
    m.plaque("Arme", [(-3, 2), (-14, 5), (-16, -1), (-10, -1), (-3, -2)], bois(1), 2)
    corps = m.joint("Canon", "Arme", (0, 0, 5))
    m.cylindre(corps, -5, 18, 3.6, violet if e else bambou(1, 8), 1, (0, 5.5))
    m.cylindre(corps, 17, 23, 3.8, rose if e else bambou(1, 8), 1, (0, 5.5), 6)
    m.cylindre(corps, 20, 24, 3.2, "lueur_braise" if e else "noir", 1, (0, 5.5))
    for y in (-4, 6, 14):
        m.cylindre(corps, y, y + 2, 4.4, or_ if e else corde(), 1, (0, 5.5))
    ba = m.joint("Barillet", "Canon", (0, 1, 11))
    m.bulle(ba, (0, 1.5, 11), (3, 4, 3.4), lambda x, y, z: "bois_s" if int(y + z + 50) % 3 == 0 else "bois_c")
    m.touffe(ba, (0, 1.5, 14.5), (1.6, 1.6, 1.4))
    m.fleur(corps, (3.6, 10, 6), 0, 1, True)
    petales_volants(m, e, [(6, 20, 12), (-6, 16, 12), (0, 8, 14)])
    return m


def bombe(e):
    """Lanterne-luciole à lancer."""
    m = nouvel(.18)
    m.cylindre("Arme", -5, 5, 5, lambda x, y, z: ("bambou_s" if e else "bois_s") if max(abs(x), abs(y)) > 3.2 and min(abs(x), abs(y)) > 1.6
               else ("lueur_vert" if e else "lueur_or"))
    for z in (-7, 5):
        m.cylindre("Arme", z, z + 2, 5.7, lambda x, y, z: "bois" if not e else violet(x, y, z))
    m.cylindre("Arme", 7, 10, 4, "tuile" if e else "rouge", rayon2=1.8)
    m.fleur("Arme", (0, 5, 0), 1, 1)
    me = m.joint("Meche", "Arme", (0, 0, 10))
    m.tige(me, [(0, 0, 10), (0, 1, 13), (0, 3, 15)], .8, "corde")
    m.bulle(me, (0, 3.5, 16), (1.4, 1.4, 1.4), "lueur_braise")
    for n, s in enumerate((-1, 1), 1):
        a = m.joint(f"Aile{n}", "Arme", (s * 3, -3, 8))
        m.plaque(a, [(s * 3, -4), (s * 9, -1), (s * 10, -6), (s * 5, -8)], "petale_c" if e else "ivoire", .5, axe=2, centre=8.5)
    return m


def fouet(e):
    m = nouvel()
    grip(m, -6, 5, ("bois_s", "corde_s"), 2)
    m.bulle("Arme", (0, 0, -7), (2.4, 2.4, 1.8), or_)
    parent, n = "Arme", 9
    for i in range(1, n + 1):
        z = 5 + (i - 1) * 6
        os = m.joint(f"Lien{i}", parent, (0, 0, z))
        r = 1.8 - .11 * i
        m.cylindre(os, z - .9, z + 6, r, rose if e else lianes)
        cote = 1 if i % 2 else -1
        m.tige(os, [(0, cote, z + 3), (0, cote * 4, z + 4.5)], [1, .5], "lueur_rose" if e else "ivoire")
        if i % 3 == 0:
            m.fleur(os, (1.2, 0, z + 3), 0, 1)
        parent = os
    m.bulle(parent, (0, 0, 60), (2, 2, 2.6), "lueur_rose" if e else "petale")
    m.infos["liens"] = n
    return m


def eventail(e):
    m = nouvel()
    grip(m, -7, 1, ("rouge", "rouge_s") if not e else ("tuile", "tuile_c"))
    m.bulle("Arme", (0, 0, 1), (2.6, 2.6, 2.6), or_)
    n = 9
    for i in range(n):
        a = math.radians(-72 + i * 18)
        os = m.joint(f"Lame{i + 1}", "Arme", (0, 0, 1))
        # la lame est dessinée dans son secteur : ouvert = position de repos
        def secteur(x, y, z, a=a, i=i):
            r, b = math.hypot(y, z - 1), math.atan2(y, z - 1)
            return 3 < r < (28 if e else 25) - 1.6 * abs(math.sin((b - a) * 10)) and abs(b - a) <= math.radians(9.01) \
                and (0 < x < 1 if i % 2 else -1 < x < 0)

        def teinte(x, y, z, a=a, i=i):
            r, b = math.hypot(y, z - 1), math.atan2(y, z - 1)
            if r < 12:
                return "bois_s" if abs(b - a) < 1.2 / max(r, 1) else None
            if r > (26 if e else 23):
                return "lueur_rose" if e else "or"
            return ("petale_s" if 16 < r < 18 else ("petale" if i % 2 else "petale_c")) if not e else \
                ("lueur_rose_c" if 16 < r < 18 else ("violet" if i % 2 else "violet_c"))
        m.remplir(os, (0, 0, 13), (1, 28, 28), secteur, teinte)
    m.infos["lames"] = n
    pompon(m, -7, "petale" if e else "rouge")
    return m


ARMES = {   # nom -> (fabrique, version améliorée, geste du personnage)
    "EpeePetale": (epee, "EpeeGrandSakura", "Epee"),
    "HachePierre": (hache, "HacheCristal", "Recolte"),
    "PiochePierre": (pioche, "PiocheJade", "Recolte"),
    "MasseTronc": (masse, "MasseBraise", "Lourd"),
    "LanceBambou": (lance, "LanceFrelon", "Estoc"),
    "FauxMante": (faux, "FauxOrchidee", "Faux"),
    "DagueDard": (dague, "DagueVenin", "Dagues"),
    "BouclierScarabee": (bouclier, "BouclierCristal", "Parade"),
    "SceptreFleur": (sceptre, "SceptreCristal", "Sort"),
    "ArcBranche": (arc, "ArcFleuri", "TirArc"),
    "ArbaleteBambou": (arbalete, "ArbaleteViolette", "TirArbalete"),
    "FrondeFourche": (fronde, "FrondeDoree", "TirFronde"),
    "CanonGraines": (canon, "CanonBraise", "TirCanon"),
    "BombeLuciole": (bombe, "BombeToxique", "Lancer"),
    "FouetLiane": (fouet, "FouetRose", "Fouet"),
    "EventailPetale": (eventail, "EventailTempete", "Eventail"),
}
