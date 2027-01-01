"""Animations de l'arsenal, écrites comme des fonctions du temps (0 -> 1).

Rotations en degrés (X = tangage, Y = roulis, Z = lacet), décalages en blocs.
Roblox n'anime pas l'échelle des os : tout est fait de rotations et de déplacements.
"""
import math
import sys
from pathlib import Path

import base  # noqa: F401
from base import bruit
from animations import Pose, cles, elan, sin

SOUS_SOL = 6            # marge sous le sol pour cacher une pièce

DUREES = {
    "armes": {"Repos": 60},          # + Action, dont la durée suit le geste du personnage
    "murs": {"Construction": 36, "Touche": 12, "Destruction": 40, "Ouvrir": 18, "Fermer": 18},
    "tourelles": {"Repos": 80, "Tir": 30, "Touche": 12, "Construction": 42, "Destruction": 44},
    "pieges": {"Repos": 60, "Declenche": 36, "Construction": 24, "Destruction": 30},
}
TIRS = {"Baliste": 42, "Catapulte": 48, "Tournesol": 48, "MortierChampignon": 36, "CracheGraines": 30, "TotemLucioles": 36,
        "Ruche": 48, "CristalSakura": 45, "Dionee": 30, "MoulinPetales": 40, "LotusSoigneur": 60, "PommeDePin": 32}
GESTES = {"Epee": 18, "Recolte": 24, "Lourd": 30, "Estoc": 18, "Faux": 26, "Dagues": 24, "Parade": 30, "Sort": 32, "TirArc": 34,
          "TirArbalete": 40, "TirFronde": 28, "TirCanon": 26, "Lancer": 24, "Fouet": 26, "Eventail": 26}
# Moment où le coup porte, ou où le projectile part (fraction de l'animation).
IMPACTS = {"Epee": [.44], "Recolte": [.5], "Lourd": [.5], "Estoc": [.42], "Faux": [.48], "Dagues": [.28, .66], "Parade": [.2], "Sort": [.5],
           "TirArc": [.6], "TirArbalete": [.16], "TirFronde": [.58], "TirCanon": [.16], "Lancer": [.46], "Fouet": [.55], "Eventail": [.5],
           "Baliste": [.14], "Catapulte": [.26], "Tournesol": [.4], "MortierChampignon": [.34], "CracheGraines": [.2, .45, .7],
           "TotemLucioles": [.42], "Ruche": [.3], "CristalSakura": [.4], "Dionee": [.42], "MoulinPetales": [.4], "LotusSoigneur": [.45],
           "PommeDePin": [.2, .32, .44, .56, .68, .8],
           "PicsBambou": [.14], "MachoireVerte": [.16], "Ronces": [.3], "TroncBalancier": [.22, .55], "ChampignonRebond": [.16], "FlaqueMiel": [.2]}
BOUCLES = {"Repos"}
SOUPLES = ("Petale", "Feuille", "Cou", "Petit")      # pièces qui gardent leur élan


def hasard(nom, graine=0):
    """Nombre stable entre -1 et 1 propre à chaque os."""
    return bruit(sum(ord(c) * (i + 3) for i, c in enumerate(nom)), len(nom), graine, 77) * 2 - 1


def impulsion(t, debut, duree=.12):
    """Choc : monte d'un coup au moment `debut`, puis retombe."""
    return cles(t, (debut - .03, 0), (debut + .02, 1), (debut + duree, 0))


def commence(m, debut):
    return [o for o in m.os if o.startswith(debut)]


# -- cordes d'arc ----------------------------------------------------------
def corder(p, tire):
    """Plie les branches pour que la corde, de longueur fixe, atteigne le cran tiré."""
    a = p.ins.infos["arc"]
    (pu, pv), (tu, tv) = a["pivot"], a["bout"]
    d, long = tire * a["tir"], tu

    def bout(ang):
        c, s = math.cos(ang), math.sin(ang)
        return pu + c * (tu - pu) - s * (tv - pv), pv + s * (tu - pu) + c * (tv - pv)
    bas, haut = -1.2, 0.0             # branche qui recule : angle négatif dans le plan (côté, avant)
    for _ in range(40):
        mid = (bas + haut) / 2
        u, v = bout(mid)
        if math.hypot(u, v - (tv - d)) > long:
            haut = mid
        else:
            bas = mid
    ang = (bas + haut) / 2 if d > 1e-6 else 0
    u, v = bout(ang)
    corde = math.atan2(tv - d - v, -u) - math.pi
    corde = (corde + math.pi) % math.tau - math.pi
    ga, gc = math.degrees(ang), math.degrees(corde - ang)
    if a["plan"] == "xy":
        p.tourner("Branche_D", z=ga), p.tourner("Corde_D", z=gc)
        p.tourner("Branche_G", z=-ga), p.tourner("Corde_G", z=-gc)
    else:
        p.tourner("Branche_H", x=-ga), p.tourner("Corde_H", x=-gc)
        p.tourner("Branche_B", x=ga), p.tourner("Corde_B", x=gc)
    return d


