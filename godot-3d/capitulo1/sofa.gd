extends RefCounted
## Sofá do palco do refeitório (Felipe, 09/11/2026): Miguel senta e toca a
## música que Felipe escolheu. O arquivo fica em capitulo1/musica/ (fora do
## Git) e é lido direto do disco; sem ele, o sofá funciona em silêncio.
## Só posiciona Miguel e toca o clipe de sentar; nunca escreve pose de osso.

const ARQUIVOS:=["res://capitulo1/musica/sofa.mp3","res://capitulo1/musica/sofa.ogg","res://capitulo1/musica/sofa.wav","user://sofa.mp3"]
const ALCANCE:=1.6

var game: Node3D
var sentado:=false
var vezes:=0
var musica: AudioStreamPlayer3D
var _onde: Vector3
var _frente: Vector3

func setup(owner_game: Node3D) -> void:
 game=owner_game
 if game.mobilia==null or game.mobilia.sofa_at==Vector3.ZERO: return
 _onde=game.mobilia.sofa_at
 # O sofá fica virado para o refeitório (sul, +z), de frente para a plateia.
 _frente=Vector3(0,0,1)
 musica=AudioStreamPlayer3D.new(); musica.bus="CapituloAmbiente"
 musica.unit_size=6.0; musica.max_distance=40.0
 game.add_child(musica); musica.global_position=_onde+Vector3.UP*1.0

func disponivel() -> bool:
 return musica!=null

func perto() -> bool:
 return disponivel() and not sentado and game.player.position.distance_to(_onde)<ALCANCE and absf(game.player.position.y-_onde.y)<.6

func texto() -> String:
 if sentado: return "[Espaço] Levantar"
 return "[Espaço] Sentar no sofá" if perto() else ""

static func carregar() -> AudioStream:
 for caminho in ARQUIVOS:
  if not FileAccess.file_exists(caminho): continue
  var dados:=FileAccess.get_file_as_bytes(caminho)
  if dados.is_empty(): continue
  if caminho.ends_with(".mp3"):
   var mp3:=AudioStreamMP3.new(); mp3.data=dados; mp3.loop=true; return mp3
  if caminho.ends_with(".ogg"):
   var ogg=AudioStreamOggVorbis.load_from_buffer(dados)
   if ogg: ogg.loop=true; return ogg
  if caminho.ends_with(".wav"):
   var wav=AudioStreamWAV.load_from_buffer(dados)
   if wav: wav.loop_mode=AudioStreamWAV.LOOP_FORWARD; wav.loop_end=wav.data.size()/4; return wav
 return null

func interagir() -> bool:
 if sentado: levantar(); return true
 if not perto(): return false
 sentar(); return true

func sentar() -> void:
 var p=game.player
 sentado=true; vezes+=1
 p.velocity=Vector3.ZERO; p.state="sentado"
 p.position=_onde+_frente*.12
 p.face(p.position+_frente,1.0)
 p.start_action("prototype/sit")
 if musica.stream==null: musica.stream=carregar()
 if musica.stream!=null: musica.play()
 else: game.hud.say("[sem música: coloque capitulo1/musica/sofa.mp3]",3)

func levantar() -> void:
 if not sentado: return
 sentado=false
 var p=game.player
 p.state="idle"; p.play("guarda")
 p.position=_onde+_frente*.75
 if musica!=null: musica.stop()

func tick(dt: float) -> void:
 var p=game.player
 p.velocity=Vector3.ZERO
 p.animate(dt)
 # Andar levanta (WASD ou joystick).
 if game.raw_movement().length()>.3: levantar()
