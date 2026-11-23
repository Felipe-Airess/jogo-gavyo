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
var cuscuz: StaticBody3D
var blusa: Node3D
var mictorio: StaticBody3D
var feito:={}               # eventos de uma vez só
var vulto: Node3D
var edson: Node3D
var env: Environment
var sol: DirectionalLight3D
const DEF=preload("res://capitulo1/modelos_definitivos.gd")
const BIBLIOTECA=preload("res://capitulo1/animacoes/biblioteca.res")
## Edson provisório: modelo de algum colega até o do Edson existir.
const MODELO_EDSON:="passa_marcha"
const SOM_TRINCO=preload("res://capitulo1/assets/sons/02_PORTAS_RANGIDOS/rpg-audio/metalLatch.ogg")
const SOM_CORRENTE=preload("res://capitulo1/assets/sons/08_FOLEY_DIVERSOS/oga-rpg-pack/RPG Sound Pack/inventory/chainmail1.wav")
const SOM_PORTAO=preload("res://capitulo1/assets/sons/02_PORTAS_RANGIDOS/rpg-audio/doorClose_4.ogg")

func setup(owner_main: Node3D) -> void:
 main=owner_main; s=main.school; j=main.jogador; hud=main.hud
 j.interagiu.connect(_interagiu)
 env=s.find_children("*","WorldEnvironment",true,false)[0].environment
 _ceu("tarde")
 _abertura()
 _cozinha()
 _banheiro()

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
 if alvo==mictorio:
  mictorio.remove_meta("interagir"); feito["mijou"]=true
  hud.pensar("[Miguel mija, olha para os cantos.]",3.5)
 elif alvo==cuscuz:
  _comer()
 elif alvo==interruptor:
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

# --------------------------------------------------------------- céu e luz
## Fim de tarde rosado e enevoado -> noite azul (referências do Felipe).
func _ceu(fase: String) -> void:
 if sol==null:
  for l in s.find_children("*","DirectionalLight3D",true,false): sol=l
 var ceu:=Sky.new(); var m:=ProceduralSkyMaterial.new(); ceu.sky_material=m
 env.background_mode=Environment.BG_SKY; env.sky=ceu
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.fog_enabled=true
 if fase=="tarde":
  m.sky_top_color=Color(.32,.30,.48); m.sky_horizon_color=Color(.95,.55,.45); m.ground_horizon_color=Color(.55,.38,.40); m.ground_bottom_color=Color(.12,.10,.14)
  env.ambient_light_color=Color(.62,.50,.58); env.ambient_light_energy=.55
  env.fog_light_color=Color(.70,.48,.50); env.fog_density=.012
  sol.visible=true; sol.light_color=Color(1,.62,.42); sol.light_energy=.9; sol.rotation_degrees=Vector3(-9,-70,0); sol.shadow_enabled=true; sol.light_cull_mask=0xFFFFFFFF
 else:
  m.sky_top_color=Color(.02,.03,.09); m.sky_horizon_color=Color(.08,.12,.28); m.ground_horizon_color=Color(.05,.07,.16); m.ground_bottom_color=Color(.01,.01,.03)
  env.ambient_light_color=Color(.30,.38,.70); env.ambient_light_energy=.42
  env.fog_light_color=Color(.06,.09,.20); env.fog_density=.02
  sol.visible=true; sol.light_color=Color(.55,.68,1.0); sol.light_energy=.25; sol.rotation_degrees=Vector3(-50,-30,0); sol.shadow_enabled=true

# ---------------------------------------------------------------- 2. cozinha
## Cuscuz que sobrou da merenda, na ilha. Depois de comer, pelo passa-prato
## ele vê o Edson atravessar o refeitório, trancar o portão e apagar as luzes.
func _cozinha() -> void:
 cuscuz=_interagivel("Comer o cuscuz",Vector3(.26,.10,.26),Vector3(44.6,.95,3.5),Color(.93,.78,.35))

func _comer() -> void:
 cuscuz.queue_free(); cuscuz=null
 hud.pensar("[Miguel come o cuscuz, momento engraçado.]",3.5)
 get_tree().create_timer(4.0).timeout.connect(_edson_sai)