def projectile(p, os, t, depart, retour, portee=110, recul=0.0, monte=0.0, cache=70):
    """Part tout droit, disparaît sous le sol, puis revient chargé."""
    if t < depart:
        p.bouger(os, y=-recul)
    elif t < depart + .16:
        f = (t - depart) / .16
        p.bouger(os, y=-recul + (portee + recul) * f, z=monte * f - monte * .35 * f * f)
    elif t < retour:
        p.bouger(os, z=-cache)
    else:
        p.bouger(os, z=cles(t, (retour, -cache * .25), (min(1, retour + .14), 0)))


# -- armes -----------------------------------------------------------------
def eclats(p, t, force=1.0, souffle=0.0):
    for n, os in enumerate(commence(p.ins, "Eclat")):
        d = n / 3
        x, y, z = p.ins.os[os][1]
        r = math.hypot(x, y) or 1
        p.bouger(os, x=x / r * souffle, y=y / r * souffle, z=force * 1.2 * sin(t + d))
        p.tourner(os, x=18 * force * sin(t + d), z=26 * force * sin(t + d + .25))


def arme_repos(p, t):
    m = p.ins
    eclats(p, t)
    if "Pompon" in m.os:
        p.tourner("Pompon", x=9 * sin(t), y=6 * sin(t + .3))
    for s, os in ((1, "Ruban_A"), (-1, "Ruban_B")):
        if os in m.os:
            p.tourner(os, x=s * (6 + 7 * sin(t + .2 * s)), z=6 * sin(t * 2))
    if "Coeur" in m.os:
        p.bouger("Coeur", z=.9 * sin(t))
        p.tourner("Coeur", z=360 * t)
    if "arc" in m.infos:
        corder(p, 0)
    if "Lien1" in m.os:                # le fouet retombe en souplesse
        for i in range(1, m.infos["liens"] + 1):
            p.tourner(f"Lien{i}", x=-(26 - i) - 4 * sin(t - i * .09), y=3 * sin(t - i * .07))
    if "Lame1" in m.os:
        for i in range(m.infos["lames"]):
            p.tourner(f"Lame{i + 1}", x=2.2 * sin(t - i * .06))
    if "Barillet" in m.os:
        p.bouger("Barillet", z=.25 * sin(t * 2))
    for n in (1, 2):
        if f"Aile{n}" in m.os:
            p.tourner(f"Aile{n}", y=(1 if n == 1 else -1) * (12 + 24 * sin(t * 6)))
    if "Meche" in m.os:
        p.tourner("Meche", z=12 * sin(t * 2), x=5 * sin(t * 3))
    if "Poche" in m.os:
        fronde(p, .1 + .06 * sin(t))


def fronde(p, k):
    a = -86 * k
    for c in "DG":
        p.tourner(f"Elastique_{c}", x=a)
    r = math.radians(a)
    p.bouger("Poche", y=-11 * math.sin(-r), z=-11 * math.cos(r) + 11)


def tirer_arc(t):
    """Quantité de corde tirée (0 -> 1), partagée avec la main du personnage."""
    return cles(t, (.08, 0), (.44, 1), (.58, 1), (.61, -.0), (1, 0))


