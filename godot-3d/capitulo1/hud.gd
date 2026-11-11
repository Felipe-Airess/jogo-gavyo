extends "res://prototipo/hud.gd"
var gallery_button: Button
var suspicion_bar: ProgressBar
var suspicion: Label
var rec: Label
var escape_prompt: Label
var escape_row: Control
var escape_black: ColorRect

var luz_label: Label
var olho_arte: Control  # olho desenhado + arco de vigilância
var _olho_abertura:=1.0
var olho: Label      # cozinha: OLHANDO / DE COSTAS / AGORA, grande e central
var marcador: Control  # objetivo no [Tab]: losango no próximo ponto da rota
var marcador_texto: Label
var titulo: Label
var creditos_painel: Panel
var creditos_texto: RichTextLabel
const CREDITOS:="[b]GAVIÃO — CAPÍTULO 1[/b]\n\n[b]Criação[/b]\nFelipe — história, direção, personagens e testes\n\n[b]Animações[/b]\nQuaternius — Universal Animation Library (CC0)\nMixamo (Adobe)\nUthana (geradas por Felipe)\n\n[b]Modelos[/b]\nKenney — Furniture Kit, City Kit Suburban, Car Kit (CC0)\n\n[b]Sons[/b]\nKenney — Impact Sounds, RPG Audio, Interface Sounds (CC0)\nartisticdude — OpenGameArt (CC0)\nTinyWorlds — OpenGameArt (CC0)\nCoração, cantarolar e estalo de susto: gerados no projeto\n\n[b]Fonte[/b]\nWork Sans — SIL Open Font License 1.1\n\n[b]Motor[/b]\nGodot Engine — licença MIT\n\n[K] fechar"
func alternar_creditos() -> void:
 if creditos_painel==null:
  creditos_painel=Panel.new(); root.add_child(creditos_painel)
  var fundo=StyleBoxFlat.new(); fundo.bg_color=Color(.015,.017,.024,.98); fundo.set_corner_radius_all(6)
  creditos_painel.add_theme_stylebox_override("panel",fundo)
  creditos_texto=RichTextLabel.new(); creditos_texto.bbcode_enabled=true; creditos_painel.add_child(creditos_texto)
  creditos_texto.text=CREDITOS+"\n\n[b]Licença do Godot Engine[/b]\n"+Engine.get_license_text()
  creditos_painel.visible=false
 creditos_painel.visible=not creditos_painel.visible
 var tela=get_viewport().get_visible_rect().size
 creditos_painel.size=tela*Vector2(.8,.86); creditos_painel.position=tela*Vector2(.1,.07)
 creditos_texto.position=Vector2(24,20); creditos_texto.size=creditos_painel.size-Vector2(48,40)
 creditos_texto.scroll_to_line(0)
var objetivo_ate:=0
var objetivo_ultimo:=""
func mostrar_objetivo(segundos:=4.0) -> void:
 objetivo_ate=Time.get_ticks_msec()+int(segundos*1000)
func setup(owner_game: Node3D) -> void:
 super.setup(owner_game)
 if OS.is_debug_build():
  gallery_button=Button.new();gallery_button.text="Galeria de personagens · F10"
  gallery_button.custom_minimum_size=Vector2(300,52);root.add_child(gallery_button)
  gallery_button.pressed.connect(game.open_gallery)
 suspicion=label(root,18)
 luz_label=label(root,15)
 marcador=Control.new(); marcador.mouse_filter=Control.MOUSE_FILTER_IGNORE
 marcador.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(marcador)
 marcador.draw.connect(_desenhar_marcador)
 marcador_texto=label(root,16); marcador_texto.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 marcador_texto.add_theme_color_override("font_outline_color",Color(0,0,0,.85)); marcador_texto.add_theme_constant_override("outline_size",6)
 olho=label(root,24); olho.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; olho.visible=false
 olho_arte=Control.new(); olho_arte.mouse_filter=Control.MOUSE_FILTER_IGNORE; olho_arte.visible=false; root.add_child(olho_arte)
 olho_arte.draw.connect(_desenhar_olho)
 olho.add_theme_color_override("font_outline_color",Color(0,0,0,.9)); olho.add_theme_constant_override("outline_size",10)
 titulo=label(root,72); titulo.text="G A V I Ã O"; titulo.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 titulo.add_theme_color_override("font_color",Color(.86,.88,.92))
 titulo.add_theme_color_override("font_outline_color",Color(0,0,0,.8)); titulo.add_theme_constant_override("outline_size",8)
 suspicion_bar=ProgressBar.new(); suspicion_bar.show_percentage=false; root.add_child(suspicion_bar)
 rec=label(root,20)
 escape_prompt=label(root,24)
 escape_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 escape_prompt.visible=false
 escape_row=Control.new(); escape_row.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(escape_row); escape_row.draw.connect(_draw_escape_sequence)
 var death_layer=CanvasLayer.new(); death_layer.layer=100; add_child(death_layer)
 var death_root=Control.new(); death_root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 death_layer.add_child(death_root)
 escape_black=rectangle(death_root,Color.BLACK)
 escape_black.visible=false

