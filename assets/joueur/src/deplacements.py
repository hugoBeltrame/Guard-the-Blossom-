"""Les déplacements du personnage : marche, course, repos et saut, posés comme un animateur le ferait.

Les courbes de la jambe viennent de la vraie démarche humaine (hanche, genou, cheville au fil du pas).
La hauteur du bassin n'est pas inventée : on la mesure pour que le pied d'appui touche exactement le sol.

    python3 deplacements.py          écrit jeu/src/client/Pas.luau
    python3 deplacements.py blend    écrit aussi assets/joueur/blend/Deplacements.blend, une action par déplacement
"""
import math
import sys
from pathlib import Path

ICI = Path(__file__).resolve().parent
RACINE = ICI.parents[2]
N = 32                                   # images par cycle
CUISSE, TIBIA, CHEVILLE = .8, .88, .32   # longueurs d'une jambe R15, en studs
JAMBE = CUISSE + TIBIA + CHEVILLE
TALON, POINTE = .5, .5                   # le pied dépasse d'autant derrière et devant la cheville
OS = ["LowerTorso", "UpperTorso", "Head"] + [c + o for c in ("Right", "Left") for o in
      ("UpperLeg", "LowerLeg", "Foot", "UpperArm", "LowerArm", "Hand")]


def courbe(cles, lisse=1.2):
    """Cles [(phase, degrés)] sur un cycle -> N valeurs, sans cassure ni dépassement."""
    cles = sorted(cles)
    n = len(cles)
    xs = [c[0] for c in cles]
    ys = [c[1] for c in cles]
    h = [(xs[(i + 1) % n] - xs[i]) % 1 or 1 for i in range(n)]
    d = [(ys[(i + 1) % n] - ys[i]) / h[i] for i in range(n)]
    m = [0 if d[i - 1] * d[i] <= 0 else 3 * (h[i - 1] + h[i]) / ((2 * h[i] + h[i - 1]) / d[i - 1] + (h[i] + 2 * h[i - 1]) / d[i]) for i in range(n)]
    fin = N * 4
    v = []
    for k in range(fin):
        p = k / fin
        i = max((j for j in range(n) if xs[j] <= p), default=n - 1)
        t = ((p - xs[i]) % 1) / h[i]
        a, b = ys[i], ys[(i + 1) % n]
        v.append((2 * t ** 3 - 3 * t * t + 1) * a + (t ** 3 - 2 * t * t + t) * h[i] * m[i]
                 + (3 * t * t - 2 * t ** 3) * b + (t ** 3 - t * t) * h[i] * m[(i + 1) % n])
    # un léger lissage : les articulations n'ont pas d'à-coups
    r = int(lisse * 8)
    g = [math.exp(-(j / (lisse * 2.2)) ** 2 / 2) for j in range(-r, r + 1)]
    s = sum(g)
    return [sum(g[j + r] * v[(k * 4 + j) % fin] for j in range(-r, r + 1)) / s for k in range(N)]


def onde(moyenne, ampli, sommet, harmonique=1):
    """Une vague simple, au plus haut à la phase `sommet`."""
    return [moyenne + ampli * math.cos(2 * math.pi * harmonique * (k / N - sommet)) for k in range(N)]


def decale(v, f):
    d = round(f * N)
    return [v[(k + d) % N] for k in range(N)]


def pied_bas(hanche, genou, pied, bassin):
    """Point le plus bas de la jambe sous la hanche, et où il est devant ou derrière. Angles du monde, en degrés."""
    a = math.radians(hanche + bassin)
    b = a + math.radians(genou)
    c = b + math.radians(pied)
    # l'axe avant est positif devant ; une jambe à l'angle a pointe vers (sin a, -cos a)
    x = CUISSE * math.sin(a) + TIBIA * math.sin(b)
    y = -CUISSE * math.cos(a) - TIBIA * math.cos(b)
    bas = []
    for av in (-TALON, POINTE):
        bas.append((y - CHEVILLE * math.cos(c) + av * math.sin(c), x + CHEVILLE * math.sin(c) + av * math.cos(c)))
    return min(bas) + (bas[0][1], bas[1][1])


