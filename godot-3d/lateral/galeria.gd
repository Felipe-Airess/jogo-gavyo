extends "res://lateral/filmar.gd"
## Mostra cada golpe do Mixamo no Miguel, em tira de quadros, e mede os picos de alcance de mãos e
## pés. Uso: Godot --path godot-3d res://lateral/galeria.tscn -- teste <pasta>
var quem: CharacterBody3D; var _alt:=0.0; var _alt_t:=0.0; var _q0:=Vector3.ZERO; var _q1:=Vector3.ZERO
const OSSOS:=["LeftHand","RightHand","LeftFoot","RightFoot","LeftLowerLeg","RightLowerLeg"]
var _nomes: Array=[]; var _k:=0; var _f:=0; var _curvas:={}
func _ready() -> void:
 super._ready()
 _nomes=Array(LUTA.get_animation_list())
 var args:=Array(OS.get_cmdline_user_args())
 if "so" in args: _nomes=args.slice(args.find("so")+1)
 quem=cultista if "cult" in args else miguel; _nomes.erase("cult")   # "cult": o cultista faz o clipe
 var outro: CharacterBody3D=miguel if quem==cultista else cultista
 outro.visible=false; outro.collision_layer=0

func _roteiro() -> float:
 return 0.0

func _physics_process(dt: float) -> void:
 if _k>=_nomes.size(): get_tree().quit(); return
 var nome: String=_nomes[_k]
 var dur: float=minf(LUTA.get_animation(nome).length,6.0)
 var total:=int(dur*60); var passo:=maxi(1,ceili(total/18.0))
 var outro: CharacterBody3D=miguel if quem==cultista else cultista
 if _f==0:
  quem.position=game.school.cel(58,LINHA,.05); quem.face(quem.position+Vector3.LEFT if quem==cultista else quem.position+Vector3.RIGHT,1.0); mover(quem,PARADO); _tiles=[]; _curvas={}; _alt=0.0
 if _f==30: tocar(quem,"luta/"+nome); _q0=quem.bone_point("Hips")-quem.position
 quem.move_toward(quem.position,0.0,dt); anim(quem,dt); quem.position.z=z
 outro.position=quem.position+Vector3(1.9,-30,0)
 _camera()
 var t:=_f-30
 if t>=0:
  for o in OSSOS:
   if not _curvas.has(o): _curvas[o]=[]
   _curvas[o].append(quem.bone_point(o).x-quem.position.x)
  for o in ["LeftFoot","RightFoot"]:
   var h: float=quem.bone_point(o).y-quem.position.y
   if h>_alt: _alt=h; _alt_t=t/60.0
  if t%passo==0: _quadro()
 _f+=1
 if t>=total:
  _q1=quem.bone_point("Hips")-quem.position
  print("CLIPE %s dur=%.2f passo=%.2fs pe_mais_alto=%.2fm em %.2fs quadril x %.2f->%.2f y_fim=%.2f"%[nome,dur,passo/60.0,_alt,_alt_t,_q0.x,_q1.x,_q1.y])
  _folha(nome); _k+=1; _f=0