func update(dt: float) -> void:
 super.update(dt)
 var size=get_viewport().get_visible_rect().size
 if gallery_button!=null:
  gallery_button.visible=not game.started or game.paused
  gallery_button.position=Vector2(maxf(8,size.x-320),size.y-70)
 var cinematic=game.phase in ["intro","sighting","discovery","gate_jump","ending","cozinha","laboratorio","danca"]
 message.modulate=Color.WHITE
 vitals.visible=not cinematic
 # HUD mínimo (Felipe): objetivo só quando muda (6 s) ou com [Tab].
 objective.visible=game.started and not cinematic and (Time.get_ticks_msec()<objetivo_ate or Input.is_physical_key_pressed(KEY_TAB))
 top_bar.visible=cinematic and not game.paused
 bottom_bar.visible=cinematic and not game.paused
 objective.text="Busque a bolsa no terceiro de Informática, no andar superior."
 if game.bag_found: objective.text="Desça e descubra o que acontece no pátio de química."
 if game.video_recorded: objective.text="Saia pulando o portão 1."
 if game.phase=="chase": objective.text="FUJA · quebre a visão antes de se esconder."
 if game.phase=="intro":
  var ab=game.abertura
  message.text="" if ab==null else ("%s: %s"%[ab.falante,ab.legenda] if ab.legenda!="" else "")
 elif game.phase=="cozinha" and game.cozinha!=null:
  var cz=game.cozinha
  if cz.estado=="jogo":
   # Legenda segue o estado (antes dizia "espere" até enquanto Miguel andava).
   if cz.janela_aberta(): message.text=game.objectives.text("cozinha_agora"); message.modulate=Color(1,.95,.55)
   elif cz.passo>=0: message.text=""
   elif cz.olhar=="virando": message.text=game.objectives.text("cozinha_vira"); message.modulate=Color(1,.7,.35)
   else: message.text=game.objectives.text("cozinha_espera"); message.modulate=Color(.7,.7,.72)
  else: message.text=""
  _olho(cz,size)
 elif game.phase=="laboratorio" and game.laboratorio!=null:
  var lab=game.laboratorio
  if lab.estado=="esconder": message.text=game.objectives.text("lab_esconder"); message.modulate=Color(1,.85,.45)
  elif lab.estado=="escondido": message.text=game.objectives.text("lab_parado"); message.modulate=Color(.75,.75,.8)
  else: message.text=""
 elif game.phase=="sighting": message.text="Um desconhecido segue para o corredor."
 elif game.phase=="discovery": message.text="A gravação continua." if game.discovery_clock<5.7 else "Miguel paralisa por um instante."
 elif game.phase=="gate_jump": message.text=""
 elif game.phase=="ending":
  var t: float=game.ending_clock
  if t>=3.5 and t<6.5: message.text="Enviando vídeo…  %d%%"%int(clampf((t-3.5)/2.6,0,1)*100)
  elif t>=16.0: message.text="CAPÍTULO 1 CONCLUÍDO"
  else: message.text=""
 if game.phase!="cozinha" and olho!=null: olho.visible=false; olho_arte.visible=false
 _marcador()
 suspicion.position=Vector2(18,70)
 var level=game.vigilance_level()
 suspicion.visible=level>.10
 if game.objectives!=null:
  suspicion.text=game.objectives.text("vigilancia")+" %d%%"%roundi(level*100)
 suspicion.modulate=Color(1,.8,.35)
 suspicion_bar.position=Vector2(18,102); suspicion_bar.size=Vector2(minf(260,size.x*.65),10)
 suspicion_bar.visible=suspicion.visible; suspicion_bar.value=level*100
 # Luz sobre Miguel (percepção dos cultistas): sombra esconde, luz expõe.
 var jogando: bool=game.phase in ["investigate","chase"] and not game.paused and not game.player.hidden
 # Só com cultista por perto (HUD mínimo).
 var algum_perto: bool=game.enemies.any(func(e): return not e.dead and e.position.distance_to(game.player.position)<12.0)
 luz_label.visible=jogando and game.percepcao!=null and algum_perto
 if luz_label.visible:
  var l: float=game.percepcao.luz
  luz_label.text="◐ na sombra" if l<.3 else ("◑ meia-luz" if l<.65 else "● na luz")
  luz_label.modulate=Color(.55,.6,.7,.85) if l<.3 else (Color(.85,.8,.6,.9) if l<.65 else Color(1,.9,.5))
  luz_label.position=Vector2(18,118 if suspicion.visible else 70)
 if game.objectives!=null and not cinematic and not game.bag_found:
  objective.text=game.objectives.text("objetivo_bolsa" if game.objectives.has_key() else "objetivo_chave")
 if game.fluxo!=null and not cinematic and game.phase!="chase":
  var fluxo_texto: String=game.fluxo.objetivo()
  if not fluxo_texto.is_empty(): objective.text=fluxo_texto
 if objective.text!=objetivo_ultimo:
  objetivo_ultimo=objective.text; mostrar_objetivo(6.0)
 rec.position=Vector2(size.x-180,25)
 rec.text="● REC %02d s"%int(game.record_time) if game.recording and game.phase in ["investigate","discovery"] else ""
 rec.modulate=Color(.9,.22,.19)
 if game.player.state=="attack" and game.fatigue>.35:
  prompt.text="RESPIRAÇÃO PESADA"
 if game.phase=="escaped":
  menu.text="CAPÍTULO 1 CONCLUÍDO\n\nMiguel escapou com a gravação.\nOs amigos agora sabem do culto.\n\n[Enter] Jogar novamente    ·    [K] Créditos"
  if game.touch!=null: menu.text=menu.text.replace("[Enter]","Toque:")
 elif not game.started and game.touch!=null:
  menu.text="GAVIÃO\nDEPOIS DO ALMOÇO\n\nUma escola vazia. Vozes que não deveriam estar ali.\n\nToque para começar\n\nCelular deitado · fones recomendados"
 elif game.paused and game.started:
  menu.text="PAUSADO\n\n[Esc] Voltar · [R] Checkpoint · Brilho %d%% [-] [+]\n"%roundi(game.brilho*100)+"\nWASD mover · mouse olhar\nShift correr · Ctrl agachar\nEspaço interagir / porta / parkour\nAgarrão: repita a sequência com WASD ou setas\nV vídeo · L lanterna após bolsa\nT arremessar objeto · F fresta · F3 filtro ligado/desligado"
  if game.touch!=null: menu.text="PAUSADO\n\nToque para voltar\n\nEsquerda: mover (até a borda corre)\nDireita: arrastar para olhar\nBotões: ação,\nagachar, gravar, luz, fresta, comer"
 # Tela de título: escola à noite ao fundo, logo grande.
 titulo.visible=not game.started and not (creditos_painel!=null and creditos_painel.visible)
 menu.visible=not (creditos_painel!=null and creditos_painel.visible)
 # O celular é o menu de tudo (Felipe, 09/11): esconde o texto de menu/pausa.
 if game.get("celular")!=null and (not game.started or game.celular.visivel()):
  menu.visible=false; panel.visible=false
 if game.get("celular")!=null and not game.started:
  titulo.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 if not game.started:
  panel.color=Color(.012,.014,.02,.28)
  titulo.position=Vector2(size.x*.05,size.y*.08); titulo.size=Vector2(size.x*.5,100)
  menu.position=Vector2(size.x*.2,size.y*.42)
  menu.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  menu.text="DEPOIS DO ALMOÇO\n\nUma escola vazia. Vozes que não deveriam estar ali.\n\n"+("Toque para começar" if game.touch!=null else "[Enter] Começar    ·    [C] Continuar    ·    [K] Créditos")+"\n\nBrilho %d%%  [-] [+]   ·   fones recomendados"%roundi(game.brilho*100)
 else:
  panel.color=Color(.012,.014,.02,.94); menu.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 if game.walk_mode:
  rec.text="PASSEIO DEBUG · F9 sair"; rec.position.x=size.x-300; rec.modulate=Color(.8,1,.85)
  if game.paused: menu.text="PASSEIO DEBUG\n\nEsc: voltar\nF9: sair e retomar checkpoint\n\nWASD mover · Shift correr · Ctrl agachar\nEspaço: abrir/fechar porta · F3: filtro"
 # Terror: sem barra de jogo de luta. Vida só aparece ferido; itens só quando há.
 var parts: Array[String]=[]
 if game.player.health<99: parts.append("FERIDO" if game.player.health>35 else "MUITO FERIDO")
 if game.food>0: parts.append("EMPANADO %d/5"%game.food)
 if game.knife: parts.append("FACA")
 if game.objectives!=null:
  if game.objectives.has_key(): parts.append(game.objectives.text("chave_inventario"))
  if game.finisher_item_available: parts.append(game.objectives.text("finalizador_inventario"))
  if game.bag_found: parts.append(game.objectives.text("celular"))
 vitals.text="   ".join(parts)
 vitals.modulate=Color(1,.55,.5) if game.player.health<=35 else Color(1,1,1,.85)
 if game.touch!=null:
  # No celular, dicas citam os botões; mensagem acima dos botões.
  for item in [message,prompt]: item.text=touch_text(item.text)
  message.position.y=minf(message.position.y,size.y*.55)

 escape_prompt.visible=game.escape.active and not game.paused
 escape_row.visible=escape_prompt.visible
 escape_prompt.position=Vector2(size.x*.1,size.y*.93)
 escape_prompt.size=Vector2(size.x*.8,40)
 escape_prompt.text="Toque nas setas, da esquerda para a direita" if game.touch!=null else "WASD ou setas · da esquerda para a direita"
 escape_row.queue_redraw()
 if game.escape.active:
  message.text=""; prompt.text=""; vitals.visible=false; objective.visible=false
 show_escape_blackout((game.phase=="ending" and game.ending_clock>=6.5 and game.ending_clock<6.9) or (game.escape_blackout>0 and game.escape_blackout<=game.PRETO) or (game.phase=="intro" and game.abertura!=null and game.abertura.preto()) or (game.phase=="duto" and game.ventilacao!=null and game.ventilacao.preto()) or (game.morte!=null and game.morte.preto()))

