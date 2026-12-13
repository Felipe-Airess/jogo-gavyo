extends RefCounted
## Agarrão pela gola (tecla L). Segurando: J joelhada, I cabeçada, L derruba, ESPAÇO arremessa, K solta.
## Depois de 3 golpes (ou V) o Miguel empurra.
## Não existe animação pronta de "segurar pela gola" para um inimigo mais alto, então é montado:
##  - as pernas e o corpo do Miguel tocam clipes do Mixamo (trechos escolhidos quadro a quadro);
##  - os braços ficam SEMPRE na mesma pose firme, e as mãos são levadas até a gola a cada quadro
##    (cinemática inversa). Usando os braços de cada clipe, eles se retorciam na cabeçada;
##  - a cabeçada é feita no tronco (vai para trás e estala para a frente), por código;
##  - o tronco do cultista é curvado, como quem está sendo puxado para baixo.
const DIST:=.62                   # m entre os dois enquanto segura
const ENTRA:=.30                  # s para chegar e fechar as mãos
const SEGURA:=3.5                 # s sem fazer nada: ele escapa (o Miguel empurra)
const MAX_GOLPES:=3               # depois disto o Miguel empurra sozinho
const PUXADO:=.28                 # rad: quanto o cultista fica curvado só de estar seguro
const BASE:="luta/mixamo2__defesa__blocking_with_both_arms_out"    # braços à frente, firme
const RESISTE:="luta/gola_resiste"                                   # o cultista enquanto está seguro
## puxa = quanto o cultista dobra no impacto (rad); chega = quanto o Miguel avança nele (m).
## joelho: de/bate/ate = trecho do clipe e instante do impacto (s), medidos no próprio clipe.
## cabeça: sem clipe. arma = tempo jogando o tronco para trás; bate = impacto; ate = fim (s).
##         atras/frente = quanto o tronco vai para cada lado (rad).
const GOLPES:={
 "joelho":{"clipe":"luta/mixamo2__socos__triple_knee_jabs_to_uppercut_combo","de":1.36,"bate":1.62,"ate":1.92,"ritmo":1.15,
  "dano":16.0,"na_cabeca":false,"osso":"RightLowerLeg","reacao":"luta/r_receiving_a_hit_in_the_stomach","puxa":.70,"chega":.08},
 # duas cabeçadas com clipe (12/12, E2): a 2ª arma mais, bate mais fundo e ele acusa mais. O tronco leva um reforço por código.
 "cabeca":{"clipe":"luta/headbutt","de":.25,"arma":.50,"bate":.77,"ate":1.15,"ritmo":1.25,"atras":.24,"frente":0.0,
  "dano":20.0,"na_cabeca":true,"osso":"Head","reacao":"luta/r_receiving_a_medium_hit_to_the_head_from_a_straight_punch","puxa":.95,"chega":-.08},       # puxa a cabeça dele para baixo, na testa do Miguel
 "cabeca2":{"clipe":"luta/illegal_headbutt","de":.30,"arma":.58,"bate":.90,"ate":1.30,"ritmo":1.35,"atras":.30,"frente":-.12,
  "dano":20.0,"na_cabeca":true,"osso":"Head","reacao":"luta/r_receiving_a_big_hit_to_the_head_from_a_straight_punch","puxa":1.1,"chega":-.08}}
