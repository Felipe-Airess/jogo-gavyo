extends "res://lateral/patio.gd"
## A mesma luta em 3D, com a câmera nas costas do Miguel. O de lado (patio.tscn) continua igual.
## Rodar: Godot --path godot-3d res://lateral/patio3d.tscn
##   Sem mira: W/S andam, A/D viram · Shift corre
##   Tab liga/desliga a mira no cultista. Com mira: W/S avançam e recuam, A/D dão a volta
##   Dois toques em W, A, S ou D: passo rápido de boxeador
##   J I K L como antes · F2 liga/desliga a animação estilizada (15 quadros por segundo)
## Foto automática (para conferir): ... -- foto <pasta>
##
## Como funciona: a luta continua sendo calculada numa linha reta (todo o código de golpe, acerto,
## queda e agarrão vale sem mudar). A cada quadro os dois são levados para essa linha, a luta roda,
## e eles voltam para o lugar deles no pátio, que pode estar girado.
## Sem mira, o Miguel anda solto no pátio e a linha é refeita entre os dois quando precisa.
const VEL_GIRO:=2.3               # m/s dando a volta com mira
const VEL_SOLTO:=1.9; const VEL_CORRE:=4.2; const VEL_VIRAR:=2.6    # sem mira: andar, correr (m/s) e virar (rad/s)
const DASH_V:=5.0; const DASH_S:=.22; const DOIS_TOQUES:=.28        # passo rápido: velocidade, duração, prazo
const MIRA_ALCANCE:=7.0           # mais longe que isto a mira solta sozinha
const FUNDO:=3.5                  # quanto o pátio deixa andar para o fundo e para a frente (m)
const CAMADA_LUTA:=1<<17
const DIREITA_BOXE:="luta/mixamo3__long_right_boxing_side_step"      # o passo para a direita de verdade (antes: o da esquerda ao contrário)
const CORPO:=.6                   # os dois nunca ficam mais perto que isto, de pé
const SOLTO_EM:=[Estado.LIVRE,Estado.TROPECO]                       # estados em que, sem mira, a posição do Miguel é livre
var origem:=Vector3.ZERO          # ponto do pátio que corresponde a "base" na linha da luta
var base:=Vector3.ZERO
var giro:=0.0                     # quanto a linha da luta está virada no pátio (rad)
var mira:=false
var _dentro:=false                # verdadeiro enquanto os dois estão na linha da luta (e não nas posições do pátio)
var rumo:=0.0                     # para onde o Miguel está virado sem mira (rad)
var dash_t:=0.0; var dash_esq:=false; var dash_clip:=""; var dash_dir:=Vector2.ZERO; var ult_tecla:=0; var ult_toque:=-9.0
var impulso:=0.0                  # sobra de velocidade de um golpe dado no ar (voadora sem alvo)
var estilo15:=false; var _t15:=0.0; var _poses:={}
var preencher: OmniLight3D        # luz que acompanha o ombro, só nos dois lutadores (a direcional não funciona neste renderizador)
var malhas: Array=[]; var aviso_mira: Label
var chao_y:=0.0
var mira_cam:=Vector3.ZERO; var frente_fixa:=Vector3.ZERO; var ang_cam:=0.0
var ajuda_tela: ColorRect
const ToqueLuta:=preload("res://lateral/toque_luta.gd")
var toque: CanvasLayer
var comemorou:=false; var aviso_f: Label; var nome_t:=0.0; var aviso_tipo: Label
var corria:=false; var arranque:=0.0; var parado_ha:=0.0; var variando:=""; var anterior_y:=0.0
const FERIDO_VEL:=.65            # machucado, anda e corre a esta fração
var pronto:=false; var cam_pos:=Vector3.ZERO; var _quadro:=0; var _eixos_foto:=Vector2.ZERO; var _corre_foto:=false

func _ready() -> void:
 var args:=OS.get_cmdline_user_args()
 super._ready()
 if "foto" in args: pasta=args[args.find("foto")+1]; esperto=false; escalar=false; efeitos.ligado_lento=false
 base=miguel.position; origem=base; pronto=true
 game.film_enabled=false; game._resize_low()                  # sem o filtro pixelado: mais nítido (F4 liga de volta)
 _criar_muro()
 x_min=minf(x_min,.05)                                        # até a parede da escola, a oeste
 CABECA_MAX=float(Dados.INIMIGOS[0].cabeca)          # o cultista aguenta mais pancada no 3D
 var capa: Node=barras[0].get_parent().get_parent()
 for n in capa.get_children():
  if n is Label: n.text="H  comandos"
 _criar_ajuda(capa)
 if ToqueLuta.precisa():
  if game.touch!=null: game.touch.release_all(); game.touch.visible=false; game.touch.process_mode=Node.PROCESS_MODE_DISABLED   # os da furtividade
  toque=ToqueLuta.new(); add_child(toque)
 aviso_mira=Label.new(); aviso_mira.position=Vector2(24,50); aviso_mira.modulate=Color(1,.85,.5,.9); capa.add_child(aviso_mira)
 var tela:=get_viewport().get_visible_rect().size
 aviso_f=Label.new(); aviso_f.position=Vector2(0,tela.y*.76); aviso_f.size=Vector2(tela.x,40); aviso_f.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 aviso_f.add_theme_font_size_override("font_size",24); aviso_f.add_theme_constant_override("outline_size",8); aviso_f.add_theme_color_override("font_outline_color",Color.BLACK); capa.add_child(aviso_f)
 aviso_tipo=Label.new(); aviso_tipo.position=Vector2(tela.x*.5-90,60); aviso_tipo.add_theme_font_size_override("font_size",34)
 aviso_tipo.add_theme_constant_override("outline_size",8); aviso_tipo.add_theme_color_override("font_outline_color",Color.BLACK); capa.add_child(aviso_tipo)
 # De costas e virando, o Miguel virava silhueta preta: esta luz acompanha a câmera.
 preencher=OmniLight3D.new(); preencher.light_color=Color(.76,.82,1.0); preencher.light_energy=2.6; preencher.omni_range=6.5; preencher.omni_attenuation=.7
 preencher.light_cull_mask=CAMADA_LUTA; preencher.shadow_enabled=false; game.add_child(preencher)
 for q in [miguel,cultista]: malhas.append_array(q.model.find_children("*","MeshInstance3D",true,false))
 chao_y=game.school.cel(56,LINHA,0.0).y
 var extra:=AnimationLibrary.new()
 extra.add_animation("gira_e",_sem_giro("male_locomotion__left_turn_90"))
 extra.add_animation("gira_d",_sem_giro("male_locomotion__right_turn_90"))
 tocadores[miguel].add_animation_library("extra",extra)
 _contorno(cultista)
 _camera_costas(1.0)

## O manto preto some no escuro do pátio. Isto acende só a borda da silhueta; a textura não muda.
func _contorno(quem: CharacterBody3D) -> void:
 var s:=Shader.new()
 s.code="shader_type spatial;\nrender_mode unshaded,blend_add,depth_draw_never;\nvoid fragment(){ ALBEDO=vec3(0.22,0.29,0.46)*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.5); }"
 var mat:=ShaderMaterial.new(); mat.shader=s
 for malha in quem.model.find_children("*","MeshInstance3D",true,false): malha.material_overlay=mat

## As animações de virar giram o corpo sozinhas; como quem gira é o código, fica só o trabalho dos pés.
func _sem_giro(nome: String) -> Animation:
 var c: Animation=LUTA.get_animation(nome).duplicate(true)
 var t:=c.find_track(NodePath("MiguelRig/Skeleton3D:Hips"),Animation.TYPE_ROTATION_3D)
 var q0: Quaternion=c.track_get_key_value(t,0)
 for i in c.track_get_key_count(t):
  var q: Quaternion=c.track_get_key_value(t,i)
  c.track_set_key_value(t,i,Quaternion(Vector3.UP,-(q*q0.inverse()).get_euler().y)*q)
 c.loop_mode=Animation.LOOP_PINGPONG
 return c

func _mundo(p: Vector3) -> Vector3: return origem+Basis(Vector3.UP,giro)*(p-base)
func _linha(p: Vector3) -> Vector3: return base+Basis(Vector3.UP,giro).inverse()*(p-origem)
func _frente_solta() -> Vector3: return Basis(Vector3.UP,rumo)*Vector3.RIGHT

## Durante o agarrão os dois são um só movimento: a linha não pode mudar. No resto, pode.
func _pode_realinhar() -> bool: return dele!=Inimigo.AGARRADO

## Refaz a linha da luta passando pelos dois, onde eles estão agora no pátio.
## O que o cultista guardava em coordenadas da linha (para onde o corpo desliza, o ragdoll) vai junto.
func _realinhar(forcar:=false) -> void:
 if not forcar and not _pode_realinhar(): return
 var m:=miguel.position; var e:=cultista.position
 var d:=Vector3(e.x-m.x,0,e.z-m.z)
 if d.length()<.1: return
 var desliza:=_mundo(Vector3(arrasto,base.y,z))
 var corpo:={}
 if boneco:
  for n in boneco.p: corpo[n]=[_mundo(boneco.p[n]),_mundo(boneco.antes[n])]
 giro=atan2(-d.z,d.x)
 base=Vector3((x_min+x_max)*.5,base.y,z)
 origem=Vector3((m.x+e.x)*.5,base.y,(m.z+e.z)*.5)
 arrasto=_linha(desliza).x
 for n in corpo: boneco.p[n]=_linha(corpo[n][0]); boneco.antes[n]=_linha(corpo[n][1])