def arme_action(p, t, geste):
    m = p.ins
    coup = IMPACTS[geste][0]
    eclats(p, t, 1, cles(t, (0, 0), (coup - .06, -1.5), (coup + .05, 7), (1, 0)))
    if "Pompon" in m.os:
        p.tourner("Pompon", x=cles(t, (0, 0), (coup - .1, -40), (coup + .1, 55), (.85, -15), (1, 0)))
    for s, os in ((1, "Ruban_A"), (-1, "Ruban_B")):
        if os in m.os:
            p.tourner(os, x=s * cles(t, (0, 6), (coup, 60), (.8, -4), (1, 6)))
    if "Coeur" in m.os:
        p.tourner("Coeur", z=720 * cles(t, (0, 0), (1, 1)))
        p.bouger("Coeur", z=cles(t, (0, 0), (coup - .1, 3), (coup, -1), (1, 0)))
    if geste == "TirArc":
        k = tirer_arc(t)
        d = corder(p, k)
        projectile(p, "Fleche", t, .6, .86, 130, d, 0, 0) if t < .77 or t >= .86 else p.bouger("Fleche", y=400)
    if geste == "TirArbalete":
        k = cles(t, (.15, 1), (.18, 0), (.5, 0), (.84, 1), (1, 1))
        d = corder(p, k)
        if t < .16:
            p.bouger("Fleche", y=-d)
        elif t < .84:
            p.bouger("Fleche", y=min(400, (t - .16) * 1400))
        else:
            p.bouger("Fleche", y=-d, z=cles(t, (.84, 8), (.95, 0)))
    if geste == "TirFronde":
        k = cles(t, (0, .1), (.44, 1), (.56, 1), (.6, -1.1), (.72, .35), (.86, -.05), (1, .1))
        fronde(p, k)
        if t >= .58:
            p.bouger("Caillou", y=min(300, (t - .58) * 900) if t < .92 else 0, z=0 if t < .92 else cles(t, (.92, 6), (1, 0)))
    if geste == "TirCanon":
        p.bouger("Canon", y=-4 * impulsion(t, coup, .5))
        p.tourner("Barillet", z=cles(t, (.35, 0), (.8, 360)))
        p.bouger("Barillet", z=2.5 * impulsion(t, coup, .3))
    if "Aile1" in m.os:
        for n, s in ((1, 1), (2, -1)):
            p.tourner(f"Aile{n}", y=s * (12 + 34 * sin(t * 8)))
        p.tourner("Meche", z=720 * t)
    if "Lien1" in m.os:                # l'onde part du manche et claque au bout
        for i in range(1, m.infos["liens"] + 1):
            repos = -(26 - i) - 4 * sin(-i * .09)
            onde = i * .018
            p.tourner(f"Lien{i}", x=cles(t, (0, repos), (.25 + onde, 14), (.42 + onde, -34), (.55 + onde * .3, 3), (.72, -6), (1, repos)),
                      y=cles(t, (0, 3 * sin(-i * .07)), (.4, 6 * (-1) ** i), (.55, 0), (1, 3 * sin(-i * .07))))
    if "Lame1" in m.os:
        n = m.infos["lames"]
        f = cles(t, (0, 0), (.3, 1), (.42, 1), (.52, 0), (1, 0))
        for i in range(n):
            p.tourner(f"Lame{i + 1}", x=(-72 + 18 * i) * f + 5 * impulsion(t, .54, .3) * (i - n / 2) / 2)
            p.bouger(f"Lame{i + 1}", x=(i - n / 2) * .12 * f)


# -- murs ------------------------------------------------------------------
def morceaux(m):
    return commence(m, "Bloc_")


def mur_construction(p, t):
    m = p.ins
    fond = m.haut + 22
    cols = max(int(o.split("_")[1]) for o in morceaux(m))
    for os in morceaux(m):
        _, c, r = os.split("_")
        d = .38 * abs((int(c) - .5) / cols - .5) * 2 + .16 * (int(r) - 1)   # du centre vers les bords, bas puis haut
        p.bouger(os, z=cles(t, (d, -fond), (d + .3, 1.6), (d + .4, -.5), (d + .46, 0)))
        p.tourner(os, z=8 * hasard(os) * cles(t, (d, 1), (d + .4, 0)), y=5 * hasard(os, 1) * cles(t, (d, 1), (d + .4, 0)))
    for os in m.os:
        if os.startswith(("Porte", "Volet", "Lanterne")):
            p.bouger(os, z=cles(t, (.4, -fond), (.8, 1.5), (.9, -.4), (1, 0)))
            if os == "Lanterne":
                p.tourner(os, z=cles(t, (.4, -200), (.95, 0)))


def mur_touche(p, t):
    r = cles(t, (0, 0), (.2, 1), (.5, -.4), (.75, .15), (1, 0))
    for os in morceaux(p.ins):
        k = 1 + .8 * hasard(os)
        haut = int(os[-1])
        p.bouger(os, y=-.9 * r * k * haut)
        p.tourner(os, x=2.4 * r * k, z=2 * r * hasard(os, 2))
    for os in p.ins.os:
        if os.startswith(("Porte", "Volet", "Lanterne")):
            p.bouger(os, y=-1 * r)
            p.tourner(os, x=(9 if os == "Lanterne" else 2) * r)


def chute(p, os, t, debut, fond, lance=6.0):
    """Une pièce se détache, vole un peu et s'enfonce dans le sol."""
    f = max(0, (t - debut) / (1 - debut))
    p.bouger(os, x=8 * hasard(os, 3) * f, y=-lance * f * (1 + hasard(os, 4) * .5), z=fond * .35 * f - fond * 1.4 * f * f)
    p.tourner(os, x=150 * f * (.6 + .4 * hasard(os, 5)), y=90 * f * hasard(os, 6), z=60 * f * hasard(os, 7))


def mur_destruction(p, t):
    m = p.ins
    tremble = cles(t, (0, 0), (.08, 1), (.25, 1), (.35, 0)) * sin(t * 14)
    for os in m.os:
        if os in ("Racine", "Mur"):
            continue
        base_ = os.startswith("Bloc_") and os.endswith("_1")
        d = .22 + .1 * (hasard(os, 8) + 1) + (.12 if base_ else 0)
        p.bouger(os, x=.5 * tremble * hasard(os))
        chute(p, os, t, d, m.haut + 26)


def ouverture(p, k):
    for os, sens in p.ins.infos["battants"].items():
        grand = not os.startswith("Volet")
        p.tourner(os, z=sens * (104 if grand else 118) * k)


