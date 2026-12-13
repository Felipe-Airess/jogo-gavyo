extends RefCounted
## Movimentação do modo 3D: rolar, deslizar, pular, agachar, empurrar, investida, frear, meia-volta
## e ser derrubado. Enquanto um deles roda, o Miguel está no estado ESPECIAL.
##  tick(dt)  roda dentro da linha da luta (animação, tempo, acerto no cultista);
##  mover(dt) roda depois, nas posições do pátio (para onde o corpo vai).
## Teclas: Q rola · ESPAÇO pula · C agacha (correndo: desliza) · V empurra (correndo: investida)

## clipe, ritmo, dur (s no jogo), vel (m/s no começo), freia (quanto a velocidade cai por s),
## livre = depois disto (s) um golpe apertado já corta o resto; imune = [de, até] em que o soco dele passa.
const TIPOS:={
 "rolar":    {"clipe":"cap/Roll","ritmo":1.6,"dur":.80,"vel":4.6,"freia":1.4,"livre":.62,"imune":[.05,.60],"de":.05},
 "rolar_correndo":{"clipe":"luta/mixamo3__run_ro_roll_eveade_to_run","ritmo":1.6,"dur":1.30,"vel":4.4,"freia":.35,"livre":.95,"imune":[.20,.75],"de":0.0},
 "deslizar": {"clipe":"cap/Slide_Start","ritmo":1.5,"dur":1.05,"vel":6.2,"freia":1.9,"livre":.80,"imune":[.10,.85],"de":.05},
 "pular":    {"clipe":"cap/Jump_Start","ritmo":1.0,"dur":.62,"vel":3.2,"freia":.2,"livre":.30,"imune":[.12,.48],"de":.05},
 "pousar":   {"clipe":"cap/Jump_Land","ritmo":1.8,"dur":.34,"vel":1.2,"freia":6.0,"livre":.10,"imune":[],"de":.12},
 "empurrar": {"clipe":"cap/Push","ritmo":1.0,"dur":.55,"vel":2.2,"freia":6.0,"livre":.40,"imune":[],"de":0.0},
 "investida":{"clipe":"cap/Shield_Dash","ritmo":1.15,"dur":.75,"vel":6.4,"freia":2.6,"livre":.60,"imune":[0.0,.30],"de":0.0},
 "frear":    {"clipe":"luta/action_adventure__run_to_stop","ritmo":1.5,"dur":.42,"vel":3.6,"freia":7.0,"livre":0.0,"imune":[],"de":.05},
 "meia_volta":{"clipe":"luta/running_to_turn","ritmo":1.9,"dur":.74,"vel":1.4,"freia":3.0,"livre":.45,"imune":[],"de":.10},
 "agachado": {"clipe":"cap/Crouch_Idle","ritmo":1.0,"dur":999.0,"vel":1.3,"freia":0.0,"livre":0.0,"imune":[],"de":0.0},
 "derrubado":{"clipe":"luta/tombo","ritmo":1.5,"dur":.95,"vel":-1.6,"freia":2.5,"livre":9.0,"imune":[0.0,9.0],"de":0.0},
 "levantar": {"clipe":"luta/levantar","ritmo":1.7,"dur":.85,"vel":0.0,"freia":0.0,"livre":.62,"imune":[0.0,.65],"de":.30},
 "provocar":  {"clipe":"luta/gestures__being_cocky","clipes":["luta/gestures__being_cocky","luta/mixamo3__boxing_taunt","luta/mixamo3__taunting_pointing_at_wrist","luta/mixamo3__taunting_throwing_arms_back"],
  "ritmo":1.3,"dur":1.8,"auto":2.2,"vel":0.0,"freia":0.0,"livre":.20,"imune":[],"de":.0},
 "comemorar": {"clipe":"luta/gestures__angry_gesture","clipes":["luta/gestures__angry_gesture","luta/mixamo3__celebrating_after_a_win","luta/mixamo3__standing_angrily","luta/mixamo3__angrily_pumping_fists_forward"],
  "ritmo":1.15,"dur":1.75,"auto":2.6,"vel":0.0,"freia":0.0,"livre":0.0,"imune":[],"de":0.0},
 "rugir":     {"clipe":"luta/mixamo3__belting_out_a_load_roar","ritmo":1.35,"dur":1.6,"vel":0.0,"freia":0.0,"livre":.35,"imune":[],"de":1.35},
 "pisar":     {"clipe":"luta/pisao","ritmo":1.25,"dur":1.0,"vel":0.0,"freia":4.0,"livre":.62,"imune":[],"de":0.0},
 "salto_de_pe":{"clipe":"luta/mixamo2__levantar__male_kip_up_to_standing","ritmo":1.75,"dur":.70,"vel":0.0,"freia":0.0,"livre":.50,"imune":[0.0,.6],"de":.55}}
