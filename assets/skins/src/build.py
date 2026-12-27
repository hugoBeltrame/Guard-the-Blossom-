"""Enregistre les fichiers Blender : python build.py [box]  ->  ../blend/<Thème>.blend (les 16 armes, rangées) et ../blend/Box.blend (5 box animées)."""
import importlib.util
import math
import sys
from pathlib import Path

import box as B
import skins as S
import bpy  # noqa: F401
import mouvements as M
import scene

ICI = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("build_arsenal", ICI.parent / "arsenal" / "src" / "build.py")
A = importlib.util.module_from_spec(spec)
spec.loader.exec_module(A)


def enregistrer(nom):
    chemin = ICI / "blend" / f"{nom}.blend"
    chemin.parent.mkdir(exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(chemin), relative_remap=True)
    print(nom, chemin.stat().st_size // 1024, "Ko", flush=True)


if __name__ == "__main__":
    textures = ICI / "textures"
    textures.mkdir(exist_ok=True)
    for t in S.THEMES if "box" not in sys.argv else ():
        scene.vider()
        for i, a in enumerate(S.ARMES):
            m = S.skin(a, t)
            rig = scene.armature(m, f"{a}{t}")
            scene.maillage(m, f"{a}{t}", rig, textures)
            rig.location = (i % 8 * 6, 0, -(i // 8) * 9)
            rig.rotation_euler = (0, 0, math.radians(118))
        enregistrer(t)
    sc = scene.vider()
    for i, nom in enumerate(B.BOX):
        m = B.box(i)
        rig = scene.armature(m, nom)
        scene.maillage(m, nom, rig, textures)
        rig.location = (i * 9, 0, 0)
        actes = [A.creer_action(rig, m, f"{nom}_{a}", M.echantillonner(m, n, fn), boucle) for a, (n, fn, boucle) in B.ANIMS.items()]
        rig.animation_data.action = actes[0]
        rig.animation_data.action_slot = actes[0].slots[0]
    sc.frame_start, sc.frame_end = 1, 90
    enregistrer("Box")
