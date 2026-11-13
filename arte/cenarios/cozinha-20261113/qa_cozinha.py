import bpy,sys,json
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];sys.path.insert(0,str(Path(args[0]).resolve()))
import qa_check
tot=[]
for g in [o for o in bpy.data.collections['01_MOVEIS'].objects if o.type=='EMPTY']:
    obs=[c.name for c in g.children if c.type=='MESH']
    r=qa_check.run(objects=obs,profile='game',eps=.0005,tol=.005)
    print('QA',g.name,len(obs),'pass=',r['pass'],json.dumps(r['errors'],ensure_ascii=False)[:900]); tot.append({g.name:r})
obs=[o.name for o in bpy.data.collections['02_PORTA_CAMARA'].objects if o.type=='MESH']
r=qa_check.run(objects=obs,profile='game',eps=.0005,tol=.005);print('QA PortaCamara',len(obs),'pass=',r['pass'],json.dumps(r['errors'],ensure_ascii=False)[:900]);tot.append({'PortaCamara':r})
Path(args[1]).write_text(json.dumps(tot,indent=1,ensure_ascii=False),encoding='utf-8')