const BRACOS:=["Shoulder","UpperArm","LowerArm","Hand","ThumbMetacarpal","ThumbProximal","ThumbDistal","IndexProximal","IndexIntermediate","IndexDistal","MiddleProximal","MiddleIntermediate","MiddleDistal"]
const SOLTA:=.24                  # s para as mãos largarem quando você aperta K
var pose_bracos:={}               # osso -> rotação na pose firme
var pose_vitima:={}; var cabecadas:=0
var torso:=0.0; var vivo:=0.0; var atordoar:=1.1
var L: Node                       # a luta (patio.gd)
var fase:=""; var t:=0.0; var golpe:={}; var bateu:=false; var feitos:=0; var proximo:=""
var peso:=0.0; var puxa:=0.0; var x0:=0.0; var lado:=1.0; var vel:=0.0
# Arremesso na parede: até onde alcança, instantes da soltura e do impacto (s).
const ALCANCE_PAREDE:=3.2
# puxa para si (arma o golpe) → lança acelerando → bate → desaba. Curto: é combate arcade.
const PUXA_ATE:=.16; const SOLTA_EM:=.28; const BATE_EM:=.40; const FIM_PAREDE:=.90   # no fim o Miguel fica livre; a vítima termina de cair sozinha
const QUEDA_RITMO:=2.4          # depois do impacto o clipe corre: antes ele ficava quase meio segundo "no ar" encostado
var x_de:=0.0; var x_ate:=0.0; var parede:={}
var arrastando:=0.0               # s andando com ele seguro (depois de um tempo ele escapa)
var andava:=false
var lancou:=false

func _init(luta: Node) -> void:
	L=luta
	var r: Animation=L.LUTA.get_animation(L.corte(RESISTE))
	for i in r.get_track_count():             # braços dele tentando se soltar, para valer também enquanto é empurrado andando
		if r.track_get_type(i)!=Animation.TYPE_ROTATION_3D: continue
		var cam:=String(r.track_get_path(i)); var os_:=cam.get_slice(":",cam.get_slice_count(":")-1)
		for l in ["Left","Right"]:
			if os_.begins_with(l) and os_.trim_prefix(l) in BRACOS: pose_vitima[os_]=r.rotation_track_interpolate(i,1.2)
	var clipe: Animation=L.LUTA.get_animation(L.corte(BASE))
	for i in clipe.get_track_count():
		if clipe.track_get_type(i)!=Animation.TYPE_ROTATION_3D: continue
		var caminho:=String(clipe.track_get_path(i))
		var osso:=caminho.get_slice(":",caminho.get_slice_count(":")-1)
		for lado_ in ["Left","Right"]:
			if osso.begins_with(lado_) and osso.trim_prefix(lado_) in BRACOS: pose_bracos[osso]=clipe.rotation_track_interpolate(i,.3)

func comecar() -> void:
	var m: CharacterBody3D=L.miguel; var c: CharacterBody3D=L.cultista
	L.vel_x=0.0; L.proximo=""; L._mudar(L.Estado.GOLA); L._mudar_cultista(L.Inimigo.AGARRADO); L._sem_tranco(c); L._sem_tranco(m)
	L.abertura=0.0; fase="entra"; t=0.0; peso=0.0; puxa=0.0; feitos=0; cabecadas=0; proximo=""; torso=0.0; vivo=0.0; arrastando=0.0; andava=false
	x0=m.position.x; lado=1.0 if m.position.x>=c.position.x else -1.0
	L.tocar(m,BASE,1.0,.25); L.tocar(c,RESISTE,1.0,.22); L.eventos.append("gola")

## J ou I enquanto segura. No meio de outro golpe, fica guardado.
func bater_com(nome: String) -> void:
	if fase in ["empurra","solta"]: return
	if fase!="segura": proximo=nome; return
	var qual:=nome
	if nome=="cabeca":
		if cabecadas%2==1: qual="cabeca2"
		cabecadas+=1
	golpe=GOLPES[qual]; fase="golpe"; t=0.0; bateu=false; proximo=""
	if golpe.clipe!="":
		L.tocar(L.miguel,golpe.clipe,golpe.ritmo,.14)
		L.tocadores[L.miguel].seek(golpe.de,false)

func empurrar() -> void:
	if fase in ["empurra","solta"]: return
	fase="empurra"; t=0.0; bateu=false
	L.tocar(L.miguel,BASE,1.0,.1)

## Segurando: L joga no chão e fica por cima; ESPAÇO arremessa.
func derrubar() -> void:
	if _largar(): L.agarrar()

