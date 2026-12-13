extends CanvasLayer
## Controles de toque da luta. Cada botão "aperta" a mesma tecla do computador, então vale no treino, na história
## e nos dois jogadores sem nenhuma regra à parte. Aparece em tela de toque (ou com `-- toque`, para testar).
const BOTOES := [
	# nome, tecla, x a partir da direita, y a partir de baixo, raio, segura
	["J\nSoco", KEY_J, 100, 100, 54, false],
	["I\nChute", KEY_I, 222, 70, 46, false],
	["K\nDefesa", KEY_K, 90, 222, 44, true],
	["L\nAgarrar", KEY_L, 205, 180, 40, false],
	["ESPAÇO\nPular", KEY_SPACE, 325, 70, 38, false],
	["Q\nRolar", KEY_Q, 310, 162, 34, false],
	["U\nForte", KEY_U, 190, 275, 34, true],
	["F\nFim", KEY_F, 88, 325, 30, false]]
const RAIO_ALAVANCA := 78.0

var _area: Control
var _dedos := {}                  # dedo -> índice do botão (ou -1 = alavanca, -2 = menu)
var _centro := Vector2.ZERO; var _ponta := Vector2.ZERO
var _andando := {}                # tecla de andar -> apertada
var _emulava := true

static func precisa() -> bool:
	return "toque" in OS.get_cmdline_user_args() or "--toque" in OS.get_cmdline_user_args() or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

func _ready() -> void:
	layer = 40
	_emulava = Input.emulate_mouse_from_touch
	Input.emulate_mouse_from_touch = false          # senão todo toque na tela virava clique, e clique é soco
	_area = Control.new(); _area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.draw.connect(_desenha); add_child(_area)

func _exit_tree() -> void:
	soltar_tudo()
	Input.emulate_mouse_from_touch = _emulava

func _tecla(codigo: int, desce: bool) -> void:
	var e := InputEventKey.new(); e.keycode = codigo; e.physical_keycode = codigo; e.pressed = desce
	Input.parse_input_event(e)

func _onde(i: int) -> Vector2:
	var t := _area.size
	return Vector2(t.x - BOTOES[i][2], t.y - BOTOES[i][3])

func _botao_menu() -> Rect2: return Rect2(_area.size.x * .5 - 52, 6, 104, 30)

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed: _comeca(ev.index, ev.position)
		else: _termina(ev.index)
		_area.queue_redraw()
	elif ev is InputEventScreenDrag and _dedos.get(ev.index, -9) == -1:
		_ponta = ev.position; _andar(); _area.queue_redraw()

func _comeca(dedo: int, p: Vector2) -> void:
	if _botao_menu().has_point(p):
		var v := get_node_or_null("/root/VoltaMenu")
		if v: v.voltar()
		return
	for i in BOTOES.size():
		if p.distance_to(_onde(i)) <= BOTOES[i][4] * 1.15:
			_dedos[dedo] = i; _tecla(BOTOES[i][1], true)
			if not BOTOES[i][5]: _soltar_logo(BOTOES[i][1])
			return
	if p.x < _area.size.x * .45:                    # metade esquerda: a alavanca nasce onde o dedo tocou
		_dedos[dedo] = -1; _centro = p; _ponta = p

func _soltar_logo(codigo: int) -> void:
	await get_tree().create_timer(.08, true, false, true).timeout
	if is_inside_tree(): _tecla(codigo, false)

func _termina(dedo: int) -> void:
	var i: int = _dedos.get(dedo, -9)
	_dedos.erase(dedo)
	if i >= 0 and BOTOES[i][5]: _tecla(BOTOES[i][1], false)
	elif i == -1: _centro = Vector2.ZERO; _andar()

func _andar() -> void:
	var v := Vector2.ZERO if _centro == Vector2.ZERO else (_ponta - _centro) / RAIO_ALAVANCA
	var quer := {KEY_W: v.y < -.35, KEY_S: v.y > .35, KEY_A: v.x < -.35, KEY_D: v.x > .35, KEY_SHIFT: v.length() > 1.25}
	for k in quer:
		if quer[k] != _andando.get(k, false):
			_andando[k] = quer[k]; _tecla(k, quer[k])

func soltar_tudo() -> void:
	for dedo in _dedos.keys(): _termina(dedo)
	_centro = Vector2.ZERO; _andar()

func _desenha() -> void:
	var f := ThemeDB.fallback_font
	for i in BOTOES.size():
		var p := _onde(i); var r: float = BOTOES[i][4]
		var aperto: bool = i in _dedos.values()
		_area.draw_circle(p, r, Color(.85, .12, .12, .55) if aperto else Color(0, 0, 0, .38))
		_area.draw_arc(p, r, 0, TAU, 32, Color(1, 1, 1, .5), 2.0)
		var linhas: PackedStringArray = String(BOTOES[i][0]).split("\n")
		_area.draw_string(f, p + Vector2(-r, -2), linhas[0], HORIZONTAL_ALIGNMENT_CENTER, r * 2, 17, Color.WHITE)
		_area.draw_string(f, p + Vector2(-r, 14), linhas[1], HORIZONTAL_ALIGNMENT_CENTER, r * 2, 11, Color(1, 1, 1, .8))
	var base := _centro if _centro != Vector2.ZERO else Vector2(140, _area.size.y - 130)
	_area.draw_arc(base, RAIO_ALAVANCA, 0, TAU, 40, Color(1, 1, 1, .35), 3.0)
	var ponta := base if _centro == Vector2.ZERO else base + (_ponta - _centro).limit_length(RAIO_ALAVANCA)
	_area.draw_circle(ponta, 30, Color(1, 1, 1, .35))
	var m := _botao_menu()
	_area.draw_rect(m, Color(0, 0, 0, .45))
	_area.draw_string(f, m.position + Vector2(0, 21), "MENU", HORIZONTAL_ALIGNMENT_CENTER, m.size.x, 16, Color.WHITE)
