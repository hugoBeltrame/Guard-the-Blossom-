"""Fabrique tout l'arsenal : .blend, FBX, textures, gestes du personnage et arsenal.json.

    pip install bpy numpy
    python build.py                      # tout, sur plusieurs coeurs
    python build.py Baliste MurPorte     # seulement ces objets
    python build.py Personnage           # le mannequin et ses gestes
"""
import json
import shutil
import subprocess
import sys
from pathlib import Path

import base
import bpy
import numpy as np
import scene

import mouvements as M
import perso
from catalogue import CATALOGUE

RACINE = Path(__file__).resolve().parent.parent
IPS = 30


def creer_action(rig, m, nom, images, boucle):
    """Image 0 = pose de repos du squelette, l'animation commence à l'image 1."""
    act = bpy.data.actions.new(nom)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    slot = act.slots.new("OBJECT", rig.name) if not act.slots else act.slots[0]
    rig.animation_data.action_slot = slot
    neutre = {os: ((0, 0, 0), (1, 0, 0, 0)) for os in images[0][1]}
    toutes = [(0, neutre)] + images
    temps = np.array([i for i, _ in toutes], float)
    for os in neutre:
        if os == "Racine":
            continue
        chemin = f'pose.bones["{os}"].'
        pistes = [("rotation_quaternion", k, [r[os][1][k] for _, r in toutes]) for k in range(4)]
        if any(r[os][0].length > 1e-6 for _, r in images):
            pistes += [("location", k, [r[os][0][k] * m.taille for _, r in toutes]) for k in range(3)]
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
    act.use_cyclic = boucle
    return act


def au_repos(rig):
    """Remet les os à zéro : sinon une pièce non animée garde la place laissée par l'action d'avant."""
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.location, pb.rotation_quaternion = (0, 0, 0), (1, 0, 0, 0)


def exporter(chemin, objets, animation=False):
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


def enregistrer(sc, rig, objets, action, chemin):
    au_repos(rig)
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    sc.frame_start, sc.frame_end = 1, int(action.frame_end)
    sc.frame_set(1)
    for o in objets[1:]:
        o.hide_set(True)
        o.hide_render = True
    chemin.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(chemin), relative_remap=True)


def construire(nom):
    f = CATALOGUE[nom]
    fam = f["famille"]
    sc = scene.vider()
    textures = RACINE / "textures" / fam
    textures.mkdir(parents=True, exist_ok=True)
    modeles = [f["fabrique"](i) for i in range(len(f["modeles"]))]
    m = modeles[0]
    for n in modeles[1:]:
        meme = [(o, p, [round(v * n.taille, 6) for v in t]) for o, (p, t) in n.os.items()] == [(o, p, [round(v * m.taille, 6) for v in t]) for o, (p, t) in m.os.items()]
        assert meme, f"{nom} : tous les niveaux doivent garder le même squelette"
    rig = scene.armature(m, nom)
    objets = [scene.maillage(n, titre, rig, textures) for n, titre in zip(modeles, f["modeles"])]
    anims = {a: (n, creer_action(rig, m, f"{nom}_{a}", M.echantillonner(m, n, fn), a in M.BOUCLES))
             for a, (n, fn) in M.animations_de(nom, f, m).items()}
    premiere = anims.get("Repos", anims.get("Construction"))[1]
    enregistrer(sc, rig, objets, premiere, RACINE / "blend" / fam / f"{nom}.blend")

    # FBX : la lueur est réglée dans Roblox, on ne garde que la couleur
    for o in objets:
        arbre = o.active_material.node_tree
        for lien in list(arbre.links):
            if lien.to_socket.name.startswith("Emission"):
                arbre.links.remove(lien)
        next(n for n in arbre.nodes if n.type == "BSDF_PRINCIPLED").inputs["Emission Strength"].default_value = 0
    au_repos(rig)
    dossier = RACINE / "fbx" / fam / nom
    for o in objets:
        exporter(dossier / f"{o.name}.fbx", [rig, o])
    for a, (n, act) in anims.items():
        au_repos(rig)
        rig.animation_data.action = act
        rig.animation_data.action_slot = act.slots[0]
        sc.frame_start, sc.frame_end = 1, n + 1
        sc.frame_set(0)     # le FBX retient la pose de repos comme référence
        exporter(dossier / "animations" / f"{nom}_{a}.fbx", [rig, objets[0]], True)

    fiche = {"famille": fam, "os": len(m.os), "modeles": {}, "animations": {}}
    if fam == "armes":
        fiche["geste"] = f["geste"]
    for o in objets:
        co = np.array([v.co for v in o.data.vertices])
        fiche["modeles"][o.name] = {"triangles": 2 * len(o.data.polygons), "taille_studs": [round(float(v), 1) for v in co.max(0) - co.min(0)]}
    for a, (n, _) in anims.items():
        fiche["animations"][a] = {"duree_s": round(n / IPS, 3), "boucle": a in M.BOUCLES}
    cle = f.get("geste", nom)
    for a in ("Action", "Tir", "Declenche"):
        if a in anims:
            fiche["animations"][a]["impacts_s"] = [round(i * anims[a][0] / IPS, 3) for i in M.IMPACTS[cle]]
    return fiche


