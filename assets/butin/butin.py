"""Les ressources que les insectes laissent tomber, sculptées en petits cubes dans Blender.

    python3 assets/butin/butin.py        (ou : blender -b -P assets/butin/butin.py)

Écrit butin.blend, butin.glb, apercu.png, et jeu/src/partage/Butins.luau : les mêmes modèles, découpés en boîtes
que le jeu assemble lui-même. Il n'y a donc rien à envoyer sur Roblox.
"""
import math, os
import bpy

ICI = os.path.dirname(os.path.abspath(__file__))
LUAU = os.path.join(ICI, "../../jeu/src/partage/Butins.luau")
PAS = 0.18  # taille d'un cube, en studs

# x vers la droite, y vers le haut, z vers l'avant
def grille(n, f):
    v = {}
    for x in range(-n, n + 1):
        for y in range(-n, n + 1):
            for z in range(-n, n + 1):
                c = f(x, y, z)
                if c:
                    v[x, y, z] = c
    return v

def carapace(x, y, z):
    # un dôme fendu en deux élytres, avec un bord clair et des taches
    r = (x / 6.4) ** 2 + (y / 5) ** 2 + (z / 7.4) ** 2
    if y < 0 or r > 1:
        return None
    if y == 0:
        return "#5a3a9c"
    if x == 0:
        return "#3c2470"
    if z > 4:
        return "#6b46b4"
    if (abs(x) in (3, 4) and z in (0, 1)) or (abs(x) in (2, 3) and z in (-4, -3)):
        return "#ffd257"
    return "#b98cff" if y >= 4 else "#9568dd"

def dard(x, y, z):
    # une goutte rayée qui se courbe jusqu'à une pointe sombre
    t = (y + 7) / 14
    if not 0 <= t <= 1:
        return None
    cx = 2.6 * t * t
    r = 3.3 * (1 - t) ** 0.8 + 0.35
    if y == -7:
        r = 2.2
    if (x - cx + 1) ** 2 + z ** 2 > r * r:
        return None
    if t > 0.72:
        return "#5a2a1c"
    return "#8a4a16" if (y + 7) % 4 == 3 else "#ffb01f"

def aile(x, y, z):
    # deux ailes fines et transparentes, avec leurs nervures
    if z not in (0,):
        return None
    y2 = y + 6
    if y2 < 0:
        return None
    for s in (-1, 1):
        a = s * 0.62
        u = x * math.cos(a) - y2 * math.sin(a)
        w = x * math.sin(a) + y2 * math.cos(a)
        lon = 12.5
        if 0 <= w <= lon:
            large = 3.3 * math.sin(math.pi * min(1, (w / lon) ** 0.75)) ** 0.7
            if abs(u) <= large:
                if abs(u) > large - 0.95:
                    return "#2f9fc4"
                if abs(u) < 0.5:
                    return "#e8ffff"
                return "#8ff4ff"
    return None

def lueur(x, y, z):
    # le ventre brillant d'une luciole, tenu par une petite coiffe
    if y > 3:
        r = 3.4 - (y - 4) * 0.9
        return "#4a3a2c" if y <= 6 and x * x + z * z <= r * r else None
    if x * x + (y + 1) ** 2 * 0.85 + z * z > 20:
        return None
    return "#fff6b0*" if y >= 1 else ("#ffb52e*" if y <= -4 else "#ffe04a*")

def essence(x, y, z):
    # une goutte de lumière rose au milieu de cinq pétales
    r = 3.1 * (1 - (y + 2) / 10) if y > -2 else 3.1
    if -4 <= y <= 7 and x * x + z * z + (min(0, y + 2) ** 2) * 1.6 <= r * r:
        return "#fff0ff*" if x + z < -1 and y > 0 else "#ff8cf0*"
    if -5 <= y <= -4:
        d = math.hypot(x, z)
        a = math.atan2(z, x)
        if d <= 7.2 * (0.55 + 0.45 * abs(math.cos(2.5 * a))):
            return "#ffd6fb" if d > 5 else "#ff9fe0"
    return None

def toile(x, y, z):
    # un tissu plié en trois, noué par un ruban
    if abs(x) > 6 or abs(z) > 5 or not -3 <= y <= 2:
        return None
    if z == 5 and y in (-2, 0, 2):
        return None
    if abs(x) <= 1:
        return "#d9438f"
    if y == 2 and (abs(abs(x) - 4) + abs(z)) <= 1:
        return "#ff8ae8"
    return "#ffe9fb" if y in (-2, 0, 2) else "#ffbfe9"

def corde(x, y, z):
    # une corde enroulée sur trois tours, avec le bout qui dépasse (cubes plus gros)
    if y not in (-1, 0, 1):
        return None
    a, b = max(abs(x), abs(z)), min(abs(x), abs(z))
    r = 4 if y != 0 else 3
    if 2 <= a <= r and a + b <= r + 2 and a + b >= 3:
        return "#b98a4a" if (x + z + y) % 3 == 0 else "#e6c07a"
    if y == -1 and z == 4 and 3 <= x <= 5:
        return "#f3d79a"
    return None

def feuille(x, y, z):
    # une feuille un peu creuse, avec sa nervure
    t = (y + 7) / 14
    if y < -5:
        return "#4f7a26" if x == 0 and z == 0 else None
    large = 5.2 * math.sin(math.pi * min(1, max(0, (y + 6) / 13)) ** 0.8)
    if abs(x) > large:
        return None
    if z != (1 if abs(x) >= 3 else 0):
        return None
    if x == 0:
        return "#c9f07a"
    if (y - abs(x)) % 4 == 0:
        return "#a4e052"
    return "#5fae2c" if abs(x) > large - 1 else "#7ad13a"

