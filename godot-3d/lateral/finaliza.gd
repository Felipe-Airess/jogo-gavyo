extends RefCounted
## Cenas a dois: finalizações (F), arremesso (R) e o contra-ataque que torce o braço.
## Os dois deixam de responder a comandos e tocam a cena juntos; no fim, tudo volta a ser luta.
## Distância e lado de cada dupla foram medidos testando todas as combinações (11/12/2026).
## Todas são duplas de verdade do Mixamo: quem apanha tem a própria animação.
const ENTRA:=.32                  # s para os dois chegarem no lugar antes de a cena andar
## a/v = clipes · dist = metros no começo · mesmo = vítima olhando para o mesmo lado (pega pelas costas)
## de/ate = trecho do clipe (s) · ritmo = velocidade · mata = acaba a luta
## golpes = [instante do clipe, osso da vítima, força]
const CENAS:={
 "costas":{"a":"luta/mixamo2__pares__stealth_assassination_from_behind_assassin","v":"luta/mixamo2__pares__stealth_assassination_from_behind_victim",
  "dist":1.70,"mesmo":true,"de":.5,"ate":5.9,"ritmo":1.35,"mata":true,"golpes":[[2.25,"UpperChest",.7],[3.65,"Head",1.0],[5.1,"Hips",.8]]},
 "estrangula":{"a":"luta/strangling","v":"luta/being_strangled",
  "dist":.60,"mesmo":true,"de":6.7,"ate":11.6,"ritmo":1.35,"mata":true,"golpes":[[7.15,"Head",.5],[9.2,"Head",.35],[10.6,"Head",.35]]},
 "brutal":{"a":"luta/brutal_assassination_1","v":"luta/brutal_assassination",
  "dist":1.80,"mesmo":false,"de":.3,"ate":4.1,"ritmo":1.25,"mata":true,"golpes":[[1.30,"UpperChest",.9],[2.60,"Head",1.0],[3.9,"Hips",.7]]},
 # Estas duas tocam exatamente como foram gravadas: a posição de cada um a cada instante é lida do
 # arquivo original (os dois foram capturados no mesmo espaço). "origem" = [arquivo de quem ataca, de quem apanha].
 # Arremesso: o Miguel agarra, puxa e joga a vítima no chão (grabbing_and_slamming); a vítima fica tonta nas mãos dele e,
 # no instante da pancada, vira para trás e cai (v2). Não existe o par gravado, então cada um tem o seu clipe.
 "arremesso":{"a":"luta/mixamo2__pares__grabbing_and_slamming_someone_to_the_ground","v":"luta/tonto","v2":"luta/r_getting_hit_and_flipping_backwards","v2_em":2.35,
  "dist":1.05,"mesmo":false,"de":.9,"ate":3.95,"ritmo":1.2,"mata":false,"golpes":[[3.0,"UpperChest",1.0]],"dano":32.0,"levante":"luta/levantar_barriga"},
 "torce":{"a":"luta/mixamo2__pares__grab_attacker_then_twist_arm_and_kick_head","v":"luta/rockin_shackle_b",
  "origem":["mixamo2/pares__grab_attacker_then_twist_arm_and_kick_head","rockin_shackle_b"],
  "eixo":1.0,"de":.25,"ate":3.8,"ritmo":1.35,"mata":false,"golpes":[[1.15,"RightHand",.35],[2.5,"Head",1.0],[3.05,"Hips",.6]],"dano":30.0}}

var L: Node
var qual:=""; var t:=0.0; var s:=0.0; var i_golpe:=0
var lado:=1.0; var xm0:=0.0; var xm:=0.0; var xc:=0.0
var pendente:=false                              # acabou: o jogo fecha a cena depois de posicionar os dois
var tm:=PackedVector2Array(); var tv:=PackedVector2Array(); var rumo:=0.0; var ancora:=Vector2.ZERO
var pm:=Vector2.ZERO; var pc:=Vector2.ZERO; var guardadas:={}
var v2_feito:=false
var lado_camera:=1.0                             # de que lado a câmera vê o Miguel sem o outro na frente

func _init(luta: Node) -> void: L=luta

