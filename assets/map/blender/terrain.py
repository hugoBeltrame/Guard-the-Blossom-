"""Relief : plateau du sakura, terrasses, chemins, lac, etangs, montagnes, iles volantes."""
import math
import numpy as np
from meshkit import Geo, greedy, noise

CELL = 4
N = 166                       # grille de 664 studs
HALF = N * CELL / 2
R_PLATEAU, H_PLATEAU = 64, 16
R_RAMPE = 140                 # les chemins descendent du plateau jusqu'ici
R_TERRIER = 285
CHEMINS = [270, 322, 18, 125, 170, 218]   # angles (degres) des 6 chemins, chacun finit sur un terrier
LAC = (0, 212, 118, 54)
ETANG = (118, -92, 34, 27)    # traverse par le pont rouge
ETANG2 = (-196, -42, 27, 24)  # recoit la grande cascade
BASSINS = [(268, 196), (268, 344)]   # (rayon, angle) des bassins au pied des autres cascades
NIVEAU_EAU = -2.0


def polar(r, deg):
    a = math.radians(deg)
    return r * math.cos(a), r * math.sin(a)


def path_angle(deg, r):
    """Les chemins ondulent un peu, sauf pres du plateau, du pont et du terrier."""
    k = math.sin(math.pi * max(0, min(1, (r - 175) / 110)))
    return deg + 6 * k * math.sin(deg)


EAUX = dict(Lac=LAC, Etang=ETANG, Etang2=ETANG2,
            **{f"Bassin{i + 1}": (*polar(*b), 19, 19) for i, b in enumerate(BASSINS)})
PATHS = [[polar(r, path_angle(d, r)) for r in range(0, R_TERRIER + 12, 5)] for d in CHEMINS]


def path_dist(x, y):
    d = np.full(np.shape(x), 1e9)
    for p in PATHS:
        for px, py in p[10:]:
            d = np.minimum(d, np.hypot(x - px, y - py))
    return d


def water_sdf(x, y):
    """< 0 dans l'eau, en studs environ."""
    w = np.full(np.shape(x), 1e9)
    wob = 9 * (noise(x / 26, y / 26, 0, 5) - .5)
    for cx, cy, a, b in EAUX.values():
        q = np.hypot((x - cx) / a, (y - cy) / b)
        w = np.minimum(w, (q - 1) * min(a, b) + wob * min(1, a / 60))
    return w


