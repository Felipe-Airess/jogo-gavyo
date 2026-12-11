extends Node
## Combate de lado (docs/gaviao-lateral-decisoes-20261205.md): pátio aberto 3D, câmera de lado,
## luta num plano. Reaproveita o jogo do capítulo 1 (escola, atores, filtro, detecção de punho)
## com o laço dele desligado.
## Rodar: Godot --path godot-3d res://lateral/patio.tscn
##   A/D ou setas andam · Shift corre
##   J (ou clique) soco, em combo · I (ou clique do meio) chute, varia a cada aperto
##   correndo: J = soco saltando, I = voadora, L = queda curta
##   K (ou botão direito) bloqueia; apertar bem na hora = esquiva, e o próximo golpe dói mais
##   Golpes na cabeça enchem o nocaute: quando enche, ele apaga de vez
##   L parado derruba e monta (J soca, L levanta)
## Código: patio.gd (lógica) · dados_luta.gd (golpes) · teste_luta.gd (teste). Ver ARQUITETURA.md
const LINHA:=27.0                 # linha da grade onde a luta acontece
const COLUNAS:=Vector2(53.0,74.0) # limites do plano (pátio aberto)
const CAM_DIST:=6.5
const PERFEITO:=.22               # K apertado até este tempo antes do contato = esquiva
const DANO_CULTISTA:=22.0
const AVISO:=.45                   # s com o "!" antes do soco do cultista sair
const NO_BLOQUEIO:=.2             # fração do dano que passa pela guarda
const ALCANCE:=1.0                # distância em que o cultista para e ataca (m)
const ABERTURA:=1.2               # s vulnerável depois de errar ou ser esquivado
const CONTRA:=1.8                 # multiplicador do golpe na abertura
const Dados=preload("res://lateral/dados_luta.gd")   # tabelas de golpes, reações, quedas e defesas
const PARES:=Dados.PARES
var PAR:=PARES["longa"]
const SOCOS:=Dados.SOCOS
const CHUTES:=Dados.CHUTES
const COMBO:=Dados.COMBO
const DELE:=Dados.DELE
const TONTO_APOS:=4; const JANELA_TONTO:=4.5; const TONTO_S:=2.0   # golpes seguidos que deixam o cultista tonto
const NO_CHAO:=Dados.NO_CHAO
const LEVANTA_A:=1.0              # m do Miguel: distância mínima ao se levantar
const SUBIDA:=2.2                 # s finais caído: o cultista se levanta (cada clipe de levantar usa o próprio tamanho, sem acelerar)
const LEVANTES:=Dados.LEVANTES
const FERIDO_ABAIXO:=35.0         # vida do Miguel abaixo disto: anda machucado
const ZONAS:=Dados.ZONAS
const TECLAS:={KEY_J:"rapido",KEY_I:"forte"}      # soco e chute; o resto vem do contexto
const RECUO_EM_PE:=.28            # m: mais que isso, deslizando de pé, parece patinar
const PERTO:=6.0                  # até aqui o Miguel fica em guarda, de frente para o cultista
const COLADO:=.7                  # o avanço do golpe nunca chega mais perto que isto
const TOQUE:=.05                 # m: a mão a menos disto da pele já é pancada
const ENCOSTA:=.15               # m: até aqui o punho conta como encostado (sem puxar o corpo)
const FOLGA:=.35                  # quanto pode faltar da distância ideal e ainda acertar
const PASSOS:=3.0                 # até esta distância o Miguel anda até o alvo antes de bater
const VEL_PASSO:=3.0              # m/s dos passos de aproximação
const JUSTO:=.12                  # erro de distância aceito para começar o golpe
const CORRIGE:=2.6                # m/s: acerto fino durante o golpe (sem deslizar de longe)
const PASSO_RITMO:=2.6; const PASSO_TRAS_RITMO:=3.0   # velocidade dos passos de boxe (1.0 era o clipe cru, lento)
const BUFFER:=.6                  # s que um botão apertado cedo fica guardado; depois disso é esquecido
const SOBRA:=.08                  # o golpe acaba um pouco antes do clipe: parado no fim, a passagem dá um salto
const MISTURA:=.16                # s de passagem entre clipes de luta (o padrão .22 amolecia o golpe)
const LUTA:=preload("res://lateral/luta.res")
var game: Node3D; var miguel: CharacterBody3D; var cultista: CharacterBody3D
var z:=0.0; var x_min:=0.0; var x_max:=0.0
var luz: OmniLight3D
var golpe:={}; var t_golpe:=0.0; var duracao:=0.0
var proximo:=""; var proximo_t:=0.0; var combo:=0
var passo_clipe:=""; var passo_s:=-1.0; var def_i:=0; var def_clipe:="luta/bloqueio"; var esq_i:=0; var subida:=SUBIDA
var reac_i:=0; var vel_x:=0.0; var ultimo:={}; var tonto:=0.0; var caido:=0.0; var tremor:=0.0
var acertos: Array[String]=[]
## Máquina de estados do Miguel: ele está em UM estado por vez, e só _mudar() troca.
## Sair de um estado apaga os dados dele, então não sobra golpe pela metade, guarda ligada ou timer correndo.
enum Estado {LIVRE,CHEGANDO,GOLPE,DEFESA,ESQUIVA,ATORDOADO,TROPECO,AGARRAO,MORTO}
var estado:=Estado.LIVRE
var guarda: bool:
 get: return estado==Estado.DEFESA
var desde_k:=9.0; var esquiva:=0.0; var ferido:=0.0; var morto:=0.0
## Máquina de estados do cultista, no mesmo molde da do Miguel: um por vez, só _mudar_cultista() troca.
enum Inimigo {LIVRE,ATACANDO,ATORDOADO,CAIDO,AGARRADO,BLOQUEANDO,RECUANDO,NOCAUTEADO}
const Boneco=preload("res://lateral/boneco.gd")     # queda com física, só no nocaute definitivo
const CABECA_MAX:=90.0            # dano na cabeça que apaga o cultista de vez
## Inimigos têm alturas diferentes: o Miguel mira cada golpe na parte equivalente do corpo de quem está na frente.
## razao = altura da cabeça dele / altura da cabeça do Miguel (cultista: 1,33).
const QUEIXO:=.205                 # golpe é na cabeça se chega até isto (x razao) abaixo do osso da cabeça dele
const PONTA_DE_PE:=.16            # m: o máximo que o Miguel estica o corpo para alcançar alguém mais alto
const Impacto=preload("res://lateral/impacto.gd")
const ComboUI=preload("res://lateral/combo_ui.gd")
const NIVEIS:=Dados.NIVEIS
const COMBO_SOME:=Dados.COMBO_SOME
const COMBO_APANHOU:=Dados.COMBO_APANHOU
var escalar:=true                 # violência sobe com o combo (o teste automático desliga para repetir igual)
var sequencia:=0; var seq_t:=0.0; var contador: Control
var efeitos: Node
var razao:=1.0; var alcance_montado:=0.0; var falta_montada:=0.0; var base_modelo:=0.0
const NOCAUTE_S:=6.0              # s no chão antes de o treino recomeçar
var cabeca:=0.0; var boneco: RefCounted; var nocaute_t:=0.0; var emendando:=false
var dele:=Inimigo.LIVRE
## Esperteza do cultista (o teste automático desliga para o resultado ser sempre igual).
var esperto:=true
var chance_bloqueio:=.18          # ao ver um golpe vindo; sobe .15 a cada pancada que levou há pouco
var chance_emenda:=.4             # de dar um segundo soco logo depois do primeiro
var chance_recuo:=.3              # de dar um passo atrás quando se recupera
var bloqueio_t:=0.0; var recuo_t:=0.0; var emendou:=false
var ataque:=-1.0; var soco_dele:=0.0; var t_contato:=-1.0; var tocou:=false; var abertura:=0.0; var espera:=1.5; var parado:=false
var par:={}; var par_dist:=float(PAR.dist); var tropeco:=0.0
var sangue_leve: CPUParticles3D; var sangue_forte: CPUParticles3D; var nevoa: CPUParticles3D; var pocas: Array[MeshInstance3D]=[]; var poca_i:=0; var trancos:={}
var chegando:={}; var zoom:=0.0
var medidas:={}; var golpe_dele:={}; var sincronia: Array=[]; var ocioso:=0.0; var levantando:=false
var arrasto:=0.0; var levante:="luta/levantar"; var forcar_dele:=""; var tocadores:={}; var chute_i:=0; var recebidos: Array[float]=[]; var relogio:=0.0
const PARADO:="luta/male_locomotion__idle"
const ANDANDO:="luta/male_locomotion__walking"
const DE_COSTAS:="luta/walking_backwards"
const CORRENDO:="luta/male_locomotion__standard_run"
const VEL_CLIPE:=1.45; const VEL_CLIPE_CORRIDA:=4.2   # m/s em que cada clipe anda sem patinar
var barras: Array[ColorRect]=[]; var eventos: Array[String]=[]
var pasta:=""

