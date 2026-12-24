"""Construit la scene Blender complete.   python build_map.py [sortie.blend]"""
import math
import os
import sys
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import layout
import terrain as T
from layout import BOUCLE
from meshkit import rot2
from palette import PALETTE, linear

TEX = os.path.join(HERE, "..", "textures")
FRONT = "(440-540*c)"                      # rayon du front de cendre, c = corruption 0..1
D = bpy.data


def collection(name):
    c = D.collections.get(name)
    if not c:
        c = D.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c


def drive(owner, path, expr, index=-1):
    fc = owner.driver_add(path, index) if index >= 0 else owner.driver_add(path)
    d = fc.driver
    d.type = "SCRIPTED"
    v = d.variables.new()
    v.name = "c"
    v.targets[0].id = D.objects["CORRUPTION"]
    v.targets[0].data_path = '["corruption"]'
    d.expression = expr


# ---------------------------------------------------------------- materiaux
def corruption_group():
    """0 = vivant, 1 = mort, selon la distance a l'arbre et un bord irregulier."""
    g = D.node_groups.new("Corruption", "ShaderNodeTree")
    g.interface.new_socket("Mort", in_out="OUTPUT", socket_type="NodeSocketFloat")
    n, l = g.nodes, g.links
    geo, sep = n.new("ShaderNodeNewGeometry"), n.new("ShaderNodeVectorMath")
    flat = n.new("ShaderNodeVectorMath"); flat.operation = "MULTIPLY"; flat.inputs[1].default_value = (1, 1, 0)
    sep.operation = "LENGTH"
    noi = n.new("ShaderNodeTexNoise"); noi.inputs["Scale"].default_value = .035; noi.inputs["Detail"].default_value = 3
    front = n.new("ShaderNodeValue"); front.name = "Front"
    drive(front.outputs[0], "default_value", FRONT)
    a = n.new("ShaderNodeMath"); a.operation = "SUBTRACT"
    b = n.new("ShaderNodeMath"); b.operation = "MULTIPLY_ADD"; b.inputs[1].default_value = 70; b.inputs[2].default_value = -35
    s = n.new("ShaderNodeMath"); s.operation = "ADD"
    m = n.new("ShaderNodeMapRange"); m.interpolation_type = "SMOOTHSTEP"
    m.inputs["From Min"].default_value = 0; m.inputs["From Max"].default_value = 45
    out = n.new("NodeGroupOutput")
    l.new(geo.outputs["Position"], flat.inputs[0]); l.new(flat.outputs[0], sep.inputs[0])
    l.new(geo.outputs["Position"], noi.inputs["Vector"])
    l.new(sep.outputs["Value"], a.inputs[0]); l.new(front.outputs[0], a.inputs[1])
    l.new(noi.outputs[0], b.inputs[0])
    l.new(a.outputs[0], s.inputs[0]); l.new(b.outputs[0], s.inputs[1])
    l.new(s.outputs[0], m.inputs["Value"]); l.new(m.outputs[0], out.inputs[0])
    return g


