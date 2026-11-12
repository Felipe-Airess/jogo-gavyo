extends SceneTree
## Congela só a apresentação estática do trecho para bake no editor.
const OUT:="res://capitulo1/assets/luz_assada/"
func _initialize(): call_deferred("run")
func run():
 if not "--luz-assada-antes" in OS.get_cmdline_user_args():
  push_error("Use --luz-assada-antes para exportar a fonte sem lightmap aplicado");quit(1);return
 var game=load("res://capitulo1/main.tscn").instantiate();root.add_child(game)
 game.begin();game.end_intro();game.set_process(false);game.set_physics_process(false)
 for i in 3:await physics_frame
 var state=Resource.new();state.set_meta("ok",false);ResourceSaver.save(state,OUT+"estado.tres")
 var pending=FileAccess.open(OUT+"resultado-bake.json",FileAccess.WRITE);pending.store_string("{\"ok\":false,\"estado\":\"aguardando bake\"}");pending.close()
 var school=game.school
 var manifest: Dictionary={"base":"c656db1e8fc670b21b08ac8d7b64910384c9aa06","renderer_runtime":"gl_compatibility","texel_m":.10,"setores":[]}
 for spec in [["RefeitorioModelado","refeitorio"],["DepositoEsportesModelado","deposito"]]:
  var source=school.get_node(spec[0]);var target=Node3D.new();target.name=spec[0];root.add_child(target);target.transform=source.transform
  var mesh_count:=0
  for child in source.get_children():
   if not child is MeshInstance3D:continue
   var copy=MeshInstance3D.new();copy.name=child.name;target.add_child(copy);copy.owner=target;copy.transform=child.transform
   var mesh=child.mesh.duplicate(true)
   var err=mesh.lightmap_unwrap(copy.transform,.10)
   if err!=OK:push_error("UV2 falhou em "+str(child.name));quit(1);return
   copy.mesh=mesh;copy.layers=child.layers;copy.visibility_range_end=child.visibility_range_end;copy.visibility_range_end_margin=child.visibility_range_end_margin;copy.gi_mode=GeometryInstance3D.GI_MODE_STATIC
   mesh_count+=1
  var lights: Array=[]
  for item in school.lampadas:
   var light: OmniLight3D=item["luz"]
   if not light.visible or light.light_energy<=0:continue
   var selected: bool=school.DEPOSITO.dentro(light.global_position) if spec[1]=="deposito" else school.REFEITORIO.dentro(light.global_position)
   if not selected:continue
   var unstable:=false
   for flicker in school.lampadas_falhando:if flicker["luz"]==light:unstable=true
   if unstable:continue
   var copy=light.duplicate();copy.name="BakeLuz%d"%lights.size();target.add_child(copy);copy.owner=target;copy.global_position=light.global_position
   copy.light_bake_mode=Light3D.BAKE_STATIC;copy.shadow_enabled=true
   copy.light_energy=light.light_energy*(2.0 if spec[1]=="refeitorio" else 1.5)
   copy.light_size=.30
   lights.append({"pos":[light.global_position.x,light.global_position.y,light.global_position.z],"energia_original":light.light_energy,"energia_bake":copy.light_energy,"alcance":copy.omni_range})
  var gi=LightmapGI.new();gi.name="LuzAssada";target.add_child(gi);gi.owner=target
  gi.quality=LightmapGI.BAKE_QUALITY_MEDIUM;gi.bounces=2;gi.max_texture_size=2048;gi.use_denoiser=false;gi.interior=true;gi.generate_probes_subdiv=LightmapGI.GENERATE_PROBES_SUBDIV_8
  gi.environment_mode=LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR;gi.environment_custom_color=Color(.34,.40,.58);gi.environment_custom_energy=.30 if spec[1]=="refeitorio" else .16
  var data_path=OUT+spec[1]+".lmbake"
  var data=LightmapGIData.new();ResourceSaver.save(data,data_path);gi.light_data=ResourceLoader.load(data_path,"",ResourceLoader.CACHE_MODE_REPLACE)
  var packed=PackedScene.new();packed.pack(target)
  var err=ResourceSaver.save(packed,OUT+spec[1]+".tscn")
  print("EXPORT_BAKE ",spec[1]," meshes=",mesh_count," lights=",lights.size()," err=",err)
  manifest.setores.append({"nome":spec[0],"arquivo":spec[1],"malhas":mesh_count,"luzes":lights})
  target.queue_free();await process_frame
 var f=FileAccess.open(OUT+"manifesto.json",FileAccess.WRITE);f.store_string(JSON.stringify(manifest,"  "));f.close()
 game.queue_free();await process_frame;quit()
