"""Arbres et plantes. Chaque fabrique renvoie [(role, Geo)] ; role 'feuille' = partie qui disparait quand la zone meurt."""
import math
import numpy as np
from meshkit import Geo, noise


def blobs(blob_list, size, keys, seed, flat=1.0, rough=.18, pick=None):
    """Union de boules en voxels. blob_list : (x, y, z, rayon)."""
    b = np.array(blob_list, float)
    lo = (b[:, :3] - b[:, 3:]).min(0) - 2 * size
    hi = (b[:, :3] + b[:, 3:]).max(0) + 2 * size
    n = np.ceil((hi - lo) / size).astype(int)
    I, J, K = np.meshgrid(*[np.arange(k) for k in n], indexing="ij")
    P = [lo[a] + (g + .5) * size for a, g in enumerate((I, J, K))]
    best = np.full(I.shape, 9.0)
    rel = np.zeros(I.shape)
    for x, y, z, r in b:
        d = np.sqrt((P[0] - x) ** 2 + (P[1] - y) ** 2 + ((P[2] - z) / flat) ** 2) / r
        rel = np.where(d < best, (P[2] - z) / (r * flat), rel)
        best = np.minimum(best, d)
    nz = noise(I * .9, J * .9, K * .9, seed)
    occ = np.where(best < 1 - rough * nz, 1, 0)
    sh = np.clip(np.round(3.6 + 2.6 * rel + 2.2 * (nz - .5)), 0, 7).astype(int)
    if pick is not None:
        occ = np.where(occ > 0, pick(rel, nz, I, J, K), 0)
    g = Geo()
    g.voxels(keys, occ, sh, size, lo)
    return g


def trunk(points, w0, w1, key="Bois", rings=False, seed=0):
    g, rng = Geo(), np.random.default_rng(seed)
    p = np.array(points, float)
    for i in range(len(p) - 1):
        t = i / max(1, len(p) - 2)
        w = w0 + (w1 - w0) * t
        d = (p[i + 1] - p[i]) * .08
        g.beam(key, p[i] - d, p[i + 1] + d, w, rng.uniform(.8, .95))
        if rings:
            g.box("BoisClair", p[i + 1], (w + .5, w + .5, .7), .9, .15)
    for a in range(4):                       # racines
        c, s = math.cos(a * 1.57 + .5), math.sin(a * 1.57 + .5)
        g.beam(key, p[0] + [0, 0, 1.6], p[0] + [c * w0 * 1.3, s * w0 * 1.3, -.4], w0 * .5, .78)
    return g


def cherry(seed, key="CerisierRose", acc="Blanc"):
    rng = np.random.default_rng(seed)
    H = rng.uniform(8, 10)
    bl = [(0, 0, H + 5.5, 5.4)]
    t = trunk([(0, 0, -.5), (.6, .2, H * .4), (-.3, .5, H * .75), (.2, 0, H + 2)], 2.3, 1.6, seed=seed)
    for k in range(6):
        a = k * math.tau / 6 + rng.uniform(-.3, .3)
        d, r, z = rng.uniform(5, 7.2), rng.uniform(3.1, 4.4), H + rng.uniform(1.8, 4.6)
        bl.append((math.cos(a) * d, math.sin(a) * d, z, r))
        t.beam("Bois", (0, 0, H * .72), (math.cos(a) * d * .9, math.sin(a) * d * .9, z), .9, .85)
    f = blobs(bl, .7, [key, acc], seed, .82, pick=lambda rel, nz, I, J, K: np.where((nz > .80) & (rel > .1), 2, 1))
    return [("bois", t), ("feuille", f)]


def round_tree(seed, key="FeuilleOrange"):
    rng = np.random.default_rng(seed)
    H = rng.uniform(10, 13)
    t = trunk([(0, 0, -.5)] + [(rng.uniform(-.3, .3), rng.uniform(-.3, .3), H * k / 5) for k in range(1, 6)] + [(0, 0, H + 3)],
              2.5, 1.9, rings=True, seed=seed)
    bl = [(0, 0, H + 5.5, 5.6)]
    for k in range(9):
        a, z = k * 2.4, rng.uniform(2, 8.5)
        d = 4.6 * math.sqrt(max(.15, 1 - ((z - 5.5) / 6) ** 2))
        bl.append((math.cos(a) * d, math.sin(a) * d, H + z, rng.uniform(2.4, 3.1)))
    for k in range(4):
        t.beam("Bois", (0, 0, H), (math.cos(k * 1.6) * 4, math.sin(k * 1.6) * 4, H + 5), .8, .85)
    return [("bois", t), ("feuille", blobs(bl, .7, [key], seed, .95, .22))]