func _physics_process(dt: float) -> void:
 if ajuda_tela and ajuda_tela.visible: return
 var solto: bool=not mira and estado in SOLTO_EM
 var onde:=miguel.position; var virado: float=miguel.model.rotation.y
 # Os corpos não usam o motor de colisão: a luta anda na linha, e o motor via cada um num lugar diferente do
 # desenhado (o Miguel batia num cultista invisível e atravessava o de verdade). Quem separa é _separar.
 for q in [miguel,cultista]: q.collision_layer=0; q.collision_mask=0
 for q in [miguel,cultista]: q.position=_linha(q.position); q.model.rotation.y-=giro
 var antes_x: float=miguel.position.x-cultista.position.x
 _dentro=true
 super._physics_process(dt)
 if estado==Estado.CENA: fim.posicionar()           # as duplas saem da linha da luta, como foram gravadas
 _separar(antes_x,dt)
 _dar_a_volta(dt)
 for q in [miguel,cultista]: q.position=_mundo(q.position); q.model.rotation.y+=giro; q.position.y=chao_y; q.velocity.y=0.0
 _dentro=false
 _arrastar(dt)
 _apos_pisao(dt)
 if not mira and par.is_empty() and estado!=Estado.CENA and estado!=Estado.GOLA:
  var sai:=_no_patio(miguel.position)-miguel.position
  miguel.position+=sai if sai.length()<.15 else sai.limit_length(3.0*dt)      # perto: volta na hora; saiu de uma cena fora da parede: volta andando, sem estalo
  # a separação dos corpos, com a linha girada, podia empurrar para fora da parede e voltar de uma vez
  if not dele in [Inimigo.NOCAUTEADO,Inimigo.AGARRADO]:     # o cultista que sai de uma cena colado na parede volta para dentro devagar, deitado (antes: estalo ao levantar)
   var vai:=_no_patio(cultista.position)-cultista.position
   if vai.length()>.001: cultista.position+=vai.limit_length(2.5*dt)
 if fim.pendente:                                   # acabou a cena: a linha da luta passa a ser onde eles pararam
  _na_linha(func(): fim.acabar())
  _realinhar()
 if estado!=Estado.LIVRE: corria=false              # outro movimento no meio: não é "parou de correr"
 if estado==Estado.ESPECIAL:
  mov.mover(dt); _realinhar()
 if mira: _obstaculo(onde); _ficar_no_patio()
 if solto and not mira and estado in SOLTO_EM:
  miguel.position=onde; miguel.model.rotation.y=virado          # sem mira a luta não puxa ele de volta para a linha
  _andar_solto(dt)
  _obstaculo(onde)
  _realinhar()                      # a linha acompanha: qualquer golpe que comece já parte de onde ele está
 if mira and miguel.position.distance_to(cultista.position)>MIRA_ALCANCE: _mirar(false)
 _avisos(dt)
 dash_t=maxf(0.0,dash_t-dt)
 if dash_t<=0.0: dash_esq=false
 game._camadas_luar()                       # a luz da lua depende de onde eles estão no pátio
 for malha in malhas: malha.layers|=CAMADA_LUTA      # o jogo base reescreve as camadas deles; a nossa volta aqui
 _estilizar(dt)
 _camera_costas(dt)
 if pasta!="": _conferir()                  # aqui os dois estão nas posições do pátio, como quando você aperta um botão

## De pé, um não entra no outro. Quem recua é o Miguel, aos poucos (sem pulo quando o outro levanta).
func _separar(antes_x: float,dt: float) -> void:
 if not par.is_empty() or estado==Estado.MORTO or dele in [Inimigo.AGARRADO,Inimigo.CAIDO,Inimigo.NOCAUTEADO]: return
 var lado: float=1.0 if antes_x>=0.0 else -1.0
 var minimo: float=minf(CORPO,absf(antes_x)+1.5*dt)
 if (miguel.position.x-cultista.position.x)*lado<minimo: miguel.position.x=cultista.position.x+lado*minimo

## Pilar, árvore, parede: se o passo atravessaria, o Miguel desliza ao lado.
func _obstaculo(de: Vector3) -> void:
 if not par.is_empty() or estado==Estado.CENA: return
 var v:=miguel.position-de; v.y=0.0
 if v.length()<.001: return
 var altura:=Vector3(0,.9,0)
 var bateu:=miguel.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de+altura,de+altura+v+v.normalized()*.25))
 if bateu.is_empty() or absf(bateu.normal.y)>.5: return
 var n:=Vector3(bateu.normal.x,0,bateu.normal.z).normalized()
 miguel.position=de+v-n*minf(0.0,v.dot(n))
 if mira: _realinhar()

## Sem mira ele fica relaxado; sem isto a guarda ou a pose de ferido piscava por um quadro depois de cada golpe.
func guardar() -> void:
 if mira or not pronto: super.guardar()
 else: mover(miguel,PARADO)

## A câmera de lado do jogo base não vale aqui; a de costas roda depois que os dois voltam ao pátio.
func _camera() -> void: pass

# ---------------------------------------------------------------- comandos

## x = A/D (-1 esquerda, +1 direita), y = W/S (+1 frente, -1 trás).
func _eixos() -> Vector2:
 if pasta!="": return _eixos_foto
 var t:=func(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0
 return Vector2(t.call(KEY_D)-t.call(KEY_A),t.call(KEY_W)-t.call(KEY_S))

func _quer_andar() -> bool: return _eixos()!=Vector2.ZERO

func _correndo() -> bool: return _corre_foto if pasta!="" else Input.is_physical_key_pressed(KEY_SHIFT)

## Com mira: para o motor da luta, W é "na direção dele" e S é "para longe".
func _direcao() -> float:
 if not mira: return 0.0
 return _eixos().y*signf(cultista.position.x-miguel.position.x)

func _input(ev: InputEvent) -> void:
 if ev is InputEventKey and ev.pressed and not ev.echo:
  if ev.physical_keycode==KEY_TAB: _mirar(not mira); return
  if ev.physical_keycode==KEY_F2: estilo15=not estilo15; _poses={}; return
  if ev.physical_keycode==KEY_F6: camera_esquerda=not camera_esquerda; return
  if ev.physical_keycode==KEY_F4: game.film_enabled=not game.film_enabled; game._resize_low(); return
  if ev.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D]: _toque(ev.physical_keycode)
  if ev.physical_keycode==KEY_H: ajuda_tela.visible=not ajuda_tela.visible; return
  if ajuda_tela.visible: return
  if ev.physical_keycode==KEY_Q: rolar(); return
  if ev.physical_keycode==KEY_T: provocar(); return
  if ev.physical_keycode==KEY_F3:
   trocar_inimigo(inimigo+1); aviso_tipo.text=preload("res://lateral/dados_luta.gd").INIMIGOS[inimigo].nome; nome_t=2.5; return
  if ev.physical_keycode==KEY_SPACE: pular(); return
  if ev.physical_keycode==KEY_C: agachar_ou_deslizar(); return
  if ev.physical_keycode==KEY_V: empurrar_ou_investir(); return
 if ev is InputEventKey and not ev.pressed and ev.physical_keycode==KEY_C:
  if estado==Estado.ESPECIAL and mov.tipo=="agachado": mov.acabar()
  return
 super._input(ev)

## Para onde o WASD aponta agora, no pátio. Sem nada apertado: para a frente.
func _apontando() -> Vector3:
 var f:=_frente_solta()
 if mira:
  f=cultista.position-miguel.position; f.y=0.0; f=f.normalized()
 var e:=_eixos()
 var d:=f*e.y+f.cross(Vector3.UP)*e.x
 return d.normalized() if d.length()>.1 else f

func _em_corrida() -> bool: return _correndo() and _eixos().y>0.0

func _rugir() -> void:
 if mov and mov.pode() and estado==Estado.LIVRE:
  var d:=cultista.position-miguel.position; d.y=0.0
  mov.comecar("rugir",d)

## T: provoca. Ele perde a paciência e ataca logo (bom para puxar o contra-ataque).
func provocar() -> void:
 if not mov.pode(): return
 var d:=cultista.position-miguel.position; d.y=0.0
 mov.comecar("provocar",d)
 espera=minf(espera,.35); eventos.append("provocou")

