extends CanvasLayer
## Mira, dica de interação e pensamentos do Miguel (texto embaixo, sem pausar).
var mira: Label
var dica: Label
var pensamento: Label
var _fila: Array=[]
var tela_preta: ColorRect
var cartela_txt: Label
var celular: PanelContainer
var celular_txt: Label
var _relogio:=0.0

func _ready() -> void:
 var fonte: Font=load("res://prototipo/interface.ttf")
 var tela:=Control.new(); tela.set_anchors_preset(Control.PRESET_FULL_RECT); tela.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(tela)
 var meio:=VBoxContainer.new(); meio.set_anchors_preset(Control.PRESET_FULL_RECT); meio.alignment=BoxContainer.ALIGNMENT_CENTER; meio.mouse_filter=Control.MOUSE_FILTER_IGNORE; tela.add_child(meio)
 mira=_label(fonte,20,Color(1,1,1,.6),meio); mira.text="•"
 dica=_label(fonte,16,Color(1,1,1,.85),meio)
 var baixo:=MarginContainer.new(); baixo.set_anchors_preset(Control.PRESET_FULL_RECT); baixo.mouse_filter=Control.MOUSE_FILTER_IGNORE
 baixo.add_theme_constant_override("margin_bottom",48); baixo.add_theme_constant_override("margin_left",120); baixo.add_theme_constant_override("margin_right",120); tela.add_child(baixo)
 pensamento=_label(fonte,19,Color(.96,.95,.9),baixo); pensamento.size_flags_vertical=Control.SIZE_SHRINK_END
 pensamento.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 pensamento.add_theme_constant_override("outline_size",6); pensamento.add_theme_color_override("font_outline_color",Color(0,0,0,.85))
 # Celular: painel no canto inferior direito com as mensagens.
 celular=PanelContainer.new(); celular.visible=false; tela.add_child(celular)
 celular.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); celular.offset_left=-330; celular.offset_top=-300; celular.offset_right=-30; celular.offset_bottom=-30
 var est:=StyleBoxFlat.new(); est.bg_color=Color(.04,.05,.07,.92); est.corner_radius_top_left=14; est.corner_radius_top_right=14; est.corner_radius_bottom_left=14; est.corner_radius_bottom_right=14
 est.content_margin_left=16; est.content_margin_right=16; est.content_margin_top=14; est.content_margin_bottom=14; celular.add_theme_stylebox_override("panel",est)
 celular_txt=_label(fonte,15,Color(.9,.92,.95),celular); celular_txt.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT; celular_txt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 # Tela preta com texto (passagens de tempo, game over, fim).
 tela_preta=ColorRect.new(); tela_preta.color=Color(0,0,0,0); tela_preta.set_anchors_preset(Control.PRESET_FULL_RECT); tela_preta.mouse_filter=Control.MOUSE_FILTER_IGNORE; tela.add_child(tela_preta)
 cartela_txt=_label(fonte,26,Color(1,1,1,0),tela_preta); cartela_txt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cartela_txt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 cartela_txt.offset_left=120; cartela_txt.offset_right=-120
 cartela_txt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func _label(f: Font,tam: int,cor: Color,pai: Control) -> Label:
 var l:=Label.new(); l.add_theme_font_override("font",f); l.add_theme_font_size_override("font_size",tam)
 l.add_theme_color_override("font_color",cor); l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.mouse_filter=Control.MOUSE_FILTER_IGNORE; pai.add_child(l); return l

## Enfileira um pensamento (texto provisório até o Felipe gravar/escrever).
func pensar(texto: String,duracao:=3.5) -> void:
 _fila.append([texto,duracao])

func _process(dt: float) -> void:
 _relogio-=dt
 if _relogio<=0:
  if _fila.is_empty(): pensamento.text=""
  else:
   var p=_fila.pop_front(); pensamento.text=p[0]; _relogio=p[1]

## Mostra o celular com mensagens (cada item: "Nome: texto").
func mostrar_celular(msgs: Array,duracao:=7.0) -> void:
 celular_txt.text="\n\n".join(msgs); celular.visible=true
 get_tree().create_timer(duracao).timeout.connect(func(): celular.visible=false)

## Escurece, mostra um texto e chama `depois` no escuro; depois clareia.
func cartela(texto: String,duracao: float,depois: Callable=Callable()) -> void:
 var t:=create_tween()
 t.tween_property(tela_preta,"color:a",1.0,.8)
 t.tween_callback(func(): cartela_txt.text=texto)
 t.tween_property(cartela_txt,"theme_override_colors/font_color:a",1.0,.5)
 if depois.is_valid(): t.tween_callback(depois)
 t.tween_interval(duracao)
 t.tween_property(cartela_txt,"theme_override_colors/font_color:a",0.0,.5)
 t.tween_property(tela_preta,"color:a",0.0,.8)