func _edson_sai() -> void:
 edson=DEF.instantiate(MODELO_EDSON); main.add_child(edson)
 var ap: AnimationPlayer=edson.find_children("*","AnimationPlayer",true,false)[0]
 ap.add_animation_library("novo",BIBLIOTECA); ap.play("novo/Walk")
 var rota:=[s.cel(93,33.2),s.cel(79,33.2),s.cel(76,34),s.cel(76,48)]
 edson.global_position=rota[0]
 var t:=create_tween()
 for k in range(1,rota.size()):
  var de: Vector3=rota[k-1]; var para: Vector3=rota[k]
  t.tween_callback(func(): edson.look_at(Vector3(para.x,edson.global_position.y,para.z),Vector3.UP,true))
  t.tween_property(edson,"global_position",para,de.distance_to(para)/1.3)
 # Fora de vista: no portão ele tranca a corrente e as luzes do pátio apagam.
 t.tween_callback(func(): edson.visible=false; ap.stop())
 t.tween_interval(3.0)
 t.tween_callback(func(): _som(SOM_PORTAO,-6))
 t.tween_interval(.6)
 t.tween_callback(func(): _som(SOM_CORRENTE,-4))
 t.tween_interval(.8)
 t.tween_callback(func(): _som(SOM_TRINCO,-6))
 t.tween_interval(1.5)
 t.tween_callback(_apagar)

func _apagar() -> void:
 # Refeitório, pátio e corredores apagam; ficam as lâmpadas das salas fechadas.
 for item in s.lampadas:
  var l: OmniLight3D=item["luz"]
  if l==luz_sala: continue
  var c: Vector2i=s.celula_de(l.global_position)
  if not s.COZINHA_VISUAL.AREA.has_point(c) and not s.rooms["Banheiro masculino"]["rect"].has_point(c): l.visible=false
 s.lampadas_falhando.clear()
 _ceu("noite")
 etapa="noite"
 hud.pensar("[Portão trancado, luzes apagadas: o Edson foi embora. Ele está preso.]",4.5)

func _som(som: AudioStream,db:=0.0) -> void:
 var p:=AudioStreamPlayer.new(); p.stream=som; p.volume_db=db; main.add_child(p); p.play()
 p.finished.connect(p.queue_free)

# --------------------------------------------------------------- 3. banheiro
## Banheiro masculino da quadra: a única luz acesa no escuro. No fundo, uma
## blusa pendurada (sobre uma toalha escura) que de longe parece alguém.
func _banheiro() -> void:
 var r: Rect2i=s.rooms["Banheiro masculino"]["rect"]
 var fundo: Vector3=s.cel(r.position.x+.35,r.position.y+1.6)
 blusa=Node3D.new(); main.add_child(blusa); blusa.global_position=fundo
 blusa.rotation.y=-PI*.5
 var escuro:=StandardMaterial3D.new(); escuro.albedo_color=Color(.07,.07,.08); escuro.roughness=1
 var pano:=StandardMaterial3D.new(); pano.albedo_color=Color(.55,.56,.58); pano.roughness=1
 for peca in [[Vector3(.42,1.25,.06),Vector3(0,.95,0),escuro],   # toalha comprida (o "corpo")
  [Vector3(.50,.62,.08),Vector3(0,1.38,.02),pano],               # blusa (os "ombros")
  [Vector3(.20,.22,.07),Vector3(0,1.78,0),escuro]]:              # capuz no gancho (a "cabeça")
  var mi:=MeshInstance3D.new(); var bm:=BoxMesh.new(); bm.size=peca[0]; mi.mesh=bm; mi.material_override=peca[2]
  mi.position=peca[1]; blusa.add_child(mi)
 mictorio=_interagivel("Usar o mictório",Vector3(.40,.55,.25),s.cel(r.position.x+3.5,r.position.y+.32,.95),Color(.85,.86,.84))
 # Porta aberta (o Edson usa este banheiro) e uma lâmpada quente própria.
 for d in s.doors:
  if d.title=="Banheiro masculino": d.set_open(true,true)
 var luz:=OmniLight3D.new(); luz.light_color=Color(1,.82,.6); luz.light_energy=1.4; luz.omni_range=6.5
 luz.shadow_enabled=true; main.add_child(luz); luz.global_position=s.cel(r.position.x+3.5,r.position.y+2,2.8)
 var tubo:=MeshInstance3D.new(); var tm:=BoxMesh.new(); tm.size=Vector3(1.0,.05,.14); tubo.mesh=tm
 var tmat:=StandardMaterial3D.new(); tmat.emission_enabled=true; tmat.emission=Color(1,.88,.7); tmat.emission_energy_multiplier=3
 tubo.material_override=tmat; main.add_child(tubo); tubo.global_position=luz.global_position+Vector3.UP*.12
 # Arandela quente no fim da passagem, junto à porta: quem cruza ali vira
 # silhueta para quem olha do corredor da escada.
 var arandela:=OmniLight3D.new(); arandela.light_color=Color(1,.72,.45); arandela.light_energy=2.2; arandela.omni_range=7
 arandela.shadow_enabled=true; main.add_child(arandela); arandela.global_position=s.cel(r.end.x+1.6,r.end.y-.2,2.5)
 var lamp:=MeshInstance3D.new(); var lm:=SphereMesh.new(); lm.radius=.09; lm.height=.18; lamp.mesh=lm
 var lmat:=StandardMaterial3D.new(); lmat.emission_enabled=true; lmat.emission=Color(1,.75,.5); lmat.emission_energy_multiplier=6
 lamp.material_override=lmat; main.add_child(lamp); lamp.global_position=arandela.global_position+Vector3.UP*.1

