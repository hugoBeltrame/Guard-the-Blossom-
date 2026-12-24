"""Plan de la map : modeles (protos) et placements, partages par Blender et par l'export Roblox."""
import math
import numpy as np
import flora as F
import props as P
import terrain as T
from terrain import polar, height_at, path_dist, water_sdf

BOUCLE = 240      # images : toutes les animations du decor bouclent


class Monde:
    def __init__(self):
        self.protos = {}       # nom -> [(role, Geo)]
        self.places = []       # dict(proto, pos, yaw, scale, tag, anim, rmort)
        self.chutes = []       # (nom, [(centre, taille, angle)])
        self.chemins = [[(x, y, height_at(x, y)) for x, y in p] for p in T.PATHS]
        self.collisions = []

    def proto(self, name, parts):
        self.protos[name] = parts if isinstance(parts, list) else [("bois", parts)]
        return name

    def put(self, proto, x, y, z=None, yaw=0.0, scale=1.0, tag=None, anim=None, rmort=None):
        z = height_at(x, y) if z is None else z
        self.places.append(dict(proto=proto, pos=(float(x), float(y), float(z)), yaw=float(yaw), scale=float(scale),
                                tag=tag, anim=anim, rmort=rmort))


def build():
    m = Monde()
    rng = np.random.default_rng(77)
    chunks, water, m.collisions = T.build_ground()
    for (i, j), g in chunks.items():
        m.put(m.proto(f"Sol_{i}_{j}", g), 0, 0, 0, tag="Sol")
    for k, g in water.items():
        m.put(m.proto(f"Eau_{k}", g), 0, 0, 0, tag="Eau")

    # ------------------------------------------------ grand sakura et zone de jeu
    H = T.H_PLATEAU
    wood, masses = F.giant_sakura()
    m.put(m.proto("Sakura_Tronc", wood), 0, 0, H, tag="Sakura")
    for i, g in enumerate(masses):
        m.put(m.proto(f"Sakura_Fleurs{i}", [("feuille", g)]), 0, 0, H, tag="Sakura",
              anim=dict(type="feuillage", amp=1.5, tours=1 + i % 2, phase=i * .9), rmort=48 - 4.6 * i)
    m.put(m.proto("Sanctuaire", P.shrine()), 27, 39, H, math.radians(-28))
    m.put(m.proto("Torii", P.torii()), 0, -61, H)
    m.put(m.proto("TableAssemblage", P.workbench()), -31, -20, H, math.radians(-48), tag="TableAssemblage")
    m.put(m.proto("TrouRessources", P.resource_pit()), 32, -22, H, tag="TrouRessources")
    m.proto("LanternePierre", P.stone_lantern()); m.proto("Lanterne", P.lantern_post())
    m.proto("Caisses", P.crates()); m.proto("Barriere", P.fence()); m.proto("Panneau", P.sign())
    m.proto("Escalier", P.platform()); m.proto("Cabane", P.hut())
    for s in (-1, 1):
        m.put("LanternePierre", s * 13, -56, H); m.put("LanternePierre", s * 11, -70, None)
    m.put("Caisses", -44, -8, H, .5); m.put("Panneau", 16, -62, H, .25)

    # ------------------------------------------------ terriers, pont, chemins
    m.proto("Terrier", P.burrow())
    for d in T.CHEMINS:
        x, y = polar(T.R_TERRIER, T.path_angle(d, T.R_TERRIER))
        m.put("Terrier", x, y, None, math.radians(d - 90), 1.15, tag="Terrier")
    m.put(m.proto("Pont", P.bridge()), T.ETANG[0], T.ETANG[1], 0, math.atan2(T.ETANG[1], T.ETANG[0]) - math.pi / 2, tag="Pont")
    for pi, d in enumerate(T.CHEMINS):
        for r in range(84, 262, 26):
            a = math.radians(T.path_angle(d, r))
            s = 1 if (r // 26 + pi) % 2 else -1
            x, y = r * math.cos(a) - s * 8.5 * math.sin(a), r * math.sin(a) + s * 8.5 * math.cos(a)
            if water_sdf(x, y) > 4:
                m.put("Lanterne", x, y, None, a - s * math.pi / 2)
            if r > 140:
                for q in (-8, 0, 8):
                    x, y = (r + 13 + q) * math.cos(a) + s * 9 * math.sin(a), (r + 13 + q) * math.sin(a) - s * 9 * math.cos(a)
                    if water_sdf(x, y) > 5 and abs(height_at(x, y) - height_at(r * math.cos(a), r * math.sin(a))) < .5:
                        m.put("Barriere", x, y, None, a)
        x, y = polar(150, d + 5.2)
        if pi in (0, 3, 4) and water_sdf(x, y) > 5:
            m.put("Panneau", x, y, None, math.radians(d + 90))
    solids = [(27, 39, 24), (0, -61, 16)]
    for x, y, a in ((62, -205, .3), (-88, -208, -.35), (-228, 88, 1.3)):
        m.put("Cabane", x, y, None, a); m.put("Caisses", x + 15, y - 5, None, a)
        solids += [(x, y, 24)]
    for r, a in ((86, 243), (108, 252), (87, 296), (109, 204), (87, 150)):
        x, y = polar(r + 3, a)
        lo = height_at(*polar(r + 6, a))
        m.put("Escalier", x, y, lo, math.radians(a + 90)); solids += [(x, y, 11)]

    # ------------------------------------------------ montagnes et cascades
    chutes_a = {67: 300, 93: 306, 119: 300, 197: 312, 345: 312}
    angles = [0, 14, 28, 41, 54, 67, 80, 93, 106, 119, 132, 145, 158, 171, 184, 197, 210, 224, 238, 252, 266, 280, 294, 308, 322, 334, 345]
    for i, a in enumerate(angles):
        nearp = min(abs((a - d + 180) % 360 - 180) for d in T.CHEMINS)
        south = 235 < a < 305
        R = rng.uniform(36, 46)
        Hh = rng.uniform(88, 150) * (.55 if south else 1)
        r = rng.uniform(330, 345)
        if a in chutes_a:
            r, R, Hh = chutes_a[a], 46, rng.uniform(140, 172)
        elif nearp < 8:
            r, R, Hh = 352, 36, Hh * .8
        g, cols, cell = T.cliff(R, Hh, 100 + i, orange=i % 4 == 1, snow=Hh > 80)
        x, y = polar(r, a)
        if a in chutes_a:
            boxes, end = T.chute(cols, cell, math.radians(a + 180), 11, T.NIVEAU_EAU + 3, Hh, g)
            m.chutes.append((f"Cascade{i}", [((bx + x, by + y, bz - 3), s, w) for (bx, by, bz), s, w in boxes]))
            fx, fy = polar(r - end - 1, a)
            m.put(m.proto(f"Ecume{i}", P.foam(i)), fx, fy, T.NIVEAU_EAU + .4, anim=dict(type="flotte", amp=.55, tours=4, phase=i))
        m.put(m.proto(f"Montagne{i}", g), x, y, -3, tag="Decor")
    for i, a in enumerate(range(8, 368, 26)):
        x, y = polar(rng.uniform(410, 450), a)
        k = .6 if 225 < a < 315 else 1
        m.put(m.proto(f"PicLointain{i}", T.spire(rng.uniform(38, 54), rng.uniform(130, 215) * k, 300 + i, i % 2 == 0)), x, y, 0, tag="Decor")
    for i, (r, a) in enumerate(((236, 143), (232, 44), (240, 245), (246, 300), (236, 2))):
        x, y = polar(r, a)
        m.put(m.proto(f"Colonnes{i}", T.columns(50 + i)), x, y, 0, math.radians(a + 90), tag="Decor")
        solids += [(x, y, 32)]

    # ------------------------------------------------ iles volantes
    iles = [(-196 - 38, -42 - 12, 92, 32), (150, 168, 104, 30), (-120, 205, 118, 26), (228, -120, 112, 28), (40, 262, 150, 24)]
    for i, (x, y, z, R) in enumerate(iles):
        g, vines = T.island(R, 20 + i)
        an = dict(type="flotte", amp=1.3, tours=1, phase=i * 1.3)
        m.put(m.proto(f"Ile{i}", g), x, y, z, tag="Decor", anim=an)
        for k, (v, p, a) in enumerate(vines):
            m.put(m.proto(f"Ile{i}_Liane{k}", [("liane", v)]), x + p[0], y + p[1], z + p[2],
                  anim=dict(type="balance", amp=3, tours=2, phase=k * 1.1 + i, bob=an))
    ex, ey = T.ETANG2[0], T.ETANG2[1]
    d = np.array([ex + 234, ey + 54]) / math.hypot(38, 12)
    q = np.array([-234, -54]) + d * (32 + 13)
    m.chutes.append(("GrandeCascade", [((q[0], q[1], (94 - 3) / 2), (11, 11, 97), math.atan2(d[1], d[0]))]))
    m.put(m.proto("EcumeG", P.foam(99)), q[0], q[1], T.NIVEAU_EAU + .4, scale=1.4, anim=dict(type="flotte", amp=.6, tours=4, phase=0))

    # ------------------------------------------------ foret et ressources a recolter
    species = {
        "Cerisier": [F.cherry(s) for s in (1, 2, 3)],
        "ArbreOrange": [F.round_tree(s) for s in (4, 5)],
        "ArbreRouge": [F.round_tree(s, "FeuilleRouge") for s in (6, 7)],
        "Bonsai": [F.bonsai(s) for s in (8, 9)],
        "Pommier": [F.bonsai(s, "FeuilleSombre", "FeuilleVerte", "Rouge") for s in (10, 11)],
        "PalmierCreme": [F.willow_palm(s) for s in (12, 13)],
        "ArbreViolet": [F.cherry(14, "Violet", "Violet")],
    }
    for k, vs in species.items():
        for i, v in enumerate(vs):
            m.proto(f"{k}{i}", v)
    # essences dominantes par secteur (angle du centre du secteur)
    sect = [(285, ["Cerisier", "Cerisier", "Bonsai"]), (330, ["Cerisier", "PalmierCreme", "ArbreOrange"]),
            (15, ["ArbreOrange", "PalmierCreme", "Bonsai"]), (60, ["PalmierCreme", "ArbreRouge", "Pommier"]),
            (130, ["PalmierCreme", "Cerisier", "ArbreViolet"]), (175, ["ArbreRouge", "Pommier", "ArbreRouge"]),
            (215, ["Pommier", "ArbreRouge", "Bonsai"]), (250, ["Bonsai", "Bonsai", "ArbreOrange", "Cerisier"])]
    taken = list(solids)

    def spots(n, rmin, rmax, gap, wgap, pgap):
        out, tries = [], 0
        while len(out) < n and tries < n * 60:
            tries += 1
            r, a = math.sqrt(rng.uniform(rmin ** 2, rmax ** 2)), rng.uniform(0, 360)
            x, y = polar(r, a)
            if any(math.hypot(x - tx, y - ty) < gap + tr for tx, ty, tr in taken):
                continue
            if water_sdf(x, y) < wgap or path_dist(x, y) < pgap:
                continue
            z = height_at(x, y)
            if gap > 4 and any(abs(height_at(x + dx, y + dy) - z) > .5 for dx, dy in ((4, 0), (-4, 0), (0, 4), (0, -4))):
                continue
            taken.append((x, y, gap))
            out.append((x, y, z, a))
        return out

    for x, y, z, a in spots(150, 92, 282, 7.2, 8, 12):
        s = min(sect, key=lambda q: abs((q[0] - a + 180) % 360 - 180))[1]
        k = s[rng.integers(len(s))] if rng.random() < .86 else list(species)[rng.integers(6)]
        m.put(f"{k}{rng.integers(len(species[k]))}", x, y, z, rng.uniform(0, 6.28), rng.uniform(.95, 1.35) * (.85 if math.hypot(x, y) < 140 else 1), tag="Bois",
              anim=dict(type="feuillage", amp=1.6, tours=int(rng.integers(1, 4)), phase=int(rng.integers(6))))
    for i in range(4):
        m.proto(f"Rocher{i}", P.rock(i + 1))
    for x, y, z, a in spots(46, 88, 280, 3.4, 5, 9):
        m.put(f"Rocher{rng.integers(4)}", x, y, z, rng.uniform(0, 6.28), rng.uniform(.8, 1.5), tag="Pierre")
    for nm, fn, n, tag in (("Buisson", F.bush, 40, "Feuille"), ("Chanvre", F.rope_plant, 30, "Corde")):
        for i in range(2):
            m.proto(f"{nm}{i}", fn(30 + i))
        for x, y, z, a in spots(n, 88, 280, 2.6, 5, 8):
            m.put(f"{nm}{rng.integers(2)}", x, y, z, rng.uniform(0, 6.28), rng.uniform(.9, 1.35), tag=tag,
                  anim=dict(type="feuillage", amp=2.5, tours=2, phase=int(rng.integers(6))))
    small = [m.proto("Herbes0", F.tuft(1)), m.proto("Herbes1", F.tuft(2)), m.proto("FleursRoses", F.tuft(3, ("", "CerisierRose"), 6)),
             m.proto("FleursViolettes", F.tuft(4, ("", "Violet"), 6)), m.proto("FleursRouges", F.tuft(5, ("", "FeuilleRouge"), 5)),
             m.proto("Champignons", F.mushroom(1))]
    for x, y, z, a in spots(300, 66, 284, .6, 4, 7):
        m.put(small[rng.integers(len(small))], x, y, z, rng.uniform(0, 6.28), rng.uniform(.8, 1.3), tag="Plante")
    for i in range(2):
        m.proto(f"Nenuphar{i}", P.lily(i)); m.proto(f"Koi{i}", P.koi(i))
    for k, n in (("Etang", 7), ("Etang2", 5), ("Lac", 12)):
        cx, cy, a, b = T.EAUX[k]
        for q in range(n):
            t, u = rng.uniform(0, 6.28), rng.uniform(.45, .8)
            m.put(f"Nenuphar{q % 2}", cx + math.cos(t) * a * u, cy + math.sin(t) * b * u, T.NIVEAU_EAU + .1, t,
                  anim=dict(type="flotte", amp=.12, tours=2, phase=q))
        for q in range(5):
            m.put(f"Koi{q % 2}", cx, cy, T.NIVEAU_EAU + .12, 0, 1.3,
                  anim=dict(type="nage", rayon=min(a, b) * (.35 + .09 * q), tours=1 if q % 2 else -1, phase=q * 1.3))
    for i in range(3):
        m.proto(f"Nuage{i}", P.cloud(i))
    for i in range(14):
        x, y = polar(rng.uniform(300, 430), -40 + i * 20)     # rien devant la vue du sud
        m.put(f"Nuage{i % 3}", x, y, rng.uniform(165, 230), rng.uniform(-.3, .3), rng.uniform(.8, 1.4), tag="Decor",
              anim=dict(type="derive", amp=14, tours=1, phase=i))
    for i in range(3):
        m.proto(f"Ronces{i}", F.bramble(60 + i))
    for x, y, z, a in spots(70, 60, 282, 2.2, 5, 9):
        m.put(f"Ronces{rng.integers(3)}", x, y, z, rng.uniform(0, 6.28), rng.uniform(.8, 1.6), tag="Mort")
    return m
