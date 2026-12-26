"""Vidéo et image de groupe : python film.py film dossier [pas] | python film.py groupe image.jpg"""
import math
import sys
from pathlib import Path

import joueur as J
import bpy
import scene
from mathutils import Matrix

TMP = Path("/tmp/film")
# modèle, animation, image de début, image de fin
SUITE = [("Corps", "Mort", 0, 84), ("Bouton", "Pousse", 78, 114), ("Bouton", "Repos", 114, 150), ("Bouton", "Eclot", 150, 174),
         ("Fleur", "Eclosion", 170, 275), ("Corps", "Apparition", 198, 275)]
FIN = 275


def charger(nom, copie=""):
    m = J.CATALOGUE[nom][0]()
    rig = scene.armature(m, nom + copie)
    o = scene.maillage(m, nom + copie, rig, TMP)
    o.active_material.node_tree.nodes["Math"].inputs[1].default_value = .55
    return m, rig, o


def poser(m, rig, images, i):
    for os, (l, q) in images[min(i, len(images) - 1)][1].items():
        rig.pose.bones[os].location = l * m.taille
        rig.pose.bones[os].rotation_quaternion = q


def images_de(nom, anim, m):
    n, fn, _ = J.CATALOGUE[nom][1][anim]
    return J.echantillonner(m, n, fn)


def film(dossier, pas=2):
    Path(dossier).mkdir(parents=True, exist_ok=True)
    acteurs = {n: charger(n) for n in ("Corps", "Bouton", "Fleur")}
    poses = {(n, a): images_de(n, a, acteurs[n][0]) for n, a, *_ in SUITE}
    scene.decor(60)
    scene.camera((0, 0, 2.6), 17, 24, 16, 42)
    scene.rendu(960, 540, 6)
    r = bpy.context.scene.render
    r.image_settings.file_format = "JPEG"
    r.image_settings.quality = 95
    for k, f in enumerate(range(0, FIN, pas)):
        for n, (m, rig, o) in acteurs.items():
            o.hide_render = True
        for n, a, debut, fin in SUITE:
            if debut <= f < fin:
                m, rig, o = acteurs[n]
                o.hide_render = False
                poser(m, rig, poses[n, a], (f - debut) if a != "Apparition" else f - 170)
                s = max(.01, 1 - max(0, f - 74) / 10) if a == "Mort" else 1
                rig.matrix_world = Matrix.Scale(s, 4)
        r.filepath = f"{dossier}/{k:04d}.jpg"
        bpy.ops.render.render(write_still=True)


def groupe(sortie):
    for k, (nom, anim, t, x) in enumerate((("Corps", "Mort", .35, -13.5), ("Corps", "Mort", .62, -7.5), ("Bouton", "Repos", .2, -2),
                                           ("Fleur", "Eclosion", .55, 6), ("Corps", "Apparition", .5, 6), ("Corps", "Apparition", 1, 14.5))):
        m, rig, _ = charger(nom, str(k))
        im = images_de(nom, anim, m)
        poser(m, rig, im, round(t * (len(im) - 1)))
        rig.matrix_world = Matrix.Translation((-x, 0, 0)) @ Matrix.Rotation(math.radians(-12), 4, "Z")
    scene.decor(90)
    scene.camera((0, 0, 3), 43, 0, 15, 42)
    scene.rendu(1920, 860, 24)
    r = bpy.context.scene.render
    r.image_settings.file_format = "JPEG"
    r.image_settings.quality = 92
    r.filepath = sortie
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    TMP.mkdir(exist_ok=True)
    scene.vider()
    if sys.argv[1] == "film":
        film(sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 2)
    else:
        groupe(sys.argv[2])