def bonsai(seed, key="FeuilleVerte", acc="FleurCreme", fruit=None):
    """Arbre en plateaux, facon bonsai."""
    rng = np.random.default_rng(seed)
    H = rng.uniform(6, 8)
    top = H + 8.5
    t = trunk([(0, 0, -.5), (1.2, .3, H * .4), (.2, -.8, H * .8), (.6, 0, top - 3)], 2.6, 1.4, seed=seed)
    bl = [(.6, 0, top, 4.0)]
    for k in range(8):
        a = k * 2.399 + rng.uniform(-.2, .2)
        d, z = 7.6 - k * .55, H + k * .85
        x, y = math.cos(a) * d, math.sin(a) * d
        bl.append((x, y, z, rng.uniform(3.2, 4.2)))
        t.beam("Bois", (.3, 0, z - 2), (x * .85, y * .85, z), 1, .85)
    f = blobs(bl, .7, [key, acc], seed, .60, .15,
              pick=lambda rel, nz, I, J, K: np.where((rel > .35) & (nz > .52), 2, 1))
    if fruit:
        for x, y, z, r in bl[1:]:
            a = math.atan2(y, x)
            f.box(fruit, (x + math.cos(a) * r * .92, y + math.sin(a) * r * .92, z - .6), (1.3, 1.3, 1.3), 1, .3)
    return [("bois", t), ("feuille", f)]


def willow_palm(seed):
    """Palmier creme aux longues palmes tombantes."""
    rng = np.random.default_rng(seed)
    H = rng.uniform(12, 15)
    t = trunk([(0, 0, -.5), (.8, 0, H * .3), (1.1, .4, H * .6), (.4, .2, H)], 2.0, 1.5, rings=True, seed=seed)
    f = Geo()
    f.box("FleurCreme", (.4, .2, H + .8), (4, 4, 2.2), 1, .5)
    for k in range(11):
        a = k * math.tau / 11 + rng.uniform(-.1, .1)
        L = rng.uniform(8, 10.5)
        for u in np.linspace(.12, 1, 9):
            d = L * math.sin(u * 1.75)
            z = H + 1.6 + 3.2 * math.sin(u * 2.4) - 7.5 * u ** 3
            w = 2.7 * (1.15 - .55 * u)
            f.box("FleurCreme", (.4 + math.cos(a) * d, .2 + math.sin(a) * d, z), (1.9, w, 1.1),
                  rng.uniform(.8, 1), .15, a)
            if u > .35:
                f.box("FleurCreme", (.4 + math.cos(a) * d, .2 + math.sin(a) * d, z - 1.5), (.8, w * .6, 2.2),
                      rng.uniform(.68, .85), .1, a)
    return [("bois", t), ("feuille", f)]


# ---------------------------------------------------------------- le grand sakura
def capsule_field(P, a, b, r0, r1):
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    t = np.clip(sum((P[k] - a[k]) * d[k] for k in range(3)) / (d @ d), 0, 1)
    dist = np.sqrt(sum((P[k] - a[k] - t * d[k]) ** 2 for k in range(3)))
    return dist - (r0 + (r1 - r0) * t)


# centre et rayon des 11 masses de fleurs (z depuis le pied de l'arbre)
SAKURA_MASSES = [(0, 0, 82, 25)] + \
    [(math.cos(a) * 24, math.sin(a) * 24, 69 + 4 * math.sin(3 * a), 21) for a in (.4, 1.66, 2.9, 4.2, 5.4)] + \
    [(math.cos(a) * 41, math.sin(a) * 41, 60 + 3 * math.sin(2 * a), 17) for a in (0, 1.1, 2.3, 3.5, 4.8)]


