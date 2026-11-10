extends SceneTree
## Empanados colecionáveis (Felipe, 09/11): 5, sem cura, dança pulável a cada
## um, e os 5 liberam o modo cabeça grande em todos os personagens.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,m: String) -> void:
 if ok: passed+=1; print("PASS ",m)
 else: failed+=1; print("FAIL ",m)
func tick(s: float) -> void:
 for i in int(s*60):
  game._physics_process(1.0/60); game._process(1.0/60)
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 var salvo: Dictionary=game.opcoes.duplicate()
 game.opcoes["cabeca_grande_liberada"]=false; game.opcoes["cabeca_grande"]=false
 game.begin(); game.end_intro(); game.phase="investigate"
 var itens: Array=game.school.pickups.filter(func(i): return i["kind"]=="empanado")
 check(itens.size()==4,"quatro empanados sobre blocos (o 5º na caixa de materiais)")
 var e=game.empanados
 check(e.TOTAL==5,"total de 5 empanados")
 var vida: float=game.player.health
 e.pegou()
 check(game.phase=="danca" and game.player.motion.requested==e.DANCA,"pegar um empanado toca a dança")
 check(game.context_text()=="","sem textos de interação durante a dança")
 tick(1.0)
 game.view.update(1.0/60)
 check(game.view.mode=="danca","câmera da dança")
 var esp:=InputEventKey.new(); esp.keycode=KEY_SPACE; esp.pressed=true
 game._unhandled_input(esp)
 check(game.phase=="investigate" and game.player.state=="idle","Espaço pula a dança")
 check(game.player.health==vida,"empanado não cura")
 check(not game.cabeca_grande_liberada,"um empanado ainda não libera nada")
 for i in 4:
  e.pegou(); tick(e.DURACAO+.1)
 check(game.phase=="investigate" and game.food==5,"a dança termina sozinha; 5/5")
 check(game.cabeca_grande_liberada and game.cabeca_grande,"os 5 liberam e ligam o modo cabeça grande")
 var m: MeshInstance3D=game.player.model.find_children("*","MeshInstance3D",true,false)[0]
 check(m.has_meta("skin_original") and m.skin!=m.get_meta("skin_original"),"cabeça grande muda só o skin (cópia em memória)")
 var cabeca: int=game.player.rig.find_bone("Head")
 var pose_antes: Transform3D=game.player.rig.get_bone_pose(cabeca)
 game.player.animate(.1)
 check(game.player.rig.get_bone_pose(cabeca).basis.get_scale().is_equal_approx(pose_antes.basis.get_scale()),"nenhuma pose de osso escalada")
 var novo=game.PERSON.new(); game.add_child(novo); novo.setup(game,game.player.position+Vector3(3,0,0),true)
 var mn: MeshInstance3D=novo.model.find_children("*","MeshInstance3D",true,false)[0]
 check(mn.has_meta("skin_original") and mn.skin!=mn.get_meta("skin_original"),"personagem novo já nasce de cabeça grande")
 check(game.celular._lista_opcoes().has("Cabeça grande"),"opção aparece no app Opções")
 game.opcoes["cabeca_grande"]=false; game.aplicar_cabeca_grande()
 check(m.skin==m.get_meta("skin_original"),"desligar devolve o skin original")
 game.opcoes=salvo; game.salvar_opcoes()
 print("CAPITULO1_EMPANADOS: %d passed, %d failed"%[passed,failed])
 quit(1 if failed else 0)
