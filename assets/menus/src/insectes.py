"""Rend chaque insecte en bande de 6 images de 48 pixels (animation Marche) pour le bestiaire.

    python insectes.py [Espece ...]      (demande bpy)
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

RACINE = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RACINE / "insectes" / "src"))
import scene  # noqa: E402

SORTIE = RACINE / "menus" / "sprites" / "insectes"
IMAGES, TAILLE = 6, 48


def espece(nom):
    bpy.ops.wm.open_mainfile(filepath=str(RACINE / "insectes" / "blend" / f"{nom}.blend"))
    sc = bpy.context.scene
    for o in list(bpy.data.objects):
        if o.type in ("LIGHT", "CAMERA"):
            bpy.data.objects.remove(o)
    rig = bpy.data.objects[f"{nom}_Rig"]
    act = bpy.data.actions[f"{nom}_Marche"]
    rig.animation_data.action = act
    if act.slots:
        rig.animation_data.action_slot = act.slots[0]
    debut, fin = act.frame_range
    temps = [debut + (fin - debut) * i / IMAGES for i in range(IMAGES)]
    modeles = [o for o in bpy.data.objects if o.type == "MESH" and o.parent == rig and not o.name.endswith("Furie")]
    scene.decor(2).hide_render = True

    a, h = math.radians(38), math.radians(20)
    recul = Vector((math.sin(a) * math.cos(h), math.cos(a) * math.cos(h), math.sin(h)))
    rot = (-recul).to_track_quat("-Z", "Y")
    inv = rot.inverted()
    for m in modeles:
        for o in modeles:
            o.hide_render = o.hide_viewport = o is not m
        bas, haut = [1e9, 1e9], [-1e9, -1e9]
        for t in temps:
            sc.frame_set(int(t), subframe=t % 1)
            ev = m.evaluated_get(bpy.context.evaluated_depsgraph_get())
            for v in ev.to_mesh().vertices:
                p = inv @ (ev.matrix_world @ v.co)
                for k in (0, 1):
                    bas[k], haut[k] = min(bas[k], p[k]), max(haut[k], p[k])
            ev.to_mesh_clear()
        cam = scene.camera((0, 0, 0), 10)
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = max(haut[0] - bas[0], haut[1] - bas[1]) * 1.06
        cam.rotation_euler = rot.to_euler()
        cam.location = rot @ Vector(((bas[0] + haut[0]) / 2, (bas[1] + haut[1]) / 2, 200))
        scene.rendu(TAILLE * 2, TAILLE * 2, 16)
        sc.render.film_transparent = True
        sc.render.image_settings.file_format = "PNG"
        sc.render.image_settings.color_mode = "RGBA"
        for i, t in enumerate(temps):
            sc.frame_set(int(t), subframe=t % 1)
            sc.render.filepath = str(SORTIE / f"{m.name}_{i}.png")
            bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    SORTIE.mkdir(parents=True, exist_ok=True)
    for n in sys.argv[1:] or sorted(p.stem for p in (RACINE / "insectes" / "blend").glob("*.blend")):
        espece(n)
