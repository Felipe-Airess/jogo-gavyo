extends Control
## Menu inicial do jogo: história, treino de luta, dois jogadores em rede local.
const MODOS := [
	["História  ·  capítulo 1", "res://capitulo1/main.tscn", "Fugir da escola sem ser pego."],
	["Treino de luta", "res://lateral/patio3d.tscn", "Miguel contra um cultista no pátio. H mostra os comandos."],
	["Dois jogadores  ·  rede local", "res://lateral/multi/multi.tscn", "Cada um no seu computador, na mesma rede."]]
const Ator := preload("res://capitulo1/ator.gd")

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.emulate_mouse_from_touch = true      # o projeto desliga: sem isto o menu não respondia ao toque
	Engine.time_scale = 1.0
	Ator.papel_jogador = "miguel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new(); fundo.color = Color(.04, .045, .065); fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(fundo)
	var meio := CenterContainer.new(); meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(meio)
	var col := VBoxContainer.new(); col.custom_minimum_size = Vector2(460, 0); col.add_theme_constant_override("separation", 10); meio.add_child(col)
	var titulo := Label.new(); titulo.text = "GAVIÃO"; titulo.add_theme_font_size_override("font_size", 56); titulo.add_theme_color_override("font_color", Color(.85, .1, .1)); titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; col.add_child(titulo)
	var sub := Label.new(); sub.text = "Depois do almoço"; sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; col.add_child(sub)
	for m in MODOS:
		var b := Button.new(); b.text = m[0]; b.custom_minimum_size = Vector2(0, 46); b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func(): get_tree().change_scene_to_file(m[1])); col.add_child(b)
		var d := Label.new(); d.text = m[2]; d.modulate = Color(1, 1, 1, .55); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; d.add_theme_font_size_override("font_size", 13); col.add_child(d)
		if m == MODOS[0]: b.grab_focus.call_deferred()
	var sair := Button.new(); sair.text = "Sair"; sair.pressed.connect(func(): get_tree().quit()); col.add_child(sair)
	var dica := Label.new(); dica.text = "F7 volta para este menu durante o jogo"; dica.modulate = Color(1, 1, 1, .45); dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; dica.add_theme_font_size_override("font_size", 13); col.add_child(dica)