func show_escape_blackout(on: bool) -> void:
 escape_black.size=get_viewport().get_visible_rect().size
 escape_black.visible=on

## Agarrão (Felipe, 10/11: "minigames mais interativos, interface mais massa").
## Teclas de verdade (com relevo, a atual pulsando, as feitas afundadas),
## cabo de guerra Miguel ⟷ cultista no lugar do contador e retorno a cada tecla.
var agarrao_ok_t:=-10.0
var agarrao_erro_t:=-10.0
func _draw_escape_sequence() -> void:
 if not game.escape.active or game.paused: return
 var c: Control=escape_row
 var tela: Vector2=get_viewport().get_visible_rect().size
 var agora: float=Time.get_ticks_msec()/1000.0
 var esc=game.escape
 var n: int=esc.sequence.size()
 var tecla: float=clampf(tela.x/(n+3),44,78)
 var base_y: float=tela.y*.74   # parte de baixo: os dois brigando ficam à vista
 var esquerda: float=(tela.x-tecla*1.12*n)*.5
 # Fundo escurecido atrás do painel.
 c.draw_rect(Rect2(0,base_y-tecla*1.7,tela.x,tecla*3.3),Color(0,0,0,.45))
 # Título.
 var fonte: Font=_fonte_pixel()
 var titulo:="SOLTE-SE!"
 var tremor: Vector2=Vector2(sin(agora*47.0),cos(agora*39.0))*(3.0 if agora-agarrao_erro_t<.35 else 1.0)
 var tam_t:=int(tecla*.7)
 var larg: float=fonte.get_string_size(titulo,HORIZONTAL_ALIGNMENT_LEFT,-1,tam_t).x
 c.draw_string(fonte,Vector2((tela.x-larg)*.5,base_y-tecla*1.05)+tremor,titulo,HORIZONTAL_ALIGNMENT_LEFT,-1,tam_t,Color(1,.92,.75))
 # Teclas.
 for i in n:
  var feita: bool=i<esc.cursor; var atual: bool=i==esc.cursor
  var pulo: float=0.0
  if atual: pulo=.08*sin(agora*12.0)
  if i==esc.cursor-1 and agora-agarrao_ok_t<.18: pulo=.18*(1.0-(agora-agarrao_ok_t)/.18)
  var t: float=tecla*(1.12 if atual else .9)*(1.0+pulo)
  var centro:=Vector2(esquerda+tecla*1.12*(i+.5),base_y)
  var afunda: float=t*.08 if feita else 0.0
  var r:=Rect2(centro-Vector2(t,t)*.5+Vector2(0,afunda),Vector2(t,t))
  var cor_tecla: Color=Color(.22,.55,.32) if feita else (Color(.95,.9,.82) if atual else Color(.32,.32,.36))
  var cor_sombra: Color=cor_tecla.darkened(.55)
  if not feita: c.draw_rect(Rect2(r.position+Vector2(0,t*.1),r.size),cor_sombra)   # relevo
  c.draw_rect(r,cor_tecla)
  c.draw_rect(r.grow(-t*.06),cor_tecla.lightened(.12))
  c.draw_rect(r,Color(0,0,0,.8),false,2.0)
  if atual: c.draw_rect(r.grow(4+3*sin(agora*12.0)),Color(1,.85,.4,.8),false,3.0)
  var cor_seta: Color=Color(.92,1,.92) if feita else (Color(.15,.08,.05) if atual else Color(.7,.7,.72))
  draw_escape_arrow(c,r.get_center(),esc.sequence[i],t*.26,cor_seta)
 # Cabo de guerra: tempo puxa para o cultista; acertos puxam para Miguel.
 var frac_t: float=esc.remaining/maxf(.01,esc.limit)
 var frac_s: float=float(esc.cursor)/maxf(1,n)
 # Começa no meio; cada acerto puxa para Miguel, o tempo puxa para o cultista.
 var forca: float=clampf(.5+frac_s*.5-(1.0-frac_t)*.5,0,1)
 var bw: float=minf(tela.x*.62,520.0); var bh:=18.0
 var bx: float=(tela.x-bw)*.5; var by: float=base_y+tecla*.95
 c.draw_rect(Rect2(bx-2,by-2,bw+4,bh+4),Color(0,0,0,.85))
 c.draw_rect(Rect2(bx,by,bw*forca,bh),Color(.35,.8,.45))
 c.draw_rect(Rect2(bx+bw*forca,by,bw*(1.0-forca),bh),Color(.75,.12,.10))
 c.draw_rect(Rect2(bx+bw*forca-3,by-6,6,bh+12),Color(1,.95,.8))
 var tam_l:=16
 c.draw_string(fonte,Vector2(bx,by+bh+18),"MIGUEL",HORIZONTAL_ALIGNMENT_LEFT,-1,tam_l,Color(.6,1,.65))
 var lc: float=fonte.get_string_size("CULTISTA",HORIZONTAL_ALIGNMENT_LEFT,-1,tam_l).x
 c.draw_string(fonte,Vector2(bx+bw-lc,by+bh+18),"CULTISTA",HORIZONTAL_ALIGNMENT_LEFT,-1,tam_l,Color(1,.5,.45))
 # Clarão de acerto / vermelho de erro.
 var ok: float=agora-agarrao_ok_t
 if ok<.12: c.draw_rect(Rect2(Vector2.ZERO,tela),Color(1,1,1,.18*(1.0-ok/.12)))
 var er: float=agora-agarrao_erro_t
 if er<.3: c.draw_rect(Rect2(Vector2.ZERO,tela),Color(.8,0,0,.35*(1.0-er/.3)))