func _ready() -> void:
 var args:=OS.get_cmdline_user_args()
 if "teste" in args: pasta=args[args.find("teste")+1]; esperto=false; escalar=false
 game=load("res://capitulo1/main.tscn").instantiate(); add_child(game)
 game.qa_mode=true
 game.begin(); game.end_intro()
 game.set_process(false); game.set_physics_process(false)
 game.hud.visible=false
 var s=game.school
 x_min=s.cel(COLUNAS.x,LINHA).x; x_max=s.cel(COLUNAS.y,LINHA).x; z=s.cel(COLUNAS.x,LINHA).z
 miguel=game.player; cultista=game.enemies[0]
 for e in game.enemies:
  if e!=cultista: e.visible=false; e.collision_layer=0; e.position.y=-50
 # A luta tem o próprio tocador de animação: o do jogo 3D atrasava a troca de clipe e o punho
 # ainda estava armando no instante do impacto (medido em 05/12).
 for q in [miguel,cultista]:
  q.motion.tree.active=false
  var ap:=AnimationPlayer.new(); q.model.add_child(ap); ap.root_node=ap.get_path_to(q.model)
  ap.add_animation_library("luta",LUTA); ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  tocadores[q]=ap
 base_modelo=miguel.model.position.y
 # cada um na pose em que luta (o Miguel agachado na guarda, o outro em pé)
 razao=float(_calibrar(cultista,PARADO,"Head",0.0).altura)/float(_calibrar(miguel,"luta/guarda","Head",0.0).altura)
 alcance_montado=_calibrar(miguel,"luta/montado_d_a","RightHand",.17).alcance
 for nome in SOCOS:
  var g: Dictionary=SOCOS[nome]
  medidas[nome]=_hits(g).map(func(h): return _calibrar(miguel,g.clipe,h[1],h[0]))
 for nome in DELE: medidas[nome]=_calibrar(cultista,DELE[nome].clipe,DELE[nome].osso,DELE[nome].contato)
 miguel.position=s.cel(56,LINHA,.05); cultista.position=s.cel(59,LINHA,.05)   # à esquerda da árvore (65,24)
 miguel.state="idle"; guardar(); parar(cultista)
 if cultista.warning: cultista.warning.visible=false
 game.low_camera.fov=38.0
 # No escuro o golpe não se lê (capturas de 05/12).
 game.brilho=1.8; game.aplicar_brilho()
 luz=OmniLight3D.new(); luz.light_color=Color(.78,.84,1.0); luz.light_energy=2.2; luz.omni_range=7.0
 game.add_child(luz)
 _criar_fagulha()
 _barras()
 efeitos=Impacto.new(); efeitos.ligado_lento=pasta==""; add_child(efeitos)     # no teste, sem câmera lenta
 contador=ComboUI.new(); barras[0].get_parent().get_parent().add_child(contador)
 contador.get_parent().move_child(contador,0)               # o sangue da tela fica por baixo da barra de vida
 _medir_montada()
 for e in [sangue_leve,sangue_forte,nevoa]:
  if e: e.restart(); e.emitting=false
 var ajuda:=Label.new(); ajuda.text="J soco   I chute   L agarrar   K defesa   A/D andar   Shift correr"
 ajuda.position=Vector2(24,get_viewport().get_visible_rect().size.y-58); ajuda.modulate=Color(1,1,1,.6)
 barras[0].get_parent().get_parent().add_child(ajuda)
 _camera()

## Vida dos dois, simples: Miguel à esquerda, cultista à direita.
## Ensaia a derrubada uma vez, invisível, para saber quanto falta para o punho chegar no rosto DESTE inimigo.
func _medir_montada() -> void:
 PAR=PARES["longa"]; falta_montada=0.0
 miguel.position=game.school.cel(58,LINHA,.05); cultista.position=miguel.position+Vector3(par_dist,0,0)
 agarrar()
 for i in 400:
  if par.is_empty() or par.fase==1: break
  _tick_par(1.0/60.0)
 anim(miguel,0.0); anim(cultista,0.0)
 falta_montada=clampf(absf(cultista.bone_point("Head").x-miguel.position.x)-alcance_montado,0.0,1.2)
 _recomecar(); eventos.clear()

func _barras() -> void:
 var capa:=CanvasLayer.new(); capa.layer=20; add_child(capa)
 for i in 2:
  var fundo:=ColorRect.new(); fundo.color=Color(0,0,0,.6); fundo.size=Vector2(304,18)
  fundo.position=Vector2(24 if i==0 else get_viewport().get_visible_rect().size.x-328,24); capa.add_child(fundo)
  var b:=ColorRect.new(); b.color=Color(.35,.8,.45) if i==0 else Color(.8,.22,.2); b.position=Vector2(2,2); b.size=Vector2(300,14)
  fundo.add_child(b); barras.append(b)
  if i==1: fundo.visible=false               # o cultista não tem barra: apanhar na cabeça é que derruba

func _camera() -> void:
 var c: Camera3D=game.low_camera
 var meio: float=miguel.position.x+clampf((cultista.position.x-miguel.position.x)*.5,-1.8,1.8)
 var alvo:=Vector3(meio,1.05,z)
 luz.global_position=alvo+Vector3(0,1.3,1.8)
 c.fov=38.0-3.5*zoom
 var abalo:=Vector3(randf()-.5,randf()-.5,0)*tremor*.12
 c.global_position=alvo+Vector3(0,.45,CAM_DIST)+abalo; c.look_at(alvo+abalo,Vector3.UP)
 if efeitos: efeitos.aplicar(c)

## "luta/jab" → "jab" (nome dentro da biblioteca).
func corte(clipe: String) -> String: return clipe.trim_prefix("luta/")

## Toca um golpe/reação do começo, com passagem curta.
func tocar(quem: CharacterBody3D,clipe: String,ritmo:=1.0,mistura:=MISTURA) -> void:
 var ap: AnimationPlayer=tocadores[quem]
 if ap.current_animation==clipe: ap.stop(true)
 ap.speed_scale=1.0
 ap.play(clipe,mistura,ritmo)
 ultimo.erase(quem)

## Movimento contínuo (parado, andando): não reinicia se já estiver tocando.
func mover(quem: CharacterBody3D,clipe: String,ritmo:=1.0) -> void:
 var ap: AnimationPlayer=tocadores[quem]
 # play() repetido a cada quadro engolia a passagem desde o clipe anterior (salto de até 40°)
 if ap.current_animation!=clipe: ap.play(clipe,.18)
 ap.speed_scale=ritmo

func parar(quem: CharacterBody3D) -> void: mover(quem,PARADO)

const RETOS:=Dados.RETOS
const UPPERS:=Dados.UPPERS
func _reacao(zona: String,dano: float,nome: String,osso: String,vitima: CharacterBody3D,atacante: CharacterBody3D) -> String:
 var forca:=0 if dano<10.0 else (1 if dano<16.0 else 2)        # leve, média, pesada
 var mao:="left" if osso.begins_with("Left") else "right"
 var chute: bool=osso.ends_with("Toes") or osso.ends_with("Foot")
 var reto: bool=nome in RETOS; var upper: bool=nome in UPPERS
 var tipo: String="straight" if reto else mao                    # "from a left/right/straight punch"
 var r:=""
 reac_i+=1
 if _de_costas(vitima,atacante):
  r="large_hit_reaction_from_the_back" if forca==2 else "small_hit_reaction_from_the_back"
 elif zona=="Head":
  if upper: r="receive_an_uppercut_punch_to_the_face"
  elif chute: r="large_hit_reaction_from_the_front" if forca==2 else "receiving_a_medium_hit_to_the_head_from_a_straight_punch"
  elif forca==0: r="receiving_a_light_hit_to_the_head_from_a_right_punch" if tipo!="left" else "receiving_a_light_hit_from_a_left_punch"
  elif forca==1: r="receiving_a_medium_hit_to_the_head_from_a_%s_punch"%tipo
  else: r="receiving_a_big_hit_to_the_head_from_a_%s_punch"%tipo
 elif zona=="Spine":                                              # fígado e rins
  r=["receiving_a_hit_in_the_ribs","receiving_a_hit_in_the_ribs","receiving_a_big_hit_in_the_kidneys"][forca]
 elif zona in ["LeftUpperLeg","LeftLowerLeg","LeftFoot"]:         # chute baixo na perna
  r="male_reaction_hit_on_the_%s_side"%mao
 elif upper: r="receiving_a_body_hit_by_a_right_uppercut"
 elif chute: r=["receiving_a_hit_in_the_stomach","receiving_a_hit_in_the_ribs","receiving_a_big_hit_in_the_ribs"][forca]
 elif reto:
  if forca==0: r="small_hit_reaction_from_the_front" if reac_i%2==0 else "receive_punch_to_the_body"
  elif forca==1: r="receiving_a_hit_to_the_body_by_a_straight"
  else: r="receiving_a_big_hit_from_a_%s_punch"%mao
 else:
  r=["receiving_a_light_hit_from_a_%s_punch","receiving_a_medium_hit_from_a_%s_punch","receiving_a_big_hit_from_a_%s_punch"][forca]%mao
 # No Miguel, de costas para a câmera, as reações grandes o dobravam ao meio (cabeça a 77 cm do chão).
 if vitima==miguel: r=r.replace("receiving_a_big_hit_from_a_","receiving_a_medium_hit_from_a_").replace("receiving_a_big_hit_to_the_head_","receiving_a_medium_hit_to_the_head_")
 return "luta/r_"+r

## Pegou pelas costas: quem apanha está olhando para o lado contrário de quem bateu.
func _de_costas(vitima: CharacterBody3D,atacante: CharacterBody3D) -> bool:
 var f: Vector3=vitima.model.global_transform.basis.z
 return f.x*(atacante.position.x-vitima.position.x)<-.05

func anim(quem: CharacterBody3D,dt: float) -> void:
 tocadores[quem].advance(dt)
 _andar_junto(quem)
 if quem.warning: quem.warning.visible=quem.state=="windup" and not quem.down; quem.warning.text="!"

## Avanço do próprio clipe (m para a frente) no instante s.
func _avanco(clipe: String,s: float) -> float:
 var v: PackedVector2Array=LUTA.get_animation(corte(clipe)).get_meta("viagem",PackedVector2Array())
 if v.is_empty(): return 0.0
 var k:=clampf(s*30.0,0.0,v.size()-1.0); var i:=int(k)
 return lerpf(v[i].y,v[mini(i+1,v.size()-1)].y,k-i)

