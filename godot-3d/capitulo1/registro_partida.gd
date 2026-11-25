extends Node
## Grava a partida para diagnóstico: 5 amostras por segundo e eventos num CSV.
## Rodando do projeto (JOGAR-PROTOTIPO): work/godot/registros/ na raiz do repositório.
## Em build exportado: user://registros/.
## Não mede medo nem diversão: serve para cruzar com o vídeo e os comentários de quem jogou.

const INTERVALO := .2
## Campos do jogo vigiados: quando mudam, vira um evento na linha do tempo.
const VIGIADOS := ["phase", "started", "paused", "bag_found", "video_recorded", "recording",
	"alert_spread", "before_ritual", "death_count", "checkpoint_index", "knife", "food",
	"walk_mode", "fleeing_return", "sighting_seen", "scare_played"]

var jogo: Node
var arquivo: FileAccess
var caminho := ""
var _proxima := 0.0
var _quadros := 0
var _tempo_quadros := 0.0
var _pior := 0.0
var _antes := {}
var _alerta_antes := 0
var _perseguindo_antes := false


func _ready() -> void:
	jogo = get_parent()
	var pasta := ""
	if OS.has_feature("template"):
		pasta = "user://registros"
	else:
		pasta = ProjectSettings.globalize_path("res://").path_join("../work/godot/registros").simplify_path()
	DirAccess.make_dir_recursive_absolute(pasta)
	caminho = pasta.path_join("partida-%s.csv" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "-"))
	arquivo = FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		push_warning("RegistroPartida: não abriu %s" % caminho)
		return
	arquivo.store_line("relogio,tempo,tipo,fps_medio,pior_quadro_ms,x,y,z,yaw,etapa,agachado,escondido,velocidade,vida,inimigos_alerta,perseguindo,detalhe")
	for k in VIGIADOS:
		_antes[k] = jogo.get(k)
	evento("inicio %dx%d %s" % [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y, RenderingServer.get_video_adapter_name()])


func evento(texto: String) -> void:
	_escrever("evento", texto)


func _process(dt: float) -> void:
	if arquivo == null:
		return
	_quadros += 1
	_tempo_quadros += dt
	_pior = max(_pior, dt)
	for k in VIGIADOS:
		var v = jogo.get(k)
		if v != _antes[k]:
			evento("%s: %s -> %s" % [k, str(_antes[k]), str(v)])
			_antes[k] = v
	var alerta := _inimigos_em_alerta()
	if alerta != _alerta_antes:
		evento("inimigos em alerta: %d -> %d" % [_alerta_antes, alerta])
		_alerta_antes = alerta
	var perseguindo := _perseguindo()
	if perseguindo != _perseguindo_antes:
		evento("perseguidor %s" % ("caçando" if perseguindo else "parou"))
		_perseguindo_antes = perseguindo
	var agora := Time.get_ticks_msec() / 1000.0
	if agora < _proxima:
		return
	_proxima = agora + INTERVALO
	_escrever("amostra", "")
	_quadros = 0
	_tempo_quadros = 0.0
	_pior = 0.0


func _inimigos_em_alerta() -> int:
	var n := 0
	for e in jogo.get("enemies") if jogo.get("enemies") != null else []:
		if is_instance_valid(e) and not e.dead and (e.aware or e.suspicion > .5):
			n += 1
	return n


func _perseguindo() -> bool:
	var p = jogo.get("pursuer")
	return p != null and is_instance_valid(p) and p.visible and p.aware and not p.dead


func _escrever(tipo: String, detalhe: String) -> void:
	if arquivo == null:
		return
	var j = jogo.get("player")
	var pos := Vector3.ZERO
	var yaw := 0.0
	var vel := 0.0
	var agachado := false
	var escondido := false
	var vida := 0.0
	if j != null and is_instance_valid(j):
		pos = j.global_position
		yaw = rad_to_deg(atan2(j.facing.x, j.facing.z))
		vel = Vector2(j.velocity.x, j.velocity.z).length()
		agachado = j.crouched
		escondido = j.hidden
		vida = j.health
	var fps := _quadros / _tempo_quadros if _tempo_quadros > 0.0 else 0.0
	var etapa := str(jogo.get("phase"))
	arquivo.store_line(",".join([
		Time.get_time_string_from_system(), "%.2f" % (Time.get_ticks_msec() / 1000.0), tipo,
		"%d" % fps, "%d" % (_pior * 1000.0),
		"%.2f" % pos.x, "%.2f" % pos.y, "%.2f" % pos.z, "%d" % yaw, etapa,
		"1" if agachado else "0", "1" if escondido else "0", "%.1f" % vel, "%d" % vida,
		"%d" % _alerta_antes, "1" if _perseguindo_antes else "0",
		"\"%s\"" % detalhe.replace("\"", "'")]))
	arquivo.flush()


func _exit_tree() -> void:
	if arquivo != null:
		evento("fim")
		arquivo.close()
		arquivo = null
