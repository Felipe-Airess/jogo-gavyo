extends SceneTree
## Captura isolada da arte, com a escola e luz noturna reais, sem IA/cenas.
## Godot --path godot-3d --resolution 960x540 -s res://tools/capturar_patio_ritual.gd
const PATIO=preload("res://capitulo1/mapa/patio_ritual.gd")
class Dono extends Node3D:
 var lightweight:=true
class EscolaSemRitual extends "res://capitulo1/mapa/escola_grade.gd":
 func _ritual() -> void: pass
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var dono=Dono.new();root.add_child(dono)
 var escola=EscolaSemRitual.new();dono.add_child(escola);escola.build(dono)
 PATIO.montar(escola)
 var camera=Camera3D.new();dono.add_child(camera);camera.current=true;camera.fov=68
 var out=ProjectSettings.globalize_path("res://../docs/capturas/ritual-20261109/")
 DirAccess.make_dir_recursive_absolute(out)
 for view in [["gravar",escola.NIVEL.ponto(escola,"gravar")+Vector3.UP*1.65],["espiar",escola.NIVEL.ponto(escola,"espiar")+Vector3.UP*1.65],["detalhe",escola.ritual_center+Vector3(2.9,2.5,3.1)]]:
  camera.position=view[1];camera.look_at(escola.ritual_center+Vector3(0,.4,-.5))
  for frame in 8: await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+view[0]+".png")
  print("CAPTURA_PATIO ",out+view[0]+".png")
 dono.free();quit()
