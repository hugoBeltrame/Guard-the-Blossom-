"""Le lobby : une petite ile volante avec quatre cercles de groupe, le cercle du tuto et un grand cerisier.

    python lobby.py [dossier]      # lobby.blend, export/5_lobby.glb et LobbyData.luau

L'avant du lobby (l'arrivee des joueurs) est vers -Y. Unites : studs.
"""
import math
import os
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import flora as F
import props as P
import terrain as T
from meshkit import Geo, greedy, noise

R = 60                      # rayon de l'ile
CELL = 2
TERRASSE = 4                # hauteur de la terrasse du fond
DEPART = (0, -46)
CERCLES = [(-37, -14), (37, -14), (-31, 17), (31, 17)]
TUTO = (0, 33)
ARBRE = (0, 49)
ETANG = (0, -27, 17, 8)     # centre et demi-axes
CENTRE_ROBLOX = (0, 120, 1500)   # loin de la map, qui est autour de (0, 0, 0)


def rayon_bord(a):
    return R + 1.6 * np.sin(a * 5 + 1) + 1.2 * np.sin(a * 9)


def seg(x, y, a, b):
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / (d @ d), 0, 1)
    return np.hypot(x - a[0] - t * d[0], y - a[1] - t * d[1])


def sol(x, y):
    """hauteur et matiere (0 rien, 1 herbe, 2 herbe sombre, 3 pave, 4 terre, 5 fond de l'etang)"""
    r, a = np.hypot(x, y), np.arctan2(y, x)
    m = np.where(noise(x / 11, y / 11, 0, 5) > .52, 2, 1)
    haut = (np.abs(x) < 26) & (y > 25)                     # la terrasse
    z = np.where(haut, TERRASSE, 0)
    chemin = np.minimum.reduce([seg(x, y, DEPART, (0, 22))] + [seg(x, y, (0, 0), c) for c in CERCLES])
    b = noise(x / 3, y / 3, 0, 8) * 1.2
    m = np.where(chemin < 4.4 + b, 4, m)
    m = np.where(chemin < 3.3, 3, m)
    m = np.where(r < 15 + b, 4, m)
    m = np.where(r < 14, 3, m)
    m = np.where((np.hypot(x - TUTO[0], y - TUTO[1]) < 11) | (haut & (np.abs(x) < 6) & (y < 40)), 3, m)
    m = np.where(np.hypot(x - DEPART[0], y - DEPART[1]) < 7, 3, m)
    e = ((x - ETANG[0]) / ETANG[2]) ** 2 + ((y - ETANG[1]) / ETANG[3]) ** 2
    z = np.where(e < 1, -3, z)
    m = np.where(e < 1, 5, np.where((e < 1.45) & (chemin > 4), 4, m))
    m = np.where(r > rayon_bord(a), 0, m)
    return z, m


CLES = ["Herbe", "HerbeSombre", "Pierre", "Terre", "Sable"]


def terrain():
    n = int((R + 6) / CELL)
    c = (np.arange(-n, n) + .5) * CELL
    X, Y = np.meshgrid(c, c, indexing="ij")
    Z, M = sol(X, Y)
    haut, bas = TERRASSE, -6
    K = np.arange(bas, haut)
    occ = np.zeros((*X.shape, len(K)), int)
    for k, z in enumerate(K):
        dedans = (M > 0) & (z < Z)
        # la couche du dessus prend la matiere ; dessous, de la terre puis de la roche
        occ[..., k] = np.where(dedans, np.where(z == Z - 1, M, np.where(z >= Z - 3, 4, 6)), 0)
    sh = np.clip((noise(X / 7, Y / 7, 0, 3)[..., None] * 3).astype(int) * 2 + np.zeros_like(occ), 0, 7)
    # les paves se distinguent un par un
    pave = (_damier(X, Y) * 2 + 1)[..., None]
    sh = np.where(occ == 3, pave, sh)
    g = Geo()
    g.voxels(CLES + ["RocheOrange"], occ, sh, (CELL, CELL, 1), (-n * CELL, -n * CELL, bas), (.86, .022))
    cols = []
    code = np.where(M > 0, Z + 10, 0).astype(int)
    for i, j, di, dj, k in greedy(code):
        x0, y0 = (i - n) * CELL, (j - n) * CELL
        cols.append((x0 + di * CELL / 2, y0 + dj * CELL / 2, k - 10, di * CELL, dj * CELL))
    return g, cols


