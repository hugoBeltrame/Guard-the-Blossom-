"""Animations des cinq boss : les six habituelles, une deuxième attaque et une
entrée en rage, pendant laquelle le jeu remplace le modèle par sa forme en furie."""
import math

from animations import antennes, battre, cles, machoires, marcher, pattes_vol, recul, sin, trembler
from animations_renforts import chaine


def cote(p, os, c, x=0, y=0, z=0):
    """Tourne l'os d'un seul côté, avec les mêmes signes que `Pose.deux`."""
    s = 1 if c == "D" else -1
    p.tourner(os.replace("*", c), x, -s * y, s * z)


def secousse(t, debut, fin, force, n=12):
    """Tremblement qui s'éteint entre `debut` et `fin`."""
    return force * trembler(t, n) * cles(t, (debut - .02, 0), (debut + .02, 1), (fin, 0))


# -- Reine de la ruche -------------------------------------------------------
AILES_REINE = ("Aile_*1", "Aile_*2")


def reine_vol(p, t, cycles, penche=0, force=1):
    p.bouger("Corps", z=2.6 * sin(t), x=1.2 * sin(t + .25))
    p.tourner("Corps", x=penche + 2.5 * sin(t - .2), y=2 * sin(t + .3))
    p.tourner("Tete", x=-penche * .7 + 3 * sin(t - .1), z=5 * sin(t + .4))
    p.tourner("Abdomen", x=5 * sin(t - .25), y=3 * sin(t))
    p.tourner("Abdomen2", x=6 * sin(t - .35))
    battre(p, cycles, t, -14 * force, 30 * force, AILES_REINE, 6)
    machoires(p, 6 + 6 * sin(t * 2))
    antennes(p, t * 2, 5)
    pattes_vol(p, t, -penche)


def reine_repos(p, t):
    reine_vol(p, t, 14)


def reine_marche(p, t):
    reine_vol(p, t, 9, -12, 1.2)
    p.tourner("Abdomen", x=-10)


def reine_attaque(p, t):
    # Monte, replie la ruche sous elle, puis s'abat dard en avant.
    battre(p, 12, t, -18, 36, AILES_REINE, 6)
    p.bouger("Corps", y=cles(t, (0, 0), (.4, -10), (.54, 10), (.7, 9), (1, 0)),
             z=cles(t, (0, 0), (.4, 20), (.46, 20), (.55, 1), (.7, 2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.4, 34), (.54, 24), (.7, 22), (1, 0)) + secousse(t, .55, .8, 2))
    p.tourner("Tete", x=cles(t, (0, 0), (.4, -26), (.55, -20), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.4, -10), (.54, 34), (.7, 30), (1, 0)))
    p.tourner("Abdomen2", x=cles(t, (0, 0), (.4, -12), (.54, 20), (.7, 16), (1, 0)))
    p.bouger("Dard", z=cles(t, (0, 0), (.4, 4), (.54, -3), (.75, -1), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 0), (.4, 30), (.55, -20), (1, 0)))
    machoires(p, cles(t, (0, 6), (.4, 34), (.6, 0), (1, 6)))


def reine_attaque2(p, t):
    # Appel de l'essaim : la ruche vibre, se balance en avant et lâche les ouvrières.
    battre(p, 24, t, -10, 26, AILES_REINE, 4)
    charge = cles(t, (0, 0), (.35, 1), (.52, 1), (.6, 0))
    p.bouger("Corps", z=cles(t, (0, 0), (.5, 9), (.62, 13), (1, 0)), y=cles(t, (0, 0), (.5, 3), (.62, -6), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.5, -10), (.62, 38), (.8, 32), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.5, -16), (.62, 24), (.8, 18), (1, 0)), z=5 * charge * trembler(t, 14))
    p.tourner("Abdomen2", x=cles(t, (0, 0), (.5, -18), (.63, 26), (.8, 18), (1, 0)), z=7 * charge * trembler(t + .02, 14))
    p.tourner("Tete", x=cles(t, (0, 0), (.5, -14), (.62, 10), (.8, 6), (1, 0)))
    machoires(p, cles(t, (0, 6), (.5, 4), (.62, 44), (.82, 40), (1, 6)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.5, -34), (.64, 24), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 0), (.5, -14), (.64, 34), (1, 0)))


def reine_rage(p, t):
    battre(p, 26, t, -20, 40, AILES_REINE, 5)
    f = cles(t, (0, 0), (.3, 1), (.86, 1), (1, 0))
    p.bouger("Corps", z=cles(t, (0, 0), (.28, -9), (.46, 14), (.85, 12), (1, 0)), x=f * .9 * trembler(t, 20))
    p.tourner("Corps", x=cles(t, (0, 0), (.28, -22), (.46, 26), (.85, 22), (1, 0)), z=f * 2.5 * trembler(t, 17))
    p.tourner("Tete", x=cles(t, (0, 0), (.28, -24), (.46, 24), (.85, 20), (1, 0)), y=f * 7 * trembler(t, 9))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.28, 26), (.46, -20), (.85, -16), (1, 0)), z=f * 6 * trembler(t, 11))
    p.tourner("Abdomen2", x=cles(t, (0, 0), (.28, 24), (.48, -20), (.85, -14), (1, 0)))
    machoires(p, cles(t, (0, 6), (.28, 0), (.46, 50), (.85, 46), (1, 6)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.28, -30), (.48, 26), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 0), (.28, -24), (.46, 36), (.85, 30), (1, 0)))


def reine_touche(p, t):
    r = recul(t)
    battre(p, 5, t, -14, 30, AILES_REINE, 6)
    p.bouger("Corps", y=-3 * r, z=1.5 * r)
    p.tourner("Corps", x=8 * r, y=5 * r)
    p.tourner("Tete", x=12 * r, z=-12 * r)
    p.tourner("Abdomen", x=-14 * r)
    p.tourner("Abdomen2", x=-12 * r)
    machoires(p, 26 * r)
    p.deux("Antenne_*1", x=26 * r)