## Aviso de finalização, nome do inimigo e a comemoração depois de apagar ele.
func _avisos(dt: float) -> void:
 nome_t=maxf(0.0,nome_t-dt)
 if aviso_tipo: aviso_tipo.modulate.a=clampf(nome_t,0.0,1.0)
 if aviso_f: _dica()
 if dele!=Inimigo.NOCAUTEADO: comemorou=false
 elif not comemorou and estado==Estado.LIVRE and nocaute_t<NOCAUTE_S-1.3 and _eixos()==Vector2.ZERO:
  comemorou=true
  var d:=cultista.position-miguel.position; d.y=0.0
  mov.comecar("comemorar",d)

## Só o que dá para fazer AGORA aparece embaixo da tela.
func _dica() -> void:
 var q:=""; var cor:=Color(1,1,1,.9)
 if estado==Estado.GOLA: q="W A S D empurrar andando    J joelhada    I cabeçada    L derrubar\nESPAÇO arremessar (na parede, se tiver)    K soltar"
 elif estado==Estado.AGARRAO and par.get("fase",0)==1: q="J socar    L levantar"
 elif estado==Estado.ESPECIAL and mov.tipo=="derrubado": q="ESPAÇO  levantar de um salto"
 elif contra_t>0.0: q="AGORA!   J revidar    L torcer o braço"; cor=Color(1,.8,.3)
 elif estado==Estado.LIVRE and miguel.position.distance_to(cultista.position)<=CENA_ALCANCE and not dele in [Inimigo.CAIDO,Inimigo.NOCAUTEADO,Inimigo.AGARRADO]:
  var f: Vector3=cultista.model.global_transform.basis.z
  var de_costas: bool=f.dot((miguel.position-cultista.position).normalized())<-.3
  if de_costas or cabeca>=CABECA_MAX*FINALIZA_COM: q="F   FINALIZAR"; cor=Color(1,.25,.2)
 aviso_f.modulate=cor
 if q!=aviso_f.text or aviso_f.size.x>get_viewport().get_visible_rect().size.x+1.0: _caber(q)

## Nunca corta nas laterais: ocupa a largura da janela e, se ainda não couber, diminui a letra.
func _caber(q: String) -> void:
 var tela:=get_viewport().get_visible_rect().size
 var fonte:=aviso_f.get_theme_font("font"); var tam:=24
 while tam>13 and fonte.get_multiline_string_size(q,HORIZONTAL_ALIGNMENT_LEFT,-1,tam).x>tela.x-32.0: tam-=1
 aviso_f.add_theme_font_size_override("font_size",tam)
 aviso_f.text=q
 aviso_f.position=Vector2(0,tela.y*.76); aviso_f.size=Vector2(tela.x,0)

const COMANDOS:=[
 ["ANDAR",[["W A S D","andar  ·  2 toques para frente: passo rápido  ·  2 toques para o lado ou para trás: ESQUIVA de boxe (sem guarda)"],["SHIFT","correr"],["ESPAÇO","pular"],["Q","rolar para desviar"],["C","agachar  ·  correndo: deslizar"],["TAB","travar a mira nele"]]],
 ["BATER",[["J","soco"],["I","chute  ·  no ar: voadora"],["U","segure e solte: soco carregado"],["V","empurrar  ·  correndo: ombrada"],["K","defender  ·  na hora exata: esquiva"]]],
 ["AGARRAR",[["L","pega pela gola"],["SHIFT + L","derrubada correndo"],["K, depois L","torce o braço (na hora do soco dele)"],["na gola","J joelho · I cabeça · L derruba · ESPAÇO arremessa"]]],
 ["OUTROS",[["F","finalizar (quando aparecer na tela)"],["PAREDE","golpe forte perto de parede prensa ele: o combo continua"],["T","provocar"],["F3","trocar de inimigo"],["F2","visual 15 quadros"],["F4","filtro pixelado"],["F6","câmera: ombro esquerdo ou direito"],["H","fechar esta tela"]]]]

func _criar_ajuda(capa: Node) -> void:
 var tela:=get_viewport().get_visible_rect().size
 ajuda_tela=ColorRect.new(); ajuda_tela.color=Color(.02,.02,.03,.9); ajuda_tela.size=tela; ajuda_tela.visible=false; capa.add_child(ajuda_tela)
 var titulo:=Label.new(); titulo.text="COMANDOS   (o jogo fica parado enquanto esta tela está aberta)"; titulo.position=Vector2(40,24)
 titulo.add_theme_font_size_override("font_size",18); titulo.modulate=Color(1,.4,.35); ajuda_tela.add_child(titulo)
 for coluna in 2:
  var y:=70.0
  for bloco in [COMANDOS[coluna*2],COMANDOS[coluna*2+1]]:
   var x:=40.0+coluna*(tela.x*.5-10.0)
   var nome:=Label.new(); nome.text=bloco[0]; nome.position=Vector2(x,y); nome.add_theme_font_size_override("font_size",19); nome.modulate=Color(1,.75,.3); ajuda_tela.add_child(nome)
   y+=30.0
   for linha in bloco[1]:
    var tecla:=Label.new(); tecla.text=linha[0]; tecla.position=Vector2(x,y); tecla.add_theme_font_size_override("font_size",14); tecla.modulate=Color(1,1,1); ajuda_tela.add_child(tecla)
    # a quebra de linha tem de ser ligada ANTES do texto, senão o rótulo cresce para os lados e sai da tela
    var larg:=tela.x*.5-170.0
    var faz:=Label.new(); faz.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; faz.custom_minimum_size=Vector2(larg,0)
    faz.add_theme_font_size_override("font_size",14); faz.modulate=Color(.8,.82,.86); faz.text=linha[1]
    faz.position=Vector2(x+100,y); faz.size=Vector2(larg,0); ajuda_tela.add_child(faz)
    var alto: float=faz.get_theme_font("font").get_multiline_string_size(linha[1],HORIZONTAL_ALIGNMENT_LEFT,larg,14).y
    y+=maxf(23.0,alto+5.0)
   y+=18.0

func rolar() -> void:
 if mov.pode(): mov.comecar("rolar_correndo" if _em_corrida() else "rolar",_apontando())

func pular() -> void:
 if estado==Estado.GOLA: _na_linha(func(): gola.arremessar()); return
 if estado==Estado.ESPECIAL and mov.tipo=="derrubado":      # caído: ESPAÇO levanta de um salto
  if mov.t>.45: mov.comecar("salto_de_pe",mov.dir)
  return
 if not mov.pode(): return
 mov.comecar("pular",_apontando())
 if _eixos()==Vector2.ZERO: mov.v=0.0                        # parado: pula no lugar

func agachar_ou_deslizar() -> void:
 if not mov.pode(): return
 mov.comecar("deslizar" if _em_corrida() else "agachado",_apontando())

func empurrar_ou_investir() -> void:
 if estado==Estado.GOLA: _na_linha(func(): gola.empurrar()); return
 if not mov.pode(): return
 var investe:=_em_corrida()
 var d:=cultista.position-miguel.position; d.y=0.0
 var para:=_apontando()
 if d.length()<3.0 and d.normalized().dot(para)>.5: para=d.normalized()      # perto e na frente: vai nele
 mov.comecar("investida" if investe else "empurrar",para)

func _cair() -> bool:
 var d:=_mundo(cultista.position)-_mundo(miguel.position); d.y=0.0
 mov.comecar("derrubado",d)
 eventos.append("caiu")
 return true

func _meia_volta_feita() -> void:
 rumo=wrapf(rumo+PI,-PI,PI); miguel.model.rotation.y+=PI
 tocar(miguel,PARADO,1.0,0.0)

func _mirar(sim: bool) -> void:
 if sim and (miguel.position.distance_to(cultista.position)>MIRA_ALCANCE or not _pode_realinhar()): return
 if sim: _realinhar()
 else:
  var d:=cultista.position-miguel.position
  rumo=atan2(-d.z,d.x)
 mira=sim
 if aviso_mira: aviso_mira.text="◎ mira travada" if mira else ""

## Dois toques na mesma direção = passo rápido.
func _toque(tecla: int) -> void:
 if tecla==ult_tecla and relogio-ult_toque<DOIS_TOQUES and estado==Estado.LIVRE:
  dash({KEY_W:Vector2(0,1),KEY_S:Vector2(0,-1),KEY_A:Vector2(-1,0),KEY_D:Vector2(1,0)}[tecla])
  ult_tecla=0; return
 ult_tecla=tecla; ult_toque=relogio

func _desviando() -> bool: return dash_t>0.0 and dash_esq

## Toque duplo para o lado ou para trás = esquiva de boxe: sem guarda, o golpe que chegar no meio passa batido
## e abre o contra-ataque. Para a frente continua sendo só o passo rápido.
const ESQUIVA_S:=.55
func dash(para: Vector2) -> void:
 dash_dir=para
 if para.y>0.0:
  dash_t=DASH_S; dash_esq=false; eventos.append("passo_rapido"); return
 dash_t=ESQUIVA_S; dash_esq=true; eventos.append("esquiva_boxe_iniciou")
 dash_clip="luta/mixamo3__jumping_backwards_dodge" if para.y<0.0 else ("luta/esquiva_lado" if para.x>0.0 else "luta/esquiva")
 tocar(miguel,dash_clip,2.0,.05)