def ouvrir(p, t):
    ouverture(p, cles(t, (0, 0), (.12, -.03), (.7, 1.05), (.86, .97), (1, 1)))
    secousse(p, impulsion(t, .7, .2))


def fermer(p, t):
    ouverture(p, cles(t, (0, 1), (.12, 1.03), (.72, -.03), (.86, .015), (1, 0)))
    secousse(p, impulsion(t, .72, .2))


def secousse(p, k):
    for os in morceaux(p.ins):
        p.bouger(os, y=-.25 * k * int(os[-1]))


# -- tourelles -------------------------------------------------------------
def hauteur(m):
    return max(k for _, _, k in m.blocs) + 1


def respirer(p, t, nom):
    """Mouvement de repos : chaque tourelle vit un peu, même sans cible."""
    m = p.ins
    guette = 14 * sin(t)
    if nom in ("Baliste", "Catapulte", "PommeDePin", "CracheGraines"):
        p.tourner("Tourelle", z=guette)
        p.tourner("Canon", x=2.5 * sin(t * 2 + .1))
    if nom == "Baliste":
        corder(p, .9)
        p.bouger("Fleche", y=-.9 * m.infos["arc"]["tir"])
    if nom == "CracheGraines":
        p.bouger("Canon", z=.5 * sin(t * 2))
        for i, os in enumerate(commence(m, "Feuille")):
            p.tourner(os, x=9 * sin(t * 2 - .1 * i), z=6 * sin(t - i * .2))
    if nom == "Tournesol":
        p.tourner("Tourelle", z=10 * sin(t), y=2 * sin(t + .2))
        p.tourner("Canon", x=5 * sin(t * 2), y=5 * sin(t + .1))
        for i, os in enumerate(commence(m, "Petale")):
            petale(p, os, 7 * sin(t * 2 - i * .1), (0, 24))
        for i, os in enumerate(commence(m, "Feuille")):
            p.tourner(os, y=(1 if i == 0 else -1) * (6 + 8 * sin(t * 2)))
    if nom == "MortierChampignon":
        p.bouger("Canon", z=.5 * sin(t * 2))
        p.tourner("Canon", y=3 * sin(t), x=2 * sin(t + .25))
        p.bouger("Projectile", z=.6 * sin(t * 2 + .2))
        for i, os in enumerate(commence(m, "Petit")):
            p.tourner(os, x=5 * sin(t * 2 + i * .3), y=5 * sin(t + i * .3))
    if nom == "TotemLucioles":
        p.bouger("Canon", z=.5 * sin(t * 2))
        for i, os in enumerate(commence(m, "Luciole")):
            p.tourner(os, z=(360 if i % 2 else -360) * t)
            p.bouger(os, z=1.6 * sin(t * 2 + i * .25))
    if nom == "Ruche":
        p.tourner("Canon", x=3 * sin(t), y=4 * sin(t + .2))
        abeilles(p, t, 0)
    if nom == "CristalSakura":
        p.bouger("Canon", z=1.2 * sin(t))
        p.tourner("Canon", z=360 * t)
        orbite(p, t, 0)
    if nom == "Dionee":
        p.tourner("Tourelle", z=16 * sin(t))
        for i in range(1, 5):
            p.tourner(f"Cou{i}", x=3.5 * sin(t * 2 - i * .1), y=2.5 * sin(t - i * .08))
        mordre(p, 12 + 6 * sin(t * 2))
    if nom == "MoulinPetales":
        p.tourner("Tourelle", z=8 * sin(t))
        p.tourner("Helice", y=-360 * t)
    if nom == "LotusSoigneur":
        lotus(p, 5 * sin(t))
        p.bouger("Canon", z=.8 * sin(t))
        p.tourner("Canon", z=20 * sin(t))
    if nom not in ("CristalSakura",):
        eclats(p, t)


def petale(p, os, angle, centre):
    """Incline un pétale de fleur autour de l'axe tangent au coeur."""
    x, _, z = p.ins.os[os][1]
    a = math.atan2(z - centre[1], x - centre[0])
    p.tourner(os, x=angle * math.sin(a), z=-angle * math.cos(a))


def lotus(p, angle):
    """angle > 0 ouvre les pétales, < 0 les referme."""
    for os in commence(p.ins, "Petale"):
        x, y, _ = p.ins.os[os][1]
        a = math.atan2(y, x)
        k = angle * (1 if os[6] == "1" else 1.3)
        p.tourner(os, x=-k * math.sin(a), y=k * math.cos(a))


def mordre(p, angle):
    p.tourner("Machoire_Haut", x=angle)
    p.tourner("Machoire_Bas", x=-angle)


