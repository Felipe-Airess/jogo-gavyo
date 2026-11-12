extends SceneTree
var passed:=0
var failed:=0
func _initialize():call_deferred("run")
func check(ok: bool,text: String):
 if ok:passed+=1;print("PASS ",text)
 else:failed+=1;push_error("FAIL "+text)
func run():
 var game=load("res://capitulo1/main.tscn").instantiate();root.add_child(game);game.begin();game.end_intro();game.set_process(false);game.set_physics_process(false)
 for i in 4:await physics_frame
 var args=OS.get_cmdline_user_args();var c=game.school.get_node_or_null("ControleLuzAssada")
 if "--luz-assada-antes" in args:
  check(c==null,"comparacao antes nao instala controlador")
 else:
  var names=[]
  if not "--refeitorio-sem-arte" in args:names.append("RefeitorioModelado")
  if not "--deposito-antes" in args:names.append("DepositoEsportesModelado")
  check(c.groups.size()==names.size(),"apenas setores modelados recebem mapas")
  check(c.lamps.all(func(x):return x.sector in names),"setor sem arte nao perde suas luzes reais")
 print("LUZ_ASSADA_FALLBACK: %d passed, %d failed"%[passed,failed])
 game.queue_free();await process_frame;quit(1 if failed else 0)
