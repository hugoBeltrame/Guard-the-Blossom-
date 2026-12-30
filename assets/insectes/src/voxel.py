"""Moteur voxel : des formes simples remplissent une grille, puis la grille
devient un maillage léger avec une petite texture où chaque bloc a sa couleur.

Une pièce = un ensemble de blocs attaché à un seul os. Comme chaque pièce est
rigide, les insectes gardent leur aspect "blocs" même pendant les animations.
"""
import math
import numpy as np

DIRECTIONS = [(0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)]


def hexa(code):
    code = code.lstrip("#")
    return np.array([int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def bruit(x, y, z, graine=0):
    """Valeur pseudo-aléatoire stable entre 0 et 1 pour un bloc."""
    n = (int(x) * 73856093) ^ (int(y) * 19349663) ^ (int(z) * 83492791) ^ (graine * 2654435761)
    n = (n ^ (n >> 13)) * 1274126177 & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 0xFFFF


class Modele:
    """Grille de blocs. `blocs[(i, j, k)] = (os, couleur)`."""

    econome = False       # True : un rectangle peut passer sous un autre bloc, il y a bien moins de triangles

    def __init__(self, palette):
        self.palette = {nom: hexa(c) for nom, c in palette.items()}
        # Les couleurs dont le nom commence par "lueur" brillent la nuit.
        self.blocs = {}
        self.minces = {}  # os -> (axe, épaisseur, décalage) pour les ailes

    # -- remplissage -------------------------------------------------------
    def remplir(self, os, centre, demi, test, couleur, ecraser=True):
        """Remplit les blocs où test(x, y, z) est vrai. `couleur` est un nom
        ou une fonction (x, y, z) -> nom (None = pas de bloc)."""
        bornes = [range(math.floor(c - d) - 1, math.ceil(c + d) + 2) for c, d in zip(centre, demi)]
        for i in bornes[0]:
            for j in bornes[1]:
                for k in bornes[2]:
                    p = (i + .5, j + .5, k + .5)
                    if not test(*p) or (not ecraser and (i, j, k) in self.blocs):
                        continue
                    c = couleur(*p) if callable(couleur) else couleur
                    if c:
                        self.blocs[(i, j, k)] = (os, c)

    def bulle(self, os, centre, rayons, couleur, exposant=2.4, **kw):
        cx, cy, cz = centre
        rx, ry, rz = rayons
        self.remplir(os, centre, rayons, lambda x, y, z: (
            abs((x - cx) / rx) ** exposant + abs((y - cy) / ry) ** exposant
            + abs((z - cz) / rz) ** exposant) <= 1, couleur, **kw)

    def boite(self, os, mini, maxi, couleur, **kw):
        c = [(a + b) / 2 for a, b in zip(mini, maxi)]
        d = [(b - a) / 2 for a, b in zip(mini, maxi)]
        self.remplir(os, c, d, lambda *p: all(a <= v <= b for a, v, b in zip(mini, p, maxi)), couleur, **kw)

    def tige(self, os, points, rayons, couleur, **kw):
        """Suite de segments arrondis passant par `points`."""
        if not hasattr(rayons, "__len__"):
            rayons = [rayons] * len(points)
        for a, b, ra, rb in zip(points, points[1:], rayons, rayons[1:]):
            a, b = np.array(a, float), np.array(b, float)
            ab = b - a
            l2 = max(ab @ ab, 1e-9)

            def test(x, y, z):
                p = np.array((x, y, z))
                t = min(1, max(0, (p - a) @ ab / l2))
                d = p - (a + ab * t)
                return d @ d <= (ra + (rb - ra) * t) ** 2
            r = max(ra, rb)
            self.remplir(os, (a + b) / 2, abs(ab) / 2 + r, test, couleur, **kw)

    def peindre(self, test, couleur, os=None):
        """Recolore des blocs existants."""
        for (i, j, k), (o, c) in list(self.blocs.items()):
            if (os is None or o == os) and test(i + .5, j + .5, k + .5):
                n = couleur(i + .5, j + .5, k + .5) if callable(couleur) else couleur
                if n:
                    self.blocs[(i, j, k)] = (o, n)

    def surface(self, os, test, couleur, epaisseur=1, dessus=True):
        """Pose une couche (mousse, fleurs) sur le dessus d'une pièce."""
        hauts = {}
        for (i, j, k), (o, _) in self.blocs.items():
            if o == os:
                hauts[(i, j)] = max(hauts.get((i, j), -999), k)
        for (i, j), k in hauts.items():
            if test(i + .5, j + .5, k + .5):
                for e in range(epaisseur):
                    c = couleur(i + .5, j + .5, k + 1.5 + e) if callable(couleur) else couleur
                    if c:
                        self.blocs[(i, j, k + 1 + e)] = (os, c)

    def miroir(self, gauche="_G", droite="_D"):
        """Copie le côté droit (x > 0) vers la gauche en changeant l'os."""
        for (i, j, k), (o, c) in list(self.blocs.items()):
            if i >= 0:
                self.blocs[(-1 - i, j, k)] = (o.replace(droite, gauche), c)
            elif (-1 - i, j, k) not in self.blocs:
                del self.blocs[(i, j, k)]
        for o, v in list(self.minces.items()):
            self.minces[o.replace(droite, gauche)] = v

    # -- maillage ----------------------------------------------------------
    def mailler(self, px=4):
        """Renvoie (sommets, faces, uv, os_des_sommets, image, masque_lueur)."""
        pieces = {}
        for p, (o, c) in self.blocs.items():
            pieces.setdefault(o, {})[p] = c
        rects = []
        for os, blocs in pieces.items():
            for axe, sens in DIRECTIONS:
                u, v = [a for a in range(3) if a != axe]
                tranches, caches = {}, {}
                for p in blocs:
                    q = list(p)
                    q[axe] += sens
                    (caches if tuple(q) in blocs else tranches).setdefault(p[axe], set()).add((p[u], p[v]))
                for w, cases in tranches.items():
                    liste = _rectangles(cases)
                    if self.econome:
                        liste = min(liste, _larges(cases, caches.get(w, set())), key=len)
                    rects += [(os, axe, sens, w, r) for r in liste]

        # Rangement des rectangles dans la texture, du plus haut au plus bas.
        rects.sort(key=lambda r: (-r[4][3], -r[4][2]))
        aire = sum((r[4][2] * px + 2) * (r[4][3] * px + 2) for r in rects)
        cote = 128
        while cote * cote < aire * 1.04:
            cote *= 2
        while (places := _ranger(rects, px, cote)) is None:
            cote *= 2

        image = np.zeros((cote, cote, 3))
        masque = np.zeros((cote, cote))
        sommets, faces, uvs, os_s = [], [], [], []
        for (os, axe, sens, w, (a, b, la, lb)), (X, Y) in zip(rects, places):
            u, v = [q for q in range(3) if q != axe]
            blocs = pieces[os]
            tuile = np.zeros((lb * px + 2, la * px + 2, 3))
            mt = np.zeros(tuile.shape[:2])
            for ia in range(la):
                for ib in range(lb):
                    p = [0, 0, 0]
                    p[axe], p[u], p[v] = w, a + ia, b + ib
                    carre, m = self._carreau(blocs, p, axe, sens, u, v, px)
                    tuile[1 + ib * px:1 + (ib + 1) * px, 1 + ia * px:1 + (ia + 1) * px] = carre
                    mt[1 + ib * px:1 + (ib + 1) * px, 1 + ia * px:1 + (ia + 1) * px] = m
            for t in (tuile, mt):  # bordure répétée : pas de filet noir au filtrage
                t[0], t[-1] = t[1], t[-2]
                t[:, 0], t[:, -1] = t[:, 1], t[:, -2]
            image[Y:Y + tuile.shape[0], X:X + tuile.shape[1]] = tuile
            masque[Y:Y + tuile.shape[0], X:X + tuile.shape[1]] = mt

            niveau = w + (1 if sens > 0 else 0)
            coins = [(a, b), (a + la, b), (a + la, b + lb), (a, b + lb)]
            cuv = [(X + 1, Y + 1), (X + 1 + la * px, Y + 1),
                   (X + 1 + la * px, Y + 1 + lb * px), (X + 1, Y + 1 + lb * px)]
            if (sens > 0) == (axe == 1):  # orientation vers l'extérieur
                coins.reverse()
                cuv.reverse()
            debut = len(sommets)
            for ca, cb in coins:
                s = [0, 0, 0]
                s[axe], s[u], s[v] = niveau, ca, cb
                if os in self.minces:
                    ax, ep, centre = self.minces[os]
                    s[ax] = centre + (s[ax] - centre) * ep
                sommets.append(s)
                os_s.append(os)
            faces.append(tuple(range(debut, debut + 4)))
            uvs.append([(x / cote, y / cote) for x, y in cuv])
        return np.array(sommets, float), faces, uvs, os_s, image, masque

    def _carreau(self, blocs, p, axe, sens, u, v, px):
        nom = blocs[tuple(p)]
        lueur = nom.startswith("lueur")
        teinte = 1 + (bruit(*p, 7) - .5) * (.06 if lueur else .15)
        c = np.clip(self.palette[nom] * teinte, 0, 1)
        carre = np.tile(c, (px, px, 1))
        if not lueur:
            for d, s, bord in ((u, -1, np.s_[:, 0]), (u, 1, np.s_[:, -1]),
                               (v, -1, np.s_[0]), (v, 1, np.s_[-1])):
                q = list(p)
                q[d] += s
                devant = list(q)
                devant[axe] += sens
                if tuple(devant) in blocs:      # creux : ombre douce
                    carre[bord] = carre[bord] * .74
                elif tuple(q) not in blocs:     # arête : reflet clair
                    carre[bord] = np.clip(carre[bord] * 1.16 + .035, 0, 1)
        return carre, float(lueur)


def _rectangles(cases):
    """Regroupe des cases en grands rectangles (moins de triangles)."""
    cases = set(cases)
    res = []
    for a, b in sorted(cases):
        if (a, b) not in cases:
            continue
        la = 1
        while (a + la, b) in cases:
            la += 1
        lb = 1
        while all((a + i, b + lb) in cases for i in range(la)):
            lb += 1
        for i in range(la):
            for j in range(lb):
                cases.discard((a + i, b + j))
        res.append((a, b, la, lb))
    return res


def _larges(cases, caches):
    """Comme _rectangles, mais on peut recouvrir les cases cachées par un bloc : personne ne les voit."""
    reste, res = set(cases), []
    for a, b in sorted(cases):
        if (a, b) not in reste:
            continue
        mieux = None
        for ordre in ((0, 1), (1, 0)):
            mini, maxi = [a, b], [a, b]
            for axe in ordre:
                autre = 1 - axe
                for sens in (1, -1):
                    vide = 0
                    m0, m1 = mini[:], maxi[:]
                    while vide < 5:
                        w = m1[axe] + 1 if sens > 0 else m0[axe] - 1
                        ligne = [(w, k) if axe == 0 else (k, w) for k in range(mini[autre], maxi[autre] + 1)]
                        if not all(c in reste or c in caches for c in ligne):
                            break
                        if sens > 0:
                            m1[axe] = w
                        else:
                            m0[axe] = w
                        if any(c in reste for c in ligne):
                            mini[axe], maxi[axe], vide = m0[axe], m1[axe], 0
                        else:
                            vide += 1
            dedans = {(i, j) for i in range(mini[0], maxi[0] + 1) for j in range(mini[1], maxi[1] + 1)} & reste
            if mieux is None or len(dedans) > len(mieux[1]):
                mieux = ((mini[0], mini[1], maxi[0] - mini[0] + 1, maxi[1] - mini[1] + 1), dedans)
        res.append(mieux[0])
        reste -= mieux[1]
    return res


def _ranger(rects, px, cote):
    x = y = h = 0
    places = []
    for r in rects:
        l, t = r[4][2] * px + 2, r[4][3] * px + 2
        if x + l > cote:
            x, y, h = 0, y + h, 0
        if l > cote or y + t > cote:
            return None
        places.append((x, y))
        x += l
        h = max(h, t)
    return places
