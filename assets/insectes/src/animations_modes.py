"""Animations des espèces de especes_modes.py (mêmes règles que animations.py)."""
import math

from animations import (TAU, antennes, battre, cles, machoires, marcher, pattes_vol, recul, se_retourner, sin,
                        sortir_de_terre, tomber, trembler)
from animations_boss import secousse
from animations_renforts import chaine


# -- Cloporte --------------------------------------------------------------
CL_AV, CL_AR = ("Avant", "Tete"), ("Arriere1", "Arriere2", "Arriere3")


def boule(p, f):
    """Se roule en boule (f = 1) : chaque anneau se referme sous le précédent."""
    chaine(p, CL_AV, CL_AR, lambda i: f * (-52 * i if i > 0 else -46 * i))


def cloporte_repos(p, t):
    p.bouger("Corps", z=.35 * sin(t))
    chaine(p, CL_AV, CL_AR, lambda i: 2 * sin(t - i * .1))
    p.tourner("Tete", z=7 * sin(t))
    antennes(p, t * 2, 12)


def cloporte_marche(p, t):
    marcher(p, t, 7, 2.4)
    p.bouger("Corps", z=.4 * sin(t * 2))
    chaine(p, CL_AV, CL_AR, lambda i: 4 * sin(t * 2 - i * .18))
    p.tourner("Corps", y=3 * sin(t))
    antennes(p, t * 2, 9, 5)


def cloporte_attaque(p, t):
    # Se met en boule, roule en avant de tout son poids, puis se déplie.
    f = cles(t, (0, 0), (.22, 1), (.56, 1), (.8, 0))
    boule(p, f)
    p.bouger("Corps", y=cles(t, (0, 0), (.26, -5), (.54, 11), (.68, 9), (1, 0)), z=5 * f + cles(t, (.26, 0), (.4, 5), (.54, 0), (.6, 2), (.68, 0)))
    p.tourner("Corps", x=-360 * cles(t, (.24, 0), (.56, 1)))
    p.libre, p.repli = f, f
    antennes(p, t, 4, 40 * f)


def cloporte_touche(p, t):
    r = recul(t)
    boule(p, .32 * max(0, r))
    p.bouger("Corps", y=-1.5 * r)
    p.tourner("Corps", y=5 * r)
    p.deux("Antenne_*1", x=30 * r)


def cloporte_mort(p, t):
    # Bascule sur le dos et se referme à moitié.
    se_retourner(p, t, 3)
    boule(p, cles(t, (.4, 0), (.7, .75), (.8, .6), (1, .66)))
    p.deux("Antenne_*1", x=cles(t, (.1, 0), (.5, -50)))


def cloporte_apparition(p, t):
    # Sort en boule de la terre, puis se déplie.
    f = cles(t, (0, 1), (.55, 1), (.85, 0))
    boule(p, f)
    p.bouger("Corps", z=5 * f + cles(t, (0, -34), (.15, -28), (.42, 12), (.56, 0), (.64, 3), (.72, 0)))
    p.tourner("Corps", x=-360 * cles(t, (0, 0), (.56, 1)))
    p.libre, p.repli = f, f
    antennes(p, t * 3, 12 * (1 - f))


# -- Perce-oreille ---------------------------------------------------------
PQ = ("Queue1", "Queue2", "Queue3")


def ventre(p, x=0, z=0):
    """x < 0 relève l'abdomen, qui passe par-dessus le dos."""
    for os in PQ:
        p.tourner(os, x=x / 3, z=z / 3)


def tenaille(p, ouvre):
    p.deux("Pince_*", z=-ouvre)


def perceoreille_repos(p, t):
    p.bouger("Corps", z=.35 * sin(t))
    p.tourner("Tete", x=2 * sin(t - .1), z=8 * sin(t))
    ventre(p, -16 + 6 * sin(t - .1), 14 * sin(t))
    tenaille(p, 8 + 8 * sin(t * 2))
    machoires(p, 6 + 6 * sin(t * 3))
    antennes(p, t * 2, 10)


def perceoreille_marche(p, t):
    marcher(p, t, 10, 3.2)
    p.bouger("Corps", z=.4 * sin(t * 2), x=.4 * sin(t))
    p.tourner("Corps", y=2.5 * sin(t), z=5 * sin(t + .1))
    p.tourner("Tete", z=-5 * sin(t))
    ventre(p, -20 + 5 * sin(t * 2), -24 * sin(t))
    tenaille(p, 6 + 6 * sin(t * 2))
    antennes(p, t * 2, 8, 6)


