"""Image de groupe : une nuit de défense. python apercus.py [largeur] [échantillons]"""
import math
import sys
from pathlib import Path

import base  # noqa: F401
import bpy
import scene
from base import Objet, bois, melange
from mathutils import Matrix

import mouvements as M
import perso
from catalogue import CATALOGUE

RACINE = Path(__file__).resolve().parent.parent
TMP = Path("/tmp/apercus")
compte = iter(range(10 ** 6))


def ajouter(m, nom, matrice, pose=None):
    n = next(compte)
    rig = scene.armature(m, f"{nom}{n}")
    o = scene.maillage(m, f"{nom}{n}", rig, TMP)
    o.active_material.node_tree.nodes["Math"].inputs[1].default_value = .8
    for os, (l, q) in (pose or {}).items():
        rig.pose.bones[os].location, rig.pose.bones[os].rotation_quaternion = l * m.taille, q
    rig.matrix_world = matrice
    return rig


def place(x, y, z=0, tour=0):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(tour), 4, "Z")


def objet(nom, niveau, x, y, z=0, tour=0, anim=None, instant=0.0):
    f = CATALOGUE[nom]
    m = f["fabrique"](niveau)
    pose = None
    if anim:
        n, fn = M.animations_de(nom, f, m)[anim]
        pose = M.echantillonner(m, n, fn)[round(instant * n)][1]
    return ajouter(m, nom, place(x, y, z, tour), pose)


def joueur(arme, niveau, instant, x, y, z=0, tour=0):
    f = CATALOGUE[arme]
    m = perso.mannequin()
    ici = place(x, y, z, tour)
    g = f["geste"]
    rig = ajouter(m, "Joueur", ici, perso.echantillonner(g)[round(instant * M.GESTES[g])][1])
    a = f["fabrique"](niveau)
    n, fn = M.animations_de(arme, f, a)["Action"]
    pose = M.echantillonner(a, n, fn)[round(instant * n)][1]
    bpy.context.view_layer.update()
    for cote in ("Right", "Left") if arme == "DagueDard" else ("Right",):
        pb = rig.pose.bones[cote + "Hand"]
        s = 1 if cote == "Right" else -1
        main = pb.matrix @ pb.bone.matrix_local.inverted() @ Matrix.Translation((s * 7.5 * perso.B, 0, perso.MAIN * perso.B))
        ajouter(a, arme, ici @ main @ perso.PRISE.to_4x4(), pose)


def insecte(espece, variante, anim, image, x, y, z=0, tour=180):
    fichier = RACINE.parent / "insectes" / "blend" / f"{espece}.blend"
    with bpy.data.libraries.load(str(fichier)) as (src, dst):
        dst.objects = [o for o in src.objects if o.endswith("_Rig") or o == variante]
        dst.actions = [f"{espece}_{anim}"]
    rig = next(o for o in dst.objects if o.type == "ARMATURE")
    corps = next(o for o in dst.objects if o.type == "MESH")
    for o in (rig, corps):
        bpy.context.collection.objects.link(o)
        o.hide_render = False
    act = dst.actions[0]
    # la pose est lue à une image précise puis figée : les autres objets n'ont pas la même durée
    rig.animation_data.action = act
    rig.animation_data.action_slot = act.slots[0]
    bpy.context.scene.frame_set(image)
    poses = {pb.name: (pb.location.copy(), pb.rotation_quaternion.copy()) for pb in rig.pose.bones}
    rig.animation_data.action = None
    for os, (l, q) in poses.items():
        rig.pose.bones[os].location, rig.pose.bones[os].rotation_quaternion = l, q
    rig.matrix_world = place(x, y, z, tour)


def cerisier(x, y, taille=.8):
    m = Objet(taille)
    m.joint("Tronc", "Racine", (0, 0, 0))
    m.tige("Tronc", [(0, 0, 0), (1, 0, 6), (0, 1, 12)], [2.2, 1.7, 1.5], bois(2, True))
    c = melange(("petale", "petale_c", "petale", "petale_s"), 5)
    for a, b, h, r in ((0, 0, 17, 7), (6, 2, 14, 5), (-6, -1, 14, 5), (1, -5, 14, 5), (0, 6, 15, 5)):
        m.bulle("Tronc", (a, b, h), (r, r, r * .62), c, ecraser=False)
    ajouter(m, "Cerisier", place(x, y))


