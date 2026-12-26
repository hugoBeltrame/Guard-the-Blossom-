"""Gestes du personnage, un par type d'arme.

On décrit où va l'arme (position de la poignée et orientation) ; les bras suivent par
cinématique inverse. Seuls le buste, la tête et les bras bougent : dans Roblox, le
joueur peut donc continuer à courir pendant qu'il frappe.

Sortie : un KeyframeSequence R15 par geste (.rbxmx), avec un marqueur « Impact ».
"""
import math
from xml.sax.saxutils import escape

from base import Objet, bruit
from mathutils import Euler, Matrix, Quaternion, Vector

from mouvements import GESTES, IMPACTS, cles, fronde, tirer_arc  # noqa: F401

B = .2                                   # taille d'un bloc du mannequin, en studs
R15 = {   # os -> (parent, articulation) en blocs ; mêmes noms que le squelette R15
    "LowerTorso": ("Racine", (0, 0, 11)), "UpperTorso": ("LowerTorso", (0, 0, 12)), "Head": ("UpperTorso", (0, 0, 20)),
    "RightUpperArm": ("UpperTorso", (5, 0, 17.5)), "RightLowerArm": ("RightUpperArm", (7.5, 0, 14)), "RightHand": ("RightLowerArm", (7.5, 0, 10)),
    "LeftUpperArm": ("UpperTorso", (-5, 0, 17.5)), "LeftLowerArm": ("LeftUpperArm", (-7.5, 0, 14)), "LeftHand": ("LeftLowerArm", (-7.5, 0, 10)),
    "RightUpperLeg": ("LowerTorso", (2.5, 0, 10)), "RightLowerLeg": ("RightUpperLeg", (2.5, 0, 6)), "RightFoot": ("RightLowerLeg", (2.5, 0, 1.6)),
    "LeftUpperLeg": ("LowerTorso", (-2.5, 0, 10)), "LeftLowerLeg": ("LeftUpperLeg", (-2.5, 0, 6)), "LeftFoot": ("LeftLowerLeg", (-2.5, 0, 1.6)),
}
MAIN = 8.7                               # hauteur du creux de la main, bras le long du corps
PRISE = Matrix.Rotation(math.radians(-90), 3, "X")   # orientation par défaut d'un Tool dans la main
ANIMES = ["UpperTorso", "Head"] + [c + o for c in ("Right", "Left") for o in ("UpperArm", "LowerArm", "Hand")]


def mannequin(_=0):
    m = Objet(B)
    for os, (parent, tete) in R15.items():
        m.joint(os, parent, tete)
    b = m.boite
    b("UpperTorso", (-5, -2.5, 12), (5, 2.5, 20), lambda x, y, z: "or" if 12 < z < 13 else ("petale" if abs(x) < 1 else "haut"))
    b("LowerTorso", (-5, -2.5, 10), (5, 2.5, 12), "bas")
    b("Head", (-3, -3, 20), (3, 3, 26), "peau")
    b("Head", (-4, -4, 24), (4, 3, 28), lambda x, y, z: "ecorce" if z > 25 or y < -1 else None)
    b("Head", (-4, -4, 20), (4, -2, 25), "ecorce")
    for x in (-2, 1):
        m.blocs[(x, 2, 22)] = m.blocs[(x, 2, 23)] = ("Head", "noir")
    m.fleur("Head", (4, 0, 25), 0, 1)
    for s, c in ((1, "Right"), (-1, "Left")):
        x0, x1 = (5, 10) if s > 0 else (-10, -5)
        b(c + "UpperArm", (x0, -2.5, 14), (x1, 2.5, 20), "haut")
        b(c + "LowerArm", (x0, -2.5, 10), (x1, 2.5, 14), lambda x, y, z: "petale" if z > 13 else "peau")
        b(c + "Hand", (x0, -2.5, 8), (x1, 2.5, 10), "peau")
        x0, x1 = (0, 5) if s > 0 else (-5, 0)
        b(c + "UpperLeg", (x0, -2.5, 6), (x1, 2.5, 10), "bas")
        b(c + "LowerLeg", (x0, -2.5, 2), (x1, 2.5, 6), "bas")
        b(c + "Foot", (x0, -2.5, 0), (x1, 2.5, 2), "ecorce")
    return m


