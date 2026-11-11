"""Renderiza uma vista de revisão por processo, sem abrir a interface."""
import bpy,sys,argparse
from pathlib import Path
ap=argparse.ArgumentParser();ap.add_argument('--out',required=True);ap.add_argument('--view',required=True);a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
scene=bpy.context.scene;scene.camera=bpy.data.objects[a.view]
if a.view=='06_superior':
 for obj in list(bpy.data.collections['01_ARQUITETURA'].all_objects):
  if obj.type=='MESH' and (obj.name.startswith(('Teto_','Viga_','Nervura_')) or 'VigaBorda' in obj.name or 'Luminaria_' in obj.name): obj.hide_render=True
scene.render.filepath=str(Path(a.out).resolve()/(a.view+'.png'));bpy.ops.render.render(write_still=True)
