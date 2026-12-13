extends SceneTree
## Esperas variadas (Mixamo, 11/12): parado de pé por alguns segundos, o Miguel troca a espera por uma olhando em volta;
## ao andar, o clipe é cortado na hora e a locomoção volta.
const DT:=1.0/60.0
var passed:=0
var failed:=0
var game: Node3D
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
 if ok: passed+=1; print("PASS ",label)
 else: failed+=1; print("FAIL ",label)
func key(code: Key,pressed: bool) -> void:
 var event:=InputEventKey.new()
 event.physical_keycode=code; event.keycode=code; event.pressed=pressed
 Input.parse_input_event(event); Input.flush_buffered_events()
func clipe(actor) -> String:
 var m=actor.motion
 return String(m.machine.get_node(String(m.playback.get_current_node())).get_node("Clipe").animation)
func run() -> void:
 var deadline=create_timer(150,true,false,true)
 deadline.timeout.connect(func(): print("FAIL ESPERAS TIMEOUT"); quit(2))
 game=load("res://capitulo1/main.tscn").instantiate()
 root.add_child(game); game.set_physics_process(false); game.set_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 var chao:=StaticBody3D.new(); var forma:=CollisionShape3D.new(); var caixa:=BoxShape3D.new(); caixa.size=Vector3(100,1,100); forma.shape=caixa
 chao.position=Vector3(200,-.5,200); chao.add_child(forma); game.add_child(chao)
 game.started=true; game.paused=false; game.phase="investigate"; game.locked=null
 game.player.position=Vector3(200,.02,200); game.player.state="idle"; game.player.velocity=Vector3.ZERO
 game.view.yaw=0
 for i in 3: await physics_frame
 var p=game.player
 check(p.motion.ESPERAS.all(func(n): return p.anim.has_animation(n)) and p.anim.has_animation(p.motion.ESPERA_MEDO),"as 3 esperas existem na biblioteca")
 p.motion.parado_prox=1.0
 var viu:=""
 for i in 60*5:
  game._player_tick(DT); await physics_frame
  var c:=clipe(p)
  if c.begins_with("novo/Olhar_"): viu=c; break
 check(viu!="","parado de pé: troca por uma espera olhando em volta ("+viu+")")
 # andar corta a espera na hora
 key(KEY_W,true)
 for i in 30: game._player_tick(DT); await physics_frame
 check(p.motion.travelling,"andar volta a locomoção ao controlador")
 check(not clipe(p).begins_with("novo/Olhar_"),"andando, não fica na espera ("+clipe(p)+")")
 key(KEY_W,false)
 # com medo usa a nervosa
 for i in 60: game._player_tick(DT); await physics_frame
 p.com_medo=true; p.motion.parado_prox=1.0; p.motion.parado_ha=0.0
 var medo:=""
 for i in 60*5:
  game._player_tick(DT); await physics_frame
  if clipe(p)=="novo/Olhar_Nervoso": medo=clipe(p); break
 check(medo!="","com medo: espera nervosa")
 print("RESULTADO esperas: %d ok, %d falhas"%[passed,failed])
 quit(0 if failed==0 else 1)