var _fonte_px: Font
func _fonte_pixel() -> Font:
 if _fonte_px==null:
  var f: FontFile=load("res://capitulo1/assets/kenney/fontes/kenney_pixel.ttf").duplicate()
  f.antialiasing=TextServer.FONT_ANTIALIASING_NONE; f.hinting=TextServer.HINTING_NONE
  _fonte_px=f
 return _fonte_px

func draw_escape_arrow(canvas: Control,at: Vector2,code: int,radius: float,color: Color) -> void:
 var direction=Vector2.UP
 match code:
  KEY_RIGHT: direction=Vector2.RIGHT
  KEY_DOWN: direction=Vector2.DOWN
  KEY_LEFT: direction=Vector2.LEFT
 var side=direction.orthogonal()
 canvas.draw_line(at-direction*radius,at+direction*radius,color,4,true)
 canvas.draw_line(at+direction*radius,at+side*radius*.65,color,4,true)
 canvas.draw_line(at+direction*radius,at-side*radius*.65,color,4,true)

const TOUCH_NAMES:={"[Espaço]":"[AÇÃO]","[V]":"[GRAVAR]","[F]":"[FRESTA]","[L]":"[LUZ]","[E]":"[COMER]","[T]":""}
func touch_text(text: String) -> String:
 for key in TOUCH_NAMES: text=text.replace(key,TOUCH_NAMES[key])
 return text