def personnage():
    sc = scene.vider()
    textures = RACINE / "textures" / "personnage"
    textures.mkdir(parents=True, exist_ok=True)
    m = perso.mannequin()
    rig = scene.armature(m, "Personnage")
    o = scene.maillage(m, "Mannequin", rig, textures)
    (RACINE / "gestes").mkdir(exist_ok=True)
    actes = []
    for g in M.GESTES:
        actes.append(creer_action(rig, m, f"Geste_{g}", perso.echantillonner(g), False))
        (RACINE / "gestes" / f"Geste_{g}.rbxmx").write_text(perso.rbxmx(g, IPS))
    enregistrer(sc, rig, [o], actes[0], RACINE / "blend" / "Personnage.blend")
    return {"famille": "personnage", "animations": {g: {"duree_s": round(n / IPS, 3), "boucle": False, "impacts_s": [round(i * n / IPS, 3) for i in M.IMPACTS[g]]}
                                                    for g, n in M.GESTES.items()}}


def main(noms):
    travail = RACINE / "src" / "__fiches__"
    if len(noms) != 1:                       # un processus par lot : Blender n'utilise qu'un coeur ici
        noms = noms or [*CATALOGUE, "Personnage"]
        shutil.rmtree(travail, ignore_errors=True)
        travail.mkdir()
        attente, encours = list(noms), []
        while attente or encours:
            while attente and len(encours) < 4:
                n = attente.pop(0)
                encours.append((n, subprocess.Popen([sys.executable, __file__, n], stdout=subprocess.DEVNULL)))
            n, p = encours.pop(0)
            if p.wait():
                raise SystemExit(f"Échec : {n}")
        fichier = RACINE / "arsenal.json"
        tout = json.loads(fichier.read_text()) if fichier.exists() else {}
        tout.update({p.stem: json.loads(p.read_text()) for p in travail.glob("*.json")})
        shutil.rmtree(travail)
        ordre = [n for n in [*CATALOGUE, "Personnage"] if n in tout]
        fichier.write_text(json.dumps({n: tout[n] for n in ordre}, indent=1, ensure_ascii=False) + "\n")
        print(len(noms), "objets fabriqués")
        return
    fiche = personnage() if noms[0] == "Personnage" else construire(noms[0])
    if travail.exists():
        (travail / f"{noms[0]}.json").write_text(json.dumps(fiche, ensure_ascii=False))
    else:
        fichier = RACINE / "arsenal.json"
        tout = json.loads(fichier.read_text()) if fichier.exists() else {}
        tout[noms[0]] = fiche
        fichier.write_text(json.dumps(tout, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main(sys.argv[1:])
