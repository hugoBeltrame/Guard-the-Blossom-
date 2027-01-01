"""Fabrique tout : .blend, FBX, textures et insectes.json.

    pip install bpy numpy
    python build.py                 # tout
    python build.py Fourmi Mante    # seulement ces espèces
    python build.py --sans-fbx Ryu  # sans les FBX, que le jeu n'utilise pas (il prend jeu/outils/paquet.py)
"""
import json
import sys
from pathlib import Path

import bpy
import numpy as np

import catalogue as A
import scene
from catalogue import ESPECES

RACINE = Path(__file__).resolve().parent.parent
BOUCLES = ("Repos", "Marche")
SANS_FBX = "--sans-fbx" in sys.argv


def creer_action(rig, ins, espece, anim):
    """Image 0 = pose de repos du squelette, l'animation commence à l'image 1."""
    act = bpy.data.actions.new(f"{espece}_{anim}")
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    images = A.echantillonner(ins, espece, anim)
    neutre = {os: ((0, 0, 0), (1, 0, 0, 0)) for os in images[0][1]}
    toutes = [(0, neutre)] + images
    bouge = {os for os in neutre if any(r[os][0].length > 1e-6 for _, r in images)}
    slot = act.slots.new("OBJECT", rig.name) if not act.slots else act.slots[0]
    rig.animation_data.action_slot = slot
    temps = np.array([i for i, _ in toutes], float)
    for os in neutre:
        if os == "Racine":
            continue
        chemin = f'pose.bones["{os}"].'
        pistes = [("rotation_quaternion", k, [r[os][1][k] for _, r in toutes]) for k in range(4)]
        if os in bouge:
            pistes += [("location", k, [r[os][0][k] * ins.taille for _, r in toutes]) for k in range(3)]
        for prop, k, valeurs in pistes:
            fc = act.fcurve_ensure_for_datablock(rig, chemin + prop, index=k, group_name=os)
            fc.keyframe_points.add(len(temps))
            co = np.empty(len(temps) * 2)
            co[0::2], co[1::2] = temps, valeurs
            fc.keyframe_points.foreach_set("co", co)
            for kp in fc.keyframe_points:
                kp.interpolation = "LINEAR"
            fc.keyframe_points[0].interpolation = "CONSTANT"
            fc.update()
    act.use_frame_range = True
    act.frame_start, act.frame_end = 1, images[-1][0]
    act.use_cyclic = anim in BOUCLES
    return act


def exporter(chemin, objets, animation=False):
    if SANS_FBX:
        return
    chemin.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objets:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objets[0]
    bpy.ops.export_scene.fbx(
        filepath=str(chemin), use_selection=True, object_types={"ARMATURE", "MESH"},
        add_leaf_bones=False, primary_bone_axis="Y", secondary_bone_axis="X",
        axis_forward="-Z", axis_up="Y", apply_scale_options="FBX_SCALE_NONE",
        mesh_smooth_type="FACE", use_mesh_modifiers=False,
        bake_anim=animation, bake_anim_use_nla_strips=False, bake_anim_use_all_actions=False,
        bake_anim_simplify_factor=0, path_mode="COPY" if not animation else "STRIP",
        embed_textures=not animation)


def construire(espece):
    fabrique, nom_elite = ESPECES[espece]
    sc = scene.vider()
    textures = RACINE / "textures"
    textures.mkdir(exist_ok=True)
    ins = fabrique(False)
    rig = scene.armature(ins, espece)
    base = scene.maillage(ins, espece, rig, textures)
    ins2 = fabrique(True)
    assert ins2.os == ins.os, f"{espece} : la variante doit garder le même squelette"
    elite = scene.maillage(ins2, nom_elite, rig, textures)
    actions = {a: creer_action(rig, ins, espece, a) for a in A.DUREES[espece]}

    # .blend de travail, avec toutes les actions
    rig.animation_data.action = actions["Repos"]
    sc.frame_start, sc.frame_end = 1, A.DUREES[espece]["Repos"]
    sc.frame_set(1)
    elite.hide_set(True)
    elite.hide_render = True
    (RACINE / "blend").mkdir(exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(RACINE / "blend" / f"{espece}.blend"), relative_remap=True)

    # FBX : la lueur est réglée dans Roblox, on ne garde que la couleur
    for o in (base, elite):
        arbre = o.active_material.node_tree
        for lien in list(arbre.links):
            if lien.to_socket.name.startswith("Emission"):
                arbre.links.remove(lien)
        next(n for n in arbre.nodes if n.type == "BSDF_PRINCIPLED").inputs["Emission Strength"].default_value = 0
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.location, pb.rotation_quaternion = (0, 0, 0), (1, 0, 0, 0)
    dossier = RACINE / "fbx" / espece
    for o in (base, elite):
        exporter(dossier / f"{o.name}.fbx", [rig, o])
    for a, act in actions.items():
        rig.animation_data.action = act
        rig.animation_data.action_slot = act.slots[0]
        sc.frame_start, sc.frame_end = 1, A.DUREES[espece][a] + 1
        sc.frame_set(0)     # le FBX retient la pose de repos comme référence
        exporter(dossier / "animations" / f"{espece}_{a}.fbx", [rig, base], True)

    infos = {}
    for a, n in A.DUREES[espece].items():
        infos[a] = {"duree_s": round(n / 30, 3), "boucle": a in BOUCLES}
    infos["Attaque"]["impacts_s"] = [round(i * A.DUREES[espece]["Attaque"] / 30, 3) for i in A.IMPACTS[espece]]
    if espece in A.BOSS:
        infos["Attaque2"]["impacts_s"] = [round(i * A.DUREES[espece]["Attaque2"] / 30, 3) for i in A.IMPACTS2[espece]]
        infos["Rage"]["bascule_s"] = round(A.BASCULE * A.DUREES[espece]["Rage"] / 30, 3)
    if espece in A.PAS:
        pas, appui, nombre = A.PAS[espece]
        infos["Marche"]["vitesse_studs_s"] = round(nombre * pas * ins.taille / (appui * A.DUREES[espece]["Marche"] / 30), 2)
    fiche = {"variante": nom_elite, "boss": espece in A.BOSS, "vole": espece not in A.PAS and espece != "VerLotus", "os": len(ins.os), "modeles": {}, "animations": infos}
    for o in (base, elite):
        co = np.array([v.co for v in o.data.vertices])
        fiche["modeles"][o.name] = {
            "triangles": 2 * len(o.data.polygons),
            "taille_studs": [round(float(v), 1) for v in co.max(0) - co.min(0)],
            "bas_du_corps_studs": round(float(co[:, 2].min()), 1)}
    return fiche


if __name__ == "__main__":
    fichier = RACINE / "insectes.json"
    for nom in [a for a in sys.argv[1:] if a[0] != "-"] or ESPECES:
        fiche = construire(nom)
        tout = json.loads(fichier.read_text()) if fichier.exists() else {}
        tout[nom] = fiche
        fichier.write_text(json.dumps({k: tout[k] for k in ESPECES if k in tout}, indent=2, ensure_ascii=False) + "\n")
        print("OK", nom, fiche["modeles"])
