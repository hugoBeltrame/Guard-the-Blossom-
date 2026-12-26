"""Animations des dix espèces de especes_renforts.py (mêmes règles que animations.py)."""
import math

from animations import (TAU, antennes, battre, bras, cles, groupe, machoires, marcher, pattes_vol, recul,
                        se_retourner, sin, sortir_de_terre, tomber, trembler)
from especes_renforts import RAYON_BOULE


def chaine(p, avant, arriere, angle, axe="x"):
    """Courbe un corps en anneaux. `angle(i)` = orientation absolue de l'anneau i
    (0 = Corps, positif vers la tête) ; chaque os reçoit la différence avec son parent."""
    a0 = angle(0)
    p.tourner("Corps", **{axe: a0})
    for liste, sens in ((avant, 1), (arriere, -1)):
        prec = a0
        for i, os in enumerate(liste, 1):
            a = angle(i * sens)
            p.tourner(os, **{axe: a - prec})
            prec = a


# -- Chenille --------------------------------------------------------------
CH_AV, CH_AR = ("Avant1", "Avant2", "Tete"), ("Arriere1", "Arriere2", "Arriere3")


def chenille_repos(p, t):
    p.bouger("Corps", z=.3 + .3 * sin(t))
    chaine(p, CH_AV, CH_AR, lambda i: 3 * sin(t - i * .12))
    p.tourner("Tete", x=5 * sin(t * 2), z=12 * sin(t))
    machoires(p, 8 + 8 * sin(t * 3))
    antennes(p, t * 2, 10)


def chenille_marche(p, t):
    # Une bosse parcourt le corps de la queue vers la tête.
    p.bouger("Corps", z=1.2 + 1.5 * sin(t))
    chaine(p, CH_AV, CH_AR, lambda i: -17 * math.cos(TAU * (t - i * .19)))
    p.tourner("Tete", x=9 * math.cos(TAU * (t - .57)))
    machoires(p, 6 + 6 * sin(t * 2))
    antennes(p, t, 12)


def chenille_attaque(p, t):
    # Se dresse sur l'arrière, puis se jette en avant pour mordre l'écorce.
    d = cles(t, (0, 0), (.36, 1), (.44, 1), (.54, -.28), (.7, -.1), (1, 0))
    chaine(p, CH_AV, CH_AR, lambda i: d * {1: 26, 2: 52, 3: 40}.get(i, 6 if i == 0 else 0))
    p.bouger("Corps", y=cles(t, (0, 0), (.36, -3), (.54, 4), (.7, 3), (1, 0)), z=.8 * max(0, d))
    p.tourner("Tete", z=9 * trembler(t, 6) * cles(t, (.52, 0), (.6, 1), (.85, 0)))
    machoires(p, cles(t, (0, 8), (.36, 44), (.46, 44), (.54, -10), (.75, 14), (.85, -8), (1, 8)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.36, 30), (.56, -24), (1, 0)))


def chenille_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-2 * r, z=1.2 * abs(r))
    chaine(p, CH_AV, CH_AR, lambda i: r * (7 * i))
    p.tourner("Tete", z=16 * r)
    machoires(p, 26 * r)


def chenille_mort(p, t):
    # Se tortille puis bascule sur le côté, enroulée.
    v = cles(t, (0, 0), (.12, 1), (.45, .7), (.6, 0))
    e = cles(t, (.3, 0), (.75, 1), (.85, .92), (.95, 1))
    chaine(p, CH_AV, CH_AR, lambda i: 16 * v * sin(t * 4 - i * .2) - 24 * e * i)
    p.tourner("Corps", y=cles(t, (.25, 0), (.62, 92), (.72, 84), (.82, 90)))
    p.bouger("Corps", z=cles(t, (0, 0), (.15, 2.5), (.3, 2), (.62, -.2), (.72, .5), (.82, -.2)))
    machoires(p, cles(t, (0, 8), (.15, 34), (.9, 10)))
    p.deux("Antenne_*1", x=cles(t, (.3, 0), (.9, 40)))


def chenille_apparition(p, t):
    s = cles(t, (.42, 1), (.75, 0))
    p.bouger("Corps", y=cles(t, (0, -5), (.6, 0)), z=cles(t, (0, -34), (.15, -24), (.48, 5), (.68, -.6), (.8, .5), (1, 0)))
    chaine(p, CH_AV, CH_AR, lambda i: cles(t, (0, 60), (.3, 52), (.52, 14), (.7, -4), (.85, 0)) + s * 9 * sin(t * 4 - i * .15))
    machoires(p, cles(t, (0, 0), (.4, 38), (.75, 20), (.85, -6), (1, 8)))
    antennes(p, t * 3, 12 * (1 - t))


# -- Coccinelle ------------------------------------------------------------
def elytres(p, o, bat=0, t=0):
    p.deux("Elytre_*", x=o * .4, y=o, z=-o * .7)
    p.deux("Aile_*", y=o * .5 + bat * trembler(t, 13), z=o * .6)


def coccinelle_repos(p, t):
    p.bouger("Corps", z=.4 * sin(t))
    p.tourner("Tete", x=3 * sin(t - .1), z=8 * sin(t))
    elytres(p, max(0, sin(t * 2)) * 7)
    antennes(p, t * 2, 12)


