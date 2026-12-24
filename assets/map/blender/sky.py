"""Ciel etoile en spirales (vivant) et ciel de cendre (mort) : panorama pour Blender, 6 faces pour Roblox."""
import os
import numpy as np
from PIL import Image
from meshkit import noise

POLE = np.array([.12, .62, .775])
POLE = POLE / np.linalg.norm(POLE)


def _hex(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])


def ramp(t, stops):
    xs = [s[0] for s in stops]
    cs = np.array([_hex(s[1]) for s in stops])
    return np.stack([np.interp(t, xs, cs[:, k]) for k in range(3)], -1)


def sky(d, dead):
    """d : directions unitaires (..., 3), Z vers le haut. Renvoie du sRGB 0..1."""
    el = np.degrees(np.arcsin(np.clip(d[..., 2], -1, 1)))
    az = np.arctan2(d[..., 1], d[..., 0])
    if dead:
        c = ramp(el, [(-90, "#2a2524"), (-4, "#4b403d"), (0, "#b0684c"), (7, "#94776c"), (20, "#7a7472"), (45, "#5c595d"), (90, "#454349")])
        n = sum(noise(d[..., 0] * f + 3, d[..., 1] * f, d[..., 2] * f * 2.6, 20 + i) / 2 ** i for i, f in enumerate((3, 6, 12, 24))) / 1.875
        k = np.clip((n - .42) * 3.4, 0, 1)[..., None] * np.clip((el + 4) / 14, 0, 1)[..., None]
        return np.clip(c * (1 - .62 * k) + .05 * (1 - k) * np.array([1, .75, .65]), 0, 1)
    warm = (.5 + .5 * np.cos(az - np.radians(205)))[..., None] ** 1.5      # couchant orange d'un cote
    a = ramp(el, [(-90, "#9a5fe0"), (-3, "#d98af0"), (0, "#ee9df5"), (9, "#d977f2"), (22, "#a640ee"), (42, "#7426e6"), (90, "#4510b0")])
    b = ramp(el, [(-90, "#e58a70"), (-3, "#ffab5a"), (0, "#ffb060"), (9, "#ff7d86"), (22, "#e650b8"), (42, "#8c2fe0"), (90, "#4510b0")])
    c = a * (1 - warm) + b * warm
    # voiles et trainees d'etoiles : arcs autour du pole
    cosr = d @ POLE
    ang = np.degrees(np.arccos(np.clip(cosr, -1, 1)))
    u = np.cross(POLE, [0, 0, 1.0]); u /= np.linalg.norm(u)
    v = np.cross(POLE, u)
    phi = np.arctan2(d @ v, d @ u)
    fade = np.clip((el - 2) / 14, 0, 1)
    glow = np.zeros(ang.shape)
    for r, w, s in ((47, 2.6, .75), (49.5, .5, .5), (63, 3.4, .20), (72, 4, .14), (30, 2, .22)):
        glow += s * np.exp(-((ang - r) / w) ** 2) * (.65 + .35 * np.cos(phi * 2 + r))
    rng = np.random.default_rng(12)
    for _ in range(46):
        r, head, L = rng.uniform(9, 68), rng.uniform(-np.pi, np.pi), rng.uniform(.35, 1.3)
        w, s = rng.uniform(.12, .30), rng.uniform(.35, .85)
        t = ((head - phi) % (2 * np.pi)) / L
        glow += s * np.exp(-((ang - r) / w) ** 2) * np.clip(1 - t, 0, 1) ** 1.3
        glow += .18 * s * np.exp(-((ang - r) / (w * 5)) ** 2) * np.clip(1 - t, 0, 1) ** 1.3
        h = np.cos(np.radians(r)) * POLE + np.sin(np.radians(r)) * (np.cos(head) * u + np.sin(head) * v)
        q = np.degrees(np.arccos(np.clip(d @ h, -1, 1)))
        glow += 1.1 * np.exp(-(q / .38) ** 2) + .38 * np.exp(-(q / 1.1) ** 2)
    glow *= fade
    for i in range(330):                                                    # etoiles
        z = rng.uniform(.04, 1)
        p = rng.uniform(0, 2 * np.pi)
        h = np.array([np.sqrt(1 - z * z) * np.cos(p), np.sqrt(1 - z * z) * np.sin(p), z])
        m = d @ h > np.cos(np.radians(2.2))
        if m.any():
            q = np.degrees(np.arccos(np.clip(d[m] @ h, -1, 1)))
            s = rng.uniform(.10, .26)
            glow[m] += rng.uniform(.4, 1) * np.exp(-(q / s) ** 2)
            if i % 14 == 0:                                                 # etoiles a branches
                e1 = np.cross(h, [0, 0, 1.0]); e1 /= np.linalg.norm(e1)
                e2 = np.cross(h, e1)
                x, y = np.degrees(d[m] @ e1), np.degrees(d[m] @ e2)
                glow[m] += np.exp(-np.abs(x) / .5 - np.abs(y) / .05) + np.exp(-np.abs(y) / .5 - np.abs(x) / .05)
    g = np.clip(glow, 0, 1.4)[..., None]
    return np.clip(c + g * (np.array([1, .80, 1.0]) - c * .55), 0, 1)