def _damier(x, y):
    return ((np.floor(x / 4) * 7 + np.floor(y / 4) * 13) % 3).astype(int)


def dessous():
    """La roche qui pend sous l'ile, et ses lianes."""
    g, vines = T.island(R - 9, 11, big_tree=False)
    g.parts.pop("Herbe", None)
    return g, vines


def grand_cerisier():
    """Un cerisier plus gros que les autres, en etages, avec ses lanternes."""
    s = 1.25
    t = F.trunk([(0, 0, -1), (1.8, .5, 8), (-1.2, 1, 16), (.6, -.4, 24), (0, 0, 31)], 6.4, 3.6, "SakuraBois", seed=5)
    masses = [(0, 0, 36, 11), (13, 3, 28, 8.5), (-13, 2, 29, 9), (4, 12, 30, 9), (-5, -11, 27, 7.5), (8, -10, 31, 7.5),
              (-9, 11, 26, 7.5), (20, 0, 22, 5.6), (-20, 1, 23, 5.8), (0, 0, 43, 7)]
    for x, y, z, r in masses[1:9]:
        t.beam("SakuraBois", (x * .05, y * .05, 15 + z * .15), (x * .5, y * .5, z - 5), 2.6, .9)
        t.beam("SakuraBois", (x * .48, y * .48, z - 5.4), (x * .92, y * .92, z), 1.7, .9)
    for i, (x, y, z, r) in enumerate(masses[1:9]):
        lx, ly, lz = x * .9, y * .9, z - r - 3.5 - i % 3
        t.beam("Corde", (lx, ly, lz), (lx, ly, z - 2), .22, .8)
        t.box("Lumiere", (lx, ly, lz - 1.1), (1.7, 1.7, 2.2), 1, .3)
        for d in (.2, -2.3):
            t.box("BoisSombre", (lx, ly, lz + d), (2.1, 2.1, .45), .9, .1)
    # corde sacree
    for a in np.arange(0, math.tau, math.tau / 14):
        t.box("Corde", (.9 + math.cos(a) * 3.7, .7 + math.sin(a) * 3.7, 9), (1.2, 1.8, 1.4), .9 + .1 * math.sin(a * 7), .3, a)
    F.litter(t, "CerisierRose", 6, 13)
    f = F.blobs(masses, s, ["SakuraClair", "CerisierRose"], 7, .74, .24,
                pick=lambda rel, nz, I, J, K: np.where((rel < -.05) ^ (nz > .74), 2, 1))
    return [("bois", t), ("feuille", f)]


def cercle(porte=True):
    """La dalle ronde d'un cercle ; Roblox ajoute la fleur, qui change de couleur."""
    g = Geo()
    for i in range(40):                                    # marche du bas, puis margelle
        a = i / 40 * math.tau
        g.box("Pierre", (math.cos(a) * 10.4, math.sin(a) * 10.4, .1), (2, 1.75, .6), .78 + .1 * (i % 3), .12, a)
    for i in range(32):
        a = i / 32 * math.tau
        g.box("Pierre", (math.cos(a) * 9.1, math.sin(a) * 9.1, .35), (1.5, 1.85, 1.0), .9 + .05 * (i % 3), .15, a)
    n = 20
    I, J = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
    d = np.hypot(I - 9.5, J - 9.5)
    g.voxels(["Marine"], (d < 9.6).astype(int)[..., None], np.where((I + J) % 2, 3, 5)[..., None], (.95, .95, .6), (-9.5, -9.5, 0), (.8, .04))
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        g.merge(P.stone_lantern()[0][1], (math.cos(a) * 11.6, math.sin(a) * 11.6, 0), a, .72)
    if porte:                                              # le torii, cote exterieur (+Y)
        g.merge(P.torii()[0][1], (0, 11.4, 0), 0, .56)
    return [("bois", g)]