def perceoreille_attaque(p, t):
    # Ramène sa pince par-dessus la tête et la referme d'un coup sec.
    ventre(p, cles(t, (0, -16), (.3, -150), (.42, -168), (.54, -205), (.72, -190), (1, -16)))
    p.bouger("Corps", y=cles(t, (0, 0), (.36, -3), (.52, 5), (.72, 4), (1, 0)), z=cles(t, (0, 0), (.36, 2.4), (.52, -.8), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.36, 8), (.52, -12), (.72, -8), (1, 0)))
    tenaille(p, cles(t, (0, 8), (.34, 44), (.48, 46), (.54, -9), (.74, -7), (1, 8)))
    p.tourner("Tete", x=cles(t, (0, 0), (.36, 12), (.54, -8), (1, 0)))
    machoires(p, cles(t, (0, 6), (.4, 30), (.56, -4), (1, 6)))


def perceoreille_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-2.6 * r, z=.8 * r)
    p.tourner("Corps", x=8 * r, y=6 * r)
    ventre(p, -16 - 30 * r, 20 * r)
    tenaille(p, 8 + 26 * max(0, r))
    p.deux("Antenne_*1", x=30 * r)


def perceoreille_mort(p, t):
    se_retourner(p, t, 1.6)
    ventre(p, cles(t, (0, -16), (.2, -60), (.6, 20), (.8, -14), (1, 0)))
    tenaille(p, cles(t, (0, 8), (.2, 40), (.6, 10), (.75, 24), (1, 6)))
    p.deux("Antenne_*1", x=cles(t, (.1, 0), (.5, -60)))


def perceoreille_apparition(p, t):
    sortir_de_terre(p, t, 32)
    ventre(p, cles(t, (0, 30), (.45, -30), (.62, -110), (.8, -10), (1, -16)))
    tenaille(p, cles(t, (.4, 0), (.6, 42), (.7, -6), (.78, 30), (.86, -4), (1, 8)))
    antennes(p, t * 3, 12 * (1 - t))


# -- Cigale ----------------------------------------------------------------
def cigale_vol(p, t, cycles, penche=0):
    p.bouger("Corps", z=1.1 * sin(t), x=.7 * sin(t * 2))
    p.tourner("Corps", x=penche + 3 * sin(t - .2), y=4 * sin(t + .3))
    p.tourner("Abdomen", x=5 * sin(t - .2))
    p.tourner("Tete", x=-penche * .6, z=6 * sin(t))
    battre(p, cycles, t, -20, 46)
    pattes_vol(p, t, -penche * .6)
    antennes(p, t * 2, 8)


def cigale_repos(p, t):
    cigale_vol(p, t, 16)


def cigale_marche(p, t):
    cigale_vol(p, t, 6, -12)


def cigale_attaque(p, t):
    # Gonfle l'abdomen, puis chante si fort que tout vibre.
    g = cles(t, (0, 0), (.42, 1), (.52, 1), (.9, 0))
    cri = cles(t, (.5, 0), (.56, 1), (.78, 1), (.9, 0))
    battre(p, 12, t, -20 + 20 * g, 46 + 10 * g)
    p.bouger("Corps", y=cles(t, (0, 0), (.44, -3), (.56, 3), (1, 0)), z=3 * g, x=.5 * cri * trembler(t, 23))
    p.tourner("Corps", x=cles(t, (0, 0), (.44, 26), (.56, 10), (.8, 8), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.44, -30), (.56, 20), (.8, 14), (1, 0)) + 5 * cri * trembler(t, 20))
    p.deux("Tambour_*", x=26 * cri * trembler(t, 17), y=12 * g)
    p.deux("Tambour_*", z=14 * cri * trembler(t + .02, 17))
    p.tourner("Tete", x=cles(t, (0, 0), (.44, -16), (.56, 12), (1, 0)))
    pattes_vol(p, t, 20 * g)
    p.deux("Antenne_*1", x=30 * g)


def cigale_touche(p, t):
    r = recul(t)
    battre(p, 4, t, -20, 46)
    p.bouger("Corps", y=-4 * r, z=2 * r)
    p.tourner("Corps", x=18 * r, y=18 * r)
    p.tourner("Abdomen", x=16 * r)
    pattes_vol(p, t, 22 * r)


def cigale_mort(p, t):
    tomber(p, t, 9.6, 2)
    f = cles(t, (.1, 1), (.55, 0))
    p.deux("Aile_*1", y=f * 36 * trembler(t, 9) + (1 - f) * 10, z=-(1 - f) * 36)
    p.deux("Aile_*2", y=f * 36 * trembler(t, 9) + (1 - f) * 6, z=-(1 - f) * 18)
    p.tourner("Abdomen", x=cles(t, (.4, 0), (.9, 20)))
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", y=cles(t, (.5, 0), (.95, -26)))