## Indicador grande da cozinha: o jogador sempre sabe para onde ele olha.
func _olho(cz,size: Vector2) -> void:
 olho.visible=cz.estado=="jogo" and not game.paused
 olho_arte.visible=olho.visible
 if not olho.visible: return
 olho_arte.size=Vector2(150,150); olho_arte.position=Vector2(size.x*.5-75,size.y*.03)
 olho.size=Vector2(size.x,36); olho.position=Vector2(0,size.y*.03+150)
 var alvo:=0.0 if cz.olhar=="longe" else (.45 if cz.olhar in ["virando","desvirando"] else 1.0)
 _olho_abertura=lerpf(_olho_abertura,alvo,.18)
 olho_arte.queue_redraw()
 var pulso:=.75+.25*sin(Time.get_ticks_msec()*.012)
 match cz.olhar:
  "longe":
   olho.text="DE COSTAS — AGORA" if cz.passo<0 else "DE COSTAS"
   olho.add_theme_color_override("font_color",Color(.55,1,.55).lerp(Color.WHITE,.35*pulso))
  "virando":
   olho.text="VAI VIRAR…"
   olho.add_theme_color_override("font_color",Color(1,.75,.3))
  _:
   olho.text="OLHANDO"
   olho.add_theme_color_override("font_color",Color(1,.3,.25,pulso))