def ground(x, y):
    """Hauteur du sol (studs) et matiere (0 herbe, 1 herbe sombre, 2 terre, 3 sable)."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    r = np.hypot(x, y)
    rn = r + 15 * (noise(x / 34, y / 34, 0, 1) - .5) * np.clip((r - 60) / 12, 0, 1)
    h = np.select([rn < R_PLATEAU, rn < 86, rn < 108, rn < 130], [16, 12, 8, 4], 0).astype(float)
    hill = noise(x / 48, y / 48, 0, 2)
    h = np.where((r > 150) & (hill > .62), 4, h)
    h = np.where((r > 170) & (hill > .74), 8, h)
    w = water_sdf(x, y)
    h = np.where((w < 14) & (r > 128), 0, h)
    m = np.where(noise(x / 22, y / 22, 0, 3) > .66, 1, 0)
    d = path_dist(x, y)
    ramp = np.round(H_PLATEAU * np.clip((R_RAMPE - r) / (R_RAMPE - R_PLATEAU), 0, 1))
    on = (d < 5.5) & (r > 50)
    h = np.where(on, np.where(r < R_PLATEAU, 16, ramp), h)
    m = np.where(on, 2, m)
    h = np.where(w < 7, np.where(w < 3, -1, 0), h)
    m = np.where(w < 7, 3, m)
    h = np.where(w < 0, -4, h)
    h = np.where(w < -5, -8, h)
    ring = np.abs(r - 15) < 3.5             # allee autour du tronc
    m = np.where(ring, 2, m)
    return h, m, w


def height_at(x, y):
    c = [(math.floor(v / CELL) + .5) * CELL for v in (x, y)]
    return float(ground(c[0], c[1])[0])


MAT = ["Herbe", "HerbeSombre", "Terre", "Sable"]


def build_ground(chunk=18):
    """Renvoie {(i, j): Geo}, l'eau et les boites de collision."""
    c = (np.arange(N) + .5) * CELL - HALF
    X, Y = np.meshgrid(c, c, indexing="ij")
    H, M, W = ground(X, Y)
    inside = np.hypot(X, Y) < 326
    patch = np.floor(noise(X / 13, Y / 13, 0, 9) * 2.99).astype(int)
    code = np.where(inside, (H.astype(int) + 9) * 100 + M * 10 + patch + 1, 0)
    rng = np.random.default_rng(3)
    chunks = {}
    for ci in range(0, N, chunk):
        for cj in range(0, N, chunk):
            g = Geo()
            sub = code[ci:ci + chunk, cj:cj + chunk]
            tops = {}
            for i, j, di, dj, k in greedy(sub):
                h, mat, p = k // 100 - 9, k // 10 % 10, k % 10 - 1
                x0, y0 = (ci + i) * CELL - HALF, (cj + j) * CELL - HALF
                x1, y1 = x0 + di * CELL, y0 + dj * CELL
                q = tops.setdefault(mat, ([], []))
                q[0].append([[x0, y0, h], [x1, y0, h], [x1, y1, h], [x0, y1, h]])
                q[1].append(.90 + .05 * p)
            for mat, (q, s) in tops.items():
                g.quads(MAT[mat], q, np.array(s))
            sides = {}
            for i in range(ci, min(ci + chunk, N)):
                for j in range(cj, min(cj + chunk, N)):
                    if not inside[i, j]:
                        continue
                    h = H[i, j]
                    for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        a, b = i + di, j + dj
                        if not (0 <= a < N and 0 <= b < N) or not inside[a, b] or H[a, b] >= h:
                            continue
                        hn = H[a, b]
                        cx, cy = X[i, j] + di * CELL / 2, Y[i, j] + dj * CELL / 2
                        tx, ty = -dj * CELL / 2, di * CELL / 2
                        lip = 1.3 if M[i, j] < 2 and h - hn > 2 else h - hn if M[i, j] >= 2 and h - hn < 3 else 0
                        def quad(z0, z1, o=0.0, e=(0, 0)):   # o : debord, e : allongement aux angles sortants
                            ox, oy = di * o, dj * o
                            e0, e1 = 1 + e[0] / 2, 1 + e[1] / 2
                            return [[cx - tx * e0 + ox, cy - ty * e0 + oy, z0], [cx + tx * e1 + ox, cy + ty * e1 + oy, z0],
                                    [cx + tx * e1 + ox, cy + ty * e1 + oy, z1], [cx - tx * e0 + ox, cy - ty * e0 + oy, z1]]
                        if lip:
                            o = .45 if M[i, j] < 2 else 0
                            ext = [o if H[np.clip(i + s * dj, 0, N - 1), np.clip(j - s * di, 0, N - 1)] < h else 0 for s in (1, -1)]
                            q = sides.setdefault(MAT[M[i, j]], ([], []))
                            q[0].append(quad(h - lip, h, o, ext)); q[1].append(.80)
                            if o:      # dessus et dessous du rebord d'herbe
                                top = h - .02
                                (a0, b0), (a1, b1) = quad(top, top, 0, ext)[:2], quad(top, top, o, ext)[:2]
                                q[0].append([a1, b1, b0, a0]); q[1].append(.95)
                                lo = [[p[0], p[1], h - lip] for p in (a0, b0, b1, a1)]
                                q[0].append(lo); q[1].append(.6)
                        z = h - lip
                        q = sides.setdefault("Pierre", ([], []))
                        while z - hn > .01:       # rangees de pierres de 4 studs
                            zn = max(hn, z - 4)
                            q[0].append(quad(zn, z)); q[1].append(.78 + .055 * rng.integers(0, 5))
                            z = zn
            for mat, (q, s) in sides.items():
                g.quads(mat, q, np.array(s))
            if g.parts:
                chunks[(ci // chunk, cj // chunk)] = g

    water = {}
    for name, (cx, cy, a, b) in EAUX.items():
        near = (np.abs(X - cx) < a + 22) & (np.abs(Y - cy) < b + 22) & (W < 4) & inside
        g, q, s = Geo(), [], []
        for i, j, di, dj, k in greedy(np.where(near, 1 + (W > -4), 0)):
            x0, y0 = i * CELL - HALF, j * CELL - HALF
            x1, y1, z = x0 + di * CELL, y0 + dj * CELL, NIVEAU_EAU
            q.append([[x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z]]); s.append(1.0 if k == 2 else .86)
        g.quads("Eau", q, np.array(s))
        water[name] = g

    # collisions : boites pleines sous chaque plaque de meme hauteur
    boxes = []
    for i, j, di, dj, k in greedy(np.where(inside, H.astype(int) + 9, 0)):
        h = k - 9
        boxes.append((((i + di / 2) * CELL - HALF), (j + dj / 2) * CELL - HALF, h, di * CELL, dj * CELL))
    return chunks, water, boxes


# ---------------------------------------------------------------- montagnes
def cliff(R, H, seed, g=15, orange=False, snow=True):
    """Pic en gros blocs avec corniches d'herbe. Renvoie (Geo, colonnes)."""
    rng = np.random.default_rng(seed)
    geo = Geo()
    n = int(R // g) + 1
    top = {}
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            d = math.hypot(i, j) * g / R
            if d < 1.05:
                top[i, j] = max(12, H * (1 - d ** 1.25 * .85) + rng.uniform(-13, 13)) if (i or j) else H
    cols = []
    for (i, j), h in top.items():
        lo = min(top.get((i + a, j + b), 0) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        z = h
        x, y = i * g + rng.uniform(-1.2, 1.2), j * g + rng.uniform(-1.2, 1.2)
        cols.append((x, y, h))
        first = True
        while z > max(lo - 10, 0):
            bh = min(rng.uniform(10, 17), z + 6)
            s = g + rng.uniform(.4, 3.2)
            key = "RocheOrange" if orange and rng.random() < .75 else "Roche"
            if h > H * .8 and z > H * .72:
                key = "RocheSombre"
            geo.box(key, (x, y, z - bh / 2), (s, s, bh), rng.uniform(.78, 1), 1.1)
            if first and not (snow and i == j == 0):
                geo.box("Herbe", (x, y, z - .6), (s + 2.2, s + 2.2, 3.6), rng.uniform(.80, .95), .9)
                for _ in range(rng.integers(0, 4)):   # coulures d'herbe
                    a = rng.integers(0, 4) * math.pi / 2
                    t = rng.uniform(-s / 2 + 2, s / 2 - 2)
                    ox, oy = math.cos(a) * (s / 2 + .6), math.sin(a) * (s / 2 + .6)
                    L = rng.uniform(2, 6)
                    geo.box("Herbe", (x + ox - math.sin(a) * t, y + oy + math.cos(a) * t, z - 2 - L / 2),
                            (2.4, 2.4, L), .82, .4)
            elif rng.random() < .30 and z > 14:       # corniche a mi-hauteur
                a = rng.integers(0, 4) * math.pi / 2
                ox, oy = math.cos(a) * s * .42, math.sin(a) * s * .42
                geo.box("Roche", (x + ox, y + oy, z - 5), (s * .8, s * .8, 9), rng.uniform(.75, .95), 1)
                geo.box("Herbe", (x + ox, y + oy, z), (s * .8 + 1.6, s * .8 + 1.6, 2.8), .9, .8)
            first = False
            z -= bh
    if snow:
        geo.box("Neige", (0, 0, H - 1), (g + 6, g + 6, 6), .97, 1.2)
        for a in range(4):
            for t in (-6.5, -1.5, 4, 7):
                L = rng.uniform(3, 10)
                c, s = math.cos(a * math.pi / 2), math.sin(a * math.pi / 2)
                o = g / 2 + 2
                geo.box("Neige", (c * o - s * t, s * o + c * t, H - 3 - L / 2), (3.2, 3.2, L), .93, .4)
        z = H + 2
        for w, hh in ((g * .85, 8), (g * .66, 7), (g * .78, 4), (g * .45, 7)):
            geo.box("Neige", (rng.uniform(-1, 1), rng.uniform(-1, 1), z + hh / 2 - .5), (w, w, hh),
                    1, 1.2, rng.uniform(-.2, .2))
            z += hh
    return geo, cols, g


def spire(R, H, seed, white):
    """Pic noir ou enneige de l'arriere-plan, en gros voxels."""
    n, rng = int(R / 7) + 1, np.random.default_rng(seed)
    nz = int(H / 7)
    I, J, K = np.meshgrid(np.arange(-n, n + 1), np.arange(-n, n + 1), np.arange(nz), indexing="ij")
    rad = np.hypot(I, J) * 7
    lim = R * (1 - (K / nz) ** 1.6) * (.75 + .5 * noise(I / 2.2, J / 2.2, K / 3.5, seed))
    occ = np.where(rad < lim, 1, 0)
    snowline = nz * (.35 if white else .72)
    occ = np.where((occ > 0) & (K > snowline + 4 * (noise(I / 1.5, J / 1.5, 0, seed + 1) - .5) * 2), 2, occ)
    g = Geo()
    g.voxels(["RocheSombre", "Neige"], occ, rng.integers(3, 8, occ.shape), 7, (-(n + .5) * 7, -(n + .5) * 7, -6))
    return g


def chute(cols, g, toward, width, base_z, H, geo=None):
    """Boites d'une cascade qui suit les marches du pic, dans la direction `toward` (radians)."""
    c, s = math.cos(toward), math.sin(toward)
    prof = []
    for d in np.arange(0, 140, 1.0):
        z = base_z
        for t in (-width / 2, 0, width / 2):
            x, y = c * d - s * t, s * d + c * t
            for cx, cy, h in cols:
                if max(abs(x - cx), abs(y - cy)) < g / 2 + 4.2:
                    z = max(z, h + 2)
        prof.append(z)
    prof = np.minimum(np.maximum.accumulate(np.array(prof)[::-1])[::-1], H * .86)
    boxes, d0 = [], None
    for d in range(1, len(prof)):
        if prof[d] < prof[d - 1] - .1:
            hi, lo = prof[d - 1], prof[d]
            boxes.append((d + .8, (hi + lo) / 2 + .5, 1.8, hi - lo + 1.4))   # chute verticale
        if prof[d] > base_z:
            if boxes and boxes[-1][3] == 1.2 and abs(boxes[-1][1] - prof[d] - .4) < .01:
                x, z, L, t = boxes[-1]
                boxes[-1] = (x + .5, z, L + 1, t)
            elif d > 8:
                boxes.append((d + .5, prof[d] + .4, 1.0, 1.2))
    end = next((d for d in range(len(prof)) if prof[d] <= base_z), 100)
    if geo is not None:                    # rocher sous chaque palier, pour que l'eau ne flotte pas
        rng = np.random.default_rng(int(H))
        for d, z, L, t in boxes:
            if t == 1.2 and L > 2:
                hh = z - .7
                while hh > -2:
                    b = min(13, hh + 3)
                    geo.box("Roche", (c * (d - .6), s * (d - .6), hh - b / 2), (L + .6, width + 3, b), rng.uniform(.8, 1), .8, toward)
                    hh -= b
                for q in (-1, 1):
                    o = q * (width / 2 + 1.4)
                    geo.box("Herbe", (c * d - s * o, s * d + c * o, z - .1), (L + 1.4, 3, 2.6), .9, .6, toward)
    return [((c * d, s * d, z), (L, width, t), toward) for d, z, L, t in boxes], end


def island(R, seed, big_tree=True):
    """Ile volante : herbe, couches orange, puis pierre lilas en pointe."""
    rng = np.random.default_rng(seed)
    g = Geo()
    b = R / 2.4
    layers = [("RocheOrange", 1.0, 13), ("RocheOrange", .92, 9), ("RocheLilas", .74, 11),
              ("RocheOrange", .62, 7), ("RocheLilas", .48, 12), ("RocheLilas", .27, 11)]
    z = 0
    for li, (key, k, h) in enumerate(layers):
        r = R * k
        n = int(math.ceil(r / b))
        for i in range(-n, n + 1):
            for j in range(-n, n + 1):
                d = math.hypot(i, j) * b
                if d > r or (d < r - 1.7 * b and li):
                    continue
                kk = key
                if rng.random() < .16:
                    kk = "RocheLilas" if key == "RocheOrange" else "RocheOrange"
                s = b + rng.uniform(.3, 3)
                hh = h + rng.uniform(0, 5)
                p = (i * b + rng.uniform(-1, 1), j * b + rng.uniform(-1, 1), z - hh / 2)
                g.box(kk, p, (s, s, hh), rng.uniform(.84, 1), 1.1)
                if li == 0:
                    g.box("Herbe", (i * b, j * b, rng.uniform(.7, 1.2)), (b + 3.4, b + 3.4, 3), rng.uniform(.85, .95), .6)
                if li < 3 and d > r - b and rng.random() < .7:     # taches incrustees
                    a = round(math.atan2(j, i) / (math.pi / 2)) * math.pi / 2
                    q = (p[0] + math.cos(a) * (s / 2) - math.sin(a) * rng.uniform(-3, 3),
                         p[1] + math.sin(a) * (s / 2) + math.cos(a) * rng.uniform(-3, 3), p[2] + rng.uniform(-3, 2))
                    g.box("Roche", q, (2.4, 2.4, 2.4), .95, .2)
        z -= h
    if big_tree:
        u = R / 4.2
        g.box("Bois", (0, 0, 2 + u * .9), (u * 1.1, u * 1.1, u * 1.9), .8, .8)
        for (x, y, zz), s in (((0, 0, 2.9), (3.4, 3.4, 1.7)), ((0, 0, 4.1), (2.0, 2.0, 1.5)), ((1.5, .2, 3), (1.7, 2.2, 1.6)),
                              ((-1.6, -.3, 2.7), (1.7, 2.4, 1.6)), ((.2, 1.6, 2.6), (2.2, 1.6, 1.5)), ((-.2, -1.6, 3.1), (2.0, 1.7, 1.6))):
            g.box("HerbeSombre", (x * u, y * u, zz * u), (s[0] * u, s[1] * u, s[2] * u), rng.uniform(.75, .95), 1)
    vines = []
    for a in np.arange(0, 2 * math.pi, .62):
        a += rng.uniform(-.15, .15)
        v = Geo()
        L, zz = rng.uniform(14, 34), 1.0
        while zz > -L:
            v.box("Liane", (rng.uniform(-.7, .7), rng.uniform(-.7, .7), zz), (2.3, 2.3, 2.2), rng.uniform(.75, 1), .4)
            zz -= 1.9
        k = R + b * .35
        vines.append((v, (math.cos(a) * k, math.sin(a) * k, 0), a))
    return g, vines


def columns(seed):
    """Falaise grise en colonnes, coiffee d'herbe."""
    rng, g = np.random.default_rng(seed), Geo()
    for i in range(-2, 3):
        for j in range(-1, 2):
            h = rng.uniform(16, 30) + 26 * (1 - math.hypot(i, j * 1.4) / 2.6)
            x, y, s = i * 10 + rng.uniform(-1, 1), j * 10 + rng.uniform(-1, 1), rng.uniform(9.6, 11.5)
            z = -3
            while z < h:
                b = min(rng.uniform(8, 14), h - z + .1)
                g.box("Pierre", (x, y, z + b / 2), (s, s, b), rng.uniform(.80, 1), .6)
                z += b
            g.box("Herbe", (x, y, h), (s + 1.4, s + 1.4, 2.6), rng.uniform(.85, .95), .6)
    return g
