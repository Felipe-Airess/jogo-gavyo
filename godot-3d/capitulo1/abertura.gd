extends RefCounted
## Abertura (decisão de Felipe, 02/11/2026): de manhã, Miguel e Felipe saem do
## 3º Informática, descem a escada conversando, Felipe fica, Miguel atravessa
## o refeitório, deita na salinha (Materiais de esportes) e um corte brusco leva
## à noite. Falas aprovadas por Felipe; não inventar outras.
## Só posiciona atores, toca clipes existentes e enquadra a câmera. Nunca
## escreve pose de osso.

const FALAS:=[
 [6.0,9.0,"Miguel","Vou pra sala descansar."],
 [9.2,11.6,"Felipe","Eu vou contigo."],
 [11.8,16.4,"Miguel","Não, vai não, que tu é o porcão, gosta de ficar com o porcão não."],
]
## Marcos da linha do tempo (segundos).
const SAIDA_FIM:=5.0
const ESCADA_FIM:=18.0
const REFEITORIO_FIM:=23.5
const ENTRADA_FIM:=27.0
const DEITADO_FIM:=31.0      # corte brusco manhã -> noite
const CORTE_PRETO:=.45
const ACORDA_FIM:=36.5

var game: Node3D
var clock:=0.0
var active:=false
var felipe: CharacterBody3D
var vultos: Array=[]
var sol: SpotLight3D
var noite:=false
var luz_salva: Dictionary={}
const INICIO_SERVICO:=18.5
const FIM_SERVICO:=21.55
const CUBA=preload("res://capitulo1/assets/modelos/refeitorio/cuba.glb")
var cuba: Node3D
var louca_dia: AudioStreamPlayer3D
var legenda:=""
var falante:=""
var rotas: Dictionary={}

func start(owner_game: Node3D) -> void:
 game=owner_game
 clock=0.0; active=true; noite=false
 if game.conquistas!=null: game.conquistas.nova_partida()
 var s=game.school
 var porta=_porta("3 Informática")
 var dentro: Vector3=porta+Vector3(0,0,-.5)
 var corredor: Vector3=porta+Vector3(0,0,1.15)
 # Ponto no corredor de cima, antes do topo (vindo da porta, na direção de quem desce).
 var subida: Vector3=s.stairs_top-s.stairs_path[s.stairs_path.size()-2]; subida.y=0
 var patamar: Vector3=s.stairs_top+subida.normalized()*1.2
 rotas["miguel_saida"]=[dentro,porta,corredor+Vector3(.9,0,0)]
 rotas["felipe_saida"]=[dentro+Vector3(.5,0,-.6),porta+Vector3(.4,0,-.2),corredor+Vector3(.2,0,.2)]
 var descida: Array=[patamar]
 for i in range(s.stairs_path.size()-1,-1,-1): descida.append(s.stairs_path[i])
 descida.append(s.stairs_fora)
 rotas["escada"]=descida
 var sala=_porta("Materiais de esportes")
 # Refeitório e entrada pela rota livre do mapa novo (o palco ocupa o caminho
 # antigo em linha reta): os últimos ~8 m antes da porta, depois porta → colchonete.
 rotas["refeitorio"]=[sala+Vector3(-4.6,0,.35),sala+Vector3(-.9,0,0)]
 rotas["entrada"]=[sala+Vector3(-.9,0,0),sala+Vector3(.6,0,0),s.spawn]
 if game.caminho!=null:
  var r: PackedVector3Array=game.caminho.rota(s.stairs_fora,s.spawn)
  var na_porta:=0
  for i in r.size():
   if r[i].distance_to(sala)<r[na_porta].distance_to(sala): na_porta=i
  var inicio:=na_porta; var andado:=0.0
  while inicio>0 and andado<8.0: andado+=r[inicio].distance_to(r[inicio-1]); inicio-=1
  if na_porta-inicio>=4 and r.size()-na_porta>=2:
   rotas["refeitorio"]=_ralo(r.slice(inicio,na_porta+1))
   rotas["entrada"]=_ralo(r.slice(na_porta,r.size()))+[s.spawn]
 # Felipe: modelo definitivo, só figurante desta cena.
 felipe=game.PERSON.new(); felipe.model_role="felipe"; felipe.cinematic_friend=true
 game.add_child(felipe); felipe.setup(game,rotas["felipe_saida"][0],true)
 _figurante(felipe)
 # Escola viva: só silhuetas ao longe (decisão: nada de alunos modelados).
 var papeis=["sorriso","alessandro","passa_marcha","bola"]
 for i in papeis.size():
  var v=game.PERSON.new(); v.model_role=papeis[i]; v.cinematic_friend=true
  # Atrás do caminho de Miguel no refeitório, cruzando o fundo do plano.
  var a: Vector3=sala+Vector3(-4.5-i*2.4,0,5.0+float(i%2))   # faixa de cimento ao sul do palco, ao fundo
  var b: Vector3=a+Vector3(-6.0 if i%2==0 else 6.0,0,0)
  game.add_child(v); v.setup(game,a,true); _figurante(v)
  # Os dois figurantes próximos conservam a roupa e o rosto no balcão.
  for mesh in ([] if i<2 and s.has_node("UltimoTurno") else v.model.find_children("*","MeshInstance3D",true,false)):
   var m=StandardMaterial3D.new(); m.albedo_color=Color(.03,.03,.035); m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   mesh.material_override=m
  vultos.append({"ator":v,"a":a,"b":b,"vel":1.1+i*.12,"ida":true})
 if s.has_node("UltimoTurno"):
  for lamp in s.get_node("UltimoTurno").find_children("*","Light3D",true,false): lamp.hide()
  cuba=CUBA.instantiate()
  s.add_child(cuba)
  cuba.position=s.cel(84.72,35,1.013)+Vector3(0,0,-.05)
  louca_dia=AudioStreamPlayer3D.new()
  louca_dia.stream=preload("res://capitulo1/assets/sons/gerados/louca_no_balcao.wav")
  louca_dia.bus="CapituloEfeitos"; louca_dia.unit_size=4
  cuba.add_child(louca_dia)
  game.cozinha.cultista.visible=false
 # Feixe de sol no rosto (manhã) para o plano do cochilo.
 sol=SpotLight3D.new(); sol.light_color=Color(1,.86,.55); sol.light_energy=6.0
 sol.spot_range=4.0; sol.spot_angle=11.0; sol.visible=false
 game.add_child(sol)
 _dia(true)
 # Portas do caminho abertas (sala de aula e salinha).
 for d in game.school.doors:
  if d.title in ["3 Informática","Materiais de esportes"]:
   # A sala da bolsa fica trancada até a chave; de dia ainda está aberta.
   d.locked=false; d.set_open(true,true)
 # De dia a grade da escada está aberta (eles descem por ela); o culto a
 # tranca à noite, junto com a sala da bolsa.
 _grade(true)
 var p=game.player
 p.state="intro"
 if not p.has_meta("mask_original"): p.set_meta("mask_original",p.collision_mask)
 p.collision_mask=0
 p.position=rotas["miguel_saida"][0]; p.velocity=Vector3.ZERO
 p.face(porta,1.0)

