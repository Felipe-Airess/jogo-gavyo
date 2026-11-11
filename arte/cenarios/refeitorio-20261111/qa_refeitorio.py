import bpy,sys,json
from mathutils import Vector
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];out=Path(args[0]).resolve();skills=Path(args[1]).resolve();sys.path.insert(0,str(skills))
import qa_check,types
# O helper da skill foi escrito com uma propriedade inexistente no 4.5.
# Guarda de compatibilidade, sem mudar os testes geométricos.
review_shots=types.ModuleType('review_shots_45');review_shots.__file__=str(skills/'review_shots.py')
code=(skills/'review_shots.py').read_text(encoding='utf-8').replace('r.image_settings.media_type = "IMAGE"','if hasattr(r.image_settings, "media_type"): r.image_settings.media_type = "IMAGE"')
exec(compile(code,review_shots.__file__,'exec'),review_shots.__dict__)
results={}
for name in [n for n in bpy.data.collections.keys() if n.startswith('KIT_')]:
 obs=[o for o in bpy.data.collections[name].objects if o.type=='MESH']
 for o in obs:o.hide_set(False)
 result=qa_check.run(objects=[o.name for o in obs],profile='game',eps=.0005,tol=.005)
 results[name]=result
 print('QA',name,'pass=',result['pass'],'errors=',result['errors'])
(out/'qa-asset-completo.json').write_text(json.dumps(results,indent=2,ensure_ascii=False),encoding='utf-8')
# Conjunto de peças unitárias afastado em uma prancha de topologia; cada
# peça continua inspecionada separadamente pelo checker acima.
selected=['KIT_Coluna','KIT_Cadeira','KIT_MesaCadeiras','KIT_Carrinho','KIT_PassaPrato','KIT_VigaBeiral','KIT_Luminaria','KIT_Sofa']
names=[]
for i,name in enumerate(selected):
 offset=Vector(((i%4)*5,(i//4)*5,0))
 for o in bpy.data.collections[name].objects:
  if o.type=='MESH':o.location+=offset;names.append(o.name)
for mode in ['random','wire']:
 review_shots.run(objects=names,out=str(out/('qa-'+mode+'.png')),views=['front','top','three_quarter'],mode=mode,res=480)
print('QA_COMPLETE',sum(not r['pass'] for r in results.values()))