func arremessar() -> void:
	if fase in ["","empurra","solta","parede"]: return
	var w: Dictionary=L._parede_atras(ALCANCE_PAREDE)
	if not w.is_empty(): _jogar_na_parede(w); return        # com parede atrás dele, o arremesso é contra ela
	if _largar(): L.arremessar()

func _jogar_na_parede(w: Dictionary) -> void:
	var c: CharacterBody3D=L.cultista
	fase="parede"; t=0.0; bateu=false; lancou=false; parede=w; proximo=""; torso=0.0; andava=false
	x_de=c.position.x; x_ate=c.position.x-lado*maxf(0.0,float(w.dist)-.35)
	L.tocar(L.miguel,BASE,1.0,.1); L.tocar(c,RESISTE,1.0,.1)
	L.eventos.append("gola_arremessou")

func _lancar() -> void:
	var m: CharacterBody3D=L.miguel; var c: CharacterBody3D=L.cultista
	lancou=true; x_de=c.position.x
	if not L.tocadores[m].has_animation_library("cap"): L.tocadores[m].add_animation_library("cap",L.CAPITULO)
	L.tocar(m,"cap/OverhandThrow",1.15,.1); L.tocadores[m].seek(.28,false)
	L.tocar(c,"luta/parede_vitima",1.0,.1)
	L.tremor=.5

func _tick_parede(dt: float) -> void:
	var m: CharacterBody3D=L.miguel; var c: CharacterBody3D=L.cultista
	if not lancou and t>=PUXA_ATE: _lancar()
	if not lancou:
		c.position.x=move_toward(c.position.x,m.position.x-lado*.48,dt*1.2)     # puxa para si antes de jogar
		torso=move_toward(torso,-.30,dt*3.0); puxa=move_toward(puxa,PUXADO+.25,dt*2.0)
	else:
		var k:=clampf((t-PUXA_ATE)/(BATE_EM-PUXA_ATE),0.0,1.0)
		c.position.x=lerpf(x_de,x_ate,pow(k,1.35))                              # acelera: bate na velocidade máxima
		torso=move_toward(torso,.34 if t<BATE_EM else 0.0,dt*(7.0 if t<BATE_EM else 2.5)); puxa=move_toward(puxa,0.0,dt*6.0)
		c.face(c.position+Vector3(-lado,0,0),minf(1.0,dt*13.0))                 # gira no ar e bate de cara
	m.face(m.position+Vector3(-lado,0,0),minf(1.0,dt*12.0))
	L.anim(m,dt); L.anim(c,dt)
	var para_m: Vector3=((m.position-c.position)*Vector3(1,0,1)).normalized() if not lancou else Vector3(lado,0,0)
	if not lancou: _curvar(c,para_m,puxa)
	_curvar(m,-para_m,torso)
	peso=1.0 if not lancou else 1.0-smoothstep(PUXA_ATE,SOLTA_EM+.04,t)
	if peso>.001:
		var gola: Vector3=c.bone_point("UpperChest").lerp(c.bone_point("Head"),.35)+para_m*.1
		var direita:=(-para_m).cross(Vector3.UP)
		_braco(m,"Left",gola-direita*.10,peso); _braco(m,"Right",gola+direita*.10,peso)
	if not bateu and t>=BATE_EM:
		bateu=true; c.health-=22.0; L.cabeca+=14.0; L.acertos.append("parede"); L.eventos.append("arremessou_na_parede"); L._somar_combo()
		L.preso_parede=parede; L._baque_na_parede(1.2); L.tremor=2.0; L.zoom=1.3
		L.efeitos.bater(1.0,1.0,true,2.2); L.efeitos.camera_lenta(.6,.18); L.efeitos.congelar(L.efeitos.PARADA_CURTA_S)
		L.tocadores[c].seek(.52,false); L.tocadores[c].speed_scale=QUEDA_RITMO     # desaba na hora: pula o trecho em que ele só pairava
		L.faisca(c.bone_point("Head"),true,-lado)
	if t>=FIM_PAREDE:
		fase=""; L._mudar(L.Estado.LIVRE); L.guardar()
		if L.cabeca>=L.CABECA_MAX: L._nocautear(); return
		L._deixar_caido(); L.tocadores[c].speed_scale=QUEDA_RITMO; L.arrasto=c.position.x      # o clipe da queda segue até o fim, no lugar
		L.caido=L.subida+1.9                                                           # tempo para ir até ele antes de começar a levantar

