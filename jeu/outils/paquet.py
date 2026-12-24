"""Prépare tout ce qui doit être envoyé sur Roblox : maillages, squelettes et images, dans construit/paquet/.

    pip install bpy numpy pillow zstandard
    python paquet.py DOSSIER_DE_LA_MAP      # celui qui contient export/, roblox/ et textures/

assembler.py met ensuite ces fichiers dans construit/GuardTheBlossom.rbxm, à insérer dans Studio, où
studio/Envoi.luau les envoie sur le compte. Tout est compressé en zstd puis en base64, par morceaux « nom~1.txt ».

Un maillage : u32 nn nc nu nv nt no | f32 centre[3], echelle | normales i8x3 | couleurs u8x3 | uv f32x2
| positions i16x3 | numéros u16 de normale, puis de couleur, puis d'uv | os u8 | triangles u16x3
| os (u8 parent, f32x3 tête, u8 longueur, nom)
Les numéros commencent à 0 ; 65535 = rien.
Une image, première ligne en haut : u8 0 | pixels RGB ; ou u8 1 | 256 couleurs RGB | un octet par pixel.
"""
import base64
import json
import re
import shutil
import struct
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import zstandard
from PIL import Image

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu" / "construit" / "paquet"
RIEN = 65535
MORCEAU = 190_000           # une StringValue ne dépasse pas 200 000 caractères


def uniques(a):
    """Lignes distinctes, et le numéro de chaque ligne d'origine."""
    u, i = np.unique(a, axis=0, return_inverse=True)
    assert len(u) < RIEN
    return u, i.reshape(-1).astype("<u2")


def comprimer(octets):
    return zstandard.ZstdCompressor(level=19).compress(bytes(octets))


def ecrire(nom, comprime):
    """Écrit les morceaux et renvoie leur nombre."""
    t = base64.b64encode(comprime).decode()
    morceaux = [t[i:i + MORCEAU] for i in range(0, len(t), MORCEAU)]
    for i, m in enumerate(morceaux):
        (SORTIE / f"{nom}~{i + 1}.txt").write_text(m)
    return len(morceaux)


def ecrire_maillage(nom, pos, nor, tri, coul=None, uv=None, os_s=None, os=()):
    """`os` : [(nom, numéro du parent ou 0, tête)] ; `os_s` : numéro de l'os (à partir de 1) de chaque sommet."""
    n = len(pos)
    assert n <= 60000 and len(tri) <= 20000, (nom, n, len(tri))
    mini, maxi = pos.min(0), pos.max(0)
    centre = (mini + maxi) / 2
    echelle = float((maxi - mini).max()) / 2 / 32767
    p = np.round((pos - centre) / echelle).astype("<i2")
    un, i_n = uniques(np.round(nor * 127).astype("i1"))
    uc, ic = uniques(np.clip(np.round(coul * 255), 0, 255).astype("u1")) if coul is not None else (np.zeros((0, 3), "u1"), np.full(n, RIEN, "<u2"))
    uu, iu = uniques(uv.astype("<f4")) if uv is not None else (np.zeros((0, 2), "<f4"), np.full(n, RIEN, "<u2"))
    o = np.zeros(n, "u1") if os_s is None else np.array(os_s, "u1")
    a, b, c = (p[tri[:, k]].astype(int) for k in range(3))
    tri = tri[np.abs(np.cross(b - a, c - a)).sum(1) > 0]
    d = bytearray(struct.pack("<6I4f", len(un), len(uc), len(uu), n, len(tri), len(os), *centre, echelle))
    for t in (un, uc, uu, p, i_n, ic, iu, o, tri.astype("<u2")):
        d += t.tobytes()
    for nom_os, parent, tete in os:
        d += struct.pack("<B3fB", parent, *tete, len(nom_os)) + nom_os.encode()
    return {"nom": nom, "morceaux": ecrire(nom, comprimer(d)), "centre": [round(float(x), 4) for x in centre], "taille": [round(float(x), 4) for x in maxi - mini], "triangles": len(tri)}


def ecrire_image(nom, chemin):
    im = Image.open(chemin).convert("RGB")
    if max(im.size) > 1024:
        im.thumbnail((1024, 1024), Image.LANCZOS)
    c = comprimer(b"\0" + im.tobytes())
    if len(c) > 700_000:   # les matières les plus fines : 256 couleurs suffisent
        q = im.quantize(256, dither=Image.Dither.NONE)
        c = comprimer(b"\1" + bytes(q.getpalette()).ljust(768, b"\0") + q.tobytes())
    return {"nom": nom, "l": im.size[0], "h": im.size[1], "morceaux": ecrire(nom, c)}


