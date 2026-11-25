extends CanvasLayer
## Celular do Miguel (decisões de Felipe, 09/11/2026): é o menu de tudo.
##  - inspirado na ideia do celular do GTA 5, com arte própria pixelada no
##    estilo do jogo; Android genérico; papel de parede de um empanado;
##  - título: tela bloqueada (relógio, notificações do Bola) → desliza/Enter →
##    apps Jogar, Cenas, Opções, Créditos; ao fundo Miguel deitado na salinha;
##  - jogo: [Esc] abre e fecha; [Backspace] volta um app; o jogo só pausa no
##    app Opções; apps Mensagens, Mapa, Galeria, Notas, Opções, Sair;
##  - GAME OVER: tela do celular trincada, [Tentar de novo].
## Desenho em resolução baixa (SubViewport) ampliada sem suavização = pixelado.
## Toque: toques na tela do celular navegam; fora dela, fecham (no jogo).

const W:=144                 # tela (px)
const H:=272
const BORDA:=6
const TOPO:=16
const BASE:=18
const PW:=W+BORDA*2
const PH:=H+TOPO+BASE
const RELOGIO:="23:47"

var game: Node3D
var tela: SubViewport
var desenho: Control
var vista: TextureRect
var escala:=2
var aberto:=false
var app:="bloqueado"
var sel:=0
var rolar:=0.0
var alvos: Array=[]           # [Rect2 em px da tela, Callable]
var fonte: Font
var fonte_g: Font
var papel: ImageTexture
var mapa_tex: Array=[]        # por andar
var lendo:=""                 # id de nota/pista aberta
var pausou:=false
var gameover:=false
var _arrasto:=Vector2.ZERO
var _toque_ini:=Vector2.ZERO

const APPS_MENU:=[["jogar","Jogar",Color(.85,.30,.22)],["cenas","Cenas",Color(.35,.45,.80)],["opcoes","Opções",Color(.45,.47,.50)],["conquistas","Conquistas",Color(.90,.70,.15)],["creditos","Créditos",Color(.80,.62,.20)]]
const APPS_JOGO:=[["mensagens","Mensagens",Color(.25,.68,.35)],["mapa","Mapa",Color(.30,.55,.80)],["galeria","Galeria",Color(.75,.40,.65)],["opcoes","Opções",Color(.45,.47,.50)],["notas","Notas",Color(.85,.75,.30)],["conquistas","Conquistas",Color(.90,.70,.15)],["sair","Sair",Color(.55,.22,.22)]]

func setup(owner_game: Node3D) -> void:
 game=owner_game
 # Acima da tela preta da morte (camada 100): o GAME OVER aparece por cima.
 layer=110
 # Fontes pixel CC0 do Kenney: Mini (8 px/em) para texto, Pixel (16 px/em) para títulos.
 fonte=_pixel("res://capitulo1/assets/kenney/fontes/kenney_mini.ttf")
 fonte_g=_pixel("res://capitulo1/assets/kenney/fontes/kenney_pixel.ttf")
 tela=SubViewport.new(); tela.size=Vector2i(PW,PH); tela.transparent_bg=true
 tela.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 tela.disable_3d=true
 add_child(tela)
 desenho=Control.new(); desenho.size=Vector2(PW,PH); desenho.draw.connect(_desenhar)
 tela.add_child(desenho)
 vista=TextureRect.new(); vista.texture=tela.get_texture()
 vista.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 vista.stretch_mode=TextureRect.STRETCH_SCALE; vista.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 vista.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(vista)
 papel=_papel_empanado()
 _montar_aviso()
 aberto=not game.started
 get_viewport().size_changed.connect(_posicionar)
 _posicionar()

# ------------------------------------------------------------------ estado

func visivel() -> bool: return aberto or gameover

func abrir(qual:="inicio") -> void:
 if not game.started: return
 aberto=true; app=qual; sel=0; rolar=0; lendo=""
 if game.touch!=null: game.touch.release_all()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 game.sound.ui("seta")
 _posicionar()

func fechar() -> void:
 if not game.started: return
 # Fechar o celular sempre devolve o jogo, quem quer que tenha pausado (foco perdido,
 # por exemplo): sem isso o [Esc] só abria/fechava o celular e o jogo ficava preso na pausa.
 if pausou or (game.paused and not game.escape.active): game.paused=false
 pausou=false
 aberto=false; lendo=""
 if game.touch==null and not game.qa_mode: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func alternar() -> void:
 if aberto: fechar()
 else: abrir()

func ir(qual: String) -> void:
 app=qual; sel=0; rolar=0; lendo=""
 game.sound.ui("seta")
 # Só o app Opções pausa o jogo (decisão de Felipe).
 if game.started:
  if qual=="opcoes" and not game.paused: game.paused=true; pausou=true
  elif qual!="opcoes" and pausou: game.paused=false; pausou=false

