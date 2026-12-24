"""Assemble les dessins et écrit ce que Roblox charge.

    python atlas.py

- roblox/MenusBlossom/Dessins/Paquet_N.luau : les pixels compressés, lus directement par le jeu ;
- roblox/MenusBlossom/Dessins/Index.luau : taille et place de chaque dessin ;
- atlas/atlas_N.png : les mêmes dessins en images, pour les envoyer sur Roblox si on préfère.
"""
import base64
from pathlib import Path

import numpy as np
from PIL import Image

import dessins

MENUS = Path(__file__).resolve().parent.parent
LUA = MENUS / "roblox" / "MenusBlossom" / "Dessins"
COTE, PAQUET = 1024, 150_000


def lz(b):
    """LZ minimal. Octet c < 128 : c+1 octets bruts. Sinon : copie de c-124 octets, distance sur 2 octets."""
    s, brut, vu, i, n = bytearray(), bytearray(), {}, 0, len(b)

    def vider():
        for k in range(0, len(brut), 128):
            m = brut[k:k + 128]
            s.append(len(m) - 1)
            s.extend(m)
        brut.clear()

    while i < n:
        cle = b[i:i + 4]
        ml, md = 0, 0
        for j in reversed(vu.get(cle, ())[-24:]):
            if i - j > 65535:
                break
            k = 0
            while k < 131 and i + k < n and b[j + k] == b[i + k]:
                k += 1
            if k > ml:
                ml, md = k, i - j
        pas = ml if ml >= 4 else 1
        if ml >= 4:
            vider()
            s += bytes((ml + 124, md & 255, md >> 8))
        else:
            brut.append(b[i])
        for k in range(i, i + pas):
            vu.setdefault(b[k:k + 4], []).append(k)
        i += pas
    vider()
    return bytes(s)


def coder(t):
    """Palette (nombre - 1, puis RVBA) suivie d'un indice par pixel, le tout compressé."""
    plat = t.reshape(-1, 4).copy()
    plat[plat[:, 3] == 0] = 0
    pal, idx = np.unique(plat, axis=0, return_inverse=True)
    if len(pal) > 256:
        im = Image.fromarray(plat[:, :3].reshape(*t.shape[:2], 3)).quantize(255, dither=0)
        rgb = np.array(im.convert("RGB")).reshape(-1, 3)
        plat[:, :3] = np.where(plat[:, 3:] > 0, rgb, 0)
        pal, idx = np.unique(plat, axis=0, return_inverse=True)
    t[:] = plat.reshape(t.shape)
    return lz(bytes([len(pal) - 1]) + pal.tobytes() + idx.reshape(-1).astype(np.uint8).tobytes())


def main():
    D = dessins.tout()
    for d in (LUA, MENUS / "atlas"):
        d.mkdir(parents=True, exist_ok=True)
        for f in list(d.glob("Paquet_*.luau")) + list(d.glob("atlas_*.png")):
            f.unlink()
    codes = {n: coder(t) for n, t in D.items()}

    # rangement par étagères, une marge d'un pixel entre les dessins
    pages, place = [], {}
    x = y = h = 0
    for n in sorted(D, key=lambda n: (-D[n].shape[0], -D[n].shape[1], n)):
        hh, ll = D[n].shape[:2]
        if not pages or x + ll > COTE:
            x, y, h = 0, y + h, hh + 1
        if not pages or y + hh > COTE:
            pages.append(np.zeros((COTE, COTE, 4), np.uint8))
            x, y, h = 0, 0, hh + 1
        pages[-1][y:y + hh, x:x + ll] = D[n]
        place[n] = (len(pages), x, y)
        x += ll + 1
    for i, p in enumerate(pages, 1):
        Image.fromarray(p).save(MENUS / "atlas" / f"atlas_{i}.png")

    paquets, lignes = [""], []
    for n in sorted(D):
        c = base64.b64encode(codes[n]).decode()
        if len(paquets[-1]) + len(c) > PAQUET:
            paquets.append("")
        hh, ll = D[n].shape[:2]
        a, ax, ay = place[n]
        lignes.append(f'\t["{n}"] = {{ {ll}, {hh}, {a}, {ax}, {ay}, {len(paquets)}, {len(paquets[-1]) + 1}, {len(c)} }},')
        paquets[-1] += c
    entete = "--!strict\n-- Fichier fabriqué par src/atlas.py : ne pas modifier à la main.\n"
    for i, p in enumerate(paquets, 1):
        (LUA / f"Paquet_{i}.luau").write_text(f'{entete}return "{p}"\n')
    (LUA / "Index.luau").write_text(
        entete + "-- nom = { largeur, hauteur, atlas, x, y, paquet, début, longueur }\nlocal index: { [string]: { number } } = {\n"
        + "\n".join(lignes) + f"\n}}\n\nreturn {{ paquets = {len(paquets)}, dessins = index }}\n")
    print(len(D), "dessins,", len(pages), "atlas,", len(paquets), "paquets,", sum(map(len, paquets)) // 1024, "Ko")


if __name__ == "__main__":
    main()
