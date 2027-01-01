"""Réactions aux coups et morts selon l'arme, les mêmes pour toutes les espèces.

Chaque insecte a ses propres os : on cherche sa tête, son arrière, ses pattes et ses ailes.
Les morceaux qui se détachent volent en vraie chute libre et se posent sur le sol, calculé bloc par bloc.
Le sol est à z = 0 : le jeu descend les insectes volants jusque-là pendant leur chute.
Avant vers +Y. Le déplacement dans le sens du coup est ajouté par le jeu, qui connaît sa direction.
"""
import math
import zlib

import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector

from animations import TAU, Pose, cles, recul, sin

IPS = 30
# images par animation
TOUCHES = {"ToucheDos": 12, "ToucheDroite": 12, "ToucheGauche": 12}
MORTS = {"MortCoupe": 45, "MortEcrase": 39, "MortPerce": 42, "MortPerceDos": 42, "MortExplose": 42,
         "MortGel": 45, "MortFeu": 51, "MortPoison": 51, "MortVent": 48}
LEGERS = ("Patte", "Aile", "Antenne", "Moustache", "Palpe")     # ne portent pas le corps quand il est au sol


def rot(x=0, y=0, z=0):
    return Euler([math.radians(a) for a in (x, y, z)], "XYZ").to_matrix()


def hasard(nom, k=0):
    """Nombre stable entre -1 et 1 propre à chaque os."""
    return zlib.crc32(f"{nom}{k}".encode()) % 2001 / 1000 - 1


class Corps(Pose):
    """Une pose dont certains os peuvent quitter le corps : `libres[os]` est leur place dans le monde."""

    def __init__(self, ins):
        super().__init__(ins)
        self.libres = {}

    def resoudre(self):
        res = super().resoudre()
        if not self.libres:
            return res
        monde = {}
        for os, (parent, tete) in self.ins.os.items():
            t = Vector(tete)
            if os in self.libres:
                m = (monde[parent].inverted() if parent else Matrix()) @ self.libres[os]
                res[os] = (m @ t - t, m.to_quaternion())
                monde[os] = self.libres[os]
                continue
            l, q = res[os]
            if os.endswith("_Bas") and os[:-3] + "Haut" in self.libres:
                l, q = Vector(), Quaternion()
                res[os] = (l, q)
            m = Matrix.Translation(t + l) @ q.to_matrix().to_4x4() @ Matrix.Translation(-t)
            monde[os] = monde[parent] @ m if parent else m
        return res


# -- ce que chaque espèce a comme morceaux ---------------------------------
def famille(ins, os):
    """Un os et tous ceux qu'il porte."""
    res = {os}
    for o, (parent, _) in ins.os.items():
        if parent in res:
            res.add(o)
    return res


def points(ins, os, tout=True, sans=()):
    """Les coins des blocs d'un morceau : [n, 3], dans le repère du modèle. `sans` : les morceaux qui n'y sont plus."""
    _formes = ins.__dict__.setdefault("formes", {})
    cle = (os, tout, sans)
    if cle not in _formes:
        membres = famille(ins, os)
        if not tout:
            membres = {o for o in membres if not o.startswith(LEGERS)}
        for o in sans:
            membres = membres - famille(ins, o)
        b = np.array([xyz for xyz, (o, _) in ins.blocs.items() if o in membres], float)
        if len(b) == 0:
            b = np.array([ins.os[os][1]], float)
        coins = np.array([[x, y, z] for x in (0, 1) for y in (0, 1) for z in (0, 1)], float)
        p = (b[:, None] + coins).reshape(-1, 3)
        _formes[cle] = np.unique(p, axis=0)
    return _formes[cle]


def plus_bas(pts, centre, r):
    """Hauteur du point le plus bas d'un morceau tourné autour de `centre`, par rapport à ce centre."""
    return float(((pts - np.array(centre)) @ np.array(r)[2]).min())


def premier(ins, *noms):
    return next((n for n in noms if n in ins.os), None)


def devant(ins):
    return premier(ins, "Thorax", "Cou", "Avant2", "Avant1", "Avant", "Tete", "Queue3")