func voltar() -> void:
 if lendo!="": lendo=""; return
 if app in ["inicio","bloqueado"]:
  if game.started: fechar()
  else: app="bloqueado"
  return
 ir("inicio")

func _posicionar() -> void:
 var tela_sz: Vector2=get_viewport().get_visible_rect().size
 escala=maxi(1,int(floor(tela_sz.y*.92/PH)))
 var tam:=Vector2(PW,PH)*escala
 var pos: Vector2
 if not game.started or gameover: pos=Vector2(tela_sz.x*.72-tam.x*.5,(tela_sz.y-tam.y)*.5)
 else: pos=Vector2(tela_sz.x-tam.x-tela_sz.x*.04,tela_sz.y-tam.y-4)
 if gameover: pos.x=(tela_sz.x-tam.x)*.5
 vista.position=pos; vista.size=tam

func _process(dt: float) -> void:
 _tick_aviso(dt)
 gameover=game.started and game.player.dead and game.escape_blackout>0 and game.escape_blackout<=game.PRETO
 vista.visible=visivel()
 if not vista.visible: return
 if not game.started and not aberto: aberto=true
 _posicionar()
 desenho.queue_redraw()

# ------------------------------------------------------------------ entrada

func _input(event: InputEvent) -> void:
 if not visivel(): return
 if event is InputEventKey and event.pressed:
  if _tecla(event): get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  if _clique(event.position): get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  rolar=maxf(0,rolar+(12 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -12)); get_viewport().set_input_as_handled()

## Toques (chamado pelo toque.gd antes de tudo). Devolve true se consumiu.
func toque(event: InputEvent) -> bool:
 if not visivel(): return false
 var dentro: bool=Rect2(vista.position,vista.size).has_point(event.position)
 if event is InputEventScreenTouch:
  if event.pressed: _toque_ini=event.position; _arrasto=event.position; return dentro or not game.started or gameover
  # Soltar: deslizar para cima destrava; toque simples clica.
  if app=="bloqueado" and _toque_ini.y-event.position.y>30: ir("inicio"); return true
  if _toque_ini.distance_to(event.position)<14:
   if dentro or gameover or not game.started: _clique(event.position)
   elif game.started: fechar()
  return true
 if event is InputEventScreenDrag:
  if dentro: rolar=maxf(0,rolar-(event.position.y-_arrasto.y)/escala); _arrasto=event.position
  return dentro
 return false

func _tecla(e: InputEventKey) -> bool:
 if gameover:
  if e.keycode in [KEY_ENTER,KEY_SPACE,KEY_R,KEY_KP_ENTER]: _tentar_de_novo(); return true
  return false
 match e.keycode:
  KEY_ESCAPE:
   if game.started: alternar()
   else: voltar()
   return true
  KEY_BACKSPACE: voltar(); return true
  KEY_UP: _mover(-1,true); return true
  KEY_DOWN: _mover(1,true); return true
  KEY_LEFT: _mover(-1,false); return true
  KEY_RIGHT: _mover(1,false); return true
  KEY_ENTER,KEY_KP_ENTER: _confirmar(); return true
  KEY_SPACE:
   if not game.started: _confirmar(); return true
 return not game.started

func _clique(p: Vector2) -> bool:
 if gameover: _tentar_de_novo(); return true
 var r: Rect2=Rect2(vista.position,vista.size)
 if not r.has_point(p): return false
 var local: Vector2=(p-vista.position)/escala-Vector2(BORDA,TOPO)
 if app=="bloqueado": ir("inicio"); return true
 for a in alvos:
  if (a[0] as Rect2).has_point(local): (a[1] as Callable).call(); return true
 # Botão "voltar" desenhado embaixo do celular.
 if local.y>H: voltar()
 return true

func _mover(d: int,vertical: bool) -> void:
 if app=="opcoes" and not vertical: _ajustar(sel,d); return
 if app in ["inicio"]:
  sel=clampi(sel+(d*3 if vertical else d),0,_apps().size()-1)
 elif app=="creditos" or app=="mensagens" or app=="conquistas" or (app=="notas" and lendo!=""):
  rolar=maxf(0,rolar+d*14)
 else: sel=maxi(0,sel+d)

func _confirmar() -> void:
 if app=="bloqueado": ir("inicio"); return
 if app=="inicio": _abrir_app(_apps()[clampi(sel,0,_apps().size()-1)][0]); return
 if app=="opcoes": _ajustar(sel,1); return
 if app=="cenas": _cena(sel); return
 if app=="notas" and lendo=="":
  var lista:=_notas()
  if sel<lista.size(): lendo=lista[sel]
  return
 if app=="sair": get_tree().reload_current_scene()

