"""Fotos da escada inteira bem iluminada (luz de serviço), vários ângulos. Só lê o .blend."""
import bpy, math, sys
from mathutils import Vector
out = sys.argv[sys.argv.index("--") + 1]
c = bpy.context.scene
for o in list(bpy.data.objects):
    if o.type in ("LIGHT", "CAMERA"): bpy.data.objects.remove(o)
pts = [o.matrix_world @ Vector(v) for o in bpy.data.objects if o.type == "MESH" for v in o.bound_box]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
ctr = (lo + hi) / 2
c.render.engine = "CYCLES"; c.cycles.device = "CPU"; c.cycles.samples = 40; c.cycles.use_denoising = True
c.render.threads_mode = "FIXED"; c.render.threads = 2
w = bpy.data.worlds.new("w"); c.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 1.2
for i, z in enumerate((1.0, 2.6, 4.2, 5.6)):
    for y in (lo.y + .8, ctr.y, hi.y - .8):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l%d" % i, "POINT"))
        l.data.energy = 140; l.data.shadow_soft_size = .6; l.location = (ctr.x, y, z)
        c.collection.objects.link(l)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); c.collection.objects.link(cam); c.camera = cam
telhado = [o for o in bpy.data.objects if o.type == "MESH" and any(k in o.name for k in ("Telh", "Ripa"))]
def foto(nome, de, para, lente=16, w=1000, h=1000, sem_telhado=False):
    for o in telhado: o.hide_render = sem_telhado
    cam.location = Vector(de); cam.rotation_euler = (Vector(para) - Vector(de)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lente; c.render.resolution_x, c.render.resolution_y = w, h
    c.render.filepath = out + "/acesa-" + nome + ".png"; bpy.ops.render.render(write_still=True)
d = max(hi.x - lo.x, hi.y - lo.y)
foto("01-de-cima", (ctr.x, ctr.y, hi.z + 9), (ctr.x, ctr.y + .01, 0), lente=30, sem_telhado=True)
foto("02-diagonal-nordeste", (hi.x + 4, hi.y + 3, hi.z + 3), (ctr.x, ctr.y, 1.6), lente=22, sem_telhado=True)
foto("03-diagonal-sudoeste", (lo.x - 4, lo.y - 3, hi.z + 3), (ctr.x, ctr.y, 1.6), lente=22, sem_telhado=True)
foto("04-entrada", (lo.x + .75, hi.y + 1.2, 1.6), (lo.x + .75, lo.y, 1.4))
foto("05-patamar-olhando-cima", (hi.x - .75, lo.y + .5, 3.0), (hi.x - .75, hi.y, 4.4))
foto("06-topo-olhando-baixo", (hi.x - .75, hi.y - .3, 5.0), (hi.x - .75, lo.y, 1.7))
foto("07-teto-telhado", (ctr.x, ctr.y, 3.6), (ctr.x, ctr.y + .3, hi.z), lente=14)
print("FOTOS_OK")