def equirect(w):
    az = (np.arange(w) + .5) / w * 2 * np.pi - np.pi          # convention de Blender : le centre regarde +X
    el = np.pi / 2 - (np.arange(w // 2) + .5) / (w // 2) * np.pi
    A, E = np.meshgrid(-az, el)
    return np.stack([np.cos(E) * np.cos(A), np.cos(E) * np.sin(A), np.sin(E)], -1)


def face(name, n):
    """Faces d'un Sky Roblox, axes Roblox (Y haut, -Z devant) ramenes a Blender : (x, y, z) -> (x, -z, y)."""
    t = (np.arange(n) + .5) / n * 2 - 1
    U, V = np.meshgrid(t, -t)
    o = np.ones_like(U)
    x, y, z = {"Ft": (U, V, -o), "Bk": (-U, V, o), "Rt": (o, V, U), "Lf": (-o, V, -U), "Up": (U, o, V), "Dn": (U, -o, -V)}[name]
    d = np.stack([x, -z, y], -1)
    return d / np.linalg.norm(d, axis=-1, keepdims=True)


def save(a, path):
    Image.fromarray((a * 255 + .5).astype(np.uint8)).save(path)


def one(job):
    out, kind, name = job
    if name == "pano":
        save(sky(equirect(3072), kind == "mort"), f"{out}/ciel_{kind}.png")
    else:
        save(sky(face(name, 1024), kind == "mort"), f"{out}/skybox/{kind}_{name}.png")


def waterfall_tile(path):
    """Tuile repetable de tirets clairs sur fond bleu, comme la grande cascade du screen."""
    rng = np.random.default_rng(5)
    a = np.zeros((128, 64), np.uint8)
    for x in range(0, 64, 4):
        y = rng.integers(0, 24)
        end = y + 128
        while y < end - 14:
            L = rng.integers(8, 26)
            a[np.arange(y, y + L) % 128, x:x + 4] = rng.choice([150, 205, 255])
            y += L + rng.integers(12, 34)
    im = np.zeros((128, 64, 4), np.uint8)
    im[..., :3] = (222, 238, 255)
    im[..., 3] = a
    Image.fromarray(im).resize((256, 512), Image.NEAREST).save(path)


if __name__ == "__main__":
    from multiprocessing import Pool
    import sys
    noms = sys.argv[1:] or ["pano", "Ft", "Bk", "Lf", "Rt", "Up", "Dn"]
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")
    os.makedirs(out + "/skybox", exist_ok=True)
    waterfall_tile(out + "/cascade.png")
    with Pool(3) as p:
        p.map(one, [(out, k, n) for k in ("vivant", "mort") for n in noms], chunksize=1)
