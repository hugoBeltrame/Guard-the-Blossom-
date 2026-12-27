"""Animations des compagnons, du marchand et des astres : fonctions du temps (0 -> 1), comme assets/insectes/src/animations.py."""
import compagnons  # noqa: F401  (ajoute le chemin de assets/insectes/src)
from animations import battre, cles, marcher, sin, trembler

DUREES = {"Repos": 72, "Marche": 18, "Attaque": 24, "Joie": 36}
BOUCLES = {"Repos", "Marche"}
VOLANTS = {"Chouette", "Dragonnet", "Carpe", "Grue", "Phenix"}


def _oreilles(p, x, z=0):
    if "Oreille_D" in p.ins.os:
        p.deux("Oreille_*", x=x, z=z)


def _queue(p, x, z):
    for i, os in enumerate(o for o in p.ins.os if o.startswith("Queue")):
        p.tourner(os, x=x * (1 + .3 * i), z=z * (1 + .4 * i))
    if "Eventail_D" in p.ins.os:            # les queues de la kitsune s'ouvrent et se referment
        p.deux("Eventail_*", y=abs(z) * .5, x=x * .5)


# -- à quatre pattes ---------------------------------------------------------
def repos(p, t):
    p.bouger("Corps", z=.25 * sin(t))
    p.tourner("Tete", x=2 * sin(t - .1), z=cles(t, (.1, 0), (.18, 20), (.4, 20), (.5, -16), (.7, -16), (.8, 0)), y=cles(t, (.1, 0), (.18, 5), (.4, 5), (.5, 0)))
    _oreilles(p, 14 * max(0, trembler(t, 6)) * cles(t, (.2, 0), (.25, 1), (.4, 0)))
    _queue(p, 3 * sin(t), 9 * sin(t * 2))
    if "Gorge" in p.ins.os:
        p.bouger("Gorge", z=-.5 - .5 * sin(t * 6), y=.3 + .3 * sin(t * 6))


def trotter(p, t):
    marcher(p, t, 6, 2.6, .55)
    p.bouger("Corps", z=.7 * abs(sin(t)))
    p.tourner("Corps", x=3 * sin(t * 2), y=2 * sin(t))
    p.tourner("Tete", x=-3 * sin(t * 2 - .1))
    _oreilles(p, -10 + 8 * sin(t * 2 - .2))
    _queue(p, 5 * sin(t * 2 - .2), 6 * sin(t))


def bondir(p, t):
    """Le lapin et la grenouille avancent par petits sauts."""
    air = max(0, sin(t * .5 + .0)) if t < 1 else 0
    p.bouger("Corps", z=5 * air - cles(t, (0, 1), (.1, 0), (.9, 0), (1, 1)))
    p.tourner("Corps", x=cles(t, (0, 0), (.2, 16), (.55, 2), (.85, -14), (1, 0)))
    for nom in p.ins.pattes:
        arriere = nom.endswith("2")
        p.pied[nom] = (0, (-4 if arriere else 2.5) * air, (4 if arriere else 5) * air)
    _oreilles(p, cles(t, (0, 0), (.25, -26), (.7, 18), (1, 0)))
    _queue(p, 8 * air, 0)
    if "Gorge" in p.ins.os:
        p.bouger("Gorge", z=-.4)


def charger(p, t):
    """Petit coup de tête bondissant."""
    p.bouger("Corps", y=cles(t, (0, 0), (.25, -3), (.45, 6), (.65, 5), (1, 0)), z=cles(t, (0, 0), (.2, -.8), (.38, 4), (.52, .4), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.25, 10), (.4, 6), (.5, -18), (.7, -8), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.3, 16), (.5, -20), (1, 0)))
    air = cles(t, (.22, 0), (.36, 1), (.5, 0))
    for nom in p.ins.pattes:
        p.pied[nom] = (0, (4 if nom.endswith("1") else -2) * air, 4 * air)
    _oreilles(p, cles(t, (0, 0), (.4, -34), (.6, 12), (1, 0)))
    _queue(p, cles(t, (0, 0), (.4, -16), (.6, 12), (1, 0)), 0)


def joie(p, t):
    """Deux sauts et un tour sur lui-même : il vient de trouver quelque chose."""
    air = abs(sin(t)) * cles(t, (0, 0), (.05, 1), (.95, 1), (1, 0))
    p.bouger("Corps", z=6.5 * air)
    p.tourner("Corps", z=360 * cles(t, (.5, 0), (1, 1)), x=8 * sin(t * 2))
    p.libre = air
    p.tourner("Tete", x=10 * air)
    _oreilles(p, -20 * air)
    _queue(p, 8 * air, 16 * sin(t * 4))


# -- qui volent ----------------------------------------------------------------
def planer(p, t, cycles, penche=0):
    p.bouger("Corps", z=1 * sin(t * 2))
    p.tourner("Corps", x=penche + 2 * sin(t * 2 - .2), y=3 * sin(t))
    p.tourner("Tete", x=-penche * .8, z=6 * sin(t))
    battre(p, cycles, t, -30, 44, ("Aile_*1",))
    _queue(p, 6 * sin(t * 2 - .2), 8 * sin(t))
    for n in (1, 2) if p.ins.pattes else ():
        p.deux(f"Patte_*{n}", x=4 * sin(t * 2 - n * .1) - penche)