def cigale_apparition(p, t):
    o = cles(t, (.2, 0), (.55, 1))
    p.bouger("Corps", z=cles(t, (0, -32), (.55, 6), (.8, -1), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 60), (.45, 34), (.7, -8), (1, 0)), y=8 * trembler(t, 5) * (1 - t))
    battre(p, 12, t, -20 * o, 46 * o)
    for a in ("Aile_*1", "Aile_*2"):
        p.deux(a, z=-60 * (1 - o))
    pattes_vol(p, t, cles(t, (0, 30), (.7, 0)))


# -- Guêpe -----------------------------------------------------------------
def guepe_vol(p, t, cycles, penche=0):
    p.bouger("Corps", z=.9 * sin(t * 2), x=1.2 * sin(t))
    p.tourner("Corps", x=penche + 2 * sin(t - .2), y=6 * sin(t + .25))
    p.tourner("Abdomen", x=5 * sin(t - .2))
    p.tourner("Abdomen2", x=8 * sin(t - .3))
    p.tourner("Tete", x=-penche * .7, z=6 * sin(t))
    battre(p, cycles, t, -30, 54)
    pattes_vol(p, t, -penche)
    machoires(p, 7 + 7 * sin(t * 3))
    antennes(p, t * 2, 6)


def guepe_repos(p, t):
    guepe_vol(p, t, 17)


def guepe_marche(p, t):
    guepe_vol(p, t, 6, -24)
    p.tourner("Abdomen", x=-14)


def guepe_attaque(p, t):
    # Trois coups de dard à toute vitesse, comme un sabreur.
    battre(p, 9, t, -30, 54)
    pique = cles(t, (.2, 0), (.28, 1), (.36, .3), (.44, 1), (.52, .3), (.62, 1.25), (.76, 1), (1, 0))
    p.bouger("Corps", y=cles(t, (0, 0), (.2, -6), (1, 0)) + 10 * pique, z=cles(t, (0, 0), (.2, 6), (1, 0)) - 3 * pique)
    p.tourner("Corps", x=cles(t, (0, 0), (.2, 24), (1, 0)) + 30 * pique, y=cles(t, (.2, 0), (.28, 10), (.44, -10), (.62, 0)))
    p.tourner("Tete", x=-26 * pique)
    p.tourner("Abdomen", x=36 * pique)
    p.tourner("Abdomen2", x=38 * pique)
    p.bouger("Dard", z=-1.6 * pique)
    pattes_vol(p, t, -24 * pique)
    machoires(p, 7 + 20 * pique)


def guepe_touche(p, t):
    r = recul(t)
    battre(p, 4, t, -30, 54)
    p.bouger("Corps", y=-5 * r, z=2 * r)
    p.tourner("Corps", x=20 * r, y=-24 * r)
    p.tourner("Abdomen", x=20 * r)
    pattes_vol(p, t, 26 * r)


def guepe_mort(p, t):
    tomber(p, t, 11, 3)
    f = cles(t, (.1, 1), (.55, 0))
    p.deux("Aile_*1", y=f * 40 * trembler(t, 9) + (1 - f) * 12, z=-(1 - f) * 30)
    p.deux("Aile_*2", y=f * 40 * trembler(t, 9) + (1 - f) * 8, z=-(1 - f) * 16)
    p.tourner("Abdomen", x=cles(t, (.4, 0), (.9, 26)))
    p.tourner("Abdomen2", x=cles(t, (.4, 0), (.9, 30)))
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", y=cles(t, (.5, 0), (.95, -24)))


def guepe_apparition(p, t):
    o = cles(t, (.15, 0), (.5, 1))
    p.bouger("Corps", z=cles(t, (0, -38), (.5, 7), (.75, -1.4), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 60), (.4, 40), (.7, -12), (1, 0)), z=720 * cles(t, (0, -1), (.65, 0)))
    battre(p, 12, t, -30 * o, 54 * o)
    for a in ("Aile_*1", "Aile_*2"):
        p.deux(a, z=-62 * (1 - o))
    p.tourner("Abdomen", x=cles(t, (0, 30), (.6, -16), (1, 0)))


# -- Phasme ----------------------------------------------------------------
def phasme_repos(p, t):
    # Se balance comme une branche dans le vent.
    p.bouger("Corps", z=.6 * sin(t * 2), x=1.6 * sin(t))
    p.tourner("Corps", y=5 * sin(t), z=3 * sin(t + .2))
    p.tourner("Cou", x=4 * sin(t * 2 - .1), z=6 * sin(t + .15))
    p.tourner("Abdomen", x=4 * sin(t * 2 - .2), z=-6 * sin(t + .1))
    p.tourner("Abdomen2", x=5 * sin(t * 2 - .3), z=-8 * sin(t + .2))
    machoires(p, 6 + 6 * sin(t * 3))
    antennes(p, t * 2, 8)


