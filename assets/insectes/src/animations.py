"""Animations des insectes, écrites comme des fonctions du temps (0 -> 1).

Chaque fonction reçoit une `Pose` et règle des rotations (en degrés, axes du
monde : X = tangage, Y = roulis, Z = lacet) et des décalages (en blocs).
Les pattes au sol sont calculées par cinématique inverse : le corps peut
bouger, les pieds restent plantés.
"""
import math

from mathutils import Euler, Matrix, Vector

TAU = math.tau


def sin(t):
    return math.sin(TAU * t)


def cles(t, *points):
    """Valeur lissée entre des points (temps, valeur)."""
    if t <= points[0][0]:
        return points[0][1]
    for (t0, v0), (t1, v1) in zip(points, points[1:]):
        if t <= t1:
            f = (t - t0) / (t1 - t0)
            f = f * f * (3 - 2 * f)
            return v0 + (v1 - v0) * f
    return points[-1][1]


class Pose:
    def __init__(self, ins):
        self.ins = ins
        self.rot, self.loc, self.pied = {}, {}, {}
        self.libre = 0.0  # 0 = pieds plantés au sol, 1 = pattes solidaires du corps
        self.repli = 0.0  # 1 = pattes recroquevillées

    def tourner(self, os, x=0, y=0, z=0):
        a = self.rot.get(os, (0, 0, 0))
        self.rot[os] = (a[0] + x, a[1] + y, a[2] + z)

    def deux(self, os, x=0, y=0, z=0):
        """Même mouvement en miroir sur les deux côtés (`os` finit sans _D/_G).
        y > 0 lève, z > 0 envoie vers l'avant."""
        base, _, suite = os.partition("*")
        self.tourner(f"{base}D{suite}", x, -y, z)
        self.tourner(f"{base}G{suite}", x, y, -z)

    def bouger(self, os, x=0, y=0, z=0):
        a = self.loc.get(os, (0, 0, 0))
        self.loc[os] = (a[0] + x, a[1] + y, a[2] + z)

    def resoudre(self):
        """Renvoie {os: (décalage en blocs, quaternion)} dans l'espace du parent."""
        ins, res, monde = self.ins, {}, {}
        for os, (parent, tete) in ins.os.items():
            if os[:-5] in ins.pattes and os.endswith("_Haut") or os[:-4] in ins.pattes and os.endswith("_Bas"):
                continue
            q = Euler([math.radians(a) for a in self.rot.get(os, (0, 0, 0))], "XYZ").to_quaternion()
            l = Vector(self.loc.get(os, (0, 0, 0)))
            res[os] = (l, q)
            t = Vector(tete)
            m = Matrix.Translation(t + l) @ q.to_matrix().to_4x4() @ Matrix.Translation(-t)
            monde[os] = monde[parent] @ m if parent else m
        for nom, (hanche, genou, pied) in ins.pattes.items():
            h, g, p = Vector(hanche), Vector(genou), Vector(pied)
            corps = monde[ins.os[nom + "_Haut"][0]]
            cible = corps.inverted() @ (p + Vector(self.pied.get(nom, (0, 0, 0))))
            cible = cible.lerp(p, self.libre)
            if self.repli:
                plie = Vector((h.x + (g.x - h.x) * .55, h.y + (p.y - h.y) * .25, h.z - 5))
                cible = cible.lerp(plie, self.repli)
            qh, qb = _patte(h, g, p, cible)
            res[nom + "_Haut"] = (Vector(), qh)
            res[nom + "_Bas"] = (Vector(), qb)
        return res


def _base(d, n):
    d = d.normalized()
    n = (n - d * n.dot(d)).normalized()
    return Matrix((d, n, d.cross(n))).transposed()


def _patte(h, g, p, cible):
    a, b, d0, d = g - h, p - g, p - h, cible - h
    la, lb = a.length, b.length
    l = min(max(d.length, abs(la - lb) + .05), (la + lb) * .998)
    d = (d.normalized() if d.length > 1e-6 else d0.normalized()) * l
    lacet = math.atan2(d.y, d.x) - math.atan2(d0.y, d0.x)
    pole = Matrix.Rotation(lacet, 3, "Z") @ (a - d0 * (a.dot(d0) / d0.length_squared))
    u = d.normalized()
    pole = (pole - u * pole.dot(u)).normalized()
    x = (la * la - lb * lb + l * l) / (2 * l)
    a2 = u * x + pole * math.sqrt(max(0, la * la - x * x))
    b2 = d - a2
    n0, n1 = a.cross(b), a2.cross(b2)
    rh = _base(a2, n1) @ _base(a, n0).transposed()
    rb = _base(b2, n1) @ _base(b, n0).transposed()
    return rh.to_quaternion(), (rh.transposed() @ rb).to_quaternion()


