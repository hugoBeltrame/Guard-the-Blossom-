"""Assemble la map, le code et les menus pour Roblox Studio, dans construit/envoi/.

    pip install numpy ; rojo 7.6 dans le PATH
    python assembler.py DOSSIER_DE_LA_MAP      # celui qui contient export/, roblox/ et textures/

- map/ : copie de MapData et MapBuilder (jamais dans GitHub tant que la map n'est pas validée)
- construit/envoi/map_*.glb : les maillages et les matières, en fichiers de moins de 6 Mo
- construit/envoi/code.rbxm : tout le code, rangé par service ; studio/Monter.luau le met en place
- construit/blossom.rbxlx : la même chose en place complète, avec la map en brouillon
"""
import json
import shutil
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np

JEU = Path(__file__).resolve().parents[1]
ENVOI = JEU / "construit" / "envoi"
MAXI = 6_000_000


def lire(chemin):
    b = chemin.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


class Morceau:
    """Un nouveau GLB fait de quelques noeuds d'un autre."""

    def __init__(self, j, d):
        self.j, self.d = j, d
        self.s = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": []}]}
        self.b, self.vus = bytearray(), {}

    def copier(self, cle, i):
        """Copie l'objet n° i de la liste `cle` et tout ce qu'il utilise ; renvoie son nouveau numéro."""
        if (cle, i) in self.vus:
            return self.vus[cle, i]
        x = json.loads(json.dumps(self.j[cle][i]))
        if cle == "nodes":
            assert "children" not in x and "skin" not in x
            x["mesh"] = self.copier("meshes", x["mesh"])
        elif cle == "meshes":
            for p in x["primitives"]:
                p["attributes"] = {k: self.copier("accessors", v) for k, v in p["attributes"].items()}
                for k in ("POSITION", "NORMAL"):
                    self.demi_tour(p["attributes"][k])
                p["indices"] = self.copier("accessors", p["indices"])
                if "material" in p:
                    p["material"] = self.copier("materials", p["material"])
        elif cle == "accessors":
            x["bufferView"] = self.copier("bufferViews", x["bufferView"])
        elif cle == "bufferViews":
            o = x.get("byteOffset", 0)
            self.b += b"\0" * (-len(self.b) % 4)
            x["byteOffset"] = len(self.b)
            self.b += self.d[o:o + x["byteLength"]]
        elif cle == "materials":
            for t in (x.get("pbrMetallicRoughness", {}), x):
                for k, v in t.items():
                    if k.endswith("Texture"):
                        v["index"] = self.copier("textures", v["index"])
        elif cle == "textures":
            x["source"] = self.copier("images", x["source"])
            if "sampler" in x:
                x["sampler"] = self.copier("samplers", x["sampler"])
        elif cle == "images":
            x["bufferView"] = self.copier("bufferViews", x["bufferView"])
        self.s.setdefault(cle, []).append(x)
        self.vus[cle, i] = len(self.s[cle]) - 1
        return self.vus[cle, i]

    def demi_tour(self, i):
        """Roblox tourne de 180° tout GLB importé : on tourne d'avance pour que la map arrive dans le bon sens."""
        if ("tour", i) in self.vus:
            return
        self.vus["tour", i] = True
        a = self.s["accessors"][i]
        o = self.s["bufferViews"][a["bufferView"]]["byteOffset"] + a.get("byteOffset", 0)
        v = np.frombuffer(self.b, "<f4", a["count"] * 3, o).reshape(-1, 3) * np.array([-1, 1, -1], "<f4")
        self.b[o:o + v.nbytes] = v.astype("<f4").tobytes()
        if "min" in a:
            a["min"], a["max"] = v.min(0).tolist(), v.max(0).tolist()

    def ecrire(self, chemin):
        self.b += b"\0" * (-len(self.b) % 4)
        self.s["buffers"] = [{"byteLength": len(self.b)}]
        t = json.dumps(self.s, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        chemin.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(self.b)) + struct.pack("<I4s", len(t), b"JSON") + t
                           + struct.pack("<I4s", len(self.b), b"BIN\0") + self.b)


def couper(source, nom):
    j, d = lire(source)
    m, k = Morceau(j, d), 1
    for i in range(len(j["nodes"])):
        m.s["scenes"][0]["nodes"].append(m.copier("nodes", i))
        if len(m.b) > MAXI - 1_500_000:
            m.ecrire(ENVOI / f"{nom}_{k}.glb")
            m, k = Morceau(j, d), k + 1
    if m.b:
        m.ecrire(ENVOI / f"{nom}_{k}.glb")


def remplacer(texte, a, b):
    assert texte.count(a) == 1, a
    return texte.replace(a, b)


def principal(source):
    ENVOI.mkdir(parents=True, exist_ok=True)
    (JEU / "map").mkdir(exist_ok=True)
    for f in ENVOI.glob("map_*.glb"):
        f.unlink()
    for i, g in enumerate(sorted((source / "export").glob("*.glb"))):
        couper(g, f"map_{i}")
    shutil.copy(source / "roblox/MapData.luau", JEU / "map")
    shutil.copy(source / "roblox/LobbyData.luau", JEU / "map")
    s = (source / "roblox/MapBuilder.luau").read_text()
    # le brouillon de la map est fait de Parts, pas de MeshParts
    s = remplacer(s, "local index: { [string]: MeshPart }", "local index: { [string]: BasePart }")
    s = remplacer(s, 'if d:IsA("MeshPart") then\n\t\t\tindex', 'if d:IsA("BasePart") then\n\t\t\tindex')
    (JEU / "map/MapBuilder.luau").write_text(s)

    projet = json.loads((JEU / "default.project.json").read_text())
    subprocess.run(["rojo", "build", "default.project.json", "-o", "construit/blossom.rbxlx"], cwd=JEU, check=True)
    # le même arbre, mais dans des dossiers : un modèle ne peut pas contenir de services
    t = projet["tree"]
    dossier = {"$className": "Folder"}
    code = {"name": "Code", "globIgnorePaths": projet["globIgnorePaths"], "tree": {
        **dossier, "ReplicatedStorage": {**dossier, **t["ReplicatedStorage"]}, "ServerScriptService": {**dossier, **t["ServerScriptService"]},
        "StarterPlayerScripts": {**dossier, **t["StarterPlayer"]["StarterPlayerScripts"]}}}
    provisoire = JEU / "code.project.json"
    try:
        for nom in ("code", "code_sans_map"):   # le deuxième peut aller sur GitHub
            provisoire.write_text(json.dumps(code))
            subprocess.run(["rojo", "build", "code.project.json", "-o", f"construit/envoi/{nom}.rbxm"], cwd=JEU, check=True)
            for m in ("MapData", "MapBuilder", "LobbyData"):
                code["tree"]["ReplicatedStorage"].pop(m, None)
    finally:
        provisoire.unlink()
    for f in sorted(ENVOI.iterdir()):
        print(f"{f.stat().st_size / 1e6:6.2f} Mo  {f.name}")


if __name__ == "__main__":
    principal(Path(sys.argv[1]))
