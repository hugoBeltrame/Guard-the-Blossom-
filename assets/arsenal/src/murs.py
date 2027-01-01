"""Murs, portes et portails, chacun en trois niveaux : bois, pierre, puis sakura.

Tout se pose sur une grille de 8 studs (20 blocs de 0,4) : les pièces se touchent
bord à bord. La face extérieure, côté insectes, regarde +Y. Le sol est à z = 0.
Un mur est découpé en morceaux (`Bloc_...`) qui montent, tremblent et tombent séparément.
"""
import math

from base import Objet, bambou, bois, bruit, corde, lianes, melange, or_, pierre, rose, violet

T = .4
L = 10          # demi-largeur d'un module
LISIERE = 4     # largeur d'un rondin ou d'un morceau


class Mur(Objet):
    def __init__(self, niveau, demi=L, haut=20):
        super().__init__(T)
        self.n, self.demi, self.haut = niveau, demi, haut
        self.joint("Mur", "Racine", (0, 0, 0))

    def bloc(self, x, z):
        """Os du morceau qui contient ce point."""
        c = int((x + self.demi) // LISIERE)
        r = 0 if z < self.haut * .5 else 1
        nom = f"Bloc_{c + 1}_{r + 1}"
        if nom not in self.os:
            self.joint(nom, "Mur", (-self.demi + LISIERE * (c + .5), 0, r * self.haut * .5))
        return nom

    def tous_blocs(self):
        """Crée les morceaux dans un ordre fixe : même squelette aux trois niveaux."""
        for c in range(int(2 * self.demi // LISIERE)):
            for z in (0, self.haut * .8):
                self.bloc(-self.demi + LISIERE * (c + .5), z)

    def poser(self, x, y, z, couleur):
        i, j, k = math.floor(x), math.floor(y), math.floor(z)
        if couleur:
            self.blocs[(i, j, k)] = (self.bloc(i + .5, k + .5), couleur)

    def pave(self, mini, maxi, couleur):
        for i in range(mini[0], maxi[0]):
            for j in range(mini[1], maxi[1]):
                for k in range(mini[2], maxi[2]):
                    self.poser(i, j, k, couleur(i + .5, j + .5, k + .5) if callable(couleur) else couleur)

    # -- les trois matières --------------------------------------------------
    def plein(self, haut=None, x0=None, x1=None, pointes=True):
        haut = haut or self.haut
        x0, x1 = -self.demi if x0 is None else x0, self.demi if x1 is None else x1
        (self._bois, self._pierre, self._sakura)[self.n](x0, x1, haut, pointes)

    def _bois(self, x0, x1, haut, pointes):
        for i in range(x0, x1):
            c = (i + self.demi) // 4
            u = (i + self.demi) % 4
            sommet = haut + (int(bruit(c, 0, 0, 3) * 3) if pointes else 0)
            for j in range(-2, 2):
                coin = u in (0, 3) and j in (-2, 1)
                if coin:
                    continue
                for k in range(sommet):
                    if pointes and k >= sommet - 2 and (u in (0, 3) or j in (-2, 1)):
                        continue
                    n = bruit(i, j, k // 5, 11 + c)
                    col = "coupe" if pointes and k >= sommet - 2 else ("bois", "bois_c", "bois", "bois_s")[int(n * 3.99)]
                    if c % 2 and col != "coupe":
                        col = {"bois": "bois_s", "bois_c": "bois", "bois_s": "ecorce"}[col]
                    self.poser(i, j, k, col)
        for z in (3, haut - 6):
            for k in (z, z + 1):
                for i in range(x0, x1):
                    for j in (-3, 2):
                        self.poser(i, j, k, "corde" if (i + k) % 3 else "corde_s")
        for i in range(x0, x1):        # mousse et herbes au pied
            for j in (-3, 2):
                h = int(bruit(i, j, 0, 6) * 3.4)
                for k in range(h):
                    self.poser(i, j, k, "mousse" if k == h - 1 else "mousse_s")

    def _pierre(self, x0, x1, haut, pointes):
        for k in range(haut):
            r = k // 4
            for i in range(x0, x1):
                dec = i + self.demi + (3 if r % 2 else 0)
                b, u = dec // 7, dec % 7
                joint = k % 4 == 3 or u == 6
                saille = bruit(b, r, 0, 17) > .72
                for j in range(-3, 3):
                    face = j in (-3, 2)
                    if face and joint:
                        continue
                    if joint:
                        col = "pierre_s"
                    else:
                        t = bruit(b, r, 1, 19)
                        col = "pierre_c" if t > .66 else ("pierre" if t > .2 else "pierre_s")
                        if bruit(i, j, k, 23) > .9:
                            col = "mousse_s" if k < 7 else "pierre_c"
                    self.poser(i, j, k, col)
                if saille and not joint and 0 < u < 5 and k % 4 in (0, 1, 2):
                    self.poser(i, 3, k, "pierre_c" if k % 4 == 2 else "pierre")
        if pointes:                    # créneaux coiffés d'herbe
            for i in range(x0, x1):
                cren = ((i + self.demi) // 4) % 2 == 0
                h = haut + (3 if cren else 0)
                for j in range(-3, 3):
                    for k in range(haut, h):
                        self.poser(i, j, k, pierre(i, j, k))
                    self.poser(i, j, h, "mousse" if bruit(i, j, 0, 5) > .3 else "mousse_s")
                for j in (-4, 3):
                    g = int(bruit(i, j, 1, 5) * 3.2)
                    for k in range(h - g + 1, h + 1):
                        self.poser(i, j, k, "mousse" if k > h - 1 else "mousse_s")
            for n, x in enumerate(range(x0 + 2, x1 - 1, 6)):
                for k in range(int(5 + 6 * bruit(x, 0, 0, 8))):
                    self.poser(x, 3, haut - 1 - k, "feuille" if k % 3 else "feuille_c")
                    if k % 3 == 1:
                        self.poser(x + (1 if k % 2 else -1), 3, haut - 1 - k, "mousse")

    def _sakura(self, x0, x1, haut, pointes):
        poteaux = {x0, x0 + 1, x1 - 1, x1 - 2}
        for k in range(haut):
            for i in range(x0, x1):
                for j in range(-2, 2):
                    if k < 3:
                        for jj in ((j,) if -2 < j < 1 else (j, j - 1 if j < 0 else j + 1)):
                            self.poser(i, jj, k, pierre(i, jj, k))
                    elif i in poteaux or k in (3, 4, haut - 2, haut - 1) or (haut > 14 and k in (haut // 2 + 1, haut // 2 + 2)):
                        for jj in ((j,) if -2 < j < 1 else (j, j - 1 if j < 0 else j + 1)):
                            self.poser(i, jj, k, "rouge_s" if bruit(i, jj // 2, k // 3, 2) > .75 else "rouge")
                    elif -2 <= j < 2:
                        croix = (i + self.demi) % 5 == 2 or (k % 5 == 0)
                        if j in (-1, 0):
                            self.poser(i, j, k, "lueur_rose_c" if bruit(i, 0, k, 9) > .8 else "lueur_rose")
                        elif croix:
                            self.poser(i, j, k, "tuile")
        for x in (x0, x1 - 2):         # ferrures dorées
            for k in (haut - 3, 5):
                for i in (x, x + 1):
                    for j in (-3, 2):
                        self.poser(i, j, k, "or")
        if pointes:                    # petit toit de tuiles
            for i in range(x0, x1):
                for e, (l, h) in enumerate(((5, haut), (4, haut + 1), (2, haut + 2))):
                    for j in range(-l, l):
                        bord = j in (-l, l - 1) and e == 0
                        self.poser(i, j, h, "or" if bord and i % 4 == 1 else ("tuile_c" if i % 4 == 1 else "tuile"))
                if bruit(i, 0, 0, 33) > .35:
                    self.poser(i, int(bruit(i, 1, 0, 3) * 4) - 2, haut + 3, rose(i, 0, 0))
            m = (x0 + x1) // 2
            self.fleur(self.bloc(m, haut - 1), (m, 3, haut - 1), 1, 1, True)

    # -- ouvertures ----------------------------------------------------------
    def cadre(self, x0, x1, z0, z1, ep=1):
        """Encadrement autour d'un trou."""
        y = 4 if self.n else 3
        c = {0: bois(2, True), 1: melange(("pierre_s", "pierre")), 2: or_}[self.n]
        for i in range(x0 - ep, x1 + ep):
            for k in range(z0 - (ep if z0 else 0), z1 + ep):
                if not (x0 <= i < x1 and z0 <= k < z1):
                    for j in range(-y, y):
                        self.poser(i, j, k, c(i, j, k))

    def vantail(self, os, x0, x1, z0, z1, poignee):
        """Battant de porte, plus mince que le mur."""
        for i in range(x0, x1):
            for k in range(z0, z1):
                bord = i in (x0, x1 - 1) or k in (z0, z1 - 1)
                barre = z1 - z0 > 8 and k in (z0 + 3, z0 + 4, z1 - 4, z1 - 5)
                for j in range(-1, 1):
                    if self.n == 0:
                        c = "bambou_s" if (i - x0) % 3 == 2 else bambou(2, 6, i * 2)(i, j, k)
                    elif self.n == 1:
                        c = "ecorce" if (i - x0) % 3 == 2 else bois(2)(i, j, k)
                    else:
                        c = "rouge" if bord else ("tuile" if (i - x0) % 4 == 3 or (k - z0) % 5 == 4 else "lueur_rose_c")
                    self.blocs[(i, j, k)] = (os, c)
                if barre:
                    for j in (-2, 1):
                        self.blocs[(i, j, k)] = (os, corde()(i, j, k) if self.n == 0 else ("pierre_c" if self.n == 1 else or_(i, j, k)))
        for j in (-2, 1):
            for k in range((z0 + z1) // 2 - 1, (z0 + z1) // 2 + 1):
                self.blocs[(poignee, j, k)] = (os, "or" if self.n else "bois_s")


def mur(n):
    m = Mur(n)
    m.tous_blocs()
    m.plein()
    if n == 0:
        m.fleur(m.bloc(-6, 12), (-5, 2, 11), 1, 1)
        m.fleur(m.bloc(5, 7), (5, 2, 7), 1, 1)
    return m


def muret(n):
    m = Mur(n, haut=9)
    m.tous_blocs()
    m.plein()
    return m


def meurtriere(n):
    m = Mur(n)
    m.tous_blocs()
    m.plein()
    m.creuser((-4, -9, 9), (4, 9, 15))
    m.cadre(-4, 4, 9, 15)
    for s, os in ((1, "Volet_D"), (-1, "Volet_G")):
        m.joint(os, "Mur", (s * 4, 0, 12))
        a, b = (0, 4) if s > 0 else (-4, 0)
        m.vantail(os, a, b, 9, 15, 0 if s > 0 else -1)
    m.infos["battants"] = {"Volet_D": 1, "Volet_G": -1}
    return m


def mur_porte(n):
    m = Mur(n, haut=22)
    m.tous_blocs()
    m.plein()
    m.creuser((-6, -9, 0), (6, 9, 16))
    m.cadre(-6, 6, 0, 16, 2)
    m.joint("Porte", "Mur", (-6, 0, 0))
    m.vantail("Porte", -6, 6, 0, 16, 4)
    if n < 2:
        m.fleur(m.bloc(0, 17), (0, 3 if n == 0 else 4, 17), 1, 1, True)
    lanternes(m, ((-8, 13), (8, 13)))
    m.infos["battants"] = {"Porte": -1}
    return m


def lanternes(m, places, y=4):
    for x, z in places:
        for k in range(-2, 3):
            for i in range(-1, 1):
                for j in range(0, 2):
                    m.blocs[(x + i, y + j, z + k)] = (m.bloc(x, z), "tuile" if abs(k) == 2 else "lueur_or")


def portail(n):
    """Double porte sur trois modules, sous un grand torii."""
    m = Mur(n, demi=30, haut=30)
    m.tous_blocs()
    for a, b in ((-30, -14), (14, 30)):
        m.plein(20, a, b)
    montant = {0: bois(2, True), 1: pierre, 2: melange(("rouge", "rouge", "rouge_s"))}[n]
    linteau = {0: bois(0), 1: melange(("rouge", "rouge_c", "rouge")), 2: melange(("tuile", "tuile_c", "tuile"))}[n]
    for s in (-1, 1):
        for i in range(-3, 3):
            for j in range(-3, 3):
                if abs(i + .5) + abs(j + .5) < 5:
                    for k in range(34):
                        base = k < 4
                        m.poser(s * 13 + i, j, k, "tuile" if base else montant(i, j, k))
        if n:
            m.pave((s * 13 - 4, -4, 0), (s * 13 + 4, 4, 3), pierre)
    m.pave((-20, -2, 27), (20, 2, 30), linteau)
    for i in range(-24, 24):           # poutre du haut, relevée aux bouts
        h = 34 + int((abs(i + .5) / 24) ** 4 * 4)
        for j in range(-4, 4):
            for k in range(3):
                m.poser(i, j, h + k, ("or" if i in (-24, 23) else ("tuile" if n else "bois_s")) if k == 2 else linteau(i, j, k))
        if n == 0 and bruit(i, 0, 0, 4) > .3 or n == 2 and bruit(i, 0, 0, 4) > .5:
            m.poser(i, int(bruit(i, 2, 0) * 6) - 3, h + 3, lianes(i, 0, 0) if n == 0 else rose(i, 0, 0))
    m.pave((-3, -3, 30), (3, 3, 35), "or" if n else "bois_c")
    m.fleur(m.bloc(0, 32), (0, 3, 32), 1, 1, True)
    for i in range(-11, 11):           # corde sacrée
        z = 26 - int(3 * (1 - (i / 11) ** 2))
        for k in (0, 1):
            m.poser(i, 2, z + k, "corde" if (i + k) % 3 else "corde_s")
        if i % 6 == 0:
            for k in range(4):
                m.poser(i + (k % 2), 2, z - 1 - k, "blanc")
    lanternes(m, ((-13, 18), (13, 18)), 3)
    for s, os in ((-1, "Porte_G"), (1, "Porte_D")):
        m.joint(os, "Mur", (s * 10, 0, 0))
        a, b = (-10, 0) if s < 0 else (0, 10)
        m.vantail(os, a, b, 0, 22, -2 if s < 0 else 1)
    m.infos["battants"] = {"Porte_G": -1, "Porte_D": 1}
    return m


def pilier(n):
    """Poteau d'angle ou de jonction, avec sa lanterne."""
    m = Mur(n, demi=4, haut=24)
    m.tous_blocs()
    c = {0: bois(2), 1: pierre, 2: melange(("rouge", "rouge", "rouge_s"))}[n]
    m.pave((-4, -4, 0), (4, 4, 3), pierre if n else "bois_s")
    m.pave((-3, -3, 3), (3, 3, 22), c)
    for z in (6, 17):
        m.pave((-4, -4, z), (4, 4, z + 2), {0: corde(), 1: melange(("pierre_c", "pierre")), 2: or_}[n])
    m.pave((-4, -4, 22), (4, 4, 24), {0: "bois_s", 1: "mousse", 2: "tuile"}[n])
    la = m.joint("Lanterne", "Mur", (0, 0, 24))
    m.boite(la, (-2, -2, 24), (2, 2, 28), "lueur_rose" if n == 2 else "lueur_or")
    for a in (-2, 1):
        for b in (-2, 1):
            m.boite(la, (a, b, 24), (a + 1, b + 1, 28), "tuile" if n else "bois_s")
    m.boite(la, (-3, -3, 28), (3, 3, 29), "tuile" if n else "bois")
    m.boite(la, (-2, -2, 29), (2, 2, 30), "tuile_c" if n else "bois_c")
    m.boite(la, (-1, -1, 30), (1, 1, 31), "or")
    for i in range(-4, 4):
        for j in range(-4, 4):
            if max(abs(i + .5), abs(j + .5)) > 3 and bruit(i, j, 0, 6) > .4:
                m.poser(i, j, 3, "petale" if n == 2 else "mousse")
    return m


def rempart(n):
    """Mur avec un chemin de ronde côté sakura : on monte dessus pour tirer."""
    m = Mur(n, haut=20)
    m.tous_blocs()
    m.plein()
    sol = {0: bois(0), 1: melange(("pierre_c", "pierre")), 2: bois(0, True)}[n]
    m.pave((-10, -10, 12), (10, -2, 14), sol)
    for x in (-9, 7):
        m.pave((x, -10, 0), (x + 2, -8, 12), {0: bois(2, True), 1: pierre, 2: melange(("rouge", "rouge_s"))}[n])
        for k in range(5):
            m.pave((x, -8 + k, 7 + k), (x + 2, -6 + k, 8 + k), {0: "bois_s", 1: "pierre_s", 2: "rouge_s"}[n])
    return m


def escalier(n):
    """Monte au chemin de ronde, à poser derrière un rempart sur la case suivante de la grille."""
    m = Mur(n, haut=14)
    m.tous_blocs()
    c = {0: bois(0), 1: melange(("pierre", "pierre_c")), 2: bois(0, True)}[n]
    cote = {0: bois(1, True), 1: pierre, 2: melange(("rouge", "rouge_s"))}[n]
    for k in range(7):
        y, y2 = max(-10, -11 + k * 3), -8 + k * 3
        m.pave((-8, y, 2 * k), (8, y2, 2 * k + 2), c)
        for x in (-10, 8):
            m.pave((x, y, 0), (x + 2, y2, 2 * k + 4), cote)
            if n != 1 or k % 2:
                m.pave((x, y, 2 * k + 4), (x + 2, y2, 2 * k + 5), {0: "mousse", 1: "mousse", 2: "or"}[n])
    return m


def socle(n):
    """Plateforme de 8 × 8 studs pour poser une tourelle en hauteur."""
    m = Mur(n, haut=12)
    m.tous_blocs()
    pied = {0: bois(2, True), 1: pierre, 2: melange(("rouge", "rouge_s"))}[n]
    for x in (-9, 5):
        for y in (-9, 5):
            m.pave((x, y, 0), (x + 4, y + 4, 9), pied)
    for s in (-9, 7):
        m.pave((-7, s, 4), (7, s + 2, 6), corde(0) if n == 0 else pied)
        m.pave((s, -7, 4), (s + 2, 7, 6), corde(0) if n == 0 else pied)
    m.pave((-10, -10, 9), (10, 10, 11), {0: bois(0), 1: melange(("pierre_c", "pierre")), 2: bois(0, True)}[n])
    for i in range(-10, 10):
        for j in range(-10, 10):
            if max(abs(i + .5), abs(j + .5)) > 9:
                m.poser(i, j, 11, {0: "bois_s", 1: "mousse", 2: "or" if (i + j) % 5 == 0 else "rouge"}[n])
                if n == 1 and bruit(i, j, 0) > .5:
                    m.poser(i, j, 10, "mousse_s")
    return m


NIVEAUX = ("Bois", "Pierre", "Sakura")
MURS = {nom: (f, [nom + n for n in NIVEAUX]) for nom, f in {
    "Mur": mur, "Muret": muret, "Meurtriere": meurtriere, "MurPorte": mur_porte, "Portail": portail,
    "Pilier": pilier, "Rempart": rempart, "Escalier": escalier, "Socle": socle}.items()}