def phasme_marche(p, t):
    marcher(p, t, 15, 8, .62)
    p.bouger("Corps", z=1.2 * sin(t * 2), x=.8 * sin(t))
    p.tourner("Corps", y=3 * sin(t), x=2 * sin(t * 2 + .1))
    p.tourner("Cou", x=6 * sin(t * 2 - .1), z=-4 * sin(t))
    p.tourner("Abdomen", x=5 * sin(t * 2 - .2), z=6 * sin(t))
    p.tourner("Abdomen2", x=6 * sin(t * 2 - .3), z=8 * sin(t - .1))
    antennes(p, t * 2, 7, 5)


def phasme_attaque(p, t):
    # Lève ses deux longues pattes avant, puis les abat comme des fléaux.
    leve = cles(t, (0, 0), (.36, 1), (.46, 1), (.56, 0))
    p.tourner("Corps", x=cles(t, (0, 0), (.36, 20), (.46, 22), (.56, -10), (.72, -6), (1, 0)))
    p.bouger("Corps", y=cles(t, (0, 0), (.36, -4), (.56, 4), (1, 0)), z=cles(t, (0, 0), (.36, 3), (.56, -3), (.75, -1), (1, 0)))
    for c, s in (("D", 1), ("G", -1)):
        p.pied[f"Patte_{c}1"] = (-7 * s * leve, 8 * leve + cles(t, (.46, 0), (.56, 11), (.78, 9), (1, 0)), 44 * leve + 2 * leve * trembler(t, 6))
    p.tourner("Cou", x=cles(t, (0, 0), (.36, 14), (.56, -16), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.36, -16), (.56, 10), (1, 0)))
    machoires(p, cles(t, (0, 6), (.4, 36), (.58, -6), (1, 6)))


def phasme_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-3 * r, z=-2 * r)
    p.tourner("Corps", x=7 * r, y=8 * r)
    p.tourner("Cou", x=12 * r, z=-12 * r)
    p.tourner("Abdomen", x=-10 * r, z=10 * r)


def phasme_mort(p, t):
    # Ses pattes lâchent l'une après l'autre : il tombe comme du petit bois.
    a = cles(t, (.12, 0), (.34, .45), (.44, .4), (.66, 1), (.72, .93), (.8, 1))
    p.bouger("Corps", z=-23.4 * a, x=cles(t, (0, 0), (.2, 3), (.5, -3), (.7, 0)))
    p.tourner("Corps", y=cles(t, (0, 0), (.2, 14), (.45, -18), (.7, 8), (1, 6)), x=cles(t, (0, 0), (.15, 8), (.5, -6), (.8, 0)))
    for nom, (h, g, pied) in p.ins.pattes.items():
        s = 1 if pied[0] > 0 else -1
        p.pied[nom] = (s * 15 * a, (2 - int(nom[-1])) * 6 * a, 0)
    p.tourner("Cou", x=cles(t, (0, 0), (.15, 20), (.7, -14), (.85, -8)), z=10 * a)
    p.tourner("Abdomen2", x=cles(t, (.4, 0), (.8, 8)), z=-14 * a)


def phasme_apparition(p, t):
    # Une branche sort de terre... et se met à marcher.
    prof = cles(t, (0, 46), (.35, 24), (.5, 24), (.72, -3), (.84, 0))
    p.bouger("Corps", z=-prof, x=.8 * trembler(t, 11) * cles(t, (.3, 0), (.42, 1), (.55, 0)))
    for nom in p.ins.pattes:
        d = .03 * int(nom[-1])
        p.pied[nom] = (0, 0, cles(t, (0, -46), (.35, -24), (.48 + d, -24), (.62 + d, 10), (.74 + d, 0)))
    p.tourner("Cou", x=cles(t, (0, -10), (.5, -10), (.7, 16), (.85, -4), (1, 0)))
    antennes(p, t * 3, 12 * (1 - t))


# -- Punaise ---------------------------------------------------------------
def capot(p, o):
    p.deux("Elytre_*", y=o, z=-o * .5)


def punaise_repos(p, t):
    p.bouger("Corps", z=.35 * sin(t))
    p.tourner("Tete", z=8 * sin(t), x=2 * sin(t * 2))
    capot(p, 3 * max(0, sin(t * 2)))
    antennes(p, t * 2, 12)


def punaise_marche(p, t):
    marcher(p, t, 9, 3)
    p.bouger("Corps", z=.45 * sin(t * 2))
    p.tourner("Corps", y=4 * sin(t), z=3 * sin(t + .1))
    p.tourner("Tete", z=-5 * sin(t))
    antennes(p, t * 2, 9, 4)


