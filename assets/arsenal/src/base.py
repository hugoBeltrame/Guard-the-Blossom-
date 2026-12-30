"""Base commune de l'arsenal : palette, matières et petits décors en blocs.

Le moteur voxel est celui des insectes (assets/insectes/src/voxel.py).
Unités : 1 = un bloc, `taille` donne sa dimension en studs.
Avant vers +Y, droite vers +X, haut vers +Z.
"""
import math
import sys
from pathlib import Path

sys.path.append(str(Path(__file__).resolve().parents[2] / "insectes" / "src"))
from voxel import Modele, bruit  # noqa: E402

PALETTE = {
    "bois": "#8c4f2b", "bois_c": "#a9653a", "bois_s": "#5f3120", "ecorce": "#4a2620", "coupe": "#e2b07a",
    "bambou": "#8fcf3c", "bambou_c": "#b9e65a", "bambou_s": "#5f9a2a",
    "corde": "#e6c07a", "corde_s": "#b98a48",
    "pierre": "#8f88a8", "pierre_c": "#b1abc7", "pierre_s": "#665f7d",
    "mousse": "#6fd12c", "mousse_s": "#46a51f", "feuille": "#3f9a2a", "feuille_c": "#7ad13a", "feuille_s": "#28701f",
    "petale": "#ff9fe0", "petale_c": "#ffd0f3", "petale_s": "#d768c4", "coeur": "#ffe36b",
    "rouge": "#d8322f", "rouge_c": "#f0554a", "rouge_s": "#9c1f2a",
    "or": "#f6b93b", "or_c": "#ffdf7a", "or_s": "#b97a1f", "tuile": "#2c2442", "tuile_c": "#4a3d70",
    "violet": "#6a3fb0", "violet_c": "#9568dd", "violet_s": "#43257a",
    "ivoire": "#f6ecd2", "ivoire_s": "#d9c08f", "noir": "#2b1a26", "blanc": "#ffffff",
    "jade": "#2f8f6b", "jade_c": "#4fc08e", "jade_s": "#1f6350",
    "champi": "#e23b3b", "champi_c": "#fff1dc", "champi_s": "#a82430", "miel": "#ffb01f", "miel_s": "#d97d12",
    "peau": "#ffcf9e", "haut": "#7a4fd0", "bas": "#3b2a6b",
    # Matières des tourelles améliorées
    "encre": "#1f1933", "encre_c": "#372c57", "encre_s": "#130f22",
    "laque": "#b8222e", "laque_c": "#dd4a43", "laque_s": "#7f1627",
    "braise": "#f2702a", "braise_c": "#ffb24a", "braise_s": "#c23f1c",
    "cyan": "#62d4e8", "cyan_c": "#c2f3fb", "cyan_s": "#3096c4",
    "venin": "#93d63d", "venin_c": "#cdf27c", "venin_s": "#579424",
    "nuit": "#332b7d", "nuit_c": "#5a4fb8", "nuit_s": "#1f1955",
    "neige": "#efe9f7", "neige_c": "#ffffff", "neige_s": "#c9c0e0",
    "acier": "#7f8aac", "acier_c": "#bac4e0", "acier_s": "#505a7a",
    "lilas": "#b98ae8", "lilas_c": "#dcc0fa", "lilas_s": "#8a5bc4",
    # Les noms en "lueur" brillent la nuit.
    "lueur_rose": "#ff8cf0", "lueur_rose_c": "#ffd2fb", "lueur_or": "#ffd84a", "lueur_cyan": "#6ff2ff",
    "lueur_vert": "#a8ff4a", "lueur_violet": "#c07bff", "lueur_braise": "#ff7a2a",
}


