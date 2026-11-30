extends SceneTree
## Round de texturas (30/11, docs/superpowers/plans/2026-11-30-fase-c-texturas.md):
## cada superfície com a textura certa da foto. Lê o material do piso pela malha desenhada.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok: passed+=1; print("PASS ",message)
 else: failed+=1; push_error("FAIL "+message)

## Material (resource_name) do piso desenhado no centro de cada célula pedida (térreo).
func materiais_do_piso(s,celulas: Array,altura:=0.0) -> Dictionary:
 var alvo:={}
 for v in celulas:
  # Fora da diagonal da célula (no centro exato o ponto fica na aresta dos dois triângulos).
  var p: Vector3=s.cel(v.x,v.y,0.0); alvo[v]=Vector2(p.x+.23,p.z-.11)
 var achado:={}
 for mi in s.visual_mesclado.get_children():
  if not mi is MeshInstance3D or mi.mesh==null: continue
  for k in mi.mesh.get_surface_count():
   var m=mi.mesh.surface_get_material(k)
   var tri: Array=triangulos(mi.mesh.surface_get_arrays(k))
   var vs: PackedVector3Array=tri[0]; var ns: PackedVector3Array=tri[1]
   for t in range(0,vs.size(),3):
    if ns[t].y<.9 or absf(vs[t].y-altura)>.02: continue   # (a camada "teto" do kit fica 3 cm abaixo)
    var a:=Vector2(vs[t].x,vs[t].z); var b:=Vector2(vs[t+1].x,vs[t+1].z); var c:=Vector2(vs[t+2].x,vs[t+2].z)
    for v in alvo:
     if achado.has(v): continue
     if Geometry2D.point_is_inside_triangle(alvo[v],a,b,c): achado[v]=String(m.resource_name) if m else "-"
 return achado

## Vértices e normais por triângulo (expande o índice quando a malha é indexada).
func triangulos(arr: Array) -> Array:
 var vs: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 var idx=arr[Mesh.ARRAY_INDEX]
 if idx==null or (idx as PackedInt32Array).is_empty(): return [vs,ns]
 var v2:=PackedVector3Array(); var n2:=PackedVector3Array()
 for i in idx: v2.append(vs[i]); n2.append(ns[i])
 return [v2,n2]

## Material do teto visto de baixo: a face virada para baixo mais baixa acima de 2,2 m do piso.
func materiais_do_teto(s,celulas: Array,andar: int) -> Dictionary:
 var y0: float=andar*s.LEVEL
 var alvo:={}
 for v in celulas:
  var p: Vector3=s.cel(v.x,v.y,0.0); alvo[v]=Vector2(p.x+.23,p.z-.11)
 var melhor:={}   # v -> [y, material]
 for mi in s.visual_mesclado.get_children():
  if not mi is MeshInstance3D or mi.mesh==null: continue
  for k in mi.mesh.get_surface_count():
   var m=mi.mesh.surface_get_material(k)
   var tri: Array=triangulos(mi.mesh.surface_get_arrays(k))
   var vs: PackedVector3Array=tri[0]; var ns: PackedVector3Array=tri[1]
   for t in range(0,vs.size(),3):
    if ns[t].y>-.7: continue
    var y: float=(vs[t].y+vs[t+1].y+vs[t+2].y)/3.0
    if y<y0+2.2 or y>y0+s.LEVEL*2.0: continue
    var a:=Vector2(vs[t].x,vs[t].z); var b:=Vector2(vs[t+1].x,vs[t+1].z); var c:=Vector2(vs[t+2].x,vs[t+2].z)
    for v in alvo:
     if Geometry2D.point_is_inside_triangle(alvo[v],a,b,c) and (not melhor.has(v) or y<melhor[v][0]):
      melhor[v]=[y,String(m.resource_name) if m else "-"]
 var r:={}
 for v in melhor: r[v]=melhor[v][1]
 return r