def reine_mort(p, t):
    # Ses ailes lâchent une à une, elle tombe, rebondit et s'éteint.
    f = cles(t, (.08, 1), (.5, .35), (.56, 0))
    pose = cles(t, (.5, 0), (.62, 1))
    for c, d in (("D", 0), ("G", .3)):
        v = 34 * f * trembler(t + d * .02, 11) * (1 if c == "D" else cles(t, (.16, 1), (.24, .3)))
        cote(p, "Aile_*1", c, y=8 * f + v - 11 * pose + cles(t, (.56, 0), (.64, 24), (.76, 0)), z=-24 * pose)
        cote(p, "Aile_*2", c, y=8 * f + v * .8 - 13 * pose + cles(t, (.56, 0), (.65, 20), (.78, 0)), z=-16 * pose)
    chute = min(1, max(0, (t - .3) / .26)) ** 2
    p.bouger("Corps", z=cles(t, (0, 0), (.14, 8), (.3, 5)) - 30.5 * chute + cles(t, (.56, 0), (.63, 5), (.7, 0)) - 1.5 * pose,
             x=6 * cles(t, (.1, 0), (.3, 1), (.56, -.6)))
    p.tourner("Corps", x=cles(t, (0, 0), (.14, 30), (.42, -20), (.6, 8), (.72, 3)),
              y=cles(t, (.1, 0), (.24, 20), (.42, -16), (.58, 6), (.75, 9)), z=cles(t, (.12, 0), (.56, 32)))
    p.tourner("Tete", x=cles(t, (0, 0), (.14, 26), (.5, 6), (.64, 14), (.82, -14)), z=cles(t, (.62, 0), (.85, 14)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.14, 20), (.42, -20), (.6, -60)))
    p.tourner("Abdomen2", x=cles(t, (0, 0), (.14, 16), (.42, -14), (.62, 8), (.8, 2)))
    machoires(p, cles(t, (0, 6), (.14, 44), (.6, 30), (.9, 14)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.14, 26), (.6, 14), (.88, -46)))
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", x=cles(t, (0, 0), (.2, 24), (.56, 0)), y=cles(t, (.4, 0), (.58, 66)))


def reine_apparition(p, t):
    # Descend en spirale, ralentit, puis se cabre pour se montrer.
    battre(p, 24, t, -18, 36, AILES_REINE, 6)
    p.bouger("Corps", z=cles(t, (0, 90), (.5, 8), (.62, -4), (.76, 6), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, -20), (.45, -10), (.62, -12), (.76, 28), (.9, 24), (1, 0)), y=-14 * cles(t, (0, 1), (.5, 0)),
              z=420 * cles(t, (0, -1), (.55, 0)))
    p.tourner("Tete", x=cles(t, (0, 10), (.62, -16), (.76, 22), (.9, 18), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, -26), (.5, -18), (.64, 20), (.78, -14), (1, 0)))
    p.tourner("Abdomen2", x=cles(t, (0, -20), (.5, -14), (.66, 18), (.8, -12), (1, 0)))
    machoires(p, cles(t, (.62, 6), (.76, 48), (.9, 44), (1, 6)))
    p.deux("Antenne_*1", x=cles(t, (0, 24), (.6, -20), (.78, 20), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 24), (.62, -10), (.78, 30), (1, 0)))


# -- Colosse des racines -------------------------------------------------------
def arbre(p, x=0, y=0):
    """L'arbre du dos suit avec du retard ; la cime bouge plus que le tronc."""
    p.tourner("Arbre", x=x, y=y)
    p.tourner("Arbre2", x=x * 1.4, y=y * 1.4)


def colosse_repos(p, t):
    p.bouger("Corps", z=.9 * sin(t))
    p.tourner("Corps", y=.8 * sin(t + .2))
    p.tourner("Tete", x=3 * sin(t - .15), z=6 * sin(t + .1))
    arbre(p, 1.5 * sin(t - .25), 2 * sin(t - .1))
    machoires(p, 6 + 6 * sin(t * 2))


def colosse_marche(p, t):
    marcher(p, t, 17, 8, .66)
    p.bouger("Corps", z=1.3 * sin(t * 2), x=1.6 * sin(t))
    p.tourner("Corps", y=3 * sin(t), x=1.2 * sin(t * 2 + .1), z=1.5 * sin(t + .2))
    p.tourner("Tete", x=4 * sin(t * 2 - .15), z=-3 * sin(t))
    arbre(p, 2.5 * sin(t * 2 - .25), -4 * sin(t - .1))
    machoires(p, 5 + 5 * sin(t * 2))


def colosse_attaque(p, t):
    # Baisse la corne jusqu'au sol, avance de tout son poids, puis arrache tout vers le haut.
    p.bouger("Corps", y=cles(t, (0, 0), (.38, -8), (.52, 9), (.7, 8), (1, 0)), z=cles(t, (0, 0), (.38, -1), (.52, 0), (.62, 3), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.38, -3), (.5, -3), (.62, 13), (.76, 9), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.38, -7), (.5, -8), (.6, 34), (.76, 26), (1, 0)),
              y=secousse(t, .6, .85, 3, 9))
    arbre(p, cles(t, (0, 0), (.38, 5), (.52, 11), (.66, -14), (.8, 8), (.9, -3), (1, 0)))
    machoires(p, cles(t, (0, 5), (.38, 34), (.54, -4), (1, 5)))