def punaise_attaque(p, t):
    # Lève l'arrière, ouvre sa carapace et souffle son gaz par-dessus la tête.
    f = cles(t, (0, 0), (.4, 1), (.6, 1), (.85, 0))
    souffle = cles(t, (.42, 0), (.5, 1), (.68, .8), (.8, 0))
    p.tourner("Corps", x=-24 * f)
    p.bouger("Corps", z=3 * f + .4 * souffle * trembler(t, 17), y=2 * f - 2 * souffle)
    capot(p, 34 * f + 5 * souffle * trembler(t, 13))
    p.deux("Glande_*", x=20 * f + 10 * souffle * trembler(t, 13), y=16 * f)
    p.tourner("Tete", x=18 * f)
    p.deux("Antenne_*1", x=26 * f)


def punaise_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-2 * r, z=-1 * max(0, r))
    p.tourner("Corps", x=6 * r, y=-7 * r)
    capot(p, 16 * abs(r))
    p.deux("Antenne_*1", x=32 * r)


def punaise_mort(p, t):
    se_retourner(p, t, 1)
    capot(p, cles(t, (.5, 0), (.62, 16), (.9, 7)))
    p.deux("Antenne_*1", x=cles(t, (.1, 0), (.5, -50)))
    p.tourner("Tete", x=cles(t, (0, 0), (.16, 16), (.9, -10)))


def punaise_apparition(p, t):
    sortir_de_terre(p, t, 26)
    capot(p, cles(t, (.36, 0), (.5, 40), (.66, 34), (.85, 0)))
    antennes(p, t * 3, 14 * (1 - t))


# -- Lucane daimyo -----------------------------------------------------------
def grandes_pinces(p, ouvre, leve=0):
    p.deux("Pince_*", x=leve, z=-ouvre)


def ailes_lucane(p, o, t=0, bat=0):
    """Ouvre les élytres ; les ailes cachées dessous se déploient."""
    p.deux("Elytre_*", x=o * .25, y=o * .8, z=-o * .7)
    p.deux("Aile_*", y=o * .35 + bat * trembler(t, 13), z=-58 + min(1, o / 34) * 66)


def drapeau(p, t, force=1):
    p.tourner("Etendard", x=-4 + 3 * force * sin(t * 2 - .2), y=4 * force * sin(t - .15), z=5 * force * sin(t * 2))


def lucane_repos(p, t):
    ailes_lucane(p, 0)
    p.bouger("Corps", z=.9 * sin(t))
    p.tourner("Corps", y=1 * sin(t + .2))
    p.tourner("Tete", x=3 * sin(t - .15), z=6 * sin(t + .1))
    grandes_pinces(p, 7 + 7 * sin(t * 2))
    drapeau(p, t)
    p.deux("Antenne_*1", x=8 * sin(t * 2), z=6 * sin(t * 2 + .2))


def lucane_marche(p, t):
    ailes_lucane(p, 0)
    marcher(p, t, 18, 8, .62)
    p.bouger("Corps", z=1.2 * sin(t * 2), x=1.4 * sin(t))
    p.tourner("Corps", y=3 * sin(t), x=1.4 * sin(t * 2 + .1), z=2 * sin(t + .2))
    p.tourner("Tete", x=4 * sin(t * 2 - .15), z=-4 * sin(t))
    grandes_pinces(p, 8 + 6 * sin(t * 2))
    drapeau(p, t, 1.6)
    p.deux("Antenne_*1", x=10 * sin(t * 2))


def lucane_attaque(p, t):
    ailes_lucane(p, 0)
    # Ouvre grand ses pinces, bondit et les referme.
    p.bouger("Corps", y=cles(t, (0, 0), (.36, -9), (.5, 11), (.68, 9), (1, 0)), z=cles(t, (0, 0), (.36, -2), (.44, 2), (.54, -1), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.36, 7), (.52, -6), (.7, -3), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.36, 12), (.54, -8), (.7, 4), (1, 0)), z=secousse(t, .56, .84, 8, 7))
    grandes_pinces(p, cles(t, (0, 7), (.36, 46), (.46, 48), (.54, -10), (.78, -8), (1, 7)))
    p.tourner("Etendard", x=cles(t, (0, -4), (.36, 14), (.54, -26), (.7, 8), (.85, -8), (1, -4)))


def lucane_attaque2(p, t):
    # Soulève la terre avec ses pinces et retourne tout devant lui.
    p.tourner("Corps", x=cles(t, (0, 0), (.32, -9), (.48, -10), (.6, 22), (.74, 18), (1, 0)))
    p.bouger("Corps", y=cles(t, (0, 0), (.32, -5), (.52, 8), (.7, 5), (1, 0)), z=cles(t, (0, 0), (.32, -3), (.6, 7), (.76, 4), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.32, -16), (.48, -18), (.6, 40), (.74, 32), (1, 0)), y=secousse(t, .6, .85, 5, 8))
    haut = cles(t, (.5, 0), (.6, 1), (.74, .8), (.9, 0))
    for c, s in (("D", 1), ("G", -1)):
        p.pied[f"Patte_{c}1"] = (-2 * s * haut, 3 * haut, 16 * haut)
    grandes_pinces(p, cles(t, (0, 7), (.32, 26), (.5, 20), (.62, 2), (1, 7)))
    ailes_lucane(p, cles(t, (.4, 0), (.6, 34), (.8, 26), (1, 0)), t, 10)
    p.tourner("Etendard", x=cles(t, (0, -4), (.4, 10), (.62, -30), (.78, 10), (1, -4)))