def escalier():
    g = Geo()
    for k in range(4):
        g.box("Pierre", (0, 25 - (3 - k) * 1.8 - .4, (k + 1) / 2 - .5), (13, 2.2, k + 2), .92 + .03 * (k % 2), .15)
    for s in (-1, 1):
        g.box("Pierre", (s * 7.4, 22, 1.6), (1.8, 8, 4.2), .85, .3)
        g.box("Pierre", (s * 7.4, 18.6, 3.9), (2.4, 2.4, .8), 1, .2)
        g.box("Lumiere", (s * 7.4, 18.6, 5), (1.3, 1.3, 1.5), 1, .15)
        g.box("BoisSombre", (s * 7.4, 18.6, 6), (2, 2, .5), 1, .12)
    return g


def pont():
    """Pont bas au-dessus de l'etang."""
    g, n, L = Geo(), 14, 20.0
    z = lambda t: 1.9 * (1 - (2 * t - 1) ** 2)
    cols = []
    for i in range(n):
        t = (i + .5) / n
        y = (t - .5) * L
        g.box("BoisClair", (0, y, z(t) - .1), (8, L / n * .92, .7), .85 + .07 * (i % 3), .12)
        cols.append((0, y, z(t) + .25, 8, L / n))
        for s in (-1, 1):
            g.box("Rouge", (s * 4.1, y, z(t) - .3), (.8, L / n * 1.05, 1.1), .9, .08)
            g.box("Rouge", (s * 4.1, y, z(t) + 2.9), (.6, L / n * 1.05, .6), 1, .08)
            if i % 4 == 0 or i == n - 1:
                g.box("Rouge", (s * 4.1, y, z(t) + 1.6), (.9, .9, 3.8), 1, .12)
                g.box("Or", (s * 4.1, y, z(t) + 3.7), (1.1, 1.1, .6), 1, .15)
    return g, cols


LETTRES = {
    "G": "01110 10001 10000 10111 10001 10001 01110", "U": "10001 10001 10001 10001 10001 10001 01110",
    "A": "01110 10001 10001 11111 10001 10001 10001", "R": "11110 10001 10001 11110 10100 10010 10001",
    "D": "11110 10001 10001 10001 10001 10001 11110", "T": "11111 00100 00100 00100 00100 00100 00100",
    "H": "10001 10001 10001 11111 10001 10001 10001", "E": "11111 10000 10000 11110 10000 10000 11111",
    "B": "11110 10001 10001 11110 10001 10001 11110", "L": "10000 10000 10000 10000 10000 10000 11111",
    "O": "01110 10001 10001 10001 10001 10001 01110", "S": "01111 10000 10000 01110 00001 00001 11110",
    "M": "10001 11011 10101 10101 10001 10001 10001", " ": "00000 " * 7,
}


def mot(texte, cle, pas, fond="Marine"):
    """Un mot en relief, face a -Y, avec un contour sombre ; pose sur z = 0, centre en x."""
    lignes = ["".join(LETTRES[c].split()[i] + "0" for c in texte)[:-1] for i in range(7)]
    p = np.pad(np.array([[int(c) for c in l] for l in lignes[::-1]]).T, 1)
    gros = p.copy()
    for dx in (-1, 0, 1):
        for dz in (-1, 0, 1):
            gros |= np.roll(p, (dx, dz), (0, 1))
    g, L = Geo(), len(p) * pas
    lum = np.tile(np.arange(p.shape[1]), (len(p), 1))
    g.voxels([cle], p[:, None, :], np.clip(lum - 1, 0, 7)[:, None, :], (pas, pas * 1.2, pas), (-L / 2, -pas * 1.2, 0), (.8, .03))
    g.voxels([fond], gros[:, None, :], np.zeros_like(gros)[:, None, :], (pas, pas, pas), (-L / 2, 0, 0), (.9, 0))
    return g


def enseigne():
    """Le grand torii de la terrasse, avec le nom du jeu."""
    g = P.torii()[0][1]
    g.merge(mot("GUARD THE", "Blanc", .5), (0, -.6, 28.2))
    g.merge(mot("BLOSSOM", "SakuraFonce", .8), (0, -.6, 21.8))
    return g


