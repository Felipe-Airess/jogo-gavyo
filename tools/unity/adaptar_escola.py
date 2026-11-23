"""Convert the chapter's exported map to an FBX with original texture data."""
from collections import defaultdict
import json
import math
import sys
from pathlib import Path
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import adaptar_deposito as deposito

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "work/unity-edson"
OUTPUT = ROOT / "unity-edson/Assets/Edson/Modelos/Escola"

def juntar_estaticos():
    grupos = defaultdict(list)
    for obj in bpy.context.scene.objects:
        if obj.type != 'MESH' or not obj.name.startswith("M_") or len(obj.material_slots) != 1:
            continue
        parent = obj.parent
        while parent and not (parent.name.startswith("PORTA_") or parent.name == "BOLSA"):
            parent = parent.parent
        if parent:
            continue
        center = obj.matrix_world @ (sum((Vector(c) for c in obj.bound_box), Vector()) / 8)
        region = (math.floor(center.x / 12), math.floor(center.y / 12), math.floor(center.z / 3.4))
        grupos[region, obj.material_slots[0].material].append(obj)
    for i, objetos in enumerate(grupos.values()):
        if len(objetos) < 2:
            continue
        bpy.ops.object.select_all(action='DESELECT')
        for obj in objetos:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objetos[0]
        bpy.ops.object.join()
        objetos[0].name = f"Setor_{i:03}"

def exportar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(WORK / "Escola.glb"))
    juntar_estaticos()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    (OUTPUT / "Texturas").mkdir(exist_ok=True)
    deposito.OUTPUT = OUTPUT
    deposito.write_materials()
    (OUTPUT / "Escola.json").write_text(json.dumps(json.loads((WORK / "Escola.json").read_text()), indent=2) + "\n")
    bpy.ops.export_scene.fbx(filepath=str(OUTPUT / "Escola.fbx"), object_types={'EMPTY','MESH'},
                             bake_anim=False, path_mode='STRIP')
    print("Escala: ", [(obj.name, tuple(obj.matrix_world.translation)) for obj in bpy.context.scene.objects
                       if obj.name in {"INICIO","CUSCUZ","ESCADA_TERREO","ESCADA_SUPERIOR"}])

if __name__=="__main__":
    exportar()