def lucane_rage(p, t):
    f = cles(t, (0, 0), (.3, 1), (.86, 1), (1, 0))
    o = cles(t, (.3, 0), (.46, 1), (.84, 1), (1, 0))
    p.bouger("Corps", z=cles(t, (0, 0), (.34, -3), (.46, 6), (.85, 5), (1, 0)), x=.9 * f * trembler(t, 19))
    p.tourner("Corps", x=cles(t, (0, 0), (.34, -6), (.46, 14), (.85, 11), (1, 0)), y=1.6 * f * trembler(t, 15))
    p.tourner("Tete", x=cles(t, (0, 0), (.34, -10), (.46, 26), (.85, 22), (1, 0)), z=9 * f * trembler(t, 5))
    grandes_pinces(p, cles(t, (0, 7), (.34, -8), (.46, 50), (.85, 46), (1, 7)) + 5 * o * trembler(t, 11))
    ailes_lucane(p, 58 * o, t, 16 * o)
    p.tourner("Etendard", x=9 * f * trembler(t, 7), y=9 * f * trembler(t + .03, 6))


def lucane_touche(p, t):
    ailes_lucane(p, 0)
    r = recul(t)
    p.bouger("Corps", y=-2 * r, z=-1 * r)
    p.tourner("Corps", x=3 * r, y=2.5 * r)
    p.tourner("Tete", x=10 * r, z=-9 * r)
    grandes_pinces(p, 7 + 18 * max(0, r))
    p.tourner("Etendard", x=-4 - 14 * r)


def lucane_mort(p, t):
    ailes_lucane(p, 0)
    # Résiste, plie les pattes avant, puis s'écroule ; son étendard tombe le dernier.
    avant = cles(t, (.14, 0), (.34, 1))
    tout = cles(t, (.42, 0), (.6, 1), (.66, .9), (.72, 1))
    p.bouger("Corps", z=cles(t, (0, 0), (.1, 4)) * (1 - avant) - 3 * avant - 5 * tout, x=cles(t, (.05, 0), (.2, 3), (.34, -3), (.5, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.1, 10)) * (1 - avant) - 11 * avant * (1 - tout), y=cles(t, (.05, 0), (.2, 5), (.36, -6), (.6, 3)))
    for nom in p.ins.pattes:
        s = 1 if "_D" in nom else -1
        k = avant if nom.endswith("1") else tout
        p.pied[nom] = (s * 9 * k, (2 - int(nom[-1])) * 5 * k, 0)
    p.tourner("Tete", x=cles(t, (0, 0), (.1, 24), (.34, 4), (.5, 16), (.64, -4), (.7, 0)), z=cles(t, (.1, 0), (.25, 10), (.45, -9), (.7, 6)))
    grandes_pinces(p, cles(t, (0, 7), (.1, 46), (.34, 14), (.5, 34), (.72, 4)))
    chute = min(1, max(0, (t - .62) / .2)) ** 2
    p.tourner("Etendard", x=cles(t, (0, -4), (.1, -18), (.34, 10), (.6, -4)), y=78 * chute - cles(t, (.82, 0), (.87, 9), (.92, 0)))
    p.deux("Antenne_*1", x=cles(t, (.4, 0), (.8, -40)))


def lucane_apparition(p, t):
    # Tombe du ciel, ailes grandes ouvertes, et plante ses pattes.
    haut = cles(t, (0, 90), (.36, 26), (.44, 24), (.56, -5), (.64, 2), (.72, 0))
    o = cles(t, (.44, 1), (.66, 0))
    p.bouger("Corps", z=haut)
    p.tourner("Corps", x=cles(t, (0, 24), (.4, 20), (.56, -6), (.68, 2), (.76, 0)), y=5 * o * trembler(t, 4))
    for nom in p.ins.pattes:
        p.pied[nom] = (0, 0, cles(t, (0, 84), (.36, 20), (.44, 18), (.54, 0)))
    ailes_lucane(p, 60 * o, t, 22 * o)
    p.tourner("Tete", x=cles(t, (.5, -8), (.6, -12), (.76, 24), (.9, 20), (1, 0)), z=8 * trembler(t, 6) * cles(t, (.7, 0), (.76, 1), (.92, 0)))
    grandes_pinces(p, cles(t, (0, 4), (.6, 0), (.76, 48), (.9, 40), (1, 7)))
    p.tourner("Etendard", x=cles(t, (0, -30), (.44, -26), (.58, 22), (.7, -12), (.82, 4), (1, -4)))


