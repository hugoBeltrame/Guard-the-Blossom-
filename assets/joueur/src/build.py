"""Enregistre les fichiers Blender : pip install bpy numpy ; python build.py  ->  ../blend/*.blend, une action par animation."""
import importlib.util
from pathlib import Path

import joueur as J
import bpy  # noqa: F401
import scene

ICI = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("build_arsenal", ICI.parent / "arsenal" / "src" / "build.py")
A = importlib.util.module_from_spec(spec)
spec.loader.exec_module(A)

if __name__ == "__main__":
    textures = ICI / "textures"
    textures.mkdir(exist_ok=True)
    for nom, (fabrique, anims) in J.CATALOGUE.items():
        sc = scene.vider()
        m = fabrique()
        rig = scene.armature(m, nom)
        o = scene.maillage(m, nom, rig, textures)
        actes = [A.creer_action(rig, m, f"{nom}_{a}", J.echantillonner(m, n, fn), boucle) for a, (n, fn, boucle) in anims.items()]
        A.enregistrer(sc, rig, [o], actes[0], ICI / "blend" / f"{nom}.blend")
        print(nom, len(m.os), "os", flush=True)
