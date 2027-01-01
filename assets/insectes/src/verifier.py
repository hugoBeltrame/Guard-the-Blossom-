"""Relit chaque FBX exporté et le compare au .blend : échelle, os, poids, mouvement.

    python verifier.py              # tout
    python verifier.py Fourmi       # seulement ces espèces
"""
import json
import sys
from pathlib import Path

import bpy
import numpy as np

RACINE = Path(__file__).resolve().parent.parent


def sommets(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    e = obj.evaluated_get(dg)
    me = e.to_mesh()
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    m = np.array(e.matrix_world)
    e.to_mesh_clear()
    return co.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]


def importer(chemin):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(chemin), automatic_bone_orientation=False, use_anim=True, anim_offset=0)
    neufs = set(bpy.data.objects) - avant
    return next(o for o in neufs if o.type == "ARMATURE"), next(o for o in neufs if o.type == "MESH")


def main():
    fiches = json.loads((RACINE / "insectes.json").read_text())
    erreurs = 0
    for espece in sys.argv[1:] or fiches:
        fiche = fiches[espece]
        bpy.ops.wm.open_mainfile(filepath=str(RACINE / "blend" / f"{espece}.blend"))
        sc = bpy.context.scene
        rig = bpy.data.objects[f"{espece}_Rig"]
        for nom in fiche["modeles"]:
            arm, mesh = importer(RACINE / "fbx" / espece / f"{nom}.fbx")
            rig.animation_data.action = None
            for pb in rig.pose.bones:
                pb.location, pb.rotation_quaternion = (0, 0, 0), (1, 0, 0, 0)
            ref = bpy.data.objects[nom]
            ref.hide_set(False)
            bpy.context.view_layer.update()
            ecart = abs(sommets(mesh) - sommets(ref)).max()
            poids = max(len([g for g in v.groups if g.weight > 0]) for v in mesh.data.vertices)
            racine = any(mesh.vertex_groups[g.group].name == "Racine" for v in mesh.data.vertices for g in v.groups)
            tex = any(i.packed_file or i.filepath for m in mesh.data.materials for n in m.node_tree.nodes
                      if n.type == "TEX_IMAGE" for i in [n.image])
            tris = sum(len(p.vertices) - 2 for p in mesh.data.polygons)
            ok = ecart < 1e-3 and poids == 1 and not racine and tex and tris < 20000 and len(arm.data.bones) == fiche["os"]
            erreurs += not ok
            print("OK " if ok else "KO ", nom, f"écart {ecart:.5f} stud, {tris} triangles, {len(arm.data.bones)} os, {poids} influence")
        for anim, info in fiche["animations"].items():
            arm, mesh = importer(RACINE / "fbx" / espece / "animations" / f"{espece}_{anim}.fbx")
            act = bpy.data.actions[f"{espece}_{anim}"]
            rig.animation_data.action = act
            rig.animation_data.action_slot = act.slots[0]
            ref, n, ecart = bpy.data.objects[espece], round(info["duree_s"] * 30), 0
            for f in np.linspace(1, n + 1, 7).round().astype(int):
                sc.frame_set(int(f))
                ecart = max(ecart, abs(sommets(mesh) - sommets(ref)).max())
            ok = ecart < 5e-3
            erreurs += not ok
            print("OK " if ok else "KO ", f"{espece}_{anim}", f"écart {ecart:.5f} stud")
    print("Tout est bon." if not erreurs else f"{erreurs} problème(s)")
    return erreurs


if __name__ == "__main__":
    raise SystemExit(main())