def colosse_attaque2(p, t):
    # Séisme : se dresse sur ses pattes arrière et retombe.
    leve = cles(t, (0, 0), (.14, -.12), (.42, 1), (.52, 1.04), (.6, -.14), (.7, .03), (1, 0))
    p.tourner("Corps", x=30 * leve)
    p.bouger("Corps", z=11 * leve - 2 * cles(t, (.56, 0), (.6, 1), (.75, 0)), y=-5 * max(0, leve))
    p.tourner("Tete", x=cles(t, (0, 0), (.42, 16), (.52, 20), (.6, -3), (.75, -1), (1, 0)))
    haut = max(0, leve)
    battement = 4 * trembler(t, 5) * cles(t, (.3, 0), (.42, 1), (.52, 0))
    for c, s in (("D", 1), ("G", -1)):
        p.pied[f"Patte_{c}1"] = (-5 * s * haut, -2 * haut, 34 * haut + s * battement)
        p.pied[f"Patte_{c}2"] = (0, 2 * haut, 9 * haut)
    arbre(p, cles(t, (0, 0), (.4, -8), (.52, -4), (.62, 18), (.72, -12), (.82, 7), (.91, -3), (1, 0)), secousse(t, .6, .95, 3, 9))
    machoires(p, cles(t, (0, 5), (.45, 40), (.6, 0), (1, 5)))


def colosse_rage(p, t):
    f = cles(t, (0, 0), (.3, 1), (.86, 1), (1, 0))
    pas = lambda d: max(0, sin((t - d) * 4)) * cles(t, (.02, 0), (.06, 1), (.36, 1), (.4, 0))
    p.pied["Patte_D1"] = (0, 3 * pas(0), 9 * pas(0))
    p.pied["Patte_G1"] = (0, 3 * pas(.125), 9 * pas(.125))
    p.bouger("Corps", z=cles(t, (0, 0), (.36, -2), (.48, 5), (.85, 4), (1, 0)), x=f * .8 * trembler(t, 19))
    p.tourner("Corps", x=cles(t, (0, 0), (.36, -5), (.48, 11), (.85, 9), (1, 0)), y=f * 1.4 * trembler(t, 15))
    p.tourner("Tete", x=cles(t, (0, 0), (.36, -5), (.48, 30), (.85, 26), (1, 0)), z=f * 9 * trembler(t, 5))
    arbre(p, f * 6 * trembler(t, 9), f * 7 * trembler(t + .03, 7))
    machoires(p, cles(t, (0, 5), (.36, -4), (.48, 42), (.85, 38), (1, 5)))


def colosse_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-1.6 * r, z=-1 * r)
    p.tourner("Corps", x=2.5 * r, y=2 * r)
    p.tourner("Tete", x=10 * r, z=-9 * r)
    arbre(p, -9 * r, 4 * r)
    machoires(p, 18 * r)


def colosse_mort(p, t):
    # Chancelle, ses pattes cèdent, puis l'arbre se couche.
    p.bouger("Corps", z=cles(t, (0, 0), (.12, 4), (.24, -2), (.32, 0), (.46, -6.6), (.51, -5.4), (.56, -6.8)),
             x=cles(t, (.05, 0), (.2, 4), (.34, -4), (.48, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.12, 9), (.24, -3), (.34, 4), (.48, 0)), y=cles(t, (.05, 0), (.2, 6), (.34, -7), (.48, 2)))
    e = cles(t, (.3, 0), (.48, 1))
    for nom in p.ins.pattes:
        s = 1 if "_D" in nom else -1
        p.pied[nom] = (s * 9 * e, (3 - int(nom[-1]) * 1.5) * 4 * e, 0)
    p.tourner("Tete", x=cles(t, (0, 0), (.12, 28), (.3, 6), (.46, 14), (.58, -1), (.63, 1), (.68, -1)), z=cles(t, (.1, 0), (.24, 12), (.4, -8), (.62, 7)))
    machoires(p, cles(t, (0, 5), (.12, 44), (.5, 30), (.7, 12)))
    tombe = min(1, max(0, (t - .56) / .2)) ** 2
    p.tourner("Arbre", x=cles(t, (0, 0), (.12, -8), (.3, 6), (.5, 0)), y=cles(t, (0, 0), (.2, -6), (.36, 7), (.5, 0)) + 74 * tombe - cles(t, (.76, 0), (.82, 8), (.88, 0)))
    p.tourner("Arbre2", x=cles(t, (0, 0), (.12, -10), (.3, 9), (.5, 0)),
              y=cles(t, (0, 0), (.2, -8), (.36, 9), (.5, 0)) - 14 * tombe + cles(t, (.76, 0), (.82, 30), (.9, 22)))


def colosse_apparition(p, t):
    # Un arbre gris pousse au milieu du pré... puis la colline se lève avec lui.
    prof = cles(t, (0, 84), (.28, 41), (.46, 41), (.62, -7), (.7, 2.5), (.78, 0))
    tremble = cles(t, (.32, 0), (.4, 1), (.58, 1), (.66, 0))
    p.bouger("Corps", z=-prof, x=1.2 * tremble * trembler(t, 21))
    p.tourner("Corps", x=cles(t, (.46, 0), (.56, 12), (.7, -3), (.78, 0)), y=2 * tremble * trembler(t, 16))
    for nom in p.ins.pattes:
        d = .025 * int(nom[-1])
        p.pied[nom] = (0, 0, cles(t, (0, -84), (.28, -41), (.46 + d, -41), (.6 + d, 13), (.7 + d, 0)))
    p.tourner("Tete", x=cles(t, (0, -10), (.5, -10), (.62, 16), (.72, -10), (.82, 26), (.92, 24), (1, 0)), z=6 * trembler(t, 6) * cles(t, (.78, 0), (.83, 1), (.93, 0)))
    arbre(p, cles(t, (.44, 0), (.56, -12), (.68, 14), (.76, -8), (.84, 4), (1, 0)), 3 * tremble * trembler(t, 9) + 3 * sin(t * 2) * cles(t, (0, 1), (.3, 0)))
    machoires(p, cles(t, (.74, 0), (.82, 42), (.92, 38), (1, 6)))


