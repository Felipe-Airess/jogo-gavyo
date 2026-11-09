extends SceneTree
## Zona proibida do ritual (Felipe, 09/11): perto do círculo fora da sombra da
## escada = notado na hora e morte direta; da sombra (espiar) dá para gravar.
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
 var N=preload("res://capitulo1/nivel.gd")
 var espiar: Vector3=N.ponto(game.school,"espiar")
 game.player.position=espiar; game.player.crouched=true
 game._ritual_watch(.1)
 check(not game.player.dead and not game.dentro_da_zona_proibida(espiar),"da sombra da escada (espiar) não é zona proibida")
 var c: Vector3=game.school.ritual_center
 game.player.position=c+Vector3(3.0,0,0)
 check(game.dentro_da_zona_proibida(game.player.position),"3 m do círculo é zona proibida")
 game._ritual_watch(.1)
 check(game.ritual_noticed and game.player.dead and game.escape_blackout>0,"entrar na zona: notado na hora e morte direta")
 game.restore_checkpoint()
 check(not game.player.dead,"volta ao checkpoint")
 print("CAPITULO1_ZONA_RITUAL: %d passed, %d failed"%[passed,failed])
 quit(1 if failed else 0)
