"""Planche des box : python planche_box.py sortie.png"""
import math
import sys
from pathlib import Path

import box as B
import bpy
import scene
import mouvements as M
from mathutils import Matrix

scene.vider()
Path("/tmp/skins").mkdir(exist_ok=True)
for n, nom in enumerate(B.BOX):
    for k, (a, t) in enumerate((("Repos", 0), ("Secoue", .75), ("Ouvre", .3), ("Ouvre", 1))):
        m = B.box(n)
        rig = scene.armature(m, f"{nom}{k}")
        o = scene.maillage(m, f"{nom}{k}", rig, Path("/tmp/skins"))
        o.active_material.node_tree.nodes["Math"].inputs[1].default_value = 0
        d, fn, _ = B.ANIMS[a]
        for os, (l, q) in M.echantillonner(m, d, fn)[round(t * d)][1].items():
            rig.pose.bones[os].location, rig.pose.bones[os].rotation_quaternion = l * m.taille, q
        rig.matrix_world = Matrix.Translation(((1.5 - k) * 10.5, -n * 11, 0)) @ Matrix.Rotation(math.radians(-18), 4, "Z")
scene.decor(80)
scene.camera((0, -15, 1), 78, 0, 38, 50)
scene.rendu(1600, 1300, 8)
bpy.context.scene.render.filepath = sys.argv[1]
bpy.ops.render.render(write_still=True)