# -- Tisseuse aux mille fils ---------------------------------------------------
def palpes(p, t, force):
    p.tourner("Palpe_D", x=force * sin(t * 2), z=-force * .6 * sin(t))
    p.tourner("Palpe_G", x=force * sin(t * 2 + .4), z=force * .6 * sin(t + .4))


def tisseuse_repos(p, t):
    p.bouger("Corps", z=1.6 * sin(t), x=.8 * sin(t + .3))
    p.tourner("Abdomen", x=3 * sin(t - .2), z=3 * sin(t))
    p.tourner("Tete", z=8 * sin(t + .1), y=6 * sin(t + .3))
    machoires(p, 5 + 5 * sin(t * 2))
    palpes(p, t, 9)
    leve = max(0, sin(t * 2)) * cles(t, (.5, 0), (.55, 1), (.95, 1), (1, 0))
    p.pied["Patte_D1"] = (0, 0, 6 * leve)


def tisseuse_marche(p, t):
    marcher(p, t, 22, 12)
    p.bouger("Corps", z=1.2 * sin(t * 2), x=1.2 * sin(t))
    p.tourner("Corps", y=2 * sin(t), z=2 * sin(t + .1))
    p.tourner("Abdomen", x=3 * sin(t * 2 - .2), z=-5 * sin(t))
    p.tourner("Tete", z=-3 * sin(t), y=3 * sin(t + .2))
    machoires(p, 5 + 5 * sin(t * 2))
    palpes(p, t, 7)


def tisseuse_attaque(p, t):
    # Deux coups de lance avec les pattes avant, l'une puis l'autre.
    p.bouger("Corps", z=cles(t, (0, 0), (.25, 6), (.72, 3), (1, 0)), y=cles(t, (0, 0), (.25, -7), (.4, 4), (.52, 0), (.66, 6), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.25, 13), (.4, 2), (.52, 8), (.66, -3), (1, 0)), z=cles(t, (.2, 0), (.38, 9), (.64, -9), (1, 0)))
    for c, s, d in (("D", 1, 0), ("G", -1, .26)):
        u = t - d
        p.pied[f"Patte_{c}1"] = (s * cles(u, (0, 0), (.25, -4), (.38, -20), (.5, -20), (.68, 0)),
                                 cles(u, (0, 0), (.25, 4), (.38, 20), (.5, 20), (.68, 0)),
                                 cles(u, (0, 0), (.25, 44), (.3, 46), (.38, 0), (.5, 0), (.59, 12), (.68, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.25, 6), (.66, -8), (1, 0)), y=cles(t, (0, 0), (.38, -12), (.64, 12), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.25, -10), (.4, 5), (.66, 6), (1, 0)))
    machoires(p, cles(t, (0, 5), (.25, 28), (.68, 10), (1, 5)))
    palpes(p, t, 10)


def tisseuse_attaque2(p, t):
    # Jet de toile : se hausse, passe l'abdomen sous elle et tire vers l'avant.
    h = cles(t, (0, 0), (.4, 1), (.75, 1), (1, 0))
    tir = cles(t, (.5, 0), (.56, 1), (.72, .3), (1, 0))
    p.bouger("Corps", z=17 * h - 2 * tir, y=-6 * h + 5 * tir)
    p.tourner("Corps", x=14 * h + 6 * tir)
    p.tourner("Abdomen", x=44 * h + 12 * tir, z=3 * trembler(t, 12) * cles(t, (.3, 0), (.42, 1), (.52, 0)))
    p.tourner("Tete", x=-20 * h - 6 * tir)
    for c, s in (("D", 1), ("G", -1)):
        p.pied[f"Patte_{c}1"] = (s * 6 * h, 6 * h, 24 * h + 6 * tir)
        p.pied[f"Patte_{c}4"] = (s * 4 * h, -3 * h, 0)
    machoires(p, 5 + 30 * h)
    palpes(p, t * 2, 12)


def tisseuse_rage(p, t):
    f = cles(t, (0, 0), (.3, 1), (.86, 1), (1, 0))
    h = cles(t, (0, 0), (.24, -.5), (.42, 1), (.86, 1), (1, 0))
    p.bouger("Corps", z=11 * h, y=-5 * max(0, h), x=f * .9 * trembler(t, 19))
    p.tourner("Corps", x=20 * h, y=f * 2 * trembler(t, 13))
    p.tourner("Tete", x=-6 * h, y=f * 13 * trembler(t, 6), z=f * 7 * trembler(t, 4))
    p.tourner("Abdomen", x=-14 * h, z=f * 6 * trembler(t, 9))
    for c, s, d in (("D", 1, 0), ("G", -1, .5)):
        v = max(0, h)
        p.pied[f"Patte_{c}1"] = (s * 8 * v, 5 * v + 5 * v * sin(t * 5 + d), 50 * v + 5 * v * sin(t * 5 + d))
        p.pied[f"Patte_{c}2"] = (s * 4 * v, 5 * v, 28 * v + 5 * v * sin(t * 5 + d + .25))
    machoires(p, cles(t, (0, 5), (.24, 0), (.42, 40), (.86, 36), (1, 5)))
    palpes(p, t * 3, 16)


def tisseuse_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-3 * r, z=-2.5 * r)
    p.tourner("Corps", x=5 * r, y=4 * r)
    p.tourner("Tete", x=10 * r, y=16 * r)
    p.tourner("Abdomen", x=-10 * r, z=6 * r)
    machoires(p, 24 * r)
    p.deux("Palpe_*", x=20 * r)