## Marcador do objetivo (Felipe, 09/11): segurando [Tab], um losango no próximo
## ponto da rota; fora da tela, uma seta na borda apontando para lá.
var _marca_pos:=Vector2.ZERO
var _marca_fora:=false
var _marca_ang:=0.0
func _marcador() -> void:
 var mostrar: bool=game.started and not game.paused and game.caminho!=null and game.phase in ["investigate","chase"] and Input.is_physical_key_pressed(KEY_TAB)
 marcador.visible=mostrar; marcador_texto.visible=mostrar
 if not mostrar: return
 var cam: Camera3D=game.view.camera
 var tela: Vector2=get_viewport().get_visible_rect().size
 var ponto: Vector3=game.caminho.proximo_ponto()+Vector3.UP*1.2
 var atras: bool=cam.is_position_behind(ponto)
 var sp: Vector2=cam.unproject_position(ponto)
 if atras: sp=tela-sp
 var margem:=48.0
 var dentro: bool=not atras and Rect2(Vector2.ONE*margem,tela-Vector2.ONE*margem*2).has_point(sp)
 var centro: Vector2=tela*.5
 if not dentro:
  var d: Vector2=(sp-centro)
  if d.length()<1: d=Vector2.DOWN
  var esc: float=minf((tela.x*.5-margem)/maxf(.001,absf(d.x)),(tela.y*.5-margem)/maxf(.001,absf(d.y)))
  sp=centro+d*esc; _marca_ang=d.angle()
 _marca_pos=sp; _marca_fora=not dentro
 marcador_texto.text="%s · %d m"%[game.caminho.nome_objetivo(),roundi(game.caminho.distancia())]
 marcador_texto.size=Vector2(280,24)
 marcador_texto.position=Vector2(clampf(sp.x-140,8,tela.x-288),clampf(sp.y+20,8,tela.y-40))
 marcador.queue_redraw()