## Sem mira, um golpe só vai no cultista se ele estiver de pé, perto e na frente; senão sai no ar.
func _tem_alvo(alcance: float) -> bool:
 var d:=cultista.position-miguel.position
 if _dentro: d=_mundo(cultista.position)-_mundo(miguel.position)
 d.y=0
 return not dele in [Inimigo.AGARRADO,Inimigo.CAIDO,Inimigo.NOCAUTEADO] and d.length()<alcance and d.normalized().dot(_frente_solta())>.4

## Todo botão chega aqui com os dois nas posições do pátio, mas a luta só sabe trabalhar na linha:
## cada comando é executado dentro de _na_linha. O golpe guardado (apertado durante outro) chega com eles
## já na linha, e passa pela mesma regra: sem isso o Miguel virava 180° sozinho para bater em quem estava atrás.
func socar(nome: String) -> void:
 if not pronto: super.socar(nome); return
 # ele no chão e você perto: o golpe vira um pisão na cabeça
 if (estado==Estado.LIVRE or _pisando()) and _pisavel() and not _dentro and mov.pode():
  var longe:=cultista.position-miguel.position; longe.y=0.0
  if longe.length()<3.2:
   _deitar_de_novo()
   mov.comecar("pisar",longe)
   mov.v=0.0; return                                  # quem leva o Miguel até o ponto é _mirar_pisao (movimentos.gd)
 if estado==Estado.ESPECIAL:
  var guardou:=[false]
  _na_linha(func(): guardou[0]=mov.golpe_pedido(nome))
  if guardou[0]: return
 if not mira and estado==Estado.LIVRE:
  var correndo: bool=_correndo() and _eixos().y>0.0
  if not _tem_alvo(4.6 if correndo else 3.0): _golpe_no_ar(nome,correndo); return
  if not _dentro: _realinhar()
  _na_linha(func():
   if correndo: vel_x=VEL_CORRE*signf(cultista.position.x-miguel.position.x)
   super.socar(nome))
  return
 _na_linha(func(): super.socar(nome))

func agarrar(lado:=0.0) -> void:
 if _dentro or not pronto: super.agarrar(lado); return
 if not mira and estado==Estado.LIVRE:
  if not _tem_alvo(2.2): return
  _realinhar()
  _na_linha(func():
   if _correndo() and _eixos().y>0.0: vel_x=VEL_CORRE*signf(cultista.position.x-miguel.position.x)
   super.agarrar(lado))
  return
 _na_linha(func(): super.agarrar(lado))

func defender(apertou: bool) -> void:
 if _dentro or not pronto: super.defender(apertou); return
 if apertou and not mira and estado==Estado.LIVRE: _realinhar()
 _na_linha(func(): super.defender(apertou))

func carregar(apertou: bool) -> void:
 if _dentro or not pronto: super.carregar(apertou); return
 if apertou and not mira and estado==Estado.LIVRE:
  if not _tem_alvo(3.0): return
  _realinhar()
 _na_linha(func(): super.carregar(apertou))

func finalizar() -> void:
 if _dentro or not pronto: super.finalizar(); return
 if not mira and estado==Estado.LIVRE:
  if not _tem_alvo(CENA_ALCANCE): return
  _realinhar()
 _na_linha(func(): super.finalizar())

func arremessar() -> void:
 if _dentro or not pronto: super.arremessar(); return
 if not mira and estado==Estado.LIVRE:
  if not _tem_alvo(CENA_ALCANCE): return
  _realinhar()
 _na_linha(func(): super.arremessar())

func botao_agarrar() -> void:
 if estado==Estado.GOLA: _na_linha(func(): gola.derrubar()); return
 super.botao_agarrar()

func _correndo_agora() -> bool: return _em_corrida()

func pegar_gola() -> void:
 if _dentro or not pronto: super.pegar_gola(); return
 if not mira and estado==Estado.LIVRE:
  if not _tem_alvo(GOLA_ALCANCE): return
  _realinhar()
 _na_linha(func(): super.pegar_gola())

## Executa algo com os dois na linha da luta e devolve para o pátio.
func _na_linha(faz: Callable) -> void:
 if _dentro: faz.call(); return
 for q in [miguel,cultista]: q.position=_linha(q.position); q.model.rotation.y-=giro
 _dentro=true
 faz.call()
 _dentro=false
 for q in [miguel,cultista]: q.position=_mundo(q.position); q.model.rotation.y+=giro

func _golpe_no_ar(nome: String,correndo: bool) -> void:
 if nome=="forte": nome="voadora" if correndo else _chute_da_vez()
 elif nome=="rapido": nome=_soco_da_vez()
 var g: Dictionary=SOCOS[nome]
 _mudar(Estado.TROPECO); tocar(miguel,g.clipe,g.ritmo); ocioso=0.0
 tropeco=minf(LUTA.get_animation(corte(g.clipe)).length,float(_hits(g)[0][0])+(1.2 if g.has("voo") else .4))
 impulso=VEL_CORRE if g.has("voo") else 0.0
 eventos.append("no_ar")

# ---------------------------------------------------------------- movimento

## Parado ou andando. Sem mira o corpo é movido em _andar_solto; aqui só roda a animação.
func _tick_livre(dt: float,dir: float,corre: bool) -> void:
 var e:=_eixos()
 if not mira:
  vel_x=0.0; passo_s=-1.0
  _animar_solto(e,dt)
  anim(miguel,dt)
  return
 if dash_t>0.0 and dash_dir.y!=0.0:                         # passo rápido para a frente ou para trás
  vel_x=0.0; passo_s=-1.0
  miguel.velocity.x=DASH_V*(.55 if dash_esq else 1.0)*dash_dir.y*signf(cultista.position.x-miguel.position.x); miguel.velocity.z=0.0; miguel._slide(dt)
  if dash_esq: mover(miguel,dash_clip,2.0)
  else: mover(miguel,"luta/passo_frente" if dash_dir.y>0.0 else "luta/passo_tras",3.4)
  miguel.face(cultista.position,minf(1.0,dt*.6)); anim(miguel,dt)
  return
 if dir!=0.0:                                        # encostado na parede: para, em vez de andar no lugar
  var alvo:=_mundo(miguel.position+Vector3(dir*.15,0,0))
  if _no_patio(alvo).distance_to(alvo)>.001: dir=0.0
 var lado: float=dash_dir.x if dash_t>0.0 else e.x
 if lado!=0.0 and dir==0.0:
  vel_x=0.0; passo_s=-1.0
  if dash_t<=0.0 and _correndo():                                        # Shift: corre de lado em volta dele
   mover(miguel,"luta/male_locomotion__right_strafe" if lado>0.0 else "luta/male_locomotion__left_strafe",1.25)
  elif dash_t<=0.0 and absf(cultista.position.x-miguel.position.x)>3.2:      # longe da briga: anda de lado relaxado
   mover(miguel,"luta/male_locomotion__right_strafe_walking" if lado>0.0 else "luta/male_locomotion__left_strafe_walking",1.6)
  elif dash_t>0.0 and dash_esq: mover(miguel,dash_clip,2.0)
  else: mover(miguel,DIREITA_BOXE if lado>0.0 else "luta/passo_lado",3.4 if dash_t>0.0 else 2.2)
  miguel.face(cultista.position,minf(1.0,dt*.6)); miguel.move_toward(miguel.position,0.0,dt); anim(miguel,dt)
  return
 super._tick_livre(dt,dir,corre)

## Escolhe a animação de quando ele anda solto. Com pouca vida, tudo vira a versão machucada.
func _animar_solto(e: Vector2,dt: float) -> void:
 var ferido_: bool=miguel.health<FERIDO_ABAIXO
 var parado_:=e==Vector2.ZERO and dash_t<=0.0
 if parado_: parado_ha+=dt
 else: parado_ha=0.0; variando=""
 if dash_t>0.0 and dash_esq: mover(miguel,dash_clip,2.0); miguel.face(cultista.position,minf(1.0,dt*.6)); anim(miguel,dt); return
 if dash_t>0.0: mover(miguel,"luta/passo_tras" if dash_dir.y<0.0 else ("luta/passo_frente" if dash_dir.y>0.0 else (DIREITA_BOXE if dash_dir.x>0.0 else "luta/passo_lado")),3.4); return
 if e.y>0.0:
  if _correndo():
   mover(miguel,"luta/male_injured__injured_run" if ferido_ else CORRENDO,(VEL_CORRE/VEL_CLIPE_CORRIDA)*(.8 if ferido_ else 1.0)); arranque=0.0
  elif ferido_: mover(miguel,"luta/male_injured__injured_walk",1.5)
  else:
   # saindo do lugar: o primeiro passo é o de arrancar, depois entra o andar normal
   if arranque>0.0: arranque-=dt
   if anterior_y<=0.0 and tocadores[miguel].current_animation!=ANDANDO:
    arranque=.28; tocar(miguel,"luta/start_walking",1.7,.14); tocadores[miguel].seek(.95,false)
   elif arranque<=0.0: mover(miguel,ANDANDO,VEL_SOLTO/VEL_CLIPE)
 elif e.y<0.0: mover(miguel,"luta/male_injured__injured_walk_backwards" if ferido_ else DE_COSTAS,VEL_SOLTO*.8/VEL_CLIPE)
 elif e.x!=0.0:                                            # virando no lugar: os pés trabalham
  if ferido_: mover(miguel,"luta/male_injured__injured_turn_right" if e.x>0.0 else "luta/male_injured__injured_turn_left",1.6)
  else: mover(miguel,"extra/gira_d" if e.x>0.0 else "extra/gira_e",1.7)
 elif ferido_: mover(miguel,"luta/male_injured__injured_idle")
 else:
  # muito tempo parado: ele se mexe, olha em volta
  if parado_ha>7.0:
   parado_ha=0.0; variando="luta/action_adventure__idle_%d"%(2+randi()%4)
  if variando!="" and parado_ha<4.0: mover(miguel,variando)
  else: variando=""; mover(miguel,PARADO)