## Um ponto a cada ~1 m (a rota A* tem um a cada 0,5 m, com degraus diagonais).
func _ralo(r) -> Array:
 var saida: Array=[]
 for i in range(0,r.size(),2): saida.append(r[i])
 if saida[-1]!=r[r.size()-1]: saida.append(r[r.size()-1])
 return saida

func _figurante(a: CharacterBody3D) -> void:
 a.collision_layer=0; a.collision_mask=0
 if a.warning: a.warning.visible=false
 for area in a.hurt_areas: area.collision_layer=0; area.collision_mask=0

func _porta(titulo: String) -> Vector3:
 for d in game.school.doors:
  if d.title==titulo: return d.position
 push_warning("Abertura: porta não encontrada: "+titulo)
 return game.school.spawn

## Clima de manhã: luz alta, pouca neblina. Restaurado no corte para a noite.
func _dia(ligar: bool) -> void:
 var env: Environment=game.school.find_children("*","WorldEnvironment",true,false)[0].environment
 var sol_dir: Array=game.school.find_children("*","DirectionalLight3D",true,false)
 if game.school.has_method("ceu_dia"): game.school.ceu_dia(ligar)
 if ligar:
  luz_salva={"amb":env.ambient_light_energy,"amb_cor":env.ambient_light_color,"fog":env.fog_density,
   "fog_cor":env.fog_light_color,"fundo":env.background_color,"dir":sol_dir.map(func(l): return [l.light_energy,l.light_color])}
  env.ambient_light_energy=1.15; env.ambient_light_color=Color(.95,.92,.85)
  env.fog_density=.012; env.fog_light_color=Color(.75,.78,.8); env.background_color=Color(.62,.72,.82)
  for l in sol_dir: l.light_energy=1.6; l.light_color=Color(1,.93,.8)
 elif not luz_salva.is_empty():
  env.ambient_light_energy=luz_salva["amb"]; env.ambient_light_color=luz_salva["amb_cor"]
  env.fog_density=luz_salva["fog"]; env.fog_light_color=luz_salva["fog_cor"]; env.background_color=luz_salva["fundo"]
  for i in sol_dir.size():
   sol_dir[i].light_energy=luz_salva["dir"][i][0]; sol_dir[i].light_color=luz_salva["dir"][i][1]
  luz_salva.clear()
  if game.has_method("aplicar_brilho"): env.ambient_light_energy=game.school.ambiente_base*game.brilho

