"""Export pour Roblox : maillages en .glb (a passer dans le 3D Importer) et plan de placement en .luau.

    python export_roblox.py

Chaque maillage s'appelle Proto__Couleur__role et n'est exporte qu'une fois. Le plan donne, pour chaque
placement, le CFrame et la taille : la position des pieces a l'import n'a donc pas d'importance.
Axes : Blender (x, y, z) -> Roblox (x, z, -y).
"""
import math
import os
import sys
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_map as B
import layout
import terrain as T
from palette import PALETTE

OUT = os.path.join(HERE, "..", "export")
LUA = os.path.join(HERE, "..", "roblox")
MAX_TRIS = 20000              # limite par MeshPart
FICHIERS = [("1_terrain", ("Sol_", "Eau_")), ("2_montagnes_iles", ("Montagne", "PicLointain", "Colonnes", "Ile", "Nuage")),
            ("3_sakura_et_objets", ("",))]


def num(v):
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def vec(v):
    return "{" + ",".join(num(a) for a in v) + "}"


def rbx(v):
    return (v[0], v[2], -v[1])


def rgb(h):
    return "Color3.fromRGB(%d,%d,%d)" % tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def anim(a):
    if not a:
        return ""
    f = [f'type="{a["type"]}"']
    for k in ("amp", "tours", "phase", "rayon"):
        if k in a:
            f.append(f"{k}={num(a[k])}")
    if "bob" in a:
        f.append("bob={%s}" % ",".join(f"{k}={num(a['bob'][k])}" for k in ("amp", "tours", "phase")))
    return ",anim={" + ",".join(f) + "}"


def main():
    os.makedirs(OUT, exist_ok=True); os.makedirs(LUA, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.collection.objects.link(bpy.data.objects.new("CORRUPTION", None))
    bpy.data.objects["CORRUPTION"]["corruption"] = 0.0
    B.corruption_group()
    white = bpy.data.materials.new("Blanc_import")     # la vraie couleur est posee dans Roblox
    m = layout.build()
    models, files, worst = [], {k: [] for k, _ in FICHIERS}, 0
    for name, parts in m.protos.items():
        rows = []
        for role, g in parts:
            allv = np.concatenate([np.concatenate(p["v"]) for p in g.parts.values()])
            piv = (allv.min(0) + allv.max(0)) / 2      # meme pivot que dans Blender pour balancer et retrecir
            if role == "liane":
                piv[2] = allv[:, 2].max()
            for key, v, lo, t, col in g.arrays():
                tris = int((t - 2).sum())
                worst = max(worst, tris)
                assert tris <= MAX_TRIS, (name, key, tris)
                c = (v.min(0) + v.max(0)) / 2          # Roblox place une MeshPart par le centre de sa boite
                n = f"{name}__{key}__{role}"
                me = B.mesh(n, key, v - c, lo, t, col)
                me.materials.clear(); me.materials.append(white)
                ob = bpy.data.objects.new(n, me); sc.collection.objects.link(ob)
                files[next(f for f, pre in FICHIERS if name.startswith(pre))].append(ob)
                s = v.max(0) - v.min(0)
                rows.append(f'{{"{n}",{vec(rbx(c))},{vec((s[0], s[2], s[1]))},{vec(rbx(piv - c))}}}')
        models.append(f'["{name}"]={{{",".join(rows)}}}')
    for f, obs in files.items():
        for o in sc.objects:
            o.select_set(False)
        for i, o in enumerate(obs):                    # ranges en grille, plus lisible a l'import
            o.location = ((i % 20) * 4, (i // 20) * 4, 0) if f.startswith("3") else (0, 0, 0)
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f + ".glb"), export_format="GLB", use_selection=True,
                                  export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                                  export_animations=False, export_texcoords=False, export_materials="EXPORT")
        print(f, len(obs), "maillages")

    L = ["-- Genere par assets/map/blender/export_roblox.py : ne pas modifier a la main.", "local M = {}", "", "M.Palette = {"]
    for k, (live, dead, el, ed) in PALETTE.items():
        L.append(f"\t{k} = {{vivant={rgb(live)}, mort={rgb(dead)}, neonVivant={str(el >= 2).lower()}, neonMort={str(ed >= 2).lower()}}},")
    L += ["}", "", "-- modele -> { {maillage, centre, taille, pivot depuis le centre}, ... }", "M.Modeles = {"] + ["\t" + r + "," for r in models] + ["}", ""]
    L += ["-- placements : modele, position du pied, rotation Y, echelle", "M.Placements = {"]
    for p in m.places:
        x = f'\t{{m="{p["proto"]}",p={vec(rbx(p["pos"]))},r={num(p["yaw"])},s={num(p["scale"])}'
        if p["tag"]:
            x += f',tag="{p["tag"]}"'
        if p["rmort"] is not None:
            x += f',rmort={num(p["rmort"])}'
        L.append(x + anim(p["anim"]) + "},")
    L += ["}", "", "-- cascades : boites {centre, taille, rotation Y}", "M.Cascades = {"]
    for n, boxes in m.chutes:
        L.append(f"\t{n} = {{" + ",".join("{%s,%s,%s}" % (vec(rbx(c)), vec((s[0], s[2], s[1])), num(w)) for c, s, w in boxes) + "},")
    L += ["}", "", "-- collisions du sol : x, z, hauteur, largeur x, largeur z", "M.Collisions = {"]
    L += ["\t" + vec((x, -y, h, sx, sy)) + "," for x, y, h, sx, sy in m.collisions]
    L += ["}", "", "-- chemins des insectes, du terrier vers l'arbre", "M.Chemins = {"]
    for p in m.chemins:
        L.append("\t{" + ",".join(vec(rbx(q)) for q in p[::-3]) + "},")
    L += ["}", "", "return M", ""]
    open(os.path.join(LUA, "MapData.luau"), "w").write("\n".join(L))
    print("max triangles par maillage", worst, "| placements", len(m.places))


if __name__ == "__main__":
    main()
