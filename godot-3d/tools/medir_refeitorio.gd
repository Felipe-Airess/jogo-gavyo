extends SceneTree
## Métricas físicas: A* real do caminho, famílias por três travessias e raios.
func _initialize() -> void: call_deferred("run")
func comprimento(path: PackedVector3Array) -> float:
 var out:=0.0
 for i in range(1,path.size()): out+=path[i-1].distance_to(path[i])
 return out
func visibilidade(game,path: PackedVector3Array,altura: float) -> float:
 var eye: Vector3=game.school.cel(88,32,1.6)
 var total:=0.0; var seen:=0.0
 for i in range(1,path.size()):
  var len: float=path[i-1].distance_to(path[i]); total+=len
  var point: Vector3=(path[i-1]+path[i])*.5+Vector3.UP*altura
  var hit: Dictionary=game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,point,1))
  if hit.is_empty(): seen+=len
 return 100.0*seen/maxf(.001,total)
func run() -> void:
 var game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false)
 for i in 3: await physics_frame
 var s=game.school; var nav=game.caminho; var goal: Vector3=game.cozinha.porta
 var path: PackedVector3Array=nav.rota(s.spawn,goal)
 var cover: Array=[]
 for cell in s.andares[0].celulas("%C"):
  if cell.x<74 or cell.x>94 or cell.y<13 or cell.y>35: continue
  var p: Vector3=s.cel(cell.x,cell.y)
  for q in path:
   if Vector2(p.x-q.x,p.z-q.z).length()<=2.0: cover.append([cell.x,cell.y]); break
 var alternatives: Array=[]
 for data in [["borda_patio",Vector2(78,26)],["entre_fileiras",Vector2(84,26)],["faixa_leste",Vector2(93.5,26)]]:
  var waypoint: Vector3=s.cel(data[1].x,data[1].y)
  var route: PackedVector3Array=nav.rota(s.spawn,waypoint)
  var end: PackedVector3Array=nav.rota(waypoint,goal)
  if route.is_empty() or end.is_empty(): continue
  route.append_array(end.slice(1))
  var points: Array=[]
  for p in route: points.append([p.x-s.ORIGEM.x,p.z-s.ORIGEM.z])
  alternatives.append({"familia":data[0],"comprimento_m":comprimento(route),"via_celula":[data[1].x,data[1].y],"caminho_grade":points,"visivel_posto6_em_pe_pct":visibilidade(game,route,1.5),"visivel_posto6_agachado_pct":visibilidade(game,route,.65)})
 var windows: Array=[]
 for r in range(32,35):
  for c in range(78,88):
   var from: Vector3=s.cel(c,r,1.6)
   var target: Vector3=game.cozinha.mesa+Vector3(0,1.45,.75)
   var light: Vector3=game.cozinha.mesa+Vector3.UP*2.08
   var a: Dictionary=game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,target,1))
   var b: Dictionary=game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,light,1))
   if a.is_empty() and b.is_empty(): windows.append([c,r])
 var points: Array=[]
 for p in path: points.append([p.x-s.ORIGEM.x,p.z-s.ORIGEM.z])
 var seen: Array=[]
 var guard=game.enemies[5]
 for crouch in [false,true]:
  var visible_length:=0.0; game.player.crouched=crouch
  for i in range(1,path.size()):
   game.player.position=(path[i-1]+path[i])*.5
   if game.enemy_sees(guard): visible_length+=path[i-1].distance_to(path[i])
  seen.append(visible_length/maxf(.001,comprimento(path))*100.0)
 var out={"rota_astar_m":comprimento(path),"rota_grade":points,"coberturas_ate_2m":cover,"coberturas_num":cover.size(),"familias_rota":alternatives,"definicao_rotas":"3 familias via pontos no patio / entre fileiras / faixa leste; compartilham o spawn e as portas; nao sao caminhos totalmente disjuntos","visivel_posto6_em_pe_pct":visibilidade(game,path,1.5),"visivel_posto6_agachado_pct":visibilidade(game,path,.65),"ia_posto6_em_pe_pct":seen[0],"ia_posto6_agachado_pct":seen[1],"ia_alcance_m":10.5,"ia_cone_dot":.4,"ia_frente":[guard.facing.x,guard.facing.z],"observacao_lampada_e_cultista":windows,"mesa_cozinha":[game.cozinha.mesa.x,game.cozinha.mesa.y,game.cozinha.mesa.z],"palco_topo":[s.palco_topo.x,s.palco_topo.y,s.palco_topo.z],"sofa":[game.mobilia.sofa_at.x,game.mobilia.sofa_at.y,game.mobilia.sofa_at.z]}
 var sector=s.get_node_or_null("RefeitorioModelado")
 if sector!=null:
  out["materiais_refeitorio"]=sector.get_meta("materiais")
  out["malhas_refeitorio"]=sector.get_child_count()
 var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE); f.store_string(JSON.stringify(out,"  ")); f.close()
 print("REFEITORIO_METRICAS ",JSON.stringify(out)); game.queue_free(); await process_frame; quit()