## Passos de dentro do golpe: o corpo anda o que o clipe anda, para o pé não patinar.
func _andar_junto(quem: CharacterBody3D) -> void:
 var clipe: String=tocadores[quem].current_animation
 var fator: float=0.0
 if quem==miguel and not golpe.is_empty() and clipe==golpe.clipe: fator=0.0 if golpe.has("voo") else golpe.fator     # em voo quem move é _voar
 elif quem==cultista and ataque>=0.0 and soco_dele>0.0 and clipe==golpe_dele.clipe: fator=golpe_dele.fator
 elif quem==miguel and esquiva>0.0 and clipe.begins_with("luta/esquiva"): fator=1.0
 elif not par.is_empty() and ((quem==miguel and clipe==PAR.a) or (quem==cultista and clipe==PAR.v)): fator=(float(par.fa) if par.t<float(par.ate) else 1.0) if quem==miguel else 1.0
 if fator<=0.0: ultimo.erase(quem); return
 var s: float=tocadores[quem].current_animation_position
 var antes: float=ultimo.get(quem,0.0); ultimo[quem]=s
 var d: float=(_avanco(clipe,s)-_avanco(clipe,antes))*fator
 var outro: CharacterBody3D=cultista if quem==miguel else miguel
 var ate: float=outro.position.x-quem.position.x
 var frente: float=signf(ate) if ate!=0.0 else 1.0
 if not par.is_empty(): frente=float(par.sentido)*(1.0 if quem==miguel else -1.0)
 if d>0.0 and not outro.down and par.is_empty(): d=minf(d,maxf(0.0,absf(ate)-COLADO))
 quem.position.x=clampf(quem.position.x+frente*d,x_min,x_max)

## Quanto do avanço do clipe usar: só o que couber entre a distância de agora e a do contato.
func _fator(quem: CharacterBody3D,alvo: CharacterBody3D,clipe: String,contato: float,ideal: float) -> float:
 var total:=_avanco(clipe,contato)
 if total<.08: return 1.0
 return clampf((absf(alvo.position.x-quem.position.x)-ideal)/total,0.0,1.0)

## Mira: o corpo gira aos poucos até o membro apontar para o alvo no contato e volta aos poucos.
## pontos = [[instante, ângulo], ...] em segundos de jogo.
func _mira(pontos: Array,s: float,fim: float,de:=0.0) -> float:
 var t0:=0.0; var a0:=de
 for p in pontos:
  if s<p[0]: return lerp_angle(a0,p[1],smoothstep(t0,p[0],s))
  t0=p[0]; a0=p[1]
 return lerp_angle(a0,0.0,smoothstep(t0,fim,s))

## Quem apanha recua deslizando um pouco e pisca claro. O corpo não é mais inclinado pelo código: a
## reação é a da animação (inclinar o boneco inteiro tirava os pés do chão). recuo em metros.
const VOLTA:=.40                  # s do recuo
func tranco(quem: CharacterBody3D,forca: float,recuo: float,para: float,_piscar:=true) -> void:
 trancos[quem]={"t":0.0,"f":forca,"v":para*minf(recuo,RECUO_EM_PE)*9.0}

func _tick_trancos(dt: float) -> void:
 for q in trancos.keys():
  var r: Dictionary=trancos[q]; r.t+=dt
  q.position.x=clampf(q.position.x+r.v*dt,x_min,x_max); r.v*=exp(-9.0*dt)
  if r.t>=VOLTA: trancos.erase(q)

func _sem_tranco(quem: CharacterBody3D) -> void:
 trancos.erase(quem)

## Lasca de impacto no ponto do contato.
## Sangue no lugar da faísca: esguicho de gotas que seguem a direção do golpe, névoa curta e, nos golpes
## fortes e nos socos no chão, poças que ficam no piso e somem devagar. Tudo é criado e usado uma vez no
## começo (compilar material no meio da luta travava o jogo) e depois só reaproveitado.
func faisca(ponto: Vector3,forte: bool,lado:=1.0) -> void:
 if sangue_leve==null: return
 var e: CPUParticles3D=sangue_forte if forte else sangue_leve
 e.global_position=ponto+Vector3(0,0,.12); e.direction=Vector3(lado,.45,.15); e.restart(); e.emitting=true
 nevoa.global_position=ponto+Vector3(lado*.08,0,.15); nevoa.direction=Vector3(lado,.2,0); nevoa.restart(); nevoa.emitting=true
 if forte or cultista.down: _poca(Vector3(ponto.x+lado*randf_range(.15,.7),0.0,randf_range(-.2,.2)),1.0 if forte else .6)

func _poca(onde: Vector3,tam: float) -> void:
 var m: MeshInstance3D=pocas[poca_i%pocas.size()]; poca_i+=1
 m.global_position=Vector3(onde.x,.013,onde.z); m.rotation=Vector3(-PI/2,0,randf()*TAU); m.scale=Vector3.ONE*tam*randf_range(.7,1.3)
 var mat: StandardMaterial3D=m.material_override; mat.albedo_color=Color(.6,.04,.05,.85)
 m.visible=true
 var tw:=create_tween(); tw.tween_interval(5.0); tw.tween_property(mat,"albedo_color:a",0.0,3.0); tw.tween_callback(func(): m.visible=false)

func _emissor(qtd: int,vida: float,tam: float,vmin: float,vmax: float,grav: float,abre: float,cor: Color) -> CPUParticles3D:
 var c:=CPUParticles3D.new(); c.one_shot=true; c.explosiveness=.9; c.amount=qtd; c.lifetime=vida; c.local_coords=false
 var q:=QuadMesh.new(); q.size=Vector2(tam,tam)
 var m:=StandardMaterial3D.new(); m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo=true; q.material=m; c.mesh=q
 var g:=Gradient.new(); g.set_color(0,cor); g.set_color(1,Color(cor.r*.45,cor.g,cor.b,0.0)); c.color_ramp=g
 c.spread=abre; c.initial_velocity_min=vmin; c.initial_velocity_max=vmax; c.gravity=Vector3(0,-grav,0)
 c.scale_amount_min=.5; c.scale_amount_max=1.5
 var curva:=Curve.new(); curva.add_point(Vector2(0,1)); curva.add_point(Vector2(1,.35)); c.scale_amount_curve=curva
 game.add_child(c); c.global_position=miguel.global_position+Vector3(0,1,0); c.emitting=true
 return c

func _criar_fagulha() -> void:
 sangue_leve=_emissor(12,.5,.045,1.5,3.2,9.0,38.0,Color(.55,.02,.03,1.0))
 sangue_forte=_emissor(30,.65,.05,2.2,5.2,9.0,52.0,Color(.5,.01,.02,1.0))
 nevoa=_emissor(5,.22,.14,.3,1.0,0.0,60.0,Color(.5,.03,.04,.35))
 for i in 12:
  var m:=MeshInstance3D.new(); var q:=QuadMesh.new(); q.size=Vector2(.35,.35); m.mesh=q
  var mat:=StandardMaterial3D.new(); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color=Color(.6,.04,.05,.85)
  m.material_override=mat; m.visible=true; m.scale=Vector3.ONE*.001; game.add_child(m); m.global_position=miguel.global_position+Vector3(0,.05,0); pocas.append(m)
 get_tree().create_timer(.3).timeout.connect(func(): for m in pocas: m.visible=false)

## Parado: postura de luta perto do cultista, normal longe.
func guardar() -> void:
 if miguel.health<FERIDO_ABAIXO: mover(miguel,"luta/male_injured__injured_idle")
 else: mover(miguel,"luta/guarda" if absf(cultista.position.x-miguel.position.x)<PERTO else PARADO)

## Mede, no próprio boneco, onde o membro está no instante do contato: alcance horizontal a partir
## do eixo do corpo, ângulo em relação à frente e altura. Assim o giro e a distância saem certos.
func _calibrar(quem: CharacterBody3D,clipe: String,osso: String,quando: float) -> Dictionary:
 var yaw: float=quem.model.rotation.y; quem.model.rotation.y=0.0
 var ap:=AnimationPlayer.new(); quem.model.add_child(ap); ap.root_node=ap.get_path_to(quem.model)
 ap.add_animation_library("luta",LUTA); ap.play(clipe); ap.seek(quando,true)
 var d: Vector3=quem.bone_point(osso)-quem.global_position
 var de: Vector3=quem.bone_point(_raiz_do_membro(osso))-quem.global_position if _raiz_do_membro(osso)!="" else d
 ap.free(); quem.model.rotation.y=yaw
 return {"alcance":Vector2(d.x,d.z).length(),"angulo":atan2(d.x,d.z),"altura":d.y,"osso":osso,"raio":.19 if osso=="Head" else 0.0,"raiz":de,"ponta":d}

## Que osso gira para levar este membro mais alto ou mais baixo.
func _raiz_do_membro(osso: String) -> String:
 var lado:="Left" if osso.begins_with("Left") else ("Right" if osso.begins_with("Right") else "")
 if lado=="": return ""
 return lado+("UpperLeg" if osso.ends_with("Toes") or osso.ends_with("Foot") or osso.ends_with("LowerLeg") else "UpperArm")

## Medida do golpe contra ESTE inimigo: altura nova e o alcance que sobra com o membro inclinado.
func _adaptar(m: Dictionary) -> Dictionary:
 if absf(razao-1.0)<.04 or _raiz_do_membro(m.osso)=="": return m
 var r:=m.duplicate()
 var quero: float=float(m.altura)*razao                      # a mesma parte do corpo, no tamanho dele
 var v: Vector3=m.ponta-m.raiz
 var tam:=v.length()
 var estica: float=clampf(quero-(m.raiz.y+tam*.93),0.0,PONTA_DE_PE)
 var dy: float=clampf(quero-estica-m.raiz.y,-tam*.93,tam*.93)
 var horizontal:=Vector2(v.x,v.z).length()
 r.altura=m.raiz.y+dy+estica
 r.alcance=maxf(0.0,float(m.alcance)-(horizontal-sqrt(maxf(0.0,tam*tam-dy*dy))))
 r.sobe=dy-v.y; r.estica=estica
 return r