class Objet(Modele):
    def __init__(self, taille):
        super().__init__(PALETTE)
        self.taille = taille
        self.os = {"Racine": (None, (0, 0, 0))}
        self.pattes = {}
        self.infos = {}          # réglages utiles aux animations

    def joint(self, nom, parent, tete):
        self.os[nom] = (parent, tuple(float(v) for v in tete))
        return nom

    # -- formes ------------------------------------------------------------
    def plaque(self, os, contour, couleur, demi=1.0, axe=0, centre=0.0):
        """Silhouette dessinée dans un plan, avec une épaisseur le long de `axe`."""
        u, v = [a for a in range(3) if a != axe]
        us, vs = [p[0] for p in contour], [p[1] for p in contour]
        c, d = [0, 0, 0], [0, 0, 0]
        c[axe], d[axe] = centre, demi
        c[u], d[u] = (min(us) + max(us)) / 2, (max(us) - min(us)) / 2
        c[v], d[v] = (min(vs) + max(vs)) / 2, (max(vs) - min(vs)) / 2
        self.remplir(os, c, d, lambda *p: abs(p[axe] - centre) < demi and dedans(p[u], p[v], contour), couleur)

    def cylindre(self, os, bas, haut, rayon, couleur, axe=2, centre=(0, 0), rayon2=None):
        """Cylindre droit (ou cône tronqué) le long d'un axe."""
        u, v = [a for a in range(3) if a != axe]
        r2 = rayon if rayon2 is None else rayon2
        c, d = [0, 0, 0], [0, 0, 0]
        c[axe], d[axe] = (bas + haut) / 2, (haut - bas) / 2
        c[u], c[v] = centre
        d[u] = d[v] = max(rayon, r2)

        def test(*p):
            if not bas <= p[axe] <= haut:
                return False
            r = rayon + (r2 - rayon) * (p[axe] - bas) / (haut - bas)
            return math.hypot(p[u] - centre[0], p[v] - centre[1]) <= r
        self.remplir(os, c, d, test, couleur)

    def creuser(self, mini, maxi):
        for p in [p for p in self.blocs if all(a <= v + .5 <= b for a, v, b in zip(mini, p, maxi))]:
            del self.blocs[p]

    # -- décors ------------------------------------------------------------
    def fleur(self, os, centre, axe=1, sens=1, grande=False, teinte="petale", coeur="coeur"):
        """Fleur de cerisier posée à plat sur une face."""
        u, v = [a for a in range(3) if a != axe]
        c = [math.floor(k) for k in centre]
        motif = [(0, 0)] + [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if grande:
            motif += [(2, 0), (-2, 0), (0, 2), (0, -2), (1, 1), (-1, 1), (1, -1), (-1, -1), (2, 1), (-2, 1), (1, -2), (-1, -2)]
        for n, (a, b) in enumerate(motif):
            p = list(c)
            p[u] += a
            p[v] += b
            self.blocs[tuple(p)] = (os, coeur if n == 0 else (teinte + "_c" if (a + b) % 2 and grande else teinte))
        if grande:
            p = list(c)
            p[axe] += sens
            self.blocs[tuple(p)] = (os, coeur)

    def touffe(self, os, centre, rayons, noms=("feuille", "feuille_c", "mousse"), trous=.12, **kw):
        """Boule de feuillage irrégulière."""
        self.bulle(os, centre, rayons, lambda x, y, z: None if bruit(x // 1, y // 1, z // 1, 5) < trous
                   else melange(noms, 3)(x, y, z), **kw)

    def liane(self, os, x, y, haut, long, nom="feuille"):
        """Liane qui pend, une feuille sur deux dépasse."""
        for k in range(long):
            z = math.floor(haut) - k
            self.blocs[(math.floor(x), math.floor(y), z)] = (os, nom if k % 3 else "feuille_c")
            if k % 3 == 1:
                self.blocs[(math.floor(x) + (1 if k % 2 else -1), math.floor(y), z)] = (os, "mousse")


def dedans(x, y, poly):
    ok = False
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            ok = not ok
    return ok


def melange(noms, graine=0):
    """Couleur tirée au hasard (stable) dans une liste, bloc par bloc."""
    return lambda x, y, z: noms[min(len(noms) - 1, int(bruit(x // 1, y // 1, z // 1, graine) * len(noms)))]


def bois(axe=2, sombre=False):
    """Bois avec des veines le long de `axe`."""
    noms = ("bois_s", "ecorce", "bois_s", "bois") if sombre else ("bois", "bois_c", "bois", "bois_s")
    u, v = [a for a in range(3) if a != axe]
    return lambda *p: noms[int(bruit(p[u] // 1, p[v] // 1, p[axe] // 4, 11) * 3.999)]


def bambou(axe=2, pas=7, dec=0):
    """Bambou avec un noeud foncé tous les `pas` blocs."""
    return lambda *p: "bambou_s" if int(p[axe] + 700 + dec) % pas == 0 else (
        "bambou_c" if (int(p[axe] + 700 + dec) % pas == 1 or bruit(p[0] // 1, p[1] // 1, p[2] // 3, 4) > .72) else "bambou")


def corde(axe=2):
    return lambda *p: "corde" if int(sum(p) + 300) % 3 else "corde_s"


pierre = melange(("pierre", "pierre_c", "pierre", "pierre_s", "pierre"), 21)
or_ = melange(("or", "or", "or_c", "or_s"), 8)
lianes = melange(("feuille", "feuille_c", "feuille", "feuille_s"), 9)
rose = melange(("petale", "petale_c", "petale", "petale_s"), 12)
violet = melange(("violet", "violet_c", "violet", "violet_s"), 13)
jade = melange(("jade", "jade_c", "jade", "jade_s"), 14)