def giant_sakura():
    s = 1.5
    nx, nz = 78, 58
    I, J, K = np.meshgrid(np.arange(nx), np.arange(nx), np.arange(nz), indexing="ij")
    P = [(I + .5 - nx / 2) * s, (J + .5 - nx / 2) * s, (K + .5) * s - 3]
    path = [(0, 0, -3), (1.5, 1, 12), (-1.5, .5, 24), (1, -1, 37), (0, 0, 60)]
    f = np.full(I.shape, 99.0)
    for i, (r0, r1) in enumerate(((10.5, 7.6), (7.6, 6.6), (6.6, 6.2), (6.2, 3))):
        f = np.minimum(f, capsule_field(P, path[i], path[i + 1], r0, r1))
    for k in range(8):                                       # racines
        a = k * math.tau / 8 + .25 * math.sin(k * 5)
        m = (math.cos(a) * 12, math.sin(a) * 12, 2.2)
        f = np.minimum(f, capsule_field(P, (0, 0, 8), m, 4.4, 2.8))
        e = (math.cos(a + .22) * 21, math.sin(a + .22) * 21, -1.5)
        f = np.minimum(f, capsule_field(P, m, e, 2.8, 1.5))
    for i, (x, y, z, r) in enumerate(SAKURA_MASSES[1:]):     # branches maitresses
        z0 = 34 if i < 5 else 26
        mid = (x * .5, y * .5, z0 + (z - z0) * .38)
        f = np.minimum(f, capsule_field(P, (x * .06, y * .06, z0), mid, 4.0, 2.9))
        f = np.minimum(f, capsule_field(P, mid, (x * .93, y * .93, z), 2.9, 1.3))
        for q in (-.45, .45):                                # rameaux, visibles quand l'arbre meurt
            a = math.atan2(y, x) + q
            f = np.minimum(f, capsule_field(P, mid, (math.cos(a) * math.hypot(x, y) * 1.05, math.sin(a) * math.hypot(x, y) * 1.05, z + 7), 1.8, .8))
    ang = np.arctan2(P[1], P[0])
    bark = np.sin(ang * 9 + P[2] * .16) * .7
    occ = np.where(f + bark * .5 < 0, 1, 0)
    sh = np.clip(np.round(3.5 + bark * 3 + 2 * (noise(I * .8, J * .8, K * .25, 4) - .5)), 0, 7).astype(int)
    wood = Geo()
    wood.voxels(["SakuraBois"], occ, sh, s, (-nx / 2 * s, -nx / 2 * s, -3))
    # corde sacree et ses papiers blancs
    for a in np.arange(0, math.tau, math.tau / 22):
        z = 13 + .5 * math.sin(a * 11)
        wood.box("Corde", (1.3 + math.cos(a) * 9.4, 1 + math.sin(a) * 9.4, z), (2.2, 3.1, 2.4), .9 + .1 * math.sin(a * 11), .5, a)
    for k in range(7):
        a = k * math.tau / 7 + .2
        for q in range(3):
            wood.box("Blanc", (1.3 + math.cos(a) * 10.6 - math.sin(a) * (.9 if q % 2 else -.3),
                               1 + math.sin(a) * 10.6 + math.cos(a) * (.9 if q % 2 else -.3), 10.8 - q * 1.7),
                     (.35, 1.8, 1.9), 1, .08, a)
    # lanternes suspendues aux branches
    for i, (x, y, z, r) in enumerate(SAKURA_MASSES[1:]):
        lx, ly, lz = x * .72, y * .72, z * .58 + (i % 3) * 2
        wood.beam("Corde", (lx, ly, lz), (lx, ly, z - 6), .3, .8)
        wood.box("Lumiere", (lx, ly, lz - 1.6), (2.4, 2.4, 3), 1, .4)
        wood.box("BoisSombre", (lx, ly, lz + .1), (3, 3, .6), .9, .15)
        wood.box("BoisSombre", (lx, ly, lz - 3.3), (2.8, 2.8, .5), .9, .15)

    masses = []
    v = 1.7
    for i, (cx, cy, cz, r) in enumerate(SAKURA_MASSES):
        n = int(r / v) + 4
        nzz = n + 13
        I, J, K = np.meshgrid(np.arange(-n, n + 1), np.arange(-n, n + 1), np.arange(-nzz, n + 1), indexing="ij")
        d = np.sqrt(I ** 2 + J ** 2 + (K / .78) ** 2) * v / r
        nn = noise(I / 2.6, J / 2.6, K / 2.6, 40 + i)
        fine = noise(I * 1.7, J * 1.7, K * 1.7, 60 + i)
        occ = (d < .80 + .34 * nn).astype(int)
        # meches tombantes : on prolonge des colonnes vers le bas
        outer = np.hypot(I[..., 0] * v + cx, J[..., 0] * v + cy)
        L = (noise(I[..., 0] * 1.9, J[..., 0] * 1.9, 0, 80 + i) - .52) * (21 if i > 5 else 13) * (outer > 20)
        col = occ.any(2)
        low = np.where(col, occ.argmax(2), 0)
        kk = np.arange(occ.shape[2])[None, None]
        strand = col[..., None] & (kk < low[..., None]) & (kk >= (low - np.clip(L, 0, 12))[..., None])
        rel = K * v / r + .55 * (fine - .5) * 2
        dark = (rel < -.12) | strand
        occ = np.where((occ > 0) | strand, np.where(dark ^ (fine > .80), 2, 1), 0)
        sh = np.clip(np.round(3.8 + 5 * (fine - .5) + 1.8 * K * v / r), 0, 7).astype(int)
        g = Geo()
        g.voxels(["SakuraClair", "SakuraFonce"], occ, sh, v, (cx - (n + .5) * v, cy - (n + .5) * v, cz - (nzz + .5) * v))
        masses.append(g)
    return wood, masses