const ALTURA_PULO:=.55
const ALCANCES:={"deslizar":1.05,"investida":1.15,"empurrar":1.35}

var L: Node
var tipo:=""; var t:=0.0; var dir:=Vector3.RIGHT; var v:=0.0
var dur_atual:=0.0
var tocou:=false; var chegou:=false            # chegou: mover() viu o cultista ao alcance
var agachar_apertado:=false

func _init(luta: Node) -> void: L=luta

func imune() -> bool:
	if L.estado!=L.Estado.ESPECIAL or tipo=="": return false
	var im: Array=TIPOS[tipo].imune
	if tipo=="agachado": return L.golpe_dele.get("zona","")=="Head"      # soco na cabeça passa por cima
	return not im.is_empty() and t>=im[0] and t<=im[1]

## Pode começar um movimento agora?
func pode() -> bool:
	if L.morto>0.0 or not L.par.is_empty(): return false
	if L.estado==L.Estado.LIVRE: return true
	return L.estado==L.Estado.ESPECIAL and tipo!="derrubado" and (tipo in ["agachado","frear","comemorar","rugir"] or t>=TIPOS[tipo].livre)

func comecar(qual: String,para: Vector3) -> void:
	var d: Dictionary=TIPOS[qual].duplicate()
	if d.has("clipes"):                                   # várias versões: sorteia, e a duração acompanha o clipe escolhido
		d.clipe=d.clipes[randi()%d.clipes.size()]
		d.dur=minf(float(d.auto),(L.LUTA.get_animation(L.corte(d.clipe)).length-float(d.de))/float(d.ritmo))
	if qual=="pular" and L.miguel.health<L.FERIDO_ABAIXO: d.clipe="luta/male_injured__injured_run_jump"; d.de=0.0
	L._mudar(L.Estado.ESPECIAL)
	tipo=qual; t=0.0; v=d.vel; tocou=false; chegou=false; dur_atual=float(d.dur)
	if para.length()>.01: dir=para.normalized()
	L.proximo=""; L.vel_x=0.0
	L.tocar(L.miguel,d.clipe,d.ritmo,.12 if qual!="pousar" else .08)
	if d.de>0.0: L.tocadores[L.miguel].seek(d.de,false)
	L.eventos.append("mov_"+qual)

func acabar() -> void:
	var era:=tipo
	tipo=""
	L.miguel.model.position.y=L.base_modelo
	L.suave=.2
	L._mudar(L.Estado.LIVRE); L.guardar()
	if era=="meia_volta": L._meia_volta_feita()

## Um botão de golpe durante o movimento: corta se já puder, senão fica guardado.
func golpe_pedido(nome: String) -> bool:
	if tipo in ["agachado","frear","comemorar","rugir"]: acabar(); return false
	if tipo=="pular" and nome=="forte" and t>.12:                  # no ar, chute vira voadora
		tipo=""; L._mudar(L.Estado.LIVRE); L._iniciar("voadora"); return true
	if tipo!="derrubado" and t>=TIPOS[tipo].livre: acabar(); return false
	L.proximo=nome; L.proximo_t=L.BUFFER
	return true

