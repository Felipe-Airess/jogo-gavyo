extends Node
## F7, de qualquer modo, volta ao menu inicial (e desliga a rede).
const MENU := "res://menu/menu.tscn"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

# Lê o estado da tecla em vez de esperar o evento: a história intercepta o teclado e o evento não chegava aqui.
var _apertada := false

func _process(_dt: float) -> void:
	var agora := Input.is_physical_key_pressed(KEY_F7)
	var novo := agora and not _apertada
	_apertada = agora
	if not novo: return
	var cena := get_tree().current_scene
	if cena == null or cena.scene_file_path == MENU: return
	voltar()

func voltar() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MENU)