## Sem mira: W/S andam para onde ele olha, A/D viram.
func _andar_solto(dt: float) -> void:
 var e:=_eixos()
 var v:=Vector3.ZERO
 anterior_y=e.y
 # estava correndo: soltou, ele freia escorregando; apertou S, faz a meia-volta
 var corre_agora: bool=estado==Estado.LIVRE and _correndo() and e.y>0.0 and dash_t<=0.0
 if corria and not corre_agora and estado==Estado.LIVRE and dash_t<=0.0 and e.y<=0.0:
  corria=false
  mov.comecar("meia_volta" if e.y<0.0 else "frear",_frente_solta())
  return
 corria=corre_agora
 var lento: float=FERIDO_VEL if miguel.health<FERIDO_ABAIXO else 1.0
 if estado==Estado.TROPECO:
  impulso*=exp(-3.0*dt); v=_frente_solta()*impulso
 else:
  rumo=wrapf(rumo-e.x*VEL_VIRAR*dt,-PI,PI)
  var f:=_frente_solta()
  if dash_t>0.0: v=(f*dash_dir.y+f.cross(Vector3.UP)*dash_dir.x)*DASH_V*(.5 if dash_esq else 1.0)
  elif e.y>0.0: v=f*(VEL_CORRE if _correndo() else VEL_SOLTO)*lento
  elif e.y<0.0: v=-f*VEL_SOLTO*.8*lento
  miguel.face(miguel.position+f,minf(1.0,dt*9.0))
 var novo:=miguel.position+v*dt
 var longe:=Vector2(novo.x-cultista.position.x,novo.z-cultista.position.z)
 var minimo:=minf(.7,Vector2(miguel.position.x-cultista.position.x,miguel.position.z-cultista.position.z).length()+1.5*dt)
 if longe.length()<minimo and not dele in [Inimigo.CAIDO,Inimigo.NOCAUTEADO]: # não atravessa o corpo dele (levantou colado: afasta aos poucos)
  longe=longe.normalized()*minimo; novo.x=cultista.position.x+longe.x; novo.z=cultista.position.z+longe.y
 miguel.position=Vector3(clampf(novo.x,x_min,x_max),miguel.position.y,clampf(novo.z,z-FUNDO,z+FUNDO))

func _dar_a_volta(dt: float) -> void:
 var lado: float=dash_dir.x*DASH_V*(.5 if dash_esq else 1.0)/VEL_GIRO if dash_t>0.0 else _eixos().x
 if not mira or lado==0.0 or estado!=Estado.LIVRE or dele==Inimigo.AGARRADO: return
 var centro:=_mundo(cultista.position)
 var ang: float=lado*VEL_GIRO*(1.75 if _correndo() and dash_t<=0.0 else 1.0)/maxf(.9,absf(cultista.position.x-miguel.position.x))*dt
 giro=wrapf(giro+ang,-PI,PI)
 origem=centro+Basis(Vector3.UP,ang)*(origem-centro)

func _no_patio(p: Vector3) -> Vector3: return Vector3(clampf(p.x,x_min,x_max),p.y,clampf(p.z,z-FUNDO,z+FUNDO))

## Girada, a linha da luta podia atravessar parede. Quem saiu volta para dentro e a linha é refeita entre os dois:
## o outro não é arrastado. (No agarrão os dois são um só, então aí a dupla inteira volta.)
func _ficar_no_patio() -> void:
 var fora:=false
 for q in [miguel,cultista]:
  if q==cultista and dele==Inimigo.NOCAUTEADO: continue        # o corpo caído é do ragdoll: não se puxa
  var d: Vector3=_no_patio(q.position)-q.position
  if d.length()<.001: continue
  if dele==Inimigo.AGARRADO: miguel.position+=d; cultista.position+=d; origem+=d
  else: q.position+=d; fora=true
 if fora: _realinhar()

## O corpo escorrega até a parede e, girada a linha, passava dela: o pátio o puxava de volta de uma vez.
func _derrubar(clipe: String,quanto: float) -> void:
 super._derrubar(clipe,quanto)
 if not pronto: return
 var n:=0
 while n<60 and _na_borda(Vector3(arrasto,cultista.position.y,cultista.position.z)):
  arrasto=move_toward(arrasto,cultista.position.x,.1); n+=1

## Treino recomeçou: volta tudo para a linha original e solta a mira.
func _recomecar() -> void:
 super._recomecar()
 if pronto:
  origem=base; giro=0.0; rumo=0.0; mira=false
  if aviso_mira: aviso_mira.text=""

# ---------------------------------------------------------------- visual

## Animação "de desenho": a pose só troca 15 vezes por segundo, o jogo continua liso.
## É só aparência: o acerto é calculado antes, com a pose certa.
func _estilizar(dt: float) -> void:
 if not estilo15: return
 _t15+=dt
 var troca: bool=_t15>=1.0/15.0 or _poses.is_empty()
 if troca: _t15=fmod(_t15,1.0/15.0)
 for q in [miguel,cultista]:
  var sk: Skeleton3D=q.model.find_children("*","Skeleton3D",true,false)[0]
  if troca:
   var p: Array=[]
   for i in sk.get_bone_count(): p.append([sk.get_bone_pose_position(i),sk.get_bone_pose_rotation(i)])
   _poses[q]=p
  elif _poses.has(q):
   for i in sk.get_bone_count(): sk.set_bone_pose_position(i,_poses[q][i][0]); sk.set_bone_pose_rotation(i,_poses[q][i][1])

