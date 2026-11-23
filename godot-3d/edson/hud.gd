extends CanvasLayer
## Mira, dica de interação e pensamentos do Miguel (texto embaixo, sem pausar).
var mira: Label
var dica: Label
var pensamento: Label
var _fila: Array=[]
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