def tisseuse_mort(p, t):
    # Vacille sur ses échasses, s'effondre, puis ses pattes se referment.
    p.bouger("Corps", z=cles(t, (0, 0), (.12, 9), (.26, 0), (.34, 3), (.48, -11.5), (.53, -9), (.58, -11.5)),
             x=cles(t, (.06, 0), (.2, 7), (.34, -7), (.5, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.12, 18), (.3, -5), (.5, 0)), y=cles(t, (.06, 0), (.2, 10), (.34, -11), (.5, 5)))
    glisse = cles(t, (.32, 0), (.48, 1), (.62, 1), (.92, -1))
    for nom, (h, g, pied) in p.ins.pattes.items():
        k = .16 * glisse if glisse > 0 else .5 * glisse
        d = .05 * trembler(t, 6) * cles(t, (.6, 0), (.66, 1), (.9, 0))
        p.pied[nom] = (pied[0] * (k + d), pied[1] * k, max(0, 10 * (trembler(t, 4) if int(nom[-1]) == 1 else 0)) * cles(t, (.06, 0), (.12, 1), (.32, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.12, 20), (.5, 8), (.62, 2)), y=cles(t, (.1, 0), (.22, 18), (.36, -16), (.6, 24)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.12, -16), (.4, 6), (.54, 3), (.6, 6)), z=cles(t, (.2, 0), (.5, 8)))
    machoires(p, cles(t, (0, 5), (.12, 40), (.6, 26), (.9, 8)))
    p.deux("Palpe_*", x=cles(t, (0, 0), (.12, 30), (.5, 0), (.7, -14)))


def tisseuse_apparition(p, t):
    # Descend de l'arbre pattes repliées, se laisse tomber, puis se déplie.
    z = cles(t, (0, 100), (.34, 34), (.42, 36))
    if t > .42:
        z = 36 * (1 - min(1, (t - .42) / .12) ** 2) - cles(t, (.53, 0), (.58, 12), (.72, -3), (.82, 0))
    air = cles(t, (.42, 1), (.54, 0))
    p.bouger("Corps", z=z, x=2 * sin(t * 3) * air)
    p.tourner("Corps", z=200 * cles(t, (0, -1), (.4, 0)), x=cles(t, (0, -16), (.42, -10), (.56, 0), (.8, 14), (.92, 11), (1, 0)))
    for nom, (h, g, pied) in p.ins.pattes.items():
        s = 1 if "_D" in nom else -1
        n = int(nom[-1])
        a = math.radians(200 * cles(t, (0, -1), (.4, 0)))
        x, y = pied[0] * (1 - .42 * air), pied[1] * (1 - .42 * air)
        x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
        fier = cles(t, (.68, 0), (.8, 1), (.92, 1), (1, 0)) if n == 1 else 0
        p.pied[nom] = (x - pied[0] + 6 * s * fier, y - pied[1], (z + 5 + 2 * sin(t * 6 + n * .2)) * air + 34 * fier)
    p.tourner("Abdomen", x=cles(t, (0, -24), (.42, -20), (.58, 8), (.8, -10), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 14), (.45, 14), (.6, -10), (.8, 4), (1, 0)), y=cles(t, (.6, 0), (.72, 24), (.82, 24), (.9, -14), (1, 0)))
    machoires(p, cles(t, (.6, 2), (.8, 36), (.92, 32), (1, 5)))
    palpes(p, t * 2, 8)


# -- Ver-lotus ---------------------------------------------------------------
ANNEAUX = ("Anneau1", "Anneau2", "Anneau3", "Anneau4", "Anneau5", "Tete")


def petales(p, o, d=0):
    """Ouvre la fleur de `o` degrés ; `d` décale les pétales latéraux."""
    p.tourner("Petale_H", x=o)
    p.tourner("Petale_B", x=-o)
    for c, s in (("D", 1), ("G", -1)):
        p.tourner(f"Petale_{c}1", x=(o + d) * .5, z=-s * (o + d) * .87)
        p.tourner(f"Petale_{c}2", x=-(o + d) * .5, z=-s * (o + d) * .87)


def ver(p, x=lambda i: 0, y=lambda i: 0):
    """`x(i)` incline l'anneau i vers l'arrière, `y(i)` sur le côté (0 = au sol, 6 = tête)."""
    chaine(p, ANNEAUX, (), x)
    prec = y(0)
    p.tourner("Corps", y=prec)
    for i, os in enumerate(ANNEAUX, 1):
        a = y(i)
        p.tourner(os, y=a - prec)
        prec = a


def verlotus_repos(p, t):
    ver(p, lambda i: 2.2 * i / 6 * sin(t * 2 - i * .1), lambda i: 9 * i / 6 * sin(t - i * .09))
    p.tourner("Tete", x=-3, z=7 * sin(t - .3))
    petales(p, 13 + 6 * sin(t * 2 - .3), 3 * sin(t))
    p.bouger("Langue", y=-8)


def verlotus_marche(p, t):
    # Fend la terre, penché en avant, le corps en serpentin.
    ver(p, lambda i: -11 + 3 * sin(t * 2 - i * .12), lambda i: 15 * sin(t - i * .15))
    p.tourner("Tete", x=12, z=-7 * sin(t - .6))
    p.bouger("Corps", z=1 + 1.5 * sin(t * 2), x=3 * sin(t))
    p.bouger("Terre", x=2 * sin(t), z=.8 * sin(t * 2 + .3))
    p.tourner("Terre", z=5 * sin(t), x=2 * sin(t * 2))
    petales(p, 10 + 6 * sin(t * 2))
    p.bouger("Langue", y=-8)