def arriere(ins):
    return premier(ins, "Abdomen", "Arriere2", "Arriere1", "Queue1", "Elytre_D", "Boule")


def membres(ins):
    """Ce qui peut se détacher du corps : pattes, ailes, tête, abdomen..."""
    return [o for o, (parent, _) in ins.os.items() if parent == "Corps"]


def allonger(p, h, x=0, y=0, z=0, sans=()):
    """Tourne le corps et le place pour que son point le plus bas soit à `h` blocs du sol."""
    ins = p.ins
    t = ins.os["Corps"][1]
    r = rot(x, y, z)
    p.tourner("Corps", x, y, z)
    p.bouger("Corps", z=h - plus_bas(points(ins, "Corps", False, sans), t, r) - t[2])


def couche(ins, sans=()):
    """Le roulis où il est le mieux posé par terre : sur le dos s'il est plat, sur le flanc s'il est haut."""
    pts = points(ins, "Corps", False, sans)
    c = pts.mean(0)
    return min(range(90, 271, 10), key=lambda a: -plus_bas(pts, c, rot(y=a)) + .004 * abs(a - 180))


def garde(ins):
    """À quelle hauteur il porte son ventre quand il est debout."""
    return float(points(ins, "Corps", False)[:, 2].min())


def voler(p, os, t, duree, depart, vitesse, tours, appui=(0, 0, 0)):
    """Le morceau `os` part à `depart` secondes avec `vitesse` (blocs/s), tourne de `tours` (degrés) et se pose en `appui`."""
    ins = p.ins
    pts = points(ins, os)
    c = Vector(pts.mean(0))
    s = t * duree - depart
    if s <= 0:
        return
    g = 62 / ins.taille
    v = Vector(vitesse)
    bas = -plus_bas(pts, c, rot(*appui))
    # quand touche-t-il le sol ?
    chute = (v.z + math.sqrt(max(0, v.z * v.z + 2 * g * max(0, c.z - bas)))) / g
    k = min(1, s / max(.05, chute))
    r = rot(*[a + (tr - a) * k for a, tr in zip((0, 0, 0), [b + 360 * n for b, n in zip(appui, tours)])])
    if s < chute:
        z = c.z + v.z * s - g * s * s / 2
        sol = s
    else:
        # un petit rebond, puis il glisse et s'arrête
        u, vz = s - chute, (g * chute - v.z) * .28
        z = bas + max(0, vz * u - g * u * u / 2)
        sol = chute + .25 * (1 - math.exp(-u * 7)) * .6
    z = max(z, -plus_bas(pts, c, r))
    p.libres[os] = Matrix.Translation(Vector((c.x + v.x * sol, c.y + v.y * sol, z))) @ r.to_4x4() @ Matrix.Translation(-c)


def elan(ins):
    """Un stud par seconde, en blocs : plus l'insecte est gros, plus ses morceaux doivent aller loin pour qu'on les voie."""
    return max(1, min(2, float(np.ptp(points(ins, "Corps", False)[:, 1])) * ins.taille / 5)) / ins.taille


def ecarter(p, k, leve=0):
    """Pattes écartées, à plat : 1 = écrasé."""
    for nom, (_, _, pied) in p.ins.pattes.items():
        x, y, z = pied
        p.pied[nom] = (x * .55 * k, y * .25 * k, leve * k)


def ailes(p, y, z=0):
    for o in p.ins.os:
        if o.startswith(("Aile_", "Elytre_")) and p.ins.os[o][0] in ("Corps", "Abdomen"):
            s = -1 if "_D" in o else 1
            p.tourner(o, y=s * y, z=-s * z)


def mou(p, x, z=0):
    """La tête et l'arrière pendent."""
    for o in ("Tete", "Avant1", "Cou"):
        if o in p.ins.os:
            p.tourner(o, x=x, z=z)
            break
    a = premier(p.ins, "Abdomen", "Arriere1", "Queue1")
    if a:
        p.tourner(a, x=-x * .6, z=-z * .5)
    if "Antenne_D1" in p.ins.os:
        p.deux("Antenne_*1", x=x * 1.4)


