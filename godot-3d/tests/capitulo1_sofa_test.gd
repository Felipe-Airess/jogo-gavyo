extends SceneTree
## Sofá do palco (Felipe, 09/11): sentar com música (arquivo local, fora do
## Git), levantar com Espaço, e o sofá nunca prende Miguel.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,m: String) -> void:
 if ok: passed+=1; print("PASS ",m)
 else: failed+=1; print("FAIL ",m)
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.end_intro(); game.phase="investigate"
 var s=game.sofa
 check(s!=null and s.disponivel(),"sofá montado no palco")
 game.player.position=s._onde+Vector3(0,0,1.0)
 check(game.context_text()=="[Espaço] Sentar no sofá","perto do sofá: oferece sentar")
 var esp:=InputEventKey.new(); esp.keycode=KEY_SPACE; esp.pressed=true
 game._unhandled_input(esp)
 check(s.sentado and game.player.state=="sentado","Espaço senta")
 check(game.player.motion.requested=="novo/Sitting_Idle","clipe de sentar")
 var tem_arquivo:=false
 for c in s.ARQUIVOS: tem_arquivo=tem_arquivo or FileAccess.file_exists(c)
 check(s.musica.playing==tem_arquivo,"música toca se o arquivo local existe (%s)"%("sim" if tem_arquivo else "não"))
 var antes: Vector3=game.player.position
 for i in 30: game._physics_process(1.0/60)
 check(game.player.position.distance_to(antes)<.01,"sentado não anda")
 game._unhandled_input(esp)
 check(not s.sentado and game.player.state=="idle" and not s.musica.playing,"Espaço levanta e a música para")
 var sp=game.get_world_3d().direct_space_state
 var q:=PhysicsShapeQueryParameters3D.new(); var cap:=CapsuleShape3D.new(); cap.radius=.25; cap.height=1.6
 q.shape=cap; q.transform=Transform3D(Basis(),game.player.position+Vector3.UP*.9); q.collision_mask=1
 check(sp.intersect_shape(q,1).is_empty(),"levanta em lugar livre (fora do sofá)")
 print("CAPITULO1_SOFA: %d passed, %d failed"%[passed,failed])
 quit(1 if failed else 0)
