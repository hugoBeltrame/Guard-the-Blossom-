"""Prépare les fichiers GLB à envoyer sur Roblox, dans construit/envoi/ : insectes et arsenal avec os et textures.

    pip install bpy numpy pillow
    python paquet.py DOSSIER_DE_LA_MAP                      # tout, en paquets de 6 Mo au plus, et src/modeles/Centres.luau
    python paquet.py DOSSIER_DE_LA_MAP essai Fourmi Reine   # un seul fichier essai.glb avec ces modèles

Dans un GLB, chaque maillage porte le nom de son modèle (Fourmi, MurBois...) et ses os s'appellent « Fourmi.Racine » :
Roblox garde ainsi des noms uniques, et le jeu enlève le début du nom.
Axes : Blender (x, y, z) -> Roblox (x, z, -y). Roblox fait faire un demi-tour à tout GLB importé : on le fait
d'avance (DEMI_TOUR), pour que l'avant arrive bien vers -Z.
images.glb contient toutes les images seules (lueurs, ciel, menus), chacune sur un petit plan « Image__nom » :
un seul envoi au lieu d'une centaine.
"""
import io
import json
import struct
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu" / "construit" / "envoi"
DEMI_TOUR = np.array([-1., 1., -1.])
MAXI = 6_000_000    # la limite annoncée est de 20 Mo, mais Roblox a refusé plusieurs fichiers de 13 Mo