class Lobby:
    def __init__(self):
        self.protos, self.places, self.cols = {}, [], []

    def proto(self, nom, parts):
        self.protos[nom] = parts if isinstance(parts, list) else [("bois", parts)]

    def put(self, nom, x, y, z=None, yaw=0.0, s=1.0, anim=None, bloc=None):
        """bloc : (largeur x, largeur y, hauteur) de la boite de collision, avant rotation"""
        if z is None:
            z = float(sol(np.array(float(x)), np.array(float(y)))[0])
        self.places.append(dict(m=nom, p=(x, y, z), r=yaw, s=s, anim=anim))
        if bloc:
            self.cols.append((x, y, z + bloc[2], bloc[0], bloc[1], bloc[2], yaw))


def build():
    m, rng = Lobby(), np.random.default_rng(12)
    g, cols = terrain()
    m.cols += [(x, y, h, sx, sy, 6, 0) for x, y, h, sx, sy in cols]
    g.merge(escalier())
    m.cols += [(0, 25 - (3 - k) * 1.8 - .4, k + 1, 13, 2.2, 3, 0) for k in range(4)]
    m.cols += [(s * 7.4, 22, 3.7, 1.8, 8, 5, 0) for s in (-1, 1)]
    b, bc = pont()
    g.merge(b, (ETANG[0], ETANG[1], .2))
    m.cols += [(x, y + ETANG[1], h + .2, sx, sy, 1, 0) for x, y, h, sx, sy in bc]
    m.cols += [(s * 4.1, ETANG[1], 6, .8, 20, 6, 0) for s in (-1, 1)]
    m.proto("LobbySol", g)
    m.put("LobbySol", 0, 0, 0)
    d, vines = dessous()
    m.proto("LobbyDessous", d)
    m.put("LobbyDessous", 0, 0, -5)
    for i, (v, p, a) in enumerate(vines):
        m.proto(f"LobbyLiane{i}", [("liane", v)])
        m.put(f"LobbyLiane{i}", p[0], p[1], -1, a, anim=dict(type="balance", amp=3, tours=1, phase=i * .7))
    eau = Geo()
    n = 24
    c = np.arange(-n, n) + .5
    X, Y = np.meshgrid(c, c, indexing="ij")
    e = (X / (ETANG[2] + 1)) ** 2 + (Y / (ETANG[3] + 1)) ** 2 < 1
    eau.voxels(["Eau"], e.astype(int)[..., None], np.zeros(e.shape, int)[..., None], (1, 1, .5), (-n, -n, 0), (1, 0))
    m.proto("LobbyEau", [("eau", eau)])
    m.put("LobbyEau", ETANG[0], ETANG[1], -1.1)

    m.proto("LobbyCercle", cercle())
    m.proto("LobbyCercleTuto", cercle(False))
    for x, y in CERCLES:
        a = math.atan2(-x, y)                              # le torii tourne le dos au bord
        m.put("LobbyCercle", x, y, 0, a)
        for s in (-1, 1):
            q = np.array([s * 5.04, 11.4])
            m.cols.append((x + math.cos(a) * q[0] - math.sin(a) * q[1], y + math.sin(a) * q[0] + math.cos(a) * q[1], 10, 1.6, 1.6, 10, a))
    m.put("LobbyCercleTuto", *TUTO)

    m.proto("LobbyEnseigne", enseigne())
    m.put("LobbyEnseigne", 0, 15.2, 0, s=.92)
    m.cols += [(s * 8.28, 15.2, 16, 2.6, 2.6, 16, 0) for s in (-1, 1)]
    m.proto("LobbyArbre", grand_cerisier())
    m.put("LobbyArbre", *ARBRE, anim=dict(type="feuillage", amp=.7, tours=1, phase=0), bloc=(8, 8, 20))

    vent = lambda k: dict(type="feuillage", amp=1.6, tours=1 + k % 2, phase=k * 1.1)
    m.proto("LobbyCerisierA", F.cherry(21))
    m.proto("LobbyCerisierB", F.cherry(34, "CerisierRose", "SakuraClair"))
    m.proto("LobbyErable", F.round_tree(4))
    m.proto("LobbyBonsai", F.bonsai(8))
    arbres = [("LobbyCerisierA", -52, 3), ("LobbyCerisierB", 52, 3), ("LobbyCerisierB", -18, -46), ("LobbyCerisierA", 19, -46),
              ("LobbyErable", -39.6, 29.7), ("LobbyErable", 39.6, 29.7), ("LobbyBonsai", -19, 47), ("LobbyBonsai", 20, 46),
              ("LobbyBonsai", -36, -37), ("LobbyCerisierA", 37, -37)]
    for k, (nom, x, y) in enumerate(arbres):
        m.put(nom, x, y, None, k * 1.3, .95 + .1 * (k % 3), vent(k), (2.4, 2.4, 9))

    m.proto("LobbyLampadaire", P.lantern_post())
    for x, y, a in ((-9.5, -40, 0), (9.5, -40, math.pi), (-15.5, -6, 0), (15.5, -6, math.pi), (-14, 9, 0), (14, 9, math.pi)):
        m.put("LobbyLampadaire", x, y, None, a, .9, None, (1.4, 1.4, 8))
    m.proto("LobbyLanterne", P.stone_lantern())
    for x, y in ((-13, 28), (13, 28), (-20, -30), (20, -30)):
        m.put("LobbyLanterne", x, y, None, 0, .9, None, (2.8, 2.8, 7))
    m.proto("LobbyRocherA", P.rock(3)); m.proto("LobbyRocherB", P.rock(8))
    m.proto("LobbyBuisson", F.bush(4))
    m.proto("LobbyFleurs", F.tuft(6, ("HerbeSombre", "CerisierRose"), 6))
    m.proto("LobbyHerbes", F.tuft(9, ("HerbeSombre", "Violet"), 6))
    m.proto("LobbyNenuphar", P.lily(3))
    for x, y in ((-10, -26), (-13, -29), (11, -25), (9, -31)):
        m.put("LobbyNenuphar", x, y, -.5, x, .8)
    m.proto("LobbyKoiA", P.koi(1)); m.proto("LobbyKoiB", P.koi(2))
    for k, (x, y) in enumerate(((-9.5, -27), (9.5, -27.5), (-9.5, -27))):
        m.put("LobbyKoi" + "AB"[k % 2], x, y, -.75, 0, .9, dict(type="nage", tours=1 if k % 2 else -1, rayon=2.6 + k * .7, phase=k * 2.2))

    # semis au hasard, jamais sur un chemin ni sur un autre objet
    pris = [(x, y, 13) for x, y in CERCLES] + [(p["p"][0], p["p"][1], 3.2) for p in m.places if p["m"].startswith(("LobbyC", "LobbyE", "LobbyB", "LobbyL"))]
    poses = 0
    while poses < 74:
        a, r = rng.uniform(0, math.tau), math.sqrt(rng.uniform(.04, 1)) * (R - 6)
        x, y = r * math.cos(a), r * math.sin(a)
        z, mat = sol(np.array(x), np.array(y))
        coins = [sol(np.array(x + i * 2.2), np.array(y + j * 2.2)) for i in (-1, 1) for j in (-1, 1)]
        if mat not in (1, 2) or any(q[1] not in (1, 2) or q[0] != z for q in coins) or any(math.hypot(x - i, y - j) < d for i, j, d in pris):
            continue
        nom = ["LobbyFleurs", "LobbyHerbes", "LobbyFleurs", "LobbyBuisson", "LobbyHerbes", "LobbyRocherA", "LobbyFleurs", "LobbyRocherB"][poses % 8]
        roc = nom.startswith("LobbyRocher")
        m.put(nom, x, y, None, rng.uniform(0, 6), rng.uniform(.6, .8) if roc else rng.uniform(.8, 1.15), None, (3, 3, 2) if roc else None)
        pris.append((x, y, 3.4))
        poses += 1

    # la barriere fait le tour, et un mur invisible derriere empeche de tomber
    m.proto("LobbyBarriere", P.fence())
    # un vrai cercle, juste avant le bord le plus creux : les 42 morceaux se touchent
    n, r = 42, 56
    for k in range(n):
        a = k / n * math.tau
        x, y = r * math.cos(a), r * math.sin(a)
        m.put("LobbyBarriere", x, y, None, a + math.pi / 2, 1.03)
        z = m.places[-1]["p"][2]
        m.cols.append((x, y, z + 16, 9, 1, 16, a + math.pi / 2))

    # autour : petites iles et nuages
    for k, (x, y, z, r) in enumerate(((-105, 62, 12, 15), (112, 44, -14, 18), (62, 128, 26, 13), (-60, -118, -26, 12))):
        g, vs = T.island(r, 30 + k)
        for v, p, a in vs[::2]:
            g.merge(v, p, a)
        m.proto(f"LobbyIlot{k}", g)
        m.put(f"LobbyIlot{k}", x, y, z, anim=dict(type="flotte", amp=2.2, tours=1, phase=k * 1.4))
        nom = "LobbyCerisierA" if k % 2 else "LobbyCerisierB"
    for k in range(3):
        m.proto(f"LobbyNuage{k}", P.cloud(40 + k))
    for k in range(13):
        a = k / 13 * math.tau
        r = 120 + 34 * (k % 3)
        m.put(f"LobbyNuage{k % 3}", r * math.cos(a), r * math.sin(a), -46 - 9 * (k % 4), a, 1.5 + .4 * (k % 2),
              dict(type="derive", amp=7, tours=1, phase=k))
    return m


