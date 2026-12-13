extends Node
## Multiplayer em REDE LOCAL (etapa 1): cada jogador luta com o seu cultista no mesmo pátio, na própria máquina,
## e vê o outro. Quem cria a sala é o servidor; o outro entra pelo endereço IP.
## Sem janela de menu (testes): -- auto host <personagem>   |   -- auto entrar <ip> <personagem>
const PORTA := 24567
const PERSONAGENS := ["miguel", "felipe_novo", "bola_novo", "alessandro", "sorriso", "passa_marcha"]
static func nome_de(p: String) -> String: return p.trim_suffix("_novo").capitalize()
const ENVIA_A_CADA := 2                       # quadros de física (30 envios por segundo)
const Ator := preload("res://capitulo1/ator.gd")
const Fantoche := preload("res://lateral/multi/fantoche.gd")

var meu := "miguel"
var dele := ""                                # personagem do parceiro
var sou_dono := false
var jogo: Node                                # a minha luta (patio3d)
var parceiro: RefCounted; var cultista_dele: RefCounted
var recebidos := 0
var sons_recebidos := 0; var sangue_recebido := 0; var vida_dele := 100.0
var _aplicando := false                       # o que veio do parceiro não volta para ele
var _barra: ColorRect; var _cheia: ColorRect; var _nome: Label
const SONS := ["impacto_corpo", "impacto_madeira"]
var _q := 0
var _menu: Control; var _aviso: Label; var _escolha: OptionButton; var _ip: LineEdit

func _ready() -> void:
	multiplayer.peer_connected.connect(_chegou)
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.connected_to_server.connect(func(): _diz("Conectado. Esperando o outro jogador..."))
	multiplayer.connection_failed.connect(func(): _diz("Não achei a sala. Confira o IP e se os dois estão na mesma rede."); _menu_ligado(true))
	multiplayer.server_disconnected.connect(func(): _saiu(1))
	_montar_menu()
	Input.emulate_mouse_from_touch = true      # botões e campo de IP por toque; na luta os controles desligam
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var a := OS.get_cmdline_user_args()
	if "auto" in a:
		var i := a.find("auto")
		if a[i + 1] == "host": meu = a[i + 2]; criar_sala()
		else: meu = a[i + 3]; entrar(a[i + 2])

func _montar_menu() -> void:
	var capa := CanvasLayer.new(); capa.layer = 80; add_child(capa)
	_aviso = Label.new(); _aviso.position = Vector2(24, 420); _aviso.add_theme_font_size_override("font_size", 18)
	_aviso.add_theme_constant_override("outline_size", 6); _aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	capa.add_child(_aviso)
	_menu = VBoxContainer.new(); _menu.position = Vector2(280, 90); _menu.custom_minimum_size = Vector2(400, 0)
	_menu.add_theme_constant_override("separation", 12); capa.add_child(_menu)
	var titulo := Label.new(); titulo.text = "GAVIÃO  ·  dois jogadores na mesma rede"; titulo.add_theme_font_size_override("font_size", 24); _menu.add_child(titulo)
	var rot := Label.new(); rot.text = "Seu personagem:"; _menu.add_child(rot)
	_escolha = OptionButton.new()
	for p in PERSONAGENS: _escolha.add_item(nome_de(p))
	_menu.add_child(_escolha)
	var criar := Button.new(); criar.text = "Criar sala"; criar.pressed.connect(func(): meu = PERSONAGENS[_escolha.selected]; criar_sala()); _menu.add_child(criar)
	_ip = LineEdit.new(); _ip.placeholder_text = "IP de quem criou a sala (ex.: 192.168.0.10)"; _menu.add_child(_ip)
	var ir := Button.new(); ir.text = "Entrar na sala"; ir.pressed.connect(func(): meu = PERSONAGENS[_escolha.selected]; entrar(_ip.text.strip_edges())); _menu.add_child(ir)

func _diz(t: String) -> void:
	_aviso.text = t
	print("REDE ", t)