def material(key):
    m = D.materials.get(key)
    if m:
        return m
    live, dead, el, ed = PALETTE[key]
    m = D.materials.new(key)
    m.use_nodes = True
    m.diffuse_color = (*linear(live), 1)
    n, l = m.node_tree.nodes, m.node_tree.links
    p = n["Principled BSDF"]
    p.inputs["Roughness"].default_value = .12 if key == "Eau" else .75
    p.inputs["Specular IOR Level"].default_value = .5 if key == "Eau" else .15
    grp = n.new("ShaderNodeGroup"); grp.node_tree = D.node_groups["Corruption"]
    mix = n.new("ShaderNodeMix"); mix.data_type = "RGBA"
    mix.inputs[6].default_value = (*linear(live), 1); mix.inputs[7].default_value = (*linear(dead), 1)
    l.new(grp.outputs[0], mix.inputs[0])
    col = mix.outputs[2]
    if key == "Cascade":                              # tirets clairs qui descendent
        uv, mp, tx = n.new("ShaderNodeUVMap"), n.new("ShaderNodeMapping"), n.new("ShaderNodeTexImage")
        tx.image = D.images.load(os.path.join(TEX, "cascade.png"), check_existing=True)
        tx.interpolation = "Closest"
        fc = mp.inputs["Location"].driver_add("default_value", 1)
        fc.driver.expression = f"frame*8/{BOUCLE}"
        l.new(uv.outputs[0], mp.inputs[0]); l.new(mp.outputs[0], tx.inputs[0])
        tint = n.new("ShaderNodeMix"); tint.data_type = "RGBA"
        tint.inputs[6].default_value = (.62, .80, 1, 1); tint.inputs[7].default_value = (.20, .20, .22, 1)
        l.new(grp.outputs[0], tint.inputs[0])
        over = n.new("ShaderNodeMix"); over.data_type = "RGBA"
        l.new(tx.outputs["Alpha"], over.inputs[0]); l.new(col, over.inputs[6]); l.new(tint.outputs[2], over.inputs[7])
        col = over.outputs[2]
    else:
        at = n.new("ShaderNodeAttribute"); at.attribute_name = "Col"
        mul = n.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs[0].default_value = 1
        l.new(col, mul.inputs[6]); l.new(at.outputs["Color"], mul.inputs[7])
        col = mul.outputs[2]
    l.new(col, p.inputs["Base Color"])
    if el or ed:
        e = n.new("ShaderNodeMapRange")
        e.inputs["To Min"].default_value, e.inputs["To Max"].default_value = el, ed
        l.new(grp.outputs[0], e.inputs["Value"]); l.new(e.outputs[0], p.inputs["Emission Strength"])
        l.new(col, p.inputs["Emission Color"])
    return m


# ---------------------------------------------------------------- maillages
def mesh(name, key, v, loops, totals, colors, uv=None):
    me = D.meshes.new(name)
    me.vertices.add(len(v)); me.vertices.foreach_set("co", np.asarray(v, np.float32).ravel())
    me.loops.add(len(loops)); me.loops.foreach_set("vertex_index", loops.astype(np.int32))
    me.polygons.add(len(totals))
    me.polygons.foreach_set("loop_start", np.concatenate([[0], np.cumsum(totals)[:-1]]).astype(np.int32))
    me.update(calc_edges=True)
    if colors is not None:
        c = np.repeat(np.concatenate([colors, np.ones((len(colors), 1))], 1), totals, 0)
        a = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        a.data.foreach_set("color", c.astype(np.float32).ravel())
        me.color_attributes.active_color = a
    if uv is not None:
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", np.asarray(uv, np.float32).ravel())
    me.materials.append(material(key))
    me.validate()
    return me