def verlotus_attaque(p, t):
    # Se cabre fleur ouverte, puis s'abat de tout son long et referme les pétales.
    a = cles(t, (0, 0), (.36, 1), (.44, 1), (.55, 0))
    f = cles(t, (.44, 0), (.55, 1), (.72, 1), (1, 0))
    ver(p, lambda i: a * (4 + 5 * i) - f * FRAPPE[i], lambda i: 0)
    p.tourner("Tete", x=-14 * a, y=secousse(t, .57, .74, 6, 14))
    p.bouger("Corps", z=-3 * a + 2 * f)
    p.bouger("Terre", z=cles(t, (.5, 0), (.56, 2), (.66, 0)))
    petales(p, cles(t, (0, 13), (.34, 66), (.53, 72), (.58, 2), (.64, 14), (.7, 3), (.78, 14), (1, 13)))
    p.bouger("Langue", y=cles(t, (0, -8), (.36, -4), (.5, 0), (.56, -8), (1, -8)))


def verlotus_attaque2(p, t):
    # Souffle de pollen : ouvre la fleur et balaie devant lui.
    c = cles(t, (0, 0), (.3, 1), (.38, 0))
    s = cles(t, (.32, 0), (.42, 1), (.82, 1), (1, 0))
    balai = cles(t, (.3, 0), (.42, 34), (.8, -34), (1, 0))
    ver(p, lambda i: c * 5 * i - s * (3 + 5.5 * i), lambda i: 0)
    p.tourner("Anneau3", z=balai * .4)
    p.tourner("Anneau5", z=balai * .4)
    p.tourner("Tete", x=-12 * c + 16 * s, z=balai * .5, y=2.5 * s * trembler(t, 21))
    petales(p, 13 + 8 * c * trembler(t, 9) - 11 * c + 62 * s + 3 * s * trembler(t, 17))
    p.bouger("Langue", y=-8 + 8 * s)
    p.tourner("Langue", x=6 * s * trembler(t, 13))


def verlotus_rage(p, t):
    f = cles(t, (0, 0), (.3, 1), (.86, 1), (1, 0))
    h = cles(t, (0, 0), (.26, -.7), (.44, 1), (.86, 1), (1, 0))
    ver(p, lambda i: 4.5 * i * h, lambda i: f * 8 * i / 6 * sin(t * 4 - i * .12))
    p.tourner("Tete", x=14 * h, z=f * 10 * trembler(t, 5))
    p.bouger("Corps", z=cles(t, (0, 0), (.26, -9), (.44, 6), (.86, 5), (1, 0)))
    p.bouger("Terre", x=f * .8 * trembler(t, 19), z=cles(t, (.3, 0), (.42, 1.5), (.86, 1), (1, 0)))
    petales(p, cles(t, (0, 13), (.26, 0), (.44, 82), (.86, 78), (1, 13)) + 4 * f * trembler(t, 16))
    p.bouger("Langue", y=cles(t, (0, -8), (.3, -8), (.46, 2), (.86, 1), (1, -8)))
    p.tourner("Langue", x=f * 14 * trembler(t, 8), z=f * 12 * trembler(t + .03, 7))


def verlotus_touche(p, t):
    r = recul(t)
    ver(p, lambda i: 3.4 * i * r, lambda i: 2.4 * i * r)
    p.tourner("Tete", z=-12 * r)
    petales(p, 13 + 30 * r)
    p.bouger("Langue", y=-8)


def verlotus_mort(p, t):
    # Se tord, se dresse une dernière fois, puis s'écroule comme un arbre.
    agonie = cles(t, (0, 0), (.08, 1), (.34, .8), (.46, 0))
    chute = min(1, max(0, (t - .42) / .2)) ** 2
    rebond = cles(t, (.62, 0), (.68, 1), (.75, 0))
    ver(p, lambda i: agonie * (4 * i + 7 * i / 6 * sin(t * 6 - i * .15)) + (2 if i < 6 else 0) * rebond
        - chute * (LIT[i] - (3 + i) * rebond), lambda i: agonie * 14 * i / 6 * sin(t * 5 - i * .13) + chute * 3 * i)
    p.tourner("Tete", y=chute * 8)
    p.bouger("Corps", z=5 * agonie + 3 * chute)
    p.bouger("Terre", z=cles(t, (.6, 0), (.64, 2), (.72, 0)))
    petales(p, cles(t, (0, 13), (.1, 78), (.36, 60), (.48, 20), (.62, 24), (.7, 44), (.92, 30)))
    p.bouger("Langue", y=cles(t, (0, -8), (.1, 2), (.45, -4), (.64, 0), (.9, 1)))
    p.tourner("Langue", x=cles(t, (.6, 0), (.8, -9)))


# Angle absolu de chaque anneau quand le ver est couché devant son trou.
LIT = (44, 80, 92, 75, 54, 39, 0)
# ... et quand il mord le sol pendant l'attaque.
FRAPPE = (30, 50, 62, 66, 70, 72, 32)


def verlotus_apparition(p, t):
    # La terre gonfle, le bouton jaillit, puis la fleur s'ouvre en hurlant.
    tremble = cles(t, (.05, 0), (.15, 1), (.42, 1), (.55, 0))
    p.bouger("Terre", z=cles(t, (0, -12), (.3, -3), (.4, 3), (.5, 0)), x=.9 * tremble * trembler(t, 22))
    p.tourner("Terre", y=2 * tremble * trembler(t, 17))
    p.bouger("Corps", z=cles(t, (0, -92), (.3, -84), (.5, 9), (.6, -4), (.7, 0)))
    ver(p, lambda i: cles(t, (.3, 0), (.52, 3 * i), (.62, -3 * i), (.76, 5 * i), (.9, 4.4 * i), (1, 0)),
        lambda i: 12 * i / 6 * sin(t * 3 - i * .1) * cles(t, (.4, 0), (.55, 1), (.75, 0)))
    p.tourner("Tete", x=cles(t, (0, 60), (.4, 60), (.56, 10), (.64, -12), (.78, 12), (.9, 10), (1, 0)), z=8 * trembler(t, 7) * cles(t, (.74, 0), (.8, 1), (.92, 0)))
    petales(p, cles(t, (0, 0), (.62, 0), (.76, 80), (.9, 76), (1, 13)))
    p.bouger("Langue", y=cles(t, (0, -8), (.66, -8), (.78, 2), (.9, 1), (1, -8)))