func _physics_process(_dt: float) -> void:
 if j==null or etapa!="noite": return
 var olho: Vector3=j.camera.global_position
 # Blusa: de longe parece gente; de perto é só pano.
 if blusa!=null:
  var d:=olho.distance_to(blusa.global_position+Vector3.UP*1.3)
  if not feito.has("blusa_longe") and d<9.5 and d>2.6 and _vendo(blusa.global_position+Vector3.UP*1.3):
   feito["blusa_longe"]=true; hud.pensar("[Tem alguém parado no fundo do banheiro?]",3.0)
  if feito.has("blusa_longe") and not feito.has("blusa_perto") and d<1.7:
   feito["blusa_perto"]=true; hud.pensar("[É só uma blusa pendurada. Alívio, piada.]",3.5)
 # 4. Hesitação antes da escada; quem olhar para trás vê o vulto.
 # Cruzamento da passagem com o corredor da escada: dali se vê, para trás,
 # a passagem inteira até a porta do banheiro (~35 m).
 if feito.has("mijou") and not feito.has("hesitou") and j.global_position.distance_to(s.cel(39.5,12.5))<3.0:
  feito["hesitou"]=true
  hud.pensar("[Lá em cima está escuro. Medo do escuro, hesita.]",4.0)
  _vulto()

## Silhueta do Edson atravessando o fundo da faixa do pátio até o banheiro.
func _vulto() -> void:
 vulto=DEF.instantiate(MODELO_EDSON); main.add_child(vulto)
 var ap: AnimationPlayer=vulto.find_children("*","AnimationPlayer",true,false)[0]
 ap.add_animation_library("novo",BIBLIOTECA); ap.play("novo/Walk")
 var r: Rect2i=s.rooms["Banheiro masculino"]["rect"]
 var porta: Vector3=s.cel(r.end.x+.9,r.position.y+.8)
 var de: Vector3=s.cel(r.end.x+3.4,r.end.y-1.0)   # cruza na frente da arandela, devagar
 vulto.global_position=de; vulto.look_at(Vector3(porta.x,de.y,porta.z),Vector3.UP,true)
 var t:=create_tween(); t.tween_property(vulto,"global_position",porta,de.distance_to(porta)/.9)
 t.tween_callback(func(): vulto.queue_free(); vulto=null)

func _vendo(p: Vector3) -> bool:
 var cam: Camera3D=j.camera
 if cam.is_position_behind(p): return false
 var tela: Vector2=cam.unproject_position(p); var vp:=cam.get_viewport().get_visible_rect().size
 if tela.x<0 or tela.y<0 or tela.x>vp.x or tela.y>vp.y: return false
 var q:=PhysicsRayQueryParameters3D.create(cam.global_position,p,1); q.exclude=[j.get_rid()]
 return j.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
