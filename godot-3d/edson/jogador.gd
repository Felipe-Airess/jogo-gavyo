extends CharacterBody3D
## Miguel em primeira pessoa (capítulo "Edson"). Olhar com o mouse, andar,
## agachar (Ctrl/C), correr (Shift), interagir (E ou clique).
const ANDAR:=1.9
const CORRER:=3.6
const AGACHADO:=1.0
const OLHO_EM_PE:=1.62
const OLHO_AGACHADO:=1.0
const ALCANCE:=2.0
const SENSIBILIDADE:=.0022
var camera: Camera3D
var cabeca: Node3D
var agachado:=false
var travado:=false          # cenas de corte e telas
var mira: Object=null       # objeto interagível sob a mira
var passo:=0.0
signal interagiu(alvo)

func _ready() -> void:
 collision_layer=2; collision_mask=1
 var cs:=CollisionShape3D.new(); var cap:=CapsuleShape3D.new(); cap.radius=.28; cap.height=1.75
 cs.shape=cap; cs.position.y=.875; add_child(cs)
 cabeca=Node3D.new(); cabeca.position.y=OLHO_EM_PE; add_child(cabeca)
 camera=Camera3D.new(); camera.fov=72; camera.near=.05; camera.current=true; cabeca.add_child(camera)
 if DisplayServer.get_name()!="headless": Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
 if travado: return
 if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  rotation.y-=e.relative.x*SENSIBILIDADE
  cabeca.rotation.x=clampf(cabeca.rotation.x-e.relative.y*SENSIBILIDADE,-1.45,1.45)
 elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
  else: interagir()
 elif e is InputEventKey and e.pressed and not e.echo:
  match e.physical_keycode:
   KEY_E: interagir()
   KEY_C, KEY_CTRL: agachado=not agachado
   KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _physics_process(dt: float) -> void:
 var dir:=Vector2.ZERO
 if not travado:
  if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): dir.y-=1
  if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): dir.y+=1
  if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): dir.x-=1
  if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): dir.x+=1
 var vel:=AGACHADO if agachado else (CORRER if Input.is_physical_key_pressed(KEY_SHIFT) else ANDAR)
 var plano:=(transform.basis*Vector3(dir.x,0,dir.y)).normalized()*vel
 velocity.x=lerpf(velocity.x,plano.x,minf(1,dt*10)); velocity.z=lerpf(velocity.z,plano.z,minf(1,dt*10))
 velocity.y=0.0 if is_on_floor() else velocity.y-9.8*dt
 move_and_slide()
 # Cabeça: altura do olho e balanço leve do passo.
 var alvo:=OLHO_AGACHADO if agachado else OLHO_EM_PE
 var v:=Vector2(velocity.x,velocity.z).length()
 passo+=dt*v*3.2
 cabeca.position.y=lerpf(cabeca.position.y,alvo,minf(1,dt*8))+sin(passo)*.012*minf(1,v)
 _atualizar_mira()

func _atualizar_mira() -> void:
 mira=null
 var de:=camera.global_position; var para:=de-camera.global_transform.basis.z*ALCANCE
 var q:=PhysicsRayQueryParameters3D.create(de,para,1|4); q.exclude=[get_rid()]; q.collide_with_areas=true
 var h:=get_world_3d().direct_space_state.intersect_ray(q)
 if h.is_empty(): return
 var n: Node=h["collider"]
 while n!=null:
  if n.has_meta("interagir") or n.has_method("toggle"): mira=n; return
  n=n.get_parent()

func interagir() -> void:
 if travado or mira==null: return
 if mira.has_method("toggle") and not mira.has_meta("interagir") and not mira.has_meta("trancada"): mira.toggle()
 interagiu.emit(mira)

func texto_mira() -> String:
 if mira==null: return ""
 if mira.has_meta("interagir"): return str(mira.get_meta("interagir"))
 if mira.has_meta("trancada"): return "Abrir porta"
 if mira.has_method("toggle"): return "Fechar porta" if mira.opened else "Abrir porta"
 return ""