def abeilles(p, t, attaque):
    for n in range(1, 5):
        os = f"Abeille{n}"
        x, y, z = p.ins.os[os][1]
        d = n * .25
        ax, ay = 4 * (sin(t + d) - sin(d)), 4 * (sin(t + d + .25) - sin(d + .25))
        p.bouger(os, x=ax * (1 - attaque) - x * attaque, y=ay * (1 - attaque) + (34 - y + 3 * n) * attaque, z=1.8 * sin(t * 3 + d) - 2 * attaque)
        p.tourner(os, z=30 * sin(t + d), x=-14 * attaque)
        for s, c in ((1, "D"), (-1, "G")):
            p.tourner(f"Aile{n}{c}", y=s * 38 * sin(t * 13))


def orbite(p, t, serre):
    """Les éclats tournent autour du cristal ; `serre` les rapproche."""
    for i, os in enumerate(commence(p.ins, "Eclat")):
        x, y, _ = p.ins.os[os][1]
        a = math.tau * t
        c, s, k = math.cos(a), math.sin(a), 1 - serre
        p.bouger(os, x=(x * c - y * s) * k - x, y=(x * s + y * c) * k - y, z=1.6 * sin(t * 2 + i * .25))
        p.tourner(os, z=360 * t)


def tir(p, t, nom):
    m = p.ins
    c = IMPACTS[nom][0]
    if nom == "Baliste":
        k = cles(t, (.12, .9), (.16, 0), (.42, 0), (.85, .9), (1, .9))
        d = corder(p, k)
        if t < c:
            p.bouger("Fleche", y=-d)
        elif t < .8:
            p.bouger("Fleche", y=min(500, (t - c) * 1300))
        else:
            p.bouger("Fleche", y=-d, z=cles(t, (.8, 10), (.93, 0)))
        p.bouger("Canon", y=-2.5 * impulsion(t, c, .3))
        p.tourner("Canon", x=5 * impulsion(t, c, .35))
    if nom == "Catapulte":
        p.tourner("Canon", x=cles(t, (0, 0), (.14, 8), (.27, -98), (.34, -88), (.4, -92), (.9, 3), (1, 0)))
        if t >= c:
            f = (t - c) / .3
            if f < 1:                  # la pierre quitte le bras et vole vers l'avant (repère du bras)
                p.bouger("Projectile", y=-80 * f + 50 * f * f, z=150 * f)
            else:
                p.bouger("Projectile", z=600 if t < .9 else cles(t, (.9, 14), (1, 0)))
        p.bouger("Tourelle", z=1.4 * impulsion(t, .29, .16))
        p.tourner("Tourelle", x=-5 * impulsion(t, .29, .2))
    if nom == "Tournesol":
        ferme = cles(t, (0, 0), (.3, 48), (.38, 48), (.43, -26), (.75, -18), (1, 0))
        for os in commence(m, "Petale"):
            petale(p, os, ferme, (0, 24))
        p.tourner("Canon", x=cles(t, (0, 0), (.3, 16), (.42, -8), (.75, -5), (1, 0)), y=cles(t, (.4, 0), (.8, 360)))
        p.bouger("Canon", y=cles(t, (0, 0), (.3, -4), (.42, 3), (1, 0)))
        p.tourner("Tourelle", x=cles(t, (0, 0), (.3, 7), (.42, -6), (1, 0)))
        eclats(p, t, 1, cles(t, (0, 0), (.3, -6), (.45, 8), (1, 0)))
    if nom == "MortierChampignon":
        p.bouger("Canon", z=cles(t, (0, 0), (.24, -2), (.35, 2.6), (.5, -1.2), (.65, .5), (1, 0)))
        p.tourner("Canon", x=cles(t, (0, 0), (.24, -6), (.38, 5), (1, 0)))
        if t < c:
            p.bouger("Projectile", z=cles(t, (0, 0), (.24, -1)))
        elif t < .75:
            p.bouger("Projectile", y=45 * (t - c) / .4, z=min(400, 330 * (t - c) / .4))
        else:
            p.bouger("Projectile", z=cles(t, (.75, -7), (.95, 0)))
        for i, os in enumerate(commence(m, "Petit")):
            p.bouger(os, z=2.5 * impulsion(t, c + .05 + i * .05, .2))
    if nom == "CracheGraines":
        for d in IMPACTS[nom]:
            p.bouger("Canon", y=-3 * impulsion(t, d, .18))
            p.tourner("Canon", x=8 * impulsion(t, d, .18))
            for os in commence(m, "Feuille"):
                p.tourner(os, x=-16 * impulsion(t, d + .03, .2))
        avant = [d for d in IMPACTS[nom] if t >= d]
        if avant:
            f = (t - avant[-1]) / .2
            p.bouger("Projectile", y=120 * f if f < 1 else -9 if t < .95 else cles(t, (.95, -9), (1, 0)))
    if nom == "TotemLucioles":
        p.bouger("Canon", z=cles(t, (0, 0), (.34, -1), (.43, 4), (.6, 0), (1, 0)))
        p.tourner("Canon", z=cles(t, (.1, 0), (.75, 360)))
        for i, os in enumerate(commence(m, "Luciole")):
            x, y, _ = m.os[os][1]
            p.tourner(os, z=(720 if i % 2 else -720) * cles(t, (0, 0), (1, 1)))
            p.bouger(os, z=cles(t, (0, 1.6 * sin(i * .25)), (.35, 5), (.45, -3), (1, 1.6 * sin(i * .25))))
        p.tourner("Tourelle", z=2.5 * sin(t * 12) * cles(t, (.15, 0), (.4, 1), (.6, 0)))
    if nom == "Ruche":
        p.tourner("Canon", x=3 * sin(0) + 7 * sin(t * 7) * cles(t, (0, 0), (.15, 1), (.4, 0)), y=4 * sin(.2))
        abeilles(p, t, cles(t, (.12, 0), (.42, 1), (.6, 1), (.95, 0)))
    if nom == "CristalSakura":
        p.bouger("Canon", z=cles(t, (0, 0), (.32, 5), (.42, -1), (1, 0)))
        p.tourner("Canon", z=450 * cles(t, (0, 0), (1, 1)))
        orbite(p, 2 * cles(t, (0, 0), (1, 1)), cles(t, (0, 0), (.34, .5), (.43, -.7), (1, 0)))
    if nom == "Dionee":
        av = cles(t, (0, 0), (.26, -1), (.42, 1.25), (.56, 1.1), (1, 0))
        p.tourner("Cou1", x=-16 * av), p.tourner("Cou2", x=-18 * av), p.tourner("Cou3", x=-12 * av)
        p.tourner("Cou4", x=8 * av), p.tourner("Canon", x=22 * av)
        mordre(p, cles(t, (0, 12), (.26, 40), (.38, 48), (.43, 0), (.5, 7), (.57, 0), (.7, 0), (1, 12)))
        p.tourner("Canon", y=10 * sin(t * 7) * cles(t, (.43, 0), (.5, 1), (.7, 0)))
    if nom == "MoulinPetales":
        p.tourner("Helice", y=-1440 * cles(t, (0, 0), (1, 1)))
        p.bouger("Helice", y=2 * impulsion(t, c, .3))
        p.tourner("Canon", x=-6 * impulsion(t, c, .4))
        for i, os in enumerate(commence(m, "Eclat")):
            d = c + i * .07
            f = max(0, (t - d) / .22)
            p.bouger(os, y=110 * f if f < 1 else 0, z=0 if f < 1 else cles(t, (d + .22, -50), (d + .24, -20), (min(1, d + .4), 0)))
            p.tourner(os, y=1080 * t)
    if nom == "LotusSoigneur":
        lotus(p, cles(t, (0, 0), (.32, -46), (.46, 22), (.7, 14), (1, 0)))
        p.bouger("Canon", z=cles(t, (0, 0), (.32, -1), (.5, 9), (.75, 7), (1, 0)))
        p.tourner("Canon", z=cles(t, (.3, 0), (.95, 360)))
        for i, os in enumerate(commence(m, "Eclat")):
            p.bouger(os, z=cles(t, (0, 0), (.32, -8), (.6, 14), (1, 0)))
            p.tourner(os, z=cles(t, (.2, 0), (.9, 360)))
        p.tourner("Tourelle", z=cles(t, (0, 0), (.32, -14), (.5, 16), (1, 0)))
    if nom == "PommeDePin":
        p.tourner("Rotor", y=360 * cles(t, (0, 0), (1, 3)))
        for d in IMPACTS[nom]:
            p.bouger("Canon", y=-1.6 * impulsion(t, d, .08))
        p.tourner("Canon", x=cles(t, (0, 0), (.2, 3), (.8, 4), (1, 0)))
        p.tourner("Tourelle", z=1.6 * sin(t * 9) * cles(t, (.1, 0), (.2, 1), (.8, 1), (.95, 0)))