# -- cinématique inverse d'un bras -----------------------------------------
def _repere(d, n):
    d = d.normalized()
    n = (n - d * n.dot(d)).normalized()
    return Matrix((d, n, d.cross(n))).transposed()


def bras(cote, cible, pole, orient, torse):
    """Rotations locales (épaule, coude, poignet) pour amener la main sur `cible` (repère racine)."""
    s = 1 if cote == "Right" else -1
    ep, co, ma = (Vector(R15[cote + o][1]) for o in ("UpperArm", "LowerArm", "Hand"))
    inv = torse.inverted()
    c, r = inv @ cible, inv.to_3x3()
    orient = r @ orient if orient else None
    pole = Vector((s * pole[0], pole[1], pole[2]))
    # la prise est un peu sous le poignet : on place le poignet en tenant compte de l'orientation
    creux = Vector((0, 0, MAIN - ma.z))
    if orient:
        c = c - orient @ creux
    a, b = co - ep, ma - co
    d = c - ep
    la, lb = a.length, b.length
    l = min(max(d.length, abs(la - lb) + .3), (la + lb) * .995)
    u = d.normalized()
    x = (la * la - lb * lb + l * l) / (2 * l)
    p = (pole - u * pole.dot(u)).normalized()
    a2 = u * x + p * math.sqrt(max(0, la * la - x * x))
    b2 = u * l - a2
    n0, n1 = a.cross(b), a2.cross(b2)
    # garde le devant du bras vers l'avant autant que possible
    r1 = _repere(a2, n1) @ _repere(a, n0).transposed()
    r2 = _repere(b2, n1) @ _repere(b, n0).transposed()
    q1, q2 = r1.to_quaternion(), (r1.transposed() @ r2).to_quaternion()
    q3 = (r2.transposed() @ orient).to_quaternion() if orient else Quaternion()
    return q1, q2, q3