# ------------------------------------------------------------------ insectes et arsenal
def modele(args):
    famille, objet, rang = args
    import modeles as X
    if famille == "insectes":
        fabrique, elite = X.INS.ESPECES[objet]
        nom, m = (elite, fabrique(True)) if rang else (objet, fabrique(False))
        textures = RACINE / "assets/insectes/textures"
    else:
        f = X.ARS.CATALOGUE[objet]
        nom, m = list(f["modeles"])[rang], f["fabrique"](rang)
        textures = RACINE / "assets/arsenal/textures" / famille
    sommets, faces, uvs, os_s, _, _ = m.mailler()

    def rbx(a):
        a = np.asarray(a, float)
        return np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1)
    pos = rbx(sommets * m.taille)
    f = np.array(faces)
    nor = np.cross(pos[f[:, 1]] - pos[f[:, 0]], pos[f[:, 2]] - pos[f[:, 0]])
    long = np.linalg.norm(nor, axis=1, keepdims=True)
    nor = np.repeat(nor / np.maximum(long, 1e-9), 4, 0)
    uv = np.array(uvs).reshape(-1, 2)
    uv = np.stack([uv[:, 0], 1 - uv[:, 1]], -1)
    rang_os = {o: i + 1 for i, o in enumerate(m.os)}
    liste = [(o, rang_os[p] if p else 0, rbx(np.array(t) * m.taille)) for o, (p, t) in m.os.items()]
    tri = np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
    fiche = ecrire_maillage(nom, pos, nor, tri, uv=uv, os_s=[rang_os[o] for o in os_s], os=liste)
    fiche["os"] = [[o, p, *(round(float(v), 4) for v in t)] for o, p, t in liste]
    fiche["couleur"] = nom + "_Couleur"
    images = [ecrire_image(nom + "_Couleur", textures / f"{nom}_Couleur.png")]
    lueur = textures / f"{nom}_Lueur.png"
    if np.asarray(Image.open(lueur).convert("L")).max() > 8:
        images.append(ecrire_image(nom + "_Lueur", lueur))
        fiche["lueur"] = nom + "_Lueur"
    return fiche, images


# ------------------------------------------------------------------ map
def srgb(c):
    return np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 0) ** (1 / 2.4) - .055)


def glb(chemin):
    b = chemin.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j, donnees = json.loads(b[20:20 + n]), b[28 + n:]

    def lire(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        assert "byteStride" not in v
        r = np.frombuffer(donnees, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
        return r / np.iinfo(t).max if a.get("normalized") else r
    for nd in j["nodes"]:
        prims = j["meshes"][nd["mesh"]]["primitives"]
        assert len(prims) == 1, nd["name"]
        at = prims[0]["attributes"]
        coul = srgb(lire(at["COLOR_0"])[:, :3]) if "COLOR_0" in at else None
        yield nd["name"], lire(at["POSITION"]).astype(float), lire(at["NORMAL"]).astype(float), lire(prims[0]["indices"]).reshape(-1, 3).astype(int), coul


def principal(map_):
    shutil.rmtree(SORTIE, ignore_errors=True)
    SORTIE.mkdir(parents=True)
    import modeles as X
    taches = [("insectes", o, r) for o in X.INS.ESPECES for r in (0, 1)]
    taches += [(f["famille"], o, r) for o, f in X.ARS.CATALOGUE.items() for r in range(len(f["modeles"]))]
    man = {"modeles": [], "map": [], "images": [], "matieres": []}
    with Pool(4) as p:
        for fiche, images in p.imap(modele, taches):
            man["modeles"].append(fiche)
            man["images"] += images
    data = (map_ / "roblox/MapData.luau").read_text()
    for g in sorted((map_ / "export").glob("[1-9]*.glb")):
        for nom, pos, nor, tri, coul in glb(g):
            f = ecrire_maillage(nom, pos, nor, tri, coul=coul)
            f["solide"] = nom.endswith("__bois") and not nom.startswith(("Sol_", "Eau_"))
            man["map"].append(f)
    noms = [f["nom"] for f in man["map"]]
    assert len(set(noms)) == len(noms)
    voulus = set(re.findall(r'\{"([^"]+__[^"]+__[^"]+)",\{', data))
    print("maillages demandés par la map mais absents :", voulus - set(noms))
    tex = map_ / "textures"
    bloc = data[data.index("M.Matieres"):]
    for nom, matiere, studs, base in re.findall(r'\{"([^"]+)","([^"]+)",([\d.]+),"(\w+)"\}', bloc[:bloc.index("\n}")]):
        man["matieres"].append({"nom": nom, "matiere": matiere, "studs": float(studs), "base": base})
    for m in sorted({x["matiere"] for x in man["matieres"]}):
        for k in ("couleur", "relief", "rugosite"):
            man["images"].append(ecrire_image(f"Matiere_{m}_{k}", tex / "matieres" / f"{m}_{k}.jpg"))
    man["images"].append(ecrire_image("Cascade", tex / "cascade.png"))
    for c in sorted((tex / "skybox").glob("*.png")):
        man["images"].append(ecrire_image("Ciel_" + c.stem, c))
    for i in (1, 2):
        man["images"].append(ecrire_image(f"Menus_atlas_{i}", RACINE / f"assets/menus/atlas/atlas_{i}.png"))
    (SORTIE / "manifeste.json").write_text(json.dumps(man, separators=(",", ":")))
    print({k: len(v) for k, v in man.items() if isinstance(v, list)}, sum(f.stat().st_size for f in SORTIE.iterdir()) // 1000, "ko")


if __name__ == "__main__":
    principal(Path(sys.argv[1]))