# Recul : (canon en arrière, pied en arrière, nez qui se lève, enfoncement), en blocs et en degrés
RECULS = {"Baliste": (6, 2, 6, .3), "Catapulte": (0, -2.4, -4, .8), "Tournesol": (5, 1.6, 7, 0), "MortierChampignon": (0, 1.4, 4, 3.6),
          "CracheGraines": (5, 1.5, 6, .3), "TotemLucioles": (0, 0, 0, 2.6), "CristalSakura": (3, 1.2, 4, 1), "MoulinPetales": (4, 1.6, 7, .4),
          "PommeDePin": (3.4, .8, 2.4, .2), "Ruche": (0, 1.2, 4, 1)}


def reculer(p, t, nom):
    """Chaque coup repousse la tourelle d'un bloc : le canon d'abord, puis le pied, et tout revient en dépassant un peu."""
    if nom not in RECULS:
        return
    canon, pied, nez, bas = RECULS[nom]
    coups = IMPACTS[nom]
    large = min(.34, 1 - coups[-1], *(b - a for a, b in zip(coups, coups[1:]))) if len(coups) > 1 else min(.42, 1 - coups[0])
    for c in coups:
        def choc(retard):
            d = c + retard * large
            return cles(t, (d - .015, 0), (d + .1 * large, 1), (d + .5 * large, -.16), (d + .72 * large, .05), (min(1, d + .85 * large), 0))
        k, s = choc(0), choc(.07)
        p.bouger("Canon", y=-canon * k, z=-bas * .5 * k)
        p.tourner("Canon", x=nez * k)
        p.bouger("Tourelle", y=-pied * s, z=-bas * .5 * s)
        p.tourner("Tourelle", x=nez * .5 * s)
        p.bouger("Socle", y=-pied * .35 * s)
        p.tourner("Socle", x=nez * .2 * s)