# -- Ryu, la libellule-dragon --------------------------------------------------
RQ = [f"Queue{i}" for i in range(1, 6)]


def corps_ryu(p, t, fx=10, fz=12, x=0):
    """Tout le corps ondule, de la tête à la queue."""
    for i, os in enumerate(RQ):
        p.tourner(os, x=fx * sin(t - .12 * i) + x / 5, z=fz * sin(t - .14 * i + .25))
    p.tourner("Cou", x=-fx * .5 * sin(t + .1), z=-fz * .4 * sin(t + .3))
    p.tourner("Tete", x=fx * .4 * sin(t), z=fz * .5 * sin(t + .2))


def ailes_ryu(p, cycles, t, bas=-20, haut=32):
    m, a = (haut + bas) / 2, (haut - bas) / 2
    p.deux("Aile_*1", y=m + a * sin(cycles * t), z=6 * sin(cycles * t + .25))
    p.deux("Aile_*2", y=m - a * sin(cycles * t), z=-6 * sin(cycles * t + .25))


def gueule(p, ouvre):
    p.tourner("Machoire", x=-ouvre)


def serres(p, t, force=4, x=0):
    for n in (1, 2):
        p.deux(f"Patte_*{n}", x=x + force * sin(t - n * .15), y=-force * .4 * sin(t))


def moustaches(p, t, force=12):
    p.deux("Moustache_*", x=force * sin(t), z=force * sin(t + .25))


def ryu_vol(p, t, cycles, penche=0):
    p.bouger("Corps", z=2.6 * sin(t), x=1.8 * sin(t + .25))
    p.tourner("Corps", x=penche + 2.5 * sin(t - .15), y=4 * sin(t + .25))
    corps_ryu(p, t)
    p.tourner("Tete", x=-penche * .8)
    ailes_ryu(p, cycles, t)
    serres(p, t)
    moustaches(p, t * 2)
    gueule(p, 6 + 6 * sin(t * 2))
    p.tourner("Perle", z=12 * sin(t))


def ryu_repos(p, t):
    ryu_vol(p, t, 12)


def ryu_marche(p, t):
    ryu_vol(p, t, 7, -9)


def ryu_attaque(p, t):
    # Se cabre, plonge gueule ouverte et mord.
    ailes_ryu(p, 9, t)
    p.bouger("Corps", y=cles(t, (0, 0), (.36, -14), (.54, 16), (.7, 12), (1, 0)), z=cles(t, (0, 0), (.36, 16), (.54, -8), (.7, -3), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.36, 30), (.54, -22), (.7, -12), (1, 0)))
    p.tourner("Cou", x=cles(t, (0, 0), (.36, 26), (.54, -18), (.72, -8), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.36, -34), (.54, 22), (.72, 14), (1, 0)), z=secousse(t, .56, .82, 12, 6))
    for i, os in enumerate(RQ):
        p.tourner(os, x=cles(t, (0, 0), (.36 + i * .02, -14), (.56 + i * .02, 18), (.8, 4), (1, 0)))
    gueule(p, cles(t, (0, 6), (.38, 44), (.5, 48), (.56, -2), (.76, 2), (1, 6)))
    serres(p, t, 4, cles(t, (0, 0), (.36, 26), (.54, -30), (1, 0)))
    moustaches(p, t * 2, 18)


def ryu_attaque2(p, t):
    # Enroule la queue et fouette le sol en tournant sur lui-même.
    ailes_ryu(p, 11, t)
    p.bouger("Corps", z=cles(t, (0, 0), (.3, 14), (.56, -10), (.7, -6), (1, 0)))
    p.tourner("Corps", z=360 * cles(t, (.3, 0), (.72, 1)), x=cles(t, (0, 0), (.3, -14), (.56, 16), (.75, 8), (1, 0)), y=cles(t, (.28, 0), (.45, -18), (.7, 0)))
    for i, os in enumerate(RQ):
        p.tourner(os, x=cles(t, (0, 0), (.3, 26), (.56, -4), (1, 0)), z=cles(t, (0, 0), (.3, -26), (.52 + i * .03, 24), (.82, 8), (1, 0)))
    p.tourner("Cou", z=cles(t, (0, 0), (.3, 20), (.6, -14), (1, 0)))
    gueule(p, cles(t, (0, 6), (.4, 34), (.7, 30), (1, 6)))
    serres(p, t, 4, cles(t, (0, 0), (.4, 20), (1, 0)))
    moustaches(p, t * 2, 22)


