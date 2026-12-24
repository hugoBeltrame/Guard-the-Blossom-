"""Fabrique la page d'aperçu jouable dans apercu/site : python construire.py <dossier de node_modules> <image de fond>"""
import json
import shutil
import sys
from pathlib import Path

from PIL import Image

ICI = Path(__file__).resolve().parent
MENUS = ICI.parent
SITE = ICI / "site"


def main():
    modules, fond = Path(sys.argv[1]), sys.argv[2]
    SITE.mkdir(exist_ok=True)
    racine = MENUS / "roblox" / "MenusBlossom"
    f = {}
    for p in sorted(racine.rglob("*.luau")):
        rel = p.relative_to(racine).with_suffix("")
        nom = "/".join(x for x in ("MenusBlossom", *rel.parts) if x not in ("init", "init.client"))
        f[nom] = p.read_text()
    (SITE / "scripts.json").write_text(json.dumps(f, ensure_ascii=False))
    for n in ("roblox.luau", "moteur.js", "index.html"):
        if (ICI / n).exists():
            shutil.copy(ICI / n, SITE / (n.replace(".luau", ".txt")))
    for p in (MENUS / "atlas").glob("*.png"):
        shutil.copy(p, SITE / p.name)
    im = Image.open(fond).convert("RGB")
    im.crop((0, int(im.height * .12), im.width, int(im.height * .88))).save(SITE / "fond.jpg", quality=84)
    d = SITE / "luau"
    (d / "lib").mkdir(parents=True, exist_ok=True)
    src = modules / "luau-web" / "src"
    shutil.copy(src / "index.js", d / "index.js")
    for p in (src / "lib").glob("*.js"):
        shutil.copy(p, d / "lib" / p.name)
    shutil.copy(modules / "luau-web" / "LICENSE", d / "LICENSE.txt")
    shutil.copy(modules / "@fontsource" / "press-start-2p" / "files" / "press-start-2p-latin-400-normal.woff2", SITE / "police.woff2")


if __name__ == "__main__":
    main()