# -- briques communes ------------------------------------------------------
def groupe(nom):
    """Démarche alternée : trépied pour 6 pattes, diagonales pour 4."""
    n = int(nom[-1])
    return (n + ("_D" in nom)) % 2


def marcher(p, t, pas, haut, appui=.6):
    for nom in p.ins.pattes:
        f = (t + groupe(nom) * .5 + int(nom[-1]) * .04) % 1
        if f < appui:
            y, z = pas * (.5 - f / appui), 0
        else:
            g = (f - appui) / (1 - appui)
            y, z = pas * (-.5 + g * g * (3 - 2 * g)), haut * math.sin(math.pi * g)
        p.pied[nom] = (0, y, z)


def antennes(p, t, force=8, x=0):
    p.deux("Antenne_*1", x + force * sin(t), 0, force * .6 * sin(t + .2))
    if "Antenne_D2" in p.ins.os:
        p.deux("Antenne_*2", force * 1.3 * sin(t - .15), 0, force * .5 * sin(t + .1))


def machoires(p, ouverture):
    p.deux("Machoire_*", z=-ouverture)


def recul(t):
    """Choc bref puis retour au calme."""
    return cles(t, (0, 0), (.22, 1), (.5, -.25), (.75, .08), (1, 0))


def trembler(t, n=9):
    return sin(t * n)


def sortir_de_terre(p, t, profondeur):
    """Jaillit du terrier : le nez d'abord, puis retombe sur ses pattes."""
    p.bouger("Corps", y=cles(t, (0, -4), (.5, 0)), z=cles(t, (0, -profondeur), (.18, -profondeur * .75), (.5, 4), (.68, -2), (.84, .5), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 38), (.4, 30), (.66, -8), (.84, 2), (1, 0)), z=4 * trembler(t, 6) * cles(t, (0, 1), (.4, 0)))
    for nom in p.ins.pattes:
        d = .05 * int(nom[-1])
        p.pied[nom] = (0, cles(t, (.3, 3), (.62 + d, 0)), cles(t, (0, -profondeur), (.18 + d, -profondeur * .7), (.46 + d, 7), (.64 + d, 0)))


def se_retourner(p, t, hauteur, cote=1, angle=180):
    """Mort au sol : se cabre, bascule sur le dos et replie les pattes."""
    p.tourner("Corps", x=cles(t, (0, 0), (.16, 18), (.4, 6), (.6, 0)), y=cote * cles(t, (.12, 0), (.5, angle - 2), (.62, angle - 9), (.76, angle)))
    p.bouger("Corps", x=cote * cles(t, (.12, 0), (.5, 5)),
             z=cles(t, (0, 0), (.26, 6), (.5, hauteur), (.6, hauteur + 1.4), (.72, hauteur)))
    p.libre = cles(t, (.08, 0), (.2, 1))
    p.repli = cles(t, (.12, 0), (.38, .55), (.6, .75), (.95, 1))


# -- Fourmi ----------------------------------------------------------------
def fourmi_repos(p, t):
    p.bouger("Corps", z=.45 * sin(t))
    p.tourner("Abdomen", x=3 * sin(t - .15))
    p.tourner("Tete", x=2.5 * sin(t - .1), z=9 * sin(t) * abs(sin(t / 2)))
    machoires(p, 5 + 5 * sin(t * 2))
    antennes(p, t * 2, 9)


def fourmi_marche(p, t):
    marcher(p, t, 9, 3.6)
    p.bouger("Corps", z=.5 * sin(t * 2), x=.4 * sin(t))
    p.tourner("Corps", y=2.5 * sin(t), z=3 * sin(t + .1))
    p.tourner("Abdomen", x=3.5 * sin(t * 2 - .2), z=-6 * sin(t))
    p.tourner("Tete", x=2 * sin(t * 2 + .2), z=-3 * sin(t))
    machoires(p, 4 + 4 * sin(t * 2))
    antennes(p, t * 2, 7, 6)


def fourmi_attaque(p, t):
    p.bouger("Corps", y=cles(t, (0, 0), (.32, -4.5), (.48, 6), (.62, 5), (1, 0)), z=cles(t, (0, 0), (.32, 1.8), (.48, -.8), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.32, 15), (.48, -8), (.65, -5), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.32, 20), (.48, -12), (.65, -8), (1, 0)), z=7 * trembler(t, 5) * cles(t, (.48, 0), (.56, 1), (.8, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.32, -14), (.5, 12), (1, 0)))
    machoires(p, cles(t, (0, 5), (.32, 42), (.42, 42), (.49, -12), (.75, -12), (1, 5)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.32, 35), (.5, -10), (1, 0)))