# -- les gestes : (temps, poignée xyz, orientation de l'arme xyz, buste xyz) ---
# Orientation 0 = arme dressée, tranchant devant ; X négatif = pointe vers l'avant.
GARDE = ((6.5, 6, 13), (-28, 0, 0), (0, 0, 0))
CLES = {
    "Epee": [(0, *GARDE), (.28, (10, 1, 20), (38, 22, -25), (4, 0, -28)), (.44, (4, 9.5, 14), (-88, 0, 18), (-8, 0, 12)),
             (.58, (-2.5, 8, 10), (-128, 0, 55), (-10, 0, 30)), (1, *GARDE)],
    "Recolte": [(0, *GARDE), (.32, (7, -1, 22), (58, 10, 0), (12, 0, -18)), (.5, (4, 9.5, 12), (-84, 0, 0), (-16, 0, 8)),
                (.62, (4, 9, 13), (-74, 0, 0), (-13, 0, 7)), (1, *GARDE)],
    "Lourd": [(0, *GARDE), (.34, (3, -1, 23), (72, 0, 0), (17, 0, -6)), (.42, (3, 0, 23.5), (64, 0, 0), (17, 0, -6)),
              (.5, (2, 9, 11), (-94, 0, 0), (-25, 0, 0)), (.64, (2, 9, 11.4), (-88, 0, 0), (-24, 0, 0)), (1, *GARDE)],
    "Estoc": [(0, (6, 4, 13), (-80, 0, 0), (0, 0, 0)), (.26, (7.5, -2, 14.5), (-88, 0, 4), (3, 0, -32)), (.42, (3.5, 10, 16), (-91, 0, 0), (-9, 0, 26)),
              (.55, (3.5, 9.8, 16), (-91, 0, 0), (-9, 0, 24)), (1, (6, 4, 13), (-80, 0, 0), (0, 0, 0))],
    "Faux": [(0, (5, 6, 13), (-30, 0, 10, 20), (0, 0, 0)), (.3, (9, 1.5, 15), (-66, 0, -95, 80), (0, 0, -42)), (.48, (3, 9.5, 13), (-78, 0, -5, 90), (-7, 0, 4)),
             (.62, (-4, 7, 13), (-72, 0, 75, 90), (-3, 0, 42)), (1, (5, 6, 13), (-30, 0, 10, 20), (0, 0, 0))],
    "Dagues": [(0, (6, 6.5, 14), (-40, 0, 12), (0, 0, 0)), (.16, (9, 1, 18), (20, 0, -30), (0, 0, -24)), (.28, (1, 9.5, 14), (-95, 0, 40), (-7, 0, 26)),
               (.5, (7, 3, 13), (-50, 0, 0), (0, 0, 22)), (.66, (8, 1, 13), (-50, 0, 0), (-7, 0, -30)), (1, (6, 6.5, 14), (-40, 0, 12), (0, 0, 0))],
    "Parade": [(0, (6, 6, 14), (0, 0, -15), (0, 0, 0)), (.2, (1, 8.6, 16.5), (0, 0, 0), (-5, 0, 14)), (.42, (1, 8.2, 16.3), (0, 0, 0), (-4, 0, 14)),
               (.55, (1, 9.7, 16.5), (-8, 0, 0), (-12, 0, 18)), (.68, (1, 8.6, 16.5), (0, 0, 0), (-6, 0, 14)), (1, (6, 6, 14), (0, 0, -15), (0, 0, 0))],
    "Sort": [(0, (7, 6, 13), (-8, 0, 0), (0, 0, 0)), (.32, (6, 3, 21.5), (18, 0, 0), (11, 0, -10)), (.5, (4, 9.8, 16.5), (-48, 0, 0), (-13, 0, 8)),
             (.68, (4, 9.6, 16.5), (-44, 0, 0), (-11, 0, 8)), (1, (7, 6, 13), (-8, 0, 0), (0, 0, 0))],
    "TirArc": [(0, (5, 8, 14.5), (0, 0, 0), (0, 0, 0)), (.12, (2.5, 9.6, 17), (0, 0, 0), (0, 0, 24)), (.6, (2.5, 9.6, 17), (0, 0, 0), (2, 0, 28)),
               (.66, (2.5, 9.8, 17.3), (-6, 0, 0), (0, 0, 24)), (.82, (2.5, 9.4, 17), (0, 0, 0), (0, 0, 20)), (1, (5, 8, 14.5), (0, 0, 0), (0, 0, 0))],
    "TirArbalete": [(0, (3.5, 7.5, 16.5), (0, 0, 0), (0, 0, 0)), (.14, (3.5, 7.5, 16.5), (0, 0, 0), (0, 0, 0)), (.2, (3.5, 5.6, 17), (13, 0, 0), (8, 0, 0)),
                    (.4, (3.5, 6.5, 14.5), (-22, 0, 0), (-4, 0, 0)), (.84, (3.5, 6.5, 14.5), (-22, 0, 0), (-4, 0, 0)), (1, (3.5, 7.5, 16.5), (0, 0, 0), (0, 0, 0))],
    "TirFronde": [(0, (5, 8, 14), (0, 0, 0), (0, 0, 0)), (.16, (2.5, 9.6, 15), (0, 0, 0), (0, 0, 24)), (.56, (2.5, 9.6, 15), (0, 0, 0), (3, 0, 28)),
                  (.64, (2.5, 9.8, 15.4), (-14, 0, 0), (-4, 0, 22)), (1, (5, 8, 14), (0, 0, 0), (0, 0, 0))],
    "TirCanon": [(0, (4, 7, 14), (0, 0, 0), (0, 0, 0)), (.14, (4, 7.4, 14), (-3, 0, 0), (-3, 0, 0)), (.24, (4.5, 3.4, 15.5), (26, 0, 0), (15, 0, -10)),
                 (.42, (4, 6, 14.2), (6, 0, 0), (3, 0, 0)), (1, (4, 7, 14), (0, 0, 0), (0, 0, 0))],
    "Lancer": [(0, (6.5, 6.5, 14), (0, 0, 0), (0, 0, 0)), (.3, (9, -3.5, 21), (40, 0, 0), (13, 0, -34)), (.46, (5, 8.5, 20), (-45, 0, 0), (-12, 0, 22)),
               (.62, (1, 8, 12), (-100, 0, 0), (-18, 0, 32)), (1, (6.5, 6.5, 14), (0, 0, 0), (0, 0, 0))],
    "Fouet": [(0, *GARDE), (.3, (9, -2, 22), (55, 0, -10), (12, 0, -28)), (.5, (4.5, 9.6, 16), (-80, 0, 0), (-12, 0, 16)), (.66, (4, 9, 14), (-95, 0, 6), (-13, 0, 18)), (1, *GARDE)],
    "Eventail": [(0, (5, 6.5, 14), (-10, 0, 0), (0, 0, 0)), (.32, (-3, 7, 15), (-10, 0, 75), (0, 0, 32)), (.42, (-3, 7, 15), (-10, 0, 78), (0, 0, 34)),
                 (.54, (9, 7, 16), (-35, 0, -70), (-5, 0, -30)), (.68, (9.4, 6, 16), (-35, 0, -80), (-4, 0, -34)), (1, (5, 6.5, 14), (-10, 0, 0), (0, 0, 0))],
}
# Main gauche tenant l'arme : point sur l'arme, en studs (x, avant, haut).
GAUCHE = {"Recolte": (0, 0, -1.1), "Lourd": (0, 0, -1.3), "Estoc": (0, 0, 1.4), "Faux": (0, 0, 1.5), "TirArbalete": (0, 1.7, .5), "TirCanon": (0, 1.5, .2)}


