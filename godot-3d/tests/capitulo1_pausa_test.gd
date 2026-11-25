extends SceneTree
## Pausa e celular: o jogo nunca pode ficar pausado sem um jeito de voltar.
## Bug de 25/11 (Felipe): perder o foco da janela pausava o jogo, e o [Esc] só abre/fecha
## o celular, que só despausava o que ele mesmo pausou. O jogo ficava preso na pausa.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok: passed+=1; print("PASS ",message)
 else: failed+=1; print("FAIL ",message)
func esc() -> void:
 var e:=InputEventKey.new(); e.keycode=KEY_ESCAPE; e.physical_keycode=KEY_ESCAPE; e.pressed=true
 game._unhandled_input(e)
func perder_foco() -> void:
 game.qa_mode=false # a pausa por foco só vale fora do modo de QA
 game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 game.qa_mode=true
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.skip_intro()
 for i in 3: await physics_frame
 var cel=game.celular
 check(game.started and not game.paused and not cel.aberto,"jogo rodando, celular fechado")
 # Esc abre e fecha o celular sem pausar (decisão de Felipe: só Opções pausa).
 esc(); check(cel.aberto and not game.paused,"Esc abre o celular sem pausar")
 esc(); check(not cel.aberto and not game.paused,"Esc fecha o celular")
 # Opções pausa; voltar despausa.
 esc(); cel.ir("opcoes"); check(game.paused,"app Opções pausa")
 esc(); check(not cel.aberto and not game.paused,"Esc nas Opções fecha e despausa")
 # O bug: perder o foco da janela.
 perder_foco()
 check(game.paused,"perder o foco pausa")
 check(cel.aberto,"a pausa por foco aparece no celular (Opções), para o jogador saber como voltar")
 esc(); check(not game.paused and not cel.aberto,"Esc depois de perder o foco volta ao jogo")
 # Perder o foco com o celular já aberto em outro app.
 esc(); cel.ir("inicio"); perder_foco()
 esc(); check(not game.paused,"foco perdido com celular aberto: Esc volta ao jogo")
 if cel.aberto: esc()
 check(not game.paused and not cel.aberto,"estado final limpo")
 print("CAPITULO1_PAUSA: %d passed, %d failed" % [passed,failed])
 quit(1 if failed>0 else 0)