def fourmi_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-3 * r, z=.8 * r)
    p.tourner("Corps", x=11 * r, y=6 * r)
    p.tourner("Tete", x=16 * r, z=-14 * r)
    p.tourner("Abdomen", x=-12 * r)
    machoires(p, 24 * r)
    p.deux("Antenne_*1", x=30 * r)


def fourmi_mort(p, t):
    se_retourner(p, t, 2)
    p.tourner("Tete", x=cles(t, (0, 0), (.16, 25), (.5, -10), (.8, 14)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.5, 12), (.75, -14)))
    machoires(p, cles(t, (0, 5), (.16, 38), (.9, 16)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.16, 20), (.5, -72), (.9, -64)))


def fourmi_apparition(p, t):
    sortir_de_terre(p, t, 24)
    machoires(p, cles(t, (0, 0), (.4, 40), (.7, 30), (.8, -6), (1, 5)))
    p.tourner("Tete", x=cles(t, (0, 10), (.45, 22), (.7, -10), (1, 0)))
    antennes(p, t * 3, 14 * (1 - t))


# -- Scarabée --------------------------------------------------------------
def scarabee_repos(p, t):
    p.bouger("Corps", z=.5 * sin(t))
    p.tourner("Thorax", x=1.5 * sin(t - .1))
    p.tourner("Tete", x=3 * sin(t - .2))
    p.deux("Elytre_*", y=1.5 + 1.5 * sin(t - .1))
    antennes(p, t * 2, 8)


def scarabee_marche(p, t):
    marcher(p, t, 9, 3.4, .64)
    p.bouger("Corps", z=.7 * sin(t * 2), x=.8 * sin(t))
    p.tourner("Corps", y=4 * sin(t), z=2 * sin(t + .15))
    p.tourner("Thorax", x=2 * sin(t * 2 - .1), z=-2 * sin(t))
    p.tourner("Tete", x=4 * sin(t * 2 - .2))
    antennes(p, t * 2, 8)


def scarabee_attaque(p, t):
    # Baisse la corne, charge, puis soulève d'un coup sec.
    p.bouger("Corps", y=cles(t, (0, 0), (.34, -5), (.5, 8), (.68, 6), (1, 0)), z=cles(t, (0, 0), (.34, -1.5), (.5, 0), (.6, 1), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.34, -7), (.48, -6), (.62, 13), (.74, 9), (1, 0)))
    p.tourner("Thorax", x=cles(t, (0, 0), (.34, -8), (.48, -8), (.62, 12), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.34, -20), (.48, -22), (.6, 32), (.74, 24), (1, 0)))
    ouvert = cles(t, (0, 0), (.3, 26), (.5, 32), (.75, 6), (1, 0))
    p.deux("Elytre_*", x=ouvert * .5, y=ouvert, z=-ouvert * .5)
    p.deux("Aile_*", y=ouvert * .5 * (1 + trembler(t, 12) * .6), z=ouvert)


def scarabee_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-1.8 * r, z=-1.2 * r)
    p.tourner("Corps", x=4 * r, y=3 * r)
    p.tourner("Tete", x=-14 * r)
    p.deux("Elytre_*", y=9 * abs(r))


def scarabee_mort(p, t):
    se_retourner(p, t, 1.5, -1)
    o = cles(t, (.1, 0), (.35, 30), (.55, 10), (.95, 16))
    p.deux("Elytre_*", y=o, z=-o * .5)
    p.tourner("Tete", x=cles(t, (0, 0), (.16, 25), (.5, -42), (.75, -36), (.95, -42)))
    p.tourner("Thorax", x=cles(t, (.16, 0), (.5, -9)))
    p.deux("Aile_*", z=o * .5)


def scarabee_apparition(p, t):
    sortir_de_terre(p, t, 34)
    o = cles(t, (.4, 0), (.6, 38), (.78, 34), (.95, 0))
    p.deux("Elytre_*", x=o * .5, y=o, z=-o * .5)
    p.deux("Aile_*", y=o * .4 * (1 + .7 * trembler(t, 13)), z=o)
    p.tourner("Tete", x=cles(t, (0, 15), (.45, 26), (.68, -14), (.85, 6), (1, 0)))


# -- Volants : briques -----------------------------------------------------
def battre(p, cycles, t, bas, haut, ailes=("Aile_*1", "Aile_*2"), avance=8):
    """Battement ; `cycles` entier pour boucler sans accroc."""
    for i, a in enumerate(ailes):
        s = sin(cycles * t - i * .08)
        p.deux(a, y=(haut + bas) / 2 + (haut - bas) / 2 * s, z=avance * sin(cycles * t + .25))