func _camera_costas(dt: float) -> void:
 if not pronto: return
 var c: Camera3D=game.low_camera
 var m:=miguel.position; var e:=cultista.position
 var frente:=Vector3(e.x-m.x,0,e.z-m.z) if mira else _frente_solta()
 frente=frente.normalized() if frente.length()>.05 else _frente_solta()
 # Agarrado ou montado, um passa por cima do outro e a "frente" se invertia: a câmera atravessava os dois.
 if frente_fixa!=Vector3.ZERO and (estado in [Estado.AGARRAO,Estado.GOLA,Estado.CENA] or subindo>0.0): frente=frente_fixa
 else: frente_fixa=frente
 # A câmera dá a volta por fora: indo em linha reta de um lado para o outro (meia-volta), atravessava o Miguel.
 var quer_ang:=atan2(-frente.z,frente.x)
 ang_cam=quer_ang if dt>=1.0 else lerp_angle(ang_cam,quer_ang,1.0-exp(-8.0*dt))
 frente=Basis(Vector3.UP,ang_cam)*Vector3.RIGHT
 var direita:=frente.cross(Vector3.UP)
 var quer:=m-frente*2.6+direita*(1.15 if mira else .95)+Vector3(0,1.85,0)         # enquadramento anterior (ombro direito), no F6
 # padrão: por cima do ombro ESQUERDO, escolhido em 12/12 (o jab e o contato aparecem; os golpes de direita ficam mais cobertos)
 if camera_esquerda: quer=m-frente*(1.7 if mira else 2.6)+direita*(-1.9 if mira else -.95)+Vector3(0,1.75 if mira else 1.85,0)
 var lado_c: float=-1.0 if camera_esquerda else 1.0
 var morreu: bool=estado==Estado.MORTO or (estado==Estado.ESPECIAL and mov.tipo in ["derrubado","levantar","salto_de_pe"])   # no chão: vista de cima
 if morreu: quer=m-frente*2.4+direita*1.6+Vector3(0,2.7,0)                          # de cima, para ver ele cair
 var pegou: bool=estado in [Estado.GOLA,Estado.CENA,Estado.AGARRAO]                                                     # de lado: de costas, o corpo dele tapava o golpe
 if pegou: quer=m.lerp(e,.5)-frente*.9+direita*(2.25*lado_c)+Vector3(0,1.65,0)
 if estado==Estado.GOLA and gola.fase=="parede": quer=m.lerp(e,.5)-frente*1.2+direita*(3.9*lado_c)+Vector3(0,1.9,0)   # arremesso: recua para caber os dois e a parede
 if estado==Estado.CENA:                                      # nas cenas a câmera dá a volta devagar
  var arco: float=-.5+fim.t*.28
  quer=m.lerp(e,.5)+direita*(2.7*cos(arco)*fim.lado_camera)-frente*(2.7*sin(arco)*-1.0)+Vector3(0,1.5,0)
 # pisão: de lado, do lado livre (de costas o corpo do Miguel tampava o pé chegando na cabeça)
 var pisa: bool=_pisando() and dele==Inimigo.CAIDO
 if pisa:
  var cab: Vector3=cultista.bone_point("Head")
  if _lado_pisao==0.0:
   var folga:=[0.0,0.0]
   for i in 2:
    var onde:=cab+direita*(2.2 if i==0 else -2.2)+Vector3(0,1.3,0)
    var r:=c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cab+Vector3(0,.3,0),onde))
    folga[i]=2.6 if r.is_empty() else (r.position as Vector3).distance_to(cab)
   _lado_pisao=1.0 if folga[0]>=folga[1] else -1.0
  quer=cab+direita*2.45*_lado_pisao-frente*.45+Vector3(0,1.6,0)
 else: _lado_pisao=0.0
 var pivo:=m+Vector3(0,1.5,0)
 quer=_sem_tapar(quer,dt)
 quer=_lugar_livre(pivo,quer)
 # desliza até o lugar, com velocidade máxima: trocar de enquadramento (pisão, agarrão) não pode parecer um corte
 cam_pos=quer if dt>=1.0 else cam_pos+(cam_pos.lerp(quer,1.0-exp(-9.0*dt))-cam_pos).limit_length(CAM_VEL*dt)
 var abalo:=Vector3(randf()-.5,randf()-.5,randf()-.5)*tremor*.08
 # zoom só da câmera experimental: mesma posição e mesmo ângulo, lente um pouco mais fechada (nada passa a tapar nada).
 # No agarrão não fecha: os pés já ficavam rentes à borda.
 var quer_fov:=52.0
 if camera_esquerda and not (estado in [Estado.AGARRAO,Estado.CENA,Estado.MORTO] or (estado==Estado.GOLA and gola.fase!="parede")):
  quer_fov=FOV_ARREMESSO if estado==Estado.GOLA or pisa else FOV_LUTA
 fov_base=quer_fov if dt>=1.0 else move_toward(fov_base,quer_fov,dt*25.0)
 c.fov=maxf(40.0,fov_base-5.0*zoom)
 # o caminho até o lugar também não atravessa parede nem o Miguel
 var onde_cam:=_afastar(pivo,cam_pos)
 c.global_position=onde_cam+abalo
 var olha:=m+Vector3(0,.35,0) if morreu else (m.lerp(e,.75) if mira else m+frente*2.2)+Vector3(0,.95,0)
 if pegou: olha=m.lerp(e,.5)+Vector3(0,1.15,0)
 if pisa: olha=cultista.bone_point("Head")+Vector3(0,.62,0)
 olha=_enquadrar(c,onde_cam,olha)
 mira_cam=olha if dt>=1.0 else mira_cam+(mira_cam.lerp(olha,1.0-exp(-9.0*dt))-mira_cam).limit_length(MIRA_VEL*dt)   # o olhar também
 c.look_at(mira_cam+abalo,Vector3.UP)
 if efeitos: efeitos.aplicar(c)
 if preencher: preencher.light_energy=4.4 if pegou else 2.6      # de perto, no escuro, não se via o golpe
 if preencher: preencher.global_position=m.lerp(e,.5)+direita*1.4+Vector3(0,2.0,0) if pegou else m-frente*1.2+direita*.5+Vector3(0,1.7,0)
 luz.global_position=m-frente*.6+direita*1.3+Vector3(0,2.5,0)      # atrás do ombro: ilumina as costas dele e a frente do cultista
 luz.light_energy=3.4; luz.omni_range=8.0

# ---------------------------------------------------------------- a câmera não entra em ninguém nem esconde o cultista
const CAM_MIN:=1.2                                  # m: distância mínima da cabeça do Miguel
const DESVIOS:=[35.0,-35.0,70.0,-70.0,105.0,-105.0]   # até onde ela gira quando há parede (mais que isso, esquerda e direita trocariam)
var _desvio:=0.0; var _alto:=0.0; var _alto_t:=0.0

## Quanto dá para afastar do pivô nesta direção antes da parede.
func _livre(pivo: Vector3,v: Vector3) -> float:
 var r: Dictionary=game.low_camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivo,pivo+v))
 return v.length() if r.is_empty() else pivo.distance_to(r.position)-.25

## Com parede atrás, gira em volta do Miguel para o lado livre (em vez de encostar nele).
func _lugar_livre(pivo: Vector3,quer: Vector3) -> Vector3:
 var v:=quer-pivo
 var basta: float=minf(CAM_MIN,v.length())-.01
 var direto:=_livre(pivo,v)
 if direto>=basta+(.4 if _desvio!=0.0 else 0.0): _desvio=0.0       # folga para não ficar indo e voltando
 elif _desvio==0.0 or _livre(pivo,v.rotated(Vector3.UP,_desvio))<basta:
  _desvio=0.0
  for g in DESVIOS:
   if _livre(pivo,v.rotated(Vector3.UP,deg_to_rad(g)))>=basta: _desvio=deg_to_rad(g); break
 return pivo+v.rotated(Vector3.UP,_desvio)

## Garantia final: a CAM_MIN do Miguel. Sem espaço na horizontal, sobe.
func _afastar(pivo: Vector3,pos: Vector3) -> Vector3:
 var v:=pos-pivo
 if v.length()<.01: v=Vector3(0,0,1)
 var d:=_livre(pivo,v)
 if d>=CAM_MIN: return pivo+v.normalized()*clampf(v.length(),CAM_MIN,d)
 for k in [0.0,.5,1.0,2.0,4.0]:
  var para: Vector3=(v.normalized()+Vector3.UP*k).normalized()
  if _livre(pivo,para*CAM_MIN)>=CAM_MIN-.01: return pivo+para*CAM_MIN
 return pivo+Vector3.UP*CAM_MIN

## Do lugar pretendido o corpo do Miguel cobre o cultista (montada, golpe com ele no chão)? Então sobe.
func _sem_tapar(quer: Vector3,dt: float) -> Vector3:
 var meio: Vector3=miguel.bone_point("UpperChest"); var cab: Vector3=miguel.bone_point("Head")
 var tapados:=0
 for osso in ["Head","UpperChest"]:
  var alvo: Vector3=cultista.bone_point(osso)
  var p:=Geometry3D.get_closest_points_between_segments(quer,alvo,miguel.bone_point("Hips"),meio)
  var q:=Geometry3D.get_closest_points_between_segments(quer,alvo,meio,cab)
  if (p[0].distance_to(p[1])<.2 and p[0].distance_to(alvo)>.2) or (q[0].distance_to(q[1])<.17 and q[0].distance_to(alvo)>.17): tapados+=1
 if tapados>0: _alto_t=.8                            # segura um pouco, para não subir e descer a cada quadro
 else: _alto_t=maxf(0.0,_alto_t-dt)
 _alto=move_toward(_alto,1.0 if _alto_t>0.0 else 0.0,dt*3.0)
 return quer+Vector3(0,.9*_alto,0)

## Cabeça quase saindo da tela (chute no ar, troca de ângulo): o olhar puxa para o meio das duas.
func _enquadrar(c: Camera3D,onde: Vector3,olha: Vector3) -> Vector3:
 if onde.distance_to(olha)<.05: return olha
 var inv:=Transform3D(Basis(),onde).looking_at(olha,Vector3.UP).affine_inverse()
 var th:=tan(deg_to_rad(c.fov)*.5); var borda:=0.0
 var cab_m: Vector3=miguel.bone_point("Head"); var cab_c: Vector3=cultista.bone_point("Head")
 for p in [cab_m,cab_c]:
  var q: Vector3=inv*p
  borda=maxf(borda,2.0 if q.z>-.05 else maxf(absf(q.y)/(th*-q.z),absf(q.x)/(th*16.0/9.0*-q.z)))
 return olha.lerp((cab_m+cab_c)*.5,smoothstep(.72,1.05,borda))

