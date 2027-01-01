"""Exporte tous les insectes et tout l'arsenal pour le jeu : squelette, boîtes et animations en Luau.

    pip install bpy numpy
    python modeles.py                  # tout
    python modeles.py Fourmi Baliste   # seulement ceux-là
    python modeles.py Box skins/EpeePetale

Le jeu peut ainsi montrer et animer chaque modèle sans rien importer. Quand les vrais maillages
(les FBX de assets/) sont dans Studio, il les prend à la place, avec les mêmes animations.
Axes : Blender (x, y, z) -> Roblox (x, z, -y).
"""
import base64
import importlib.util
import json
import struct
import sys
from multiprocessing import Pool
from pathlib import Path

import bpy  # noqa: F401  (donne mathutils)

RACINE = Path(__file__).resolve().parents[2]
SORTIE = RACINE / "jeu" / "src" / "modeles"
sys.path[:0] = [str(RACINE / "assets" / d / "src") for d in ("insectes", "arsenal", "joueur", "skins", "compagnons")]
IPS, PAS = 30, 2           # une pose sur deux : le jeu calcule les poses entre deux
UNITE = 200                # 1 stud = 200, dans des entiers de 16 bits


def charger(nom_module, dossier):
    """Les deux dossiers ont chacun leur catalogue.py."""
    spec = importlib.util.spec_from_file_location(nom_module, RACINE / "assets" / dossier / "src" / "catalogue.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


INS = charger("cat_insectes", "insectes")
ARS = charger("cat_arsenal", "arsenal")
_spec = importlib.util.spec_from_file_location("build_compagnons", RACINE / "assets/compagnons/src/build.py")
COM = importlib.util.module_from_spec(_spec)      # compagnons, marchand, soleil et lune
_spec.loader.exec_module(COM)
import blocs  # noqa: E402
import box as B  # noqa: E402
import joueur as J  # noqa: E402
import mouvements as M  # noqa: E402
import skins as SK  # noqa: E402
from animations import elan  # noqa: E402


def rbx(v):
    return v[0], v[2], -v[1]


def ent(x, mini=-32767, maxi=32767):
    x = round(x)
    assert mini <= x <= maxi, x
    return x


def texte(octets):
    return base64.b64encode(bytes(octets)).decode()


def lua_boites(m, rang, gros, limite=260):
    couleurs, data = [], bytearray()
    liste = blocs.boites(m, gros)
    if not gros and len(liste) > limite:
        liste = blocs.boites(m, True)
    for os, mini, maxi, coul in liste:
        if coul not in couleurs:
            couleurs.append(coul)
        mini, maxi = list(mini), list(maxi)
        if os in m.minces:
            ax, ep, centre = m.minces[os]
            mini[ax], maxi[ax] = centre + (mini[ax] - centre) * ep, centre + (maxi[ax] - centre) * ep
        tete = m.os[os][1]
        c = rbx([((a + b) / 2 - t) * m.taille * UNITE for a, b, t in zip(mini, maxi, tete)])
        s = [(b - a) * m.taille * UNITE for a, b in zip(mini, maxi)]
        data += struct.pack("<BB3h3H", rang[os], couleurs.index(coul), *map(ent, c), ent(s[0]), ent(s[2]), ent(s[1]))
    pal = ",".join('{"%s",%s}' % ("".join("%02x" % round(v * 255) for v in m.palette[c]), str(c.startswith("lueur")).lower()) for c in couleurs)
    return "{couleurs={%s},boites=\"%s\"}" % (pal, texte(data)), len(data) // 14


def lua_anim(m, rang, poses, infos):
    images = [r for _, r in poses]
    n = len(images) - 1
    choix = list(range(0, n, PAS)) + [n]
    pistes, data = [], bytearray()
    for os in m.os:
        if os not in images[0]:
            continue
        rot = any(abs(abs(r[os][1].w) - 1) > 1e-6 for r in images)
        loc = any(r[os][0].length > 1e-5 for r in images)
        if rot or loc:
            pistes.append((os, rot, loc))
    for i in choix:
        for os, rot, loc in pistes:
            l, q = images[i][os]
            if rot:
                x, y, z = rbx((q.x, q.y, q.z))
                data += struct.pack("<4h", *(ent(v * 32767) for v in (x, y, z, q.w)))
            if loc:
                data += struct.pack("<3h", *(ent(max(-32000, min(32000, v * m.taille * UNITE))) for v in rbx(l)))
    champs = [f"duree={round(n / IPS, 4)}", f"boucle={str(infos.get('boucle', False)).lower()}",
              "temps={" + ",".join(str(round(i / IPS, 4)) for i in choix) + "}",
              "pistes={" + ",".join("{%d,%s,%s}" % (rang[o], str(r).lower(), str(l).lower()) for o, r, l in pistes) + "}"]
    if "impacts_s" in infos:
        champs.append("impacts={" + ",".join(map(str, infos["impacts_s"])) + "}")
    if "vitesse_studs_s" in infos:
        champs.append(f"vitesse={infos['vitesse_studs_s']}")
    if "bascule_s" in infos:
        champs.append(f"bascule={infos['bascule_s']}")
    return "{" + ",".join(champs) + f',data="{texte(data)}"' + "}"


def exporter_skins(arme):
    """Un fichier par arme : les boîtes de ses dix skins. Os et animations sont ceux de l'arme."""
    rang = {os: i + 1 for i, os in enumerate(ARS.CATALOGUE[arme]["fabrique"](0).os)}
    lignes, comptes = ["-- Généré par jeu/outils/modeles.py : ne pas modifier à la main.", "return {"], {}
    for theme in SK.THEMES:
        s, comptes[theme] = lua_boites(SK.skin(arme, theme), rang, False, 560)
        lignes.append(f"\t{theme}={s},")
    d = SORTIE / "skins"
    d.mkdir(parents=True, exist_ok=True)
    (d / f"{arme}.luau").write_text("\n".join([*lignes, "}", ""]))
    return arme, comptes, None


def mesurer(m):
    return [round((max(c) - min(c) + 1) * m.taille, 1) for c in zip(*m.blocs)]


def exporter(nom):
    if nom.startswith("skins/"):
        return exporter_skins(nom[6:])
    if nom in INS.ESPECES:
        famille = "insectes"
        fabrique, elite = INS.ESPECES[nom]
        modeles = [(nom, fabrique(False)), (elite, fabrique(True))]
        m = modeles[0][1]
        poses = {a: INS.echantillonner(m, nom, a) for a in INS.DUREES[nom]}
        fiche = json.loads((RACINE / "assets/insectes/insectes.json").read_text())[nom]
        extra = f"vole={str(fiche['vole']).lower()},boss={str(fiche.get('boss', False)).lower()},"
    elif nom == "Box":
        famille, extra = "box", ""
        modeles = [(b, B.box(i)) for i, b in enumerate(B.BOX)]
        m = modeles[0][1]
        poses = {a: M.echantillonner(m, n, fn) for a, (n, fn, _) in B.ANIMS.items()}
        fiche = {"modeles": {b: {"taille_studs": mesurer(x)} for b, x in modeles}, "animations": {a: {"duree_s": round(n / IPS, 3), "boucle": c} for a, (n, _, c) in B.ANIMS.items()}}
    elif nom in COM.CATALOGUE:
        famille = "compagnons"
        fabrique, anims = COM.CATALOGUE[nom]
        m = fabrique()
        modeles = [(nom, m)]
        # oreilles et queue suivent la tête et le corps avec un temps de retard
        poses = {a: elan(m, COM.echantillonner(m, n, fn), lambda os: os.startswith(("Oreille", "Queue", "Eventail", "Sac")), b) for a, (n, fn, b) in anims.items()}
        extra = f"vole={str(nom in COM.G.VOLANTS).lower()},"
        fiche = {"modeles": {nom: {"taille_studs": mesurer(m), "bas_du_corps_studs": round(min(p[2] for p in m.blocs) * m.taille, 1)}},
                 "animations": {a: {"duree_s": round(n / IPS, 3), "boucle": b} for a, (n, _, b) in anims.items()}}
    elif nom in J.CATALOGUE:
        famille, extra = "joueur", ""
        fabrique, anims = J.CATALOGUE[nom]
        m = fabrique()
        modeles = [(nom, m)]
        poses = {a: J.echantillonner(m, n, fn) for a, (n, fn, _) in anims.items()}
        fiche = {"modeles": {nom: {"taille_studs": mesurer(m)}}, "animations": {a: {"duree_s": round(n / IPS, 3), "boucle": b} for a, (n, _, b) in anims.items()}}
    else:
        f = ARS.CATALOGUE[nom]
        famille = f["famille"]
        modeles = [(t, f["fabrique"](i)) for i, t in enumerate(f["modeles"])]
        m = modeles[0][1]
        poses = {a: M.echantillonner(m, n, fn) for a, (n, fn) in M.animations_de(nom, f, m).items()}
        fiche = json.loads((RACINE / "assets/arsenal/arsenal.json").read_text())[nom]
        extra = f'geste="{f["geste"]}",' if "geste" in f else ""
    rang = {os: i + 1 for i, os in enumerate(m.os)}
    os_lua = []
    for os, (parent, tete) in m.os.items():
        p = m.os[parent][1] if parent else (0, 0, 0)
        d = rbx([(a - b) * m.taille for a, b in zip(tete, p)])
        os_lua.append('{"%s",%d,%s}' % (os, rang[parent] if parent else 0, ",".join(f"{v:.3f}" for v in d)))
    boites, comptes = [], {}
    for t, x in modeles:
        s, comptes[t] = lua_boites(x, rang, famille == "insectes", 1100 if t.startswith("Tableau") else 900 if x.taille < .2 and famille == "tourelles" else 560 if famille == "compagnons" else 260)
        taille = fiche["modeles"][t]["taille_studs"]
        boites.append(f"\t\t{t}={{taille=Vector3.new({taille[0]},{taille[2]},{taille[1]}),{s[1:]},")
    lignes = ["-- Généré par jeu/outils/modeles.py : ne pas modifier à la main.", "return {",
              f'\tnom="{nom}",famille="{famille}",{extra}', "\tos={" + ",".join(os_lua) + "},", "\tmodeles={", *boites, "\t},", "\tanims={"]
    lignes += [f"\t\t{a}={lua_anim(m, rang, p, fiche['animations'][a])}," for a, p in poses.items()]
    lignes += ["\t},", "}", ""]
    d = SORTIE / famille
    d.mkdir(parents=True, exist_ok=True)
    (d / f"{nom}.luau").write_text("\n".join(lignes))
    # l'index : ce que le serveur doit savoir, sans charger les boîtes ni les poses
    infos = ",".join(f"{a}={{duree={x['duree_s']}" + (f",impacts={{{','.join(map(str, x['impacts_s']))}}}" if "impacts_s" in x else "")
                     + (f",vitesse={x['vitesse_studs_s']}" if "vitesse_studs_s" in x else "") + (f",bascule={x['bascule_s']}" if "bascule_s" in x else "") + "}"
                     for a, x in fiche["animations"].items())
    index = f'\t{nom}={{famille="{famille}",{extra}anims={{{infos}}},modeles={{'
    for i, (t, _) in enumerate(modeles):
        a = fiche["modeles"][t]["taille_studs"]
        index += f"{t}={{rang={i + 1},taille=Vector3.new({a[0]},{a[2]},{a[1]}),bas={fiche['modeles'][t].get('bas_du_corps_studs', 0)}}},"
    return nom, comptes, index + "}},"


if __name__ == "__main__":
    noms = sys.argv[1:] or [*INS.ESPECES, *ARS.CATALOGUE, *J.CATALOGUE, *COM.CATALOGUE, "Box", *("skins/" + a for a in SK.ARMES)]
    index = {}
    with Pool(4) as p:
        for nom, comptes, ligne in p.imap_unordered(exporter, noms):
            if ligne:
                index[nom] = ligne
            print(nom, comptes, flush=True)
    # les objets qu'on n'a pas refaits gardent leur ligne
    fichier = SORTIE / "Index.luau"
    for ligne in fichier.read_text().splitlines() if fichier.exists() else []:
        if ligne.startswith("\t"):
            index.setdefault(ligne.strip().split("=")[0], ligne)
    ordre = [n for n in [*INS.ESPECES, *ARS.CATALOGUE, *J.CATALOGUE, *COM.CATALOGUE, "Box"] if n in index]
    fichier.write_text("-- Généré par jeu/outils/modeles.py : ne pas modifier à la main.\nreturn {\n" + "\n".join(index[n] for n in ordre) + "\n}\n")