def tourelle_touche(p, t, nom):
    r = cles(t, (0, 0), (.22, 1), (.5, -.35), (.75, .12), (1, 0))
    p.tourner("Tourelle", x=9 * r, y=4 * r)
    p.tourner("Canon", x=10 * r)
    p.bouger("Socle", y=-1.2 * r)
    base_repos(p, nom)


def base_repos(p, nom):
    """Garde la même tenue que le début du repos (corde tendue, gueule entrouverte...)."""
    respirer(p, 0, nom)


def tourelle_construction(p, t, nom):
    m = p.ins
    h = hauteur(m) + SOUS_SOL
    p.bouger("Socle", z=cles(t, (0, -h), (.3, -h * .55), (.42, 1.2), (.5, 0)))
    p.tourner("Socle", z=cles(t, (0, -120), (.46, 0)))
    p.bouger("Tourelle", z=cles(t, (.28, -h * .5), (.62, 2.4), (.72, -.6), (.8, 0)))
    p.tourner("Tourelle", z=cles(t, (.28, 160), (.72, 0)))
    p.tourner("Canon", x=cles(t, (.45, -38), (.74, 12), (.86, -4), (1, 0)))
    base_repos(p, nom)


def tourelle_destruction(p, t, nom):
    m = p.ins
    h = hauteur(m) + SOUS_SOL + 6
    s = sin(t * 13) * cles(t, (0, 0), (.06, 1), (.26, 1), (.36, 0))
    p.tourner("Socle", y=3 * s)
    p.tourner("Canon", x=cles(t, (.15, 0), (.45, -46), (.55, -38), (.65, -44)))
    p.tourner("Tourelle", x=cles(t, (.26, 0), (.6, -58), (.7, -50), (.78, -56)), z=cles(t, (.2, 0), (.7, 35)))
    p.bouger("Tourelle", z=cles(t, (.26, 0), (.6, -4)))
    p.bouger("Socle", z=cles(t, (.62, 0), (1, -h - 14)))
    base_repos(p, nom)


# -- pièges ----------------------------------------------------------------
def piege_repos(p, t, nom):
    m = p.ins
    if nom == "PicsBambou":            # rentrés, prêts à sortir
        for i in (1, 2, 3):
            p.bouger(f"Rang{i}", z=-m.infos["sortie"] + .35 * sin(t * 2 + i * .3))
    if nom == "MachoireVerte":
        k = 4 * sin(t)
        p.tourner("Feuille_D", y=k), p.tourner("Feuille_G", y=-k)
    if nom == "Ronces":
        for i in range(1, 5):
            p.tourner(f"Tige{i}", x=4 * sin(t + i * .25), y=4 * sin(t + i * .25 + .25), z=5 * sin(t + i * .1))
    if nom == "TroncBalancier":
        p.tourner("Balancier", x=5 * sin(t))
    if nom == "ChampignonRebond":
        p.bouger("Chapeau", z=.5 * sin(t * 2))
        for i in (1, 2, 3):
            p.bouger(f"Spore{i}", z=3 + 2.5 * sin(t + i / 3), x=1.5 * sin(t + i / 3 + .25))
    if nom == "FlaqueMiel":
        for i in range(1, 6):          # une bulle gonfle puis éclate
            f = (t + i * .2) % 1
            p.bouger(f"Bulle{i}", z=cles(f, (0, -3.6), (.7, .4), (.85, .9), (.9, -3.6), (1, -3.6)))