## Anda por uma rota no tempo [t0,t1]; altura acompanha a rota (escada).
func _rota(ator: CharacterBody3D,pontos: Array,t0: float,t1: float,dt: float) -> void:
 var u=clampf((clock-t0)/maxf(.01,t1-t0),0,1)
 var total:=0.0
 for i in pontos.size()-1: total+=pontos[i].distance_to(pontos[i+1])
 var alvo: float=u*total
 var at: Vector3=pontos[-1]
 var direcao:=Vector3.ZERO
 for i in pontos.size()-1:
  var trecho: float=pontos[i].distance_to(pontos[i+1])
  if alvo<=trecho or i==pontos.size()-2:
   at=pontos[i].lerp(pontos[i+1],clampf(alvo/maxf(.001,trecho),0,1)); direcao=pontos[i+1]-pontos[i]; break
  alvo-=trecho
 var anterior: Vector3=ator.position
 ator.position=at
 var passo: Vector3=(at-anterior)/maxf(dt,.001)
 ator.velocity=Vector3(passo.x,0,passo.z) if u<1.0 else Vector3.ZERO
 ator.play("andaFrente" if u<1.0 else "guarda")
 var plano=Vector3(direcao.x,0,direcao.z)
 if plano.length()>.01: ator.face(ator.position+plano,dt*.6)

func tick(dt: float) -> bool:
 if not active: return true
 clock+=dt
 var p=game.player
 legenda=""; falante=""
 for f in FALAS:
  if clock>=f[0] and clock<f[1]: falante=f[2]; legenda=f[3]
 if clock<SAIDA_FIM:
  _rota(p,rotas["miguel_saida"],0,SAIDA_FIM-.4,dt)
  _rota(felipe,rotas["felipe_saida"],.3,SAIDA_FIM-.2,dt)
 elif clock<ESCADA_FIM:
  var r: Array=rotas["escada"]
  _rota(p,r,SAIDA_FIM,ESCADA_FIM-.3,dt)
  # Felipe desce meio passo atrás e para no pé da escada.
  _rota(felipe,r.slice(0,r.size()-1),SAIDA_FIM+.4,ESCADA_FIM-1.2,dt)
  if clock>ESCADA_FIM-1.2: felipe.face(p.position,dt)
 elif clock<REFEITORIO_FIM:
  if is_instance_valid(felipe): felipe.visible=false
  _rota(p,rotas["refeitorio"],ESCADA_FIM,REFEITORIO_FIM,dt)
 elif clock<ENTRADA_FIM:
  _rota(p,rotas["entrada"],REFEITORIO_FIM,ENTRADA_FIM-.4,dt)
 elif clock<DEITADO_FIM+CORTE_PRETO+2.0:
  if p.velocity!=Vector3.ZERO or clock-dt<ENTRADA_FIM:
   p.velocity=Vector3.ZERO; p.position=game.school.spawn
   p.play("deitado")
  sol.visible=not noite and clock<DEITADO_FIM
  if sol.visible:
   var rosto: Vector3=p.bone_point("Head")
   sol.global_position=rosto+Vector3(.8,1.6,.4)
   sol.look_at(rosto)
  if clock>=DEITADO_FIM and not noite:
   noite=true; sol.visible=false
   _trancar_sala_da_bolsa()
   _dia(false)
   _encerrar_servico()
   for v in vultos: v["ator"].visible=false
 elif clock<ACORDA_FIM:
  if p.motion.requested!="novo/LayToIdle": p.start_action("levantar")
 else:
  return true
 for v in vultos:
  var ator: CharacterBody3D=v["ator"]
  if not ator.visible: continue
  if is_instance_valid(cuba) and v==vultos[0]:
   ator.position=cuba.position+Vector3(0,-1.013,.43)
   ator.face(cuba.position,1.0)
   if clock-dt<INICIO_SERVICO and clock>=INICIO_SERVICO:
    ator.start_action("novo/Interact",.85)
    var ap: AnimationPlayer=cuba.find_children("*","AnimationPlayer",true,false)[0]
    ap.play("Servir")
   if clock-dt<INICIO_SERVICO+2.66 and clock>=INICIO_SERVICO+2.66: louca_dia.play()
   ator.animate(dt)
   continue
  if is_instance_valid(cuba) and v==vultos[1] and clock>=INICIO_SERVICO and clock<FIM_SERVICO:
   var passada:=clock-INICIO_SERVICO
   ator.position=cuba.position+Vector3(2.9-passada*.99,-1.013,-1.16)
   ator.face(ator.position+Vector3.LEFT,1.0)
   ator.velocity=Vector3.LEFT*.99; ator.play("andaFrente"); ator.animate(dt)
   continue
  var destino: Vector3=v["b"] if v["ida"] else v["a"]
  var dir: Vector3=destino-ator.position; dir.y=0
  if dir.length()<.3: v["ida"]=not v["ida"]; continue
  ator.velocity=dir.normalized()*v["vel"]
  ator.position+=ator.velocity*dt
  ator.play("andaFrente"); ator.face(destino,dt)
  ator.animate(dt)
 p.animate(dt)
 if is_instance_valid(felipe) and felipe.visible: felipe.animate(dt)
 return false