func _apps() -> Array: return APPS_JOGO if game.started else APPS_MENU

func _abrir_app(id: String) -> void:
 match id:
  "jogar": _jogar(false)
  _: ir(id)

func _jogar(continuar: bool) -> void:
 aberto=false; app="inicio"
 if continuar: game.load_checkpoint()
 game.begin()

func _cena(i: int) -> void:
 if i==0: _jogar(false)
 elif i==1 and FileAccess.file_exists(game._save_path()): _jogar(true)

func _tentar_de_novo() -> void:
 game.escape_blackout=minf(game.escape_blackout,.001)

# ------------------------------------------------------------------ opções

const OPCOES:=["Brilho","Volume geral","Música/ambiente","Efeitos","Vozes","Sensibilidade","Inverter Y","Reduzir efeitos","Legendas"]
## "Cabeça grande" só aparece depois dos 5 empanados.
func _lista_opcoes() -> Array:
 return OPCOES+(["Cabeça grande"] if game.cabeca_grande_liberada else [])
func _valor(i: int) -> String:
 var c: Dictionary=game.opcoes
 match i:
  0: return "%d%%"%roundi(game.brilho*100)
  1: return "%d%%"%roundi(c["volume"]*100)
  2: return "%d%%"%roundi(c["musica"]*100)
  3: return "%d%%"%roundi(c["efeitos"]*100)
  4: return "%d%%"%roundi(c["vozes"]*100)
  5: return "%.1fx"%c["sensibilidade"]
  6: return "sim" if c["inverter_y"] else "não"
  7: return "sim" if c["reduzir"] else "não"
  8: return ["P","M","G"][int(c["legendas"])]
  9: return "sim" if c.get("cabeca_grande",false) else "não"
 return ""
func _ajustar(i: int,d: int) -> void:
 var c: Dictionary=game.opcoes
 match i:
  0: game.mudar_brilho(.05*d); return
  1: c["volume"]=clampf(c["volume"]+.1*d,0,1)
  2: c["musica"]=clampf(c["musica"]+.1*d,0,1)
  3: c["efeitos"]=clampf(c["efeitos"]+.1*d,0,1)
  4: c["vozes"]=clampf(c["vozes"]+.1*d,0,1)
  5: c["sensibilidade"]=clampf(snappedf(c["sensibilidade"]+.1*d,.1),.3,3.0)
  6: c["inverter_y"]=not c["inverter_y"]
  7: c["reduzir"]=not c["reduzir"]
  8: c["legendas"]=posmod(int(c["legendas"])+d,3)
  9: c["cabeca_grande"]=not bool(c.get("cabeca_grande",false)); game.aplicar_cabeca_grande()
 game.sound.ui("seta")
 game.aplicar_opcoes(); game.salvar_opcoes()

# ------------------------------------------------------------------ desenho

func _desenhar() -> void:
 alvos.clear()
 var d:=desenho
 # Corpo do celular (Android genérico).
 var corpo:=Rect2(0,0,PW,PH)
 d.draw_rect(corpo,Color(.07,.07,.08))
 d.draw_rect(corpo.grow(-1),Color(.16,.16,.18),false,1.0)
 d.draw_rect(Rect2(PW*.5-12,5,24,3),Color(.03,.03,.03))      # alto-falante
 d.draw_circle(Vector2(PW*.5+18,6.5),1.6,Color(.12,.14,.2))      # câmera
 d.draw_set_transform(Vector2(BORDA,TOPO))
 d.draw_rect(Rect2(0,0,W,H),Color(0,0,0))
 if gameover: _tela_gameover(d)
 else:
  match app:
   "bloqueado": _tela_bloqueada(d)
   "inicio": _tela_inicio(d)
   _: _tela_app(d)
  _barra_status(d)
 d.draw_set_transform(Vector2.ZERO)
 # Botões de navegação do Android (voltar, início).
 var y:=TOPO+H+BASE*.5
 _txt(d,Vector2(PW*.5-30,y+3),"<",Color(.6,.6,.6),8)
 d.draw_circle(Vector2(PW*.5,y),3,Color(.5,.5,.5))
 d.draw_arc(Vector2(PW*.5,y),3,0,TAU,12,Color(.7,.7,.7),1)
 if gameover: _trinca(d)

func _barra_status(d: Control) -> void:
 d.draw_rect(Rect2(0,0,W,9),Color(0,0,0,.45))
 _txt(d,Vector2(3,7),RELOGIO,Color(1,1,1),7)
 for i in 4: d.draw_rect(Rect2(W-34+i*3,7-i*1.5,2,1.5+i*1.5),Color(1,1,1,.9 if i<3 else .35))
 d.draw_rect(Rect2(W-18,2,12,5),Color(1,1,1),false,1.0)
 d.draw_rect(Rect2(W-17,3,7,3),Color(.4,.9,.4))
 d.draw_rect(Rect2(W-6,3,1,3),Color(1,1,1))