## Perto do contato, gira o ombro (ou o quadril) para o punho (ou pé) ir na altura certa, e estica o corpo.
func _mirar_altura(dt: float) -> void:
 var m: Dictionary=golpe.m
 var tc: float=float(golpe.lista[mini(golpe.i,golpe.lista.size()-1)][0])/golpe.ritmo
 var peso: float=smoothstep(tc-.24,tc-.03,t_golpe)*(1.0-smoothstep(tc+.08,tc+.32,t_golpe))
 miguel.model.position.y=base_modelo+float(m.get("estica",0.0))*peso
 if peso<=.001 or not m.has("sobe"): return
 var sk: Skeleton3D=miguel.model.find_children("*","Skeleton3D",true,false)[0]
 var i:=sk.find_bone(_raiz_do_membro(m.osso))
 var v: Vector3=miguel.bone_point(m.osso)-miguel.bone_point(_raiz_do_membro(m.osso))
 var tam:=v.length(); var dy: float=clampf(v.y+float(m.sobe),-tam*.95,tam*.95)
 var h:=Vector2(v.x,v.z).normalized()*sqrt(maxf(0.0,tam*tam-dy*dy))
 var giro_q:=Quaternion.IDENTITY.slerp(Quaternion(v.normalized(),Vector3(h.x,dy,h.y).normalized()),peso)
 var eixos: Basis=sk.global_transform.basis.orthonormalized()
 var no_esqueleto: Basis=eixos.inverse()*Basis(giro_q)*eixos
 var pai:=sk.get_bone_parent(i)
 var novo: Basis=no_esqueleto*sk.get_bone_global_pose(i).basis.orthonormalized()
 sk.set_bone_pose_rotation(i,(sk.get_bone_global_pose(pai).basis.orthonormalized().inverse()*novo).get_rotation_quaternion())

## Instantes de contato de um golpe: [[segundos, osso], ...].
func _hits(g: Dictionary) -> Array:
 return g.hits if g.has("hits") else [[g.contato,g.osso]]

## Parte do corpo do alvo mais perto da altura do golpe.
func _zona(alvo: CharacterBody3D,altura: float) -> String:
 var melhor:="UpperChest"; var erro:=INF
 for z_nome in ZONAS:
  if z_nome in ["LeftUpperLeg","LeftLowerLeg","LeftFoot"] and altura>.6: continue    # perna só para golpe baixo (chute na canela/coxa)
  var e: float=absf(alvo.bone_point(z_nome).y-alvo.global_position.y-altura)
  if e<erro: erro=e; melhor=z_nome
 return melhor

## Distância entre os corpos em que o membro encosta na parte escolhida, do jeito que ela está agora.
func _ideal(quem: CharacterBody3D,alvo: CharacterBody3D,m: Dictionary,zona: String) -> float:
 var lado:=signf(alvo.position.x-quem.position.x)
 return float(m.alcance)+float(m.get("raio",0.0))+float(ZONAS[zona])-(alvo.bone_point(zona).x-alvo.global_position.x)*lado

## No instante do contato: quanto falta entre o membro e a superfície do alvo (m; + = não chegou).
func _folga(quem: CharacterBody3D,alvo: CharacterBody3D,m: Dictionary,zona: String) -> float:
 var lado:=signf(alvo.position.x-quem.position.x)
 return (alvo.bone_point(zona).x-quem.bone_point(m.osso).x)*lado-float(ZONAS[zona])-float(m.get("raio",0.0))

## Encosta o membro no alvo (acerto fino no instante do contato) e devolve o ponto do contato.
## Retorna Vector3.INF se passou longe demais.
func _encostar(quem: CharacterBody3D,alvo: CharacterBody3D,m: Dictionary,zona: String,nome: String,maximo:=ENCOSTA) -> Vector3:
 var f:=_folga(quem,alvo,m,zona)
 if absf(f)>maximo: return Vector3.INF

 var ponto: Vector3=quem.bone_point(m.osso)
 sincronia.append({"nome":nome,"zona":zona,"folga":_folga(quem,alvo,m,zona),"altura":absf(ponto.y-alvo.bone_point(zona).y)})
 return ponto

## Acerto fino da distância durante o golpe (a aproximação de verdade é com passos, antes).
func _ajustar(quem: CharacterBody3D,alvo: CharacterBody3D,ideal: float,dt: float,corrige:=CORRIGE,longe:=1.1) -> void:
 var d: float=alvo.position.x-quem.position.x
 if absf(d)>ideal+longe: return
 var v:=clampf((d-signf(d)*ideal)*10.0,-corrige,corrige)
 quem.position.x=clampf(quem.position.x+v*dt,x_min,x_max)

## Estilo GTA: se o alvo está um pouco longe (ou colado), dá os passos andando e só então ataca.
func _chegar(acao: String,ideal: float) -> bool:
 var d: float=absf(cultista.position.x-miguel.position.x)
 if caido>0.0 or d>PASSOS or (d<=ideal+JUSTO and d>=ideal-JUSTO*1.6): return false
 _mudar(Estado.CHEGANDO); chegando={"acao":acao,"ideal":ideal,"t":0.0}
 return true

func _tick_chegando(dt: float) -> void:
 chegando.t+=dt
 var d: float=cultista.position.x-miguel.position.x
 var falta: float=absf(d)-chegando.ideal
 if absf(falta)<=JUSTO or chegando.t>.45 or caido>0.0:
  var acao: String=chegando.acao; _mudar(Estado.LIVRE); miguel.velocity.x=0.0
  _iniciar(acao)
  return
 miguel.face(cultista.position,minf(1.0,dt*.6))
 var v: float=signf(d)*signf(falta)*minf(VEL_PASSO,absf(falta)*12.0+.8)
 miguel.velocity.x=v; miguel.velocity.z=0.0; miguel._slide(dt)
 mover(miguel,ANDANDO if falta>0.0 else DE_COSTAS,absf(v)/VEL_CLIPE)
 anim(miguel,dt)

## Pede um soco: começa já, ou fica guardado para emendar no fim do atual.
func socar(nome: String) -> void:
 if not par.is_empty():
  if nome in ["rapido","forte"]: _soco_montado()
  return
 if morto>0.0: return
 # Buffer de comando (padrão de jogo de luta): apertou durante um golpe ou apanhando, sai assim que puder.
 if ferido>0.0 or tropeco>0.0 or not golpe.is_empty() or not chegando.is_empty():
  proximo=nome; proximo_t=BUFFER
  return
 # contexto: cultista no chão → socos nele; correndo → pula em cima
 if absf(vel_x)>2.6 and nome=="forte": nome="voadora"
 if nome=="forte": nome=_chute_da_vez()

 if nome=="rapido":
  nome=_soco_da_vez()
 var m: Dictionary=_adaptar(medidas[nome][0])
 var zona: String=SOCOS[nome].get("zona",_zona(cultista,m.altura))
 var ideal:=_ideal(miguel,cultista,m,zona)
 var passada: float=maxf(0.0,_avanco(SOCOS[nome].clipe,_hits(SOCOS[nome])[0][0]))
 # dentro da faixa "parado no lugar certo … a uma passada dele", o próprio golpe resolve
 var d: float=absf(cultista.position.x-miguel.position.x)
 var na_faixa: bool=d>=ideal-.25 and d<=ideal+passada+.45
 if SOCOS[nome].has("longe") or na_faixa or not _chegar(nome,ideal+passada*.5): _iniciar(nome)

## Nível de violência agora (0 a 3), pelo tamanho do combo.
func _nivel() -> int:
 var n:=0
 for i in NIVEIS.size():
  if sequencia>=int(NIVEIS[i].de): n=i
 return n

func _soco_da_vez() -> String:
 if ocioso>1.2: combo=0
 var lista: Array=NIVEIS[_nivel()].socos if escalar else COMBO
 var nome: String=lista[combo%lista.size()]; combo+=1
 return nome

func _chute_da_vez() -> String:
 var lista: Array=NIVEIS[_nivel()].chutes if escalar else CHUTES
 var nome: String=lista[chute_i%lista.size()]; chute_i+=1
 return nome

## Um golpe seu pegou: o combo cresce.
func _somar_combo() -> void:
 sequencia+=1; seq_t=COMBO_SOME
 if contador: contador.acertou(sequencia,_nivel(),String(NIVEIS[_nivel()].nome))

## Apanhar derruba o combo uns degraus, não tudo.
func _apanhou_no_combo() -> void:
 sequencia=maxi(0,sequencia-COMBO_APANHOU)
 if sequencia==0: _zerar_combo()
 elif contador: contador.golpes=sequencia; contador.nivel=_nivel(); contador.nome=String(NIVEIS[_nivel()].nome)

func _zerar_combo() -> void:
 sequencia=0; seq_t=0.0
 if contador: contador.zerar()

func _iniciar(nome: String) -> void:
 _talvez_bloquear(nome)
 _mudar(Estado.GOLPE)
 golpe=SOCOS[nome].duplicate(); golpe.merge(Dados.tempo(golpe.dano))
 if escalar:                                                 # combo baixo: mais lento e fraco; alto: rápido e brutal
  golpe.dano*=float(NIVEIS[_nivel()].dano); golpe.ritmo*=float(NIVEIS[_nivel()].ritmo)
 golpe.nome=nome; t_golpe=0.0; ocioso=0.0
 golpe.lista=_hits(golpe); golpe.i=0; golpe.m=_adaptar(medidas[nome][0])
 golpe.zona=golpe.get("zona",_zona(cultista,golpe.m.altura))
 # a mira parte de como o corpo está virado agora (golpe emendado não volta de um salto)
 var rumo: Vector3=cultista.position-miguel.position
 golpe.de=angle_difference(atan2(rumo.x,rumo.z),miguel.model.rotation.y)
 miguel.state="attack"; miguel.strike_yaw_bias=golpe.de
 miguel.face(cultista.position,1.0)
 golpe.miras=[]
 for i in golpe.lista.size(): golpe.miras.append([golpe.lista[i][0]/golpe.ritmo,-medidas[nome][i].angulo])
 golpe.fator=_fator(miguel,cultista,golpe.clipe,golpe.lista[0][0],_ideal(miguel,cultista,golpe.m,golpe.zona))
 tocar(miguel,golpe.clipe,golpe.ritmo)
 duracao=LUTA.get_animation(corte(golpe.clipe)).length/golpe.ritmo-SOBRA
 # Golpe emendado entra já armando: o clipe começa parado em guarda, e esperar isso quebrava a sequência.
 if emendando:
  var pula: float=maxf(0.0,float(golpe.lista[0][0])-(.38 if String(golpe.osso).ends_with("Toes") else .26))
  if pula>0.0:
   tocadores[miguel].seek(pula,false); t_golpe=pula/golpe.ritmo; ultimo[miguel]=pula