## Caminho do quadril no chão, 30 vezes por segundo, lido do arquivo original e levado à escala do Miguel.
func _caminho(arquivo: String) -> PackedVector2Array:
	if guardadas.has(arquivo): return guardadas[arquivo]
	var cena: Node3D=load("res://lateral/anim/%s.fbx"%arquivo).instantiate()
	L.add_child(cena)
	var ap: AnimationPlayer=cena.find_children("*","AnimationPlayer",true,false)[0]
	var sk: Skeleton3D=cena.find_children("*","Skeleton3D",true,false)[0]
	var h:=0
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Hips"): h=i
	ap.play("mixamo_com")
	var meu: Skeleton3D=L.miguel.model.find_children("*","Skeleton3D",true,false)[0]
	var alto_meu: float=(meu.global_transform.basis*meu.get_bone_global_rest(meu.find_bone("Hips")).origin).y
	var alto_dele: float=(sk.global_transform.basis*sk.get_bone_global_rest(h).origin).y
	var escala:=absf(alto_meu/alto_dele)
	var r:=PackedVector2Array()
	for k in int(ap.get_animation("mixamo_com").length*30.0)+1:
		ap.seek(k/30.0,true)
		var p: Vector3=sk.global_transform*sk.get_bone_global_pose(h).origin
		r.append(Vector2(p.x,p.z)*escala)
	cena.free()
	guardadas[arquivo]=r
	return r

func _em(caminho: PackedVector2Array,quando: float) -> Vector2:
	var k:=clampf(quando*30.0,0.0,caminho.size()-1.0); var i:=int(k)
	return caminho[i].lerp(caminho[mini(i+1,caminho.size()-1)],k-i)

## Ponto do espaço original levado para a luta (gira o conjunto para o eixo da dupla ficar na linha).
func _na_luta(p: Vector2) -> Vector2:
	var d:=p-_em(tv,CENAS[qual].de)
	var g:=Basis(Vector3.UP,rumo)*Vector3(d.x,0.0,d.y)
	return ancora+Vector2(g.x,g.z)

## Coloca os dois exatamente onde a gravação diz (a luta normal prende todo mundo numa linha; aqui não).
func posicionar() -> void:
	if qual=="" or not CENAS[qual].has("origem"): return
	L.miguel.position.x=pm.x; L.miguel.position.z=pm.y
	L.cultista.position.x=pc.x; L.cultista.position.z=pc.y

func comecar(nome: String) -> void:
	var c: Dictionary=CENAS[nome]
	var m: CharacterBody3D=L.miguel; var e: CharacterBody3D=L.cultista
	L.proximo=""; L.vel_x=0.0; L.contra_t=0.0
	L._mudar(L.Estado.CENA); L._mudar_cultista(L.Inimigo.AGARRADO); L._sem_tranco(m); L._sem_tranco(e); L.abertura=0.0
	qual=nome; t=0.0; s=c.de; i_golpe=0; v2_feito=false
	lado=1.0 if e.position.x>=m.position.x else -1.0
	xm0=m.position.x; pendente=false; lado_camera=1.0
	if c.has("origem"):
		tm=_caminho(c.origem[0]); tv=_caminho(c.origem[1])
		var eixo:=_em(tv,c.eixo)-_em(tm,c.eixo)           # de quem ataca para quem apanha, no golpe
		rumo=atan2(lado,0.0)-atan2(eixo.x,eixo.y)
		ancora=Vector2(e.position.x,e.position.z)          # o cultista não sai do lugar; o Miguel é que chega
		pm=Vector2(m.position.x,m.position.z); pc=ancora
		var soma:=0.0                                     # ao longo da cena, para que lado o Miguel fica mais
		for k in 12:
			var quando:=lerpf(c.de,c.ate,k/11.0)
			soma+=(_na_luta(_em(tm,quando))-_na_luta(_em(tv,quando))).y
		lado_camera=1.0 if soma*lado>=0.0 else -1.0
	else:
		# quem se ajeita é o Miguel; sem espaço atrás dele, os dois chegam para o lado
		xm=e.position.x-lado*float(c.dist)
		xc=e.position.x
		var fora: float=clampf(xm,L.x_min,L.x_max)-xm
		xm+=fora; xc+=fora
	L.tocar(m,c.a,1.0,.28); L.tocadores[m].seek(c.de,false)
	L.tocar(e,c.v,1.0,.28); L.tocadores[e].seek(c.de,false)
	L.eventos.append("cena_"+nome)
	if c.mata: L.efeitos.camera_lenta(.55,.6)

