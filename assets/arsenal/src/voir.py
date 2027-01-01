"""Planche de contrôle : python voir.py sortie.png Nom1 Nom2 ... [azimut=25 colonnes=8 niveau=0]"""
import math
import sys
from pathlib import Path

import base  # noqa: F401  (ajoute le dossier des insectes au chemin)
import bpy
import scene
from mathutils import Euler, Vector

from catalogue import CATALOGUE


def planche(sortie, noms, azimut=0, hauteur=12, niveau=-1, l=1600, colonnes=8, animer=None):
    scene.vider()
    tmp = Path("/tmp/voir")
    tmp.mkdir(exist_ok=True)
    rot = Euler((math.radians(hauteur), 0, math.radians(180 + azimut)))
    x = z = haut = large = 0
    n = 0
    for nom in noms:
        fiche = CATALOGUE[nom]
        for i in range(len(fiche["modeles"])) if niveau < 0 else [niveau]:
            m = fiche["fabrique"](i)
            rig = scene.armature(m, f"{nom}{i}")
            o = scene.maillage(m, fiche["modeles"][i], rig, tmp)
            o.active_material.node_tree.nodes["Math"].inputs[1].default_value = .55
            if animer:
                animer(rig, m, nom)
            rig.rotation_euler = Euler((math.radians(hauteur), 0, 0)).to_matrix().to_4x4().to_euler()
            mat = Euler((math.radians(hauteur), 0, 0)).to_matrix() @ Euler((0, 0, math.radians(180 + azimut))).to_matrix()
            rig.rotation_euler = mat.to_euler()
            bpy.context.view_layer.update()
            ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
            co = [mat @ v.co for v in ev.vertices]
            a, b, c, d = min(c.x for c in co), max(c.x for c in co), min(c.z for c in co), max(c.z for c in co)
            rig.location = (x - a, 0, z - c)
            x += b - a + .8
            large, haut = max(large, x), max(haut, d - c)
            n += 1
            t = o.data.vertices
            print(nom, i, len(o.data.polygons) * 2, "tri", [round(max(c.co[k] for c in t) - min(c.co[k] for c in t), 1) for k in range(3)], flush=True)
            if n % colonnes == 0:
                x, z, haut = 0, z - 0, haut
                bas = haut
                for r in bpy.data.objects:
                    if r.type == "ARMATURE":
                        r.location.z += bas + 1
                haut = 0
    objs = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    zs = [(o.matrix_world @ Vector(c)).z for o in objs for c in o.bound_box]
    sol = scene.decor(4)
    sol.hide_render = True
    bpy.data.objects["Soleil"].rotation_euler = (math.radians(50), 0, math.radians(-30))
    cam = scene.camera((0, 0, 0), 10)
    cam.data.type = "ORTHO"
    cam.rotation_euler = (math.radians(90), 0, 0)
    cam.location = (large / 2 - .4, -300, (min(zs) + max(zs)) / 2)
    H = max(zs) - min(zs) + 1
    ratio = min(1.2, H / (large + 1))
    cam.data.ortho_scale = max(large + 1, H)
    scene.rendu(l, int(l * ratio), 8)
    bpy.context.scene.render.filepath = sortie
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    kw = {k: int(v) for k, v in (a.split("=") for a in sys.argv[2:] if "=" in a)}
    planche(sys.argv[1], [a for a in sys.argv[2:] if "=" not in a], **kw)
