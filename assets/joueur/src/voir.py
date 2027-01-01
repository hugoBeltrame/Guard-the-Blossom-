"""Planche d'aperçu : python voir.py sortie.png [mort|apparition|bouton] [instants]"""
import math
import sys
from pathlib import Path

import joueur as J
import bpy
import scene
from mathutils import Matrix, Vector

TMP = Path("/tmp/voir")


def pose(rig, m, images):
    for os, (l, q) in images.items():
        rig.pose.bones[os].location = l * m.taille
        rig.pose.bones[os].rotation_quaternion = q


def main(sortie, quoi, n=12, par=6, azimut=35):
    TMP.mkdir(exist_ok=True)
    scene.vider()
    troupe = {"mort": [("Corps", "Mort", 0)], "apparition": [("Corps", "Apparition", 0), ("Fleur", "Eclosion", 0)], "bouton": [("Bouton", "Pousse", 0)],
              "repos": [("Bouton", "Repos", 0)], "attente": [("Bouton", "Attente", 0)], "eclot": [("Bouton", "Eclot", 0)],
              **{f"victoire{i}": [("Corps", f"Victoire{i}", 0)] for i in range(1, 5)}}[quoi]
    px, pz = (9, 9.5) if quoi == "apparition" else (8, 7) if quoi == "mort" else (6, 8) if quoi.startswith("vic") else (4.5, 6)
    for nom, anim, _ in troupe:
        fab, anims = J.CATALOGUE[nom]
        m = fab()
        img, fn, _ = anims[anim]
        duree = J.CATALOGUE["Fleur"][1]["Eclosion"][0] if quoi == "apparition" else img
        im = J.echantillonner(m, img, fn)
        mod = None
        for k in range(n):
            rig = scene.armature(m, f"{nom}{k}")
            if mod is None:
                mod = scene.maillage(m, nom, rig, TMP)
                mod.active_material.node_tree.nodes["Math"].inputs[1].default_value = .55
            else:
                o = mod.copy()
                bpy.context.collection.objects.link(o)
                o.parent = rig
                o.modifiers[0].object = rig
            pose(rig, m, im[min(img, round(k * duree / (n - 1)))][1])
            rig.matrix_world = Matrix.Translation((k % par * px, 0, -(k // par) * pz)) @ Matrix.Rotation(math.radians(180 + azimut), 4, "Z")
    # un petit socle opaque par instant : ce qui est sous terre reste caché
    for k in range(n):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(k % par * px, 0, -(k // par) * pz - .5))
        c = bpy.context.object
        c.scale = (px * .97, 7, 1)
        c.data.materials.append(scene._simple("Herbe", "#4fc21c"))
    sol = scene.decor(4)
    sol.hide_render = True
    lignes = math.ceil(n / par)
    cam = scene.camera((0, 0, 0), 10)
    cam.data.type = "ORTHO"
    a = math.radians(12)
    cible = Vector(((par - 1) * px / 2, 0, -(lignes - 1) * pz / 2 + 2.6))
    cam.location = cible + 200 * Vector((0, -math.cos(a), math.sin(a)))
    cam.rotation_euler = (math.radians(90) - a, 0, 0)
    W, H = par * px, lignes * pz + 1
    cam.data.ortho_scale = max(W, H)
    scene.rendu(1500, int(1500 * H / W), 4)
    bpy.context.scene.render.filepath = sortie
    bpy.ops.render.render(write_still=True)


main(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 12)