## Quanto o clipe andou para a frente desde o começo da cena.
func _andou(clipe: String,ate: float,de: float) -> float: return L._avanco(clipe,ate)-L._avanco(clipe,de)

func tick(dt: float) -> void:
	if qual=="": L._mudar(L.Estado.LIVRE); return
	if pendente: return
	var c: Dictionary=CENAS[qual]
	var m: CharacterBody3D=L.miguel; var e: CharacterBody3D=L.cultista
	t+=dt
	var chega:=smoothstep(0.0,ENTRA,t)
	# na chegada a cena anda devagar (é o tempo da mistura de poses); depois, no ritmo dela
	var passo: float=dt*float(c.ritmo)*lerpf(.25,1.0,chega)
	s+=passo
	L.anim(m,passo); L.anim(e,passo)
	var giro:=minf(1.0,dt*12.0)
	if c.has("origem"):
		var alvo_m:=_na_luta(_em(tm,s))
		pm=Vector2(xm0,ancora.y).lerp(alvo_m,chega)
		pc=_na_luta(_em(tv,s))
		m.position.x=pm.x; e.position.x=pc.x
		# o giro de cada um já está dentro da animação: os dois recebem o mesmo giro do conjunto
		m.model.rotation.y=lerp_angle(m.model.rotation.y,rumo,giro)
		e.model.rotation.y=lerp_angle(e.model.rotation.y,rumo,giro)
	else:
		var frente_v:=lado if c.mesmo else -lado
		m.position.x=clampf(lerpf(xm0,xm,chega)+lado*_andou(c.a,s,c.de),L.x_min,L.x_max)
		e.position.x=clampf(xc+frente_v*_andou(c.v,s,c.de),L.x_min,L.x_max)
		m.model.rotation.y=lerp_angle(m.model.rotation.y,atan2(lado,0.0),giro)
		e.model.rotation.y=lerp_angle(e.model.rotation.y,atan2(frente_v,0.0),giro)
	if c.has("v2") and not v2_feito and s>=float(c.v2_em):
		v2_feito=true; L.tocar(e,c.v2,1.0,.12)
	while i_golpe<c.golpes.size() and s>=float(c.golpes[i_golpe][0]):
		_bater(c.golpes[i_golpe],i_golpe==c.golpes.size()-1); i_golpe+=1
	if s>=float(c.ate): pendente=true

func _bater(g: Array,ultimo_: bool) -> void:
	var ponto: Vector3=L.cultista.bone_point(g[1])
	var f: float=g[2]
	L.faisca(ponto,f>=.7,lado); L.tremor=1.6*f; L.zoom=1.2*f
	L.efeitos.bater(f,1.0,g[1]=="Head",1.0+f)
	if f>=.8: L.efeitos.congelar(L.efeitos.PARADA_S)
	L.game.sound.emit_at("impacto_corpo",ponto,3.0)
	L.corpo_miguel.sujar("camisa",int(7*f),6.0); L.corpo_miguel.sujar("mao_d",4,5.0); L.corpo_miguel.sujar("mao_e",4,5.0)
	L.eventos.append("cena_golpe")
	if ultimo_ and CENAS[qual].mata: L.efeitos.camera_lenta(.35,.8)

func acabar() -> void:
	if qual=="": return
	var c: Dictionary=CENAS[qual]
	qual=""; pendente=false
	L.suave=.45                                   # a volta para a guarda é sem pressa
	L._mudar(L.Estado.LIVRE); L.guardar()
	if c.mata:
		L.cabeca=L.CABECA_MAX; L.cultista.health=0.0
		L.nocaute_parado=true; L._nocautear(); L.nocaute_parado=false
	else:
		L.cultista.health-=float(c.dano); L.cabeca+=float(c.dano)*.6; L._somar_combo()
		if L.cabeca>=L.CABECA_MAX: L.nocaute_parado=true; L._nocautear(); L.nocaute_parado=false
		else:
			L._deixar_caido(); L.tocadores[L.cultista].speed_scale=0.0     # fica no chão como caiu
			if c.has("levante"): L.levante=c.levante; L.subida=L.LUTA.get_animation(L.corte(L.levante)).length/L.RITMO_LEVANTAR; L.caido=L.subida+.8
