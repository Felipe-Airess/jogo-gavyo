extends Node
## Lightmaps nativos somente da salinha/refeitório. A grade e a física permanecem.
# Referências explícitas: incluem cenas/dados no PCK sem depender de JSON solto.
const ESTADO=preload("res://capitulo1/assets/luz_assada/estado.tres")
const SECTORS:={
 "RefeitorioModelado":preload("res://capitulo1/assets/luz_assada/refeitorio.tscn"),
 "DepositoEsportesModelado":preload("res://capitulo1/assets/luz_assada/deposito.tscn")}

var school: Node3D
var groups: Array=[]
var lamps: Array=[]
var active_night:=false
var initialized:=false
static func montar(escola: Node3D) -> void:
 if "--luz-assada-antes" in OS.get_cmdline_user_args():return
 if not ESTADO.get_meta("ok",false):return
 var node=load("res://capitulo1/mapa/luz_assada.gd").new()
 node.name="ControleLuzAssada";node.school=escola;escola.add_child(node);node.call_deferred("configurar")
func configurar() -> void:
 for original_name in SECTORS:
  var original=school.get_node_or_null(original_name)
  if original==null:continue
  var packed: PackedScene=SECTORS[original_name]
  var source=packed.instantiate()
  var gi: LightmapGI=source.get_node("LuzAssada")
  var data: LightmapGIData=gi.light_data
  if data==null or data.lightmap_textures.is_empty():
   source.free();push_error("Lightmap incompleto de "+original_name);continue
  var valid:=true
  for child in source.get_children():
   if child is MeshInstance3D and original.get_node_or_null(NodePath(child.name))==null:valid=false
  if not valid:
   source.free();push_error("Lightmap nao corresponde aos grupos de "+original_name);continue
  for child in source.get_children():
   if child is MeshInstance3D:
    var target: MeshInstance3D=original.get_node(NodePath(child.name));target.mesh=child.mesh
  gi.light_data=null;source.remove_child(gi);gi.owner=null;original.add_child(gi)
  groups.append({"node":gi,"data":data,"sector":original_name});source.free()
 for item in school.lampadas:
  var lamp: OmniLight3D=item["luz"]
  if not lamp.visible or lamp.light_energy<=0:continue
  var selected: bool=school.DEPOSITO.dentro(lamp.global_position) or school.REFEITORIO.dentro(lamp.global_position)
  if not selected:continue
  var unstable:=false
  for flicker in school.lampadas_falhando:if flicker["luz"]==lamp:unstable=true
  if not unstable:
   var sector:="DepositoEsportesModelado" if school.DEPOSITO.dentro(lamp.global_position) else "RefeitorioModelado"
   if groups.any(func(g):return g["sector"]==sector):
    lamps.append({"node":lamp,"visible":lamp.visible,"sector":sector})
 set_meta("luzes_assadas",lamps.size());set_meta("setores",groups.size())
 _sincronizar()
func _process(_dt: float) -> void:_sincronizar()
func _sincronizar() -> void:
 if groups.is_empty():return
 var night: bool=school.lua==null or school.lua.light_energy<.05
 var fallback: Dictionary={}
 # Uma lâmpada pode estourar na fuga. Nesse caso, o setor volta ao realtime,
 # preservando as lâmpadas restantes em vez de manter sua luz congelada.
 for item in lamps:
  if item["node"].light_energy<=.01:fallback[item["sector"]]=true
 var state:=str(night)+str(fallback)
 if initialized and get_meta("estado","")==state:return
 initialized=true;active_night=night;set_meta("estado",state)
 var realtime:=0
 for group in groups:
  var baked: bool=night and not fallback.has(group["sector"])
  group["node"].light_data=group["data"] if baked else null
  if night and not baked:realtime+=1
 for item in lamps:
  var lamp: OmniLight3D=item["node"]
  var baked: bool=night and not fallback.has(item["sector"])
  lamp.set_meta("luz_assada_ativa",baked and lamp.light_energy>.01)
  lamp.visible=false if baked else (item["visible"] and lamp.light_energy>.01)
 set_meta("noite",night);set_meta("setores_em_realtime",realtime)
func reaplicar_mapas() -> void:
 # Ferramentas de corte trocam Mesh resources; refaz seus vínculos nativos.
 for group in groups:
  var gi: LightmapGI=group["node"]
  if gi.light_data!=null:
   var data=gi.light_data;gi.light_data=null;gi.light_data=data