def fall_mesh(name, boxes):
    vs, uvs = [], []
    for c, (L, W, H), yaw in boxes:
        R = rot2(yaw)
        a, b, h = L / 2, W / 2, H / 2
        for f, u in (([(a, -b, -h), (a, b, -h), (a, b, h), (a, -b, h)], lambda p: (p[1] / 8, p[2] / 16)),
                     ([(-a, b, -h), (-a, -b, -h), (-a, -b, h), (-a, b, h)], lambda p: (p[1] / 8, p[2] / 16)),
                     ([(a, b, -h), (-a, b, -h), (-a, b, h), (a, b, h)], lambda p: (p[0] / 8, p[2] / 16)),
                     ([(-a, -b, -h), (a, -b, -h), (a, -b, h), (-a, -b, h)], lambda p: (p[0] / 8, p[2] / 16)),
                     ([(-a, -b, h), (a, -b, h), (a, b, h), (-a, b, h)], lambda p: (p[1] / 8, -p[0] / 16))):
            vs += [R @ np.array(p) + c for p in f]
            uvs += [(q[0], q[1] + c[2] / 16) for q in map(u, f)]
    n = len(vs)
    return mesh(name, "Cascade", vs, np.arange(n), np.full(n // 4, 4), None, uvs)


# ---------------------------------------------------------------- animations
def bag(ob):
    from bpy_extras import anim_utils
    ad = ob.animation_data
    return anim_utils.action_get_channelbag_for_slot(ad.action, ad.action_slot)


def cyclic(ob):
    for fc in bag(ob).fcurves:
        if not fc.modifiers:
            fc.modifiers.new("CYCLES")


ACTIONS = {}


def wave(ob, path, index, amp, turns, phase, rest=0.0):
    """Sinusoide en boucle ; les objets de meme mouvement partagent la meme action."""
    for f in range(0, BOUCLE + 1, BOUCLE // (8 * turns)):
        val = getattr(ob, path)
        val[index] = rest + amp * math.sin(2 * math.pi * turns * f / BOUCLE + phase)
        ob.keyframe_insert(path, index=index, frame=f + 1)


def shared(ob, key, make):
    if key in ACTIONS:
        act, slot = ACTIONS[key]
        ob.animation_data_create().action = act
        ob.animation_data.action_slot = slot
    else:
        make()
        cyclic(ob)
        act = ob.animation_data.action
        act.name = "Anim_" + "_".join(str(k) for k in key)
        ACTIONS[key] = (act, ob.animation_data.action_slot)


def animate(ob, an, role):
    t = an["type"]
    if t in ("feuillage", "balance") and role in ("feuille", "liane"):
        a = math.radians(an["amp"])
        def sway():
            wave(ob, "delta_rotation_euler", 0, a, an["tours"], an["phase"])
            wave(ob, "delta_rotation_euler", 1, a * .7, an["tours"], an["phase"] + 1.3)
            if "bob" in an:
                wave(ob, "delta_location", 2, an["bob"]["amp"], an["bob"]["tours"], an["bob"]["phase"])
        shared(ob, (t, an["amp"], an["tours"], round(an["phase"], 2)), sway)
    elif t == "flotte":
        shared(ob, (t, an["amp"], an["tours"], round(an["phase"], 2)),
               lambda: wave(ob, "delta_location", 2, an["amp"], an["tours"], an["phase"]))
    elif t == "derive":
        shared(ob, (t, an["amp"], an["phase"]), lambda: wave(ob, "delta_location", 0, an["amp"], 1, an["phase"]))
    elif t == "nage":
        def swim():
            s = 1 if an["tours"] > 0 else -1
            for f in range(0, BOUCLE + 1, 10):
                w = an["phase"] + s * 2 * math.pi * f / BOUCLE
                r = an["rayon"] * (1 + .08 * math.sin(3 * w))
                ob.delta_location = (r * math.cos(w), r * math.sin(w), 0)
                ob.delta_rotation_euler[2] = w + (0 if s > 0 else math.pi)
                ob.keyframe_insert("delta_location", frame=f + 1)
                ob.keyframe_insert("delta_rotation_euler", index=2, frame=f + 1)
            for fc in bag(ob).fcurves:
                if fc.data_path == "delta_rotation_euler":
                    fc.modifiers.new("CYCLES").mode_after = "REPEAT_OFFSET"
        shared(ob, (t, round(an["rayon"], 2), an["phase"]), swim)


def particles():
    """Petales qui tombent (cendres quand tout est mort) et braises qui montent des zones mortes."""
    rng = np.random.default_rng(4)
    from meshkit import Geo
    def tiny(name, key, s):
        g = Geo(); g.box(key, (0, 0, 0), s, 1, .02)
        return mesh(name, key, *[a for k, *a in g.arrays()][0])
    petal = [tiny("Petale", "SakuraClair", (.95, .7, .16)), tiny("PetaleB", "SakuraFonce", (.8, .8, .16))]
    ember = tiny("BraiseVol", "Braise", (.55, .55, .55))
    col = collection("Particules")
    for i in range(260):
        near = i < 170
        r, a = (rng.uniform(6, 58) if near else rng.uniform(60, 250)), rng.uniform(0, 6.28)
        z0, z1 = (T.H_PLATEAU + rng.uniform(38, 62), T.H_PLATEAU + .2) if near else (rng.uniform(45, 75), .5)
        ob = D.objects.new(f"Petale{i}", petal[i % 2]); col.objects.link(ob)
        ph, drift, sp = rng.uniform(0, 1), rng.uniform(8, 26), rng.uniform(1, 3)
        for f in range(0, BOUCLE + 1, 10):
            u = (f / BOUCLE + ph) % 1
            ob.location = (r * math.cos(a) + drift * (u - .5) + 2.5 * math.sin(sp * 6.28 * u),
                           r * math.sin(a) + 2.5 * math.cos(sp * 6.28 * u), z0 + (z1 - z0) * u)
            ob.rotation_euler = (5 * u * sp, 4 * u, 6 * u)
            s = max(0, min(1, u * 14, (1 - u) * 14))
            ob.scale = (s, s, s)
            for p in ("location", "rotation_euler", "scale"):
                ob.keyframe_insert(p, frame=f + 1)
        cyclic(ob)
    for i in range(150):
        r, a = 290 * math.sqrt(rng.uniform(.01, 1)), rng.uniform(0, 6.28)
        ob = D.objects.new(f"Braise{i}", ember); col.objects.link(ob)
        ph, top = rng.uniform(0, 1), rng.uniform(25, 70)
        for f in range(0, BOUCLE + 1, 12):
            u = (f / BOUCLE + ph) % 1
            ob.location = (r * math.cos(a) + 5 * math.sin(5 * u + i), r * math.sin(a) + 9 * u, -2 + top * u)
            ob.keyframe_insert("location", frame=f + 1)
        cyclic(ob)
        for k in range(3):
            drive(ob, "scale", f"max(0.001,min(1,max(0,({r:.1f}-{FRONT}-20)/40)))", k)


# ---------------------------------------------------------------- monde, lumiere, cameras
def sky_and_light():
    s = bpy.context.scene
    w = D.worlds.new("Ciel"); s.world = w; w.use_nodes = True
    n, l = w.node_tree.nodes, w.node_tree.links
    bg = n["Background"]
    mix = n.new("ShaderNodeMix"); mix.data_type = "RGBA"
    drive(mix.inputs[0], "default_value", "min(1,max(0,c*1.25-0.1))")
    for i, k in ((6, "vivant"), (7, "mort")):
        t = n.new("ShaderNodeTexEnvironment")
        t.image = D.images.load(os.path.join(TEX, f"ciel_{k}.png"), check_existing=True)
        l.new(t.outputs[0], mix.inputs[i])
    l.new(mix.outputs[2], bg.inputs[0])
    lp = n.new("ShaderNodeLightPath")
    st = n.new("ShaderNodeMapRange")                  # la lumiere ambiante est un peu plus douce que le ciel visible
    st.inputs["To Min"].default_value, st.inputs["To Max"].default_value = .95, 1.0
    l.new(lp.outputs["Is Camera Ray"], st.inputs["Value"]); l.new(st.outputs[0], bg.inputs[1])
    sun = D.lights.new("Soleil", "SUN"); sun.angle = .03
    ob = D.objects.new("Soleil", sun); collection("Lumieres").objects.link(ob)
    ob.rotation_euler = (math.radians(47), 0, math.radians(-38))
    drive(sun, "energy", "4.3-1.0*c")
    for i, (a, b) in enumerate(((1, 1), (.90, .62), (.74, .48))):
        drive(sun, "color", f"{a}+({b}-{a})*c", i)


CAMERAS = {
    "Cam_Screen1": ((26, -262, 82), (2, 60, 44), 27),
    "Cam_Screen2": ((-148, -106, 15), (-205, -20, 58), 20),
    "Cam_Plateau": ((-58, -96, 34), (6, 12, 40), 22),
    "Cam_Ensemble": ((-60, -500, 330), (0, 10, 10), 30),
    "Cam_Dessus": ((0, -1, 900), (0, 0, 0), 40),
}


def cameras():
    from mathutils import Vector
    for name, (p, t, lens) in CAMERAS.items():
        c = D.cameras.new(name); c.lens = lens; c.clip_end = 3000; c.sensor_fit = "AUTO"
        o = D.objects.new(name, c); collection("Cameras").objects.link(o)
        o.location = p
        o.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = D.objects["Cam_Screen1"]


GROUPES = {"Sol": "Terrain", "Eau": "Terrain", "Decor": "Montagnes et iles", "Sakura": "Grand sakura", "Bois": "Ressources",
           "Pierre": "Ressources", "Feuille": "Ressources", "Corde": "Ressources", "Plante": "Petites plantes", "Mort": "Ronces (map morte)"}


def main(out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    ctl = D.objects.new("CORRUPTION", None); s.collection.objects.link(ctl)
    ctl.empty_display_size = 20; ctl.location = (0, 0, 130)
    ctl["corruption"] = 0.0
    ctl.id_properties_ui("corruption").update(min=0.0, max=1.0, soft_min=0.0, soft_max=1.0, description="0 = map vivante, 1 = map morte")
    corruption_group()

    m = layout.build()
    lib = {}
    for name, parts in m.protos.items():
        items = []
        for role, g in parts:
            allv = np.concatenate([np.concatenate(p["v"]) for p in g.parts.values()])
            c = (allv.min(0) + allv.max(0)) / 2      # pivot au centre : sert au balancement et au retrecissement
            if role == "liane":
                c[2] = allv[:, 2].max()              # une liane pend de son point haut
            for key, v, lo, t, col in g.arrays():
                items.append((role, c, mesh(f"{name}__{key}__{role}", key, v - c, lo, t, col)))
        lib[name] = items
    for i, p in enumerate(m.places):
        R = rot2(p["yaw"])
        col = collection(GROUPES.get(p["tag"], "Constructions"))
        for role, c, me in lib[p["proto"]]:
            ob = D.objects.new(f"{me.name}.{i:04d}", me)
            col.objects.link(ob)
            ob.location = np.array(p["pos"]) + R @ c * p["scale"]
            ob.rotation_euler[2] = p["yaw"]
            ob.scale = [p["scale"]] * 3
            if p["tag"]:
                ob["type"] = p["tag"]
            r = p["rmort"] if p["rmort"] is not None else math.hypot(*p["pos"][:2])
            if role == "feuille" and p["tag"] != "Plante":
                for k in range(3):
                    drive(ob, "scale", f"{p['scale']:.3f}*max(0.01,1-min(1,max(0,({r:.1f}-{FRONT}-30)/50)))", k)
            elif role == "mort":
                for k in range(3):
                    drive(ob, "scale", f"{p['scale']:.3f}*max(0.001,min(1,max(0,({r:.1f}-{FRONT}-25)/45)))", k)
            if p["anim"]:
                animate(ob, p["anim"], role)
    for name, boxes in m.chutes:
        ob = D.objects.new(name, fall_mesh(name, boxes)); collection("Terrain").objects.link(ob)
    particles(); sky_and_light(); cameras()

    # demonstration : 1-240 map vivante, 241-600 la cendre avance, 601-720 map morte
    for f, v in ((1, 0.0), (240, 0.0), (600, 1.0), (720, 1.0)):
        ctl["corruption"] = v
        ctl.keyframe_insert('["corruption"]', frame=f)
    for fc in bag(ctl).fcurves:
        for k in fc.keyframe_points:
            k.interpolation = "LINEAR"
    s.frame_start, s.frame_end = 1, 720
    s.render.fps = 24
    for f, name in ((1, "Vivante"), (241, "La cendre avance"), (601, "Morte")):
        s.timeline_markers.new(name, frame=f)
    s.render.engine = "CYCLES"
    s.cycles.samples = 48
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 4
    s.view_settings.view_transform = "Standard"
    s.render.resolution_x, s.render.resolution_y = 1920, 1080
    s.unit_settings.system = "NONE"
    s.frame_set(1)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out), compress=True)
    print("objets", len(D.objects), "maillages", len(D.meshes))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "guard_the_blossom_map.blend"))