def ryu_rage(p, t):
    f = cles(t, (0, 0), (.3, 1), (.86, 1), (1, 0))
    ailes_ryu(p, 14, t, -20 - 8 * f, 32 + 14 * f)
    p.bouger("Corps", z=cles(t, (0, 0), (.34, -8), (.48, 14), (.85, 12), (1, 0)), x=1.2 * f * trembler(t, 19))
    p.tourner("Corps", x=cles(t, (0, 0), (.34, -14), (.48, 34), (.85, 30), (1, 0)))
    p.tourner("Cou", x=cles(t, (0, 0), (.34, -22), (.48, 18), (.85, 14), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.34, -20), (.48, 14), (.85, 10), (1, 0)), z=9 * f * trembler(t, 5))
    for i, os in enumerate(RQ):
        p.tourner(os, x=cles(t, (0, 0), (.34, 34), (.5, -14), (.85, -10), (1, 0)), z=11 * f * sin(t * 4 - i * .15))
    gueule(p, cles(t, (0, 6), (.34, -2), (.48, 54), (.85, 50), (1, 6)) + 3 * f * trembler(t, 11))
    serres(p, t, 4, 24 * f)
    moustaches(p, t * 4, 26)


def ryu_touche(p, t):
    r = recul(t)
    ailes_ryu(p, 4, t)
    p.bouger("Corps", y=-3 * r, z=2 * r)
    p.tourner("Corps", x=7 * r, y=7 * r)
    p.tourner("Cou", x=12 * r, z=-10 * r)
    for os in RQ:
        p.tourner(os, x=-7 * r, z=6 * r)
    gueule(p, 6 + 24 * max(0, r))


def ryu_mort(p, t):
    # Se tord de douleur, monte une dernière fois, puis s'abat en spirale.
    sol = -21.5
    p.bouger("Corps", z=cles(t, (0, 0), (.3, 22)) + (sol - 22) * min(1, max(0, (t - .3) / .32)) ** 2 + cles(t, (.62, 0), (.68, 3), (.74, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.28, 36), (.56, -34), (.66, 0)), z=360 * cles(t, (.2, 0), (.64, 1)), y=cles(t, (.3, 0), (.5, 20), (.66, 9)))
    v = cles(t, (0, 0), (.1, 1), (.5, 1), (.7, 0))
    for i, os in enumerate(RQ):
        p.tourner(os, x=16 * v * sin(t * 5 - i * .16) + cles(t, (.5, 0), (.66, 7 if i < 2 else -4)), z=cles(t, (.4, 0), (.75, 17)))
    p.tourner("Cou", x=cles(t, (0, 0), (.28, 24), (.6, 6), (.72, -16)), z=cles(t, (.5, 0), (.72, -20)))
    p.tourner("Tete", x=cles(t, (0, 0), (.28, 10), (.6, 10), (.74, -6), (.8, -2)), z=cles(t, (.5, 0), (.74, -16)))
    f = cles(t, (.1, 1), (.62, 0))
    p.deux("Aile_*1", y=f * 34 * trembler(t, 8) - (1 - f) * 12, z=-(1 - f) * 20)
    p.deux("Aile_*2", y=f * 34 * trembler(t + .06, 8) - (1 - f) * 10, z=-(1 - f) * 8)
    gueule(p, cles(t, (0, 6), (.15, 50), (.6, 40), (.8, 14)))
    serres(p, t, 6 * f, cles(t, (.5, 0), (.7, 40)))
    moustaches(p, t * 3, 20 * f)


def ryu_apparition(p, t):
    # Jaillit du sol en spirale et monte jusqu'à cacher la lune.
    o = cles(t, (.3, 0), (.55, 1))
    p.bouger("Corps", z=cles(t, (0, -92), (.42, 26), (.64, -4), (.8, 2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 82), (.34, 74), (.6, -8), (.78, 6), (1, 0)), z=720 * cles(t, (0, -1), (.6, 0)))
    for i, os in enumerate(RQ):
        p.tourner(os, x=cles(t, (0, 0), (.4 + .03 * i, -12), (.62 + .03 * i, 14), (.85, -3), (1, 0)), z=9 * sin(t * 3 - i * .15) * (1 - t))
    p.tourner("Cou", x=cles(t, (0, -20), (.5, 4), (.66, 24), (.88, 20), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, -10), (.5, 0), (.66, -6), (1, 0)), z=8 * trembler(t, 6) * cles(t, (.6, 0), (.68, 1), (.9, 0)))
    gueule(p, cles(t, (.5, 4), (.66, 52), (.88, 46), (1, 6)))
    ailes_ryu(p, 12, t, -20 * o, 32 * o)
    for a in ("Aile_*1", "Aile_*2"):
        p.deux(a, z=-66 * (1 - o))
    serres(p, t, 4, cles(t, (.4, 30), (.7, 0)))
    moustaches(p, t * 3, 20)