## Voadora com impulso de verdade: sai na velocidade da corrida para o pé chegar no alvo bem na hora,
## bate, perde força no choque (se errar, passa direto) e cai deslizando. A altura vem do próprio clipe.
func _voar(dt: float) -> void:
 if not golpe.has("vx"): golpe.vx=4.0; golpe.sentido=signf(cultista.position.x-miguel.position.x)
 var tc: float=float(golpe.contato)/golpe.ritmo
 if t_golpe<tc:
  var falta: float=(cultista.position.x-miguel.position.x)*golpe.sentido-_ideal(miguel,cultista,golpe.m,golpe.zona)
  golpe.vx=clampf(falta/maxf(.05,tc-t_golpe),-2.2,6.5)      # perto demais: pula um pouco para trás, para o pé chegar certo
 elif t_golpe<tc+.3:                                        # ainda no ar
  golpe.vx=move_toward(golpe.vx,1.1 if golpe.has("pegou") else 3.8,30.0*dt)
 else: golpe.vx*=exp(-7.0*dt)                               # pé no chão: desliza e para
 var x: float=miguel.position.x+golpe.sentido*golpe.vx*dt
 if dele!=Inimigo.CAIDO and dele!=Inimigo.NOCAUTEADO and (cultista.position.x-x)*golpe.sentido<.55: x=cultista.position.x-golpe.sentido*.55
 miguel.position.x=clampf(x,x_min,x_max)

## Com a guarda dele levantada, o golpe bate nos braços, que ficam à frente do alvo.
func _folga_guarda() -> float: return .35 if dele==Inimigo.BLOQUEANDO else 0.0

func _tick_golpe(dt: float) -> void:
 t_golpe+=dt
 var n: int=golpe.lista.size()
 var tc: float=float(golpe.lista[mini(golpe.i,n-1)][0])/golpe.ritmo
 var alcanca: bool=caido<=0.0 and dele!=Inimigo.NOCAUTEADO                  # com ele caído o golpe passa por cima
 if golpe.i==0 and not SOCOS[golpe.nome].has("zona") and t_golpe<tc: golpe.zona=_zona(cultista,golpe.m.altura)   # a parte mais perto da mão agora (dobrado, a cabeça desce)
 if golpe.has("voo"): _voar(dt)
 elif golpe.i<n and alcanca:
  var resta: float=(_avanco(golpe.clipe,tc*golpe.ritmo)-_avanco(golpe.clipe,t_golpe*golpe.ritmo))*golpe.fator
  _ajustar(miguel,cultista,_ideal(miguel,cultista,golpe.m,golpe.zona)+maxf(0.0,resta),dt,golpe.get("corrige",CORRIGE),golpe.get("longe",1.1))
 miguel.strike_yaw_bias=_mira(golpe.miras,t_golpe,duracao,golpe.de)
 miguel.face(cultista.position,1.0); miguel.move_toward(miguel.position,0.0,dt)
 anim(miguel,dt)
 _mirar_altura(dt)
 # Hitbox: o golpe vale em qualquer instante da janela em volta do contato em que a mão encosta no alvo
 # (antes só valia num quadro, e o alvo se mexendo errava por centímetros).
 if golpe.i<n and t_golpe>=tc-golpe.ativo:
  var feito:=false
  if alcanca:
   var f:=absf(_folga(miguel,cultista,golpe.m,golpe.zona))
   # mirando alto, o membro ainda subindo não vale: só conta já perto da altura certa (ou no instante do contato)
   var na_altura: bool=not golpe.m.has("sobe") or t_golpe>=tc-.02 or absf(miguel.bone_point(golpe.m.osso).y-miguel.global_position.y-float(golpe.m.altura))<.14
   if not na_altura: f+=.5
   if f<golpe.get("melhor",9.0): golpe.melhor=f; golpe.melhor_ponto=miguel.bone_point(golpe.m.osso); golpe.melhor_zona=golpe.zona
   if f<=TOQUE:                                          # encostou: vale na hora
    var ponto:=_encostar(miguel,cultista,golpe.m,golpe.zona,golpe.nome,ENCOSTA)
    if ponto!=Vector3.INF: _acertar(ponto); feito=true
  if not feito and t_golpe>=tc+golpe.ativo:
   if alcanca and golpe.get("melhor",9.0)<=ENCOSTA+_folga_guarda():      # passou perto: vale o ponto mais perto da janela
    sincronia.append({"nome":golpe.nome,"zona":golpe.melhor_zona,"folga":golpe.melhor,"altura":absf(golpe.melhor_ponto.y-cultista.bone_point(golpe.melhor_zona).y)})
    _acertar(golpe.melhor_ponto); feito=true
  if feito or t_golpe>=tc+golpe.ativo:
   golpe.erase("melhor")
   golpe.i+=1
   if golpe.i<n:
    golpe.m=_adaptar(medidas[golpe.nome][golpe.i]); golpe.zona=SOCOS[golpe.nome].get("zona",_zona(cultista,golpe.m.altura))
 var fim_golpes: float=float(golpe.lista[n-1][0])/golpe.ritmo
 if t_golpe>=duracao or (proximo!="" and golpe.i>=n and t_golpe>=fim_golpes+golpe.cancela):
  _mudar(Estado.LIVRE)
  if proximo!="": var p:=proximo; proximo=""; emendando=true; socar(p); emendando=false
  else: guardar()

func _acertar(ponto: Vector3) -> void:
 acertos.append(golpe.nome); golpe.pegou=true
 if dele==Inimigo.BLOQUEANDO:
  if golpe.dano<16.0:                                       # golpe leve ou médio: a guarda segura
   eventos.append("ele_bloqueou"); seq_t=COMBO_SOME if sequencia>0 else 0.0; cultista.health=maxf(1.0,cultista.health-golpe.dano*NO_BLOQUEIO); tremor=.3    # na guarda não morre: senão ficava de pé sem vida
   game.sound.emit_at("impacto_madeira",ponto)
   tranco(cultista,.25,.15,signf(cultista.position.x-miguel.position.x),false)
   return
  eventos.append("quebrou_guarda")                          # golpe pesado passa por cima
 if abertura>0.0: golpe.dano*=CONTRA; abertura=0.0; eventos.append("contra")
 var pesado: bool=golpe.dano>=16.0
 _somar_combo()
 # Na cabeça = o ponto onde o punho ou o pé encostou está mesmo na altura da cabeça dele agora.
 if ponto.y>=cultista.bone_point("Head").y-QUEIXO*razao:
  golpe.zona="Head"; cabeca+=golpe.dano; eventos.append("na_cabeca")
 elif golpe.zona=="Head": golpe.zona="UpperChest"
 tremor=1.0 if pesado else .6
 game.sound.emit_at("impacto_corpo",ponto,3.0)
 var peso: float=[1.0,1.0,1.45,2.4][_nivel()] if escalar else 1.0
 efeitos.bater(clampf(golpe.dano/26.0,.35,1.0),1.0 if String(golpe.m.osso).begins_with("Left") else -1.0,ponto.y>=cultista.bone_point("Head").y-QUEIXO*razao,peso)
 if peso>2.0:                                              # CARNIFICINA: o golpe para um instante, joga longe e estoura sangue
  efeitos.congelar(); tremor=1.9; zoom=1.4; golpe.empurra*=1.8
  faisca(ponto+Vector3(0,.07,0),true,signf(cultista.position.x-miguel.position.x)); faisca(ponto-Vector3(0,.09,0),true,signf(cultista.position.x-miguel.position.x))
 faisca(ponto,pesado,signf(cultista.position.x-miguel.position.x)); zoom=1.0 if pesado else .45
 cultista.health-=golpe.dano
 var para:=signf(cultista.position.x-miguel.position.x)
 tranco(cultista,clampf(golpe.dano/26.0,.35,1.0),golpe.empurra,para)
 recebidos.append(relogio); recebidos=recebidos.filter(func(t): return relogio-t<JANELA_TONTO)
 if cabeca>=CABECA_MAX: _nocautear()
 elif golpe.has("derruba"): _derrubar(golpe.derruba,4.4)     # tempo para pular em cima antes de levantar
 elif recebidos.size()>=TONTO_APOS:
  recebidos.clear(); _mudar_cultista(Inimigo.ATORDOADO); eventos.append("tonto")
  tocar(cultista,"luta/tonto",1.0); tonto=TONTO_S; abertura=TONTO_S; espera=TONTO_S+.5
 elif ataque<0.0 or soco_dele==0.0 or pesado:   # no aviso qualquer golpe corta; com o soco saindo, só pesado
  _mudar_cultista(Inimigo.ATORDOADO)
  var rc:=_reacao(golpe.zona,golpe.dano,golpe.nome,String(SOCOS[golpe.nome].osso),cultista,miguel); tocar(cultista,rc,1.0)
  tonto=(LUTA.get_animation(corte(rc)).length-SOBRA)*.7; espera=maxf(espera,tonto+.2)

