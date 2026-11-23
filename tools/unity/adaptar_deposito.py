"""Prepare the existing sports storage room as a Unity FBX and render lighting studies."""
from collections import defaultdict

import bpy
import json
import math
import sys
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "godot-3d/capitulo1/assets/modelos/deposito"
OUTPUT = ROOT / "unity-edson/Assets/Edson/Modelos/Deposito"
REVIEW = ROOT / "work/unity-edson"


def anchor(name, location):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    return obj


def material(name, color, roughness=.85):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Roughness'].default_value = roughness
    return mat


def box(name, position, size, surface=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=position)
    obj = bpy.context.object
    obj.name = name
    obj.data.transform(Matrix.Diagonal((*size, 1)))
    if surface:
        obj.data.materials.append(surface)
    return obj


def load_model(name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE / f"deposito_{name}.glb"))
    return set(bpy.data.objects) - before


def combine_by_material(hinge):
    groups = defaultdict(list)
    for obj in bpy.context.scene.objects:
        if obj.type != 'MESH' or len(obj.material_slots) != 1:
            continue
        if obj.name.startswith(("COL_", "GAV_", "Tubo_fluorescente")):
            continue
        parents = []
        parent = obj.parent
        while parent is not None:
            parents.append(parent)
            parent = parent.parent
        if any(parent.name in {"GAV_Chave", "GAV_Interruptor"} for parent in parents):
            continue
        groups[hinge in parents, obj.material_slots[0].material].append(obj)
    for index, objects in enumerate(groups.values()):
        if len(objects) == 1:
            continue
        bpy.ops.object.select_all(action='DESELECT')
        for obj in objects:
            obj.select_set(True)
        main = objects[0]
        bpy.context.view_layer.objects.active = main
        bpy.ops.object.join()
        main.name = f"Geometria_{index:03}"