# ---------------------------------------------------------------- sorties
def scene(m, out):
    import bpy
    import build_map as B
    from mathutils import Vector
    from meshkit import rot2
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    ctl = bpy.data.objects.new("CORRUPTION", None); s.collection.objects.link(ctl); ctl["corruption"] = 0.0
    B.corruption_group()
    lib = {}
    for nom, parts in m.protos.items():
        lib[nom] = []
        for role, g in parts:
            v0 = np.concatenate([np.concatenate(p["v"]) for p in g.parts.values()])
            c = (v0.min(0) + v0.max(0)) / 2
            if role == "liane":
                c[2] = v0[:, 2].max()
            for key, v, lo, t, col in g.arrays():
                lib[nom].append((role, c, B.mesh(f"{nom}__{key}__{role}", key, v - c, lo, t, col, origin=c)))
    for i, p in enumerate(m.places):
        for role, c, me in lib[p["m"]]:
            ob = bpy.data.objects.new(f"{me.name}.{i:03d}", me)
            B.collection("Lobby").objects.link(ob)
            ob.location = np.array(p["p"]) + rot2(p["r"]) @ c * p["s"]
            ob.rotation_euler[2] = p["r"]
            ob.scale = [p["s"]] * 3
            if p["anim"]:
                B.animate(ob, p["anim"], role)
    # les fleurs des cercles, posees par le jeu dans Roblox
    f = fleur()
    for nom, (x, y), z in [("F", c, 0) for c in CERCLES] + [("F", TUTO, TERRASSE)]:
        for key, v, lo, t, col in f.arrays():
            ob = bpy.data.objects.new("Fleur", bpy.data.meshes.get("Fleur" + key) or B.mesh("Fleur" + key, key, v, lo, t, col))
            B.collection("Lobby").objects.link(ob); ob.location = (x, y, z + .62)
    B.sky_and_light()
    for nom, (p, t, lens) in {"Cam_Arrivee": ((0, -60, 11), (0, 10, 13), 22), "Cam_Haut": ((-78, -112, 74), (0, 0, 2), 30),
                              "Cam_Cercle": ((10, -30, 10), (-34, -8, 5), 24), "Cam_Terrasse": ((-22, 4, 13), (3, 42, 17), 22),
                              "Cam_Dessus": ((0, -1, 230), (0, 0, 0), 50)}.items():
        c = bpy.data.cameras.new(nom); c.lens = lens; c.clip_end = 3000
        o = bpy.data.objects.new(nom, c); B.collection("Cameras").objects.link(o); o.location = p
        o.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    s.camera = bpy.data.objects["Cam_Arrivee"]
    s.frame_end = B.BOUCLE; s.render.fps = 24
    s.render.engine = "CYCLES"; s.cycles.use_denoising = True; s.cycles.max_bounces = 4
    s.view_settings.view_transform = "Standard"
    s.unit_settings.system = "NONE"
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "lobby.blend"), compress=True)


