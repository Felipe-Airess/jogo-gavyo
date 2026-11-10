extends RefCounted
## Conquistas (decisões de Felipe, formulários 10–11, 09/11/2026): progresso,
## zoeira, habilidade e segredos. Aparecem como notificação no topo do
## celular e no app "Conquistas". Ficam salvas entre partidas (user://).
## Nomes e descrições [PROVISÓRIO] até Felipe escrever os definitivos.
## "Sem flash" entra quando o flash da câmera existir.

const CONFIG:="user://configuracao.cfg"
## [id, nome, descrição, categoria, secreta]
const LISTA:=[
 ["chave","Primeira chave","Pegue a primeira chave.","progresso",false],
 ["bolsa","Recuperado","Pegue a bolsa e o celular.","progresso",false],
 ["ritual","Prova","Grave o ritual.","progresso",false],
 ["fuga","Lá fora","Pule o portão 1.","progresso",false],
 ["sofa","Hora do descanso","Sente no sofá do palco.","zoeira",false],
 ["danca5","Pé de valsa","Dance 5 vezes.","zoeira",false],
 ["morte10","Teimoso","Morra 10 vezes.","zoeira",false],
 ["mesas20","Parkour de refeitório","Pule 20 obstáculos.","zoeira",false],
 ["invisivel","Fantasma","Fuja sem ninguém gritar.","habilidade",false],
 ["imortal","Intocável","Fuja sem morrer.","habilidade",false],
 ["rapido","Atrasado pra aula","Fuja em menos de 20 min.","habilidade",false],
 ["empanados","Fome de leão","Ache os 5 empanados.","segredo",true],
 ["pistas","Ornitólogo","Ache as 2 pistas da ave.","segredo",true],
 ["notas","Arquivista do culto","Leia as 4 notas do culto.","segredo",true],
]
const RAPIDO_S:=20.0*60.0

var game: Node3D
var feitas: Dictionary={}       # id → true
var contadores: Dictionary={"dancas":0,"mortes":0,"mesas":0}
var mortes_partida:=0
var gritos_partida:=0
var _relogio:=0.0
var fila: Array[String]=[]      # notificações pendentes

func setup(owner_game: Node3D) -> void:
 game=owner_game
 var cfg:=ConfigFile.new()
 if cfg.load(CONFIG)==OK:
  for item in LISTA:
   if bool(cfg.get_value("conquistas",item[0],false)): feitas[item[0]]=true
  for k in contadores: contadores[k]=int(cfg.get_value("contadores",k,0))

func _salvar() -> void:
 if game.qa_mode and not game.has_meta("conquistas_salvar"): return
 var cfg:=ConfigFile.new(); cfg.load(CONFIG)
 for id in feitas: cfg.set_value("conquistas",id,true)
 for k in contadores: cfg.set_value("contadores",k,contadores[k])
 cfg.save(CONFIG)

static func dado(id: String) -> Array:
 for item in LISTA: if item[0]==id: return item
 return []

func feita(id: String) -> bool: return feitas.has(id)

func liberar(id: String) -> void:
 if feitas.has(id) or dado(id).is_empty(): return
 feitas[id]=true; fila.append(id); _salvar()
 if game.celular!=null: game.celular.notificar("CONQUISTA",dado(id)[1])

## Partida nova (abertura do começo): zera o que conta "nesta partida".
func nova_partida() -> void:
 mortes_partida=0; gritos_partida=0

func contar(qual: String) -> void:
 match qual:
  "danca": contadores["dancas"]+=1; if contadores["dancas"]>=5: liberar("danca5")
  "morte":
   contadores["mortes"]+=1; mortes_partida+=1
   if contadores["mortes"]>=10: liberar("morte10")
  "mesa": contadores["mesas"]+=1; if contadores["mesas"]>=20: liberar("mesas20")
  "grito": gritos_partida+=1
 _salvar()

func fugiu() -> void:
 liberar("fuga")
 if gritos_partida==0: liberar("invisivel")
 if mortes_partida==0: liberar("imortal")
 if game.elapsed<RAPIDO_S: liberar("rapido")

## Estado do jogo (2× por segundo): chaves, bolsa, vídeo, sofá, coleções.
func tick(dt: float) -> void:
 _relogio-=dt
 if _relogio>0: return
 _relogio=.5
 var o=game.objectives
 if o!=null:
  if o.bag_keys_count()>0: liberar("chave")
  if o.count("pista")>=2: liberar("pistas")
  if o.count("nota")>=4: liberar("notas")
 if game.bag_found: liberar("bolsa")
 if game.video_recorded: liberar("ritual")
 if game.sofa!=null and game.sofa.sentado: liberar("sofa")
 if game.food>=5: liberar("empanados")