def write_materials():
    definitions = []
    used = {slot.material for obj in bpy.context.scene.objects if obj.type == 'MESH'
            for slot in obj.material_slots if slot.material}
    texture_names = {}
    for i, mat in enumerate(sorted(used, key=lambda m: m.name)):
        mat.name = f"Superficie_{i:03}"
        nodes = mat.node_tree.nodes if mat.node_tree else ()
        shader = next((node for node in nodes if node.type == 'BSDF_PRINCIPLED'), None)
        emission = next((node for node in nodes if node.type == 'EMISSION'), None)
        base = shader.inputs['Base Color'] if shader else emission.inputs['Color'] if emission else None
        texture = ""
        if base and base.is_linked and base.links[0].from_node.type == 'TEX_IMAGE':
            image = base.links[0].from_node.image
            if image not in texture_names:
                extension = ".jpg" if image.file_format == 'JPEG' else ".png"
                texture_names[image] = f"Texturas/Textura_{len(texture_names):03}{extension}"
                path = OUTPUT / texture_names[image]
                if image.packed_file:
                    path.write_bytes(image.packed_file.data)
                else:
                    image.save_render(str(path))
            texture = texture_names[image]
        color = tuple(base.default_value) if base and not texture else (1,1,1,1)
        alpha = (shader.inputs["Alpha"].default_value if shader else 1) if mat.blend_method != 'OPAQUE' else 1
        color = (*color[:3], alpha)
        definitions.append({
            "name": mat.name, "texture": texture, "rgba": color,
            "metallic": shader.inputs['Metallic'].default_value if shader else 0,
            "roughness": shader.inputs['Roughness'].default_value if shader else .85,
        })
    objects = [
        {"name": obj.name, "materials": [slot.material.name for slot in obj.material_slots]}
        for obj in sorted(bpy.context.scene.objects, key=lambda o: o.name)
        if obj.type == 'MESH' and not obj.name.startswith(('COL_', 'RAMPA_'))
    ]
    (OUTPUT / "Superficies.json").write_text(json.dumps(
        {"surfaces": definitions, "objects": objects}, indent=2) + "\n")


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    load_model("arquitetura")
    load_model("mobiliario")
    leaves = load_model("porta")
    hinge = anchor("GAV_Porta", (-2.385,-.73,0))
    hinge.rotation_euler.z = math.pi / 2
    for obj in leaves:
        if obj.parent not in leaves:
            obj.parent = hinge

    trim = material("Pintura verde corredor", (.075,.13,.095))
    plaster = material("Reboco corredor", (.51,.48,.40))
    floor = material("Piso corredor", (.14,.15,.154), .69)
    ceiling = material("Cobertura corredor", (.23,.23,.21))
    steel = material("Esquadria azul", (.054,.077,.088), .57)
    for name, pos, dim, mat in (
        ("Corredor piso",(-3.72,.35,-.08),(2.64,8.1,.16),floor),
        ("Corredor teto",(-3.72,.35,3.28),(2.64,8.1,.14),ceiling),
        ("Parede piso norte",(-4.98,2.90,.60),(.14,3.0,1.20),trim),
        ("Parede piso sul",(-4.98,-2.20,.60),(.14,3.0,1.20),trim),
        ("Peitoril",(-4.98,.35,.58),(.14,2.1,1.16),trim),
        ("Verga",(-4.98,.35,2.87),(.14,2.1,.76),plaster),
        ("Corredor parede norte",(-4.98,2.90,2.22),(.14,3.0,2.04),plaster),
        ("Corredor parede sul",(-4.98,-2.20,2.22),(.14,3.0,2.04),plaster),
        ("Corredor limite sul",(-3.72,-3.66,1.61),(2.64,.12,3.22),plaster),
        ("Corredor limite norte",(-3.72,4.36,1.61),(2.64,.12,3.22),plaster),
        ("Prolongamento norte",(-2.42,3.39,1.61),(.12,2,3.22),plaster),
        ("Prolongamento sul",(-2.42,-3.0,1.61),(.12,1.25,3.22),plaster),
    ):
        box(name,pos,dim,mat)
        box("COL_" + name,pos,dim)

    for index, y in enumerate((-.68,-.34,0,.35,.70,1.04,1.38)):
        box(f"Caixilho {index+1}",(-4.93,y,1.83),(.055,.022,1.38),steel)
    for index, z in enumerate((1.17,1.85,2.49)):
        box(f"Travessa caixilho {index+1}",(-4.93,.35,z),(.065,2.12,.028),steel)
    box("Peitoril acabamento",(-4.95,.35,1.16),(.27,2.18,.05),floor)

    # Physics dimensions come from the storage-room GLBs and the Godot chapter.
    for name, pos, dim in (
        ("piso",(0,0,-.075),(4.8,4.8,.15)),
        ("norte",(0,2.39,1.62),(4.8,.12,3.24)),
        ("sul",(0,-2.39,1.62),(4.8,.12,3.24)),
        ("leste",(2.39,0,1.62),(.12,4.8,3.24)),
        ("oeste norte",(-2.39,1.59,1.62),(.12,1.62,3.24)),
        ("oeste sul",(-2.39,-1.59,1.62),(.12,1.62,3.24)),
        ("estante",(-.65,2.025,.97),(2.2,.53,1.94)),
        ("armario",(2.025,-.95,.97),(.53,1.56,1.94)),
        ("banco",(-1.45,-2.14,.245),(1.45,.44,.49)),
        ("janela",(-4.98,.35,1.84),(.14,2.1,1.4)),
    ):
        box("COL_" + name,pos,dim)

    door_collider = box("COL_Folha", (.73,0,1.15),(1.46,.08,2.30))
    door_collider.parent = hinge
    plate = box("GAV_Interruptor",(-2.353,.99,1.24),(.027,.087,.125),material("Baquelite",(.48,.43,.33)))
    toggle = box("Tecla do interruptor",(.021,0,0),(.033,.033,.045),material("Tecla",(.32,.29,.24)))
    toggle.parent = plate
    toggle.rotation_euler.y = math.radians(-15)
    switch = box("COL_Interruptor",(-2.27,.99,1.24),(.14,.22,.26))
    switch.parent = bpy.data.objects["GAV_Interruptor"]
    switch.location -= switch.parent.location
    key_origin = anchor("GAV_Chave",(-.58,-2.05,.007))
    key_material = material("Latão",(.48,.29,.08),.3)
    bpy.ops.mesh.primitive_torus_add(major_radius=.013, minor_radius=.0026,
                                     major_segments=16, minor_segments=6)
    ring = bpy.context.object
    ring.name = "Argola da chave"
    ring.parent = key_origin
    ring.data.materials.append(key_material)
    for label, position, size in (
        ("Haste", (.029,0,0),(.035,.010,.004)),
        ("Dente curto",(.035,-.006,0),(.007,.006,.004)),
        ("Dente longo",(.045,-.007,0),(.007,.009,.004)),
    ):
        box(label,position,size,key_material).parent = key_origin
    key_origin.rotation_euler.z = math.radians(-23)
    key = box("COL_Chave",(-.58,-2.05,.075),(.17,.17,.15))
    key.parent = bpy.data.objects["GAV_Chave"]
    key.location -= key.parent.location

    for name, pos in (
        ("GAV_Inicio",(.2,-1.42,.02)), ("GAV_Olhar",(-2.38,.1,1.45)),
        ("GAV_LuzSala",(0,.50,2.98)), ("GAV_LuzCorredor",(-3.72,2.4,2.91)),
        ("GAV_Janela",(-5.35,.35,1.98)), ("GAV_PortaAbre",(-3.55,-.73,0)),
    ):
        anchor(name,pos)

    OUTPUT.mkdir(exist_ok=True, parents=True)
    (OUTPUT / "Texturas").mkdir(exist_ok=True)
    combine_by_material(hinge)
    write_materials()
    bpy.ops.export_scene.fbx(filepath=str(OUTPUT / "Deposito.fbx"),
                             object_types={'EMPTY','MESH'}, bake_anim=False, path_mode='STRIP')