def coccinelle_marche(p, t):
    marcher(p, t, 7, 2.8)
    p.bouger("Corps", z=.5 * sin(t * 2))
    p.tourner("Corps", y=5 * sin(t), z=3 * sin(t + .1))
    p.tourner("Tete", x=3 * sin(t * 2), z=-4 * sin(t))
    antennes(p, t * 2, 10)


def coccinelle_attaque(p, t):
    # Décolle, puis s'écrase carapace en avant.
    o = cles(t, (0, 0), (.16, 58), (.44, 62), (.54, 4), (1, 0))
    elytres(p, o, 20 * cles(t, (.1, 0), (.18, 1), (.46, 1), (.54, 0)), t)
    p.bouger("Corps", y=cles(t, (0, 0), (.36, -3), (.56, 9), (.72, 7), (1, 0)),
             z=cles(t, (0, 0), (.1, -1), (.4, 13), (.46, 12), (.56, .6), (.64, 2), (.74, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.1, -4), (.36, 22), (.56, -26), (.72, -6), (1, 0)))
    air = cles(t, (.1, 0), (.36, 1), (.44, 1), (.56, 0))
    for nom, (h, g, pied) in p.ins.pattes.items():
        p.pied[nom] = (-pied[0] * .2 * air, cles(t, (.12, 0), (.36, -3), (.56, 0)), 12 * air)
    p.tourner("Tete", x=cles(t, (0, 0), (.36, -12), (.56, 14), (1, 0)))


def coccinelle_touche(p, t):
    # Se tasse sous sa carapace.
    r = recul(t)
    p.bouger("Corps", y=-1.2 * r, z=-1.8 * max(0, r))
    p.bouger("Tete", y=-3 * max(0, r))
    p.tourner("Corps", y=7 * r, x=4 * r)
    p.deux("Antenne_*1", x=34 * r)


def coccinelle_mort(p, t):
    se_retourner(p, t, 2)
    # sur le dos, elle se balance encore un peu comme une bascule
    p.tourner("Corps", y=9 * sin((t - .6) * 5) * cles(t, (.6, 0), (.66, 1), (1, 0)))
    p.deux("Elytre_*", y=cles(t, (.5, 0), (.62, 12), (.9, 5)))
    p.deux("Antenne_*1", x=cles(t, (.1, 0), (.5, -50)))
    p.tourner("Tete", x=cles(t, (0, 0), (.16, 18), (.6, -8), (.95, 10)))


def coccinelle_apparition(p, t):
    sortir_de_terre(p, t, 24)
    elytres(p, cles(t, (.36, 0), (.5, 50), (.66, 44), (.85, 0)), 18 * cles(t, (.38, 0), (.48, 1), (.68, 0)), t)
    antennes(p, t * 3, 14 * (1 - t))


# -- Araignée --------------------------------------------------------------
def palpes(p, t, force):
    p.deux("Palpe_*", x=force * sin(t), z=force * .5 * sin(t + .25))


def araignee_repos(p, t):
    p.bouger("Corps", z=.7 * sin(t))
    p.tourner("Abdomen", x=4 * sin(t - .15))
    palpes(p, t * 3, 12)
    machoires(p, 6 + 6 * sin(t * 2))
    for c in "DG":     # tâte le terrain d'une patte avant
        k = max(0, sin(t + (0 if c == "D" else .5))) ** 2
        p.pied[f"Patte_{c}1"] = (0, 1.5 * k, 4.5 * k)


def araignee_marche(p, t):
    marcher(p, t, 11, 5)
    p.bouger("Corps", z=.6 * sin(t * 2), x=.5 * sin(t))
    p.tourner("Corps", y=2.5 * sin(t), z=3 * sin(t + .1))
    p.tourner("Abdomen", x=3 * sin(t * 2 - .2), z=-6 * sin(t))
    palpes(p, t * 2, 10)
    machoires(p, 6 + 5 * sin(t * 2))


def araignee_attaque(p, t):
    # Lève les pattes avant en menace, puis bondit crochets ouverts.
    leve = cles(t, (0, 0), (.32, 1), (.42, 1), (.52, 0))
    p.bouger("Corps", y=cles(t, (0, 0), (.36, -5), (.52, 9), (.7, 7), (1, 0)), z=cles(t, (0, 0), (.36, 3), (.44, 5), (.52, -1.5), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.36, 30), (.52, -13), (.7, -8), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.36, -20), (.54, 16), (1, 0)))
    for c, s in (("D", 1), ("G", -1)):
        p.pied[f"Patte_{c}1"] = (-3 * s * leve, 4 * leve + cles(t, (.4, 0), (.52, 7), (.75, 6), (1, 0)),
                                 26 * leve + 1.5 * leve * trembler(t, 7))
        p.pied[f"Patte_{c}2"] = (0, 5 * leve + cles(t, (.4, 0), (.52, 4), (.75, 4), (1, 0)), 12 * leve)
    machoires(p, cles(t, (0, 6), (.34, 40), (.46, 40), (.52, -12), (.72, -10), (1, 6)))
    p.deux("Machoire_*", x=cles(t, (0, 0), (.34, 45), (.46, 45), (.52, -14), (1, 0)))
    p.deux("Palpe_*", x=cles(t, (0, 0), (.34, 40), (.52, -10), (1, 0)))


def araignee_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-3 * r, z=-2 * r)
    p.tourner("Corps", x=10 * r, y=-6 * r)
    p.tourner("Abdomen", x=-14 * r)
    machoires(p, 26 * r)
    palpes(p, .25, 24 * r)


