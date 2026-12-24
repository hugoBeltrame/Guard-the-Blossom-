"""Transforme un Insecte (blocs) en objets Blender, et prépare le décor des aperçus."""
import math

import addon_utils
import bpy
import numpy as np
from mathutils import Vector

import voxel


def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    # 1 unité Blender = 1 stud : le FBX garde les mêmes nombres, sans facteur 100.
    s.unit_settings.system = "METRIC"
    s.unit_settings.scale_length = 0.01
    s.render.fps = 30
    return s


def enregistrer_png(chemin, pixels):
    """`pixels` : tableau (h, l, 3) entre 0 et 1, ligne 0 en bas."""
    h, l, _ = pixels.shape
    img = bpy.data.images.new("tmp", l, h, alpha=False)
    rgba = np.ones((h, l, 4), np.float32)
    rgba[..., :3] = pixels
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = str(chemin)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def materiau(nom, couleur_png, lueur_png, force=2.2):
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    n, l = mat.node_tree.nodes, mat.node_tree.links
    bsdf = next(x for x in n if x.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = .75
    bsdf.inputs["Specular IOR Level"].default_value = .2
    tex = n.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(couleur_png))
    l.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    masque = n.new("ShaderNodeTexImage")
    masque.image = bpy.data.images.load(str(lueur_png))
    masque.image.colorspace_settings.name = "Non-Color"
    mult = n.new("ShaderNodeMath")
    mult.operation = "MULTIPLY"
    mult.inputs[1].default_value = force
    l.new(masque.outputs["Color"], mult.inputs[0])
    l.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
    l.new(mult.outputs[0], bsdf.inputs["Emission Strength"])
    return mat


def armature(ins, nom):
    """Tous les os pointent vers +Y sans rotation : Roblox demande des os "gelés"
    et une rotation d'animation se lit directement sur les axes X, Y, Z."""
    arm = bpy.data.armatures.new(nom + "_Rig")
    obj = bpy.data.objects.new(nom + "_Rig", arm)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    for os, (parent, tete) in ins.os.items():
        b = arm.edit_bones.new(os)
        b.head = Vector(tete) * ins.taille
        b.tail = b.head + Vector((0, 4 * ins.taille, 0))
        b.roll = 0
    for os, (parent, _) in ins.os.items():
        if parent:
            arm.edit_bones[os].parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.bones["Racine"].use_deform = False
    arm.display_type = "STICK"
    for pb in obj.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return obj


def maillage(ins, nom, rig, dossier_textures):
    sommets, faces, uvs, os_s, image, masque = ins.mailler()
    couleur_png = dossier_textures / f"{nom}_Couleur.png"
    lueur_png = dossier_textures / f"{nom}_Lueur.png"
    enregistrer_png(couleur_png, image)
    enregistrer_png(lueur_png, np.repeat(masque[..., None], 3, axis=2))

    me = bpy.data.meshes.new(nom)
    me.from_pydata((sommets * ins.taille).tolist(), [], faces)
    couche = me.uv_layers.new(name="UV")
    couche.data.foreach_set("uv", np.array(uvs, np.float32).ravel())
    me.materials.append(materiau(nom, couleur_png, lueur_png))
    me.validate()
    obj = bpy.data.objects.new(nom, me)
    bpy.context.collection.objects.link(obj)
    groupes = {}
    for i, os in enumerate(os_s):
        groupes.setdefault(os, []).append(i)
    for os, idx in groupes.items():
        obj.vertex_groups.new(name=os).add(idx, 1.0, "REPLACE")
    obj.parent = rig
    obj.modifiers.new("Rig", "ARMATURE").object = rig
    return obj


# -- décor des aperçus -----------------------------------------------------
def _simple(nom, code, emission=0):
    mat = bpy.data.materials.get(nom) or bpy.data.materials.new(nom)
    mat.use_nodes = True
    b = next(x for x in mat.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    c = [v ** 2.2 for v in voxel.hexa(code)] + [1]
    b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = .9
    b.inputs["Specular IOR Level"].default_value = .1
    b.inputs["Emission Color"].default_value = c
    b.inputs["Emission Strength"].default_value = emission
    return mat


def decor(rayon=30, bloc=2.0):
    """Sol d'herbe en blocs et ciel violet, comme sur les images de référence."""
    verts = [_simple(f"Herbe{i}", c) for i, c in enumerate(("#4fc21c", "#58cf22", "#47b319"))]
    s, f, m = [], [], []
    n = int(rayon / bloc)
    for i in range(-n, n):
        for j in range(-n, n):
            h = 0
            d = len(s)
            x, y = i * bloc, j * bloc
            s += [(x, y, h), (x + bloc, y, h), (x + bloc, y + bloc, h), (x, y + bloc, h)]
            f.append((d, d + 1, d + 2, d + 3))
            m.append(int(voxel.bruit(i, j, 0) * 3) % 3)
    me = bpy.data.meshes.new("Sol")
    me.from_pydata(s, [], f)
    for v in verts:
        me.materials.append(v)
    me.polygons.foreach_set("material_index", m)
    sol = bpy.data.objects.new("Sol", me)
    bpy.context.collection.objects.link(sol)

    sc = bpy.context.scene
    w = bpy.data.worlds.new("Ciel")
    sc.world = w
    w.use_nodes = True
    n, l = w.node_tree.nodes, w.node_tree.links
    fond = next(x for x in n if x.type == "BACKGROUND")
    fond.inputs["Strength"].default_value = .75
    geo, sep, deg = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeSeparateXYZ"), n.new("ShaderNodeValToRGB")
    l.new(geo.outputs["Generated"], sep.inputs[0])
    l.new(sep.outputs["Z"], deg.inputs[0])
    l.new(deg.outputs[0], fond.inputs["Color"])
    e = deg.color_ramp.elements
    lin = lambda c: [v ** 2.2 for v in voxel.hexa(c)] + [1]
    e[0].position, e[0].color = 0, lin("#ff9ad0")
    e[1].position, e[1].color = .45, lin("#6a2be0")
    x = e.new(.12)
    x.color = lin("#b45cf5")
    for nom, energie, coul, rot in (("Soleil", 4.0, (1, .95, .88), (-48, 0, -25)), ("Contre", 1.2, (.8, .6, 1), (60, 0, 30))):
        lum = bpy.data.lights.new(nom, "SUN")
        lum.energy, lum.color, lum.angle = energie, coul, .05
        o = bpy.data.objects.new(nom, lum)
        o.rotation_euler = [math.radians(a) for a in rot]
        bpy.context.collection.objects.link(o)
    return sol


def camera(cible, distance, azimut=35, hauteur=22, focale=50):
    """azimut 0 = de face (l'insecte regarde la caméra)."""
    cam = bpy.data.objects.get("Cam")
    if not cam:
        cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
        bpy.context.collection.objects.link(cam)
    a, h = math.radians(azimut), math.radians(hauteur)
    cible = Vector(cible)
    cam.location = cible + distance * Vector((math.sin(a) * math.cos(h), math.cos(a) * math.cos(h), math.sin(h)))
    cam.rotation_euler = (cible - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = focale
    cam.data.clip_end = 1000
    bpy.context.scene.camera = cam
    return cam


def rendu(l, h, echantillons=16):
    addon_utils.enable("cycles")
    r = bpy.context.scene
    r.render.engine = "CYCLES"
    r.cycles.samples = echantillons
    r.cycles.use_denoising = True
    r.cycles.max_bounces = 3
    r.render.use_persistent_data = True
    r.render.resolution_x, r.render.resolution_y = l, h
    r.view_settings.view_transform = "Standard"
