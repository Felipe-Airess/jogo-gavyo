extends SceneTree
var passed:=0
var failed:=0
func _initialize():call_deferred("run")
func check(ok: bool,message: String):
 if ok:passed+=1;print("PASS ",message)
 else:failed+=1;push_error("FAIL "+message)
func run():
 var game=load("res://capitulo1/main.tscn").instantiate();root.add_child(game);game.begin();game.end_intro();game.set_process(false);game.set_physics_process(false)
 for i in 4:await physics_frame
 var school=game.school;var c=school.get_node_or_null("ControleLuzAssada")
 check(c!=null,"controlador instalado com dados completos")
 var state=preload("res://capitulo1/assets/luz_assada/estado.tres")
 state.set_meta("ok",false)
 var empty=Node3D.new();root.add_child(empty);preload("res://capitulo1/mapa/luz_assada.gd").montar(empty)
 check(empty.get_child_count()==0,"bake pendente nao instala uma apresentacao incompleta")
 empty.free();state.set_meta("ok",true)
 if c==null:game.queue_free();await process_frame;quit(1);return
 check(ProjectSettings.get_setting("rendering/renderer/rendering_method")=="gl_compatibility","entrega continua no Compatibility")
 check(c.groups.size()==2 and c.lamps.size()==3,"dois setores e tres lampadas fixas assadas")
 var bound:=true;var uv_ok:=true;var probe_ok:=true;var users:=0
 for group in c.groups:
  var gi=group.node;var data=group.data;users+=data.get_user_count()
  probe_ok=probe_ok and not data.get("probe_data").is_empty()
  for i in data.get_user_count():
   var m=gi.get_node_or_null(data.get_user_path(i))
   if not m is MeshInstance3D:bound=false;continue
   for surf in m.mesh.get_surface_count():
    var arr=m.mesh.surface_get_arrays(surf);var uv=arr[Mesh.ARRAY_TEX_UV2]
    if uv==null or uv.size()!=arr[Mesh.ARRAY_VERTEX].size():uv_ok=false;continue
    for v in uv:
     if v.x<-.001 or v.y<-.001 or v.x>1.001 or v.y>1.001:uv_ok=false
 check(bound and users==30,"trinta malhas possuem vinculos reais de lightmap resolvidos")
 check(uv_ok,"UV2 das malhas sao completos e ficam no atlas")
 check(probe_ok,"os dois setores incluem dados de sondas para objetos dinamicos")
 check(c.lamps.all(func(x):return not x.node.visible and bool(x.node.get_meta("luz_assada_ativa",false))),"luzes assadas saem do realtime e mantem informacao logica")
 check(game.cozinha.lampada.visible and game.cozinha.lampada.light_energy>0,"pendente da cozinha continua dinamico")
 check(school.lampadas_falhando.all(func(x):return not bool(x.luz.get_meta("luz_assada_ativa",false))),"lampadas que piscam nao entram no bake")
 var same:=true
 for at in [Vector2(97,17),Vector2(96,18),Vector2(90,23),Vector2(85,25),Vector2(80,30)]:
  game.player.position=school.cel(at.x,at.y)
  for crouch in [false,true]:
   game.player.crouched=crouch;game.percepcao.atualizar_luz(game,1.0);var baked: float=game.percepcao.luz
   for item in c.lamps:item.node.visible=true;item.node.set_meta("luz_assada_ativa",false)
   game.percepcao.atualizar_luz(game,1.0);var original: float=game.percepcao.luz
   for item in c.lamps:item.node.visible=false;item.node.set_meta("luz_assada_ativa",true)
   if not is_equal_approx(baked,original):same=false
 check(same,"luminosidade usada pela furtividade e igual ao calculo original em dez amostras")
 school.lua.light_energy=1.6;c._sincronizar()
 check(c.groups.all(func(x):return x.node.light_data==null) and c.lamps.all(func(x):return x.node.visible),"dia remove lightmaps e restaura iluminacao original")
 school.lua.light_energy=0.0;c._sincronizar()
 check(c.groups.all(func(x):return x.node.light_data!=null) and c.lamps.all(func(x):return not x.node.visible),"noite reaplica mapas sem duplicar as luzes fixas")
 game.player.position=Vector3(21,0,-1);game.fuga._estourar_luzes(game);c._sincronizar()
 var affected:=false;var alive_visible:=true
 for item in c.lamps:
  if item.sector!="RefeitorioModelado":continue
  if item.node.light_energy<=.01:affected=true
  elif not item.node.visible:alive_visible=false
 check(affected,"evento real da fuga consegue apagar uma lampada assada")
 check(c.get_meta("setores_em_realtime")==1 and alive_visible,"setor afetado volta ao realtime preservando lampada que nao estourou")
 check(school.get_node("DepositoEsportesModelado/LuzAssada").light_data!=null,"apagao parcial nao desliga o lightmap da outra sala")
 print("LUZ_ASSADA: %d passed, %d failed"%[passed,failed])
 game.queue_free();await process_frame;quit(1 if failed else 0)
