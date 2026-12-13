extends "res://prototipo/actor.gd"
## Variações derivadas em memória: preserva arquivo e malhas aprovados de Miguel.
var hunt=preload("res://capitulo1/caca.gd").new()
var hunt_voice: AudioStreamPlayer3D
var style := 0
var bleed := 0.0
var help_clock := 0.0
var knocked_before := false
var tool_pose := false
var com_medo := false   # medo.gd liga com tensão alta (parado tremendo / andar curvado)
var alert_attempt := false
var cinematic_friend:=false
var activity:=""
var evidence: Dictionary={}

const DEFINITIVE=preload("res://capitulo1/modelos_definitivos.gd")
var model_role:=""
static var papel_jogador:="miguel"     # quem o jogador controla (a tela de escolha do multiplayer troca)
func _role() -> String:
 if not model_role.is_empty(): return model_role
 return "cultista_perseguidor" if pursuer else "cultista" if enemy else papel_jogador
func _instantiate_model() -> Node3D:
 return DEFINITIVE.instantiate(_role())
func _physical_height() -> float:
 return float(DEFINITIVE.data(_role()).altura)*.94

func setup(owner_game: Node3D, at: Vector3, is_enemy: bool, big := false) -> void:
 super.setup(owner_game,at,is_enemy,big)
 if bool(owner_game.get("cabeca_grande")): cabeca_grande(true)

## Modo cabeça grande (zoeira dos 5 empanados): aumenta a malha presa à
## cabeça mexendo só nas poses de ligação do skin (cópia em memória), a partir
## da junta do pescoço. Nenhuma pose de osso é escrita; desligar devolve o skin.
const ESCALA_CABECA:=1.9
func cabeca_grande(on: bool) -> void:
 if rig==null or model==null: return
 var h: int=rig.find_bone("Head")
 if h<0: return
 var cabeca: Array[int]=[h]
 var i:=0
 while i<cabeca.size():
  for f in rig.get_bone_children(cabeca[i]): cabeca.append(f)
  i+=1
 var rest_h: Transform3D=rig.get_bone_global_rest(h)
 var escala:=Transform3D(Basis.from_scale(Vector3.ONE*ESCALA_CABECA),Vector3.ZERO)
 for m in model.find_children("*","MeshInstance3D",true,false):
  if m.skin==null: continue
  if not m.has_meta("skin_original"): m.set_meta("skin_original",m.skin)
  var orig: Skin=m.get_meta("skin_original")
  if not on: m.skin=orig; continue
  var novo: Skin=orig.duplicate()
  for b in novo.get_bind_count():
   var osso: int=novo.get_bind_bone(b)
   if osso<0: osso=rig.find_bone(novo.get_bind_name(b))
   if not osso in cabeca: continue
   var rel: Transform3D=rest_h.affine_inverse()*rig.get_bone_global_rest(osso)
   novo.set_bind_pose(b,rel.affine_inverse()*escala*rel*orig.get_bind_pose(b))
  m.skin=novo

func make_down() -> void:
 super.make_down()
 for area in hurt_areas: area.collision_layer=4
 knocked_before=true
 help_clock=0

func fist_point() -> Vector3:
 if strike_bone in ["RightFoot","LeftFoot"]:
  var foot=bone_point(strike_bone)
  return foot+(foot-bone_point("RightLowerLeg" if strike_bone=="RightFoot" else "LeftLowerLeg")).normalized()*.08
 return super.fist_point()

func animate(dt: float) -> void:
 motion.advance(dt)
 if warning:
  warning.visible=not dead and not down and (state=="windup" or opening>0 or (suspicion>.1 and not aware))
  warning.text="!" if state=="windup" else "?"