def pattes_vol(p, t, x=0, force=4):
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", x=x + force * sin(t - n * .1), y=-force * .5 * sin(t))


def tomber(p, t, sol, tours=1):
    """Mort en vol : vrille jusqu'au sol, un petit rebond, puis plus rien."""
    p.bouger("Corps", z=cles(t, (0, 0), (.12, 2.5)) + (-sol - 2.5) * min(1, max(0, (t - .12) / .43)) ** 2
             + cles(t, (.55, 0), (.64, 2.2), (.73, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.12, 22), (.5, -28), (.62, -4), (.73, 0)),
              y=cles(t, (.1, 0), (.58, 165), (.73, 180)), z=tours * 360 * cles(t, (.1, 0), (.62, 1)))


# -- Frelon ----------------------------------------------------------------
def frelon_vol(p, t, cycles, penche=0):
    p.bouger("Corps", z=1.2 * sin(t), x=.6 * sin(t * 2 + .1))
    p.tourner("Corps", x=penche + 2 * sin(t - .2), y=2.5 * sin(t + .3))
    p.tourner("Abdomen", x=4 * sin(t - .2))
    p.tourner("Abdomen2", x=6 * sin(t - .3))
    p.tourner("Tete", x=-penche * .7 + 2 * sin(t - .1))
    machoires(p, 7 + 7 * sin(t * 2))
    battre(p, cycles, t, -28, 52)
    pattes_vol(p, t, -penche)
    antennes(p, t * 2, 5)


def frelon_repos(p, t):
    frelon_vol(p, t, 15)


def frelon_marche(p, t):
    frelon_vol(p, t, 5, -16)
    p.tourner("Abdomen", x=-8)


def frelon_attaque(p, t):
    # Recule en repliant l'abdomen sous lui, puis pique dard en avant.
    battre(p, 8, t, -28, 52)
    p.bouger("Corps", y=cles(t, (0, 0), (.36, -6), (.52, 9), (.66, 7), (1, 0)), z=cles(t, (0, 0), (.36, 7), (.52, 2), (.7, 2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.36, 32), (.52, 48), (.66, 42), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.36, -24), (.6, -36), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.36, -8), (.52, 34), (.66, 30), (1, 0)))
    p.tourner("Abdomen2", x=cles(t, (0, 0), (.36, -10), (.52, 32), (.66, 26), (1, 0)))
    p.bouger("Dard", z=cles(t, (0, 0), (.4, 1.5), (.52, -2), (.75, -1), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 0), (.36, 25), (.52, -30), (1, 0)))
    machoires(p, cles(t, (0, 7), (.36, 25), (1, 7)))


def frelon_touche(p, t):
    r = recul(t)
    battre(p, 4, t, -28, 52)
    p.bouger("Corps", y=-5 * r, z=2 * r)
    p.tourner("Corps", x=20 * r, y=22 * r)
    p.tourner("Tete", x=-14 * r)
    p.tourner("Abdomen", x=18 * r)
    pattes_vol(p, t, 26 * r)


def frelon_mort(p, t):
    tomber(p, t, 11, 2)
    f = cles(t, (.1, 1), (.55, 0))
    p.deux("Aile_*1", y=f * 40 * trembler(t, 9) + (1 - f) * 12, z=-(1 - f) * 28)
    p.deux("Aile_*2", y=f * 40 * trembler(t, 9) + (1 - f) * 8, z=-(1 - f) * 14)
    p.tourner("Abdomen", x=cles(t, (.4, 0), (.9, 22)))
    p.tourner("Abdomen2", x=cles(t, (.4, 0), (.9, 26)))
    p.deux("Antenne_*1", x=cles(t, (.2, 0), (.55, -62)))
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", y=cles(t, (.5, 0), (.95, -24)), x=8 * trembler(t, 5) * f)


def frelon_apparition(p, t):
    # Sort du terrier en vrille, ailes repliées qui se déploient.
    o = cles(t, (.15, 0), (.5, 1))
    p.bouger("Corps", z=cles(t, (0, -36), (.55, 6), (.8, -1.2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 55), (.4, 40), (.7, -10), (1, 0)), z=360 * cles(t, (0, -1), (.65, 0)))
    battre(p, 12, t, -28 * o, 52 * o)
    for a in ("Aile_*1", "Aile_*2"):
        p.deux(a, z=-62 * (1 - o))
    p.tourner("Abdomen", x=cles(t, (0, 25), (.6, -12), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 30), (.7, 0)))