func _largar() -> bool:
	if fase in ["","empurra","solta"]: return false
	fase=""
	L._mudar(L.Estado.LIVRE); L._mudar_cultista(L.Inimigo.LIVRE)
	return true

## K: abre as mãos aos poucos (largar de uma vez dava um pulo nos braços).
func soltar(atordoado:=.6) -> void:
	if fase in ["empurra","solta"]: return
	fase="solta"; t=0.0; atordoar=atordoado
	L.tocar(L.miguel,BASE,1.0,.15)

## Larga e devolve o controle. O cultista fica um instante sem reagir.
func terminar(atordoado:=1.1) -> void:
	fase=""
	L._mudar(L.Estado.LIVRE); L.guardar()
	L._mudar_cultista(L.Inimigo.ATORDOADO); L.tonto=atordoado; L.abertura=atordoado; L.espera=atordoado+.3

func tick(dt: float) -> void:
	t+=dt
	if fase=="parede": _tick_parede(dt); return
	var m: CharacterBody3D=L.miguel; var c: CharacterBody3D=L.cultista
	var perto: float=DIST
	var avanco:=0.0                              # quanto as mãos vão além da gola (no empurrão)
	vivo+=dt
	match fase:
		"entra":
			var k:=smoothstep(0.0,ENTRA,t)
			peso=k; puxa=PUXADO*k
			m.position.x=lerpf(x0,c.position.x+lado*DIST,k)
			if t>=ENTRA:
				fase="segura"; t=0.0
				if proximo!="": bater_com(proximo)
		"segura":
			# os dois não ficam parados feito estátua: ele puxa e o outro tenta se soltar
			peso=move_toward(peso,1.0,dt*6.0)
			var passada: float=vivo*TAU/1.033*2.0                # dois apoios por ciclo de caminhada
			if andava:                                           # empurrando: o Miguel joga o peso, o outro finca e se inclina contra
				puxa=move_toward(puxa,PUXADO*.35+sin(passada)*.06,dt*2.5); torso=move_toward(torso,.17+sin(passada)*.035,dt*1.6)
			else:
				puxa=move_toward(puxa,PUXADO+.07*feitos+sin(vivo*7.0)*.045,dt*1.6)   # cada golpe o deixa mais caído
				torso=move_toward(torso,sin(vivo*7.0+1.2)*.035,dt*2.0)
			m.position.x=move_toward(m.position.x,c.position.x+lado*perto,dt*1.5)
			if t>=SEGURA: empurrar()
		"golpe":
			var s: float=golpe.de+t*golpe.ritmo
			# 0 no começo, 1 no impacto, 0 no fim: é o que faz puxar, bater e soltar sem tranco
			var w: float=smoothstep(golpe.de,golpe.bate,s) if s<golpe.bate else 1.0-smoothstep(golpe.bate,golpe.ate,s)
			if golpe.has("arma"):                     # cabeçada: arma para trás, estala, volta (soma ao clipe)
				if s<golpe.arma: torso=-golpe.atras*smoothstep(0.0,golpe.arma,s); w=0.0
				elif s<golpe.bate:
					var k:=(s-float(golpe.arma))/(float(golpe.bate)-float(golpe.arma))
					torso=lerpf(-golpe.atras,golpe.frente,k*k); w=k*k
				else: torso=golpe.frente*(1.0-smoothstep(golpe.bate,golpe.ate,s))
			else: torso=move_toward(torso,0.0,dt*3.0)
			peso=move_toward(peso,1.0,dt*8.0); puxa=lerpf(PUXADO,golpe.puxa,w)
			m.position.x=move_toward(m.position.x,c.position.x+lado*(DIST-golpe.chega*w),dt*3.0)
			if not bateu and s>=golpe.bate:
				_acertar()
				if fase=="": return                        # nocauteou
			if s>=golpe.ate:
				if feitos>=MAX_GOLPES: empurrar()
				else:
					fase="segura"; t=0.0
					if golpe.clipe!="": L.tocar(m,BASE,1.0,.24)
					L.tocar(c,RESISTE,1.0,.3)
					if proximo!="": bater_com(proximo)
		"solta":
			peso=1.0-smoothstep(0.0,SOLTA,t); puxa=move_toward(puxa,0.0,dt*2.0); torso=move_toward(torso,0.0,dt*2.0)
			if t>=SOLTA: terminar(atordoar); return
		"empurra":
			avanco=.28*smoothstep(0.0,.13,t)
			peso=1.0-smoothstep(.16,.42,t); puxa=move_toward(puxa,0.0,dt*3.0); torso=.22*sin(PI*clampf(t/.35,0.0,1.0))   # o corpo vai junto no empurrão
			if not bateu and t>=.11:
				bateu=true; vel=5.0; L.tremor=.7; L.eventos.append("gola_empurrou")
				L.tocar(c,"luta/r_large_hit_reaction_from_the_front",1.0,.08)
				L.game.sound.emit_at("impacto_corpo",c.bone_point("UpperChest"),0.0)
			if bateu:
				c.position.x=clampf(c.position.x-lado*vel*dt,L.x_min,L.x_max); vel*=exp(-5.0*dt)
			if t>=.5: terminar(); return
	m.face(c.position,minf(1.0,dt*14.0)); c.face(m.position,minf(1.0,dt*14.0))
	L.anim(m,dt); L.anim(c,dt)
	var para_m: Vector3=m.position-c.position; para_m.y=0.0; para_m=para_m.normalized()
	_curvar(c,para_m,puxa)
	_curvar(m,-para_m,torso)                      # antes dos braços: eles acompanham os ombros
	_pose_firme(m,peso)
	if andava: _pose(c,pose_vitima,1.0)          # empurrado andando: as pernas andam, os braços continuam brigando
	# as duas mãos na gola: um pouco abaixo do pescoço, na frente do peito, uma de cada lado
	var gola: Vector3=c.bone_point("UpperChest").lerp(c.bone_point("Head"),.35)+para_m*.17
	var direita:=(-para_m).cross(Vector3.UP)
	_braco(m,"Left",gola-direita*.10-para_m*avanco,peso)
	_braco(m,"Right",gola+direita*.10-para_m*avanco,peso)