def araignee_mort(p, t):
    se_retourner(p, t, 5.6)
    p.tourner("Abdomen", x=cles(t, (0, 0), (.16, -14), (.55, 10), (.8, 0)))
    machoires(p, cles(t, (0, 6), (.16, 36), (.9, 12)))
    p.deux("Palpe_*", x=cles(t, (.2, 0), (.9, -45)))


def araignee_apparition(p, t):
    sortir_de_terre(p, t, 36)
    machoires(p, cles(t, (0, 0), (.45, 34), (.75, 20), (1, 6)))
    p.tourner("Abdomen", x=cles(t, (0, 20), (.5, -16), (.7, 12), (1, 0)))
    palpes(p, t * 4, 16 * (1 - t))


# -- Scorpion --------------------------------------------------------------
QUEUE = [f"Queue{i}" for i in range(1, 6)]


def queue(p, x=0, z=0, dard=0):
    """Répartit une rotation sur toute la queue. x < 0 fouette vers l'avant."""
    for os in QUEUE:
        p.tourner(os, x=x / 5, z=z / 5)
    p.tourner("Dard", x=dard)


def pinces(p, ouvre, cote=None):
    for c, s in (("D", 1), ("G", -1)):
        if cote in (None, c):
            p.tourner(f"Pince_{c}", z=s * ouvre)


def scorpion_repos(p, t):
    p.bouger("Corps", z=.35 * sin(t))
    queue(p, 14 * sin(t - .1), 18 * sin(t * 1), 8 * sin(t * 2))
    bras(p, 3 * sin(t), 4 * sin(t - .1), 0, 4 * sin(t))
    pinces(p, 12 * max(0, sin(t * 2)), "D")
    pinces(p, 12 * max(0, -sin(t * 2)), "G")
    machoires(p, 5 * sin(t * 3))


def bras_pince(p, epaule=0, coude=0, ecart=0, cote=None):
    for c, s in (("D", 1), ("G", -1)):
        if cote in (None, c):
            p.tourner(f"Bras_{c}1", x=epaule, z=-ecart * s)
            p.tourner(f"Bras_{c}2", x=coude, z=ecart * .6 * s)


def scorpion_marche(p, t):
    marcher(p, t, 8, 3, .62)
    p.bouger("Corps", z=.4 * sin(t * 2), x=.5 * sin(t))
    p.tourner("Corps", y=2.5 * sin(t), z=3 * sin(t + .1))
    queue(p, 10 * sin(t * 2 - .15), -20 * sin(t), 0)
    bras_pince(p, 4 * sin(t * 2), 4 * sin(t * 2 - .1), 5 * sin(t), "D")
    bras_pince(p, 4 * sin(t * 2), 4 * sin(t * 2 - .1), -5 * sin(t), "G")
    pinces(p, 6 + 6 * sin(t * 2))


def scorpion_attaque(p, t):
    # Attrape avec les pinces, puis frappe par-dessus avec le dard.
    p.bouger("Corps", y=cles(t, (0, 0), (.2, -3), (.32, 5), (.48, 3), (.62, 6), (.76, 5), (1, 0)), z=cles(t, (0, 0), (.48, 1), (.62, 2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.2, 5), (.32, -4), (.48, 4), (.62, -11), (.78, -8), (1, 0)))
    ouvre = cles(t, (0, 0), (.2, 1), (.28, 1), (.34, 0))
    bras_pince(p, cles(t, (0, 0), (.2, 14), (.32, 0), (1, 0)), 0,
               cles(t, (0, 0), (.2, 26), (.32, -14), (.75, -14), (1, 0)))
    pinces(p, 34 * ouvre - 6 * (cles(t, (.3, 0), (.34, 1), (.8, 1), (1, 0))))
    queue(p, cles(t, (0, 0), (.3, 26), (.5, 60), (.55, 58), (.62, -72), (.76, -64), (1, 0)), 0,
          cles(t, (0, 0), (.5, -30), (.62, 48), (.76, 40), (1, 0)))
    machoires(p, cles(t, (0, 0), (.32, 24), (1, 0)))


def scorpion_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-2.5 * r, z=-1 * r)
    p.tourner("Corps", x=6 * r, y=5 * r)
    queue(p, 40 * r, 20 * r, -20 * r)
    bras_pince(p, 12 * r, 8 * r, 16 * r)
    pinces(p, 24 * max(0, r))


def scorpion_mort(p, t):
    # S'affaisse, pattes écartées, la queue retombe en dernier.
    a = cles(t, (.12, 0), (.42, 1), (.52, .86), (.62, 1))
    p.bouger("Corps", z=cles(t, (0, 0), (.12, 2)) * (1 - a) - 3.2 * a)
    p.tourner("Corps", x=cles(t, (0, 0), (.12, 10), (.42, -2), (.6, 0)), y=5 * a, z=4 * trembler(t, 5) * cles(t, (0, 1), (.3, 0)))
    for nom, (h, g, pied) in p.ins.pattes.items():
        s = 1 if pied[0] > 0 else -1
        p.pied[nom] = (s * 2.5 * a, 0, 0)
    q = cles(t, (0, 0), (.14, 30), (.4, 20), (.74, 82), (.82, 72), (.92, 79))
    for os, k in zip(QUEUE, (.62, .38, .1, -.05, -.05)):
        p.tourner(os, x=q * k, z=5 * a)
    p.tourner("Dard", x=cles(t, (.5, 0), (.9, -30)))
    bras_pince(p, -9 * a, 0, 20 * a)
    pinces(p, cles(t, (0, 0), (.12, 30), (.5, 24), (.9, 12)))


