"""Fabrique les hitbox des murs et des tourelles à partir de leurs vrais modèles.

    python outils/hitbox.py        # écrit src/partage/Hitbox.luau

Chaque modèle est rempli de petits cubes, puis recouvert de quelques boîtes. Les battants des portes ont
leurs propres boîtes : elles disparaissent quand la porte s'ouvre, et le cadre reste solide.
"""
import base64
import pathlib
import re
import struct
import numpy as np
from boites import couvrir

JEU = pathlib.Path(__file__).resolve().parent.parent
PAS = .2
OUVRANTS = ("Porte", "Battant")


def lire(fichier):
    s = fichier.read_text()
    os_ = re.findall(r'\{"(\w+)",(\d+),([-\d.]+),([-\d.]+),([-\d.]+)\}', s.split("modeles=")[0])
    monde, noms, ouvrant = [], [], []
    for nom, p, *t in os_:
        p = int(p)
        base = monde[p - 1] if p else np.zeros(3)
        monde.append(base + np.array(t, float))
        noms.append(nom)
        ouvrant.append(nom.startswith(OUVRANTS) or bool(p) and ouvrant[p - 1])
    for m in re.finditer(r'(\w+)=\{taille=.*?boites="([^"]*)"', s):
        d = base64.b64decode(m[2])
        L = []
        for i in range(0, len(d), 14):
            o, _, *q = struct.unpack("<BB3h3H", d[i:i + 14])
            c, t = monde[o - 1] + np.array(q[:3]) / 200, np.array(q[3:]) / 200
            L.append((c - t / 2, c + t / 2, ouvrant[o - 1]))
        yield m[1], L


def hitbox(L, fente, petit, maxi):
    """fente : creux rebouchés, pour que le mur soit lisse et qu'on ne s'accroche pas aux planches.
    petit : plus petite épaisseur gardée, pour ne pas buter sur les fleurs et les feuilles (en studs)."""
    if not L:
        return []
    bas = np.floor(np.min([a for a, _ in L], 0) / PAS).astype(int)
    haut = np.ceil(np.max([b for _, b in L], 0) / PAS).astype(int)
    occ = np.zeros(haut - bas, bool)
    for a, b in L:
        i, j = np.round(a / PAS).astype(int) - bas, np.round(b / PAS).astype(int) - bas
        occ[tuple(slice(max(0, x), max(y, x + 1)) for x, y in zip(i, j))] = True
    occ = fermer(occ, round(fente / PAS))
    n = max(1, round(petit / PAS))
    fin = ouvrir(occ, n)
    boites = couvrir(fin if fin.any() else occ, .02, maxi, 40)
    res = []
    for b in boites:
        a, c = (np.array(b[:3]) + bas) * PAS, (np.array(b[3:]) + bas) * PAS
        res.append(((a + c) / 2, c - a))
    return res


def etaler(occ, n, a):
    m = np.pad(occ, [(n - 1, n - 1) if k == a else (0, 0) for k in range(3)])
    return np.lib.stride_tricks.sliding_window_view(m, n, axis=a).any(-1)


def fermer(occ, n):
    """Remplit, le long de chaque axe, les creux d'au plus n cases."""
    for a in range(3):
        g = etaler(occ, n + 1, a)
        occ = occ | np.lib.stride_tricks.sliding_window_view(g, n + 1, axis=a).all(-1)
    return occ


def ouvrir(occ, n):
    """Efface ce qui est plus fin que n cases."""
    if min(occ.shape) < n:
        return np.zeros_like(occ)
    e = np.lib.stride_tricks.sliding_window_view(occ, (n, n, n)).all((-1, -2, -3))
    res = np.zeros_like(occ)
    for i, j, k in np.argwhere(e):
        res[i:i + n, j:j + n, k:k + n] = True
    return res


def ligne(b, porte):
    c, t = b
    return "{" + ",".join(f"{v:.2f}".rstrip("0").rstrip(".") for v in (*c, *t)) + (",true" if porte else "") + "}"


def main():
    R = ["--!strict", "-- Généré par jeu/outils/hitbox.py : ne pas modifier à la main.",
         "-- { x, y, z, largeur, hauteur, profondeur, vrai si c'est un battant de porte }, depuis le pied de la pièce.",
         "return {"]
    for famille, fente, petit, maxi in (("murs", 1.6, .8, 14), ("tourelles", 1.2, 1.2, 9)):
        for f in sorted((JEU / "src/modeles" / famille).glob("*.luau")):
            for nom, L in lire(f):
                fixe = hitbox([(a, b) for a, b, o in L if not o], fente, petit, maxi)
                porte = hitbox([(a, b) for a, b, o in L if o], 1.6, .4, 2)
                R.append(f"\t{nom} = {{ " + ", ".join([ligne(b, False) for b in fixe] + [ligne(b, True) for b in porte]) + " },")
                print(nom, len(fixe), len(porte), end=" | ")
    R.append("} :: { [string]: { { any } } }\n")
    (JEU / "src/partage/Hitbox.luau").write_text("\n".join(R))


if __name__ == "__main__":
    main()