func _acertar() -> void:
	bateu=true; feitos+=1
	var m: CharacterBody3D=L.miguel; var c: CharacterBody3D=L.cultista
	var ponto: Vector3=m.bone_point(golpe.osso).lerp(c.bone_point("Head" if golpe.na_cabeca else "Spine"),.5)
	var dano: float=golpe.dano*(float(L.NIVEIS[L._nivel()].dano) if L.escalar else 1.0)
	c.health-=dano
	if golpe.na_cabeca: L.cabeca+=dano
	var nome:="gola_cabeca" if golpe.na_cabeca else "gola_joelho"
	L.eventos.append(nome); L.acertos.append(nome); L._somar_combo()
	L.faisca(ponto,true,-lado); L.tremor=1.3; L.zoom=1.1
	L.efeitos.bater(.9,1.0,golpe.na_cabeca,1.6); L.efeitos.congelar(L.efeitos.PARADA_CURTA_S)
	L.game.sound.emit_at("impacto_corpo",ponto,3.0)
	L.corpo_miguel.sujar("camisa",6,6.0)
	L.tocar(c,golpe.reacao,1.2,.07)
	if L.cabeca>=L.CABECA_MAX:
		fase=""; L._mudar(L.Estado.LIVRE); L.guardar(); L._nocautear()

