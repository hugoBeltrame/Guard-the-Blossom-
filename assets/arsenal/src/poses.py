"""Planche d'images clés : python poses.py sortie.png Nom:Animation[:niveau] ... (6 instants par ligne)."""
import math
import sys
from pathlib import Path

import base  # noqa: F401
import bpy
import scene
from mathutils import Matrix, Vector

import mouvements as M
import perso
from catalogue import CATALOGUE

TMP = Path("/tmp/voir")


def poser(rig, m, pose):
    for os, (l, q) in pose.items():
        rig.pose.bones[os].location = l * m.taille
        rig.pose.bones[os].rotation_quaternion = q


def main(sortie, lignes, instants=7, azimut=40, l=1600):
    TMP.mkdir(exist_ok=True)
    scene.vider()
    z = 0
    larg = 0
    for ligne in lignes:
        nom, anim, *niv = ligne.split(":")
        niv = int(niv[0]) if niv else 0
        f = CATALOGUE[nom]
        haut = 9 if f["famille"] == "armes" else 14
        pas = 7 if f["famille"] == "armes" else (27 if nom == "Portail" else 11)
        if anim in ("Tir",):
            pas = 13
        mod = f["fabrique"](niv)
        n, fn = M.animations_de(nom, f, mod)[anim]
        images = M.echantillonner(mod, n, fn)
        gestes = perso.echantillonner(f["geste"]) if f["famille"] == "armes" and anim == "Action" else None
        z -= haut
        base_, man = None, None
        for k in range(instants):
            i = round(k * n / (instants - 1))
            rig = scene.armature(mod, f"{nom}{k}{z}")
            if base_ is None:
                base_ = scene.maillage(mod, f"{nom}{z}", rig, TMP)
                base_.active_material.node_tree.nodes["Math"].inputs[1].default_value = .55
            else:
                o = base_.copy()
                bpy.context.collection.objects.link(o)
                o.parent = rig
                o.modifiers[0].object = rig
            poser(rig, mod, images[i][1])
            place = Matrix.Translation((k * pas, 0, z)) @ Matrix.Rotation(math.radians(180 + azimut), 4, "Z")
            if gestes:
                mm = perso.mannequin()
                r2 = scene.armature(mm, f"P{k}{z}")
                if man is None:
                    man = scene.maillage(mm, f"P{z}", r2, TMP)
                else:
                    o = man.copy()
                    bpy.context.collection.objects.link(o)
                    o.parent = r2
                    o.modifiers[0].object = r2
                poser(r2, mm, gestes[i][1])
                r2.matrix_world = place
                bpy.context.view_layer.update()
                pb = r2.pose.bones["RightHand"]
                main_ = pb.matrix @ pb.bone.matrix_local.inverted()
                creux = Matrix.Translation((7.5 * perso.B, 0, perso.MAIN * perso.B))
                rig.matrix_world = place @ main_ @ creux @ perso.PRISE.to_4x4()
            else:
                rig.matrix_world = place
            larg = max(larg, k * pas)
    sol = scene.decor(4)
    sol.hide_render = True
    bpy.data.objects["Soleil"].rotation_euler = (math.radians(50), 0, math.radians(-30))
    cam = scene.camera((0, 0, 0), 10)
    cam.data.type = "ORTHO"
    a = math.radians(10)
    H = -z + 3
    cible = Vector((larg / 2, 0, z / 2 + 4))
    cam.location = cible + 200 * Vector((0, -math.cos(a), math.sin(a)))
    cam.rotation_euler = (math.radians(90) - a, 0, 0)
    W = larg + 12
    cam.data.ortho_scale = max(W, H)
    cible.z += 1
    scene.rendu(l, int(l * min(1.3, H / W)), 6)
    bpy.context.scene.render.filepath = sortie
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    kw = {k: int(v) for k, v in (a.split("=") for a in sys.argv[2:] if "=" in a)}
    main(sys.argv[1], [a for a in sys.argv[2:] if "=" not in a], **kw)
