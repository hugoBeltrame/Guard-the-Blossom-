"""Icônes transparentes de 256 pixels pour les menus de fabrication : python icones.py [Nom ...]"""
import math
import sys
from pathlib import Path

import base  # noqa: F401
import bpy
import scene
from mathutils import Euler, Vector

import mouvements as M
from catalogue import CATALOGUE

RACINE = Path(__file__).resolve().parent.parent
TMP = Path("/tmp/icones")


def icone(nom, niveau):
    f = CATALOGUE[nom]
    scene.vider()
    TMP.mkdir(exist_ok=True)
    m = f["fabrique"](niveau)
    titre = f["modeles"][niveau]
    rig = scene.armature(m, nom)
    o = scene.maillage(m, titre, rig, TMP)
    o.active_material.node_tree.nodes["Math"].inputs[1].default_value = .6
    anims = M.animations_de(nom, f, m)
    if "Repos" in anims and nom != "PicsBambou":
        n, fn = anims["Repos"]
        for os, (l, q) in M.echantillonner(m, n, fn)[0][1].items():
            rig.pose.bones[os].location, rig.pose.bones[os].rotation_quaternion = l * m.taille, q
    armes = f["famille"] == "armes"
    tour = {"FrondeFourche": 25, "BouclierScarabee": 28, "Escalier": 212, "Rempart": 212}.get(nom, 68 if armes else 32)
    vue = Euler((math.radians(14 if armes else 24), 0, 0)).to_matrix() @ Euler((0, 0, math.radians(180 + tour))).to_matrix()
    if armes and nom not in ("BombeLuciole", "BouclierScarabee", "EventailPetale", "ArbaleteBambou", "CanonGraines"):
        vue = Euler((0, math.radians(38), 0)).to_matrix() @ vue      # en diagonale, comme dans un inventaire
    rig.rotation_euler = vue.to_euler()
    bpy.context.view_layer.update()
    me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    co = [vue @ v.co for v in me.vertices]
    a, b = [min(c[k] for c in co) for k in range(3)], [max(c[k] for c in co) for k in range(3)]
    scene.decor(2).hide_render = True
    bpy.data.objects["Soleil"].rotation_euler = (math.radians(50), 0, math.radians(-30))
    cam = scene.camera((0, 0, 0), 10)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(b[0] - a[0], b[2] - a[2]) * 1.08
    cam.location = Vector(((a[0] + b[0]) / 2, -200, (a[2] + b[2]) / 2))
    cam.rotation_euler = (math.radians(90), 0, 0)
    scene.rendu(256, 256, 24)
    r = bpy.context.scene.render
    r.film_transparent = True
    r.image_settings.color_mode = "RGBA"
    r.filepath = str(RACINE / "icones" / f"{titre}.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    for n in sys.argv[1:] or CATALOGUE:
        for i in range(len(CATALOGUE[n]["modeles"])):
            icone(n, i)
