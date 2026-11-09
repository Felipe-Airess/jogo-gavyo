extends SceneTree
## Câmera (Felipe, 09/11): balanço forte correndo, leve andando, nada parado;
## braços em primeira pessoa e celular na mão ao gravar.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,m: String) -> void:
 if ok: passed+=1; print("PASS ",m)
 else: failed+=1; print("FAIL ",m)
func amplitude(vel: float) -> float:
 var p=game.player; var maior:=0.0
 p.position=game.school.cel(60,15)
 for i in 60:
  p.velocity=Vector3(0,0,vel); p._slide(1.0/60); p.velocity.x=0; p.velocity.z=vel
  game.view.trauma=0.0
  if game.medo!=null: game.medo.tensao=0.0
  game.view.update(1.0/60)
  maior=maxf(maior,absf(game.view.camera.v_offset)+absf(game.view.camera.h_offset))
 return maior
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.end_intro(); game.phase="investigate"
 for i in 3: await physics_frame
 var parado: float=amplitude(0.0)
 var andando: float=amplitude(1.45)
 var correndo: float=amplitude(3.8)
 print("BALANCO parado=%.4f andando=%.4f correndo=%.4f"%[parado,andando,correndo])
 check(parado<.005,"parado: sem balanço")
 check(andando>parado+.005 and correndo>andando*1.8,"balanço leve andando e forte correndo")
 game.opcoes["reduzir"]=true
 var reduzido: float=amplitude(3.8)
 game.opcoes["reduzir"]=false
 check(reduzido<correndo*.5,"reduzir efeitos atenua o balanço")
 check(game.view.bracos==null or not game.view.bracos.visible,"terceira pessoa: sem braços flutuando")
 game.phase="chase"; game.view.update(1.0/60)
 check(game.view.mode=="first_person" and game.view.bracos!=null and game.view.bracos.visible,"fuga em primeira pessoa: braços aparecem")
 check(not game.view._celular_mao.visible,"correndo, mãos livres (sem celular)")
 game.phase="investigate"; game.bag_found=true; game.recording=true; game.view.update(1.0/60)
 check(game.view.bracos.visible and game.view._celular_mao.visible,"gravando: a mão segura o celular")
 game.recording=false
 print("CAPITULO1_CAMERA: %d passed, %d failed"%[passed,failed])
 quit(1 if failed else 0)