def pierre(x, y, z):
    # un caillou taillé à gros coups
    if y < -4:
        return None
    if abs(x) * 0.9 + abs(y) + abs(z) * 0.8 > 8.6 or abs(x - 1) > 5 or abs(z) > 5 or y > 4:
        return None
    if y >= 3:
        return "#d6d0e6"
    return "#8a83a6" if x + z > 4 or y <= -3 else "#b1abc7"

MODELES = [("carapace", carapace), ("dard", dard), ("aile", aile), ("lueur", lueur), ("essence", essence),
           ("toile", toile), ("corde", corde, 0.27), ("feuille", feuille), ("pierre", pierre)]
VOISINS = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]

def boites(v):
    """Le moins de boîtes possible ; un cube caché à l'intérieur peut prendre n'importe quelle couleur."""
    cache = {p for p in v if all((p[0] + a, p[1] + b, p[2] + c) in v for a, b, c in VOISINS)}
    reste = {p for p in v if p not in cache}
    res = []
    while reste:
        mieux = None
        for p in sorted(reste)[:: max(1, len(reste) // 60)]:
            c = v[p]
            for ordre in ((0, 1, 2), (1, 2, 0), (2, 0, 1), (2, 1, 0)):
                lo, hi = list(p), list(p)
                for axe in ordre:
                    for sens in (-1, 1):
                        while True:
                            cote = (lo if sens < 0 else hi)[axe] + sens
                            plan = [[range(lo[k], hi[k] + 1), [cote]][k == axe] for k in range(3)]
                            if all((x, y, z) in v and ((x, y, z) in cache or ((x, y, z) in reste and v[x, y, z] == c)) for x in plan[0] for y in plan[1] for z in plan[2]):
                                (lo if sens < 0 else hi)[axe] = cote
                            else:
                                break
                neufs = {q for q in reste if all(lo[k] <= q[k] <= hi[k] for k in range(3))}
                if not mieux or len(neufs) > len(mieux[0]):
                    mieux = (neufs, lo, hi, c)
        reste -= mieux[0]
        res.append(mieux[1:])
    return res

def matiere(c):
    m = bpy.data.materials.get(c)
    if not m:
        m = bpy.data.materials.new(c)
        m.use_nodes = True
        rvb = [(int(c[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5)] + [1]
        n = m.node_tree.nodes["Principled BSDF"]
        n.inputs["Base Color"].default_value = rvb
        n.inputs["Roughness"].default_value = 0.8
        if c.endswith("*"):
            n.inputs["Emission Color"].default_value = rvb
            n.inputs["Emission Strength"].default_value = 1.2
    return m

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    lignes = ["--!strict", "-- Généré par assets/butin/butin.py : ne pas modifier à la main.",
              "-- Le butin des insectes, en boîtes : { x, y, z, largeur, hauteur, profondeur, couleur, brille }", "return {"]
    for k, (nom, f, *gros) in enumerate(MODELES):
        pas = gros[0] if gros else PAS
        bs = boites(grille(8, f))
        me, mats, sommets, faces, qui = bpy.data.meshes.new(nom), [], [], [], []
        lignes.append(f"	{nom} = {{")
        for lo, hi, c in bs:
            t = [(hi[i] - lo[i] + 1) * pas for i in range(3)]
            m = [(hi[i] + lo[i]) / 2 * pas for i in range(3)]
            lignes.append("		{ " + ", ".join(f"{q:.4g}" for q in m + t) + f', "{c[:7]}"' + (", true" if c.endswith("*") else "") + " },")
            if c not in mats:
                mats.append(c)
                me.materials.append(matiere(c))
            b = len(sommets)
            for dx, dy, dz in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)):
                x, y, z = m[0] + dx * t[0] / 2, m[1] + dy * t[1] / 2, m[2] + dz * t[2] / 2
                sommets.append((x, -z, y))  # Blender a z vers le haut
            for q in ((0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)):
                faces.append([b + i for i in q])
                qui.append(mats.index(c))
        lignes.append("	},")
        me.from_pydata(sommets, [], faces)
        me.polygons.foreach_set("material_index", qui)
        o = bpy.data.objects.new(nom, me)
        o.location = ((k % 5 - 2) * 4, 0, -(k // 5) * 4)
        sc.collection.objects.link(o)
        print(nom, len(bs), "boîtes")
    lignes += ["} :: { [string]: { { any } } }", ""]
    open(LUAU, "w").write("\n".join(lignes))
    bpy.ops.export_scene.gltf(filepath=os.path.join(ICI, "butin.glb"))

    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 21
    cam.location, cam.rotation_euler = (0, -30, 10), (math.radians(68), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sol = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
    sol.data.energy, sol.rotation_euler = 3, (math.radians(40), math.radians(-25), 0)
    sc.collection.objects.link(sol)
    sc.world = bpy.data.worlds.new("Monde")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.12, 0.09, 0.2, 1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ICI, "butin.blend"), compress=True)
    sc.render.engine, sc.cycles.samples, sc.cycles.device = "CYCLES", 16, "CPU"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1000, 500
    sc.render.filepath = os.path.join(ICI, "apercu.png")
    bpy.ops.render.render(write_still=True)

main()