def scorpion_apparition(p, t):
    sortir_de_terre(p, t, 44)
    queue(p, cles(t, (0, 70), (.45, 60), (.66, -28), (.85, 8), (1, 0)))
    pinces(p, cles(t, (.4, 0), (.56, 34), (.72, 30), (.78, -4), (.84, 24), (.9, -4), (1, 0)))
    bras_pince(p, cles(t, (0, 20), (.5, 22), (.72, 12), (1, 0)), 0, cles(t, (.4, 0), (.6, 22), (1, 0)))


# -- Sauterelle ------------------------------------------------------------
def ailes_sauterelle(p, o, t=0):
    p.deux("Aile_*", x=-o * .25, y=o * (.5 + .4 * trembler(t, 12)), z=-o * 1.3)


def saut(p, t, haut, debut=.36):
    """Bond : pieds au sol jusqu'à `debut`, puis en l'air."""
    if t < debut:
        return 0
    f = (t - debut) / (1 - debut)
    return haut * 4 * f * (1 - f)


def sauterelle_repos(p, t):
    p.bouger("Corps", z=.4 * sin(t))
    p.tourner("Abdomen", x=4 * sin(t - .15))
    p.tourner("Tete", x=3 * sin(t - .1), z=6 * sin(t))
    machoires(p, 8 + 8 * sin(t * 4))
    antennes(p, t * 2, 10)


def sauterelle_marche(p, t):
    # Avance par bonds.
    d, pas = .36, 8
    z = saut(p, t, 15, d)
    air = 0 if t < d else math.sin(math.pi * (t - d) / (1 - d))
    f = t / d if t < d else 1 - (t - d) / (1 - d)
    y = pas * (.5 - f)
    tasse = cles(t, (0, -2.4), (.16, -3), (d, 1.2)) if t < d else cles(t, (d, 1.2), (.6, 0), (1, -2.4))
    p.bouger("Corps", z=z + tasse)
    p.tourner("Corps", x=cles(t, (0, -5), (.18, 3), (d, 17), (.68, 0), (.94, -12), (1, -5)))
    p.tourner("Abdomen", x=cles(t, (0, 4), (d, -8), (.7, 6), (1, 4)))
    for nom in p.ins.pattes:
        arriere = nom.endswith("3")
        s = 1 if "_D" in nom else -1
        p.pied[nom] = (-1.5 * s * air, y + (-7 if arriere else 2) * air, z * (.72 if arriere else 1.05))
    o = cles(t, (d, 0), (.5, 40), (.8, 34), (1, 0)) if t > d else 0
    ailes_sauterelle(p, o, t)
    antennes(p, t, 12, -6)


def sauterelle_attaque(p, t):
    # Bondit et retombe de tout son poids, pattes avant en premier.
    z = cles(t, (0, 0), (.22, -3), (.42, 14), (.5, 13), (.64, -2.5), (.8, .6), (.9, 0))
    air = cles(t, (.24, 0), (.4, 1), (.5, 1), (.64, 0))
    p.bouger("Corps", y=cles(t, (0, 0), (.22, -2), (.55, 8), (.72, 6), (1, 0)), z=z)
    p.tourner("Corps", x=cles(t, (0, 0), (.22, -6), (.42, 32), (.5, 26), (.64, -14), (.8, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.42, -20), (.64, 12), (.8, 0)))
    coup = cles(t, (.4, 0), (.52, 1), (.64, .8), (.9, 0))
    for nom in p.ins.pattes:
        s = 1 if "_D" in nom else -1
        if nom.endswith("3"):
            p.pied[nom] = (0, -3 * air, 9 * air)
        else:
            p.pied[nom] = (-2 * s * air, 9 * air + 4 * coup, 20 * air)
    ailes_sauterelle(p, 55 * air, t)
    machoires(p, cles(t, (0, 8), (.48, 34), (.66, -8), (1, 8)))
    antennes(p, t * 2, 6, 20 * air)


def sauterelle_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-3 * r, z=1.5 * abs(r))
    p.tourner("Corps", x=10 * r, y=7 * r)
    p.tourner("Tete", x=12 * r, z=-10 * r)
    ailes_sauterelle(p, 26 * abs(r), .02)
    p.deux("Antenne_*1", x=28 * r)


def sauterelle_mort(p, t):
    se_retourner(p, t, -1.2, -1, 97)
    ailes_sauterelle(p, cles(t, (.05, 0), (.2, 34), (.6, 10)), .02)
    p.tourner("Tete", x=cles(t, (0, 0), (.16, 18), (.9, -10)))
    p.tourner("Abdomen", x=cles(t, (.3, 0), (.9, -8)))
    p.deux("Antenne_*1", x=cles(t, (.1, 0), (.5, -70)))