# -- touché, selon le côté -------------------------------------------------
def touche_dos(p, t):
    """Frappé par derrière : poussé en avant, l'arrière se soulève, la tête part en arrière."""
    r = recul(t)
    p.bouger("Corps", y=3.2 * r, z=.6 * r)
    p.tourner("Corps", x=-12 * r)
    mou(p, 20 * r, 5 * r)
    ailes(p, 10 * abs(r))


def touche_cote(p, t, s):
    """Frappé sur son flanc droit (s = 1) ou gauche : il se plie autour du coup."""
    r = recul(t)
    p.bouger("Corps", x=-3 * s * r, z=.5 * r)
    p.tourner("Corps", y=-12 * s * r, z=7 * s * r)
    mou(p, 5 * r, -24 * s * r)
    ailes(p, 8 * abs(r))


# -- les morts -------------------------------------------------------------
def mort_coupe(p, t, d):
    """Tranché : la tête et l'arrière se séparent, le corps s'affaisse sur le côté."""
    ins = p.ins
    b = elan(ins)
    f, a = devant(ins), arriere(ins)
    parties = tuple(o for o in (f, a) if o)
    h1 = float(points(ins, "Corps", False, parties)[:, 2].min())
    allonger(p, cles(t, (0, h1), (.1, h1 + 1.5), (.3, 0), (.38, 1), (.46, 0)), x=cles(t, (0, 0), (.1, 8), (.3, 0)),
             y=cles(t, (.06, 0), (.34, 17), (.46, 12)), z=cles(t, (0, 0), (.4, -14)), sans=parties)
    p.libre = cles(t, (.05, 0), (.25, 1))
    p.repli = cles(t, (.1, 0), (.45, .8), (.9, 1))
    ailes(p, cles(t, (0, 0), (.15, 35), (.5, 12)))
    if f:
        # une tête roule ; un long morceau se couche sur le flanc
        t3 = np.ptp(points(ins, f), axis=0)
        appui = (12, 84, 40) if t3[1] > 1.3 * max(t3[0], t3[2]) else (70, 0, 40)
        voler(p, f, t, 1.5, .05, (5 * b, 9 * b, 13 / ins.taille), (0, 0, 1), appui)
    if a and a != f:
        voler(p, a, t, 1.5, .1, (-5 * b, -11 * b, 8 / ins.taille), (0, 0, 0), (0, -75, -25))


def mort_ecrase(p, t, d):
    """Écrasé par une masse ou un rocher : plaqué au sol d'un coup, pattes à plat, puis un petit rebond."""
    ins = p.ins
    h0 = garde(ins)
    haut = float(np.ptp(points(ins, "Corps", False)[:, 2]))
    fond = -.3 * haut
    allonger(p, cles(t, (0, h0), (.07, fond), (.17, fond), (.3, 3.5), (.43, fond * .8), (1, fond)),
             x=cles(t, (0, 0), (.07, -5), (.3, 7), (.43, 0)), y=cles(t, (.17, 0), (.3, -8), (.43, 3), (.55, 0)))
    ecarter(p, cles(t, (0, 0), (.07, 1), (.17, 1), (.3, .6), (.43, 1.1)), -.4 * fond * (t > .05))
    p.libre = cles(t, (.17, 0), (.3, .35), (.43, 0))
    o = cles(t, (.05, 0), (.1, 50), (.25, 20), (.45, 42), (.8, 34))
    ailes(p, o * .7, o * .6)
    mou(p, cles(t, (0, 0), (.07, -24), (.3, 16), (.43, -26)), cles(t, (.3, 0), (.5, 12)))


def _perce(p, t, s):
    """Transpercé : soulevé, il bascule cul par-dessus tête et finit sur le dos."""
    ins = p.ins
    b = 1 / ins.taille
    h0 = garde(ins)
    allonger(p, cles(t, (0, h0), (.06, h0 + .6 * b), (.24, h0 + 2.6 * b), (.46, 0), (.56, .7 * b), (.66, 0)),
             x=s * cles(t, (0, 0), (.06, 24), (.46, 172), (.56, 187), (.66, 180)), y=(couche(ins) - 180) * cles(t, (.3, 0), (.66, 1)), z=s * cles(t, (.1, 0), (.6, 24)))
    p.libre = cles(t, (.02, 0), (.12, 1))
    sursaut = cles(t, (.68, 0), (.73, 1), (.79, 0)) + .6 * cles(t, (.84, 0), (.88, 1), (.94, 0))
    p.repli = cles(t, (.1, 0), (.4, .25), (.62, .9), (1, 1)) - .35 * sursaut
    mou(p, s * cles(t, (0, 0), (.1, -28), (.46, 24), (.7, -12)) + 9 * sursaut)
    ailes(p, cles(t, (0, 0), (.15, 30), (.6, 8)))


