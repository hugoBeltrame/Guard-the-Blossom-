"""Planche d'aperçu : python voir.py sortie.png Espece Anim1,Anim2... [instants]  (une ligne par animation)"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

import catalogue as A
import scene

TMP = Path("/tmp/voir")


def main(sortie, espece, anims, par=8):
    TMP.mkdir(exist_ok=True)
    scene.vider()
    ins = A.ESPECES[espece][0](False)
    large = max(max(abs(b[0]), abs(b[1])) for b in ins.blocs) * ins.taille * 2 + 3
    haut = large * .8 + 2
    bpy.ops.object.select_all(action="DESELECT")
    vert = scene._simple("Herbe", "#4fc21c")
    mod = None
    for ligne, anim in enumerate(anims):
        im = A.echantillonner(ins, espece, anim)
        for k in range(par):
            rig = scene.armature(ins, f"{anim}{k}")
            if mod is None:
                mod = scene.maillage(ins, espece, rig, TMP)
                mod.active_material.node_tree.nodes["Math"].inputs[1].default_value = .55
            else:
                o = mod.copy()
                bpy.context.collection.objects.link(o)
                o.parent = rig
                o.modifiers[0].object = rig
            for os, (l, q) in im[round(k * (len(im) - 1) / (par - 1))][1].items():
                rig.pose.bones[os].location = l * ins.taille
                rig.pose.bones[os].rotation_quaternion = q
            place = Vector((k * large, 0, -ligne * haut))
            rig.matrix_world = Matrix.Translation(place) @ Matrix.Rotation(math.radians(215), 4, "Z")
            bpy.ops.mesh.primitive_cube_add(size=1, location=place - Vector((0, 0, .5)))
            c = bpy.context.object
            c.scale = (large * .97, large, 1)
            c.data.materials.append(vert)
    sol = scene.decor(4)
    sol.hide_render = True
    cam = scene.camera((0, 0, 0), 10)
    cam.data.type = "ORTHO"
    a = math.radians(14)
    n = len(anims)
    cible = Vector(((par - 1) * large / 2, 0, -(n - 1) * haut / 2 + haut * .32))
    cam.location = cible + 200 * Vector((0, -math.cos(a), math.sin(a)))
    cam.rotation_euler = (math.radians(90) - a, 0, 0)
    L, H = par * large, n * haut + 1
    cam.data.ortho_scale = max(L, H)
    cam.data.clip_end = 500
    scene.rendu(1600, int(1600 * H / L), 2)
    bpy.context.scene.render.filepath = sortie
    bpy.ops.render.render(write_still=True)


main(sys.argv[1], sys.argv[2], sys.argv[3].split(","), int(sys.argv[4]) if len(sys.argv) > 4 else 8)