def sauterelle_apparition(p, t):
    # Jaillit très haut, ailes ouvertes, et atterrit accroupie.
    z = cles(t, (0, -34), (.12, -28), (.42, 20), (.5, 19), (.7, -3), (.84, .6), (1, 0))
    p.bouger("Corps", z=z)
    p.tourner("Corps", x=cles(t, (0, 45), (.4, 24), (.66, -10), (.84, 2), (1, 0)))
    for nom in p.ins.pattes:
        p.pied[nom] = (0, cles(t, (.2, -4), (.66, 0)), cles(t, (0, -34), (.12, -28), (.42, 17), (.5, 16), (.68, 0)))
    ailes_sauterelle(p, cles(t, (.2, 0), (.36, 60), (.6, 50), (.8, 0)), t)
    antennes(p, t * 3, 10 * (1 - t))


# -- Libellule -------------------------------------------------------------
LQ = [f"Queue{i}" for i in range(1, 5)]


def queue_libellule(p, x=0, z=0):
    for os in LQ:
        p.tourner(os, x=x / 4, z=z / 4)


def ailes_libellule(p, cycles, t, bas=-24, haut=34):
    """Les deux paires battent en opposition, comme une vraie libellule."""
    m, a = (haut + bas) / 2, (haut - bas) / 2
    p.deux("Aile_*1", y=m + a * sin(cycles * t), z=5 * sin(cycles * t + .25))
    p.deux("Aile_*2", y=m - a * sin(cycles * t), z=-5 * sin(cycles * t + .25))


def libellule_vol(p, t, cycles, penche=0):
    p.bouger("Corps", z=1.1 * sin(t), x=1.2 * sin(t + .25))
    p.tourner("Corps", x=penche + 2 * sin(t - .2), y=5 * sin(t + .25))
    p.tourner("Tete", x=-penche * .7, z=6 * sin(t))
    queue_libellule(p, 14 * sin(t - .2), 14 * sin(t - .1))
    ailes_libellule(p, cycles, t)
    pattes_vol(p, t, -penche)
    machoires(p, 6 + 6 * sin(t * 2))


def libellule_repos(p, t):
    libellule_vol(p, t, 15)


def libellule_marche(p, t):
    libellule_vol(p, t, 5, -15)


def libellule_attaque(p, t):
    # Prend de la hauteur, pique et fouette avec le bout de la queue.
    ailes_libellule(p, 9, t)
    p.bouger("Corps", y=cles(t, (0, 0), (.3, -6), (.5, 9), (.66, 7), (1, 0)), z=cles(t, (0, 0), (.3, 14), (.5, 9), (.7, 8), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.18, 14), (.36, -30), (.5, 24), (.66, 20), (1, 0)))
    queue_libellule(p, cles(t, (0, 0), (.36, -40), (.5, 165), (.62, 140), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.3, 14), (.5, -20), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 0), (.5, 34), (1, 0)))
    machoires(p, cles(t, (0, 6), (.34, 32), (.54, -6), (1, 6)))


def libellule_touche(p, t):
    r = recul(t)
    ailes_libellule(p, 4, t)
    p.bouger("Corps", y=-5 * r, x=3 * r, z=1.5 * r)
    p.tourner("Corps", x=16 * r, y=26 * r)
    queue_libellule(p, -34 * r, 30 * r)
    pattes_vol(p, t, 26 * r)


def libellule_mort(p, t):
    tomber(p, t, 11.5, 2)
    f = cles(t, (.1, 1), (.55, 0))
    for n, d in ((1, -8), (2, -16)):
        p.deux(f"Aile_*{n}", y=f * 34 * trembler(t, 9) - (1 - f) * (4 if n == 1 else 1), z=(1 - f) * d)
    queue_libellule(p, cles(t, (0, 0), (.2, -34), (.5, 44), (.75, 6)), cles(t, (.4, 0), (.9, 36)))
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", y=cles(t, (.5, 0), (.95, -26)))


def libellule_apparition(p, t):
    o = cles(t, (.15, 0), (.45, 1))
    p.bouger("Corps", z=cles(t, (0, -40), (.5, 9), (.78, -1.5), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 74), (.36, 60), (.66, -10), (1, 0)), z=360 * cles(t, (0, 1), (.62, 0)))
    ailes_libellule(p, 12, t, -24 * o, 34 * o)
    p.deux("Aile_*1", z=-66 * (1 - o))
    p.deux("Aile_*2", z=-50 * (1 - o))
    queue_libellule(p, cles(t, (0, 0), (.5, 30), (.72, -18), (1, 0)))


# -- Moustique -------------------------------------------------------------
def pattes_moustique(p, t, x=0, force=5, y=0):
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", x=x + force * sin(t - n * .13), y=y + force * .6 * sin(t - n * .1))


def moustique_vol(p, t, cycles, penche=0):
    p.bouger("Corps", z=1.6 * sin(t), x=1.4 * sin(t * 2))
    p.tourner("Corps", x=penche + 3 * sin(t - .2), y=5 * sin(t * 2 + .2))
    p.tourner("Tete", x=-penche * .5 + 3 * sin(t))
    p.tourner("Trompe", x=4 * sin(t * 2), z=5 * sin(t))
    p.tourner("Abdomen", x=5 * sin(t - .25))
    battre(p, cycles, t, -30, 48, ("Aile_*",), 8)
    pattes_moustique(p, t, -penche)
    antennes(p, t * 2, 6)


def moustique_repos(p, t):
    moustique_vol(p, t, 15)


def moustique_marche(p, t):
    moustique_vol(p, t, 5, -12)