def cycle(c):
    """Assemble un cycle : `c` décrit le côté droit, le gauche fait pareil un demi-pas plus tard."""
    r = {os: [[0, 0, 0] for _ in range(N)] for os in OS}
    bassin = [[0, 0, 0] for _ in range(N)]
    for k in range(N):
        r["LowerTorso"][k] = [c["bassin_x"][k], c["bassin_y"][k], c["bassin_z"][k]]
        r["UpperTorso"][k] = [c["buste_x"][k], c["buste_y"][k], c["buste_z"][k]]
        # la tête reste stable : elle annule ce que fait le corps
        r["Head"][k] = [-(c["bassin_x"][k] + c["buste_x"][k]) * .92, -(c["bassin_y"][k] + c["buste_y"][k]) * .95, -(c["bassin_z"][k] + c["buste_z"][k]) * .9]
    for cote, s, f in (("Right", 1, 0), ("Left", -1, .5)):
        hanche, genou, pied = decale(c["hanche"], f), decale(c["genou"], f), decale(c["pied"], f)
        epaule, coude, ecart, rentre = (decale(c[n], f) for n in ("epaule", "coude", "ecart", "rentre"))
        for k in range(N):
            # la hanche part du bassin : on enlève ce qu'il penche, et la jambe ne suit pas son roulis
            r[cote + "UpperLeg"][k] = [hanche[k] - c["bassin_x"][k], -c["bassin_y"][k] * .6, -c["bassin_z"][k] + s * c["pieds"]]
            r[cote + "LowerLeg"][k] = [genou[k], 0, 0]
            r[cote + "Foot"][k] = [pied[k], 0, -s * c["pieds"]]
            r[cote + "UpperArm"][k] = [epaule[k], s * rentre[k], s * ecart[k]]
            r[cote + "LowerArm"][k] = [coude[k], 0, 0]
            r[cote + "Hand"][k] = [c["main"], 0, 0]
    # le pied d'appui touche le sol ; pendant le vol, le corps suit une courbe de saut
    appui = c["appui"]
    bas = {s: [pied_bas(decale(c["hanche"], f)[k], decale(c["genou"], f)[k], decale(c["pied"], f)[k], 0) for k in range(N)] for s, f in ((0, 0), (1, .5))}
    haut = [None] * N
    for k in range(N):
        p = k / N
        poses = [-bas[s][k][0] for s, f in ((0, 0), (1, .5)) if (p + f) % 1 <= appui + 1e-6]
        if poses:
            haut[k] = max(poses)
    for k in range(N):
        if haut[k] is None:
            i, j = k, k
            while haut[i % N] is None:
                i -= 1
            while haut[j % N] is None:
                j += 1
            u = (k - i) / (j - i)
            bassin[k][1] = haut[i % N] * (1 - u) + haut[j % N] * u + 4 * c["vol"] * u * (1 - u)
        else:
            bassin[k][1] = haut[k]
    y = [b[1] for b in bassin]
    for k in range(N):
        bassin[k] = [c["glisse"][k], ((y[k - 1] + 2 * y[k] + y[(k + 1) % N]) / 4 - JAMBE) / JAMBE, 0]
    # ce que parcourt le pied au sol, et donc la longueur d'un pas complet
    # (on suit le talon ou la pointe, celui des deux qui touche : rouler sur le pied n'est pas glisser)
    fin, d = int(appui * N), 0
    for k in range(fin):
        x = 2 if bas[0][k][1] == bas[0][k][2] else 3
        d += bas[0][k][x] - bas[0][k + 1][x]
    return r, bassin, d / (fin / N)


# Phase 0 : le talon droit touche le sol. Hanche : + devant. Genou : - plié. Pied : + pointe levée.
MARCHE = dict(
    appui=.6, vol=0, pieds=2.5, main=6,
    hanche=courbe([(0, 28), (.12, 21), (.3, 2), (.5, -19), (.59, -10), (.7, 18), (.84, 34), (.94, 31)]),
    genou=courbe([(0, -5), (.13, -17), (.34, -7), (.48, -14), (.59, -42), (.7, -70), (.84, -42), (.95, -7)]),
    pied=courbe([(0, 8), (.08, -4), (.3, 7), (.47, 12), (.6, -20), (.71, 2), (.86, 12)]),
    bassin_x=onde(-2, .8, .1, 2), bassin_y=onde(0, 6, .95), bassin_z=onde(0, 2.6, .15),
    buste_x=onde(-2, 1, .2, 2), buste_y=onde(0, -11, .97), buste_z=onde(0, -3.4, .17),
    glisse=onde(0, .045, .25),
    epaule=courbe([(0, -24), (.1, -22), (.3, 2), (.5, 24), (.6, 22), (.8, -4)]),
    coude=courbe([(0, 12), (.3, 16), (.55, 32), (.8, 18)]),
    ecart=onde(6, 1, .25), rentre=onde(5, 4, .5),
)
COURSE = dict(
    appui=.24, vol=.24, pieds=1.5, main=10,
    hanche=courbe([(0, 46), (.08, 24), (.16, -6), (.24, -35), (.32, -40), (.45, -12), (.6, 42), (.74, 68), (.87, 64)]),
    genou=courbe([(0, -18), (.08, -32), (.17, -24), (.25, -12), (.37, -66), (.5, -112), (.63, -108), (.76, -74), (.9, -22)]),
    pied=courbe([(0, 2), (.08, 13), (.16, 8), (.26, -38), (.4, -26), (.6, -4), (.8, 8), (.92, 5)]),
    bassin_x=onde(-7, 2, .1, 2), bassin_y=onde(0, 9, .88), bassin_z=onde(0, 3, .14),
    buste_x=onde(-9, 2.2, .2, 2), buste_y=onde(0, -19, .9), buste_z=onde(0, -4.5, .16),
    glisse=onde(0, .03, .16),
    epaule=courbe([(0, -38), (.08, -24), (.2, 22), (.32, 48), (.42, 44), (.6, -8), (.74, -46), (.86, -54)]),
    coude=courbe([(0, 78), (.18, 92), (.35, 112), (.55, 92), (.8, 68)]),
    ecart=onde(9, 3, .8), rentre=onde(14, 8, .35),
)


