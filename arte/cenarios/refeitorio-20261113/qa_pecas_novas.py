import bpy,sys,json
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];skills=Path(args[0]).resolve();sys.path.insert(0,str(skills))
import qa_check
pref=('Teto_','Nervura_','Eletroduto_','Ventilador_','Palco_lateral','Palco_borda_lateral')
obs=[o.name for o in bpy.data.collections['01_ARQUITETURA'].all_objects if o.type=='MESH' and o.name.startswith(pref)]
for n in obs: bpy.data.objects[n].hide_set(False)
r=qa_check.run(objects=obs,profile='game',eps=.0005,tol=.005)
print('QA_NOVO objetos=',len(obs),'pass=',r['pass'],'errors=',json.dumps(r['errors'],ensure_ascii=False)[:1500])
print('QA_WARN',json.dumps(r.get('warnings',[]),ensure_ascii=False)[:1500])
Path(args[1]).write_text(json.dumps(r,indent=1,ensure_ascii=False),encoding='utf-8')