class Glb:
    def __init__(self):
        self.d = bytearray()
        self.j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "accessors": [],
                  "bufferViews": [], "materials": [], "textures": [], "images": [], "skins": [], "samplers": [{"magFilter": 9728, "minFilter": 9729}]}

    def ajouter(self, cle, x):
        self.j[cle].append(x)
        return len(self.j[cle]) - 1

    def vue(self, octets, **kw):
        self.d += b"\0" * (-len(self.d) % 4)
        i = self.ajouter("bufferViews", {"buffer": 0, "byteOffset": len(self.d), "byteLength": len(octets), **kw})
        self.d += octets
        return i

    def tableau(self, a, type_, cible=None, bornes=False):
        a = np.ascontiguousarray(a)
        code = {"<f4": 5126, "<u2": 5123, "|u1": 5121}[a.dtype.str]
        x = {"bufferView": self.vue(a.tobytes(), **({"target": cible} if cible else {})), "componentType": code,
             "count": a.size if type_ == "SCALAR" else len(a), "type": type_}
        if bornes:
            x["min"], x["max"] = a.min(0).tolist(), a.max(0).tolist()
        return self.ajouter("accessors", x)

    def texture(self, chemin):
        octets = Path(chemin).read_bytes()
        if len(octets) > 400_000 and "arsenal" in Path(chemin).parts:      # 256 couleurs suffisent, le fichier est bien plus léger
            t = io.BytesIO()
            Image.open(chemin).convert("RGB").quantize(256, dither=Image.Dither.NONE).save(t, "PNG", optimize=True)
            octets = t.getvalue()
        image = self.ajouter("images", {"bufferView": self.vue(octets), "mimeType": "image/png", "name": Path(chemin).stem})
        return {"index": self.ajouter("textures", {"source": image, "sampler": 0})}

    def modele(self, m):
        """Un maillage rigide par os, avec son squelette et sa texture."""
        at = {"POSITION": self.tableau(m["pos"].astype("<f4"), "VEC3", 34962, True),
              "NORMAL": self.tableau(m["nor"].astype("<f4"), "VEC3", 34962),
              "TEXCOORD_0": self.tableau(m["uv"].astype("<f4"), "VEC2", 34962)}
        n = len(m["pos"])
        assert n < 65535 and len(m["tri"]) <= 20000, m["nom"]
        jo, w = np.zeros((n, 4), "u1"), np.zeros((n, 4), "<f4")
        jo[:, 0], w[:, 0] = m["os_s"], 1
        at["JOINTS_0"], at["WEIGHTS_0"] = self.tableau(jo, "VEC4", 34962), self.tableau(w, "VEC4", 34962)
        mat = {"name": m["nom"], "pbrMetallicRoughness": {"baseColorTexture": self.texture(m["couleur"]), "metallicFactor": 0, "roughnessFactor": .8}}
        prim = {"attributes": at, "indices": self.tableau(m["tri"].astype("<u2").reshape(-1), "SCALAR", 34963), "material": self.ajouter("materials", mat)}
        maille = self.ajouter("meshes", {"name": m["nom"], "primitives": [prim]})
        debut = len(self.j["nodes"])
        inv = np.tile(np.eye(4), (len(m["os"]), 1, 1))
        for i, (nom, parent, tete) in enumerate(m["os"]):
            base = m["os"][parent][2] if parent is not None else np.zeros(3)
            self.ajouter("nodes", {"name": f"{m['nom']}.{nom}", "translation": (tete - base).tolist()})
            inv[i, 3, :3] = -tete          # rangé colonne par colonne, comme le veut glTF
            if parent is not None:
                self.j["nodes"][debut + parent].setdefault("children", []).append(debut + i)
            else:
                self.j["scenes"][0]["nodes"].append(debut + i)
        peau = self.ajouter("skins", {"name": m["nom"], "joints": list(range(debut, debut + len(m["os"]))), "skeleton": debut,
                                      "inverseBindMatrices": self.tableau(inv.astype("<f4").reshape(-1, 16), "MAT4")})
        self.j["scenes"][0]["nodes"].append(self.ajouter("nodes", {"name": m["nom"], "mesh": maille, "skin": peau}))

    def plan(self, nom, chemin, i):
        """Un carré qui porte une image."""
        pos = np.array([[0, 0, 0], [4, 0, 0], [4, 4, 0], [0, 4, 0]], "<f4")
        at = {"POSITION": self.tableau(pos, "VEC3", 34962, True), "NORMAL": self.tableau(np.array([[0, 0, 1]] * 4, "<f4"), "VEC3", 34962),
              "TEXCOORD_0": self.tableau(np.array([[0, 1], [1, 1], [1, 0], [0, 0]], "<f4"), "VEC2", 34962)}
        mat = self.ajouter("materials", {"name": nom, "pbrMetallicRoughness": {"baseColorTexture": self.texture(chemin), "metallicFactor": 0}})
        maille = self.ajouter("meshes", {"name": nom, "primitives": [{"attributes": at, "indices": self.tableau(np.array([0, 1, 2, 0, 2, 3], "<u2"), "SCALAR", 34963), "material": mat}]})
        self.j["scenes"][0]["nodes"].append(self.ajouter("nodes", {"name": nom, "mesh": maille, "translation": [5 * (i % 12), 5 * (i // 12), 0]}))

    def ecrire(self, chemin):
        self.d += b"\0" * (-len(self.d) % 4)
        j = {k: v for k, v in self.j.items() if v != []}
        j["buffers"] = [{"byteLength": len(self.d)}]
        t = json.dumps(j, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        chemin.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(self.d)) + struct.pack("<I4s", len(t), b"JSON") + t
                           + struct.pack("<I4s", len(self.d), b"BIN\0") + self.d)


def lire(args):
    """Fabrique un modèle comme dans Blender et le range en tableaux."""
    famille, objet, rang = args
    import modeles as X
    if famille == "insectes":
        fabrique, elite = X.INS.ESPECES[objet]
        nom, m = (elite, fabrique(True)) if rang else (objet, fabrique(False))
        textures = RACINE / "assets/insectes/textures"
    elif famille == "compagnons":
        nom, m, textures = objet, X.COM.CATALOGUE[objet][0](), RACINE / "assets/compagnons/textures"
    else:
        f = X.ARS.CATALOGUE[objet]
        nom, m = list(f["modeles"])[rang], f["fabrique"](rang)
        textures = RACINE / "assets/arsenal/textures" / famille
    sommets, faces, uvs, os_s, _, _ = m.mailler()

    def rbx(a):
        a = np.asarray(a, float) * m.taille
        return np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1) * DEMI_TOUR
    pos, f = rbx(sommets), np.array(faces)
    nor = np.cross(pos[f[:, 1]] - pos[f[:, 0]], pos[f[:, 2]] - pos[f[:, 0]])
    nor = np.repeat(nor / np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9), 4, 0)
    uv = np.array(uvs).reshape(-1, 2)
    rang_os = {o: i for i, o in enumerate(m.os)}
    lueur = textures / f"{nom}_Lueur.png"
    return {"nom": nom, "pos": pos, "nor": nor, "uv": np.stack([uv[:, 0], 1 - uv[:, 1]], -1),
            "tri": np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]]), "os_s": [rang_os[o] for o in os_s],
            "os": [(o, rang_os[p] if p else None, rbx(t)) for o, (p, t) in m.os.items()],
            "couleur": textures / f"{nom}_Couleur.png",
            "lueur": lueur if np.asarray(Image.open(lueur).convert("L")).max() > 8 else None}