## O pátio do protótipo não tinha parede ao alcance: um muro na beirada sul, com a face no limite da área.
func _criar_muro() -> void:
 var corpo:=StaticBody3D.new(); corpo.name="MuroDeTreino"
 var tam:=Vector3(7.0,2.6,.3)
 var forma:=CollisionShape3D.new(); var caixa:=BoxShape3D.new(); caixa.size=tam; forma.shape=caixa; corpo.add_child(forma)
 var malha:=MeshInstance3D.new(); var bm:=BoxMesh.new(); bm.size=tam; malha.mesh=bm
 var mat:=StandardMaterial3D.new(); mat.albedo_color=Color(.23,.27,.36); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED      # a luz do jogo não chegava: saía preto
 var ruido:=NoiseTexture2D.new(); var fn:=FastNoiseLite.new(); fn.frequency=.03; ruido.noise=fn; ruido.width=256; ruido.height=256
 var rampa:=Gradient.new(); rampa.set_color(0,Color(.78,.78,.78)); rampa.set_color(1,Color(1,1,1)); ruido.color_ramp=rampa
 mat.albedo_texture=ruido; mat.uv1_triplanar=true; mat.uv1_scale=Vector3(.6,.6,.6)
 malha.material_override=mat; malha.layers|=CAMADA_LUTA; corpo.add_child(malha)
 var escuro:=StandardMaterial3D.new(); escuro.albedo_color=Color(.09,.10,.14); escuro.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for faixa in [[Vector3(7.02,.16,.32),-tam.y/2.0+.08],[Vector3(7.02,.07,.32),tam.y/2.0-.035]]:       # rodapé e acabamento de cima: dão a escala
  var f:=MeshInstance3D.new(); var fm:=BoxMesh.new(); fm.size=faixa[0]; f.mesh=fm; f.material_override=escuro
  f.position=Vector3(0,faixa[1],0); f.layers|=CAMADA_LUTA; corpo.add_child(f)
 corpo.position=Vector3(miguel.position.x+2.5,tam.y/2.0,z-FUNDO-tam.z/2.0-.02)
 game.add_child(corpo)

## Segurando pela gola, W A S D anda EMPURRANDO ele na direção em que você vai: a dupla gira para esse lado.
## A direção das teclas fica presa à câmera do instante em que você começou a andar (ela gira junto e senão fugiria).
const ARRASTO_V:=1.35; const ARRASTO_MAX:=7.0
# Passos sincronizados: os dois tocam a MESMA caminhada (ele ao contrário), na fase em que as pernas se intercalam, e o
# clipe corre na velocidade real do corpo (1,42 m por ciclo de 1,03 s), para o pé de apoio não escorregar.
const ANDA_M:="luta/male_locomotion__walking"; const ANDA_C:="luta/andando_tras"
const PASSO_T0:=.20; const PASSO_NATIVO:=1.55        # pé esquerdo à frente em 0,20 s · m/s (entre o passo do Miguel e o do cultista, que é maior)
var _eixo_tela:=[Vector3.ZERO,Vector3.ZERO]
func _arrastar(dt: float) -> void:
 if estado!=Estado.GOLA or gola.fase!="segura":
  _eixo_tela=[Vector3.ZERO,Vector3.ZERO]; gola.andava=false; return
 var e:=_eixos()
 if e==Vector2.ZERO:
  _eixo_tela=[Vector3.ZERO,Vector3.ZERO]
  if gola.andava: gola.andava=false; tocar(miguel,Gola.BASE,1.0,.2); tocar(cultista,Gola.RESISTE,1.0,.2)
  return
 if _eixo_tela[0]==Vector3.ZERO:
  var cam: Camera3D=game.low_camera
  _eixo_tela=[(-cam.global_transform.basis.z*Vector3(1,0,1)).normalized(),(cam.global_transform.basis.x*Vector3(1,0,1)).normalized()]
 var quer: Vector3=((_eixo_tela[0] as Vector3)*e.y+(_eixo_tela[1] as Vector3)*e.x).normalized()
 var entre:=(cultista.position-miguel.position)*Vector3(1,0,1)
 var longe: float=maxf(.55,minf(entre.length(),Gola.DIST))
 var eixo:=entre.normalized()
 eixo=eixo.rotated(Vector3.UP,clampf(eixo.signed_angle_to(quer,Vector3.UP),-3.2*dt,3.2*dt))
 var passo:=eixo*ARRASTO_V*dt*maxf(0.0,eixo.dot(quer))
 # parede na frente dele: para antes de entrar nela
 var altura:=Vector3(0,1.0,0)
 var bateu:=miguel.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cultista.position+altura,cultista.position+altura+eixo*.45))
 if not bateu.is_empty() and absf(bateu.normal.y)<.5: passo=Vector3.ZERO
 var antes_m:=miguel.position
 var novo_m:=_no_patio(miguel.position+passo)
 var novo_c:=_no_patio(novo_m+eixo*longe)
 cultista.position=novo_c; miguel.position=_no_patio(novo_c-eixo*longe)
 miguel.face(cultista.position,1.0); cultista.face(miguel.position,1.0)
 frente_fixa=eixo
 _realinhar(true); gola.lado=-1.0                       # na linha refeita o Miguel fica atrás, o cultista à frente
 gola.t=0.0; gola.arrastando+=dt
 if not gola.andava:
  gola.andava=true; tocar(miguel,ANDA_M,1.0,.18); tocar(cultista,ANDA_C,1.0,.18)
  tocadores[miguel].seek(PASSO_T0,false); tocadores[cultista].seek(LUTA.get_animation(corte(ANDA_C)).length-PASSO_T0,false)
 var andou: float=Vector2(miguel.position.x-antes_m.x,miguel.position.z-antes_m.z).length()/maxf(dt,.001)
 var ritmo_:=clampf(andou/PASSO_NATIVO,0.0,1.4)               # parado na parede: as pernas param também
 tocadores[miguel].speed_scale=ritmo_; tocadores[cultista].speed_scale=ritmo_
 if gola.arrastando>ARRASTO_MAX: gola.empurrar()

# ---------------------------------------------------------------- pisão: pé no alvo e solavanco de quem apanha
var camera_esquerda:=true        # F6 volta para o enquadramento anterior
const FOV_LUTA:=46.0; const FOV_ARREMESSO:=48.0    # lente do ombro esquerdo (o anterior usa 52)
var fov_base:=52.0
const CAM_VEL:=8.0; const MIRA_VEL:=6.0          # m/s: teto da câmera e do ponto para onde ela olha
const SOLAVANCO_S:=.32
var _lado_pisao:=0.0
var solavanco:=0.0; var _pose_solavanco:={}; var _clipe_solavanco:=""
func _solavancar() -> void:
 solavanco=SOLAVANCO_S; _clipe_solavanco=String(tocadores[cultista].assigned_animation)
 var sk: Skeleton3D=cultista.model.find_children("*","Skeleton3D",true,false)[0]
 _pose_solavanco={}
 for osso in ["Spine","Head","LeftUpperLeg","RightUpperLeg"]:
  var i:=sk.find_bone(osso)
  if i>=0: _pose_solavanco[i]=sk.get_bone_pose_rotation(i)

func _apos_pisao(dt: float) -> void:
 # perna do Miguel: no contato o pé vai até a cabeça dele (o clipe pisava no chão, ao lado)
 if estado==Estado.ESPECIAL and mov.tipo=="pisar" and dele==Inimigo.CAIDO:
  var w:=smoothstep(.34,.56,mov.t)*(1.0-smoothstep(.70,.95,mov.t))
  if w>.001: _perna_no_alvo(miguel,cultista.bone_point("Head")+Vector3(0,.09,0),w)
 # o corpo acusa: tronco e pernas se encolhem e voltam. Sempre a partir da pose guardada (o clipe deitado fica parado).
 if solavanco<=0.0: return
 solavanco-=dt
 if dele!=Inimigo.CAIDO or String(tocadores[cultista].assigned_animation)!=_clipe_solavanco: solavanco=0.0; return
 var sk: Skeleton3D=cultista.model.find_children("*","Skeleton3D",true,false)[0]
 for i in _pose_solavanco: sk.set_bone_pose_rotation(i,_pose_solavanco[i])
 if solavanco<=0.0: return
 var k:=sin(PI*(1.0-solavanco/SOLAVANCO_S))
 var corpo_: Vector3=((cultista.bone_point("Head")-cultista.bone_point("Hips"))*Vector3(1,0,1)).normalized()
 var inv:=sk.global_transform.basis.inverse()
 for par_ in [["Spine",corpo_,.42],["Head",corpo_,.35],["LeftUpperLeg",-corpo_,.55],["RightUpperLeg",-corpo_,.40]]:
  var i:=sk.find_bone(par_[0])
  if i<0 or not _pose_solavanco.has(i): continue
  var eixo: Vector3=(inv*(par_[1] as Vector3).cross(Vector3.UP)).normalized()
  if eixo!=Vector3.ZERO: gola._girar(sk,i,Quaternion(eixo,float(par_[2])*k))