# -- Shogun mante --------------------------------------------------------------
def etendards(p, t, force=1, n=2):
    p.deux("Hampe_*", x=1.5 * force * sin(t * n), y=-1.5 * force * sin(t * n + .2))
    p.tourner("Drapeau_D", z=9 * force * sin(t * n - .2), x=5 * force * sin(t * n * 2 - .1))
    p.tourner("Drapeau_G", z=-9 * force * sin(t * n - .3), x=5 * force * sin(t * n * 2 - .25))


def sabre(p, c, epaule=0, coude=0, lame=0, ecart=0):
    """Bras armé : positif lève l'épaule, déplie le coude et redresse la lame."""
    cote(p, "Bras_*1", c, x=epaule, z=-ecart)
    cote(p, "Bras_*2", c, x=coude)
    cote(p, "Lame_*", c, x=lame)
    cote(p, "Epaule_*", c, y=max(0, epaule) * .35 + max(0, ecart) * .3)


def sabres(p, *a, **k):
    for c in "DG":
        sabre(p, c, *a, **k)


def shogun_repos(p, t):
    p.bouger("Corps", z=1.1 * sin(t))
    p.tourner("Thorax", x=2 * sin(t - .1))
    p.tourner("Tete", x=-2 * sin(t - .15), z=8 * sin(t + .1))
    p.tourner("Abdomen", x=3 * sin(t - .2))
    sabres(p, 3 * sin(t - .1), 3 * sin(t - .2), 4 * sin(t - .25))
    machoires(p, 6 + 6 * sin(t * 2))
    etendards(p, t)


def shogun_marche(p, t):
    marcher(p, t, 20, 8)
    p.bouger("Corps", z=1.2 * sin(t * 2), x=1.2 * sin(t))
    p.tourner("Corps", y=2.5 * sin(t), z=3 * sin(t + .1))
    p.tourner("Thorax", x=-5 + 2 * sin(t * 2), z=-4 * sin(t))
    p.tourner("Tete", x=4, z=-2 * sin(t))
    p.tourner("Abdomen", x=4 * sin(t * 2 - .2), z=-5 * sin(t))
    sabre(p, "D", 6 + 9 * sin(t), 4, 8)
    sabre(p, "G", 6 - 9 * sin(t), 4, 8)
    etendards(p, t, 1.6)
    p.deux("Hampe_*", x=5)


def shogun_attaque(p, t):
    # Deux coupes croisées, puis il se remet en garde.
    p.bouger("Corps", y=cles(t, (0, 0), (.24, -5), (.36, 7), (.6, 11), (.74, 10), (1, 0)), z=cles(t, (0, 0), (.24, 3), (.36, -2), (.48, 1), (.6, -3), (1, 0)))
    p.tourner("Thorax", x=cles(t, (0, 0), (.24, 14), (.36, -14), (.48, 2), (.6, -20), (.74, -16), (1, 0)),
              z=cles(t, (0, 0), (.24, -20), (.37, 24), (.48, 22), (.61, -26), (.74, -22), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.24, -8), (.6, 12), (1, 0)), z=cles(t, (0, 0), (.24, 14), (.37, -14), (.61, 16), (1, 0)))
    for c, d in (("D", 0), ("G", .24)):
        u = t - d
        sabre(p, c, cles(u, (0, 0), (.24, 78), (.36, -12), (.5, -9), (.74, 0)), cles(u, (0, 0), (.24, 24), (.36, -8), (.74, 0)),
              cles(u, (0, 0), (.24, 46), (.36, 52), (.5, 46), (.74, 0)), cles(u, (0, 0), (.24, 16), (.36, -26), (.5, -22), (.74, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.24, -8), (.6, 8), (1, 0)))
    machoires(p, cles(t, (0, 5), (.24, 26), (.6, 0), (1, 5)))
    etendards(p, t, 1.8, 3)


def shogun_attaque2(p, t):
    # Tourbillon : bondit, tournoie lames tendues et retombe.
    saut = max(0, 1 - ((t - .5) / .2) ** 2)
    prep = cles(t, (0, 0), (.24, 1), (.32, 0)) + cles(t, (.68, 0), (.72, .8), (.84, 0))
    lames = cles(t, (.05, 0), (.26, 1), (.76, 1), (1, 0))
    p.bouger("Corps", z=22 * saut - 6 * prep)
    p.libre = cles(t, (.29, 0), (.35, .85), (.65, .85), (.7, 0))
    p.tourner("Corps", z=360 * 2 * cles(t, (.28, 0), (.72, 1)) - 12 * cles(t, (0, 0), (.24, 1), (.3, 0)), x=4 * saut)
    p.tourner("Thorax", x=-8 * lames, z=-14 * cles(t, (0, 0), (.24, 1), (.4, 0)))
    sabres(p, 30 * lames, 16 * lames, 40 * lames, 48 * lames)
    p.tourner("Tete", x=6 * lames)
    p.tourner("Abdomen", x=-14 * saut)
    p.deux("Drapeau_*", x=-30 * saut, z=-30 * saut)
    machoires(p, 5 + 22 * lames)


