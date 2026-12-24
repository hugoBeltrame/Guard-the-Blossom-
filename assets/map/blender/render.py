"""Rendus.   python render.py scene.blend camera image largeur hauteur echantillons sortie(.png ou prefixe) [fin pas]"""
import sys
import bpy

blend, cam, frame, w, h, spp, out, *rest = sys.argv[1:]
bpy.ops.wm.open_mainfile(filepath=blend)
s = bpy.context.scene
s.camera = bpy.data.objects[cam]
s.render.resolution_x, s.render.resolution_y = int(w), int(h)
s.render.resolution_percentage = 100
s.cycles.samples = int(spp)
s.render.use_persistent_data = bool(rest)
if rest:
    s.render.image_settings.file_format = "JPEG"
    s.render.image_settings.quality = 95
frames = range(int(frame), int(rest[0]) + 1, int(rest[1])) if rest else [int(frame)]
for f in frames:
    s.frame_set(f)
    s.render.filepath = f"{out}{f:04d}.jpg" if rest else out
    bpy.ops.render.render(write_still=True)