def main(l=1920, ech=40):
    TMP.mkdir(exist_ok=True)
    scene.vider()
    objet("Portail", 2, 0, 0)
    for s in (-1, 1):
        objet("Pilier", 2, s * 13.6, 0)
        objet("Rempart", 1, s * 19.2, 0)
        objet("MurPorte" if s > 0 else "Meurtriere", 1, s * 27.2, 0, anim="Ouvrir", instant=1.0)
        objet("Pilier", 1, s * 32.8, 0)
        objet("Mur", 0, s * 38.4, 0)
        objet("Mur", 0, s * 46.4, 0)
        objet("Socle", 2, s * 10, -11)
    objet("Baliste", 1, -10, -11, 4.4, anim="Repos")
    objet("CristalSakura", 0, 10, -11, 4.4, anim="Repos", instant=.3)
    for nom, n, x, y, t, a, i in (("Tournesol", 0, -20.5, -12, 0, "Repos", 0), ("MoulinPetales", 0, 21, -13, 0, "Repos", .06),
                                  ("Ruche", 0, 30, -11, 0, "Repos", .2), ("Catapulte", 1, -31, -12, 0, "Repos", 0),
                                  ("TotemLucioles", 1, 40, -9, 0, "Repos", .1), ("LotusSoigneur", 0, 0, -13, 0, "Repos", 0),
                                  ("Dionee", 0, -15.5, 9.5, 12, "Tir", .3), ("MortierChampignon", 0, 15.5, 8.5, 0, "Repos", 0),
                                  ("CracheGraines", 0, -27, 9, -14, "Repos", 0), ("PommeDePin", 1, 27.5, 8.5, 12, "Repos", 0),
                                  ("PicsBambou", 1, 6, 12.5, 0, "Declenche", .3), ("Ronces", 0, -37, 11, 0, "Repos", 0),
                                  ("ChampignonRebond", 1, 38, 11, 0, "Repos", 0), ("FlaqueMiel", 0, -5.5, 11, 20, "Repos", .4)):
        objet(nom, n, x, y, 0, t, a, i)
    joueur("ArcBranche", 1, .5, -19, -2.5, 5.6, -10)
    joueur("SceptreFleur", 1, .5, 19, -2.5, 5.6, 8)
    joueur("EpeePetale", 1, .3, -9, 20, 0, 10)
    joueur("MasseTronc", 0, .4, 10, 21, 0, -12)
    joueur("LanceBambou", 1, .42, 20.5, 19, 0, -10)
    joueur("DagueDard", 1, .16, -20.5, 18.5, 0, -8)
    insecte("Scarabee", "Scarabee", "Marche", 5, 5, 34, 0, 172)
    insecte("Fourmi", "FourmiBraise", "Attaque", 9, -10.5, 29, 0, 176)
    insecte("Fourmi", "Fourmi", "Marche", 4, -22, 28, 0, 160)
    insecte("Mante", "ManteOrchidee", "Attaque", 9, 20, 32, 0, 186)
    insecte("Frelon", "Frelon", "Marche", 3, 31, 24, 6, 170)
    insecte("Frelon", "FrelonRoyal", "Marche", 7, -33, 22, 7, 195)
    for x, y, t in ((-46, -30, 1.1), (-24, -38, 1.3), (0, -36, 1.0), (24, -40, 1.35), (48, -28, 1.1), (-64, -14, 1.0), (66, -16, 1.0), (-2, -58, 1.5), (-52, -58, 1.5), (54, -60, 1.5)):
        cerisier(x, y, t)
    scene.decor(110)
    scene.camera((0, 7, 4.5), 94, 13, 24, 42)
    scene.rendu(l, round(l * 9 / 16), ech)
    r = bpy.context.scene.render
    r.image_settings.file_format = "JPEG"
    r.image_settings.quality = 92
    (RACINE / "apercus").mkdir(exist_ok=True)
    r.filepath = str(RACINE / "apercus" / "groupe.jpg")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main(*(int(a) for a in sys.argv[1:]))