# -- Mante -----------------------------------------------------------------
def bras(p, epaule=0, coude=0, faux=0, ecart=0, cote=None):
    for c, s in (("D", 1), ("G", -1)):
        if cote in (None, c):
            p.tourner(f"Bras_{c}1", x=epaule, z=-ecart * s)
            p.tourner(f"Bras_{c}2", x=coude)
            p.tourner(f"Faux_{c}", x=faux)


def mante_repos(p, t):
    # Balancement hypnotique typique de la mante.
    p.bouger("Corps", x=1.8 * sin(t), z=.4 * sin(t * 2))
    p.tourner("Corps", y=3 * sin(t))
    p.tourner("Thorax", y=4 * sin(t - .06), x=2 * sin(t * 2))
    p.tourner("Tete", y=-8 * sin(t - .05), z=10 * sin(t - .2))
    p.tourner("Abdomen", x=3 * sin(t * 2 - .1), z=-4 * sin(t))
    bras(p, 3 * sin(t * 2 - .1), 3 * sin(t * 2 - .2), 5 * sin(t * 2 - .3))
    antennes(p, t * 2, 7)


def mante_marche(p, t):
    marcher(p, t, 12, 4.5, .6)
    p.bouger("Corps", z=.8 * sin(t * 2), x=.8 * sin(t))
    p.tourner("Corps", x=-4, y=3 * sin(t))
    p.tourner("Thorax", x=-6 + 3 * sin(t * 2 - .1), z=3 * sin(t))
    p.tourner("Tete", x=8 - 3 * sin(t * 2 - .1), z=-3 * sin(t))
    p.tourner("Abdomen", x=4 * sin(t * 2 - .2), z=-5 * sin(t))
    bras(p, 6 * sin(t * 2 - .15), 5 * sin(t * 2 - .25), 6 * sin(t * 2 - .35))
    antennes(p, t * 2, 6, 6)


def mante_attaque(p, t):
    # Double coup de faux : droite, puis gauche.
    p.bouger("Corps", y=cles(t, (0, 0), (.24, -4), (.36, 5), (.5, 3), (.62, 6), (.76, 4), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.24, 9), (.36, -7), (.62, -8), (1, 0)))
    p.tourner("Thorax", x=cles(t, (0, 0), (.24, 14), (.36, -14), (.5, -4), (.62, -16), (1, 0)),
              z=cles(t, (0, 0), (.24, -18), (.36, 20), (.5, 22), (.62, -20), (.78, -12), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.24, -10), (.36, 12), (1, 0)), z=cles(t, (0, 0), (.24, 14), (.36, -16), (.62, 16), (1, 0)))
    for cote, d in (("D", 0), ("G", .26)):
        bras(p, cles(t, (0, 0), (.24 + d, 62), (.34 + d, 12), (.48 + d, 6), (1, 0)),
             cles(t, (0, 0), (.24 + d, 45), (.34 + d, -42), (.48 + d, -30), (1, 0)),
             cles(t, (0, 0), (.24 + d, 42), (.34 + d, 28), (.5 + d, -10), (1, 0)), 0, cote)
    o = cles(t, (0, 0), (.2, 20), (.7, 14), (1, 0))
    p.deux("Aile_*", x=-o * .7, y=o * .3, z=-o)


def mante_touche(p, t):
    r = recul(t)
    p.bouger("Corps", y=-3 * r)
    p.tourner("Corps", x=6 * r)
    p.tourner("Thorax", x=14 * r, y=8 * r)
    p.tourner("Tete", x=14 * r, z=20 * r)
    bras(p, 14 * r, 8 * r, 14 * r, 10 * r)
    p.deux("Aile_*", y=8 * abs(r), z=-12 * abs(r))


def mante_mort(p, t):
    # Se dresse, tremble, puis s'effondre sur le côté.
    p.tourner("Corps", x=cles(t, (0, 0), (.2, 14), (.45, 0)), y=cles(t, (.25, 0), (.62, 92), (.72, 84), (.82, 90)))
    p.bouger("Corps", x=cles(t, (.25, 0), (.62, 7)), z=cles(t, (0, 0), (.2, 2), (.62, -5), (.72, -3.9), (.82, -5)))
    p.libre = cles(t, (.2, 0), (.36, 1))
    p.repli = cles(t, (.2, 0), (.55, .6), (.95, 1))
    p.tourner("Thorax", x=cles(t, (0, 0), (.2, 16), (.6, -10), (.95, -34)) + 3 * trembler(t, 8) * cles(t, (0, 1), (.4, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.2, 22), (.95, -30)))
    p.tourner("Abdomen", x=cles(t, (.4, 0), (.95, 22)))
    bras(p, cles(t, (0, 0), (.2, 45), (.7, -10)), cles(t, (0, 0), (.2, 25), (.8, 12)), cles(t, (0, 0), (.2, 35), (.8, -14)), cles(t, (.2, 0), (.6, -26)))
    p.deux("Aile_*", z=-cles(t, (0, 0), (.2, 30), (.9, 12)))