func _tela_bloqueada(d: Control) -> void:
 d.draw_texture_rect(papel,Rect2(0,0,W,H),false,Color(.65,.65,.65))
 _txt_c(d,Vector2(W*.5,58),RELOGIO,Color(1,1,1),28)
 _txt_c(d,Vector2(W*.5,72),"terça-feira",Color(1,1,1,.85),8)
 # Notificações do Bola [PROVISÓRIO: textos de Felipe].
 var y:=92.0
 for n in [["Bola","[PROVISÓRIO] mano cadê tu?"],["Bola","[PROVISÓRIO] responde aí"]]:
  d.draw_rect(Rect2(8,y,W-16,24),Color(.95,.95,.95,.88))
  d.draw_rect(Rect2(12,y+4,8,8),Color(.25,.68,.35))
  _txt(d,Vector2(24,y+10),n[0],Color(.1,.1,.1),7)
  _txt(d,Vector2(12,y+20),n[1],Color(.25,.25,.25),6)
  y+=28
 var piscar: float=.55+.45*sin(Time.get_ticks_msec()*.004)
 _txt_c(d,Vector2(W*.5,H-26),"^",Color(1,1,1,piscar),10)
 _txt_c(d,Vector2(W*.5,H-14),"Toque para desbloquear" if game.touch!=null else "[Enter] desbloquear",Color(1,1,1,piscar),7)

func _tela_inicio(d: Control) -> void:
 d.draw_texture_rect(papel,Rect2(0,0,W,H),false)
 var apps: Array=_apps()
 var cols:=3; var tam:=30.0; var gx:=(W-cols*tam)/(cols+1)
 for i in apps.size():
  var c: int=i%cols; var r: int=i/cols
  var p:=Vector2(gx+c*(tam+gx),24+r*(tam+20))
  var rect:=Rect2(p,Vector2(tam,tam))
  _icone(d,rect,apps[i][0],apps[i][2])
  if i==sel and game.touch==null: d.draw_rect(rect.grow(2),Color(1,1,1),false,1.0)
  _txt_c(d,p+Vector2(tam*.5,tam+9),apps[i][1],Color(1,1,1),7,true)
  alvos.append([rect.grow(4),_abrir_app.bind(apps[i][0])])
 if not game.started:
  _txt_c(d,Vector2(W*.5,H-20),"GAVIÃO",Color(1,1,1,.9),12,true)
  _txt_c(d,Vector2(W*.5,H-9),"fones recomendados",Color(1,1,1,.6),6,true)

func _icone(d: Control,r: Rect2,id: String,cor: Color) -> void:
 d.draw_rect(r,cor)
 d.draw_rect(r,cor.darkened(.35),false,1.0)
 var c:=r.get_center(); var b:=Color(1,1,1)
 match id:
  "jogar": d.draw_colored_polygon(PackedVector2Array([c+Vector2(-5,-7),c+Vector2(7,0),c+Vector2(-5,7)]),b)
  "cenas":
   d.draw_rect(Rect2(c-Vector2(8,6),Vector2(16,12)),b,false,1.0)
   for i in 3: d.draw_rect(Rect2(c+Vector2(-7+i*5,-5),Vector2(3,2)),b)
  "opcoes":
   d.draw_arc(c,6,0,TAU,12,b,2.0)
   for i in 6: d.draw_line(c+Vector2.from_angle(i*TAU/6)*6,c+Vector2.from_angle(i*TAU/6)*9,b,2.0)
  "creditos": for i in 3: d.draw_line(c+Vector2(-7,-5+i*5),c+Vector2(7,-5+i*5),b,1.0)
  "mensagens":
   d.draw_rect(Rect2(c-Vector2(8,6),Vector2(16,10)),b)
   d.draw_colored_polygon(PackedVector2Array([c+Vector2(-4,4),c+Vector2(-7,8),c+Vector2(0,4)]),b)
  "mapa":
   d.draw_polyline(PackedVector2Array([c+Vector2(-8,-6),c+Vector2(-3,-8),c+Vector2(3,-6),c+Vector2(8,-8),c+Vector2(8,6),c+Vector2(3,8),c+Vector2(-3,6),c+Vector2(-8,8),c+Vector2(-8,-6)]),b,1.0)
   d.draw_circle(c+Vector2(2,-1),2,Color(.9,.2,.2))
  "galeria":
   d.draw_rect(Rect2(c-Vector2(8,6),Vector2(16,12)),b,false,1.0)
   d.draw_colored_polygon(PackedVector2Array([c+Vector2(-7,5),c+Vector2(-2,-1),c+Vector2(2,3),c+Vector2(4,1),c+Vector2(7,5)]),b)
  "notas":
   d.draw_rect(Rect2(c-Vector2(6,8),Vector2(12,16)),b)
   for i in 3: d.draw_line(c+Vector2(-4,-4+i*4),c+Vector2(4,-4+i*4),cor,1.0)
  "conquistas":
   d.draw_rect(Rect2(c+Vector2(-5,-7),Vector2(10,7)),b)
   d.draw_rect(Rect2(c+Vector2(-1,0),Vector2(2,4)),b)
   d.draw_rect(Rect2(c+Vector2(-4,4),Vector2(8,2)),b)
  "sair":
   d.draw_rect(Rect2(c-Vector2(6,8),Vector2(9,16)),b,false,1.0)
   d.draw_line(c+Vector2(0,0),c+Vector2(9,0),b,2.0)