def centre(m):
    pos = m["pos"] * DEMI_TOUR
    mini, maxi = pos.min(0), pos.max(0)
    return [((mini + maxi) / 2).round(4).tolist(), (maxi - mini).round(4).tolist()]


def ligne(n, c, t):
    return f"\t{n} = {{ {json.dumps(c)[1:-1]}, {json.dumps(t)[1:-1]} }},"


def ajouter_centres(centres):
    """Ajoute ou remplace seulement ces modèles dans Centres.luau."""
    f = RACINE / "jeu/src/modeles/Centres.luau"
    lignes = [x for x in f.read_text().splitlines() if x.strip().split(" = ")[0] not in centres]
    fin = next(i for i, x in enumerate(lignes) if x.startswith("}"))
    f.write_text("\n".join(lignes[:fin] + [ligne(n, c, t) for n, (c, t) in centres.items()] + lignes[fin:]) + "\n")


def principal(map_, noms):
    import modeles as X
    taches = [("insectes", o, r) for o in X.INS.ESPECES for r in (0, 1)]
    taches += [("compagnons", o, 0) for o in X.COM.CATALOGUE]
    taches += [(f["famille"], o, r) for o, f in X.ARS.CATALOGUE.items() for r in range(len(f["modeles"]))]
    SORTIE.mkdir(parents=True, exist_ok=True)
    with Pool(4) as p:
        if noms:
            g = Glb()
            voulues = [t for t in taches if {t[1], *(X.INS.ESPECES[t[1]][1:] if t[0] == "insectes" else ())} & set(noms[1:])]
            centres = {}
            for m in p.imap(lire, voulues or taches):
                if m["nom"] in noms[1:]:
                    g.modele(m)
                    centres[m["nom"]] = centre(m)
            g.ecrire(SORTIE / f"{noms[0]}.glb")
            ajouter_centres(centres)
            return
        for f in SORTIE.glob("modeles_*.glb"):
            f.unlink()
        g, k, centres, images = Glb(), 1, {}, []
        for m in p.imap(lire, taches):
            centres[m["nom"]] = centre(m)
            if len(g.d) > MAXI - 2_000_000:
                g.ecrire(SORTIE / f"modeles_{k}.glb")
                g, k = Glb(), k + 1
            g.modele(m)
            if m["lueur"]:
                images.append(m["lueur"])
        g.ecrire(SORTIE / f"modeles_{k}.glb")
    images += sorted((map_ / "textures/skybox").glob("*.png")) + sorted((RACINE / "assets/menus/atlas").glob("*.png"))
    g = Glb()
    for i, f in enumerate(images):
        nom = "Ciel_" + f.stem if "skybox" in f.parts else "Menus_" + f.stem if "atlas" in f.parts else f.stem
        g.plan("Image__" + nom, f, i)
    g.ecrire(SORTIE / "images.glb")
    lignes = [ligne(n, c, t) for n, (c, t) in centres.items()]
    (RACINE / "jeu/src/modeles/Centres.luau").write_text(
        "-- Généré par jeu/outils/paquet.py. Pour chaque maillage : son centre par rapport au pied du modèle (x, y, z), puis sa taille.\n"
        "return {\n" + "\n".join(lignes) + "\n} :: { [string]: { number } }\n")


if __name__ == "__main__":
    principal(Path(sys.argv[1]), sys.argv[2:])