def shogun_rage(p, t):
    f = cles(t, (0, 0), (.3, 1), (.86, 1), (1, 0))
    h = cles(t, (0, 0), (.26, -.8), (.42, 1), (.86, 1), (1, 0))
    p.bouger("Corps", z=6 * h, x=f * .7 * trembler(t, 19))
    p.tourner("Thorax", x=15 * h, z=f * 2 * trembler(t, 15))
    p.tourner("Tete", x=13 * h, y=f * 6 * trembler(t, 7))
    p.tourner("Abdomen", x=-10 * h)
    sabres(p, 34 * max(-.1, h) + 3 * f * trembler(t, 13), 10 * h, 52 * max(0, h), 46 * max(0, h))
    machoires(p, cles(t, (0, 5), (.26, 0), (.42, 40), (.86, 36), (1, 5)))
    p.deux("Hampe_*", x=-6 * h, y=-10 * max(0, h))
    p.deux("Drapeau_*", x=-10 * f + 8 * f * trembler(t, 8), z=18 * f * trembler(t, 6))


def shogun_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-3 * r, z=-1 * r)
    p.tourner("Thorax", x=11 * r, z=6 * r)
    p.tourner("Tete", x=12 * r, z=-16 * r)
    p.tourner("Abdomen", x=-9 * r)
    sabres(p, 16 * r, 0, 10 * r, 14 * r)
    machoires(p, 24 * r)
    p.deux("Drapeau_*", x=14 * r, z=14 * r)


def shogun_mort(p, t):
    # Recule, plante ses lames, met un genou à terre et baisse la tête.
    g = cles(t, (.3, 0), (.48, 1))
    fin = cles(t, (.74, 0), (.9, 1))
    p.bouger("Corps", z=cles(t, (0, 0), (.12, 3), (.3, 0)) - 10.5 * g - .5 * fin, y=cles(t, (0, 0), (.14, -8), (.32, -3)))
    p.tourner("Corps", x=4 * g, y=cles(t, (.05, 0), (.18, 8), (.32, 0)))
    p.pied["Patte_D1"] = (2 * g, 5 * g, 0)
    p.pied["Patte_G1"] = (-4 * g, -4 * g, 0)
    for c, s in (("D", 1), ("G", -1)):
        p.pied[f"Patte_{c}2"] = (s * 4 * g, -4 * g, 0)
    p.tourner("Thorax", x=cles(t, (0, 0), (.14, 24), (.34, 8), (.5, -14), (.7, -12)) - 7 * fin, z=cles(t, (0, 0), (.14, 12), (.34, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.14, 26), (.36, 4), (.52, 10), (.66, 8)) - 34 * fin, z=cles(t, (0, 0), (.16, -20), (.36, 0)) + 5 * fin)
    sabres(p, cles(t, (0, 0), (.14, 50), (.36, 62), (.48, 14), (.52, 16)) + 3 * fin, cles(t, (0, 0), (.34, 10), (.48, 0)),
           cles(t, (0, 0), (.14, 30), (.36, 24), (.48, -4)) + 4 * fin, cles(t, (0, 0), (.14, 36), (.36, 6), (.48, 2)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.14, -12), (.5, 4)) + 8 * g)
    machoires(p, cles(t, (0, 5), (.14, 40), (.5, 14), (.72, 26), (.9, 4)))
    vent = cles(t, (0, 1), (.8, .5), (1, 0))
    p.deux("Hampe_*", x=cles(t, (.4, 0), (.5, 7), (.6, 0)), y=-3 * vent * sin(t * 4))
    p.tourner("Drapeau_D", z=8 * vent * sin(t * 6), x=6 * vent * sin(t * 5))
    cote(p, "Hampe_*", "G", y=-26 * cles(t, (.6, 0), (.7, 1)) - 4 * cles(t, (.7, 0), (.75, -1), (.82, 0)))
    p.tourner("Drapeau_G", z=-8 * vent * sin(t * 6), y=cles(t, (.62, 0), (.74, -20), (.84, -26)))


def shogun_apparition(p, t):
    # Tombe du ciel, un genou au sol, se relève lentement et tire ses lames.
    chute = 1 - min(1, t / .24) ** 2
    bas = cles(t, (.22, 0), (.27, 1), (.48, .86), (.68, 0))
    p.bouger("Corps", z=130 * chute - 12 * bas)
    p.libre = cles(t, (.2, .6), (.24, 0))
    if t < .24:
        for nom in p.ins.pattes:
            p.pied[nom] = (0, 0, 130 * chute)
    garde = cles(t, (0, 1), (.62, 1), (.76, 0))
    fier = cles(t, (.66, 0), (.78, 1), (.9, 1), (1, 0))
    p.tourner("Thorax", x=-22 * bas + 10 * fier)
    p.tourner("Tete", x=-26 * bas + cles(t, (.4, 0), (.5, 24), (.68, 0)) + 6 * fier, z=4 * fier * trembler(t, 9))
    sabres(p, 12 * garde * (1 - bas) + 14 * bas + 26 * fier, 6 * bas + 10 * fier, 22 * bas + 44 * fier, -14 * garde + 40 * fier)
    p.tourner("Abdomen", x=10 * bas - 6 * fier - 14 * chute)
    machoires(p, 5 + 34 * fier)
    vent = cles(t, (0, 1), (.24, 1), (.4, .3), (1, .3))
    p.deux("Drapeau_*", x=40 * chute + 8 * vent * sin(t * 7))
    p.tourner("Drapeau_D", z=12 * vent * sin(t * 8))
    p.tourner("Drapeau_G", z=-12 * vent * sin(t * 8 + .1))
    p.deux("Hampe_*", x=cles(t, (.22, 0), (.29, -9), (.4, 4), (.5, 0)))