func _cabecalho(d: Control,titulo: String) -> void:
 d.draw_rect(Rect2(0,9,W,16),Color(.12,.12,.14))
 _txt(d,Vector2(6,20),"<",Color(1,1,1),9)
 _txt(d,Vector2(18,20),titulo,Color(1,1,1),8)
 alvos.append([Rect2(0,9,22,16),voltar])

func _tela_app(d: Control) -> void:
 d.draw_rect(Rect2(0,0,W,H),Color(.93,.92,.88))
 var titulo: String=""
 for a in APPS_MENU+APPS_JOGO: if a[0]==app: titulo=a[1]
 match app:
  "opcoes": _app_opcoes(d)
  "cenas": _app_lista(d,["Do começo","Último checkpoint" if FileAccess.file_exists(game._save_path()) else "Último checkpoint (nenhum)"],_cena)
  "creditos": _app_texto(d,game.hud.CREDITOS.replace("[b]","").replace("[/b]","").replace("\n\n[K] fechar",""))
  "mensagens": _app_mensagens(d)
  "mapa": _app_mapa(d)
  "galeria": _app_galeria(d)
  "notas": _app_notas(d)
  "conquistas": _app_conquistas(d)
  "sair": _app_lista(d,["Voltar ao menu inicial (perde o progresso desde o checkpoint)"],func(_i): get_tree().reload_current_scene())
 _cabecalho(d,titulo)

func _app_lista(d: Control,itens: Array,acao: Callable) -> void:
 var y:=30.0
 for i in itens.size():
  var r:=Rect2(4,y,W-8,22)
  d.draw_rect(r,Color(1,1,1) if i!=sel else Color(.85,.9,1))
  d.draw_rect(r,Color(.75,.75,.72),false,1.0)
  _txt_quebra(d,Vector2(8,y+9),itens[i],Color(.1,.1,.1),7,W-16)
  alvos.append([r,acao.bind(i)])
  y+=26

func _app_opcoes(d: Control) -> void:
 var y:=28.0
 var lista: Array=_lista_opcoes()
 for i in lista.size():
  var r:=Rect2(2,y,W-4,24)
  d.draw_rect(r,Color(1,1,1) if i!=sel else Color(.85,.9,1))
  _txt(d,Vector2(6,y+10),lista[i],Color(.15,.15,.15),7)
  _txt_c(d,Vector2(W*.5+30,y+20),_valor(i),Color(.1,.1,.1),7)
  # Toque nas metades: − à esquerda, + à direita.
  _txt(d,Vector2(W-56,y+20),"<",Color(.3,.3,.3),8); _txt(d,Vector2(W-10,y+20),">",Color(.3,.3,.3),8)
  alvos.append([Rect2(r.position,Vector2(r.size.x*.6,r.size.y)),_ajustar.bind(i,-1)])
  alvos.append([Rect2(r.position+Vector2(r.size.x*.6,0),Vector2(r.size.x*.4,r.size.y)),_ajustar.bind(i,1)])
  y+=26
 _txt_c(d,Vector2(W*.5,H-6),"jogo pausado",Color(.4,.4,.4),6)

func _app_texto(d: Control,texto: String) -> void:
 var linhas:=texto.split("\n")
 var y:=36.0-rolar
 for l in linhas:
  if y>24 and y<H: _txt(d,Vector2(6,y),l,Color(.1,.1,.1),7)
  y+=10

func _app_mensagens(d: Control) -> void:
 var o=game.objectives
 var y:=36.0-rolar
 if o==null or o.mensagens.is_empty():
  _txt_c(d,Vector2(W*.5,60),"Nenhuma mensagem",Color(.4,.4,.4),7); return
 for i in range(o.mensagens.size()-1,-1,-1):
  var id: String=o.mensagens[i]
  var h: float=_txt_quebra(d,Vector2(10,y+16),o.text(id),Color(.1,.1,.1),7,W-24,true)
  d.draw_rect(Rect2(4,y,W-8,h+20),Color(.82,.95,.82))
  _txt(d,Vector2(8,y+9),o.title(id),Color(.15,.45,.2),7)
  _txt_quebra(d,Vector2(8,y+18),o.text(id),Color(.1,.1,.1),7,W-20)
  y+=h+26