# ---------------------------------------------------------------- petites plantes
def tuft(seed, keys=("HerbeSombre",), n=7):
    rng, g = np.random.default_rng(seed), Geo()
    for _ in range(n):
        x, y, h = *rng.uniform(-1.6, 1.6, 2), rng.uniform(1.2, 2.8)
        g.box("HerbeSombre", (x, y, h / 2 - .1), (.4, .4, h), rng.uniform(.8, 1), .06)
        if len(keys) > 1:
            g.box(keys[1], (x, y, h + .2), (1.05, 1.05, .8), 1, .2)
            g.box("FleurCreme", (x, y, h + .65), (.4, .4, .3), 1, .05)
    return [("feuille", g)]


def bush(seed):
    rng = np.random.default_rng(seed)
    bl = [(rng.uniform(-2, 2), rng.uniform(-2, 2), rng.uniform(1, 2), rng.uniform(1.8, 2.7)) for _ in range(5)]
    w = Geo()
    for x, y, z, r in bl:
        w.beam("BoisSombre", (0, 0, -.3), (x * 1.2, y * 1.2, z + 1), .45, .9)
    return [("bois", w), ("feuille", blobs(bl, .8, ["FeuilleVerte", "FleurCreme"], seed, .85,
            pick=lambda rel, nz, I, J, K: np.where((nz > .74) & (rel > 0), 2, 1)))]


def rope_plant(seed):
    """Chanvre : donne la corde."""
    rng, g, w = np.random.default_rng(seed), Geo(), Geo()
    for k in range(6):
        x, y, h = *rng.uniform(-1.8, 1.8, 2), rng.uniform(5, 8)
        w.beam("Corde", (x * .6, y * .6, -.3), (x * 1.3, y * 1.3, h), .5, .85)
        for z in np.arange(1.5, h, 1.2):
            a = rng.uniform(0, 6.28)
            g.box("Liane", (x * (.6 + .7 * z / h) + math.cos(a) * .8, y * (.6 + .7 * z / h) + math.sin(a) * .8, z), (1.8, .6, .35), rng.uniform(.8, 1), .08, a)
        g.box("Corde", (x * 1.3, y * 1.3, h + .3), (1, 1, 1.5), 1, .25)
    return [("bois", w), ("feuille", g)]


def mushroom(seed):
    g = Geo()
    for x, y, s in ((0, 0, 1), (1.6, .7, .65), (-.9, 1.3, .5)):
        g.box("Blanc", (x, y, 1.0 * s), (.9 * s, .9 * s, 2.2 * s), .95, .2)
        g.box("FeuilleRouge", (x, y, 2.3 * s), (2.8 * s, 2.8 * s, 1.1 * s), 1, .35)
        g.box("FeuilleRouge", (x, y, 3.0 * s), (1.8 * s, 1.8 * s, .7 * s), 1, .3)
        for a in (.3, 2.2, 4.4):
            g.box("Blanc", (x + math.cos(a) * 1.15 * s, y + math.sin(a) * 1.15 * s, 2.7 * s), (.5 * s, .5 * s, .4 * s), 1, .05)
    return [("bois", g)]


def bramble(seed):
    """Ronces noires : poussent seulement la ou la map est morte."""
    rng, g = np.random.default_rng(seed), Geo()
    for k in range(6):
        a, p = rng.uniform(0, 6.28), np.array([0, 0, -1.0])
        el = rng.uniform(1.0, 1.45)
        for s in range(rng.integers(3, 6)):
            q = p + np.array([math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)]) * 2.4
            w = 1.35 * (1 - s / 7)
            g.beam("Ronce", p, q, w, rng.uniform(.8, 1))
            b = rng.uniform(0, 6.28)
            g.beam("Ronce", (p + q) / 2, (p + q) / 2 + [math.cos(b) * 1.6, math.sin(b) * 1.6, .7], w * .35, .9)
            if s == 0 and k < 2:
                g.box("Braise", (p + q) / 2 + [0, 0, w * .5], (w * .6, w * .6, w * .5), 1, .1)
            p, el, a = q, el + rng.uniform(-.12, .10), a + rng.uniform(-.3, .3)
    return [("mort", g)]
