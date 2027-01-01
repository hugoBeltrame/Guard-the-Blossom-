"""Relit chaque FBX exporté et le compare au .blend : échelle, os, poids, mouvement.

    python verifier.py              # tout, sur plusieurs coeurs
    python verifier.py Baliste      # un seul objet
"""
import json
import subprocess
import sys
from pathlib import Path

import bpy
import numpy as np

RACINE = Path(__file__).resolve().parent.parent


def sommets(obj):
    e = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = e.to_mesh()
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    m = np.array(e.matrix_world)
    e.to_mesh_clear()
    return co.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]


def au_repos(rig):
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.location, pb.rotation_quaternion = (0, 0, 0), (1, 0, 0, 0)


def importer(chemin):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(chemin), automatic_bone_orientation=False, use_anim=True, anim_offset=0)
    neufs = set(bpy.data.objects) - avant
    arm, mesh = next(o for o in neufs if o.type == "ARMATURE"), next(o for o in neufs if o.type == "MESH")
    # L'import de Blender soude un os au bout de son parent quand ils sont alignés, et ignore
    # alors ses déplacements. Le fichier, lui, les contient bien : on dessoude avant de comparer.
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for b in arm.data.edit_bones:
        b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm, mesh


def verifier(nom, fiche):
    fam, erreurs = fiche["famille"], 0
    bpy.ops.wm.open_mainfile(filepath=str(RACINE / "blend" / fam / f"{nom}.blend"))
    sc, rig = bpy.context.scene, bpy.data.objects[f"{nom}_Rig"]
    for modele in fiche["modeles"]:
        arm, mesh = importer(RACINE / "fbx" / fam / nom / f"{modele}.fbx")
        au_repos(rig)
        ref = bpy.data.objects[modele]
        ref.hide_set(False)
        bpy.context.view_layer.update()
        ecart = abs(sommets(mesh) - sommets(ref)).max()
        poids = max(len([g for g in v.groups if g.weight > 0]) for v in mesh.data.vertices)
        tex = any(n.type == "TEX_IMAGE" and (n.image.packed_file or n.image.filepath) for m in mesh.data.materials for n in m.node_tree.nodes)
        tris = sum(len(p.vertices) - 2 for p in mesh.data.polygons)
        ok = ecart < 1e-3 and poids == 1 and tex and tris < 20000 and len(arm.data.bones) == fiche["os"]
        erreurs += not ok
        print("OK " if ok else "KO ", modele, f"écart {ecart:.5f} stud, {tris} triangles, {len(arm.data.bones)} os")
    for anim, info in fiche["animations"].items():
        arm, mesh = importer(RACINE / "fbx" / fam / nom / "animations" / f"{nom}_{anim}.fbx")
        act = bpy.data.actions[f"{nom}_{anim}"]
        au_repos(rig)
        rig.animation_data.action = act
        rig.animation_data.action_slot = act.slots[0]
        ref, n, ecart = bpy.data.objects[next(iter(fiche["modeles"]))], round(info["duree_s"] * 30), 0
        poses = []
        for f in np.linspace(1, n + 1, 7).round().astype(int):
            sc.frame_set(int(f))
            poses.append(sommets(ref))
            ecart = max(ecart, abs(sommets(mesh) - poses[-1]).max())
        bouge = max(abs(p - poses[0]).max() for p in poses)
        raccord = abs(poses[0] - poses[-1]).max() if info["boucle"] else 0
        # les armes de mêlée ont une Action très discrète : c'est le geste du personnage qui frappe
        ok = ecart < 1e-2 and raccord < 1e-2 and (bouge > 1e-3 or fam == "armes")
        erreurs += not ok
        print("OK " if ok else "KO ", f"{nom}_{anim}", f"écart {ecart:.5f} stud, mouvement {bouge:.2f}, raccord {raccord:.4f}")
    return erreurs


if __name__ == "__main__":
    fiches = json.loads((RACINE / "arsenal.json").read_text())
    if len(sys.argv) == 2:
        raise SystemExit(verifier(sys.argv[1], fiches[sys.argv[1]]) > 0)
    noms = [n for n, f in fiches.items() if f["famille"] != "personnage"]
    encours, rates = [], 0
    while noms or encours:
        while noms and len(encours) < 4:
            encours.append(subprocess.Popen([sys.executable, __file__, noms.pop(0)], stdout=subprocess.PIPE, text=True))
        p = encours.pop(0)
        for ligne in p.communicate()[0].splitlines():
            if ligne[:3] in ("OK ", "KO "):
                print(ligne)
        rates += p.returncode != 0
    print("Tout est bon." if not rates else f"{rates} objet(s) avec un problème")
    raise SystemExit(rates > 0)