## Aviso ("!") e depois o soco, com o mesmo cuidado de encostar de verdade.
func atacar() -> void:
 var nome: String=forcar_dele if forcar_dele!="" else ("dele_a" if pasta!="" else DELE.keys()[randi()%DELE.size()])
 golpe_dele=DELE[nome]; golpe_dele=golpe_dele.duplicate(); golpe_dele.nome=nome; golpe_dele.m=medidas[nome]
 _mudar_cultista(Inimigo.ATACANDO); ataque=0.0; tocou=false
 cultista.state="windup"; cultista.strike_yaw_bias=0.0; cultista.face(miguel.position,1.0); parar(cultista)

## L: derrubada. Se ele está no meio do soco, o Miguel erra e fica exposto.
func agarrar(_lado:=0.0) -> void:
 if not par.is_empty():
  if par.fase==1: _sair_montado()          # L de novo: levanta
  return
 if dele==Inimigo.NOCAUTEADO or ferido>0.0 or morto>0.0 or tropeco>0.0 or caido>0.0 or not golpe.is_empty() or not chegando.is_empty(): return
 PAR=PARES["curta" if absf(vel_x)>2.6 else "longa"]     # correndo: derruba e já levanta; parado: derruba e monta
 var d: float=absf(cultista.position.x-miguel.position.x)
 if d>float(PAR.alcance): return
 vel_x=0.0; proximo=""; _mudar(Estado.LIVRE)
 if ataque>=0.0 and soco_dele>0.0:
  _mudar(Estado.TROPECO); tropeco=.55; eventos.append("agarrao_errou"); return
 _mudar_cultista(Inimigo.AGARRADO); abertura=0.0; miguel.state="attack"; miguel.strike_yaw_bias=0.0
 miguel.face(cultista.position,1.0); cultista.face(miguel.position,1.0)
 # a distância de hoje decide quanto o Miguel anda até a pegada: assim o encaixe depois dela é sempre o gravado
 var ate_quando: float=float(PAR.pausas[0]) if not PAR.pausas.is_empty() else float(PAR.contato)   # a distância de hoje se desfaz até aqui
 var ta: float=maxf(.2,_avanco(PAR.a,ate_quando))
 var temp: Array=PAR.pausas
 _mudar(Estado.AGARRAO)
 par={"t":0.0,"dur":minf(LUTA.get_animation(corte(PAR.a)).length-SOBRA,float(PAR.fim)),"fa":clampf(1.0+(d-par_dist)/ta,.35,1.9),"bateu":false,"hy":{},"ultimo":{},
  "fase":0 if not temp.is_empty() else 2,"sentido":signf(cultista.position.x-miguel.position.x),"ate":ate_quando,"k":0,"toca":true,"ocioso":0.0}
 tocar(miguel,PAR.a,1.0); tocar(cultista,PAR.v,1.0); eventos.append("derrubada")

## Soco no chão: acontece no instante medido do clipe, com a mão que bate naquele instante (sem adivinhar).
func _soco_no_chao_em(mao: String) -> void:
 var ponto: Vector3=miguel.bone_point(mao)
 cultista.health-=float(PAR.soco); tremor=.5
 game.sound.emit_at("impacto_corpo",ponto,0.0); faisca(ponto,false,signf(cultista.position.x-miguel.position.x))
 efeitos.bater(.55,1.0 if mao.begins_with("Left") else -1.0,true,[1.0,1.0,1.45,2.4][_nivel()] if escalar else 1.0)
 if escalar and _nivel()==3: efeitos.congelar(); tremor=1.6; faisca(ponto,true,signf(cultista.position.x-miguel.position.x))
 eventos.append("soco_no_chao")
 _somar_combo()
 cabeca+=float(PAR.soco)*1.5                       # montado, todo soco é na cara
 if cabeca>=CABECA_MAX: _sair_montado(); _nocautear()

func _tick_par(dt: float) -> void:
 var sem_pausas: bool=PAR.pausas.is_empty()
 if par.fase==1:                                       # montado: parado na pose, ou dando UM soco (animação própria)
  anim(miguel,dt); anim(cultista,dt); _bracos_ao_lado()
  if par.toca:
   par.cl+=dt
   if not par.bateu_seg and par.cl>=float(par.golpe.bate):
    par.bateu_seg=true; _soco_no_chao_em(String(par.golpe.mao))
    if par.is_empty(): return                      # esse soco nocauteou
   if par.cl>=LUTA.get_animation(corte(String(par.golpe.a))).length-.02:
    par.toca=false; par.ocioso=0.0
    tocar(miguel,"luta/montado_a",1.0,.18); tocar(cultista,"luta/montado_v",1.0,.18)    # volta à pose parada
  else:
   par.ocioso+=dt
   if par.ocioso>float(PAR.espera): _sair_montado()
  return
 var antes_t: float=par.t
 par.t+=dt
 anim(miguel,dt); anim(cultista,dt)
 _bracos_ao_lado()
 # Inimigo maior: o mergulho vai mais longe, espalhado pelo tempo em que os dois já estão se movendo.
 if not sem_pausas:
  var quanto: float=smoothstep(float(PAR.contato),float(PAR.montou)-.35,par.t)-smoothstep(float(PAR.contato),float(PAR.montou)-.35,antes_t)
  miguel.position.x=clampf(miguel.position.x+float(par.sentido)*falta_montada*quanto,x_min,x_max)
 if not par.bateu and par.t>=float(PAR.contato):
  par.bateu=true; cultista.health-=float(PAR.dano); tremor=1.0; eventos.append("bateu")
  game.sound.emit_at("impacto_corpo",cultista.position,3.0)
 if sem_pausas:
  if par.t>=par.dur: _terminar_par()
  return
 if par.t>=float(PAR.montou):                          # chegou na pose de montado: para em cima do cara
  par.t=float(PAR.montou); par.fase=1; par.toca=false; par.ocioso=0.0; par.montou=true; eventos.append("montou")
  tocar(miguel,"luta/montado_a",1.0,.0); tocar(cultista,"luta/montado_v",1.0,.0)

## J com o Miguel montado: um soco, avançando as duas animações até a próxima pausa.
## Vítima deitada: o braço jogado para cima esticava a manga do manto em pontas pretas (medido: com os braços
## na pose de repouso as pontas somem). Depois de 1,7 s os braços dela vão para a pose de repouso;
## tronco e cabeça continuam reagindo aos socos.
func _bracos_ao_lado() -> void:
 if par.t<1.7: return
 var w: float=smoothstep(1.7,2.3,par.t)
 var sk: Skeleton3D=cultista.model.find_children("*","Skeleton3D",true,false)[0]
 for lado in ["Left","Right"]:
  for osso in ["Shoulder","UpperArm","LowerArm","Hand"]:
   var i:=sk.find_bone(lado+osso)
   if i>=0: sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i).slerp(sk.get_bone_rest(i).basis.get_rotation_quaternion(),w))

func _soco_montado() -> void:
 if par.fase!=1 or par.toca: return
 var g: Dictionary=PAR.socos[par.k%PAR.socos.size()]       # D, E, D, E...
 par.k+=1; par.toca=true; par.ocioso=0.0; par.bateu_seg=false; par.cl=0.0; par.golpe=g
 tocar(miguel,String(g.a),1.0,.12); tocar(cultista,String(g.v),1.0,.12)

func _sair_montado() -> void:
 var saida:="luta/levanta_montado"
 _mudar(Estado.TROPECO); tocar(miguel,saida,1.0,.25); tropeco=LUTA.get_animation(corte(saida)).length-.1
 _deixar_caido(); tocadores[cultista].speed_scale=0.0; eventos.append("saiu")   # ele fica parado na última pose até levantar

func _terminar_par() -> void:
 _mudar(Estado.LIVRE); guardar(); _deixar_caido()

func _deixar_caido() -> void:
 _mudar_cultista(Inimigo.CAIDO); cultista.make_down(); levante="luta/levantar"; subida=LUTA.get_animation(corte(levante)).length; arrasto=cultista.position.x
 caido=subida+1.4                      # tempo para bater nele no chão antes de levantar

func _derrubar(clipe: String,quanto: float) -> void:
 # o corpo desliza para longe: quem cai de bruços (nocaute) cai na direção do Miguel e precisa de mais
 var d: float=cultista.position.x-miguel.position.x
 var longe: float=maxf(absf(d),NO_CHAO[clipe][0])+NO_CHAO[clipe][1]
 arrasto=clampf(miguel.position.x+(1.0 if d>=0.0 else -1.0)*longe,x_min,x_max)
 _mudar_cultista(Inimigo.CAIDO); _sem_tranco(cultista); cultista.make_down(); tocar(cultista,clipe,1.0)
 levante=LEVANTES.get(clipe,"luta/levantar_brucos" if clipe=="luta/nocaute" else "luta/levantar")
 subida=LUTA.get_animation(corte(levante)).length       # levanta no ritmo do clipe, sem acelerar
 caido=maxf(quanto,LUTA.get_animation(corte(clipe)).length+subida+.8)

## Vendo o golpe sair, ele pode levantar a guarda. Quanto mais você acerta, mais ele se protege.
func _talvez_bloquear(nome: String) -> void:
 if not esperto or dele!=Inimigo.LIVRE or abertura>0.0: return
 var recentes: int=recebidos.filter(func(t): return relogio-t<JANELA_TONTO).size()
 if randf()>=chance_bloqueio+.15*recentes: return
 _mudar_cultista(Inimigo.BLOQUEANDO); bloqueio_t=float(_hits(SOCOS[nome])[0][0])/float(SOCOS[nome].ritmo)+.35
 cultista.face(miguel.position,1.0)
 tocar(cultista,_defesa_para(_zona(cultista,_adaptar(medidas[nome][0]).altura)),1.0,.1)

func _mudar_cultista(novo: Inimigo) -> void:
 if novo!=Inimigo.ATACANDO: ataque=-1.0; soco_dele=0.0
 if novo!=Inimigo.ATORDOADO: tonto=0.0
 if novo!=Inimigo.CAIDO: caido=0.0
 if novo!=Inimigo.NOCAUTEADO: boneco=null
 if not novo in [Inimigo.ATACANDO,Inimigo.LIVRE]: emendou=false      # apanhou no meio da emenda: a próxima volta a valer
 levantando=false
 cultista.state="idle"; cultista.strike_yaw_bias=0.0
 dele=novo