func tick(dt: float) -> void:
	if tipo=="": L._mudar(L.Estado.LIVRE); return
	t+=dt
	var d: Dictionary=TIPOS[tipo]
	var m: CharacterBody3D=L.miguel
	# soltou o W e apertou S logo em seguida: a freada vira meia-volta
	if tipo=="frear" and t<.18 and not L.mira and L._eixos().y<0.0:
		comecar("meia_volta",L._frente_solta()); return
	v*=exp(-d.freia*dt)
	if tipo in ["comemorar","provocar","rugir"] and t>=d.livre and L._quer_andar(): acabar(); return
	if tipo=="agachado":
		var andando: bool=L._quer_andar()
		L.mover(m,"cap/Crouch_Fwd" if andando else "cap/Crouch_Idle")
	if tipo=="deslizar":
		# começa caindo, desliza sentado, e no fim já vai levantando
		if t>.40 and t<.68: L.mover(m,"cap/Slide")
		elif t>=.68: L.mover(m,"cap/Slide_Exit",1.35)
	L.anim(m,dt)
	m.model.position.y=L.base_modelo+(sin(PI*clampf(t/d.dur,0.0,1.0))*ALTURA_PULO if tipo=="pular" else 0.0)
	if chegou and not tocou: _acertar()
	if tipo=="pisar" and not tocou and t>=.58: tocou=true; _pisar()
	if tipo=="": return
	if L.proximo!="" and t>=d.livre and tipo!="derrubado":
		var p: String=L.proximo; acabar(); L.socar(p); return
	if t>=(dur_atual if dur_atual>0.0 else float(d.dur)):
		match tipo:
			"pular": comecar("pousar",dir)
			"derrubado": comecar("levantar",dir)
			_: acabar()

## Pisão em quem está no chão: o pé desce no instante certo do clipe (medido em .73 s do corte).
func _pisar() -> void:
	var c: CharacterBody3D=L.cultista
	if L.dele!=L.Inimigo.CAIDO: return
	var ponto: Vector3=c.bone_point("Head")
	var para:=signf(c.position.x-L.miguel.position.x)
	c.health-=9.0; L.cabeca+=9.0; L._somar_combo()        # pisão na cabeça conta como cabeça
	L.faisca(ponto,true,para); L.tremor=1.3
	L.efeitos.bater(.85,1.0,true,1.7); L.efeitos.congelar(L.efeitos.PARADA_CURTA_S)
	L.game.sound.emit_at("impacto_corpo",ponto,3.0)
	L.eventos.append("pisou"); L.acertos.append("pisao")
	if L.has_method("_solavancar"): L._solavancar()
	L.caido=maxf(L.caido,L.subida+.6)             # continua deitado, dá para pisar de novo (menos que a subida e ele já levantava)
	if L.cabeca>=L.CABECA_MAX: L._nocautear()

## Deslize, investida e empurrão pegando o cultista.
func _acertar() -> void:
	tocou=true
	var c: CharacterBody3D=L.cultista
	if L.dele in [L.Inimigo.CAIDO,L.Inimigo.NOCAUTEADO,L.Inimigo.AGARRADO]: return
	var para:=signf(c.position.x-L.miguel.position.x)
	var ponto: Vector3=c.bone_point("LeftLowerLeg" if tipo=="deslizar" else "UpperChest")
	L.game.sound.emit_at("impacto_corpo",ponto,3.0); L.tremor=1.1; L.zoom=1.0
	L.efeitos.bater(.8,1.0,false,1.3); L.efeitos.congelar(L.efeitos.PARADA_CURTA_S)
	L._somar_combo()
	L.eventos.append("pegou_"+tipo); L.acertos.append(tipo)
	var perto_parede: bool=L._na_borda(c.position+Vector3(para*1.3,0,0))
	match tipo:
		"deslizar":                                   # rasteira: ele tropeça por cima de você, capota e se levanta
			c.health-=12.0
			L.faisca(ponto,false,para)
			L._mudar_cultista(L.Inimigo.ATORDOADO)
			var clipe:="luta/mixamo3__standing_fall_over_a_soccer_slide_tackle"
			L.tocar(c,clipe,1.0,.08); L.tonto=(L.LUTA.get_animation(L.corte(clipe)).length-.25); L.abertura=L.tonto; L.espera=L.tonto+.4
		"investida":                                  # ombrada: escorrega para trás e cai (na parede, bate)
			c.health-=16.0
			L.faisca(ponto,true,para)
			if perto_parede: _bater_na_parede(para)
			else: L._derrubar("luta/mixamo3__slip_and_fall_backwards",4.0)
			L.arrasto=clampf(L.arrasto+para*.7,L.x_min,L.x_max)
			v*=.25
		"empurrar":                                   # abre espaço e fura a guarda
			if perto_parede: _bater_na_parede(para)
			else:
				var clipe:="luta/mixamo3__zombie_reaction_hit_stumble_back"
				L._mudar_cultista(L.Inimigo.ATORDOADO); L.tonto=L.LUTA.get_animation(L.corte(clipe)).length*.75; L.abertura=L.tonto; L.espera=L.tonto+.3
				L.tocar(c,clipe,1.15,.08)
				L.arrasto_empurrao=5.0*para