## Perna direita até o alvo (mesma conta dos braços do agarrão), com o joelho para a frente.
func _perna_no_alvo(quem: CharacterBody3D,alvo: Vector3,forca: float) -> void:
 var sk: Skeleton3D=quem.model.find_children("*","Skeleton3D",true,false)[0]
 var coxa:=sk.find_bone("RightUpperLeg"); var canela:=sk.find_bone("RightLowerLeg"); var pe:=sk.find_bone("RightFoot")
 if coxa<0 or canela<0 or pe<0: return
 var quadril: Vector3=sk.get_bone_global_pose(coxa).origin
 var joelho: Vector3=sk.get_bone_global_pose(canela).origin
 var tornozelo: Vector3=sk.get_bone_global_pose(pe).origin
 var ponta: Vector3=sk.get_bone_global_pose(sk.find_bone("RightToes")).origin
 var quer: Vector3=sk.global_transform.affine_inverse()*alvo-(ponta-tornozelo)     # o alvo é a ponta do pé
 quer=tornozelo.lerp(quer,forca)
 var a:=quadril.distance_to(joelho); var b:=joelho.distance_to(tornozelo)
 var d:=clampf(quadril.distance_to(quer),absf(a-b)+.001,(a+b)*.995)
 var reto:=(quer-quadril).normalized()
 var frente_: Vector3=(sk.global_transform.basis.inverse()*(quem.model.global_transform.basis.z.normalized()+Vector3(0,.3,0))).normalized()
 var fora:=(frente_-reto*frente_.dot(reto)).normalized()
 var cos_o:=clampf((a*a+d*d-b*b)/(2.0*a*d),-1.0,1.0)
 var quer_joelho:=quadril+(reto*cos_o+fora*sqrt(1.0-cos_o*cos_o))*a
 gola._girar(sk,coxa,Quaternion((joelho-quadril).normalized(),(quer_joelho-quadril).normalized()))
 var j2: Vector3=sk.get_bone_global_pose(canela).origin; var t2: Vector3=sk.get_bone_global_pose(pe).origin
 gola._girar(sk,canela,Quaternion((t2-j2).normalized(),(quadril+reto*d-j2).normalized()))

## Parede ou pilar (ou a borda do pátio) até PAREDE_ALCANCE atrás do cultista, na direção em que o Miguel bate.
func _parede_atras(alcance:=PAREDE_ALCANCE) -> Dictionary:
 var a:=_mundo(cultista.position) if _dentro else cultista.position
 var b:=_mundo(miguel.position) if _dentro else miguel.position
 var rumo_:=Vector3(a.x-b.x,0,a.z-b.z).normalized()
 if rumo_==Vector3.ZERO: return {}
 var altura:=Vector3(0,1.0,0)
 var bateu:=miguel.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a+altura,a+altura+rumo_*alcance))
 if not bateu.is_empty() and absf(bateu.normal.y)<.5:
  var d: float=Vector2(bateu.position.x-a.x,bateu.position.z-a.z).length()
  return {"dist":d,"ponto":bateu.position,"normal":bateu.normal,"real":true}
 # só superfície sólida de verdade (parede, pilar, árvore): o limite da área é invisível, encostar nele seria no ar
 return {}

func _na_borda(p: Vector3) -> bool:
 var w:=_mundo(p)
 return _no_patio(w).distance_to(w)>.001

func _fechar_cena() -> void: pass

## No 3D o corpo cai solto: a "linha" muda enquanto você anda, e prender o corpo a ela o arrastava atrás de você.
func _nocautear() -> void:
 super._nocautear()
 boneco.plano=false; boneco.limites=Vector2(-1e6,1e6)
 _ancora=_ponto_livre(); _planos={}; boneco.barrar=_barrar

## Parede do corpo caído: cada junta tem de ser "vista" do ponto onde ele estava em pé, do lado de fora.
var _ancora:=Vector3.ZERO
const CORPO_FOLGA:=.16              # m: o manto passa um pouco além das juntas

func _raio(de: Vector3,ate: Vector3) -> Dictionary:
 return game.low_camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de,ate))

## Onde ele estava, garantido do lado de cá das paredes (vindo do Miguel, que nunca está dentro delas).
func _ponto_livre() -> Vector3:
 var m: Vector3=(_mundo(miguel.position) if _dentro else miguel.position)+Vector3(0,.9,0)
 var c: Vector3=(_mundo(cultista.position) if _dentro else cultista.position)+Vector3(0,.9,0)
 var r:=_raio(m,c)
 if not r.is_empty(): c=(r.position as Vector3).move_toward(m,.35)
 for i in 8:
  var para:=Basis(Vector3.UP,i*TAU/8.0)*Vector3(.35,0,0)
  var q:=_raio(c,c+para)
  if not q.is_empty(): c+=(q.position as Vector3)-(c+para)
 return c

var _planos:={}                      # junta -> a parede que ela já encontrou (parede não anda)
func _barrar(junta: String,ponto: Vector3,raio: float,procurar: bool) -> Vector3:
 if not _planos.has(junta) and not procurar: return ponto
 var w:=_mundo(ponto) if _dentro else ponto
 var folga:=raio+CORPO_FOLGA
 if not _planos.has(junta):
  var de:=Vector3(_ancora.x,clampf(w.y,_ancora.y-.65,_ancora.y+.7),_ancora.z)
  var v:=Vector3(w.x-de.x,0,w.z-de.z)
  if v.length()<.01: return ponto
  var r:=_raio(de,Vector3(w.x,de.y,w.z)+v.normalized()*folga)
  if r.is_empty() or absf((r.normal as Vector3).y)>.5: return ponto
  _planos[junta]=Plane(Vector3((r.normal as Vector3).x,0,(r.normal as Vector3).z).normalized(),r.position)
 var plano: Plane=_planos[junta]
 var d:=plano.distance_to(w)
 if d>=folga: return ponto
 w+=plano.normal*(folga-d)          # volta pela frente da parede, sem puxar para o meio da sala
 return _linha(w) if _dentro else w

## O sangue nasce no ponto certo do pátio, não na linha da luta.
func faisca(ponto: Vector3,forte: bool,lado:=1.0) -> void:
 super.faisca(_mundo(ponto),forte,lado)

func _rumo_do_golpe(lado: float) -> Vector3: return Basis(Vector3.UP,giro)*Vector3(lado,0,0)
func _ponto_no_patio(p: Vector3) -> Vector3: return _mundo(p)

# ---------------------------------------------------------------- conferência automática

var _marca:=Vector3.ZERO; var _falhou: Array[String]=[]
func _ok(sim: bool,texto: String) -> void:
 print("3D ",("ok " if sim else "FALHOU "),texto)
 if not sim: _falhou.append(texto)

func _roteiro() -> float:
 parado=true; espera=99.0
 return _direcao()

func _conferir() -> void:
 _quadro+=1
 var t:=_quadro
 if t==2: cultista.position=miguel.position+Vector3(2.0,0,0)
 # sem mira: vira e anda para outro lado, sem ser puxado para o cultista
 _eixos_foto=Vector2.ZERO; _corre_foto=false
 if t>20 and t<55: _eixos_foto=Vector2(1,0)
 if t==56: _marca=miguel.position
 if t>56 and t<100: _eixos_foto=Vector2(0,1)
 if t==101:
  var andou:=miguel.position-_marca; andou.y=0
  _ok(not mira and andou.length()>1.0 and andou.normalized().dot(_frente_solta())>.9,"sem mira anda para onde está virado (%.2f m)"%andou.length())
  _foto("1-sem-mira")
 if t==105:
  var d:=cultista.position-miguel.position; d.y=0
  miguel.position=cultista.position-d.normalized()*1.3; miguel.position.y=cultista.position.y; rumo=atan2(-d.z,d.x)
 if t==125: socar("rapido")
 if t==175:
  _ok(acertos.size()==1,"sem mira, com ele na frente, o soco vai nele (%s)"%str(acertos))
 if t==225: rumo=wrapf(rumo+PI,-PI,PI); socar("rapido")          # depois de o jab anterior acabar
 if t==240: _ok("no_ar" in eventos,"de costas para ele, o soco sai no ar")
 if t==260: _mirar(true); _ok(mira,"Tab trava a mira")
 if t==280: _marca=miguel.position; dash(Vector2(0,-1))
 if t==300: _ok(miguel.position.distance_to(_marca)>.7,"passo rápido para trás (%.2f m em %.2f s)"%[miguel.position.distance_to(_marca),DASH_S])
 if t==310: _marca=miguel.position; dash(Vector2(1,0))
 if t==330: _ok(miguel.position.distance_to(_marca)>.5,"passo rápido de lado (%.2f m)"%miguel.position.distance_to(_marca)); _foto("2-com-mira")
 if t==340: cultista.position=miguel.position+(cultista.position-miguel.position).normalized()*3.2; _realinhar(); acertos.clear(); _marca=miguel.position
 if t==345: _na_linha(func(): _iniciar("voadora"))
 if t==368: _foto("3-voadora-no-ar")
 if t==430:
  _ok(acertos==["voadora"] and miguel.position.distance_to(_marca)>1.6,"a voadora atravessa a distância e acerta (andou %.2f m, %s)"%[miguel.position.distance_to(_marca),str(acertos)])
 if t==700: _mirar(true); defender(true)
 if t==760: _foto("4-bloqueio"); _marca=miguel.bone_point("RightHand")
 if t==800: _ok(miguel.bone_point("RightHand").distance_to(_marca)<.03,"bloqueando, o braço fica parado (mexeu %.3f m)"%miguel.bone_point("RightHand").distance_to(_marca)); defender(false); estilo15=true
 if t==840: _foto("5-estilo15")
 if t==860:
  print("3D_TESTE: ","OK" if _falhou.is_empty() else "FALHOU "+str(_falhou))
  get_tree().quit()

func _foto(nome: String) -> void:
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(pasta+"/"+nome+".png")