def mante_apparition(p, t):
    # Jaillit puis prend sa posture d'intimidation : faux et ailes ouvertes.
    sortir_de_terre(p, t, 46)
    m = cles(t, (.5, 0), (.68, 1), (.84, 1), (1, 0))
    p.tourner("Thorax", x=16 * m + cles(t, (0, -20), (.5, 0)))
    p.tourner("Tete", x=-12 * m)
    bras(p, 52 * m, 34 * m, 42 * m, 32 * m)
    p.deux("Aile_*", x=-28 * m, y=12 * m, z=-46 * m)
    p.tourner("Abdomen", x=-16 * m)


# -- Luciole explosive -----------------------------------------------------
def coques(p, e):
    """Écarte les plaques de la lanterne : elle a l'air de gonfler."""
    p.bouger("Coque_Haut", z=e)
    p.bouger("Coque_Bas", z=-e)
    p.bouger("Coque_D", x=e)
    p.bouger("Coque_G", x=-e)


def luciole_vol(p, t, cycles, penche=0):
    p.bouger("Corps", z=1.5 * sin(t), x=.9 * sin(t + .25))
    p.tourner("Corps", x=penche + 3 * sin(t - .2), y=4 * sin(t + .25))
    p.tourner("Lanterne", x=5 * sin(t - .25))
    p.tourner("Tete", x=-penche * .6 + 3 * sin(t - .1))
    coques(p, .35 + .35 * sin(t * 2))
    battre(p, cycles, t, -34, 44, ("Aile_*",), 10)
    p.deux("Elytre_*", y=30 + 4 * sin(t * 2), z=8)
    pattes_vol(p, t, -penche)
    antennes(p, t * 2, 7)


def luciole_repos(p, t):
    luciole_vol(p, t, 15)


def luciole_marche(p, t):
    luciole_vol(p, t, 5, -14)


def luciole_attaque(p, t):
    # Compte à rebours : tremble de plus en plus, se recroqueville, explose.
    f = cles(t, (0, 0), (.8, 1))
    battre(p, 14, t, -34, 44, ("Aile_*",), 10)
    p.deux("Elytre_*", y=30 + 20 * f, z=8)
    p.bouger("Corps", x=.9 * f * trembler(t, 13), z=cles(t, (0, 0), (.6, 4), (.8, 2.5), (.88, 5), (1, 5)))
    p.tourner("Corps", y=7 * f * trembler(t, 11), x=cles(t, (0, 0), (.6, 24), (.8, 30), (.88, -10), (1, -10)))
    p.tourner("Lanterne", x=cles(t, (0, 0), (.6, 26), (.8, 32), (.88, 0)))
    pouls = .5 + .5 * sin(5 * t * t + t)
    coques(p, cles(t, (0, .3), (.75, 1.6), (.81, .2), (.88, 5.5), (1, 6.5)) + pouls * f * cles(t, (.7, 1), (.8, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.6, -22), (.8, -28), (.88, 20)))
    pattes_vol(p, t, cles(t, (0, 0), (.8, 28), (.88, -30)))


def luciole_touche(p, t):
    r = recul(t)
    battre(p, 4, t, -34, 44, ("Aile_*",))
    p.deux("Elytre_*", y=30, z=8)
    p.bouger("Corps", y=-6 * r, z=2 * r)
    p.tourner("Corps", x=24 * r, y=-20 * r)
    p.tourner("Lanterne", x=-18 * r)
    coques(p, 1.6 * abs(r))
    pattes_vol(p, t, 30 * r)


def luciole_mort(p, t):
    tomber(p, t, 7, -1)
    f = cles(t, (.1, 1), (.55, 0))
    p.deux("Aile_*", y=f * 38 * trembler(t, 9) + (1 - f) * 10, z=-(1 - f) * 24)
    p.deux("Elytre_*", y=30 * f + 6 * (1 - f), z=8 * f - 30 * (1 - f))
    p.tourner("Lanterne", x=cles(t, (.4, 0), (.9, 12)))
    coques(p, cles(t, (.5, 0), (.62, 1.8), (.9, .5)))
    p.deux("Antenne_*1", x=cles(t, (.2, 0), (.55, -62)))
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", y=cles(t, (.5, 0), (.95, -26)))