## IA: só DECIDE o que o cultista quer fazer quando está livre. Para mudar o jeito de lutar dele, mexa aqui.
func _decidir_cultista(dist: float) -> String:
 if parado or morto>0.0: return "nada"
 if dist>ALCANCE: return "chegar"
 if espera<=0.0 and abertura<=0.0: return "atacar"
 return "esperar"

## Cabeça cheia: apaga de vez. O corpo solta e cai com física, para o lado do golpe.
func _nocautear() -> void:
 var para:=signf(cultista.position.x-miguel.position.x)
 _mudar_cultista(Inimigo.NOCAUTEADO); _sem_tranco(cultista); cultista.make_down()
 nocaute_t=NOCAUTE_S; tremor=1.0; zoom=1.0; eventos.append("nocaute")
 proximo=""                          # apagou: o soco que estava guardado não sai no corpo
 efeitos.camera_lenta()
 boneco=Boneco.new(cultista,{"":Vector3(para*1.0,.2,0),"UpperChest":Vector3(para*2.2,.5,0),"Head":Vector3(para*3.6,.9,0)},1.0/60.0,x_min,x_max)

func _tick_cultista(dt: float) -> void:
 abertura=maxf(0.0,abertura-dt)
 var passo:=0.0
 match dele:
  Inimigo.AGARRADO: return                     # quem anima os dois é o agarrão do Miguel
  Inimigo.NOCAUTEADO:
   boneco.passo(dt); nocaute_t-=dt
   if nocaute_t<=0.0: _recomecar()
   return
  Inimigo.CAIDO: _tick_caido(dt)
  Inimigo.ATORDOADO:
   tonto-=dt
   if tonto<=0.0:
    if esperto and randf()<chance_recuo:
     _mudar_cultista(Inimigo.RECUANDO); recuo_t=.6; eventos.append("recuou"); mover(cultista,DE_COSTAS,.8)
    else: _mudar_cultista(Inimigo.LIVRE); parar(cultista)
  Inimigo.BLOQUEANDO:
   bloqueio_t-=dt
   if bloqueio_t<=0.0: _mudar_cultista(Inimigo.LIVRE); parar(cultista); espera=minf(espera,.5)   # defendeu: logo contra-ataca
  Inimigo.RECUANDO:
   recuo_t-=dt
   cultista.face(miguel.position,dt)
   cultista.position.x=clampf(cultista.position.x+signf(cultista.position.x-miguel.position.x)*1.0*dt,x_min,x_max)
   if recuo_t<=0.0: _mudar_cultista(Inimigo.LIVRE); parar(cultista)
  Inimigo.ATACANDO: _tick_ataque(dt)
  Inimigo.LIVRE:
   cultista.face(miguel.position,dt)
   espera-=dt
   match _decidir_cultista(absf(cultista.position.x-miguel.position.x)):
    "chegar": passo=1.0; mover(cultista,ANDANDO,passo/VEL_CLIPE)
    "esperar": parar(cultista)
    "atacar": parar(cultista); atacar()
 var alvo: Vector3=cultista.position+Vector3(signf(miguel.position.x-cultista.position.x),0,0)*(1.0 if passo>0.0 else 0.0)
 cultista.move_toward(alvo,passo,dt)
 anim(cultista,dt)
 if ataque<0.0 or soco_dele==0.0: return
 var desde: float=ataque-AVISO; var tc: float=golpe_dele.contato/golpe_dele.ritmo
 if desde<tc:
  var resta: float=(_avanco(golpe_dele.clipe,golpe_dele.contato)-_avanco(golpe_dele.clipe,maxf(0.0,desde)*golpe_dele.ritmo))*golpe_dele.fator
  _ajustar(cultista,miguel,_ideal(cultista,miguel,golpe_dele.m,golpe_dele.zona)+maxf(0.0,resta),dt)
 elif not tocou:
  var ponto:=Vector3.INF
  if esquiva<=0.0 and not (guarda and desde_k<=PERFEITO): ponto=_encostar(cultista,miguel,golpe_dele.m,golpe_dele.zona,golpe_dele.nome,.65 if tropeco>0.0 else FOLGA)   # errou o agarrão: fica exposto
  elif absf(_folga(cultista,miguel,golpe_dele.m,golpe_dele.zona))<=FOLGA: ponto=cultista.bone_point(golpe_dele.m.osso)
  if ponto!=Vector3.INF: _contato(ponto)
  else: tocou=true; abertura=ABERTURA; eventos.append("errou")
 var t: float=desde/soco_dele
 if t>=1.0:
  _mudar_cultista(Inimigo.LIVRE); parar(cultista)
  if esperto and not emendou and morto<=0.0 and absf(cultista.position.x-miguel.position.x)<=ALCANCE+.9 and randf()<chance_emenda:
   emendou=true; eventos.append("emendou"); atacar(); ataque=AVISO-.22      # segundo soco quase sem aviso
  else: emendou=false; espera=randf_range(.9,1.8)

func _tick_caido(dt: float) -> void:
 caido-=dt
 if not levantando: cultista.position.x=move_toward(cultista.position.x,arrasto,3.0*dt)
 elif absf(cultista.position.x-miguel.position.x)<LEVANTA_A:   # não se levanta por dentro do Miguel
  var lado: float=1.0 if cultista.position.x>=miguel.position.x else -1.0
  cultista.position.x=clampf(move_toward(cultista.position.x,miguel.position.x+lado*LEVANTA_A,2.2*dt),x_min,x_max)
 if caido<=subida and not levantando: levantando=true; tocar(cultista,levante,1.0,.4)
 if caido<=0.0: _levantar_cultista()

## Aviso "!" e depois o soco.
func _tick_ataque(dt: float) -> void:
 ataque+=dt
 if ataque<AVISO: cultista.face(miguel.position,dt)
 elif soco_dele==0.0:
  cultista.state="strike"; cultista.strike_yaw_bias=0.0; cultista.face(miguel.position,1.0)
  tocar(cultista,golpe_dele.clipe,golpe_dele.ritmo)
  golpe_dele.zona=_zona(miguel,golpe_dele.m.altura)
  golpe_dele.fator=_fator(cultista,miguel,golpe_dele.clipe,golpe_dele.contato,_ideal(cultista,miguel,golpe_dele.m,golpe_dele.zona))
  soco_dele=LUTA.get_animation(corte(golpe_dele.clipe)).length/golpe_dele.ritmo-SOBRA
 if soco_dele>0.0:
  cultista.strike_yaw_bias=_mira([[golpe_dele.contato/golpe_dele.ritmo,-golpe_dele.m.angulo]],ataque-AVISO,soco_dele)
  cultista.face(miguel.position,1.0)

func _levantar_cultista(cheio:=false) -> void:
 if cheio or cultista.health<=0.0: cultista.health=100.0
 _mudar_cultista(Inimigo.LIVRE); cultista.down=false; cultista.collision_layer=2; cultista.collision_mask=3
 for a in cultista.hurt_areas: a.collision_layer=4
 parar(cultista); espera=1.5

## O punho do cultista encostou no Miguel.
func _contato(ponto: Vector3) -> void:
 tocou=true; t_contato=ataque
 if morto>0.0 or esquiva>0.0: return
 var para:=signf(miguel.position.x-cultista.position.x)
 if guarda and desde_k<=PERFEITO:
  _mudar(Estado.ESQUIVA); esquiva=.45; abertura=ABERTURA; eventos.append("esquiva")
  tocar(miguel,ESQUIVAS[esq_i%ESQUIVAS.size()],1.5); esq_i+=1
  return
 proximo=""
 if not guarda: _mudar(Estado.LIVRE)
 if guarda:
  eventos.append("bloqueio"); miguel.health-=DANO_CULTISTA*NO_BLOQUEIO; tremor=.4
  game.sound.emit_at("impacto_madeira",ponto)
  tranco(miguel,.22,.18,para,false)
  if def_clipe=="luta/bloqueio": def_clipe=_defesa_para(String(golpe_dele.zona))
  tocar(miguel,def_clipe,1.0,.06)                     # braços fechados na altura do golpe; o recuo curto é o tranco
 else:
  eventos.append("levou"); miguel.health-=DANO_CULTISTA; tremor=1.0
  _apanhou_no_combo()
  game.sound.emit_at("impacto_corpo",ponto,3.0); faisca(ponto,true,signf(miguel.position.x-cultista.position.x)); zoom=.7
  efeitos.bater(1.0,-1.0 if String(golpe_dele.m.osso).begins_with("Left") else 1.0,golpe_dele.zona=="Head")
  tranco(miguel,1.0,.55,para)
  var rm:=_reacao(golpe_dele.zona,DANO_CULTISTA,String(golpe_dele.nome),String(DELE[golpe_dele.nome].osso),miguel,cultista); tocar(miguel,rm,1.0); _mudar(Estado.ATORDOADO); ferido=(LUTA.get_animation(corte(rm)).length-SOBRA)*.6
 if miguel.health<=0.0:
  miguel.health=0.0; _mudar(Estado.MORTO); morto=3.0; eventos.append("morreu"); _sem_tranco(miguel)
  tocar(miguel,"luta/queda",1.0)

## Checkpoint do treino: os dois voltam ao começo, com vida cheia.
func _recomecar() -> void:
 var s=game.school
 cabeca=0.0; _zerar_combo(); _mudar(Estado.LIVRE); _sem_tranco(miguel); _sem_tranco(cultista); proximo=""; recebidos.clear(); chute_i=0; reac_i=0; forcar_dele=""; vel_x=0.0; ultimo.clear(); combo=0; levantando=false; sincronia.clear()
 miguel.health=100.0; miguel.state="idle"; miguel.position=s.cel(56,LINHA,.05); guardar()
 cultista.position=s.cel(59,LINHA,.05); abertura=0.0; _levantar_cultista(true)
 eventos.append("voltou")