def repos():
    """Huit secondes debout : il respire, passe son poids d'une jambe à l'autre et jette un oeil autour de lui."""
    r = {os: [[0, 0, 0] for _ in range(N)] for os in OS}
    bassin = []
    for k in range(N):
        p = 2 * math.pi * k / N
        souffle = math.sin(3 * p)
        poids = math.tanh(1.6 * math.sin(p)) / math.tanh(1.6)      # il reste un moment sur chaque jambe
        bas = .022 + .008 * (1 - abs(poids)) + .004 * souffle
        dx = .05 * poids
        bassin.append([dx, -bas, 0])
        a = math.degrees(math.acos(1 - bas))
        roulis = math.degrees(math.atan(dx * 1.0))
        r["LowerTorso"][k] = [-1, 2.5 * poids, 1.6 * poids]
        r["UpperTorso"][k] = [-1 + 1.5 * souffle, -3.5 * poids, -3.2 * poids]
        tour = 9 * math.sin(p - .9) + 4 * math.sin(2 * p + .5)
        r["Head"][k] = [1.5 - 1.1 * math.sin(3 * p - .5), tour, 1.4 * poids]
        for cote, s, av in (("Right", 1, 5), ("Left", -1, -4)):
            libre = max(0, -s * poids)                             # la jambe sans poids se détend
            r[cote + "UpperLeg"][k] = [1 + a + av + 5 * libre, -s * 7 - 2.5 * poids, -roulis - 1.6 * poids + s * 4]
            r[cote + "LowerLeg"][k] = [-2 * a - 7 * libre, 0, 0]
            r[cote + "Foot"][k] = [a - av + 2 * libre, 0, roulis - s * 4]
            r[cote + "UpperArm"][k] = [2 + 1.6 * math.sin(3 * p - .8) + 1.5 * s * poids, s * 8, s * (6 + 1.3 * souffle) + 1.6 * poids]
            r[cote + "LowerArm"][k] = [13 + 2 * math.sin(3 * p - 1.3), 0, 0]
            r[cote + "Hand"][k] = [6, 0, 0]
    return r, bassin


def en_l_air(course):
    """Cinq poses, de l'élan (le corps monte) à la réception (il tombe). La jambe droite mène ; le jeu inverse un saut sur deux."""
    # hanche D, genou D, pied D, hanche G, genou G, pied G, épaule D, écart D, coude D, épaule G, écart G, coude G, bassin, buste
    poses = [
        (72, -88, -12, -28, -14, -38, -48, 14, 72, 56, 12, 96, -4, -6),
        (64, -84, -10, -24, -42, -32, -38, 26, 70, 46, 22, 86, -5, -7),
        (48, -64, -6, -12, -66, -24, -24, 44, 58, 28, 42, 66, -5, -8),
        (38, -36, 4, 2, -56, -10, -14, 62, 46, 10, 62, 50, -5, -11),
        (30, -20, 8, 10, -32, 2, -10, 70, 42, 2, 72, 44, -4, -12),
    ] if course else [
        (-8, -8, -36, -14, -12, -38, 74, 18, 34, 68, 18, 38, 2, 2),
        (22, -46, -24, 8, -38, -26, 52, 32, 44, 46, 32, 46, -2, -3),
        (42, -72, -14, 28, -62, -16, 26, 50, 50, 22, 50, 50, -4, -7),
        (30, -44, 0, 18, -38, -2, 4, 66, 42, 0, 68, 42, -4, -9),
        (22, -26, 6, 12, -24, 4, -8, 74, 36, -10, 76, 36, -3, -9),
    ]
    r = {os: [] for os in OS}
    for hd, gd, pd, hg, gg, pg, ed, cd, kd, eg, cg, kg, b, t in poses:
        r["LowerTorso"].append([b, 0, 0])
        r["UpperTorso"].append([t, (-6 if course else 0), 0])
        r["Head"].append([-(b + t) * .8, (5 if course else 0), 0])
        for cote, s, h, g, p, e, c, k in (("Right", 1, hd, gd, pd, ed, cd, kd), ("Left", -1, hg, gg, pg, eg, cg, kg)):
            r[cote + "UpperLeg"].append([h - b, 0, s * 4])
            r[cote + "LowerLeg"].append([g, 0, 0])
            r[cote + "Foot"].append([p, 0, 0])
            r[cote + "UpperArm"].append([e, s * 6, s * c])
            r[cote + "LowerArm"].append([k, 0, 0])
            r[cote + "Hand"].append([8, 0, 0])
    return r, [[0, 0, 0] for _ in poses]