func _app_galeria(d: Control) -> void:
 if game.video_recorded:
  d.draw_rect(Rect2(6,32,60,44),Color(.08,.05,.05))
  d.draw_colored_polygon(PackedVector2Array([Vector2(30,46),Vector2(42,54),Vector2(30,62)]),Color(1,1,1,.8))
  _txt(d,Vector2(70,46),"VID_2347",Color(.1,.1,.1),7)
  _txt(d,Vector2(70,58),"ritual",Color(.4,.1,.1),7)
 else:
  _txt_c(d,Vector2(W*.5,60),"Nenhuma foto ou vídeo",Color(.4,.4,.4),7)

# --------------------------------------------------------------- conquistas

func _app_conquistas(d: Control) -> void:
 var c=game.conquistas
 if c==null: return
 var feitas: int=c.feitas.size()
 _txt(d,Vector2(6,36),"%d/%d desbloqueadas"%[feitas,c.LISTA.size()],Color(.45,.35,.1),7)
 var y:=44.0-rolar
 for item in c.LISTA:
  var ok: bool=c.feita(item[0])
  var r:=Rect2(3,y,W-6,24)
  if y>26 and y<H:
   d.draw_rect(r,Color(1,.97,.85) if ok else Color(.86,.86,.84))
   d.draw_rect(Rect2(r.position+Vector2(3,5),Vector2(14,14)),Color(.9,.7,.15) if ok else Color(.6,.6,.6))
   var nome: String=item[1] if ok or not item[4] else "???"
   var desc: String=item[2] if ok or not item[4] else "Segredo."
   _txt(d,Vector2(21,y+10),nome,Color(.1,.1,.1) if ok else Color(.35,.35,.35),7)
   _txt(d,Vector2(21,y+20),desc,Color(.3,.3,.3),6)
  y+=26

## Notificação no topo da tela (como a do celular), mesmo com ele fechado.
var aviso: PanelContainer
var _aviso_titulo: Label
var _aviso_texto: Label
var _aviso_tempo:=0.0
var _avisos: Array=[]
func _montar_aviso() -> void:
 aviso=PanelContainer.new(); aviso.visible=false; aviso.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var estilo:=StyleBoxFlat.new(); estilo.bg_color=Color(.08,.08,.1,.94); estilo.border_color=Color(.9,.7,.15)
 estilo.set_border_width_all(2); estilo.set_content_margin_all(10); estilo.set_corner_radius_all(4)
 aviso.add_theme_stylebox_override("panel",estilo)
 var col:=VBoxContainer.new(); aviso.add_child(col)
 _aviso_titulo=Label.new(); _aviso_titulo.add_theme_font_override("font",fonte); _aviso_titulo.add_theme_font_size_override("font_size",16)
 _aviso_titulo.add_theme_color_override("font_color",Color(.95,.75,.2)); col.add_child(_aviso_titulo)
 _aviso_texto=Label.new(); _aviso_texto.add_theme_font_override("font",fonte_g); _aviso_texto.add_theme_font_size_override("font_size",32)
 _aviso_texto.add_theme_color_override("font_color",Color(1,1,1)); col.add_child(_aviso_texto)
 add_child(aviso)

func notificar(titulo: String,texto: String) -> void:
 _avisos.append([titulo,texto])
 game.sound.ui("seta")

func _tick_aviso(dt: float) -> void:
 if aviso==null: return
 if _aviso_tempo<=0 and not _avisos.is_empty():
  var a: Array=_avisos.pop_front()
  _aviso_titulo.text=a[0]; _aviso_texto.text=a[1]; _aviso_tempo=3.5
 if _aviso_tempo>0:
  _aviso_tempo-=dt
  aviso.visible=true
  aviso.reset_size()
  var tela_w: float=get_viewport().get_visible_rect().size.x
  # Desce do topo e sobe de volta.
  var entra: float=clampf((3.5-_aviso_tempo)/.25,0,1)*clampf(_aviso_tempo/.25,0,1)
  aviso.position=Vector2((tela_w-aviso.size.x)*.5,lerpf(-aviso.size.y-4,12,entra))
 else: aviso.visible=false

func _notas() -> Array:
 var o=game.objectives; var l: Array=[]
 if o==null: return l
 for e in o.collected: if e.begins_with("nota_") or e.begins_with("pista_"): l.append(e)
 return l

