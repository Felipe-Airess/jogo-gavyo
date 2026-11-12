@tool
extends EditorPlugin
## A chamada de bake do LightmapGI não é exposta a GDScript no Godot 4.5.
## Aciona o comando nativo do editor, fora da fila call_deferred/temporizadores.
const DIR:="res://capitulo1/assets/luz_assada/"
const JOBS:=["refeitorio","deposito"]
var phase:=0
var elapsed:=0.0
var busy:=false
var index:=0
var results: Array=[]
func _enter_tree():
 set_process("--luz-assada-bake" in OS.get_cmdline_user_args())
func _process(dt):
 if busy:return
 elapsed+=dt
 if elapsed<2.0:return
 elapsed=0.0
 if phase==0:
  if get_editor_interface().get_resource_filesystem().is_scanning():return
  phase=1;busy=true;get_editor_interface().open_scene_from_path(DIR+JOBS[index]+".tscn");busy=false
 elif phase==1:
  var scene=get_editor_interface().get_edited_scene_root()
  if scene==null or scene.scene_file_path!=DIR+JOBS[index]+".tscn":return
  phase=2;busy=true
  var gi=scene.get_node("LuzAssada")
  get_editor_interface().get_selection().clear();get_editor_interface().get_selection().add_node(gi);get_editor_interface().edit_node(gi);busy=false
 elif phase==2:
  phase=3;busy=true;var found:=false
  for button in get_editor_interface().get_base_control().find_children("*","Button",true,false):
   if button.is_visible_in_tree() and "lightmap" in String(button.text).to_lower():
    print("NATIVE_BAKE_START ",JOBS[index]);found=true;button.emit_signal("pressed");break
  busy=false
  if not found: _fail("Comando Gerar Lightmaps nao encontrado")
 elif phase==3:
  busy=true
  var scene=get_editor_interface().get_edited_scene_root();var gi=scene.get_node("LuzAssada")
  if gi.light_data==null or gi.light_data.lightmap_textures.is_empty():
   _fail("Lightmap nao foi gerado em "+JOBS[index]);busy=false;return
  var textures: Array=[]
  for tex in gi.light_data.lightmap_textures: textures.append({"largura":tex.get_width(),"altura":tex.get_height(),"camadas":tex.get_layers()})
  results.append({"setor":JOBS[index],"usuarios":gi.light_data.get_user_count(),"texturas":textures})
  var err=get_editor_interface().save_scene()
  print("NATIVE_BAKE_SAVED ",JOBS[index]," users=",gi.light_data.get_user_count()," err=",err)
  if err!=OK:_fail("Erro ao salvar cena");busy=false;return
  index+=1;phase=0 if index<JOBS.size() else 4;busy=false
 elif phase==4:
  phase=5;set_process(false)
  var f=FileAccess.open(DIR+"resultado-bake.json",FileAccess.WRITE);f.store_string(JSON.stringify({"ok":true,"setores":results},"  "));f.close()
  var state=Resource.new();state.set_meta("ok",true);ResourceSaver.save(state,DIR+"estado.tres")
  print("TRECHO_BAKE_OK ",JSON.stringify(results));get_tree().quit()
func _fail(message: String):
 push_error(message);set_process(false)
 var state=Resource.new();state.set_meta("ok",false);ResourceSaver.save(state,DIR+"estado.tres")
 var f=FileAccess.open(DIR+"resultado-bake.json",FileAccess.WRITE);f.store_string(JSON.stringify({"ok":false,"erro":message}));f.close()
 get_tree().quit(1)
