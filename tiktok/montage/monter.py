"""Monte un TikTok : plans calés sur le rythme, titre. Sans son : hugo le choisit dans TikTok. python3 monter.py <numéro> [...]"""
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import plans as P

L, H, FPS = 1080, 1920, 60
SRC, OUT, POLICE = Path("/tmp/tk/src"), Path(__import__("os").environ.get("SORTIE", "/mnt/project-files/tiktok/videos")), "/tmp/tk/f/tt.ttf"
FF = ["ffmpeg", "-v", "error", "-nostdin"]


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
    yield from lire(pl[0], pl[1], nb, pl[3], f"transpose=2,scale={L}:{H}:flags=lanczos,eq=gamma={1.18 if est_nuit(pl[0]) and pl[0] != 'lent_nuit' else 1},{NET}", L, H)


def rapprocher(images, zoom, cx, cy, debut, fin):
    """Un plan un peu recadré sur un point (en part de l'image), qui retrouve tout doucement son cadre entre debut et fin."""
    for j, img in enumerate(images):
        k = min(1, max(0, (j / FPS - debut) / (fin - debut)))
        z = zoom + (1 - zoom) * k * k * (3 - 2 * k)
        m = np.float32([[z, 0, L * cx * (1 - z)], [0, z, H * cy * (1 - z)]])
        yield img if z < 1.0005 else cv2.warpAffine(img, m, (L, H), flags=cv2.INTER_CUBIC)


LL, LH = 1920, 1080  # les vidéos larges


def est_nuit(scene):
    return any(x in scene for x in ("nuit", "vague", "combat", "colonne", "lune", "petales", "pluie", "geants", "phalene", "Shogun", "Colosse", "Ryu", "Reine", "Lucane", "Tisseuse"))


def plan_large(pl, nb):
    gamma = 1.15 if est_nuit(pl[0]) and pl[0] != "loin_nuit_tombe" else 1.06
    yield from lire(pl[0], pl[1], nb, pl[3], f"crop=1816:1022:0:20,scale={LL}:{LH}:flags=lanczos,eq=contrast=1.05:saturation=1.12:gamma={gamma},{NET}", LL, LH)


POLICES = {"rond": "/tmp/tk/f/Poppins-Black.ttf", "bulle": "/tmp/tk/f/TitanOne-Regular.ttf"}


def masque(texte, police_, largeur, hauteur=0.5):
    """Le mot au centre : un masque de la taille de l'image. Les couleurs du décor y sont inversées."""
    taille = 40
    while ImageFont.truetype(POLICES[police_], taille + 2).getlength(texte) < largeur and taille < 300:
        taille += 2
    f = ImageFont.truetype(POLICES[police_], taille)
    im = Image.new("L", (LL, LH), 0)
    ImageDraw.Draw(im).text((LL / 2, LH * hauteur), texte, font=f, fill=255, anchor="mm")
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
    _, bpm, _ = P.MUSIQUES[v["musique"]]
    large = v["style"] == "large"
    l, h = (LL, LH) if large else (L, H)
    unite = 60 / bpm if large else 1
    coupes, total = [0], 0
    for pl in v["plans"]:
        total += pl[2]
        coupes.append(round(total * unite * FPS))
    duree = coupes[-1] / FPS

    nom = f"{n:02d}-{v['nom']}"

    if large:
        zone, k_mot = masque(v["titre"], v["police"], 1080 if len(v["titre"]) < 7 else 1400, v.get("hauteur", 0.5))
    else:
        t_mot = titre(v["titre"], v.get("taille", 60))
    OUT.mkdir(parents=True, exist_ok=True)
    sortie = f"/tmp/tk/{nom}.mp4"
    enc = subprocess.Popen(FF + ["-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{l}x{h}", "-r", str(FPS), "-i", "-",
                                 "-c:v", "libx264", "-preset", "veryfast", "-crf", "17", "-maxrate", "24M", "-bufsize", "48M", "-pix_fmt", "yuv420p",
                                 "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                                 "-movflags", "+faststart", sortie], stdin=subprocess.PIPE)
    j = 0
    for k, pl in enumerate(v["plans"]):
        images = MODELES[v["style"]](pl, coupes[k + 1] - coupes[k])
        if len(pl) > 4:
            images = rapprocher(images, *pl[4])
        for img in images:
            if large:
                inverser(img, zone, k_mot)
                rideau(img, j / FPS, duree, v.get("ouvre", 0.45))
            else:
                coller(img, t_mot, H * v.get("hauteur", 0.665))
            j += 1
            enc.stdin.write(img.tobytes())
    enc.stdin.close()
    assert enc.wait() == 0
    (OUT / f"{nom}.mp4").write_bytes(Path(sortie).read_bytes())
    print(nom, f"{duree:.1f}s", f"{Path(sortie).stat().st_size / 1e6:.0f} Mo", flush=True)


if __name__ == "__main__":
    for x in sys.argv[1:]:
        monter(int(x))