func _app_notas(d: Control) -> void:
 var o=game.objectives
 if lendo!="":
  _txt(d,Vector2(6,36),o.title(lendo),Color(.1,.1,.1),8)
  _txt_quebra(d,Vector2(6,50-rolar),o.text(lendo),Color(.15,.15,.15),7,W-12)
  return
 _txt(d,Vector2(6,36),"Objetivo",Color(.45,.35,.1),7)
 var h: float=_txt_quebra(d,Vector2(6,47),game.hud.objective.text,Color(.1,.1,.1),7,W-12)
 var itens:=_notas()
 var titulos: Array=[]
 for e in itens: titulos.append(o.title(e))
 if titulos.is_empty():
  _txt(d,Vector2(6,62+h),"Sem pistas ainda",Color(.4,.4,.4),7)
 else:
  var y0:=56.0+h
  for i in titulos.size():
   var r:=Rect2(4,y0+i*22,W-8,18)
   d.draw_rect(r,Color(1,1,.92) if i!=sel else Color(.85,.9,1))
   _txt(d,Vector2(8,r.position.y+12),titulos[i],Color(.1,.1,.1),7)
   alvos.append([r,func(): lendo=itens[i]])

func _app_mapa(d: Control) -> void:
 var s=game.school
 var andar: int=s.andar_de(game.player.position)
 if mapa_tex.is_empty(): _gerar_mapas()
 var tex: ImageTexture=mapa_tex[andar]
 var px:=2.0
 var cel: Vector2i=s.celula_de(game.player.position)
 var area:=Rect2(0,26,W,H-40)
 var ver:=area.size/px
 var origem:=Vector2(cel)-ver*.5
 d.draw_rect(area,Color(.10,.11,.12))
 d.draw_texture_rect_region(tex,area,Rect2(origem,ver))
 # Objetivo (losango amarelo) e Miguel (ponto vermelho piscando).
 if game.caminho!=null:
  var alvo: Vector3=game.caminho.alvo()
  var ac: Vector2=(Vector2(s.celula_de(alvo))-origem)*px+area.position
  ac=ac.clamp(area.position+Vector2(4,4),area.end-Vector2(4,4))
  d.draw_colored_polygon(PackedVector2Array([ac+Vector2(0,-4),ac+Vector2(4,0),ac+Vector2(0,4),ac+Vector2(-4,0)]),Color(1,.85,.2))
 var mc:=area.position+area.size*.5
 if int(Time.get_ticks_msec()/300)%2==0: d.draw_circle(mc,2.5,Color(1,.2,.2))
 var f: Vector3=game.player.facing
 d.draw_line(mc,mc+Vector2(f.x,f.z)*6,Color(1,.3,.3),1.0)
 var nome: String=s.ambiente_de(game.player.position)
 _txt(d,Vector2(4,H-6),("Térreo" if andar==0 else "Andar de cima")+(" · "+nome if nome!="" else ""),Color(.1,.1,.1),6)

## Planta limpa pixelada (1 px por célula), uma por andar.
func _gerar_mapas() -> void:
 var s=game.school
 for n in s.andares.size():
  var g=s.andares[n]
  var img:=Image.create(g.largura,g.altura,false,Image.FORMAT_RGBA8)
  img.fill(Color(0,0,0,0))
  for r in g.altura:
   for c in g.largura:
    var ch: String=g.ch(c,r)
    var cor:=Color(0,0,0,0)
    if ch==" ": cor=Color(0,0,0,0)
    elif ch=="D": cor=Color(.3,.55,.35)
    elif ch in ["#","W","G"]: cor=Color(.25,.26,.28)
    elif ch=="-": cor=Color(.4,.41,.43)
    else:
     var piso: String=g.piso(c,r)
     var nome: String=s.ambiente_celula[n].get(Vector2i(c,r),"")
     var sala: bool=s.rooms.has(nome) and s.rooms[nome]["sala"]
     cor=Color(.86,.84,.78) if sala else (Color(.55,.57,.55) if piso=="," else Color(.70,.72,.70))
     if g.e_escada(c,r): cor=Color(.9,.75,.4)
    img.set_pixel(c,r,cor)
  mapa_tex.append(ImageTexture.create_from_image(img))

func _tela_gameover(d: Control) -> void:
 d.draw_rect(Rect2(0,0,W,H),Color(.05,0,0))
 _txt_c(d,Vector2(W*.5,H*.42),"GAME",Color(.9,.1,.1),20)
 _txt_c(d,Vector2(W*.5,H*.42+22),"OVER",Color(.9,.1,.1),20)
 var r:=Rect2(18,H*.66,W-36,22)
 d.draw_rect(r,Color(.25,.05,.05)); d.draw_rect(r,Color(.8,.2,.2),false,1.0)
 _txt_c(d,r.get_center()+Vector2(0,3),"Tentar de novo",Color(1,1,1),8)
 alvos.append([r,_tentar_de_novo])