def area(name, pos, target, energy, color, size):
    data = bpy.data.lights.new(name,'AREA')
    data.energy, data.color, data.size = energy, color, size
    obj = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    obj.location = pos
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
    return obj


def review():
    scene = bpy.context.scene
    for obj in scene.objects:
        if obj.name.startswith('COL_'):
            obj.hide_render = True
    scene.world = bpy.data.worlds.new("Céu azul")
    scene.world.use_nodes = True
    sky = scene.world.node_tree.nodes['Background']
    sky.inputs['Color'].default_value = (.092,.15,.30,1)
    sky.inputs['Strength'].default_value = .24
    area("Azul da janela",(-5.9,.3,2.25),(-2.2,-.1,1),65,(.42,.60,1),1.8)
    area("Corredor",(-3.72,2.4,2.91),(-3.8,.9,0),48,(.93,.79,.57),.76)
    area("Reflexo frio residual", (-1.6,-1.1,2.8), (-2.3,.65,1.15), 6.5, (.52,.65,.89), 1.25)
    warm = area("Fluorescente", (0,.50,2.98),(0,.5,0),90,(1,.86,.64),1.1)
    portal = bpy.data.objects["GAV_Porta"]
    cam = bpy.data.objects.new("Câmera do Miguel", bpy.data.cameras.new("Câmera do Miguel"))
    bpy.context.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 22
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 13
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 800
    scene.render.resolution_y = 450
    scene.render.resolution_percentage = 100
    for label, pos, target, power, swing in (
        ('01_luz_apagada',(.2,-1.42,1.62),(-2.38,.1,1.45),0,90),
        ('02_luz_acesa',(1.3,-1.46,1.62),(-.85,.68,1.40),90,90),
        ('03_saida_azul',(-.50,.21,1.62),(-4.95,.5,1.42),58,180),
    ):
        warm.data.energy = power
        portal.rotation_euler.z = math.radians(swing)
        cam.location = pos
        cam.rotation_euler = (Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath = str(REVIEW / f"Deposito_{label}.png")
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    REVIEW.mkdir(exist_ok=True, parents=True)
    build()
    if '--revisar' in sys.argv:
        review()