def mort_perce(p, t, d):
    _perce(p, t, 1)


def mort_perce_dos(p, t, d):
    _perce(p, t, -1)


def mort_explose(p, t, d):
    """Soufflé : tête, pattes, ailes et abdomen partent chacun de leur côté."""
    ins = p.ins
    b = 1 / ins.taille
    parts = tuple(membres(ins))
    h0 = float(points(ins, "Corps", False, parts)[:, 2].min())
    allonger(p, cles(t, (0, h0), (.3, h0 + 3.4 * b), (.56, 0), (.64, .5 * b), (.72, 0)), x=cles(t, (0, 0), (.56, 195), (.72, 180)),
             y=cles(t, (0, 0), (.56, 40), (.72, couche(ins, parts) - 180)), z=cles(t, (0, 0), (.6, 70)), sans=parts)
    centre = Vector(points(ins, "Corps", False).mean(0))
    e = elan(ins)
    for o in membres(ins):
        c = Vector(points(ins, o).mean(0)) - centre
        c.z = 0
        u = c.normalized() if c.length > .5 else Vector((hasard(o), hasard(o, 1), 0)).normalized()
        f = 6.5 + 2.5 * hasard(o, 2)
        voler(p, o, t, d, 0, (u.x * f * e, u.y * f * e, (13 + 4 * hasard(o, 3)) * b),
              (round(hasard(o, 4)), 0, round(1.4 * hasard(o, 5))), (90 * round(hasard(o, 6)), 90 * (o.startswith("Patte")), 180 * hasard(o, 7)))


def mort_gel(p, t, d):
    """Gelé : raide comme une statue, il tremble, bascule d'un bloc et se brise en touchant le sol."""
    ins = p.ins
    b = 1 / ins.taille
    h0 = garde(ins)
    froid = cles(t, (0, 0), (.06, 1), (.22, 1), (.3, 0))
    chute = max(0, min(1, (t - .2) / .28)) ** 2
    rebond = cles(t, (.48, 0), (.54, 1), (.62, 0))
    allonger(p, h0 * (1 - chute) + .5 * b * rebond, y=90 * chute, x=1.5 * froid * sin(t * 21), z=1.5 * froid * sin(t * 17))
    p.libre = 1
    if t > .47:
        # les morceaux partent de la pose couchée
        corps = Matrix.Translation(Vector(ins.os["Corps"][1]) + Vector(p.loc["Corps"])) @ rot(y=90).to_4x4() @ Matrix.Translation(-Vector(ins.os["Corps"][1]))
        for o in membres(ins):
            if hasard(o, 9) < -.35:
                continue
            pts = points(ins, o)
            c = corps @ Vector(pts.mean(0))
            s = (t - .47) * d
            u = Vector((hasard(o), hasard(o, 1), 0))
            f = min(s, .34)
            r = rot(90 * hasard(o, 2) * f / .34, 90, 60 * hasard(o, 3) * f / .34)
            z = c.z + (7 + 3 * hasard(o, 4)) * b * s - 31 * b * s * s
            z = max(z, -plus_bas(pts, pts.mean(0), r))
            place = Vector((c.x + u.x * 5 * b * f, c.y + u.y * 5 * b * f, z))
            p.libres[o] = Matrix.Translation(place) @ r.to_4x4() @ Matrix.Translation(-Vector(pts.mean(0)))