def orientation(angles):
    """Angles X, Y, Z ; un quatrième fait tourner l'arme sur son manche."""
    x, y, z, vrille = (*angles, 0)[:4]
    return Euler([math.radians(v) for v in (x, y, z)], "XYZ").to_quaternion() @ Quaternion((0, 0, 1), math.radians(vrille))


def _interpoler(liste, t):
    for a, b in zip(liste, liste[1:]):
        if t <= b[0]:
            f = (t - a[0]) / (b[0] - a[0])
            f = f * f * (3 - 2 * f)
            q = [orientation(k[2]) for k in (a, b)]
            return Vector(a[1]).lerp(Vector(b[1]), f), q[0].slerp(q[1], f), Vector(a[3]).lerp(Vector(b[3]), f)
    return Vector(liste[-1][1]), orientation(liste[-1][2]), Vector(liste[-1][3])


def geste(nom, t):
    """Pose complète : {os: (décalage, quaternion)}."""
    pos, rot, buste = _interpoler(CLES[nom], t)
    qb = Euler([math.radians(v) for v in buste], "XYZ").to_quaternion()
    pivot = Vector(R15["UpperTorso"][1])
    torse = Matrix.Translation(pivot) @ qb.to_matrix().to_4x4() @ Matrix.Translation(-pivot)
    main = rot.to_matrix() @ PRISE.transposed()     # arme = main · PRISE
    pose = {os: (Vector(), Quaternion()) for os in ["Racine", *R15]}
    pose["UpperTorso"] = (Vector(), qb)
    pose["Head"] = (Vector(), Euler([math.radians(-v * .7) for v in buste], "XYZ").to_quaternion())
    for os, q in zip(("UpperArm", "LowerArm", "Hand"), bras("Right", pos, (.7, -.5, -1), main, torse)):
        pose["Right" + os] = (Vector(), q)

    libre = torse @ Vector((-8.4, 3.2, 10.5))
    orient = None
    if nom in GAUCHE:
        cible, orient = pos + rot @ (Vector(GAUCHE[nom]) / B), main
    elif nom == "TirArc":                       # la main suit la corde
        tenu = cles(t, (.02, 0), (.1, 1), (.6, 1), (.7, 0))
        corde = pos + rot @ (Vector((0, -6 - 12 * (tirer_arc(t) if t < .6 else 1), 0)) * .16 / B)
        cible = libre.lerp(corde, tenu)
    elif nom == "TirFronde":
        k = cles(t, (0, .1), (.44, 1), (.56, 1))
        a = math.radians(86 * k)
        poche = Vector((0, -1.5 - 11 * math.sin(a), 16 - 11 * math.cos(a))) * .15 / B
        cible = libre.lerp(pos + rot @ poche, cles(t, (.02, 0), (.14, 1), (.57, 1), (.7, 0)))
    elif nom == "Dagues":                       # la main gauche frappe en second
        cible = Vector((-6, 6.5, 14)).lerp(Vector((-9, 1, 18)), cles(t, (.3, 0), (.5, 1), (.62, 0)))
        cible = cible.lerp(Vector((-1, 9.5, 14)), cles(t, (.54, 0), (.66, 1), (.78, .8), (1, 0)))
        r = cles(t, (0, -40), (.3, -40), (.5, 20), (.66, -95), (1, -40))
        z = cles(t, (0, -12), (.3, -12), (.5, 30), (.66, -40), (1, -12))
        orient = Euler((math.radians(r), 0, math.radians(z)), "XYZ").to_matrix() @ PRISE.transposed()
    elif nom == "Sort":
        cible = libre.lerp(torse @ Vector((-7, 8, 17)), cles(t, (.2, 0), (.5, 1), (.7, 1), (1, 0)))
    elif nom == "Lancer":
        cible = libre.lerp(torse @ Vector((-5, 9, 18)), cles(t, (0, 0), (.3, 1), (.5, 0)))
    else:
        cible = libre
    for os, q in zip(("UpperArm", "LowerArm", "Hand"), bras("Left", cible, (.7, -.5, -1), orient, torse)):
        pose["Left" + os] = (Vector(), q)
    return pose