func _desenhar_marcador() -> void:
 var cor:=Color(1,.92,.55,.95)
 var p: Vector2=_marca_pos
 if _marca_fora:
  var f:=Vector2.from_angle(_marca_ang)
  var l:=f.orthogonal()
  marcador.draw_colored_polygon(PackedVector2Array([p+f*16,p-f*10+l*11,p-f*4,p-f*10-l*11]),cor)
 else:
  var pts:=PackedVector2Array([p+Vector2(0,-13),p+Vector2(10,0),p+Vector2(0,13),p+Vector2(-10,0)])
  marcador.draw_colored_polygon(pts,Color(0,0,0,.5))
  marcador.draw_polyline(PackedVector2Array([pts[0],pts[1],pts[2],pts[3],pts[0]]),cor,2.5)
  marcador.draw_circle(p,3.0,cor)

## Olho da cozinha: aberto e vermelho quando ele olha, semicerrado quando vira,
## fechado (verde) de costas. O arco em volta enche com a vigilância.
func _desenhar_olho() -> void:
 var cz=game.cozinha
 if cz==null: return
 var c:=olho_arte.size*.5; var r:=62.0
 var v: float=clampf(cz.vigilancia,0,1)
 var pulso:=.5+.5*sin(Time.get_ticks_msec()*.012)
 olho_arte.draw_circle(c,r+10,Color(0,0,0,.45))
 olho_arte.draw_arc(c,r+4,0,TAU,64,Color(1,1,1,.12),6,true)
 if v>.005:
  var cor_v:=Color(1,.85,.3).lerp(Color(1,.15,.1),v)
  if v>.7: cor_v.a=.7+.3*pulso
  olho_arte.draw_arc(c,r+4,-PI*.5,-PI*.5+TAU*v,64,cor_v,6,true)
 var ab:=_olho_abertura
 var cor:=Color(.5,1,.55) if ab<.2 else (Color(1,.7,.3) if ab<.8 else Color(1,.28,.22))
 var w:=46.0; var h:=maxf(2.0,30.0*ab)
 var pts:=PackedVector2Array()
 for i in 25:
  var t:=float(i)/24.0; pts.append(c+Vector2(lerpf(-w,w,t),-sin(t*PI)*h))
 for i in range(1,24):
  var t:=1.0-float(i)/24.0; pts.append(c+Vector2(lerpf(-w,w,t),sin(t*PI)*h))
 if ab>.15:
  olho_arte.draw_colored_polygon(pts,Color(.92,.88,.82,.9))
  var ir:=minf(h,20.0)
  olho_arte.draw_circle(c,ir,cor.darkened(.15))
  olho_arte.draw_circle(c,ir*.45,Color(0,0,0))
  olho_arte.draw_circle(c+Vector2(-ir*.35,-ir*.35),ir*.18,Color(1,1,1,.8))
 pts.append(pts[0])
 olho_arte.draw_polyline(pts,cor,3,true)
 if ab<.2:
  for k in [-30,-12,12,30]:
   olho_arte.draw_line(c+Vector2(k,2),c+Vector2(k*1.15,14),cor,3,true)