def tous():
    m, bm, lm = cycle(MARCHE)
    c, bc, lc = cycle(COURSE)
    return {"Marche": (m, bm), "Course": (c, bc), "Repos": repos(), "Saut": en_l_air(False), "SautCourse": en_l_air(True)}, {"Marche": lm, "Course": lc}


APPUIS = {"Marche": MARCHE["appui"], "Course": COURSE["appui"]}


def ecrire():
    clips, longueurs = tous()
    t = ["--!strict", "-- Généré par assets/joueur/src/deplacements.py : ne pas modifier à la main.",
         "-- Par articulation, les angles x, y, z de chaque image, en millièmes de radian. « Bassin » : son décalage, en millièmes de jambe.",
         "-- `pas` : ce que parcourt un pas complet, en jambes.",
         "-- `appui` : la part du pas où le pied reste au sol.",
         "return {"]
    for nom, (r, b) in clips.items():
        t.append(f"\t{nom} = {{")
        t.append(f"\t\timages = {len(b)}, pas = {longueurs.get(nom, 0) / JAMBE:.3f}, appui = {APPUIS.get(nom, 1)},")
        t.append("\t\tBassin = { " + ", ".join(str(round(v * 1000)) for p in b for v in p) + " },")
        for os in OS:
            t.append(f"\t\t{os} = {{ " + ", ".join(str(round(math.radians(v) * 1000)) for p in r[os] for v in p) + " },")
        t.append("\t},")
    t.append("} :: { [string]: any }")
    (RACINE / "jeu/src/client/Pas.luau").write_text("\n".join(t) + "\n")
    print({k: round(v, 2) for k, v in longueurs.items()}, {k: (round(min(p[1] for p in b) * JAMBE, 2), round(max(p[1] for p in b) * JAMBE, 2)) for k, (r, b) in clips.items()})


def fichier_blender():
    sys.path[:0] = [str(RACINE / "assets/arsenal/src"), str(RACINE / "assets/insectes/src")]
    import bpy
    import perso
    import scene
    from mathutils import Quaternion
    scene.vider()
    textures = RACINE / "assets/joueur/textures"
    m = perso.mannequin()
    rig = scene.armature(m, "Personnage")
    scene.maillage(m, "Personnage", rig, textures)
    bpy.context.scene.render.fps = 30
    rig.animation_data_create()
    duree = {"Marche": 15, "Course": 13, "Repos": 240, "Saut": 24, "SautCourse": 24}
    for nom, (r, b) in tous()[0].items():
        act = bpy.data.actions.new(nom)
        act.use_fake_user = True
        rig.animation_data.action = act
        boucle = not nom.startswith("Saut")
        n = len(b)
        for k in range(n + (1 if boucle else 0)):
            image = 1 + duree[nom] * k / (n if boucle else n - 1)
            for os in OS:
                x, y, z = (math.radians(v) for v in r[os][k % n])
                pb = rig.pose.bones[os]
                pb.rotation_quaternion = Quaternion((1, 0, 0), x) @ Quaternion((0, 0, 1), y) @ Quaternion((0, -1, 0), z)
                pb.keyframe_insert("rotation_quaternion", frame=image, group=os)
                if os == "LowerTorso":
                    pb.location = (b[k % n][0] * JAMBE, 0, b[k % n][1] * JAMBE)
                    pb.keyframe_insert("location", frame=image, group=os)
    rig.animation_data.action = bpy.data.actions["Course"]
    bpy.context.scene.frame_end = 14
    bpy.ops.wm.save_as_mainfile(filepath=str(RACINE / "assets/joueur/blend/Deplacements.blend"), compress=True)


if __name__ == "__main__":
    ecrire()
    if "blend" in sys.argv:
        fichier_blender()
