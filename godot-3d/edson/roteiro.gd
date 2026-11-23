extends Node
## Roteiro do capítulo "Edson": eventos disparados pelo que o jogador faz ou
## por onde ele passa (nunca por relógio). Textos entre colchetes são
## indicações de cena [PROVISÓRIO]; as falas são do Felipe.
var main: Node3D
var s: Node3D
var j: CharacterBody3D
var hud: CanvasLayer
var etapa:="acordar"
var porta_sala: Node3D
var luz_sala: OmniLight3D
var chave: StaticBody3D
var interruptor: StaticBody3D

func setup(owner_main: Node3D) -> void:
 main=owner_main; s=main.school; j=main.jogador; hud=main.hud
 j.interagiu.connect(_interagiu)
 _abertura()

# ------------------------------------------------------------- 1. acordar
## Sala de materiais esportivos: porta trancada por dentro, luz apagada,
## chave caída perto do banco (Miguel jogou de qualquer jeito na abertura).
func _abertura() -> void:
 for d in s.doors:
  if d.title=="Materiais de esportes": porta_sala=d
 porta_sala.set_open(false,true); porta_sala.set_meta("trancada",true)
 for item in s.lampadas:
  var l: OmniLight3D=item["luz"]
  if s.DEPOSITO.dentro(l.global_position): luz_sala=l
 luz_sala.visible=false
 s.lampadas_falhando=s.lampadas_falhando.filter(func(i): return i["luz"]!=luz_sala)
 # Interruptor na parede ao lado da porta.
 interruptor=_interagivel("Acender a luz",Vector3(.10,.14,.03),porta_sala.global_position+Vector3(.15,1.25,.92),Color(.9,.9,.85))
 # Chave no chão, junto ao pé do banco.
 chave=_interagivel("Pegar a chave",Vector3(.06,.012,.025),Vector3(44.42,.006,-16.95),Color(.75,.68,.35),true)
 hud.pensar("[Miguel acorda: olha em volta, já está escurecendo. \"Acordei tarde\", fome.]",4.5)
 hud.pensar("[Lembra: estágio, bolsa e celular lá em cima. Precisa sair daqui.]",4.0)

func _interagivel(texto: String,tam: Vector3,at: Vector3,cor: Color,brilha:=false) -> StaticBody3D:
 var b:=StaticBody3D.new(); b.collision_layer=4; b.collision_mask=0; b.set_meta("interagir",texto)
 var cs:=CollisionShape3D.new(); var box:=BoxShape3D.new(); box.size=tam.max(Vector3(.16,.16,.16)); cs.shape=box; b.add_child(cs)
 # Área de toque generosa e acima do piso (objeto pequeno no chão).
 cs.position.y=maxf(0.0,box.size.y*.5-tam.y*.5)
 var mi:=MeshInstance3D.new(); var bm:=BoxMesh.new(); bm.size=tam; mi.mesh=bm
 var m:=StandardMaterial3D.new(); m.albedo_color=cor; m.metallic=.6 if brilha else 0.0; m.roughness=.3 if brilha else .8
 if brilha: m.emission_enabled=true; m.emission=cor; m.emission_energy_multiplier=.15
 mi.material_override=m; b.add_child(mi)
 main.add_child(b); b.global_position=at
 return b

func _interagiu(alvo: Object) -> void:
 if alvo==interruptor:
  _acender_sala()
 elif alvo==chave:
  chave.queue_free(); chave=null
  porta_sala.remove_meta("trancada")
  hud.pensar("[Achou a chave.]",2.5)
 elif alvo==porta_sala and porta_sala.has_meta("trancada"):
  hud.pensar("[Trancada. Ele mesmo trancou por causa do Alessandro. Cadê a chave?]",3.5)

func _acender_sala() -> void:
 if luz_sala.visible: luz_sala.visible=false; return
 # A lâmpada fluorescente pisca antes de firmar.
 var t:=create_tween()
 for k in [.08,.05,.12,.04,.2]:
  t.tween_callback(func(): luz_sala.visible=not luz_sala.visible); t.tween_interval(k)
 t.tween_callback(func(): luz_sala.visible=true)
