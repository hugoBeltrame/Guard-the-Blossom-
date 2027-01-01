"""Les déplacements du personnage : marche, course, repos et saut, posés comme un animateur le ferait.

On dessine le chemin des pieds : posé, le pied recule avec le sol et roule du talon à la pointe ; en l'air, il passe au-dessus.
Hanche et genou s'en déduisent, ici pour le personnage de Blender et dans le jeu pour les vraies jambes de chaque joueur.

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


def cheville(x, h, a, talon=TALON, pointe=POINTE, haut=CHEVILLE):
    """Où est la cheville quand le pied, posé à plat, serait en `x` : il roule sur son talon (a > 0) ou sur sa pointe (a < 0)."""
    a = math.radians(a)
    if a >= 0:
        return x - talon + talon * math.cos(a) - haut * math.sin(a), h + talon * math.sin(a) + haut * math.cos(a)
    a = -a
    return x + pointe - pointe * math.cos(a) + haut * math.sin(a), h + pointe * math.sin(a) + haut * math.cos(a)


def jambe(x, y):
    """Hanche et genou, en degrés, pour amener la cheville à `x` devant la hanche et `y` dessous."""
    d = min(math.hypot(x, y), (CUISSE + TIBIA) * .998)
    devant = math.atan2(x, y)
    a = math.acos(max(-1, min(1, (CUISSE ** 2 + d * d - TIBIA ** 2) / (2 * CUISSE * d))))
    g = math.pi - math.acos(max(-1, min(1, (CUISSE ** 2 + TIBIA ** 2 - d * d) / (2 * CUISSE * TIBIA))))
    return math.degrees(devant + a), -math.degrees(g)


def trajet(c):
    """Le chemin d'un pied : première moitié posé au sol, deuxième moitié en l'air. x en jambes, h en jambes, angle en degrés."""
    x = []
    av, ar = c["pose"], c["pose"] - c["foulee"]
    for k in range(N):
        q = k / N * 2
        if q <= 1:
            x.append(av + (ar - av) * q)            # le pied recule aussi vite que le sol : il ne glisse pas
        else:
            t, m = q - 1, -c["foulee"] * c["suite"]
            x.append((2 * t ** 3 - 3 * t * t + 1) * ar + (t ** 3 - 2 * t * t + t) * m + (3 * t * t - 2 * t ** 3) * av + (t ** 3 - t * t) * m)
    h = [0 if k <= N // 2 else max(0, v) for k, v in enumerate(courbe([(.25, 0), (.5, 0)] + [(.5 + t / 2, v) for t, v in c["garde"]], .3))]
    a = courbe([(t / 2, v) for t, v in c["roule"]] + [(.5 + t / 2, v) for t, v in c["vole"]], .5)
    return x, h, a


def lire(v, q):
    q = q % 1 * N
    k = int(q)
    return v[k % N] + (v[(k + 1) % N] - v[k % N]) * (q - k)


def cycle(c):
    """Assemble un cycle : `c` décrit le côté droit, le gauche fait pareil un demi-pas plus tard."""
    r = {os: [[0, 0, 0] for _ in range(N)] for os in OS}
    bassin = [[0, 0, 0] for _ in range(N)]
    for k in range(N):
        r["LowerTorso"][k] = [c["bassin_x"][k], c["bassin_y"][k], c["bassin_z"][k]]
        r["UpperTorso"][k] = [c["buste_x"][k], c["buste_y"][k], c["buste_z"][k]]
        # la tête reste stable : elle annule ce que fait le corps
        r["Head"][k] = [-(c["bassin_x"][k] + c["buste_x"][k]) * .92, -(c["bassin_y"][k] + c["buste_y"][k]) * .95, -(c["bassin_z"][k] + c["buste_z"][k]) * .9]
    x, h, a = trajet(c)
    for k in range(N):
        bassin[k] = [c["glisse"][k], c["haut"][k], 0]
    for cote, s, f in (("Right", 1, 0), ("Left", -1, .5)):
        epaule, coude, ecart, rentre = (decale(c[n], f) for n in ("epaule", "coude", "ecart", "rentre"))
        for k in range(N):
            p, t = (k / N + f) % 1, c["appui"]
            q = p / t / 2 if p < t else .5 + (p - t) / (1 - t) / 2
            pa = lire(a, q)
            cx, cy = cheville(lire(x, q) * JAMBE, lire(h, q) * JAMBE, pa)
            hanche, genou = jambe(cx, (1 + c["haut"][k]) * JAMBE - cy)
            # la hanche part du bassin : on enlève ce qu'il penche, et la jambe ne suit pas son roulis
            r[cote + "UpperLeg"][k] = [hanche - c["bassin_x"][k], -c["bassin_y"][k], -c["bassin_z"][k] + s * c["pieds"]]
            r[cote + "LowerLeg"][k] = [genou, 0, 0]
            r[cote + "Foot"][k] = [pa - hanche - genou, 0, -s * c["pieds"]]
            r[cote + "UpperArm"][k] = [epaule[k], s * rentre[k], s * ecart[k]]
            r[cote + "LowerArm"][k] = [coude[k], 0, 0]
            r[cote + "Hand"][k] = [c["main"], 0, 0]
    return r, bassin


# Phase 0 : le talon droit touche le sol. Hanche : + devant. Genou : - plié. Pied : + pointe levée.
MARCHE = dict(
    appui=.6, pieds=2.5, main=6,
    # posé `pose` devant la hanche, il recule de `foulee` ; `suite` : il continue un peu derrière avant de revenir
    pose=.5, foulee=1.1, suite=.35, haut=onde(-.062, .022, .3, 2),
    roule=[(0, 17), (.17, 0), (.45, 0), (.72, -2), (.86, -14), (1, -36)],
    vole=[(.14, -46), (.45, -18), (.72, 8), (.9, 18)],
    garde=[(.2, .05), (.5, .07), (.8, .045), (1, 0)],
    bassin_x=onde(-2, .8, .1, 2), bassin_y=onde(0, 6, .95), bassin_z=onde(0, 2.6, .15),
    buste_x=onde(-2, 1, .2, 2), buste_y=onde(0, -11, .97), buste_z=onde(0, -3.4, .17),
    glisse=onde(0, .045, .25),
    epaule=courbe([(0, -24), (.1, -22), (.3, 2), (.5, 24), (.6, 22), (.8, -4)]),
    coude=courbe([(0, 12), (.3, 16), (.55, 32), (.8, 18)]),
    ecart=onde(6, 1, .25), rentre=onde(5, 4, .5),
)
COURSE = dict(
    appui=.22, pieds=1.5, main=10,
    pose=.45, foulee=1.25, suite=.9, haut=onde(-.085, .04, .36, 2),
    roule=[(0, 5), (.2, 0), (.5, 0), (.75, -14), (1, -48)],
    vole=[(.14, -66), (.36, -84), (.6, -44), (.82, -4), (.94, 6)],
    garde=[(.16, .1), (.38, .24), (.62, .24), (.84, .09), (1, 0)],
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
    return {"Marche": cycle(MARCHE), "Course": cycle(COURSE), "Repos": repos(), "Saut": en_l_air(False), "SautCourse": en_l_air(True)}


def ecrire():
    """Au sol, le jeu reçoit le chemin des pieds et plie les jambes de chaque corps pour le suivre ; en l'air, les angles des jambes."""
    t = ["--!strict", "-- Généré par assets/joueur/src/deplacements.py : ne pas modifier à la main.",
         "-- Par articulation, les angles x, y, z de chaque image, en millièmes de radian. « Bassin » : son décalage, en millièmes de jambe.",
         "-- « Pied » : avance, garde au sol (millièmes de jambe) et angle (millièmes de radian) ; première moitié posé, deuxième moitié en l'air.",
         "-- `foulee` : ce que recule un pied posé, en jambes ; `appui` : la part du pas où il reste au sol.",
         "return {"]
    for nom, (r, b) in tous().items():
        c = {"Marche": MARCHE, "Course": COURSE}.get(nom)
        t.append(f"\t{nom} = {{")
        t.append(f"\t\timages = {len(b)}," + (f" foulee = {c['foulee']}, appui = {c['appui']}," if c else ""))
        t.append("\t\tBassin = { " + ", ".join(str(round(v * 1000)) for p in b for v in p) + " },")
        if c:
            t.append("\t\tPied = { " + ", ".join(f"{round(x * 1000)}, {round(h * 1000)}, {round(math.radians(a) * 1000)}" for x, h, a in zip(*trajet(c))) + " },")
        for os in OS:
            if nom.startswith("Saut") or not os.endswith("Leg") and not os.endswith("Foot"):
                t.append(f"\t\t{os} = {{ " + ", ".join(str(round(math.radians(v) * 1000)) for p in r[os] for v in p) + " },")
        t.append("\t},")
    t.append("} :: { [string]: any }")
    (RACINE / "jeu/src/client/Pas.luau").write_text("\n".join(t) + "\n")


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
    for nom, (r, b) in tous().items():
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
