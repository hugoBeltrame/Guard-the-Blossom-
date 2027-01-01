"""Range tous les scripts dans MenusBlossom.rbxmx, à glisser dans StarterPlayerScripts : python paquet.py"""
from pathlib import Path
from xml.sax.saxutils import escape

MENUS = Path(__file__).resolve().parent.parent
RACINE = MENUS / "roblox" / "MenusBlossom"


def objet(classe, nom, source, enfants):
    s = ""
    if source is not None:
        s = f'<string name="Source">{escape(source)}</string>'
    return f'<Item class="{classe}"><Properties><string name="Name">{escape(nom)}</string>{s}</Properties>{"".join(enfants)}</Item>'


def dossier(d):
    enfants = [dossier(p) if p.is_dir() else objet("ModuleScript", p.stem, p.read_text(), [])
               for p in sorted(d.iterdir()) if not p.name.startswith("init.")]
    for f, classe in (("init.client.luau", "LocalScript"), ("init.luau", "ModuleScript")):
        if (d / f).exists():
            return objet(classe, d.name, (d / f).read_text(), enfants)
    return objet("Folder", d.name, None, enfants)


if __name__ == "__main__":
    (MENUS / "roblox" / "MenusBlossom.rbxmx").write_text(f'<roblox version="4">{dossier(RACINE)}</roblox>\n')
