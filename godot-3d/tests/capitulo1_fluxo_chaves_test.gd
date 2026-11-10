extends SceneTree
## Mede coleta, três fechaduras e persistência; não escreve poses de osso.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok: passed+=1; print("PASS ",message)
 else: failed+=1; print("FAIL ",message)
func reach(id: String) -> void:
 var at: Vector3=game.objectives.position_of(id)
 game.player.position=Vector3(at.x,0,at.z+.8)
 game.player.velocity=Vector3.ZERO; game.player.state="idle"
 var delta=at-(game.player.position+Vector3.UP*.9)
 game.view.yaw=atan2(-delta.x,-delta.z); game.view.pitch=asin(delta.normalized().y)
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.end_intro()
 var o=game.objectives; var door=o.bag_door
 check(o.bag_keys_count()==0 and not o.has_bag_keys(),"inventário começa sem as três chaves da bolsa")
 check(not o.unlock(door) and door.locked,"sem chaves a porta da bolsa continua trancada")
 o.pegar_na_cena("chave")
 check(o.has_key() and not o.has_bag_keys() and not o.unlock(door),"chave da cozinha é separada e não abre a bolsa")
 var destinations={"chave_secretaria":"Secretaria","chave_coordenacao":"Coordenação","chave_professores":"Vestiário da quadra"}   # bilhete na sala dos professores manda para a quadra (10/11)
 for id in o.BAG_KEYS:
  check(game.school.ambiente_de(o.position_of(id))==destinations[id],id+" está dentro da sala térrea aprovada")
  check(not o.collect(id),id+" não pode ser coletada à distância")
 # Todas as combinações incompletas precisam manter as três fechaduras.
 for mask in 7:
  var selected: Array[String]=["chave"]
  for index in 3:
   if mask&(1<<index): selected.append(o.BAG_KEYS[index])
  o.restore_state({"collected":selected,"unlocked":true})
  check(not o.has_bag_keys() and not o.unlock(door) and door.locked,"combinação incompleta %d/7 não destranca"%mask)
 o.restore_state({})
 for index in o.BAG_KEYS.size():
  var id: String=o.BAG_KEYS[index]
  reach(id)
  check(o.collect(id) and id in o.collected and not o.props[id].visible,id+" coletada por alcance e olhar reais")
  check(id in game.checkpoint["objectives"]["collected"],id+" salva checkpoint automático")
  check(o.bag_keys_count()==index+1,"contador do molho avança para %d/3"%(index+1))
  check(not o.collect(id),id+" não duplica inventário")
  if index<2: check(not o.unlock(door),"menos de três chaves ainda bloqueia a bolsa")
 check(o.has_bag_keys() and not o.has_key(),"as três chaves da bolsa não fabricam chave da cozinha")
 check(o.unlock(door) and not door.locked,"as três chaves destrancam a porta da bolsa")
 door.set_open(true)
 await create_timer(.8).timeout
 check(door.opened and not door.moving and int(game.sound.played.get("porta_abrir",0))>0,"porta liberada abre articulada e com som")
 var state: Dictionary=o.save_state()
 o.restore_state({})
 check(door.locked and o.bag_keys_count()==0,"restaurar checkpoint anterior remove coletas posteriores")
 o.restore_state(state)
 check(not door.locked and o.has_bag_keys() and o.unlocked,"checkpoint restaura três chaves e acesso liberado")
 o.restore_state({"collected":["chave"],"unlocked":true})
 check(o.has_key() and not o.has_bag_keys() and door.locked,"save v5 da chave antiga não inventa as três chaves")
 var provisional=true
 for id in o.BAG_KEYS+["fluxo_chaves","fluxo_cantina","fluxo_escalada","fluxo_telhado","fluxo_senha","fluxo_grade","fluxo_codigo_errado","fluxo_descobriu_senha"]:
  provisional=provisional and o.text(id).begins_with("[PROVISÓRIO]") and o.title(id).begins_with("[PROVISÓRIO]")
 check(provisional,"textos novos de chave e fluxo estão marcados PROVISÓRIO")
 game.queue_free()
 await process_frame; await physics_frame
 print("CAPITULO1_FLUXO_CHAVES: %d passed, %d failed"%[passed,failed]); quit(1 if failed else 0)
