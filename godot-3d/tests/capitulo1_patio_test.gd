extends SceneTree
## Mede a arte local do ritual, sem alterar ossos nem corrigir o cenário.
const PATIO=preload("res://capitulo1/mapa/patio_ritual.gd")
class Dono extends Node3D:
 var lightweight:=true
class EscolaSemRitual extends "res://capitulo1/mapa/escola_grade.gd":
 func _ritual() -> void: pass
var passed:=0
var failed:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,texto: String) -> void:
 if ok: passed+=1;print("PASS ",texto)
 else: failed+=1;push_error("FAIL "+texto)
func run() -> void:
 var dono=Dono.new();root.add_child(dono)
 var escola=EscolaSemRitual.new();dono.add_child(escola);escola.build(dono)
 var env: Environment=escola.find_children("*","WorldEnvironment",true,false)[0].environment
 var cor_antes=env.fog_light_color;var densidade_antes=env.fog_density
 var patio=PATIO.montar(escola)
 await physics_frame
 check(patio.position==escola.ritual_center,"arte centrada na marca do ritual, sem mudar a grade")
 check(patio.get_node("CirculoDeVelas").get_child_count()==16,"círculo tem dezesseis velas acesas")
 check(patio.find_children("Chama","MeshInstance3D",true,false).size()==16,"todas as velas têm chama visível")
 check(patio.get_node("GaviaoNoChao/AsasBicoCauda").mesh.get_surface_count()==1,"gavião com asas, bico e cauda substitui pentagrama")
 var mesa=patio.get_node("AltarMesaLaboratorio")
 check(mesa is StaticBody3D and mesa.get_meta("tipo")=="mesa_laboratorio" and mesa.collision_layer==1,"altar é mesa de laboratório com colisão do cenário")
 check(mesa.get_node("ColisaoMesa").shape.size==PATIO.ALTAR_SIZE,"colisão única acompanha altura e tamanho da mesa")
 check(is_instance_valid(escola.hawk) and escola.hawk.name=="AveViva","ave viva existente preservada, sem presumir sacrifício")
 check(patio.find_children("*","WorldEnvironment",true,false).is_empty() and env.fog_light_color==cor_antes and env.fog_density==densidade_antes,"névoa vermelha não altera o Environment global")
 check(patio.find_children("*","FogVolume",true,false).is_empty() and not env.volumetric_fog_enabled,"nenhuma neblina volumétrica em Compatibility")
 var dentro=true
 for visual in patio.find_children("*","MeshInstance3D",true,false):
  var aabb: AABB=visual.mesh.get_aabb()
  for corner in 8:
   var at: Vector3=visual.to_global(aabb.get_endpoint(corner))
   if escola.ambiente_de(at*Vector3(1,0,1))!="Pátio de química": dentro=false
 check(dentro,"todos os elementos visuais ficam dentro do pátio de química")
 var luzes=patio.find_children("*","OmniLight3D",true,false)
 var luz_local=luzes.size()==2
 for luz in luzes:
  luz_local=luz_local and not luz.shadow_enabled and luz.light_color.r>luz.light_color.g*5
  luz_local=luz_local and luz.position.y+luz.omni_range<escola.LEVEL
  for i in 16:
   var a=TAU*float(i)/16
   var at: Vector3=luz.global_position+Vector3(sin(a),0,cos(a))*luz.omni_range
   if escola.ambiente_de(at*Vector3(1,0,1))!="Pátio de química": luz_local=false
 check(luz_local,"luzes vermelhas não alcançam salas, corredores ou andar superior")
 check(patio.get_node("NeblinaLocal").get_child_count()==4,"névoa baixa usa quatro planos locais leves")
 var transparencias=true
 for folha in patio.get_node("NeblinaLocal").get_children():
  transparencias=transparencias and folha.material_override is ShaderMaterial and folha.material_override.shader==PATIO.NEBLINA
  transparencias=transparencias and folha.position.y<.8 and folha.material_override.get_shader_parameter("opacidade")<=.075
 check(transparencias,"névoa fina preserva visibilidade e usa shader Compatibility")
 var livre=true
 for nome in ["gravar","espiar","entrada_escada"]:
  var at: Vector3=escola.NIVEL.ponto(escola,nome)
  if mesa.global_position.distance_to(at)<2.0: livre=false
 check(livre,"altar deixa pontos de gravação, observação e entrada da escada livres")
 var alvo: Vector3=escola.ritual_center+Vector3.UP*.5
 for nome in ["gravar","espiar"]:
  var origem: Vector3=escola.NIVEL.ponto(escola,nome)+Vector3.UP*1.5
  var query=PhysicsRayQueryParameters3D.create(origem,alvo,1)
  var hit=root.world_3d.direct_space_state.intersect_ray(query)
  check(hit.is_empty(),"linha de visão do ritual preservada: "+nome)
 print("CAPITULO1_PATIO: %d passed, %d failed"%[passed,failed])
 dono.queue_free();await process_frame;await physics_frame
 quit(1 if failed else 0)