def mort_feu(p, t, d):
    """Brûlé : il se tord, tourne sur lui-même, puis ses pattes se replient sous lui."""
    ins = p.ins
    h0 = garde(ins)
    f = cles(t, (0, 0), (.08, 1), (.5, .8), (.68, 0))
    allonger(p, cles(t, (0, h0), (.1, h0 + 3), (.5, h0 + 1), (.68, 0), (.74, .8), (.8, 0)) + 1.2 * abs(sin(t * 7)) * f,
             x=10 * f * sin(t * 6), y=14 * f * sin(t * 4.5 + .2) + cles(t, (.5, 0), (.72, -14)), z=32 * f * sin(t * 2.6) + cles(t, (0, 0), (.7, 35)))
    for i, nom in enumerate(ins.pattes):
        p.pied[nom] = (0, 2.5 * f * sin(t * 8 + i * .31), max(0, 4 * f * sin(t * 8 + i * .31 + .25)))
    p.libre = cles(t, (.45, 0), (.62, 1))
    p.repli = cles(t, (.5, 0), (.76, 1))
    mou(p, 22 * f * sin(t * 7 + .3) + cles(t, (.5, 0), (.75, -24)), 20 * f * sin(t * 5))
    ailes(p, 26 * f * abs(sin(t * 9)))


def mort_poison(p, t, d):
    """Empoisonné : il titube, ses pattes glissent, il s'affale et fond dans la terre."""
    ins = p.ins
    h0 = garde(ins)
    haut = float(np.ptp(points(ins, "Corps", False)[:, 2]))
    f = cles(t, (0, 0), (.15, 1), (.45, 1), (.6, 0))
    allonger(p, cles(t, (0, h0), (.2, h0 * .8), (.52, 0), (.62, 0), (1, -1.05 * haut)), x=cles(t, (0, 0), (.3, 5), (.55, -3)),
             y=13 * f * sin(t * 2.6), z=16 * f * sin(t * 1.7 + .1))
    ecarter(p, cles(t, (.1, 0), (.55, 1)))
    p.libre = cles(t, (.6, 0), (.8, 1))
    mou(p, cles(t, (0, 0), (.3, -12), (.55, -30)) + 8 * f * sin(t * 2.6 + .25), 20 * f * sin(t * 2.6))
    ailes(p, cles(t, (.2, 0), (.6, 18)))


def mort_vent(p, t, d):
    """Soufflé : emporté en toupie, il retombe sur le dos."""
    ins = p.ins
    b = 1 / ins.taille
    h0 = garde(ins)
    monte = cles(t, (0, 0), (.38, 1)) if t < .38 else 1 - ((t - .38) / .32) ** 2 if t < .7 else 0
    allonger(p, h0 * (1 - min(1, t / .5)) + 6.5 * b * max(0, monte) + .6 * b * cles(t, (.7, 0), (.77, 1), (.84, 0)),
             x=cles(t, (0, 0), (.3, 24), (.7, 0)), y=cles(t, (.05, 0), (.7, 360 + couche(ins))), z=720 * (1 - (1 - min(1, t / .84)) ** 1.8))
    p.libre = cles(t, (0, 0), (.08, 1))
    p.repli = cles(t, (.5, 0), (.75, .9), (1, 1))
    mou(p, cles(t, (0, 0), (.15, 22), (.6, 14), (.8, -14)))
    ailes(p, cles(t, (0, 0), (.12, 42), (.6, 34), (.8, 8)), cles(t, (0, 0), (.15, 20), (.7, 0)))


FONCTIONS = {
    "ToucheDos": lambda p, t, d: touche_dos(p, t), "ToucheDroite": lambda p, t, d: touche_cote(p, t, 1), "ToucheGauche": lambda p, t, d: touche_cote(p, t, -1),
    "MortCoupe": mort_coupe, "MortEcrase": mort_ecrase, "MortPerce": mort_perce, "MortPerceDos": mort_perce_dos, "MortExplose": mort_explose,
    "MortGel": mort_gel, "MortFeu": mort_feu, "MortPoison": mort_poison, "MortVent": mort_vent,
}


def jouer(ins, anim, n):
    """Une pose par image."""
    res = []
    for i in range(n + 1):
        p = Corps(ins)
        FONCTIONS[anim](p, i / n, n / IPS)
        res.append(p.resoudre())
    return res