## Curva o tronco para o lado "para" (no mundo).
func _curvar(quem: CharacterBody3D,para: Vector3,angulo: float) -> void:
	if absf(angulo)<=.001: return
	var sk: Skeleton3D=quem.model.find_children("*","Skeleton3D",true,false)[0]
	var inv:=sk.global_transform.basis.inverse()
	var cima:=(inv*Vector3.UP).normalized()
	var eixo:=cima.cross((inv*para).normalized()).normalized()
	_girar(sk,sk.find_bone("Spine"),Quaternion(eixo,angulo))

## Braços e dedos na pose firme, por cima do que o clipe estiver fazendo.
func _pose_firme(quem: CharacterBody3D,forca: float) -> void: _pose(quem,pose_bracos,forca)

func _pose(quem: CharacterBody3D,poses: Dictionary,forca: float) -> void:
	var sk: Skeleton3D=quem.model.find_children("*","Skeleton3D",true,false)[0]
	for osso in poses:
		var i:=sk.find_bone(osso)
		if i>=0: sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i).slerp(poses[osso],forca))

## Gira um osso por q, medido no espaço do esqueleto.
func _girar(sk: Skeleton3D,osso: int,q: Quaternion) -> void:
	var pai:=sk.get_bone_parent(osso)
	var base_pai: Basis=Basis.IDENTITY if pai<0 else sk.get_bone_global_pose(pai).basis.orthonormalized()
	var novo:=Basis(q)*sk.get_bone_global_pose(osso).basis.orthonormalized()
	sk.set_bone_pose_rotation(osso,(base_pai.inverse()*novo).orthonormalized().get_rotation_quaternion())

## Leva a mão até o alvo, com o cotovelo sempre para baixo e para fora (um lado fixo: não vira do avesso).
## forca 0..1 mistura com a pose da animação: é o que faz a mão "chegar" em vez de pular.
func _braco(quem: CharacterBody3D,qual: String,alvo: Vector3,forca: float,abre:=.7) -> void:
	if forca<=.001: return
	var sk: Skeleton3D=quem.model.find_children("*","Skeleton3D",true,false)[0]
	var cima_i:=sk.find_bone(qual+"UpperArm"); var baixo_i:=sk.find_bone(qual+"LowerArm"); var mao_i:=sk.find_bone(qual+"Hand")
	var ombro: Vector3=sk.get_bone_global_pose(cima_i).origin
	var cotovelo: Vector3=sk.get_bone_global_pose(baixo_i).origin
	var mao: Vector3=sk.get_bone_global_pose(mao_i).origin
	var t_local: Vector3=mao.lerp(sk.global_transform.affine_inverse()*alvo,forca)
	var a:=ombro.distance_to(cotovelo); var b:=cotovelo.distance_to(mao)
	var d:=clampf(ombro.distance_to(t_local),absf(a-b)+.001,(a+b)*.995)
	var reto:=(t_local-ombro).normalized()
	var direita: Vector3=quem.model.global_transform.basis.z.normalized().cross(Vector3.UP)
	var para_fora: Vector3=(sk.global_transform.basis.inverse()*(Vector3.DOWN+direita*(-abre if qual=="Left" else abre))).normalized()
	var dobra:=(cotovelo-ombro).normalized().slerp(para_fora,forca)
	var fora:=(dobra-reto*dobra.dot(reto)).normalized()
	var cos_o:=clampf((a*a+d*d-b*b)/(2.0*a*d),-1.0,1.0)
	var quer_cotovelo:=ombro+(reto*cos_o+fora*sqrt(1.0-cos_o*cos_o))*a
	_girar(sk,cima_i,Quaternion((cotovelo-ombro).normalized(),(quer_cotovelo-ombro).normalized()))
	var cot2: Vector3=sk.get_bone_global_pose(baixo_i).origin
	var mao2: Vector3=sk.get_bone_global_pose(mao_i).origin
	_girar(sk,baixo_i,Quaternion((mao2-cot2).normalized(),(ombro+reto*d-cot2).normalized()))