def moustique_attaque(p, t):
    # Pique avec la trompe, puis pompe la sève.
    battre(p, 11, t, -30, 48, ("Aile_*",), 8)
    plante = cles(t, (.36, 0), (.42, 1), (.8, 1), (.9, 0))
    pompe = plante * sin(t * 7)
    p.bouger("Corps", y=cles(t, (0, 0), (.28, -7), (.42, 7), (.8, 6), (1, 0)) - .7 * pompe,
             z=cles(t, (0, 0), (.28, 6), (.42, -2), (.8, -2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.28, 24), (.42, -20), (.8, -18), (1, 0)))
    p.tourner("Trompe", x=cles(t, (0, 0), (.28, 34), (.42, 22), (.8, 20), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.28, -10), (.42, 16), (1, 0)) + 9 * pompe)
    pattes_moustique(p, t, cles(t, (0, 0), (.28, 14), (.42, 26), (.8, 24), (1, 0)), 3)
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.28, 24), (.42, -12), (1, 0)))


def moustique_touche(p, t):
    r = recul(t)
    battre(p, 4, t, -30, 48, ("Aile_*",))
    p.bouger("Corps", y=-6 * r, z=2 * r)
    p.tourner("Corps", x=22 * r, y=-24 * r)
    p.tourner("Trompe", x=26 * r)
    p.tourner("Abdomen", x=-20 * r)
    pattes_moustique(p, .25, 24 * r, 6 * r)


def moustique_mort(p, t):
    tomber(p, t, 14.6, -2)
    f = cles(t, (.1, 1), (.55, 0))
    p.deux("Aile_*", y=f * 38 * trembler(t, 9) + (1 - f) * 2, z=-(1 - f) * 20)
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", y=cles(t, (.3, 0), (.95, -48)), x=10 * f * trembler(t, 5))
    p.tourner("Trompe", x=cles(t, (.2, 0), (.6, 24)))
    p.tourner("Abdomen", x=cles(t, (.4, 0), (.9, 14)))
    p.deux("Antenne_*1", x=cles(t, (.2, 0), (.55, -34)))


def moustique_apparition(p, t):
    o = cles(t, (.2, 0), (.5, 1))
    p.bouger("Corps", z=cles(t, (0, -42), (.55, 6), (.8, -1.2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 60), (.42, 40), (.7, -10), (1, 0)), z=360 * cles(t, (0, -1), (.62, 0)))
    battre(p, 11, t, -30 * o, 48 * o, ("Aile_*",))
    p.deux("Aile_*", z=-60 * (1 - o))
    pattes_moustique(p, t, cles(t, (0, 40), (.7, 0)), 4, -40 * (1 - o))
    p.tourner("Trompe", x=cles(t, (0, 40), (.6, 0)))


# -- Bousier ---------------------------------------------------------------
# Quatre pas font exactement un tour de boule : elle roule sans glisser.
PAS_BOUSIER = (TAU * RAYON_BOULE * .6 / 4, .6, 4)


def rouler(p, y=0, z=0):
    """Avance la boule de y blocs en la faisant rouler."""
    p.bouger("Boule", y=y, z=z)
    p.tourner("Boule", x=-math.degrees(y / RAYON_BOULE))


def mains(p, t=0, force=0, y=0, z=0):
    """Pattes avant posées sur la boule."""
    for nom, s in (("Patte_D1", 0), ("Patte_G1", .5)):
        k = sin(t + s)
        p.pied[nom] = (0, y - .8 * force * abs(k), z + 1.6 * force * k)


def bousier_repos(p, t):
    p.bouger("Corps", z=.4 * sin(t))
    p.tourner("Tete", x=4 * sin(t - .1), z=8 * sin(t))
    y = .9 * sin(t)
    rouler(p, y)
    mains(p, t, 0, y)
    p.deux("Elytre_*", y=2 + 2 * sin(t))
    antennes(p, t * 2, 10)


def bousier_marche(p, t):
    marcher(p, t * 4, PAS_BOUSIER[0], 3)
    p.bouger("Corps", z=.5 * sin(t * 8), x=.5 * sin(t * 4))
    p.tourner("Corps", x=-5, y=3 * sin(t * 4))
    p.tourner("Tete", x=5 + 3 * sin(t * 8))
    p.tourner("Boule", x=-360 * t)
    p.bouger("Boule", x=.4 * sin(t * 4))
    mains(p, t * 4, 1)
    antennes(p, t * 8, 8)


def bousier_attaque(p, t):
    # Recule, prend appui et projette sa boule, qui revient en roulant.
    p.bouger("Corps", y=cles(t, (0, 0), (.3, -5), (.44, 5), (.62, 3), (1, 0)), z=cles(t, (0, 0), (.3, -1), (.44, 1.5), (.7, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.3, -8), (.44, 16), (.62, 6), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.3, -14), (.44, 26), (.7, 0)))
    y = cles(t, (0, 0), (.3, -4.5)) if t < .3 else -4.5 + 24.5 * min(1, (t - .3) / .2) ** 1.4 if t < .5 else cles(t, (.5, 20), (.6, 16), (.95, 0))
    rouler(p, y, cles(t, (.3, 0), (.4, 4), (.5, .5), (.56, 2), (.64, 0)))
    libre = cles(t, (.38, 0), (.5, 1), (.8, 1), (.95, 0))
    mains(p, 0, 0, cles(t, (0, 0), (.3, -4.5), (.44, 6), (.7, 0)), 4 * libre * cles(t, (.4, 0), (.5, 1), (.75, 0)))
    p.deux("Elytre_*", y=cles(t, (0, 0), (.3, 22), (.5, 26), (.8, 0)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.3, 20), (.5, -14), (.8, 0)))