def echantillonner(nom):
    n = GESTES[nom]
    res, avant = [], {}
    for i in range(n + 1):
        pose = geste(nom, i / n)
        for os, (_, q) in pose.items():
            if os in avant and avant[os].dot(q) < 0:
                q.negate()
            avant[os] = q
        res.append((i + 1, pose))
    return res


# -- export Roblox ---------------------------------------------------------
def rbxmx(nom, ips=30):
    """KeyframeSequence R15. Blender (x, y, z) devient Roblox (x, z, -y)."""
    n, impacts = GESTES[nom], [round(i * GESTES[nom]) for i in IMPACTS[nom]]
    ref = iter(range(10 ** 6))
    images = echantillonner(nom)
    enfants = {}
    for os, (parent, _) in R15.items():
        enfants.setdefault("HumanoidRootPart" if parent == "Racine" else parent, []).append(os)

    def pose_xml(os, pose):
        q = pose[os][1] if os in pose else Quaternion()
        m = Quaternion((q.w, q.x, q.z, -q.y)).to_matrix()
        r = "".join(f"<R{i}{j}>{m[i][j]:.6g}</R{i}{j}>" for i in range(3) for j in range(3))
        # poids 0 : le tronc bas garde l'animation de marche du joueur
        poids = 1 if os in ANIMES else 0
        dedans_ = "".join(pose_xml(e, pose) for e in enfants.get(os, []) if e in ANIMES or e == "LowerTorso")
        return (f'<Item class="Pose" referent="RBX{next(ref)}"><Properties><CoordinateFrame name="CFrame"><X>0</X><Y>0</Y><Z>0</Z>{r}</CoordinateFrame>'
                f'<string name="Name">{os}</string><float name="Weight">{poids}</float></Properties>{dedans_}</Item>')
    corps = []
    for i, (_, pose) in enumerate(images):
        if i % 2 and i not in impacts and i != n:
            continue                            # une image sur deux suffit, Roblox interpole
        marque = (f'<Item class="KeyframeMarker" referent="RBX{next(ref)}"><Properties><string name="Name">Impact</string>'
                  f'<string name="Value">{impacts.index(i) + 1}</string></Properties></Item>') if i in impacts else ""
        corps.append(f'<Item class="Keyframe" referent="RBX{next(ref)}"><Properties><string name="Name">Keyframe</string>'
                     f'<float name="Time">{i / ips:.5g}</float></Properties>{marque}{pose_xml("HumanoidRootPart", pose)}</Item>')
    return ('<roblox version="4">\n<Item class="KeyframeSequence" referent="RBX%d"><Properties><bool name="Loop">false</bool>'
            '<token name="Priority">2</token><string name="Name">%s</string></Properties>\n%s\n</Item>\n</roblox>\n'
            % (next(ref), escape("Geste_" + nom), "\n".join(corps)))
