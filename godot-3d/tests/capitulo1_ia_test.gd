extends SceneTree
## IA dos caçadores (Felipe, 09/11): não travar, testemunha justa, procurar
## de verdade (chamar ajuda, conferir armário: parado não acha, mexendo acha).
## Percepção real, física real e leitura das animações. Não escreve ossos.
const DT:=1.0/60
var game: Node3D
var passed:=0
var failed:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
 if ok: passed+=1; print("PASS ",label)
 else: failed+=1; print("FAIL ",label)
func reset() -> void:
 game.escape.clear(); game.escape_blackout=0; game.escape_advantage_until=0
 game.player.dead=false; game.player.hidden=false; game.player.state="idle"
 game.hidden_spot=-1; game.seen_hiding=false; game.hide_witnesses.clear()
 game.player.position=Vector3(200,0,200); game.player.velocity=Vector3.ZERO
 game.phase="investigate"; game.sighting_seen=true; game.alert_spread=false
 game.disturbance_until=0; game.phone_light=false; game.simulation_ticks=1
 for i in game.enemies.size():
  var e=game.enemies[i]
  e.position=Vector3(240+i*2,0,200); e.home=e.position; e.aware=false; e.suspicion=0
  e.hunt.reset(); e.dead=false; e.down=false; e.state="idle"; e.clock=0; e.attack_target=null
  e.velocity=Vector3.ZERO; e.memory=0; e.evidence.clear()
func place(e,at: Vector3) -> void:
 e.position=at; e.home=at; e.face(game.player.position); e.play("guarda"); e.animate(0)
func wall(at: Vector3,size: Vector3) -> StaticBody3D:
 var body=StaticBody3D.new(); body.position=at; body.collision_layer=1
 var shape=CollisionShape3D.new(); var box=BoxShape3D.new(); box.size=size
 shape.shape=box; body.add_child(shape); game.add_child(body)
 return body
func tick() -> void:
 game.elapsed+=DT; game._enemy_ticks(DT)
 await physics_frame
func finish_escape() -> void:
 for code in game.escape.sequence.duplicate(): game.escape_direction(code)
func run() -> void:
 var timeout=create_timer(120,true,false,true)
 timeout.timeout.connect(func():print("IA TIMEOUT");quit(2))
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_physics_process(false); game.set_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.end_intro()
 wall(Vector3(205,-.05,200),Vector3(40,.1,40))
 reset()
 var e=game.enemies[0]; var o=game.enemies[1]
 # Testemunha justa: cultista distante e distraído não "adivinha" o armário.
 var index=game.school.hides.size()
 game.school.locker(Vector3(210,0,200),Vector3.BACK)
 var spot: Dictionary=game.school.hides[index]
 game.player.position=spot["entry"]
 place(e,spot["entry"]+Vector3.BACK*8.0); e.aware=false; e.suspicion=0.0
 place(o,Vector3(260,0,260))
 await physics_frame
 game._enter_hide(index)
 check(e.hunt.witnessed_hide==-1,"distante e distraído (8 m, sem suspeita) não testemunha o armário")
 game._leave_hide(); reset()
 # Travamento: parede entre ele e o destino → desvia e não fica parado.
 var parede=wall(Vector3(200,1,203),Vector3(3,2,.3))
 place(e,Vector3(200,0,201)); e.hunt.reset()
 var alvo:=Vector3(200,0,206)
 var inicio: Vector3=e.position
 var desviou:=false
 for i in 240:
  e.hunt._move(game,e,alvo,1.1,DT); e._slide(DT); e.animate(DT)
  if e.hunt._desvio_t>0: desviou=true
  await physics_frame
 check(desviou,"preso contra a parede: tenta desviar de lado")
 check(e.position.distance_to(inicio)>.6,"não fica parado empurrando a parede (andou %.2f m)"%e.position.distance_to(inicio))
 parede.queue_free(); await physics_frame
 # Procurar de verdade: ao começar a busca, chama o caçador mais próximo.
 reset(); place(e,Vector3(200,0,200)); place(o,Vector3(206,0,200))
 e.hunt.reset(); o.hunt.reset(); o.aware=false; o.suspicion=0.0
 game.player.position=Vector3(330,0,330)
 e.aware=true; e.last_seen=Vector3(200,0,200); e.hunt.mode="last_seen"
 e.hunt.tick(game,e,DT)
 check(e.hunt.mode=="search" and o.suspicion>=.5 and o.last_seen.distance_to(e.last_seen)<.01,"perdeu Miguel: chama o caçador mais próximo para o último ponto")
 # Conferir armário com Miguel dentro: parado não é achado; mexendo é.
 reset(); var i2=game.school.hides.size()
 game.school.locker(Vector3(196,0,204),Vector3.BACK)
 var sp: Dictionary=game.school.hides[i2]
 game.player.position=sp["entry"]; game._enter_hide(i2)
 game.player.hidden=true; game.hidden_spot=i2
 place(e,sp["entry"]+Vector3.BACK*2.0); e.hunt.reset(); e.aware=true; e.last_seen=sp["entry"]
 e.hunt.mode="search"; e.hunt.search_left=30.0; e.hunt.armario=i2; e.hunt.witnessed_hide=-1
 for i in 200:
  e.hunt.tick(game,e,DT); e._slide(DT); e.animate(DT)
  await physics_frame
  if e.hunt.armario<0: break
 check(e.hunt.witnessed_hide==-1 and game.player.hidden,"parado no armário: ele escuta e vai embora sem achar")
 e.hunt.armario=i2; e.hunt.ouvindo=0.0
 var k:=InputEventKey.new(); k.physical_keycode=KEY_W; k.keycode=KEY_W; k.pressed=true
 Input.parse_input_event(k); Input.flush_buffered_events()
 for i in 120:
  e.hunt.tick(game,e,DT); e._slide(DT); e.animate(DT)
  await physics_frame
  if e.hunt.mode=="to_hide": break
 k.pressed=false; Input.parse_input_event(k); Input.flush_buffered_events()
 check(e.hunt.mode=="to_hide" or e.hunt.witnessed_hide==i2,"mexendo dentro do armário: ele percebe")
 print("CAPITULO1_IA: %d passed, %d failed"%[passed,failed])
 game.queue_free()
 for i in 3: await process_frame
 quit(1 if failed else 0)