def piege_declenche(p, t, nom):
    m = p.ins
    if nom == "PicsBambou":
        for i in (1, 2, 3):
            d = (i - 1) * .04
            z0 = -m.infos["sortie"] + .35 * sin(i * .3)
            p.bouger(f"Rang{i}", z=cles(t, (.04 + d, z0), (.13 + d, 1.5), (.18 + d, -.4), (.24 + d, 0), (.6, 0), (.92, z0)))
    if nom == "MachoireVerte":
        k = cles(t, (0, 0), (.06, 9), (.16, -72), (.22, -66), (.28, -70), (.7, -70), (1, 0))
        s = 3 * sin(t * 10) * cles(t, (.2, 0), (.3, 1), (.6, 0))
        p.tourner("Feuille_D", y=k + s), p.tourner("Feuille_G", y=-k + s)
    if nom == "Ronces":
        k = cles(t, (0, 0), (.14, -.4), (.3, 1), (.6, .8), (1, 0))
        for i in range(1, 5):
            x, y, _ = m.os[f"Tige{i}"][1]
            r = math.hypot(x, y)
            p.tourner(f"Tige{i}", x=4 * sin(i * .25) + 24 * k * y / r, y=4 * sin(i * .25 + .25) - 24 * k * x / r,
                      z=5 * sin(i * .1) + 30 * k + 5 * sin(t * 6 + i * .3) * cles(t, (.25, 0), (.4, 1), (.8, 0)))
    if nom == "TroncBalancier":
        p.tourner("Balancier", x=cles(t, (0, 0), (.1, -48), (.3, 82), (.56, -62), (.76, 32), (.9, -10), (1, 0)))
    if nom == "ChampignonRebond":
        p.bouger("Chapeau", z=cles(t, (0, 0), (.1, -1.6), (.18, 3.6), (.34, -1.3), (.5, 1), (.68, -.3), (1, 0)))
        for i in (1, 2, 3):
            x, y, _ = m.os[f"Spore{i}"][1]
            z0, x0 = 3 + 2.5 * sin(i / 3), 1.5 * sin(i / 3 + .25)
            k = cles(t, (.14, 0), (.34, 1), (1, 0))
            p.bouger(f"Spore{i}", x=x0 + x * .6 * k, y=y * .6 * k, z=z0 + 12 * k)
    if nom == "FlaqueMiel":
        for i in range(1, 6):
            f = i * .2 % 1
            z0 = cles(f, (0, -3.6), (.7, .4), (.85, .9), (.9, -3.6), (1, -3.6))
            p.bouger(f"Bulle{i}", z=cles(t, (0, z0), (.1, -3), (.22 + i * .04, 3.4), (.5 + i * .04, .6), (1, z0)))


def piege_construction(p, t, nom):
    h = hauteur(p.ins) + SOUS_SOL
    p.bouger("Socle", z=cles(t, (0, -h), (.5, 1.4), (.68, -.5), (.82, 0)))
    p.tourner("Socle", z=cles(t, (0, -90), (.7, 0)))
    piege_repos(p, 0, nom)


def piege_destruction(p, t, nom):
    h = hauteur(p.ins) + SOUS_SOL
    s = sin(t * 9) * cles(t, (0, 0), (.1, 1), (.35, 1), (.5, 0))
    p.tourner("Socle", y=4 * s, x=cles(t, (.35, 0), (1, 14)), z=cles(t, (.35, 0), (1, 40)))
    p.bouger("Socle", z=cles(t, (.3, 0), (.45, 1.5), (1, -h - 8)))
    piege_repos(p, 0, nom)


# -- table -----------------------------------------------------------------
def animations_de(nom, fiche, modele):
    """{animation: (images, fonction)} pour un objet du catalogue."""
    fam = fiche["famille"]
    d = dict(DUREES[fam])
    if fam == "armes":
        g = fiche["geste"]
        return {"Repos": (d["Repos"], arme_repos), "Action": (GESTES[g], lambda p, t: arme_action(p, t, g))}
    if fam == "murs":
        a = {"Construction": mur_construction, "Touche": mur_touche, "Destruction": mur_destruction}
        if "battants" in modele.infos:
            a.update(Ouvrir=ouvrir, Fermer=fermer)
        return {k: (d[k], f) for k, f in a.items()}
    if fam == "tourelles":
        d["Tir"] = TIRS[nom]
        if nom == "CristalSakura":
            d["Repos"] = 160
        a = {"Repos": respirer, "Tir": lambda p, t, n: (tir(p, t, n), reculer(p, t, n)), "Touche": tourelle_touche,
             "Construction": tourelle_construction, "Destruction": tourelle_destruction}
    else:
        a = {"Repos": piege_repos, "Declenche": piege_declenche, "Construction": piege_construction, "Destruction": piege_destruction}
    res = {}
    for k, f in a.items():
        def jouer(p, t, f=f):
            f(p, t, nom)
        jouer.souple = k if fam == "tourelles" and k in ("Repos", "Tir", "Touche") else None
        res[k] = (d[k], jouer)
    return res


def echantillonner(modele, images, fonction):
    """Une pose par image. Les signes des quaternions restent continus."""
    res, avant = [], {}
    for i in range(images + 1):
        p = Pose(modele)
        fonction(p, i / images)
        pose = p.resoudre()
        for os, (l, q) in pose.items():
            if os in avant and avant[os].dot(q) < 0:
                q.negate()
            avant[os] = q
        res.append((i + 1, pose))
    # pétales, feuilles et longs cous suivent avec un temps de retard
    souple = getattr(fonction, "souple", None)
    return elan(modele, res, lambda os: os.startswith(SOUPLES), souple == "Repos") if souple else res