func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 var s=game.school; var g=s.andares[0]
 # Amostras: pátio aberto, corredor aberto da 2 Contabilidade, e uma calçada coberta (";") fora da área nova.
 var calcada:=Vector2i(-1,-1)
 for r in g.altura:
  for c in g.largura:
   # (30/11: no mapa ainda não há calçada de varanda; ";" fora da área nova = passagem do portão 1.)
   if calcada.x<0 and g.ch(c,r)==";" and s.ambiente_celula[0].get(Vector2i(c,r),"")=="Passagem para o portão 1":
    calcada=Vector2i(c,r)
 var amostras:=[Vector2i(63,25),Vector2i(41,30),calcada]
 var mats:=materiais_do_piso(s,amostras)
 print("PISOS ",mats," calcada=",calcada," amb=",s.ambiente_celula[0].get(calcada,""))
 check(mats.get(Vector2i(63,25),"")=="foto_concreto_aspero","pátio aberto: concreto áspero (%s)"%mats.get(Vector2i(63,25),"?"))
 check(mats.get(Vector2i(41,30),"")=="foto_concreto_aspero","corredor aberto: concreto áspero (%s)"%mats.get(Vector2i(41,30),"?"))
 check(mats.get(calcada,"")=="foto_concreto_liso","calçada coberta %s: concreto liso (%s)"%[calcada,mats.get(calcada,"?")])
 # C3 (Felipe, 30/11): salas em granilite, menos 2 Contabilidade e 2 Enfermagem (azulejo).
 var salas:={Vector2i(62,45):"foto_granilite",Vector2i(57,36):"foto_granilite",Vector2i(53,53):"foto_granilite",
  Vector2i(5,5):"foto_granilite",Vector2i(30,15):"foto_piso_foto",Vector2i(30,25):"foto_piso_foto"}
 var ms:=materiais_do_piso(s,salas.keys())
 for v in salas:
  check(ms.get(v,"")==salas[v],"piso de %s: %s (%s)"%[s.ambiente_celula[0].get(v,"?"),salas[v],ms.get(v,"?")])
 # Felipe (30/11): banheiros e cozinha são azulejo.
 var azul:={Vector2i(30,45):"foto_piso_foto",Vector2i(82,41):"foto_piso_foto",Vector2i(82,36):"foto_piso_foto"}
 var mz:=materiais_do_piso(s,azul.keys())
 for v in azul:
  check(mz.get(v,"")==azul[v],"piso de %s: azulejo (%s)"%[s.ambiente_celula[0].get(v,"?"),mz.get(v,"?")])
 # Andar de cima (Felipe, 30/11): salas em granilite, corredor em azulejo.
 var cima:={Vector2i(6,8):"foto_granilite",Vector2i(14,8):"foto_granilite",Vector2i(10,12):"foto_piso_foto"}
 var mc:=materiais_do_piso(s,cima.keys(),s.LEVEL)
 for v in cima:
  check(mc.get(v,"")==cima[v],"andar de cima %s %s: %s (%s)"%[v,s.ambiente_celula[1].get(v,"?"),cima[v],mc.get(v,"?")])
 # C4 paredes (Felipe, 30/11): sem rodapé e sem as texturas de 32 px do código; parede branca da foto.
 var usados:={}
 for mi in s.visual_mesclado.get_children():
  if not mi is MeshInstance3D or mi.mesh==null: continue
  for k in mi.mesh.get_surface_count():
   var m=mi.mesh.surface_get_material(k)
   if m: usados[String(m.resource_name)]=true
 var velhos:=["revestimento_reboco","revestimento_verde","revestimento_verde_escuro","revestimento_fachada","revestimento_rodape"]
 var sobraram:=velhos.filter(func(n): return usados.has(n))
 check(sobraram.is_empty(),"paredes sem textura de 32 px nem rodapé %s"%str(sobraram))
 check(usados.has("foto_reboco_branco") and usados.has("foto_verde_patio") and usados.has("foto_azulejo"),"paredes usam azulejo, verde e branco das fotos")
 # C5 tetos (Felipe, 30/11): forro de PVC nas 4 salas do lado do pátio de química, forro branco
 # nas outras salas, telhado à vista nos corredores cobertos.
 var tetos:=[[0,Vector2i(5,5),"foto_forro_pvc"],[0,Vector2i(13,5),"foto_forro_pvc"],[1,Vector2i(6,8),"foto_forro_pvc"],
  [1,Vector2i(14,8),"foto_forro_pvc"],[0,Vector2i(62,45),"foto_forro_branco"],[0,Vector2i(57,36),"foto_forro_branco"],
  [1,Vector2i(10,12),"foto_telha"],[0,Vector2i(77,38),"foto_telha"]]
 for t in tetos:
  var mt:=materiais_do_teto(s,[t[1]],t[0])
  check(mt.get(t[1],"")==t[2],"teto de %s (andar %d): %s (%s)"%[s.ambiente_celula[t[0]].get(t[1],"?"),t[0],t[2],mt.get(t[1],"?")])
 # C6 quadra e entrada (fotos quadra-2/3, entrada-7/8): quadra pintada; mato à esquerda da
 # passarela verde, areia dos carros à direita.
 var fora:={Vector2i(17,37):"foto_quadra",Vector2i(60,70):"foto_mato",Vector2i(78,70):"foto_passarela_verde",Vector2i(90,70):"foto_areia"}
 var mf:=materiais_do_piso(s,fora.keys())
 for v in fora:
  check(mf.get(v,"")==fora[v],"chão de %s %s: %s (%s)"%[s.ambiente_celula[0].get(v,"?"),v,fora[v],mf.get(v,"?")])
 # Muro em volta da escola (foto quadra-2): verde liso, sem azulejo. Face de fora com azulejo
 # só se atrás da parede houver prédio (célula não vazia).
 var azulejo_no_muro:=0
 for mi in s.visual_mesclado.get_children():
  if not mi is MeshInstance3D or mi.mesh==null or mi.layers!=s.CAMADA_EXTERNA: continue
  var mm=mi.mesh.surface_get_material(0)
  if mm==null or mm.resource_name!="foto_azulejo": continue
  var tri: Array=triangulos(mi.mesh.surface_get_arrays(0))
  var vs: PackedVector3Array=tri[0]; var ns: PackedVector3Array=tri[1]
  for t in range(0,vs.size(),3):
   if absf(ns[t].y)>.5: continue
   var atras: Vector3=(vs[t]+vs[t+1]+vs[t+2])/3.0-ns[t]*1.2
   var cel: Vector2i=s.celula_de(atras)
   if s.andares[0].e_vazio(cel.x,cel.y): azulejo_no_muro+=1
 check(azulejo_no_muro==0,"muro de fora sem azulejo (%d triângulos)"%azulejo_no_muro)
 # C7 portas (fotos): verde-escuras, lisas, com batente — folha e batente com a textura da foto.
 var folhas_erradas:=0; var folhas:=0
 for d in s.doors:
  for m in d.body.get_children():
   if m is MeshInstance3D and m.mesh is BoxMesh:
    folhas+=1
    if m.material_override==null or m.material_override.resource_name!="foto_porta_verde": folhas_erradas+=1
 check(folhas>0 and folhas_erradas==0,"folhas das portas com a textura verde da foto (%d de %d erradas)"%[folhas_erradas,folhas])
 check(not usados.has("blockout_porta"),"batentes sem o material antigo do kit")
 # Refeitório (foto refeitorio-colunas, 30/11): mesmas texturas das fotos, sem filtro pixelado.
 var ref_node=s.find_child("RefeitorioModelado",true,false)
 if ref_node!=null:
  var ref_mats:={}; var pixelados:=0
  for mi in ref_node.get_children():
   if not mi is MeshInstance3D: continue
   var rm=mi.mesh.surface_get_material(0)
   ref_mats[String(rm.resource_name)]=true
   if rm is BaseMaterial3D and rm.texture_filter in [BaseMaterial3D.TEXTURE_FILTER_NEAREST,BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS]: pixelados+=1
  check(ref_mats.has("foto_azulejo") and ref_mats.has("foto_verde_patio") and ref_mats.has("foto_concreto_liso"),"refeitório com azulejo, verde e piso liso das fotos %s"%str(ref_mats.keys()))
  check(pixelados==0,"refeitório sem filtro pixelado (%d lotes)"%pixelados)
 # Colunas (Felipe, 30/11): a da ponta do corredor aberto (41,16) saiu; as outras com azulejo + verde.
 check(s.andares[0].ch(41,16)!="C" and s.andares[0].ch(40,21)=="C" and s.andares[0].ch(41,21)!="C","coluna (41,16) saiu; pilares na beirada da calçada (40,21)")
 # Calçada coberta do corredor aberto (Felipe, 30/11): 2 m junto às salas, piso liso e telha à vista;
 # o resto do corredor segue a céu aberto.
 var cal:=materiais_do_piso(s,[Vector2i(38,20),Vector2i(39,28),Vector2i(43,20)])
 # (30/11: a calçada agora é de azulejo a 15 cm — conferida mais abaixo.)
 check(cal.get(Vector2i(43,20),"")=="foto_concreto_aspero","meio do corredor segue a céu aberto (%s)"%cal.get(Vector2i(43,20),"?"))
 # Beirada reta (Felipe, 30/11): o telhado cobre a faixa dos pilares (coluna 40) em TODAS as linhas,
 # e para ali (coluna 41 aberta); o piso da faixa é o concreto do corredor.
 var torta: Array=[]
 for r in range(15,40):
  if s.ceu_aberto(s.cel(40,r,.5)) or not s.ceu_aberto(s.cel(41,r,.5)): torta.append(r)
 check(torta.is_empty(),"beirada do telhado da calçada reta na coluna 40 (linhas tortas: %s)"%str(torta))
 var faixa:=materiais_do_piso(s,[Vector2i(40,20)])
 check(faixa.get(Vector2i(40,20),"")=="foto_concreto_aspero","faixa dos pilares com o concreto do corredor (%s)"%faixa.get(Vector2i(40,20),"?"))
 var tc:=materiais_do_teto(s,[Vector2i(38,20),Vector2i(40,20)],0)
 check(tc.get(Vector2i(38,20),"")=="foto_telha" and tc.get(Vector2i(40,20),"")=="foto_telha","calçada e faixa dos pilares com telha à vista (%s)"%str(tc))
 check(not usados.has("blockout_coluna"),"colunas sem o material antigo do kit")
 # Calçada (Felipe, 30/11): relevo de 15 cm, piso de azulejo; rampinha invisível na beirada para
 # Miguel e cultistas subirem (o jogo não tem lógica de degrau).
 var alto:=materiais_do_piso(s,[Vector2i(38,20),Vector2i(39,35)],.15)
 check(alto.get(Vector2i(38,20),"")=="foto_piso_foto" and alto.get(Vector2i(39,35),"")=="foto_piso_foto","calçada a 15 cm com azulejo (%s)"%str(alto))
 for i in 3: await physics_frame
 var espaco=s.get_world_3d().direct_space_state
 var em_cima: Vector3=s.cel(38,20,1.0)+Vector3(.23,0,-.11)
 var hit=espaco.intersect_ray(PhysicsRayQueryParameters3D.create(em_cima,em_cima+Vector3.DOWN*2.0))
 check(not hit.is_empty() and absf(hit.position.y-.15)<.02,"colisão no topo da calçada (y=%s)"%(str(hit.position.y) if not hit.is_empty() else "-"))
 var na_rampa: Vector3=s.cel(40,20,1.0)+Vector3(-.5+.17,0,.2)   # 17 cm além da beirada (coluna 40 começa no x da beirada)
 var hr=espaco.intersect_ray(PhysicsRayQueryParameters3D.create(na_rampa,na_rampa+Vector3.DOWN*2.0))
 check(not hr.is_empty() and hr.position.y>.03 and hr.position.y<.12,"rampinha na beirada (y=%s)"%(str(hr.position.y) if not hr.is_empty() else "-"))
 var arm: Vector3=s.topo(Vector2(38,24))
 check(absf(arm.y-.15)<.01,"objetos na calçada ficam em cima dela (topo y=%.2f)"%arm.y)
 # Miguel anda do corredor para a calçada e volta (física de verdade, gravidade, move_and_slide).
 var p=game.player
 p.position=s.cel(42,19,0.0)+Vector3(0,.05,.5); p.velocity=Vector3.ZERO
 for i in 6: await physics_frame
 for i in 90:
  p.velocity=Vector3(-3.0,p.velocity.y-9.8/60.0,0.0); p.move_and_slide(); await physics_frame
 var subiu: Vector3=p.position
 check(subiu.x<s.cel(39,19,0.0).x and subiu.y>.12,"Miguel sobe na calçada andando (x=%.2f y=%.2f)"%[subiu.x,subiu.y])
 for i in 90:
  p.velocity=Vector3(3.0,p.velocity.y-9.8/60.0,0.0); p.move_and_slide(); await physics_frame
 check(p.position.x>s.cel(41,19,0.0).x and p.position.y<.05,"Miguel desce da calçada andando (x=%.2f y=%.2f)"%[p.position.x,p.position.y])
 print("CAPITULO1_TEXTURAS: %d passed, %d failed"%[passed,failed])
 quit(1 if failed else 0)