def bousier_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-2.5 * r, z=-1 * r)
    p.tourner("Corps", x=5 * r, y=5 * r)
    p.tourner("Tete", x=-14 * r)
    rouler(p, -1.4 * r)
    mains(p, 0, 0, -1.4 * r)
    p.deux("Elytre_*", y=12 * abs(r))


def bousier_mort(p, t):
    # Bascule sur le dos pendant que la boule s'éloigne toute seule.
    se_retourner(p, t, 1.6)
    rouler(p, cles(t, (.1, 0), (.8, 15), (.92, 14)))
    p.tourner("Boule", z=cles(t, (.1, 0), (.9, 14)))
    p.deux("Elytre_*", y=cles(t, (.1, 0), (.35, 26), (.6, 6), (.95, 12)))
    p.tourner("Tete", x=cles(t, (0, 0), (.16, 18), (.5, -34), (.95, -28)))
    p.deux("Antenne_*1", x=cles(t, (.4, 0), (.9, 24)))


def bousier_apparition(p, t):
    # La boule sort de terre la première, poussée par-dessous.
    b = min(1, max(0, t / .4))
    p.bouger("Boule", z=cles(t, (0, -24), (.3, 6), (.42, 0), (.5, 1.6), (.58, 0)))
    p.tourner("Boule", x=cles(t, (0, 300), (.42, 0)))
    s = max(0, (t - .22) / .78)
    sortir_de_terre(p, s, 26)
    k = cles(s, (.5, 0), (.75, 1))
    for nom in ("Patte_D1", "Patte_G1"):
        x, y, z = p.pied[nom]
        p.pied[nom] = (x, y * (1 - k), z * (1 - k))
    p.deux("Elytre_*", y=cles(s, (.4, 0), (.55, 30), (.8, 0)))


# -- Mille-pattes ----------------------------------------------------------
MP_AV = ("Avant1", "Avant2", "Avant3", "Avant4", "Tete")
MP_AR = ("Arriere1", "Arriere2", "Arriere3", "Arriere4", "Arriere5")


def pattes_millepattes(p, t, amplitude=24, leve=20):
    """Vague de pas qui court le long du corps."""
    for n in range(10):
        for c, s, d in (("D", 1, 0), ("G", -1, .5)):
            f = t + n * .14 + d
            p.tourner(f"Patte_{c}{n}", z=s * amplitude * math.cos(TAU * f), y=-s * leve * max(0, sin(f)))


def onduler(p, t, force, x=0):
    p.bouger("Corps", x=force * .12 * sin(t) + x)
    chaine(p, MP_AV, MP_AR, lambda i: force * math.cos(TAU * (t - i * .13)), "z")


def millepattes_repos(p, t):
    onduler(p, t, 7)
    pattes_millepattes(p, t * 2, 6, 6)
    p.tourner("Tete", x=4 + 4 * sin(t * 2))
    machoires(p, 10 + 10 * sin(t * 3))
    antennes(p, t * 2, 12)


def millepattes_marche(p, t):
    onduler(p, t, 17)
    pattes_millepattes(p, t * 2)
    p.bouger("Corps", z=.3 * sin(t * 4))
    p.tourner("Tete", x=3 * sin(t * 2))
    machoires(p, 8 + 8 * sin(t * 2))
    antennes(p, t * 2, 12)


def millepattes_attaque(p, t):
    # Dresse tout l'avant du corps comme un cobra, puis s'abat.
    d = cles(t, (0, 0), (.4, 1), (.46, 1.04), (.55, -.1), (.66, .06), (1, 0))
    chaine(p, MP_AV, MP_AR, lambda i: d * {1: 20, 2: 42, 3: 60, 4: 56, 5: 22}.get(i, 4 if i == 0 else 0))
    p.bouger("Corps", y=cles(t, (0, 0), (.4, -7), (.55, 6), (.7, 5), (1, 0)), z=max(0, d) * 1)
    for os in MP_AV[1:4]:
        p.tourner(os, z=5 * sin(t * 3) * max(0, d))
    pattes_millepattes(p, t * 3, 14, 12 + 20 * max(0, d))
    machoires(p, cles(t, (0, 10), (.4, 42), (.5, 42), (.56, -14), (.76, -10), (1, 10)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.4, 26), (.56, -18), (1, 0)))


def millepattes_touche(p, t):
    r = recul(t)
    chaine(p, MP_AV, MP_AR, lambda i: r * 9 * math.cos(i * 1.4), "z")
    p.bouger("Corps", y=-3 * r, z=.8 * abs(r))
    p.tourner("Tete", x=18 * r)
    pattes_millepattes(p, t, 10 * abs(r), 26 * abs(r))
    machoires(p, 10 + 24 * r)