def luciole_apparition(p, t):
    o = cles(t, (.2, 0), (.5, 1))
    p.bouger("Corps", z=cles(t, (0, -32), (.55, 5), (.8, -1), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 40), (.5, 20), (.75, -8), (1, 0)), z=360 * cles(t, (0, 1), (.65, 0)))
    battre(p, 12, t, -34 * o, 44 * o, ("Aile_*",))
    p.deux("Aile_*", z=-58 * (1 - o))
    p.deux("Elytre_*", y=30 * o, z=8 * o - 60 * (1 - o))
    coques(p, cles(t, (.45, 0), (.65, 2.6), (.85, .1), (1, .35)))
    pattes_vol(p, t, cles(t, (0, 30), (.7, 0)))


# -- Phalène (boss) --------------------------------------------------------
def ailes_phalene(p, lever, avance=0, souplesse=0):
    p.deux("Aile_*1", y=lever, z=avance)
    p.deux("Aile_*1b", y=souplesse)
    p.deux("Aile_*2", y=lever * .82, z=-avance * .5)


def phalene_vol(p, t, bas, haut, penche=0):
    s = sin(t)
    ailes_phalene(p, (bas + haut) / 2 + (haut - bas) / 2 * s, 7 * sin(t + .25), -20 * sin(t + .25))
    p.bouger("Corps", z=-2.4 * sin(t - .1))
    p.tourner("Corps", x=penche + 3 * sin(t + .1))
    p.tourner("Tete", x=-penche * .7 - 3 * sin(t + .05))
    p.tourner("Abdomen", x=5 * sin(t - .15))
    p.tourner("Abdomen2", x=8 * sin(t - .25))
    machoires(p, 6 + 6 * sin(t))
    antennes(p, t, 7)
    pattes_vol(p, t, -penche * .8, 6)


def phalene_repos(p, t):
    phalene_vol(p, t, -16, 34)


def phalene_marche(p, t):
    phalene_vol(p, t, -30, 52, -12)


def phalene_attaque(p, t):
    # Bourrasque : dresse les ailes très haut, puis les rabat vers l'avant.
    lever = cles(t, (0, 9), (.4, 72), (.5, 74), (.6, -34), (.74, -26), (1, 9))
    ailes_phalene(p, lever, cles(t, (0, 0), (.4, -14), (.6, 26), (.74, 20), (1, 0)),
                  cles(t, (0, 0), (.3, -26), (.48, 8), (.55, 34), (.66, -22), (1, 0)))
    p.bouger("Corps", y=cles(t, (0, 0), (.45, -7), (.6, 6), (1, 0)), z=cles(t, (0, 0), (.45, 9), (.6, -3), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.45, 34), (.6, -10), (.74, -6), (1, 0)))
    p.tourner("Tete", x=cles(t, (0, 0), (.45, -12), (.6, -8), (1, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.45, -16), (.62, 22), (1, 0)))
    p.tourner("Abdomen2", x=cles(t, (0, 0), (.47, -18), (.66, 28), (1, 0)))
    machoires(p, cles(t, (0, 6), (.45, 34), (.75, 30), (1, 6)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.45, 26), (.62, -20), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 0), (.45, 24), (.6, -22), (1, 0)))


def phalene_touche(p, t):
    r = recul(t)
    ailes_phalene(p, 9 + 26 * r, -10 * r, -18 * r)
    p.bouger("Corps", y=-3 * r, z=-2 * r)
    p.tourner("Corps", x=10 * r, y=6 * r)
    p.tourner("Tete", x=12 * r, z=14 * r)
    p.tourner("Abdomen", x=-12 * r)
    p.deux("Antenne_*1", x=22 * r)
    machoires(p, 6 + 22 * r)


