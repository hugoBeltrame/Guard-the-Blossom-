"""Monte un TikTok : plans calés sur le rythme, titre, bruitages, musique. python3 monter.py <numéro> [...]"""
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import plans as P

L, H, FPS, SR = 1080, 1920, 60, 48000
SRC, MUS, OUT, POLICE = Path("/tmp/tk/src"), Path("/tmp/mus/src"), Path(__import__("os").environ.get("SORTIE", "/mnt/project-files/tiktok/videos")), "/tmp/tk/f/tt.ttf"
FF = ["ffmpeg", "-v", "error", "-nostdin"]


# ---------------------------------------------------------------- son
def lire_son(f, debut=0.0, duree=None):
    c = FF + (["-ss", str(debut)] if debut else []) + ["-i", str(f)] + (["-t", str(duree)] if duree else [])
    b = subprocess.run(c + ["-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True).stdout
    return np.frombuffer(b, np.float32).reshape(-1, 2).copy()


def passe(x, bas, haut):
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    s *= 1 / (1 + (f / haut) ** 4) * (1 - 1 / (1 + (f / max(bas, 1)) ** 4))
    return np.fft.irfft(s, len(x)).astype(np.float32)


rng = np.random.default_rng(4)


def souffle(d=0.42):
    n = int(d * SR)
    t = np.linspace(0, 1, n)
    b = rng.normal(size=n)
    env = np.sin(np.pi * t ** 1.6) ** 2
    x = passe(b, 300, 1600) * (1 - t) + passe(b, 900, 5200) * t
    return (x * env * 0.5).astype(np.float32)


def impact(d=1.3):
    n = int(d * SR)
    t = np.arange(n) / SR
    f = 42 + 90 * np.exp(-t * 22)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 4.2)
    x += passe(rng.normal(size=n), 60, 900) * np.exp(-t * 14) * 0.9
    return (np.tanh(x * 1.5) * 0.7).astype(np.float32)


def montee(d):
    n = int(d * SR)
    t = np.linspace(0, 1, n)
    b = rng.normal(size=n)
    return ((passe(b, 200, 1500) * (1 - t) + passe(b, 2500, 9000) * t) * t ** 2.4 * 0.5).astype(np.float32)


# ---------------------------------------------------------------- image
def police(taille):
    f = ImageFont.truetype(POLICE, taille)
    axes = f.get_variation_axes()
    v = []
    for a in axes:
        n = a["name"] if isinstance(a["name"], str) else a["name"].decode()
        v.append({"Weight": 900, "Width": 100}.get(n, a["default"]))
    f.set_variation_by_axes(v)
    return f


def titre(texte, taille, contour=True):
    f = police(taille)
    im = Image.new("L", (L, 900), 0)
    bord = Image.new("L", (L, 900), 0)
    d, e = ImageDraw.Draw(im), ImageDraw.Draw(bord)
    y = 60
    for ligne in texte.split("\n"):
        w = d.textlength(ligne, font=f)
        assert w < L - 110, (ligne, w)
        d.text(((L - w) / 2, y), ligne, font=f, fill=255)
        if contour:
            e.text(((L - w) / 2, y), ligne, font=f, fill=255, stroke_width=max(5, taille // 12), stroke_fill=255)
        y += int(taille * 1.12)
    h = y + 60
    a, b = np.array(im)[:h], np.array(bord)[:h]
    if contour:
        ombre = cv2.GaussianBlur(b, (0, 0), 9)
        b = np.maximum(b, (np.roll(ombre, 6, 0) * 0.45).astype(np.uint8))
    return a, b


def lisse(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def poser(img, t, a, b, cx, cy, echelle, alpha, style):
    h, w = a.shape
    if echelle != 1:
        M = np.float32([[echelle, 0, w / 2 * (1 - echelle)], [0, echelle, h / 2 * (1 - echelle)]])
        a, b = cv2.warpAffine(a, M, (w, h)), cv2.warpAffine(b, M, (w, h))
    y0 = int(cy - h / 2)
    z = img[y0:y0 + h]
    a16, b16 = (a.astype(np.uint16) * int(alpha * 256)) >> 8, (b.astype(np.uint16) * int(alpha * 256)) >> 8
    if style == "inverse":
        # le texte inverse ce qui passe derrière, comme sur les affiches de jeu
        inv = 255 - z
        gris = inv.mean(2, keepdims=True)
        inv = np.clip(gris + (inv - gris) * 0.35, 0, 255)
        lum = np.where(gris > 120, np.clip(inv * 1.35, 0, 255), inv * 0.45)
        k = a16[..., None] / 255
        z[:] = (z * (1 - k) + lum * k).astype(np.uint8)
    else:
        z[:] = (z * (255 - b16[..., None]) // 255).astype(np.uint8)
        c = np.array(style, np.uint16)
        z[:] = ((z * (255 - a16[..., None]) + c * a16[..., None]) // 255).astype(np.uint8)


def plan(scene, debut, images, vitesse):
    f = SRC / f"{P.SCENES.index(scene) + 1:02d}.mp4"
    filtre = f"transpose=2,setpts=(PTS-STARTPTS)/{vitesse},fps={FPS},scale={L}:{H}:flags=lanczos,unsharp=5:5:0.35,eq=contrast=1.05:saturation=1.08,format=rgb24"
    p = subprocess.Popen(FF + ["-ss", f"{debut:.4f}", "-i", str(f), "-vf", filtre, "-frames:v", str(images), "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
    der = None
    for _ in range(images):
        b = p.stdout.read(L * H * 3)
        if len(b) == L * H * 3:
            der = np.frombuffer(b, np.uint8).reshape(H, L, 3)
        assert der is not None, f"plan vide : {scene} {debut}"
        yield der.copy()
    p.stdout.close()
    p.wait()


def monter(n):
    v = P.VIDEOS[n]
    mus, bpm, t0 = P.MUSIQUES[v["musique"]]
    temps = 60 / bpm
    t0 += v.get("plus", 0) * temps
    intro = v.get("intro", 0) * temps
    # chaque coupe tombe pile sur un temps
    coupes, total = [0], 0
    for pl in v["plans"]:
        total += pl[2]
        coupes.append(round(total * temps * FPS))
    images = coupes[-1]
    duree = images / FPS

    # ---- son
    son = lire_son(MUS / mus, max(0, t0 - intro), duree + 0.2)[:int(duree * SR)]
    if len(son) < int(duree * SR):
        son = np.pad(son, ((0, int(duree * SR) - len(son)), (0, 0)))
    son *= 0.82 / max(1e-3, np.percentile(np.abs(son), 99.7))
    fx = np.zeros(len(son) + SR * 3, np.float32)

    def ajouter(x, t, g):
        i = int(max(0, t) * SR)
        fx[i:i + len(x)] += x[:len(fx) - i] * g

    for k, pl in enumerate(v["plans"]):
        o = pl[4] if len(pl) > 4 else {}
        c = coupes[k] / FPS
        if o.get("souffle"):
            ajouter(souffle(), c - 0.3, 0.55)
        if o.get("impact"):
            ajouter(impact(), c, 0.75)
        for q in o.get("impacts", []):
            ajouter(impact(), c + q, 0.6)
    if intro:
        ajouter(montee(intro), 0, 0.5)
    mix = son + fx[:len(son), None]
    fin = int(0.35 * SR)
    mix[-fin:] *= np.linspace(1, 0, fin)[:, None] ** 1.5
    mix[:240] *= np.linspace(0, 1, 240)[:, None]
    mix = np.tanh(mix * 1.05) * 0.89
    OUT.mkdir(parents=True, exist_ok=True)
    nom = f"{n:02d}-{v['nom']}"
    wav = Path(f"/tmp/tk/{nom}.f32")
    wav.write_bytes(mix.astype(np.float32).tobytes())

    # ---- image
    textes = []
    for tx in v["titres"]:
        texte, d, f = tx[0], tx[1] * temps, (duree + 1 if tx[2] is None else tx[2] * temps)
        o = tx[3] if len(tx) > 3 else {}
        a, bo = titre(texte, o.get("taille", 104), o.get("style") != "inverse")
        textes.append((d, f, a, bo, o))
    sortie = f"/tmp/tk/{nom}.mp4"
    enc = subprocess.Popen(FF + ["-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{L}x{H}", "-r", str(FPS), "-i", "-",
                                 "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", str(wav),
                                 "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-maxrate", "24M", "-bufsize", "48M", "-pix_fmt", "yuv420p",
                                 "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                                 "-c:a", "aac", "-b:a", "256k", "-shortest", "-movflags", "+faststart", sortie], stdin=subprocess.PIPE)
    i = 0
    for k, pl in enumerate(v["plans"]):
        scene, debut, _, vitesse = pl[:4]
        o = pl[4] if len(pl) > 4 else {}
        nb = coupes[k + 1] - coupes[k]
        for j, img in enumerate(plan(scene, debut, nb, vitesse)):
            t = i / FPS
            # un léger élan à chaque coupe, puis la caméra reprend
            z = 1 + o.get("zoom", 0.05) * np.exp(-j / 7)
            if o.get("impact"):
                z += 0.05 * np.exp(-j / 5)
            if z > 1.002:
                M = np.float32([[z, 0, L / 2 * (1 - z)], [0, z, H / 2 * (1 - z)]])
                img = cv2.warpAffine(img, M, (L, H), flags=cv2.INTER_LINEAR)
            if o.get("eclair") and j < 7:
                img = cv2.convertScaleAbs(img, alpha=1, beta=150 * (1 - j / 7) ** 2)
            bandes = v.get("bandes")
            if bandes:
                # la vidéo s'ouvre comme des paupières
                h = int(H / 2 * (1 - lisse(t / (bandes * temps))) if t < bandes * temps else 0)
                if h:
                    img[:h], img[H - h:] = 0, 0
            for d, f, a, bo, op in textes:
                if d <= t < f:
                    q = t - d
                    e = 1 + 0.16 * np.exp(-q * 16) * np.cos(q * 26) if not op.get("doux") else 1
                    al = min(1, q / 0.06 if not op.get("doux") else q / 0.35, max(0, (f - t) / 0.08))
                    if op.get("bat"):
                        e += 0.035 * np.exp(-((t % temps) * 9))
                    poser(img, q, a, bo, L / 2, op.get("y", 620), float(e), float(al), op.get("style", (255, 255, 255)))
            enc.stdin.write(img.tobytes())
            i += 1
    enc.stdin.close()
    assert enc.wait() == 0
    (OUT / f"{nom}.mp4").write_bytes(Path(sortie).read_bytes())
    print(nom, f"{duree:.1f}s", f"{60 / temps:.2f} bpm", f"{Path(sortie).stat().st_size / 1e6:.0f} Mo", flush=True)


if __name__ == "__main__":
    for x in sys.argv[1:]:
        monter(int(x))