def millepattes_mort(p, t):
    # Se tord de douleur puis s'enroule en spirale au sol.
    v = cles(t, (0, 0), (.1, 1), (.45, .6), (.62, 0))
    e = cles(t, (.22, 0), (.8, 1))
    chaine(p, MP_AV, MP_AR, lambda i: 22 * v * sin(t * 4 - i * .16) + e * 33 * i, "z")
    p.bouger("Corps", x=-14 * e, z=cles(t, (0, 0), (.1, 2), (.3, 1.5), (.7, -2.4)))
    f = cles(t, (.6, 1), (.95, 0))
    for n in range(10):
        for c, s in (("D", 1), ("G", -1)):
            p.tourner(f"Patte_{c}{n}", z=s * 20 * f * sin(t * 8 + n * .2), y=s * -cles(t, (.5, 0), (.75 + n * .02, 24)))
    p.tourner("Tete", x=cles(t, (0, 0), (.1, 30), (.5, 10), (.85, -4)))
    machoires(p, cles(t, (0, 10), (.1, 40), (.9, 18)))
    p.deux("Antenne_*1", x=cles(t, (.5, 0), (.95, -34)))


def millepattes_apparition(p, t):
    # Sort en arc, comme un serpent de mer, et se pose anneau par anneau.
    p.bouger("Corps", y=cles(t, (0, -22), (.7, 0)), z=cles(t, (0, -40), (.12, -34), (.45, 3), (.62, 3.5), (.78, 0)))

    def angle(i):
        d = .03 * (5 - i)
        return cles(t, (0, 62), (.22 + d, 50), (.42 + d, -16), (.6 + d, -4), (.72 + d, 0))
    chaine(p, MP_AV, MP_AR, angle)
    pattes_millepattes(p, t * 6, 20 * cles(t, (.8, 1), (1, .3)), 18 * cles(t, (.7, 1), (1, .3)))
    machoires(p, cles(t, (0, 0), (.35, 40), (.7, 30), (.8, -8), (1, 10)))
    antennes(p, t * 4, 14)


# -- Bombardier ------------------------------------------------------------
def bombardier_repos(p, t):
    p.bouger("Corps", z=.4 * sin(t))
    p.tourner("Abdomen", x=3 * sin(t - .1))
    p.tourner("Buse", x=5 * sin(t - .2), z=9 * sin(t * 2))
    p.tourner("Tete", x=3 * sin(t - .1), z=7 * sin(t))
    p.deux("Elytre_*", y=1.5 + 1.5 * sin(t))
    machoires(p, 5 + 5 * sin(t * 2))
    antennes(p, t * 2, 9)


def bombardier_marche(p, t):
    marcher(p, t, 9, 3.4)
    p.bouger("Corps", z=.5 * sin(t * 2))
    p.tourner("Corps", y=3 * sin(t), z=3 * sin(t + .1))
    p.tourner("Abdomen", x=3 * sin(t * 2 - .2), z=-6 * sin(t))
    p.tourner("Buse", z=-6 * sin(t - .1))
    p.tourner("Tete", x=2 * sin(t * 2), z=-3 * sin(t))
    antennes(p, t * 2, 8)


def bombardier_attaque(p, t):
    # Pique du nez, relève l'abdomen par-dessus et tire son acide vers l'avant.
    leve = cles(t, (0, 0), (.34, 1), (.78, 1), (1, 0))
    tir = cles(t, (.5, 0), (.55, 1), (.64, .25), (.74, 0))
    charge = cles(t, (.3, 0), (.5, 1), (.55, 0))
    p.tourner("Corps", x=-24 * leve + 9 * tir)
    p.bouger("Corps", y=-3 * tir - 1 * leve, z=2.2 * leve)
    p.tourner("Abdomen", x=-78 * leve + 16 * tir + 1.6 * charge * trembler(t, 14))
    p.tourner("Buse", x=-48 * leve + 20 * tir)
    p.bouger("Buse", y=1.4 * charge - 1 * tir)
    p.tourner("Tete", x=20 * leve - 6 * tir)
    p.deux("Elytre_*", y=16 * charge + 22 * tir, z=-10 * tir)
    machoires(p, 26 * leve)
    p.deux("Antenne_*1", x=26 * leve - 20 * tir)


def bombardier_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-2.6 * r, z=.8 * r)
    p.tourner("Corps", x=9 * r, y=-6 * r)
    p.tourner("Abdomen", x=-14 * r)
    p.tourner("Tete", x=14 * r, z=12 * r)
    p.deux("Elytre_*", y=12 * abs(r))
    p.deux("Antenne_*1", x=28 * r)


def bombardier_mort(p, t):
    se_retourner(p, t, -.4)
    p.tourner("Abdomen", x=cles(t, (0, 0), (.16, -16), (.55, 8), (.8, 0)))
    p.tourner("Buse", x=cles(t, (.5, 0), (.9, 20)))
    p.deux("Elytre_*", y=cles(t, (.1, 0), (.32, 22), (.6, 4), (.95, 8)))
    p.tourner("Tete", x=cles(t, (0, 0), (.16, 20), (.6, -8), (.95, 10)))
    p.deux("Antenne_*1", x=cles(t, (.1, 0), (.5, -58)))


def bombardier_apparition(p, t):
    sortir_de_terre(p, t, 32)
    p.tourner("Abdomen", x=cles(t, (0, 16), (.5, -18), (.7, 8), (1, 0)))
    p.deux("Elytre_*", y=cles(t, (.4, 0), (.56, 26), (.8, 0)))
    machoires(p, cles(t, (0, 0), (.45, 30), (.75, 16), (1, 5)))
    antennes(p, t * 3, 12 * (1 - t))