def phalene_mort(p, t):
    # Longue chute : les ailes battent de travers, puis se posent sur le sol.
    f = cles(t, (0, 0), (.1, 1), (.62, 0))
    bat = f * 42 * trembler(t, 5)
    sol = cles(t, (.6, 0), (.72, 10), (.9, -6))
    for c, s, d in (("D", -1, 0), ("G", 1, .5)):
        v = f * 42 * sin(t * 5 + d * .3) + 9 * cles(t, (.3, 1), (.62, 0)) + sol
        p.tourner(f"Aile_{c}1", y=s * v)
        p.tourner(f"Aile_{c}1b", y=s * (-.4 * bat + cles(t, (.6, 0), (.72, 14), (.9, -3))))
        p.tourner(f"Aile_{c}2", y=s * v * .8)
    chute = min(1, max(0, (t - .22) / .4)) ** 2
    p.bouger("Corps", z=cles(t, (0, 0), (.2, 7), (.24, 7)) - 27 * chute + cles(t, (.62, 0), (.7, 2.4), (.78, 0)))
    p.tourner("Corps", x=cles(t, (0, 0), (.2, 30), (.55, -22), (.66, 3), (.78, 0)),
              y=cles(t, (.1, 0), (.3, 16), (.45, -14), (.64, 0)), z=cles(t, (.15, 0), (.65, 70)))
    p.tourner("Tete", x=cles(t, (0, 0), (.2, 24), (.66, 10), (.9, -16)))
    p.tourner("Abdomen", x=cles(t, (0, 0), (.2, -18), (.55, 8), (.68, -6)))
    p.tourner("Abdomen2", x=cles(t, (0, 0), (.2, -18), (.55, 10), (.68, -24)))
    machoires(p, cles(t, (0, 6), (.2, 36), (.9, 12)))
    p.deux("Antenne_*1", x=cles(t, (0, 0), (.2, 28), (.6, 10), (.92, -34)))
    for n in (1, 2, 3):
        p.deux(f"Patte_*{n}", y=cles(t, (.5, 0), (.66, 62)))


def phalene_apparition(p, t):
    # Descend enveloppée dans ses ailes, puis les ouvre d'un coup.
    o = cles(t, (.42, 0), (.6, 1.12), (.74, 1))
    bat = 24 * sin((t - .6) * 2.5) * cles(t, (.6, 0), (.72, 1), (1, 0))
    ailes_phalene(p, -74 * (1 - o) + 9 * o + bat, -16 * (1 - o), -46 * (1 - o) - bat * .4)
    p.bouger("Corps", z=cles(t, (0, 46), (.45, 8), (.6, 12), (.8, -2), (1, 0)))
    p.tourner("Corps", x=cles(t, (0, -24), (.42, -18), (.6, 26), (.82, -4), (1, 0)), z=200 * cles(t, (0, -1), (.5, 0)))
    p.tourner("Tete", x=cles(t, (0, -22), (.45, -22), (.62, 20), (.85, 0)))
    p.tourner("Abdomen", x=cles(t, (0, 22), (.45, 22), (.62, -14), (1, 0)))
    p.tourner("Abdomen2", x=cles(t, (0, 26), (.45, 26), (.64, -16), (1, 0)))
    machoires(p, cles(t, (.5, 0), (.62, 36), (.85, 30), (1, 6)))
    p.deux("Antenne_*1", x=cles(t, (0, -40), (.45, -36), (.65, 16), (1, 0)))
    pattes_vol(p, t, cles(t, (0, 40), (.6, -10), (1, 0)))


# -- élan ------------------------------------------------------------------
def elan(m, poses, suit, boucle, raideur=26.0, amorti=.5, ips=30):
    """Donne du poids : les pièces choisies par `suit` partent un peu en retard, dépassent, puis se calent.

    Chaque rotation est tirée par un ressort vers la pose écrite. Une boucle est jouée trois fois pour rester une
    boucle ; une action finit exactement sur sa dernière pose."""
    from mathutils import Quaternion, Vector
    n = len(poses) - 1
    dt = 1 / ips
    sous = 6
    res = [(i, dict(r)) for i, r in poses]
    for os in m.os:
        if os not in poses[0][1] or not suit(os):
            continue
        buts = [r[os][1] for _, r in poses]
        if all(abs(abs(b.dot(buts[0])) - 1) < 1e-7 for b in buts):
            continue
        q, v = Quaternion(buts[0]), Vector((0, 0, 0))
        tours = 3 if boucle else 1
        sortie = [Quaternion(buts[0])]
        for tour in range(tours):
            for i in range(1, n + 1):
                a, b = buts[i - 1], buts[i]
                for k in range(1, sous + 1):
                    but = a.slerp(b, k / sous)
                    e = but @ q.inverted()
                    if e.w < 0:
                        e.negate()
                    ecart = e.to_exponential_map()
                    v += (ecart * raideur * raideur - v * 2 * amorti * raideur) * dt / sous
                    pas = v * dt / sous
                    if pas.length > 1e-9:
                        q = Quaternion(pas.normalized(), pas.length) @ q
                        q.normalize()
                if tour == tours - 1:
                    sortie.append(Quaternion(q))
        if boucle:
            sortie[0] = Quaternion(sortie[-1])
        avant = None
        for i in range(n + 1):
            r = sortie[i]
            if not boucle:                       # retour exact à la fin
                f = max(0, (i / n - .8) / .2)
                r = r.slerp(buts[i], f * f * (3 - 2 * f))
            if avant is not None and avant.dot(r) < 0:
                r.negate()
            avant = r
            res[i][1][os] = (poses[i][1][os][0], r)
    return res