def fleur():
    g = Geo()
    n, pas = 8, .86
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            r = math.hypot(i, j)
            a = (math.atan2(j, i) + math.pi * .7) % (math.tau / 5) - math.pi / 5
            bord = 8.9 * math.cos(a * 2.05) ** .6 - 1.6 * max(0, 1 - abs(a) / .12)
            if r > bord:
                continue
            k = "Or" if r < 1.5 else "Violet" if r < 3.3 else "CerisierRose"
            g.box(k, (i * pas, j * pas, .06), (pas, pas, .12), 1, .01)
    return g


def exporter(m, out):
    import bpy
    import build_map as B
    from export_roblox import anim, num, rbx, vec
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    ctl = bpy.data.objects.new("CORRUPTION", None); s.collection.objects.link(ctl); ctl["corruption"] = 0.0
    B.corruption_group()
    blanc = bpy.data.materials.new("Blanc_import")
    modeles, k, total, pire = [], 0, 0, 0
    for nom, parts in m.protos.items():
        rows = []
        for role, g in parts:
            v0 = np.concatenate([np.concatenate(p["v"]) for p in g.parts.values()])
            piv = (v0.min(0) + v0.max(0)) / 2
            if role == "liane":
                piv[2] = v0[:, 2].max()
            for key, v, lo, t, col in g.arrays():
                tris = int((t - 2).sum())
                assert tris < 20000, (nom, key, tris)
                total += tris; pire = max(pire, tris)
                c = (v.min(0) + v.max(0)) / 2
                n = f"{nom}__{key}__{role}"
                me = B.mesh(n, key, v - c, lo, t, col)
                me.materials.clear(); me.materials.append(blanc)
                ob = bpy.data.objects.new(n, me); s.collection.objects.link(ob)
                ob.location = (k % 20 * 4, k // 20 * 4, 0); ob.select_set(True); k += 1
                d = v.max(0) - v.min(0)
                rows.append(f'{{"{n}",{vec(rbx(c))},{vec((d[0], d[2], d[1]))},{vec(rbx(piv - c))}}}')
        modeles.append(f'\t{nom} = {{{",".join(rows)}}},')
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, "5_lobby.glb"), export_format="GLB", use_selection=True, export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False, export_texcoords=False)
    print(k, "maillages,", total, "triangles, le plus gros", pire, "|", len(m.places), "placements,", len(m.cols), "collisions")
    o = CENTRE_ROBLOX
    monde = lambda q: vec([a + b for a, b in zip(rbx(q), o)])
    L = ["-- Genere par lobby.py : ne pas modifier a la main.", "local M = {}", f"M.Centre = {vec(o)}",
         f"M.Depart = {monde((*DEPART, 0))}", "M.Cercles = {" + ",".join(monde((*c, 0)) for c in CERCLES) + "}",
         f"M.Tuto = {monde((*TUTO, TERRASSE))}", "M.Modeles = {"] + modeles + ["}", "-- modele, pied, rotation Y, echelle", "M.Placements = {"]
    L += [f'\t{{m="{p["m"]}",p={monde(p["p"])},r={num(p["r"])},s={num(p["s"])}{anim(p["anim"])}}},' for p in m.places]
    L += ["}", "-- boites invisibles : centre, taille, rotation Y", "M.Collisions = {"]
    L += ["\t{%s,%s,%s}," % (monde((x, y, h - e / 2)), vec((sx, e, sy)), num(a)) for x, y, h, sx, sy, e, a in m.cols]
    L += ["}", "return M", ""]
    open(os.path.join(out, "LobbyData.luau"), "w").write("\n".join(L))


if __name__ == "__main__":
    out = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else ".")
    os.makedirs(out, exist_ok=True)
    m = build()
    exporter(m, out)
    scene(m, out)
