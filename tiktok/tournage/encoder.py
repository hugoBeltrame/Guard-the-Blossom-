# blender -b --factory-startup -P encoder.py -- <dossier des images> <dossier des vidéos> [numéros de scènes]
# Transforme chaque dossier d'images en vidéo H.264 60 images/s avec l'encodeur de Blender.
import sys
from pathlib import Path
import bpy

args = sys.argv[sys.argv.index("--") + 1:]
source, sortie, choix = Path(args[0]), Path(args[1]), args[2:]
sortie.mkdir(parents=True, exist_ok=True)
for d in sorted(p for p in source.iterdir() if p.is_dir()):
    if choix and d.name not in choix:
        continue
    images = sorted(d.glob("*.jpg"))
    if not images:
        continue
    s = bpy.context.scene
    if s.sequence_editor:
        s.sequence_editor_clear()
    ed = s.sequence_editor_create()
    bandes = ed.strips if hasattr(ed, "strips") else ed.sequences
    # une image manquante est remplacée par la précédente, pour garder le rythme
    par_numero = {int(p.stem): p.name for p in images}
    dernier = max(par_numero)
    noms, nom = [], images[0].name
    for n in range(1, dernier + 1):
        nom = par_numero.get(n, nom)
        noms.append(nom)
    b = bandes.new_image("prise", str(d / noms[0]), channel=1, frame_start=1)
    for nom in noms[1:]:
        b.elements.append(nom)
    b.frame_final_duration = len(noms)
    e = b.elements[0]
    i = bpy.data.images.load(str(images[0]))
    l, h = i.size
    s.view_settings.view_transform = "Standard"
    s.sequencer_colorspace_settings.name = "sRGB"
    r = s.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = l, h, 100
    r.fps, r.fps_base = 60, 1
    s.frame_start, s.frame_end = 1, len(noms)
    if hasattr(r.image_settings, "media_type"):
        r.image_settings.media_type = "VIDEO"
    r.image_settings.file_format = "FFMPEG"
    f = r.ffmpeg
    f.format, f.codec, f.audio_codec = "MPEG4", "H264", "NONE"
    f.constant_rate_factor, f.ffmpeg_preset, f.gopsize = "HIGH", "REALTIME", 30
    r.filepath = str(sortie / f"{d.name}.mp4")
    r.use_file_extension = False
    bpy.ops.render.render(animation=True)
    print("ENCODE", d.name, len(noms), "images", l, h, flush=True)