## Provocar (sem tecla hoje; o teste usa): o cultista perde a paciência e ataca logo.
func provocar() -> void:
 if ferido>0.0 or morto>0.0 or not par.is_empty() or tropeco>0.0 or not golpe.is_empty() or not chegando.is_empty(): return
 miguel.face(cultista.position,1.0); tocar(miguel,"luta/gestures__being_cocky",1.4); _mudar(Estado.TROPECO); tropeco=1.1; espera=minf(espera,.25); eventos.append("provocou")

const DEFESAS:=Dados.DEFESAS
const ESQUIVAS:=Dados.ESQUIVAS
func _defesa_para(zona: String) -> String:
 var altura:="alta" if zona=="Head" else ("corpo" if zona in ["UpperChest","Spine"] else "baixa")
 def_i+=1
 return "luta/"+String(DEFESAS[altura][def_i%DEFESAS[altura].size()])

func defender(apertou: bool) -> void:
 if apertou:
  if morto>0.0 or ferido>0.0 or not par.is_empty() or tropeco>0.0: return
  proximo=""; _mudar(Estado.DEFESA); desde_k=0.0
  def_clipe=_defesa_para(String(golpe_dele.zona)) if ataque>=0.0 and golpe_dele.has("zona") else "luta/bloqueio"
  tocar(miguel,def_clipe,1.0,.1)
 elif guarda:
  _mudar(Estado.LIVRE); guardar()

func _input(ev: InputEvent) -> void:
 if ev is InputEventMouseButton:
  if ev.button_index==MOUSE_BUTTON_RIGHT: defender(ev.pressed)
  elif ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT: socar("rapido")
  elif ev.pressed and ev.button_index==MOUSE_BUTTON_MIDDLE: socar("forte")
  return
 if not ev is InputEventKey or ev.echo: return
 if ev.physical_keycode==KEY_K: defender(ev.pressed); return
 if not ev.pressed: return
 if ev.physical_keycode==KEY_L: agarrar()
 elif TECLAS.has(ev.physical_keycode): socar(TECLAS[ev.physical_keycode])     # sai no aperto, sem esperar soltar

## Acabou de apanhar ou tropeçar: se tem botão no buffer, ele sai agora; senão volta à guarda.
func _sair_do_atordoamento() -> void:
 _mudar(Estado.LIVRE)
 if proximo!="": var p:=proximo; proximo=""; socar(p)
 else: guardar()

func _mudar(novo: Estado) -> void:
 if novo!=Estado.LIVRE: passo_s=-1.0                 # o próximo passo mede do zero
 if novo!=Estado.GOLPE: miguel.model.position.y=base_modelo
 if novo!=Estado.GOLPE: golpe={}; miguel.strike_yaw_bias=0.0
 if novo!=Estado.CHEGANDO: chegando={}
 if novo!=Estado.AGARRAO: par={}
 if novo!=Estado.ESQUIVA: esquiva=0.0
 if novo!=Estado.ATORDOADO: ferido=0.0
 if novo!=Estado.TROPECO: tropeco=0.0
 if novo!=Estado.MORTO: morto=0.0
 miguel.state="attack" if novo in [Estado.GOLPE,Estado.AGARRAO] else "idle"
 estado=novo

func _direcao() -> float:
 var dir:=Input.get_axis("ui_left","ui_right")
 if Input.is_physical_key_pressed(KEY_A): dir=-1.0
 if Input.is_physical_key_pressed(KEY_D): dir=1.0
 return dir

## Estado LIVRE: parado ou andando.
func _tick_livre(dt: float,dir: float,corre: bool) -> void:
 if (dir<0 and miguel.position.x<=x_min) or (dir>0 and miguel.position.x>=x_max): dir=0.0
 var machucado: bool=miguel.health<FERIDO_ABAIXO
 var maxima: float=1.0 if machucado else (4.2 if corre else (1.0 if absf(cultista.position.x-miguel.position.x)<PERTO else 1.7))
 vel_x=move_toward(vel_x,dir*maxima,(14.0 if dir!=0.0 else 18.0)*dt)    # arranca e freia, sem tranco
 var vel:=absf(vel_x); var anda:=INF
 var ate: float=cultista.position.x-miguel.position.x
 var encara: bool=absf(ate)<PERTO and not corre             # perto: sempre de frente, e anda de costas
 if encara and dir==0.0: vel_x=0.0; vel=0.0          # perto, soltou o botão: para na guarda, sem um passo de caminhada no meio
 if vel<.15 and not (encara and dir!=0.0 and not machucado): guardar(); passo_s=-1.0
 elif machucado: mover(miguel,"luta/male_injured__injured_walk",maxf(.5,vel))
 elif vel>2.6 and not encara: mover(miguel,CORRENDO,vel/VEL_CLIPE_CORRIDA)
 elif encara and dir!=0.0:                                  # perto do inimigo: passos de boxe, em guarda
  # O corpo anda exatamente o que o pé do clipe anda (viagem medida): sem patinar nem "teleportar" na emenda do loop.
  var clipe_p:="luta/passo_tras" if dir*ate<0.0 else "luta/passo_frente"
  mover(miguel,clipe_p,PASSO_TRAS_RITMO if dir*ate<0.0 else PASSO_RITMO)
  var sp: float=tocadores[miguel].current_animation_position
  var comp: float=LUTA.get_animation(corte(clipe_p)).length
  var d_clip:=0.0
  if passo_clipe==clipe_p and passo_s>=0.0:
   d_clip=_avanco(clipe_p,sp)-_avanco(clipe_p,passo_s) if sp>=passo_s else (_avanco(clipe_p,comp)-_avanco(clipe_p,passo_s))+_avanco(clipe_p,sp)
  passo_clipe=clipe_p; passo_s=sp
  # Um passo nunca anda mais que uns centímetros por quadro. Um valor maior é a medida partindo de um
  # ponto velho (voltando de um golpe) e arremessava o Miguel a dezenas de metros por segundo.
  if absf(d_clip)>.09: d_clip=0.0
  anda=signf(ate)*d_clip/maxf(dt,.001)     # só move o corpo; vel_x continua sendo o que o botão pede
 else: mover(miguel,ANDANDO,vel/VEL_CLIPE)
 miguel.velocity.x=vel_x if anda==INF else anda; miguel.velocity.z=0.0; miguel._slide(dt)
 if encara or vel<.15: miguel.face(cultista.position,minf(1.0,dt*.6))
 else: miguel.face(miguel.position+Vector3(vel_x,0,0),minf(1.0,dt*.6))    # vira em ~.15 s
 anim(miguel,dt)

func _physics_process(dt: float) -> void:
 var dir:=_direcao()
 if estado in [Estado.CHEGANDO,Estado.GOLPE,Estado.ATORDOADO,Estado.AGARRAO,Estado.TROPECO]: vel_x=0.0
 var corre:=Input.is_physical_key_pressed(KEY_SHIFT)
 if pasta!="": dir=_roteiro()
 tremor=maxf(0.0,tremor-dt*5.0); zoom=maxf(0.0,zoom-dt*3.5)
 _tick_trancos(dt)
 desde_k+=dt; ocioso+=dt; relogio+=dt
 if efeitos: efeitos.passar(dt)
 # o relógio do combo para enquanto ele está no chão ou agarrado: não dá para bater
 if sequencia>0 and not dele in [Inimigo.CAIDO,Inimigo.AGARRADO]:
  seq_t-=dt
  if seq_t<=0.0: _zerar_combo()
 if contador: contador.resta=clampf(seq_t/COMBO_SOME,0.0,1.0)
 var antes_do_contato: bool=estado==Estado.CHEGANDO or (estado==Estado.GOLPE and golpe.i<golpe.lista.size())
 if proximo!="" and not antes_do_contato:      # o relógio do buffer não corre enquanto o golpe atual nem acertou
  proximo_t-=dt
  if proximo_t<=0.0: proximo=""      # apertado cedo demais: não sai atrasado, do nada
 match estado:
  Estado.MORTO:
   morto-=dt; anim(miguel,dt)
   if morto<=0.0: _recomecar()
  Estado.ATORDOADO:
   ferido-=dt; miguel.move_toward(miguel.position,0.0,dt); anim(miguel,dt)
   if ferido<=0.0: _sair_do_atordoamento()
  Estado.TROPECO:
   tropeco-=dt; miguel.move_toward(miguel.position,0.0,dt); anim(miguel,dt)
   if tropeco<=0.0: _sair_do_atordoamento()
  Estado.AGARRAO: _tick_par(dt)
  Estado.CHEGANDO: _tick_chegando(dt)
  Estado.GOLPE: _tick_golpe(dt)
  Estado.DEFESA, Estado.ESQUIVA:
   miguel.face(cultista.position,dt); miguel.move_toward(miguel.position,0.0,dt); anim(miguel,dt)
   if estado==Estado.ESQUIVA:
    esquiva-=dt
    if esquiva<=0.0: _mudar(Estado.LIVRE); guardar()
  Estado.LIVRE: _tick_livre(dt,dir,corre)
 _tick_cultista(dt)
 miguel.position.z=z; cultista.position.z=z       # um plano só
 # Limite da arena num lugar só: andar, empurrar corpo e passo de golpe podiam atravessar a borda.
 miguel.position.x=clampf(miguel.position.x,x_min,x_max); cultista.position.x=clampf(cultista.position.x,x_min,x_max)
 barras[0].size.x=3.0*clampf(miguel.health,0,100); barras[1].size.x=3.0*clampf(cultista.health,0,100)
 game._camadas_luar()
 _camera()

## O teste automático (teste_luta.gd) substitui isto para apertar os botões sozinho.
func _roteiro() -> float: return 0.0
