"""Enregistre les fichiers Blender : python build.py -> ../blend/<Nom>.blend et ../textures/.

    pip install bpy numpy
    python build.py                  # tout
    python build.py Renard Marchand
"""
import importlib.util
import sys
from pathlib import Path

import bpy

import compagnons as K  # en premier : il ajoute le chemin de assets/insectes/src
import astres
import gestes as G
import scene
import tableaux
from animations import Pose
from mathutils import Quaternion

ICI = Path(__file__).resolve().parents[1]
CATALOGUE = {n: (f, {a: (G.DUREES[a], fn, a in G.BOUCLES) for a, fn in G.fonctions(n).items()}) for n, f in K.COMPAGNONS.items()}
CATALOGUE["Marchand"] = (K.marchand, G.MARCHAND)
CATALOGUE |= {n: (f, G.ASTRES) for n, f in astres.ASTRES.items()}
CATALOGUE |= tableaux.TABLEAUX


def echantillonner(m, n, fn):
    """[(image, {os: (décalage, quaternion)})], de l'image 1 à la fin."""
    avant, res = {}, []
    for i in range(n + 1):
        p = Pose(m)
        fn(p, i / n)
        r = p.resoudre()
        for os, (l, q) in r.items():   # évite les demi-tours entre deux images
            if os in avant and avant[os].dot(q) < 0:
                q = -q
                r[os] = (l, q)
            avant[os] = Quaternion(q)
        res.append((i + 1, r))
    return res


def principal(noms):
    spec = importlib.util.spec_from_file_location("build_arsenal", ICI.parent / "arsenal" / "src" / "build.py")
    A = importlib.util.module_from_spec(spec)
    sys.path.insert(0, str(ICI.parent / "arsenal" / "src"))      # il a son propre catalogue.py
    spec.loader.exec_module(A)
    for d in ("blend", "textures"):
        (ICI / d).mkdir(exist_ok=True)
    for nom in noms:
        fabrique, anims = CATALOGUE[nom]
        sc = scene.vider()
        m = fabrique()
        rig = scene.armature(m, nom)
        scene.maillage(m, nom, rig, ICI / "textures")
        actes = [A.creer_action(rig, m, f"{nom}_{a}", echantillonner(m, n, fn), boucle) for a, (n, fn, boucle) in anims.items()]
        rig.animation_data.action = actes[0]
        rig.animation_data.action_slot = actes[0].slots[0]
        sc.frame_start, sc.frame_end = 1, anims["Repos"][0]
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(ICI / "blend" / f"{nom}.blend"), relative_remap=True)
        print("OK", nom, flush=True)


if __name__ == "__main__":
    principal(sys.argv[1:] or CATALOGUE)