## Tela preta curta no corte manhã -> noite.
func preto() -> bool:
 return active and clock>=DEITADO_FIM and clock<DEITADO_FIM+CORTE_PRETO

## Enquadramento por plano: [posição, alvo, fov]. Cortes secos entre planos.
## Cada plano tem posições candidatas; vale a primeira com a vista livre
## (sem parede, móvel ou cabeça de outro ator na frente), escolhida uma vez
## por plano para não pular de um lado para o outro.
var _escolha: Dictionary={}
func _livre(pos: Vector3,alvo: Vector3,outros: Array) -> bool:
 # Nos dois sentidos: um raio que nasce dentro da parede não a acerta.
 if not game.visible_between(pos,alvo) or not game.visible_between(alvo,pos): return false
 var espaco=game.get_world_3d().direct_space_state
 var q:=PhysicsPointQueryParameters3D.new(); q.position=pos; q.collision_mask=1
 if not espaco.intersect_point(q,1).is_empty(): return false
 # Folga em volta da lente: nem colada na parede.
 for d in [Vector3(.25,0,0),Vector3(-.25,0,0),Vector3(0,0,.25),Vector3(0,0,-.25)]:
  if not game.visible_between(pos,pos+d): return false
 for o in outros:
  var seg: Vector3=alvo-pos
  var u: float=clampf((o-pos).dot(seg)/maxf(seg.length_squared(),.001),0,1)
  if u>.02 and u<.98 and (pos+seg*u).distance_to(o)<.45: return false
 return true
func _plano(id: String,candidatos: Array,alvo: Vector3,fov: float,outros:=[]) -> Array:
 var i: int=_escolha.get(id,-1)
 if i<0 or not _livre(candidatos[i],alvo,outros):
  i=candidatos.size()-1
  for k in candidatos.size():
   if _livre(candidatos[k],alvo,outros): i=k; break
  _escolha[id]=i
 return [candidatos[i],alvo,fov]

