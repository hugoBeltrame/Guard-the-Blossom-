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


# ---------------------------------------------------------------- texte
EMOJI = "/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf"


def police(taille, graisse=700):
    f = ImageFont.truetype(POLICE, taille)
    f.set_variation_by_axes([36, 100, graisse, 0])  # taille optique, largeur, graisse, penché
    return f


def est_emoji(c):
    return ord(c) > 0x2700


def titre(texte, taille, graisse=700):
    """Le titre simple de TikTok : blanc, fin contour noir, émojis en couleur. Rend une image RGBA serrée en hauteur."""
    f, fe = police(taille, graisse), ImageFont.truetype(EMOJI, 109)
    lignes = texte.split("\n")
    haut = int(taille * 1.22)
    im = Image.new("RGBA", (L, haut * len(lignes) + 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for n, ligne in enumerate(lignes):
        t, e = ligne.rstrip("".join(c for c in ligne if est_emoji(c))), [c for c in ligne if est_emoji(c)]
        w = d.textlength(t, font=f) + len(e) * taille * 1.12
        assert w < L - 70, (ligne, w)
        x, y = (L - w) / 2, 12 + n * haut
        d.text((x, y), t, font=f, fill="white", stroke_width=max(3, round(taille * 0.075)), stroke_fill="black")
        x += d.textlength(t, font=f)
        for c in e:
            g = Image.new("RGBA", (136, 128), (0, 0, 0, 0))
            ImageDraw.Draw(g).text((0, 0), c, font=fe, embedded_color=True)
            g = g.resize((int(taille * 1.08), int(taille * 1.02)), Image.LANCZOS)
            im.alpha_composite(g, (int(x), int(y + taille * 0.14)))
            x += taille * 1.12
    return np.array(im)


def coller(img, t, cy):
    y = int(cy - t.shape[0] / 2)
    z = img[y:y + t.shape[0]]
    k = t[..., 3:].astype(np.uint16)
    z[:] = ((z * (255 - k) + t[..., :3].astype(np.uint16) * k) // 255).astype(np.uint8)


# ---------------------------------------------------------------- image
def lire(scene, debut, images, vitesse, filtre, l, h):
    f = SRC / f"{P.SCENES.index(scene) + 1:02d}.mp4"
    vf = f"setpts=(PTS-STARTPTS)/{vitesse},fps={FPS},{filtre},format=rgb24"
    p = subprocess.Popen(FF + ["-ss", f"{debut:.4f}", "-i", str(f), "-vf", vf, "-frames:v", str(images), "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
    der, manque = None, 0
    for _ in range(images):
        b = p.stdout.read(l * h * 3)
        if len(b) == l * h * 3:
            der = np.frombuffer(b, np.uint8).reshape(h, l, 3)
        else:
            manque += 1
        assert der is not None and manque < 4, f"plan trop court : {scene} {debut}"
        yield der.copy()
    p.stdout.close()
    p.wait()


NET = "unsharp=5:5:0.3"


def plan_lent(pl, nb):
    yield from lire(pl[0], pl[1], nb, pl[3], f"transpose=2,scale={L}:{H}:flags=lanczos,{NET}", L, H)


LL, LH = 1920, 1080  # les vidéos larges


def plan_large(pl, nb):
    yield from lire(pl[0], pl[1], nb, pl[3], f"crop=1816:1022:0:20,scale={LL}:{LH}:flags=lanczos,eq=contrast=1.05:saturation=1.12:gamma=1.06,{NET}", LL, LH)


POLICES = {"rond": "/tmp/tk/f/Poppins-Black.ttf", "bulle": "/tmp/tk/f/TitanOne-Regular.ttf"}


def masque(texte, police_, largeur):
    """Le mot au centre : un masque de la taille de l'image. Les couleurs du décor y sont inversées."""
    taille = 40
    while ImageFont.truetype(POLICES[police_], taille + 2).getlength(texte) < largeur and taille < 300:
        taille += 2
    f = ImageFont.truetype(POLICES[police_], taille)
    im = Image.new("L", (LL, LH), 0)
    ImageDraw.Draw(im).text((LL / 2, LH / 2), texte, font=f, fill=255, anchor="mm")
    m = np.array(im)
    y, x = np.where(m > 0)
    zone = (slice(y.min(), y.max() + 1), slice(x.min(), x.max() + 1))
    return zone, m[zone][..., None].astype(np.uint16)


# un décor gris moyen a un inverse gris moyen : on l'éclaircit
PLUS_CLAIR = np.array([80 * max(0, 1 - abs(g - 135) / 60) for g in range(256)], np.uint8)


def inverser(img, zone, k):
    z = img[zone]
    # l'inverse, un peu poussé pour rester lisible sur les teintes moyennes
    inv = cv2.convertScaleAbs(255 - z, alpha=1.25, beta=-14)
    gris = cv2.cvtColor(z, cv2.COLOR_RGB2GRAY)
    inv = cv2.add(inv, cv2.cvtColor(PLUS_CLAIR[gris], cv2.COLOR_GRAY2RGB)).astype(np.uint16)
    z[:] = ((z * (255 - k) + inv * k) // 255).astype(np.uint8)


def rideau(img, t, duree, ouvre):
    """Les bandes noires s'ouvrent au début et se ferment à la fin."""
    e = min(max(0, (t - 0.12) / ouvre), max(0, (duree - 0.03 - t) / 0.4))
    if e < 1:
        k = e * e * (3 - 2 * e)
        b = int(round(LH / 2 * (1 - k)))
        img[:b], img[LH - b:] = 0, 0


MODELES = {"lent": plan_lent, "large": plan_large}


def monter(n):
    v = P.VIDEOS[n]
    mus, bpm, t0 = P.MUSIQUES[v["musique"]]
    large = v["style"] == "large"
    l, h = (LL, LH) if large else (L, H)
    unite = 60 / bpm if large else 1
    coupes, total = [0], 0
    for pl in v["plans"]:
        total += pl[2]
        coupes.append(round(total * unite * FPS))
    duree = coupes[-1] / FPS
    nb = int(duree * SR)

    son = lire_son(MUS / mus, t0, duree + 0.2)[:nb]
    son = np.pad(son, ((0, nb - len(son)), (0, 0)))
    son *= (0.8 if large else 0.6) / max(1e-3, np.percentile(np.abs(son), 99.7))
    son[:2400] *= np.linspace(0, 1, 2400)[:, None]
    son[-int(0.5 * SR):] *= np.linspace(1, 0, int(0.5 * SR))[:, None]
    nom = f"{n:02d}-{v['nom']}"
    wav = Path(f"/tmp/tk/{nom}.f32")
    wav.write_bytes(np.tanh(son).astype(np.float32).tobytes())

    if large:
        zone, k_mot = masque(v["titre"], v["police"], 1080 if len(v["titre"]) < 7 else 1400)
    else:
        t_mot = titre(v["titre"], 60)
    OUT.mkdir(parents=True, exist_ok=True)
    sortie = f"/tmp/tk/{nom}.mp4"
    enc = subprocess.Popen(FF + ["-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{l}x{h}", "-r", str(FPS), "-i", "-",
                                 "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", str(wav),
                                 "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-maxrate", "24M", "-bufsize", "48M", "-pix_fmt", "yuv420p",
                                 "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                                 "-c:a", "aac", "-b:a", "256k", "-shortest", "-movflags", "+faststart", sortie], stdin=subprocess.PIPE)
    j = 0
    for k, pl in enumerate(v["plans"]):
        for img in MODELES[v["style"]](pl, coupes[k + 1] - coupes[k]):
            if large:
                inverser(img, zone, k_mot)
                rideau(img, j / FPS, duree, v.get("ouvre", 0.45))
            else:
                coller(img, t_mot, H * 0.665)
            j += 1
            enc.stdin.write(img.tobytes())
    enc.stdin.close()
    assert enc.wait() == 0
    (OUT / f"{nom}.mp4").write_bytes(Path(sortie).read_bytes())
    print(nom, f"{duree:.1f}s", f"{Path(sortie).stat().st_size / 1e6:.0f} Mo", flush=True)


if __name__ == "__main__":
    for x in sys.argv[1:]:
        monter(int(x))