## Encostado na parede, o golpe joga ele contra ela: bate com tudo e cai.
func _bater_na_parede(para: float) -> void:
	var c: CharacterBody3D=L.cultista
	c.health-=15.0; L.tremor=1.7
	L.faisca(c.bone_point("Head"),true,para)
	L.efeitos.bater(1.0,1.0,true,2.0); L.efeitos.congelar(L.efeitos.PARADA_CURTA_S)
	L.eventos.append("parede")
	if L.cabeca>=L.CABECA_MAX: L._nocautear()
	else: L._derrubar("luta/mixamo3__swing_to_crashing_into_a_wall",4.0)

## Nas posições do pátio: anda, e avisa se o cultista ficou ao alcance.
# Pisão: no contato o pé direito do clipe cai 0,54 m à frente e 0,05 m para a esquerda do corpo, rente ao chão.
const PE_FRENTE:=.54; const PE_LADO:=.05
func _mirar_pisao(dt: float) -> void:
	var m: CharacterBody3D=L.miguel
	var cab: Vector3=L.cultista.bone_point("Head")
	var f: Vector3=((cab-m.position)*Vector3(1,0,1)).normalized()
	if f==Vector3.ZERO: return
	var alvo: Vector3=cab-f*PE_FRENTE-Vector3.UP.cross(f)*PE_LADO; alvo.y=m.position.y
	m.position=m.position.move_toward(alvo,dt*5.0)      # chega enquanto a perna sobe; parado antes do contato (o pé não arrasta)
	dir=f

func mover(dt: float) -> void:
	if tipo=="": return
	if tipo=="pisar" and t<.45 and L.has_method("_solavancar"): _mirar_pisao(dt)
	var m: CharacterBody3D=L.miguel
	var passo:=dir*v
	if tipo=="agachado":
		var e: Vector2=L._eixos()
		if not L.mira:
			L.rumo=wrapf(L.rumo-e.x*L.VEL_VIRAR*dt,-PI,PI)
			dir=L._frente_solta()
			passo=dir*e.y*float(TIPOS.agachado.vel)
		else:
			var f: Vector3=L.cultista.position-m.position; f.y=0.0; f=f.normalized()
			dir=f
			passo=(f*e.y+f.cross(Vector3.UP)*e.x)*float(TIPOS.agachado.vel)
	var para_ele: Vector3=L.cultista.position-m.position; para_ele.y=0.0
	if ALCANCES.has(tipo) and not tocou and t>.12 and para_ele.length()<float(ALCANCES[tipo]) and para_ele.normalized().dot(dir)>.55: chegou=true
	var novo:=m.position+passo*dt
	# não atravessa o corpo dele (rolando, passa raspando pelo lado)
	if not L.dele in [L.Inimigo.CAIDO,L.Inimigo.NOCAUTEADO]:
		var longe:=Vector2(novo.x-L.cultista.position.x,novo.z-L.cultista.position.z)
		var minimo:=minf(.65,Vector2(m.position.x-L.cultista.position.x,m.position.z-L.cultista.position.z).length()+1.5*dt)
		if longe.length()<minimo:
			longe=longe.normalized()*minimo; novo.x=L.cultista.position.x+longe.x; novo.z=L.cultista.position.z+longe.y
	var antes:=m.position
	m.position=L._no_patio(novo)
	L._obstaculo(antes)
	# a meia-volta já gira o corpo na própria animação: aí o código não mexe
	if tipo=="derrubado" or tipo=="levantar" or tipo=="salto_de_pe": return
	if tipo!="meia_volta" and tipo!="frear": m.face(m.position+(-dir if tipo=="pular" and L.mira and dir.dot(para_ele)<0.0 else dir),minf(1.0,dt*14.0))