func _trinca(d: Control) -> void:
 var c:=Vector2(PW*.62,PH*.3); var b:=Color(.85,.85,.9,.85)
 for k in [Vector2(-50,-40),Vector2(40,-30),Vector2(-30,120),Vector2(30,200),Vector2(-60,60),Vector2(55,80)]:
  var meio: Vector2=c+k*.5+Vector2(k.y,-k.x).normalized()*6
  d.draw_polyline(PackedVector2Array([c,meio,c+k]),b,1.0)
 d.draw_circle(c,3,b)

# ------------------------------------------------------------------ texto

func _pixel(caminho: String) -> FontFile:
 var f: FontFile=load(caminho).duplicate()
 f.antialiasing=TextServer.FONT_ANTIALIASING_NONE
 f.hinting=TextServer.HINTING_NONE
 f.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_DISABLED
 f.force_autohinter=false
 return f
## Tamanho pedido → fonte pixel em múltiplo exato do tamanho nativo.
func _f(tam: int) -> Array:
 if tam<=8: return [fonte,8]
 if tam<=16: return [fonte_g,16]
 return [fonte_g,32]

func _txt(d: Control,p: Vector2,t: String,cor: Color,tam: int) -> void:
 var f: Array=_f(tam)
 d.draw_string(f[0],p.round(),t,HORIZONTAL_ALIGNMENT_LEFT,-1,f[1],cor)
func _txt_c(d: Control,p: Vector2,t: String,cor: Color,tam: int,sombra:=false) -> void:
 var f: Array=_f(tam)
 var w: float=f[0].get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,f[1]).x
 if sombra: d.draw_string(f[0],(p-Vector2(w*.5,0)).round()+Vector2.ONE,t,HORIZONTAL_ALIGNMENT_LEFT,-1,f[1],Color(0,0,0,.7))
 d.draw_string(f[0],(p-Vector2(w*.5,0)).round(),t,HORIZONTAL_ALIGNMENT_LEFT,-1,f[1],cor)
## Texto com quebra; devolve a altura usada. medir=true só mede.
func _txt_quebra(d: Control,p: Vector2,t: String,cor: Color,tam: int,largura: float,medir:=false) -> float:
 var f: Array=_f(tam); var fo: Font=f[0]; tam=f[1]
 var linhas: Array=[]; var atual:=""
 for palavra in t.replace("\n"," \n ").split(" "):
  if palavra=="\n": linhas.append(atual); atual=""; continue
  var teste: String=(atual+" "+palavra).strip_edges()
  if fo.get_string_size(teste,HORIZONTAL_ALIGNMENT_LEFT,-1,tam).x>largura and atual!="": linhas.append(atual); atual=palavra
  else: atual=teste
 if atual!="": linhas.append(atual)
 if not medir:
  for i in linhas.size(): d.draw_string(fo,(p+Vector2(0,i*(tam+2))).round(),linhas[i],HORIZONTAL_ALIGNMENT_LEFT,-1,tam,cor)
 return linhas.size()*(tam+2)

# ------------------------------------------------------------------ papel de parede

## Empanado em pixel art (gerado por código): fundo laranja e um nuggetão.
func _papel_empanado() -> ImageTexture:
 var img:=Image.create(W,H,false,Image.FORMAT_RGBA8)
 for y in H:
  for x in W:
   var t: float=float(y)/H
   img.set_pixel(x,y,Color(.95,.55,.18).lerp(Color(.55,.18,.10),t))
 var c:=Vector2(W*.5,H*.52)
 var rng:=RandomNumberGenerator.new(); rng.seed=7
 for y in H:
  for x in W:
   var p:=Vector2(x,y)-c
   var ang:=p.angle()
   var raio:=46.0+6.0*sin(ang*3.0+1.0)+4.0*sin(ang*5.0)+3.0*sin(ang*7.0+2.0)
   var e:=Vector2(p.x,p.y*1.25).length()
   if e<raio:
    var k:=1.0-e/raio
    var base:=Color(.72,.45,.18).lerp(Color(.95,.72,.35),clampf(k*1.6,0,1))
    if posmod(x*7+y*13+x*y,9)==0: base=base.lightened(.18)   # farelo
    if posmod(x*11+y*3,13)==0: base=base.darkened(.15)
    if p.y<-raio*.35 and p.x<-raio*.1 and k>.35: base=base.lightened(.12)   # brilho
    img.set_pixel(x,y,base)
   elif e<raio+1.5: img.set_pixel(x,y,Color(.35,.18,.06))
 # Farelos soltos.
 for i in 40:
  var px:=int(rng.randf_range(4,W-4)); var py:=int(rng.randf_range(20,H-20))
  img.set_pixel(px,py,Color(.92,.7,.35))
 return ImageTexture.create_from_image(img)