def vol_repos(p, t):
    planer(p, t, 6)


def vol_marche(p, t):
    planer(p, t, 2, -16)


def vol_attaque(p, t):
    battre(p, 3, t, -36, 50, ("Aile_*1",))
    p.bouger("Corps", y=cles(t, (0, 0), (.28, -3), (.48, 8), (.65, 6), (1, 0)), z=cles(t, (0, 0), (.28, 5), (.48, -2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.28, 26), (.48, -22), (.7, -8), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.28, -14), (.48, 12), (1, 0)))
    _queue(p, cles(t, (0, 0), (.28, -14), (.5, 20), (1, 0)), 0)
    if "Machoire" in p.ins.os:
        p.tourner("Machoire", x=-cles(t, (0, 0), (.3, 30), (.46, 34), (.54, 0)))


def vol_joie(p, t):
    """Une boucle complète en l'air."""
    battre(p, 5, t, -30, 50, ("Aile_*1",))
    p.bouger("Corps", z=9 * abs(sin(t * .5)))
    p.tourner("Corps", x=360 * cles(t, (.15, 0), (.85, 1)))
    _queue(p, 14 * sin(t * 2), 0)


SAUTEURS = {"Lapin", "Grenouille"}


def fonctions(nom):
    if nom in VOLANTS:
        return {"Repos": vol_repos, "Marche": vol_marche, "Attaque": vol_attaque, "Joie": vol_joie}
    return {"Repos": repos, "Marche": bondir if nom in SAUTEURS else trotter, "Attaque": charger, "Joie": joie}


# -- marchand --------------------------------------------------------------------
def lanternes(p, t, force=5):
    p.deux("Lanterne_*", x=force * sin(t * 2 + .1), y=force * sin(t))


def baton(p, x=0, y=0, z=0):
    """Bras droit : il tient le bâton."""
    p.tourner("Bras_D1", x=x, y=y, z=z)


def marchand_repos(p, t):
    p.bouger("Corps", z=.15 * sin(t))
    p.tourner("Corps", y=1.4 * sin(t))
    p.deux("Jambe_*", y=0)
    p.tourner("Tete", x=2 * sin(t * 2), z=cles(t, (.15, 0), (.25, 16), (.45, 16), (.55, -14), (.75, -14), (.85, 0)))
    p.tourner("Sac", y=1.6 * sin(t - .1))
    p.tourner("Queue", z=8 * sin(t * 2))
    p.tourner("Bras_G1", x=4 * sin(t * 2))
    lanternes(p, t)


def marchand_salut(p, t):
    """Lève la main et s'incline : « approchez ! »"""
    h = cles(t, (0, 0), (.14, 1), (.6, 1), (.74, 0))
    p.tourner("Bras_G1", x=120 * h, y=-26 * h)
    p.tourner("Bras_G2", x=20 * h, y=26 * h * trembler(t, 5))
    s = cles(t, (.62, 0), (.76, 1), (.86, 1), (1, 0))
    p.tourner("Corps", x=-13 * s)
    p.tourner("Tete", x=-16 * s + 6 * h, z=8 * h * sin(t * 2))
    p.deux("Jambe_*", x=13 * s)
    p.tourner("Queue", z=14 * trembler(t, 5))
    p.tourner("Sac", x=-3 * s)
    lanternes(p, t, 5 + 6 * s)


def marchand_marche(p, t):
    p.bouger("Corps", z=.9 * abs(sin(t)))
    p.tourner("Corps", y=5 * sin(t), x=-4)
    for c, s in (("D", 1), ("G", -1)):
        p.tourner(f"Jambe_{c}", x=30 * s * sin(t))
    baton(p, -14 * sin(t))
    p.tourner("Bras_G1", x=22 * sin(t))
    p.tourner("Tete", x=3 * sin(t * 2), y=-4 * sin(t))
    p.tourner("Sac", y=-3 * sin(t - .1), x=2 * sin(t * 2))
    p.tourner("Queue", z=12 * sin(t))
    lanternes(p, t, 12)


def marchand_vente(p, t):
    """Fouille dans son sac et tend un objet."""
    f = cles(t, (0, 0), (.25, 1), (.45, 1), (.58, 0))
    d = cles(t, (.5, 0), (.64, 1), (.84, 1), (1, 0))
    p.tourner("Tete", z=-50 * f, x=-8 * d)
    p.tourner("Bras_G1", x=-40 * f + 78 * d + 6 * f * trembler(t, 7), y=20 * f)
    p.tourner("Corps", z=-16 * f, x=-5 * d)
    p.deux("Jambe_*", z=0)
    p.tourner("Sac", y=5 * f * trembler(t, 6))
    lanternes(p, t, 9)


MARCHAND = {"Repos": (90, marchand_repos, True), "Salut": (66, marchand_salut, False), "Marche": (30, marchand_marche, True), "Vente": (60, marchand_vente, False)}


# -- astres ------------------------------------------------------------------------
def astre_repos(p, t):
    p.tourner("Rayons", y=360 / 8 * t)
    p.tourner("Corps", y=4 * sin(t))
    p.bouger("Corps", z=.5 * sin(t * 2))


ASTRES = {"Repos": (90, astre_repos, True)}