func _menu_ligado(ligado: bool) -> void:
	for n in _menu.get_children():
		if n is Button or n is LineEdit: n.set("disabled" if n is Button else "editable", not ligado if n is Button else ligado)

## Endereços desta máquina na rede local (o que o outro jogador digita).
static func meus_ips() -> Array:
	var r := []
	for ip in IP.get_local_addresses():
		var p := ip.split(".")
		if p.size() == 4 and (p[0] == "192" and p[1] == "168" or p[0] == "10" or p[0] == "172" and int(p[1]) >= 16 and int(p[1]) <= 31): r.append(ip)
	return r

func criar_sala() -> void:
	var par := ENetMultiplayerPeer.new()
	var erro := par.create_server(PORTA, 1)
	if erro != OK: _diz("Não consegui abrir a sala (a porta %d está ocupada?)." % PORTA); return
	multiplayer.multiplayer_peer = par; sou_dono = true
	_menu_ligado(false)
	_diz("Sala aberta. O outro jogador entra com o IP: %s" % " ou ".join(meus_ips()))

func entrar(ip: String) -> void:
	if ip == "": _diz("Digite o IP de quem criou a sala."); return
	var par := ENetMultiplayerPeer.new()
	if par.create_client(ip, PORTA) != OK: _diz("Endereço inválido."); return
	multiplayer.multiplayer_peer = par; sou_dono = false
	_menu_ligado(false)
	_diz("Procurando a sala em %s..." % ip)

func _chegou(_id: int) -> void: _apresentar.rpc(meu)

@rpc("any_peer", "call_remote", "reliable")
func _apresentar(papel: String) -> void:
	if not papel in PERSONAGENS or dele != "": return
	dele = papel
	_comecar()

func _comecar() -> void:
	_menu.visible = false
	Ator.papel_jogador = meu
	jogo = load("res://lateral/patio3d.tscn").instantiate()
	add_child(jogo)
	# as duas duplas nascem viradas uma para a outra, um pouco de lado: cada um já começa vendo o parceiro
	var centro: Vector3 = jogo.miguel.position
	var eu := centro + (Vector3(0.2, 0, 2.6) if sou_dono else Vector3(-1.6, 0, -1.4))     # ~4 m entre eles: se veem sem tampar
	jogo.miguel.position = eu
	jogo.cultista.position = eu + Vector3(0, 0, -1.2 if sou_dono else 1.2)
	jogo.origem = eu; jogo._realinhar(true); jogo._mirar(true)
	parceiro = Fantoche.new(self, dele)
	cultista_dele = Fantoche.new(self, "cultista")
	parceiro.model.visible = false; cultista_dele.model.visible = false      # aparecem quando chegar a primeira pose
	jogo.sangue.espelho = _manda_sangue
	jogo.game.sound.espelho = _manda_som
	_montar_barra()
	_diz("Jogando como %s, com %s." % [nome_de(meu), nome_de(dele)])

func _saiu(_id: int) -> void:
	if parceiro: parceiro.sumir(); cultista_dele.sumir(); parceiro = null; cultista_dele = null
	if _barra: _barra.visible = false
	_diz("O outro jogador saiu. Feche e abra de novo para jogar juntos.")

## A outra dupla some só quando está na frente da sua luta (colada na lente ou entre a câmera e vocês dois).
const PERTO_DA_LENTE := 1.8; const NO_CAMINHO := .7
func _tapa(f: RefCounted) -> bool:
	var cam: Camera3D = jogo.game.low_camera
	var de := cam.global_position
	var p: Vector3 = f.sk.to_global(f.sk.get_bone_global_pose(f.sk.find_bone("Hips")).origin)
	if Vector2(p.x - de.x, p.z - de.z).length() < PERTO_DA_LENTE: return true
	for alvo in [jogo.miguel, jogo.cultista]:
		var ate: Vector3 = alvo.bone_point("Spine")
		var perto := Geometry3D.get_closest_point_to_segment(p, de, ate)
		# só conta se estiver ANTES do alvo (atrás da sua luta não atrapalha)
		if Vector2(p.x - perto.x, p.z - perto.z).length() < NO_CAMINHO and perto.distance_to(de) < ate.distance_to(de) - .4: return true
	return false

