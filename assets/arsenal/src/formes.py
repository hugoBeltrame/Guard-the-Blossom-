"""Formes fines pour les tourelles améliorées : blocs deux fois plus petits (0,15 stud), décors japonais.

Une amélioration garde le squelette de sa version de base : mêmes os, mêmes animations, autre modèle.
"""
import math

from base import Objet, bruit, melange

T = .15


def ton(nom, graine=3, gros=2):
    """Matière d'une couleur, avec quelques taches claires et foncées."""
    def f(x, y, z):
        b = bruit(x // gros, y // gros, z // gros, graine)
        return nom + ("_c" if b > .86 else "_s" if b < .12 else "")
    return f


def raye(a, b, axe=2, pas=2, large=1):
    return lambda *p: a if int(p[axe] + 1000) // large % pas else b


def veines(a="bois", axe=1):
    u, v = [k for k in range(3) if k != axe]

    def f(*p):
        b = bruit(p[u] // 1, p[v] // 1, p[axe] // 7, 11)
        return a + ("_c" if b > .72 else "_s" if b < .25 else "")
    return f


def norme(v):
    n = math.sqrt(sum(a * a for a in v)) or 1
    return tuple(a / n for a in v)


class Teintes(dict):
    """Les nuances qui manquent se déduisent : _c plus clair, _s plus foncé."""

    def __missing__(self, nom):
        b, k = self[nom[:-2]], nom[-2:]
        self[nom] = b + (1 - b) * .32 if k == "_c" else b * .68
        return self[nom]

    def __contains__(self, nom):
        return dict.__contains__(self, nom) or nom[-2:] in ("_c", "_s") and dict.__contains__(self, nom[:-2])


class Fin(Objet):
    econome = True

    def __init__(self, base):
        super().__init__(T)
        self.palette = Teintes(self.palette)
        self.os = {k: (p, tuple(2 * v for v in t)) for k, (p, t) in base.os.items()}
        self.infos = base.infos

    def tete(self, os):
        return self.os[os][1]

    # -- formes de base
    def _long(self, os, pts, rayons, couleur, normale=None, ep=1.0, ecraser=True):
        if not hasattr(rayons, "__len__"):
            rayons = [rayons] * len(pts)
        longs = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
        total, fait = sum(longs) or 1, 0
        n = norme(normale) if normale else None
        for a, b, ra, rb, lo in zip(pts, pts[1:], rayons, rayons[1:], longs):
            ab = [q - p for p, q in zip(a, b)]
            l2 = max(lo * lo, 1e-9)
            r = max(ra, rb, ep if n else 0) + .5
            i0, i1 = [math.floor(min(p, q) - r) for p, q in zip(a, b)], [math.ceil(max(p, q) + r) for p, q in zip(a, b)]
            for i in range(i0[0], i1[0] + 1):
                x = i + .5
                for j in range(i0[1], i1[1] + 1):
                    y = j + .5
                    for k in range(i0[2], i1[2] + 1):
                        if not ecraser and (i, j, k) in self.blocs:
                            continue
                        z = k + .5
                        dx, dy, dz = x - a[0], y - a[1], z - a[2]
                        t = max(0, min(1, (dx * ab[0] + dy * ab[1] + dz * ab[2]) / l2))
                        dx, dy, dz = dx - ab[0] * t, dy - ab[1] * t, dz - ab[2] * t
                        w = ra + (rb - ra) * t
                        lat = 0
                        if n:
                            e = dx * n[0] + dy * n[1] + dz * n[2]
                            if abs(e) > ep:
                                continue
                            dx, dy, dz = dx - e * n[0], dy - e * n[1], dz - e * n[2]
                        d2 = dx * dx + dy * dy + dz * dz
                        if d2 > w * w:
                            continue
                        lat = math.sqrt(d2) / max(w, .01)
                        c = couleur((fait + lo * t) / total, lat, x, y, z) if callable(couleur) else couleur
                        if c:
                            self.blocs[(i, j, k)] = (os, c)
            fait += lo

    def branche(self, os, pts, rayons, couleur, **kw):
        """Tige ronde. `couleur` : nom ou matière (x, y, z)."""
        f = couleur if not callable(couleur) else (lambda t, l, x, y, z: couleur(x, y, z))
        self._long(os, pts, rayons, f, **kw)

    def lame(self, os, pts, larges, normale, couleur, ep=.8, **kw):
        """Pétale, plume ou feuille : une bande plate. `couleur` : nom ou (t le long, l au bord) -> nom."""
        f = couleur if not callable(couleur) else (lambda t, l, x, y, z: couleur(t, l))
        self._long(os, pts, larges, f, normale=normale, ep=ep, **kw)

    def anneau(self, os, centre, grand, petit, couleur, axe=2):
        u, v = [a for a in range(3) if a != axe]
        d = [grand + petit] * 3
        d[axe] = petit
        self.remplir(os, centre, d, lambda *p: (math.hypot(p[u] - centre[u], p[v] - centre[v]) - grand) ** 2 + (p[axe] - centre[axe]) ** 2 <= petit ** 2, couleur)

    def octo(self, os, z0, z1, r, couleur, r2=None, centre=(0, 0)):
        r2 = r if r2 is None else r2
        m = max(r, r2)
        cx, cy = centre

        def test(x, y, z):
            x, y = abs(x - cx), abs(y - cy)
            return z0 < z < z1 and max(x, y, (x + y) * .72) <= r + (r2 - r) * (z - z0) / (z1 - z0)
        self.remplir(os, (cx, cy, (z0 + z1) / 2), (m, m, (z1 - z0) / 2), test, couleur)

    def gemme(self, os, centre, rayons, noms):
        cx, cy, cz = centre
        rx, ry, rz = rayons

        def f(x, y, z):
            return noms[((x > cx) + 2 * (y > cy) + (z > cz) + (abs(x - cx) > abs(y - cy))) % len(noms)]
        self.remplir(os, centre, rayons, lambda x, y, z: abs(x - cx) / rx + abs(y - cy) / ry + abs(z - cz) / rz <= 1.05, f)

    def boule(self, os, centre, r, couleur, **kw):
        self.bulle(os, centre, r if hasattr(r, "__len__") else (r, r, r), couleur, exposant=2, **kw)

    # -- décors
    def sakura(self, os, centre, r=4, axe=1, sens=1, teinte="petale", coeur="or"):
        """Fleur de cerisier ronde à cinq pétales échancrés."""
        u, v = [a for a in range(3) if a != axe]
        c = list(centre)
        d = [r + 1] * 3
        d[axe] = 1

        def test(*p):
            if not 0 <= (p[axe] - c[axe]) * sens < 1:
                return False
            a, b = p[u] - c[u], p[v] - c[v]
            q = math.hypot(a, b)
            t = (math.atan2(b, a) - math.pi / 2) % (math.tau / 5)
            t = min(t, math.tau / 5 - t)                     # 0 au milieu d'un pétale
            return q < r * (.62 + .42 * math.cos(t * 2.5) ** .8 - (.14 if t < .16 else 0))

        def col(*p):
            q = math.hypot(p[u] - c[u], p[v] - c[v])
            return teinte + ("_s" if q < r * .45 else "_c" if q > r * .8 else "")
        self.remplir(os, c, d, test, col)
        e = list(c)
        e[axe] += sens
        k = [max(1, r * .28)] * 3
        k[axe] = 1
        self.remplir(os, e, k, lambda *p: 0 <= (p[axe] - e[axe]) * sens < 1 and math.hypot(p[u] - c[u], p[v] - c[v]) < max(1, r * .28), coeur)

    def corolle(self, os, centre, r, n=6, teinte="petale", leve=.5, large=None, dec=0.0, ep=.9):
        """Couronne de pétales ouverte vers le haut."""
        cx, cy, cz = centre
        for i in range(n):
            a = i * math.tau / n + dec
            c, s = math.cos(a), math.sin(a)
            pts = [(cx + c * r * f, cy + s * r * f, cz + r * leve * f * f) for f in (.12, .45, .8, 1)]
            w = large or r * .38
            self.lame(os, pts, [w * .5, w, w * .8, w * .15], (-c * leve, -s * leve, 1),
                      lambda t, l: teinte + ("_c" if t > .72 or l > .85 else "_s" if t < .25 else ""), ep=ep)

    def feuillage(self, os, centre, rayons, teinte="petale", fleurs=None):
        """Houppe de feuilles à trois tons, claire en haut."""
        cz, rz = centre[2], rayons[2]

        def f(x, y, z):
            b = bruit(x // 2, y // 2, z // 2, 5)
            if b < .1:
                return None
            if fleurs and bruit(x // 1, y // 1, z // 1, 9) > .93:
                return fleurs
            h = (z - cz) / rz + (b - .5) * 1.2
            return teinte + ("_c" if h > .45 else "_s" if h < -.35 else "")
        self.bulle(os, centre, rayons, f)

    def toit(self, os, centre, r, h, teinte="tuile", bord="or", leve=3, trou=0):
        """Toit de pagode : pente creuse, coins relevés, tuiles rayées, bord doré."""
        cx, cy, cz = centre

        def haut(x, y):
            a, b = abs(x - cx), abs(y - cy)
            d = max(a, b) / r
            return cz + h * max(0, 1 - d) ** 1.45 + leve * (min(a, b) / r * d) ** 2.2

        def test(x, y, z):
            a, b = abs(x - cx), abs(y - cy)
            if max(a, b) > r or max(a, b) < trou:
                return False
            t = haut(x, y)
            return t - 1.6 - h / r <= z <= t

        def col(x, y, z):
            a, b = abs(x - cx), abs(y - cy)
            if max(a, b) > r - 1.2 or abs(a - b) < 1:
                return bord
            t = a if b > a else b
            return teinte if int(t) % 3 else teinte + "_c"
        self.remplir(os, (cx, cy, cz + h / 2), (r, r, h / 2 + leve + 2), test, col)

    def lanterne(self, os, centre, r=3, teinte="laque", bas=True):
        """Lampion rond, avec ses deux bagues et son pompon."""
        x, y, z = centre
        self.bulle(os, centre, (r, r, r * 1.15), lambda a, b, c: teinte + ("_s" if int(c + 100) % 2 else "_c"), exposant=2.2)
        for s in (-1, 1):
            zz = z + s * r * 1.05
            self.cylindre(os, zz - .7, zz + .7, r * .6, "or", centre=(x, y))
        if bas:
            self.boite(os, (x - .6, y - .6, z - r * 1.1 - 3), (x + .6, y + .6, z - r * 1.1), "or_c")

    def toro(self, os, x, y, z=0, teinte="pierre", feu="braise_c", s=1):
        """Petite lanterne de pierre."""
        p = ton(teinte)
        self.boite(os, (x - 3 * s, y - 3 * s, z), (x + 3 * s, y + 3 * s, z + 1.5 * s), p)
        self.boite(os, (x - 1.2 * s, y - 1.2 * s, z), (x + 1.2 * s, y + 1.2 * s, z + 7 * s), p)
        self.boite(os, (x - 2.6 * s, y - 2.6 * s, z + 6 * s), (x + 2.6 * s, y + 2.6 * s, z + 7.2 * s), p)
        self.boite(os, (x - 1.8 * s, y - 1.8 * s, z + 7 * s), (x + 1.8 * s, y + 1.8 * s, z + 10.5 * s), feu)
        for a in (-1, 1):
            for b in (-1, 1):
                self.boite(os, (x + a * 2 * s - .6, y + b * 2 * s - .6, z + 7 * s), (x + a * 2 * s + .6, y + b * 2 * s + .6, z + 10.5 * s), teinte + "_s")
        self.toit(os, (x, y, z + 11 * s), 4 * s, 3 * s, teinte, teinte + "_c", 1)

    def corde_sacree(self, os, centre, r, axe=2, papiers=4, dec=.4, gros=1.5):
        """Shimenawa : grosse corde torsadée et papiers blancs pliés."""
        cx, cy, cz = centre

        def col(x, y, z):
            a = math.atan2(y - cy, x - cx) * r
            return "corde" if int(a * .55 + z * .8 + 400) % 3 else "corde_s"
        self.anneau(os, centre, r, gros, col, axe)
        for i in range(papiers):
            a = i * math.tau / papiers + dec
            x, y = cx + math.cos(a) * (r + 1), cy + math.sin(a) * (r + 1)
            for k in range(3):
                s = (k % 2) * 2 - 1
                tx, ty = -math.sin(a) * s, math.cos(a) * s
                self.bulle(os, (x + tx, y + ty, cz - 2.2 - k * 2.2), (1.5, 1.5, 1.3), "neige_c" if k % 2 else "neige", exposant=6)

    def nuage(self, os, centre, r, teinte="neige"):
        x, y, z = centre
        for dx, dy, q in ((0, 0, 1), (.9, .25, .72), (-.9, -.15, .78), (.25, .8, .6), (-.3, -.8, .62)):
            c = (x + dx * r, y + dy * r, z + q * r * .5 - r * .4)
            self.bulle(os, c, (q * r * .8, q * r * .8, q * r * .62),
                       lambda a, b, h: teinte + ("_c" if h > z + r * .12 else "_s" if h < z - r * .25 else ""), exposant=2.1)

    def pointes(self, os, centre, r, n, l, couleur, z2=0.0, dec=0.0, gros=1.4):
        cx, cy, cz = centre
        for i in range(n):
            a = i * math.tau / n + dec
            c, s = math.cos(a), math.sin(a)
            self.branche(os, [(cx + c * r, cy + s * r, cz), (cx + c * (r + l), cy + s * (r + l), cz + z2)], [gros, .4], couleur)

    # -- socles, du plus simple au plus riche
    def socle(self, n, h=6, teinte="pierre", liseret="or", sol="mousse", r=20):
        """n = 1 : pierre taillée ; 2 : deux étages laqués ; 3 : terrasse avec lampions."""
        if n == 1:
            self.octo("Socle", 0, h - 2, r + 1, ton(teinte), r)
            self.octo("Socle", h - 2, h, r - 2, ton(teinte, 8), r - 3)
            self.octo("Socle", h - 3, h - 2, r + 1.4, teinte + "_c")
            for i in range(8):
                a = (i + .5) * math.tau / 8
                x, y = math.cos(a) * r, math.sin(a) * r
                self.feuillage("Socle", (x, y, 2), (4, 4, 2.6), sol, "petale_c" if i % 2 else None)
            for i in range(4):
                a = i * math.tau / 4 + math.pi / 4
                self.boite("Socle", (math.cos(a) * (r - 4) - 1.5, math.sin(a) * (r - 4) - 1.5, h - 1), (math.cos(a) * (r - 4) + 1.5, math.sin(a) * (r - 4) + 1.5, h + 1), liseret)
        elif n == 2:
            self.octo("Socle", 0, h * .45, r + 2, ton(teinte), r + 1)
            self.octo("Socle", h * .45, h * .45 + 1.2, r + 2.2, liseret)
            self.octo("Socle", h * .45 + 1, h - 1, r - 1, raye("laque", "laque_s", 2, 2))
            self.octo("Socle", h - 1.2, h, r - .4, liseret)
            self.octo("Socle", h - 1, h, r - 1.8, ton(teinte, 9))
            for i in range(4):
                a = i * math.tau / 4 + math.pi / 4
                x, y = math.cos(a) * (r + .5), math.sin(a) * (r + .5)
                self.boite("Socle", (x - 2, y - 2, 0), (x + 2, y + 2, h + 3), "encre")
                self.boite("Socle", (x - 2.4, y - 2.4, h + 2), (x + 2.4, y + 2.4, h + 3.4), liseret)
                self.gemme("Socle", (x, y, h + 6), (2, 2, 3.2), ("petale", "petale_c", "petale_s"))
        else:
            self.octo("Socle", 0, h * .4, r + 4, ton(teinte), r + 3)
            self.octo("Socle", h * .4, h * .4 + 1.2, r + 4, liseret)
            self.octo("Socle", h * .4, h * .75, r + 1, ton("neige"))
            self.octo("Socle", h * .75 - .6, h * .75 + .6, r + 1.4, liseret)
            self.octo("Socle", h * .7, h, r - 2, ton("encre"))
            self.octo("Socle", h - 1.2, h, r - 1.4, liseret + "_c")
            self.octo("Socle", h - 1, h, r - 2.8, ton("encre", 9))
            for i in range(8):
                a = (i + .5) * math.tau / 8
                x, y = math.cos(a) * (r + 1.2), math.sin(a) * (r + 1.2)
                if i % 2:
                    self.toro("Socle", x, y, h * .4, "neige", "braise_c", .8)
                else:
                    self.corolle("Socle", (x, y, h * .4 + 1), 4.2, 6, "petale", .6)
                    self.boule("Socle", (x, y, h * .4 + 2.6), 1.2, "or_c")

    # -- créatures
    def dragon(self, os, cou, e=1.0, peau="or", ventre="laque", oeil="cyan_c", bouche=True, bas=None):
        """Tête de dragon qui regarde vers +Y. `cou` : arrière du crâne ; e : taille."""
        X, Y, Z = cou
        P = lambda x, y, z: (X + x * e, Y + y * e, Z + z * e)
        p = ton(peau, 4)
        self.boule(os, P(0, 2, 1), (5.4 * e, 6 * e, 5 * e), p)
        self.boule(os, P(0, 9, 1), (4 * e, 7 * e, 3 * e), p)                    # museau
        self.boule(os, P(0, 15, 1.4), (4 * e, 2.6 * e, 2.8 * e), peau + "_c")    # nez
        for s in (-1, 1):
            self.boule(os, P(s * 2.4, 16.4, 3), (1.4 * e, 1.6 * e, 1.3 * e), p)
            self.boule(os, P(s * 2.4, 17.6, 3), (.7 * e, .8 * e, .7 * e), "noir")
            self.boule(os, P(s * 3.6, 6, 4), (1.9 * e, 2 * e, 1.7 * e), "neige_c")
            self.boule(os, P(s * 4.5, 6.8, 4), (1.1 * e, 1.3 * e, 1.3 * e), oeil if oeil != "cyan_c" else "noir")
            self.branche(os, [P(s * 2.4, 8.4, 5.6), P(s * 5.6, 3, 6.4)], [1.1 * e, 1.5 * e], ventre)          # sourcil
            self.branche(os, [P(s * 3, 0, 5), P(s * 5, -6, 9), P(s * 5, -12, 11), P(s * 7.4, -16, 15)], [1.7 * e, 1.4 * e, 1.1 * e, .4 * e], "ivoire")  # bois
            self.branche(os, [P(s * 5, -8, 9.6), P(s * 8.4, -8, 13)], [1 * e, .4 * e], "ivoire")
            self.branche(os, [P(s * 3.4, 15, 0), P(s * 7, 18, 2), P(s * 9, 13, 5), P(s * 11, 9, 3)], [.8 * e, .7 * e, .6 * e, .4 * e], peau + "_c")     # moustache
            for k in range(4):                                                  # crinière
                self.lame(os, [P(s * 4, -1 - k, 4 - k * 2.6), P(s * 8, -5 - k, 4.6 - k * 3), P(s * 10, -11 + k, 6 - k * 3.4)], [1.6 * e, 1.8 * e, .3 * e],
                          (0, .5, 1), lambda t, l: ventre + ("_c" if t > .6 else ""), ep=.8)
        m = bas or os
        if bouche:
            self.boule(m, P(0, 9, -3.6), (3.4 * e, 6.4 * e, 1.6 * e), p)          # mâchoire du bas
            self.boule(m, P(0, 9, -2), (2.6 * e, 6 * e, .9 * e), "laque_s")
            for s in (-1, 1):
                for k in range(4):
                    y = 6 + k * 2.6
                    self.boite(m, tuple(a - .5 for a in P(s * 2.9, y, -1.8)), tuple(a + .7 for a in P(s * 2.9, y, -1)), "ivoire")
            self.branche(m, [P(0, 13, -4.6), P(0, 14, -9)], [1.6 * e, .4 * e], ventre)     # barbiche

    def oni(self, os, centre, e=1.0, peau="laque", cheveux="neige"):
        """Masque de démon qui regarde vers +Y."""
        X, Y, Z = centre
        P = lambda x, y, z: (X + x * e, Y + y * e, Z + z * e)
        self.boule(os, P(0, 0, 0), (7 * e, 3.4 * e, 7.6 * e), ton(peau, 4))
        self.boule(os, P(0, 2.6, -4.4), (5 * e, 1.8 * e, 2.4 * e), "noir")
        for s in (-1, 1):
            self.branche(os, [P(s * 5.6, 3, 5), P(s * 1.4, 4, 2.8)], [1.3 * e, 1.2 * e], cheveux)
            self.boule(os, P(s * 3, 3.2, 1), (1.7 * e, 1 * e, 1.3 * e), "or_c")
            self.boule(os, P(s * 2.8, 4, 1), (.8 * e, .7 * e, .9 * e), "noir")
            self.branche(os, [P(s * 4.4, 1, 6), P(s * 6.6, 2, 10), P(s * 6, 3, 14)], [1.9 * e, 1.5 * e, .4 * e], lambda x, y, z: "or" if int(z) % 3 else "or_s")
            self.branche(os, [P(s * 2.8, 4, -5.6), P(s * 3, 4.4, -2)], [1.1 * e, .5 * e], "ivoire")
            for k in range(5):
                self.branche(os, [P(s * (6 - k), -1, 5 - k * 2.4), P(s * (10 - k * .8), -2, 4.5 - k * 3.4)], [1.6 * e, .5 * e], cheveux)
        for k in (-1, 0, 1):
            self.boite(os, tuple(a - .6 for a in P(k * 1.5, 3.9, -3.4)), tuple(a + .6 for a in P(k * 1.5, 3.9, -3)), "ivoire")
        self.boule(os, P(0, 4, -.8), (1.5 * e, 1.8 * e, 1.3 * e), peau + "_c")

    def aile(self, os, epaule, bout, n=6, teinte="neige", pointe="cyan", bas=(0, -1, -.25), larg=2.6, longues=16, normale=(0, 0, 1)):
        """Aile de plumes : l'os va de l'épaule au bout, les plumes pendent vers `bas`."""
        b = norme(bas)
        for couche, (part, col) in enumerate(((1, pointe), (.62, teinte))):
            for i in range(n):
                f = (i + .3) / n
                p = [a + (c - a) * f for a, c in zip(epaule, bout)]
                l = longues * part * (.65 + .5 * math.sin(math.pi * (.2 + f * .65)))
                ecart = [(c - a) / max(1, math.dist(epaule, bout)) * l * .35 * f for a, c in zip(epaule, bout)]
                q = [p[k] + b[k] * l + ecart[k] for k in range(3)]
                mi = [(a + c) / 2 for a, c in zip(p, q)]
                off = couche * 1.4
                dec = [normale[k] * off for k in range(3)]
                pts = [tuple(v[k] + dec[k] for k in range(3)) for v in (p, mi, q)]
                self.lame(os, pts, [larg * .7, larg, larg * .35], normale, lambda t, l, c=col: c + ("_s" if l < .22 else "_c" if t > .8 or i % 2 else ""), ep=.75)
        self.branche(os, [epaule, bout], [2.2, 1.3], ton(teinte, 6))


def feu(x, y, z):
    b = bruit(x // 2, y // 2, z // 2, 4)
    return "braise_c" if b > .62 else "braise" if b > .22 else "braise_s"


def lave(fond="encre"):
    """Roche fendue : des veines de braise."""
    def f(x, y, z):
        v = math.sin(x * .55 + math.sin(z * .4) * 2) + math.sin(y * .5 + math.sin(x * .3) * 2) + math.sin(z * .6 + math.sin(y * .35) * 2)
        return "braise_c" if abs(v) < .16 else "braise" if abs(v) < .34 else fond + ("_c" if bruit(x // 2, y // 2, z // 2, 3) > .8 else "")
    return f


__all__ = ["Fin", "ton", "raye", "veines", "norme", "feu", "lave", "melange", "bruit", "math"]
