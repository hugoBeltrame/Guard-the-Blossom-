"""Planche des skins : python planche.py sortie.png Theme1,Theme2 [Arme1,Arme2]"""
import math
import sys
from pathlib import Path

import skins as S
import bpy
import scene
from mathutils import Euler, Vector


def planche(sortie, themes, armes, l=1800):
    scene.vider()
    tmp = Path("/tmp/skins")
    tmp.mkdir(exist_ok=True)
    mat = Euler((math.radians(10), 0, 0)).to_matrix() @ Euler((0, 0, math.radians(180 - 62))).to_matrix()
    z, large = 0, 0
    for t in themes:
        x, bas = 0, 0
        for a in armes:
            m = S.skin(a, t)
            rig = scene.armature(m, f"{a}{t}")
            o = scene.maillage(m, f"{a}{t}", rig, tmp)
            o.active_material.node_tree.nodes["Math"].inputs[1].default_value = 0
            rig.rotation_euler = mat.to_euler()
            co = [mat @ v.co for v in o.data.vertices]
            x0, x1, z0, z1 = min(c.x for c in co), max(c.x for c in co), min(c.z for c in co), max(c.z for c in co)
            rig.location = (x - x0, 0, z - z1)
            x += x1 - x0 + .5
            bas = max(bas, z1 - z0)
        large = max(large, x)
        z -= bas + .6
    scene.decor(4).hide_render = True
    bpy.data.objects["Soleil"].rotation_euler = (math.radians(50), 0, math.radians(-30))
    cam = scene.camera((0, 0, 0), 10)
    cam.data.type = "ORTHO"
    cam.rotation_euler = (math.radians(90), 0, 0)
    cam.location = (large / 2 - .25, -300, z / 2)
    cam.data.ortho_scale = max(large, -z)
    scene.rendu(l, int(l * -z / large), 6)
    bpy.context.scene.render.filepath = sortie
    bpy.ops.render.render(write_still=True)


planche(sys.argv[1], sys.argv[2].split(","), sys.argv[3].split(",") if len(sys.argv) > 3 else list(S.ARMES))