func _process(_dt: float) -> void:
	if not jogo or not parceiro or recebidos == 0: return
	for f in [parceiro, cultista_dele]: f.model.visible = not _tapa(f)

func _physics_process(_dt: float) -> void:
	if not jogo or not parceiro or multiplayer.multiplayer_peer == null: return
	_q += 1
	if _q == 240: _aviso.text = ""
	if _q % ENVIA_A_CADA == 0 and not multiplayer.get_peers().is_empty():
		_pose.rpc(Fantoche.ler(jogo.miguel.model), Fantoche.ler(jogo.cultista.model), float(jogo.miguel.health))

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _pose(jogador: PackedFloat32Array, inimigo: PackedFloat32Array, vida: float) -> void:
	if not parceiro: return
	recebidos += 1
	parceiro.vestir(jogador); cultista_dele.vestir(inimigo)
	vida_dele = clampf(vida, 0.0, 100.0)
	_barra.visible = true
	_cheia.size.x = 200.0 * vida_dele / 100.0
	_cheia.color = Color(.35, .8, .45) if vida_dele > 40.0 else Color(.85, .3, .2)
	_nome.text = nome_de(dele) + ("  ·  caiu" if vida_dele <= 0.0 else "")

## A vida do parceiro, no canto de cima à direita, com o nome dele.
func _montar_barra() -> void:
	var capa := CanvasLayer.new(); capa.layer = 30; add_child(capa)
	_barra = ColorRect.new(); _barra.color = Color(0, 0, 0, .6); _barra.size = Vector2(204, 14); _barra.visible = false
	_barra.anchor_left = 1.0; _barra.anchor_right = 1.0
	_barra.offset_left = -228.0; _barra.offset_right = -24.0; _barra.offset_top = 24.0; _barra.offset_bottom = 38.0
	capa.add_child(_barra)
	_cheia = ColorRect.new(); _cheia.position = Vector2(2, 2); _cheia.size = Vector2(200, 10); _barra.add_child(_cheia)
	_nome = Label.new(); _nome.position = Vector2(0, 14); _nome.add_theme_font_size_override("font_size", 14)
	_nome.add_theme_constant_override("outline_size", 5); _nome.add_theme_color_override("font_outline_color", Color.BLACK); _barra.add_child(_nome)

# ------------------------------------------------------------ sons e sangue
func _tem_parceiro() -> bool:
	return parceiro != null and multiplayer.multiplayer_peer != null and not multiplayer.get_peers().is_empty()

func _manda_som(evento: String, onde: Vector3, volume: float) -> void:
	if _aplicando or not evento in SONS or not _tem_parceiro(): return
	# a luta calcula "na linha"; o outro lado precisa do ponto no pátio
	_som.rpc(evento, jogo._mundo(onde) if jogo._dentro else onde, volume)

func _manda_sangue(tipo: String, args: Array) -> void:
	if _aplicando or not _tem_parceiro(): return
	_sangue.rpc(tipo, args)

@rpc("any_peer", "call_remote", "reliable")
func _som(evento: String, onde: Vector3, volume: float) -> void:
	if not jogo or not evento in SONS: return
	sons_recebidos += 1
	_aplicando = true; jogo.game.sound.emit_at(evento, onde, volume); _aplicando = false

@rpc("any_peer", "call_remote", "reliable")
func _sangue(tipo: String, args: Array) -> void:
	if not jogo: return
	var quantos := {"jorrar": 3, "poca": 2, "parede": 3}
	if not quantos.has(tipo) or args.size() != quantos[tipo]: return
	sangue_recebido += 1
	_aplicando = true; jogo.sangue.callv(tipo, args); _aplicando = false