func shot() -> Array:
 var p=game.player
 var head: Vector3=p.bone_point("Head")
 var peito: Vector3=p.position+Vector3.UP*1.15
 if game.school.has_node("UltimoTurno") and ((clock>=INICIO_SERVICO and clock<FIM_SERVICO) or (clock>=DEITADO_FIM+CORTE_PRETO and clock<DEITADO_FIM+CORTE_PRETO+1.95)):
  var escola=game.school
  return [escola.cel(86.85,32.25,1.52),escola.cel(85.20,35,1.57),51.0]
 if clock<SAIDA_FIM:
  var porta=_porta("3 Informática")
  return _plano("saida",[porta+Vector3(2.6,1.55,2.0),porta+Vector3(-2.6,1.55,2.0),porta+Vector3(0,1.6,3.0)],p.position+Vector3.UP*1.2,52.0)
 if clock<ESCADA_FIM:
  # Frente dos dois, abaixo deles na escada (eles descem na direção da câmera).
  var desce: Vector3=game.school.stairs_bottom-game.school.stairs_top; desce.y=0; desce=desce.normalized()
  var lado: Vector3=desce.cross(Vector3.UP).normalized()
  if falante!="" and is_instance_valid(felipe):
   var quem: CharacterBody3D=p if falante=="Miguel" else felipe
   var outro: CharacterBody3D=felipe if quem==p else p
   var h: Vector3=quem.bone_point("Head")
   # Close de quem fala, um pouco abaixo (descem olhando os degraus).
   var cands: Array=[]
   for l in [.55,-.55,.9,-.9,0.0]:
    cands.append(h+desce*1.3+lado*l-Vector3.UP*.18)
   return _plano("fala_"+falante,cands,h,38.0,[outro.bone_point("Head")+Vector3.UP*.1,outro.position+Vector3.UP*1.2])
  var meio: Vector3=(p.position+felipe.position)*.5 if is_instance_valid(felipe) else p.position
  return _plano("escada",[meio+desce*3.2+lado*.6+Vector3.UP*.6,meio+desce*3.2-lado*.6+Vector3.UP*.6,meio+desce*2.2+Vector3.UP*.9],meio+Vector3.UP*1.3,52.0)
 var frente: Vector3=p.facing; frente.y=0; frente=frente.normalized() if frente.length()>.01 else Vector3.FORWARD
 var ld: Vector3=frente.cross(Vector3.UP).normalized()
 if clock<REFEITORIO_FIM:
  # Miguel vem na direção da câmera atravessando o refeitório.
  var cands2: Array=[]
  for c in [frente*3.4+ld*1.2,frente*3.4-ld*1.2,frente*2.4+ld*.8,ld*2.8,-ld*2.8,-frente*2.6+ld*1.0,-frente*2.6-ld*1.0]:
   cands2.append(p.position+c+Vector3.UP*1.35)
  return _plano("refeitorio",cands2,peito,50.0)
 if clock<ENTRADA_FIM:
  # De dentro da salinha, Miguel entrando pela porta.
  var sala=_porta("Materiais de esportes")
  var dentro: Vector3=game.school.spawn-sala; dentro.y=0; dentro=dentro.normalized()
  var lado_sala: Vector3=dentro.cross(Vector3.UP)
  var cands3: Array=[]
  for c in [dentro*2.4+lado_sala*.9,dentro*2.4-lado_sala*.9,dentro*1.6+lado_sala*1.2,dentro*1.6-lado_sala*1.2,-dentro*2.5+lado_sala*.8,-dentro*2.5-lado_sala*.8]:
   cands3.append(sala+c+Vector3.UP*1.6)
  return _plano("entrada",cands3,peito,50.0)
 if clock<DEITADO_FIM+CORTE_PRETO+2.0:
  # Mesmo enquadramento antes e depois do corte: só a luz muda.
  return [head+Vector3(.15,.75,.55),head,38.0]
 var cands4: Array=[]
 # Do lado leste, de costas para o armário: a porta e o corredor ao fundo.
 for c in [Vector3(1.6,1.5,.6),Vector3(1.5,1.6,-.4),Vector3(-1.2,1.4,1.6),Vector3(1.2,1.4,1.6),Vector3(-1.2,1.4,-1.6),Vector3(1.2,1.4,-1.6),Vector3(1.8,1.6,0),Vector3(-1.8,1.6,0)]:
  cands4.append(p.position+c)
 return _plano("acorda",cands4,p.position+Vector3.UP*.9,50.0)

## Pular ou terminar: devolve luz, remove figurantes e a câmera volta ao jogo.
## À noite o culto já trancou a sala da bolsa (a chave está na cozinha).
func _trancar_sala_da_bolsa() -> void:
 var o=game.objectives
 if o==null or o.bag_door==null: return
 o.bag_door.set_open(false,true)
 o.bag_door.locked=not o.unlocked
 _grade(false)

func _grade(aberta: bool) -> void:
 var f=game.fluxo
 if f==null or f.grade_aberta: return
 f.grade_pivo.rotation.y=f.grade_giro+(PI*.5 if aberta else 0.0)
 f.grade_corpo.collision_layer=0 if aberta else 1

func _encerrar_servico() -> void:
 if is_instance_valid(cuba):
  for lamp in game.school.get_node("UltimoTurno").find_children("*","Light3D",true,false): lamp.show()
  cuba.hide()
  cuba.queue_free()
  cuba=null
  game.cozinha.cultista.visible=true

func finish() -> void:
 if not active: return
 active=false
 _encerrar_servico()
 _trancar_sala_da_bolsa()
 _dia(false)
 if is_instance_valid(felipe): felipe.queue_free()
 for v in vultos:
  if is_instance_valid(v["ator"]): v["ator"].queue_free()
 vultos.clear()
 if is_instance_valid(sol): sol.queue_free()
 game.player.collision_mask=game.player.get_meta("mask_original",game.player.collision_mask)
 legenda=""; falante=""
