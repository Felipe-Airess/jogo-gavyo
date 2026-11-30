extends RefCounted
## Fluxo aprovado em 09/11. Só transforma corpos/objetos; animação fica no controlador.
const PAINEL:=Rect2i(87,36,3,3)
const CODIGO:="2714"
var game: Node3D
var fundos: Node3D
var estrutura: Node3D
var grade_pivo: Node3D
var grade_corpo: StaticBody3D
var telhado: Node3D
var lousa: Node3D
var trancas: Array[Node3D]=[]
var degraus: Array[Vector3]=[]
var fundos_abertos:=false
var telhado_quebrado:=false
var senha_lida:=false
var grade_aberta:=false
var legado_concluido:=false
var modo:=""
var clock:=0.0
var de:=Vector3.ZERO
var para:=Vector3.ZERO
var mascara:=1
var modal:=false
var entrada:=""
var camada: CanvasLayer
var painel: Control
var botoes: Array[Button]=[]

func setup(owner_game: Node3D) -> void:
 game=owner_game
 var s=game.school
 estrutura=Node3D.new();estrutura.name="FluxoEstrutura";s.add_child(estrutura)
 for d in s.doors:
  if d.title=="Cozinha" and s.celula_de(d.position).y==40: fundos=d
 assert(fundos!=null,"Porta dos fundos da cantina ausente na grade")
 fundos.locked=true
 fundos.title="[PROVISÓRIO] Fundos da cantina"
 _grade();_acesso();_lousa();_fechaduras();_teclado();_luzes()

func _peca(size: Vector3,at: Vector3,color: Color,solid:=false,parent: Node3D=null) -> Node3D:
 var node=StaticBody3D.new() if solid else Node3D.new()
 (estrutura if parent==null else parent).add_child(node);node.position=at
 if solid:
  node.collision_layer=1;node.collision_mask=2
  var cs=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=size;cs.shape=shape;node.add_child(cs)
 var mi=MeshInstance3D.new();var mesh=BoxMesh.new();mesh.size=size;mi.mesh=mesh
 var mat=StandardMaterial3D.new();mat.albedo_color=color;mat.roughness=.9;mi.material_override=mat;node.add_child(mi)
 return node

var grade_giro:=0.0
var grade_largura:=2.8
## Grade com cadeado na chegada lá em cima, atravessando o último lance.
func _grade() -> void:
 var s=game.school
 grade_pivo=Node3D.new();grade_pivo.name="GradeEscada";estrutura.add_child(grade_pivo)
 var w: float=s.stairs_largura_topo+.8
 grade_largura=w
 var lado: Vector3=s.stairs_lado
 grade_pivo.position=s.stairs_top-lado*w*.5+Vector3.DOWN*.25
 grade_giro=atan2(lado.x,lado.z)
 grade_pivo.rotation.y=grade_giro
 var h:=2.75
 grade_corpo=_peca(Vector3(.10,h,w),Vector3(0,h*.5,w*.5),Color(.12,.14,.13),true,grade_pivo)
 grade_corpo.get_child(1).visible=false # colisão contínua, barras visuais abertas.
 for i in int(w/.2)+1: _peca(Vector3(.07,h,.045),Vector3(0,h*.5,i*.2),Color(.16,.19,.17),false,grade_pivo)
 for y in [.12,1.2,h-.1]: _peca(Vector3(.08,.08,w),Vector3(0,y,w*.5),Color(.18,.21,.19),false,grade_pivo)
 _peca(Vector3(.14,.23,.14),Vector3(.12,1.15,w-.35),Color(.55,.46,.22),false,grade_pivo).name="Cadeado"

func _acesso() -> void:
 var s=game.school
 # Plataformas de manutenção na lateral leste: saltos verticais <= 1,8 m.
 # A porta dos fundos é o único acesso ao pequeno pátio de manutenção.
 var x:=92.0
 for data in [[43.0,0.0],[41.5,1.7],[39.5,3.4],[37.0,5.1],[37.0,6.8]]:
  var p=s.cel(x,float(data[0]),float(data[1]));degraus.append(p)
 for i in range(1,5):
  var p=degraus[i]
  _peca(Vector3(2.8,.18,2.4),p-Vector3.UP*.09,Color(.30,.32,.30),true).name="ApoioCantina%d"%i
 # Passarela do último apoio até o painel. Sem movimento instantâneo entre alas.
 _peca(Vector3(3,.16,4.4),s.cel(91.5,37.8,6.72),Color(.33,.34,.32),true).name="PassarelaTelhado"
 # Painel removível substitui essas nove células no telhado mesclado.
 telhado=Node3D.new();telhado.name="TelhadoQuebravel";estrutura.add_child(telhado)
 _peca(Vector3(3,.15,3),s.cel(88,37,6.725),Color(.37,.38,.36),true,telhado)
 # Borda solta elevada: o chute frontal original atinge a borda da cobertura.
 _peca(Vector3(1.1,.45,.16),s.cel(88,38,7.025),Color(.42,.41,.37),true,telhado)

func _lousa() -> void:
 var s=game.school
 lousa=_peca(Vector3(3,1.4,.07),s.cel(7,4.7,s.LEVEL+1.65),Color(.80,.80,.77))   # quadro branco (10/11)
 lousa.name="SenhaNaLousa"
 # Meio apagada (level design 10/11): os dois últimos dígitos só aparecem
 # com a lanterna do celular acesa e perto (marca de pincel que reflete).
 var label=Label3D.new();label.text="[PROVISÓRIO]  3 x 9 = 27\n"+CODIGO.substr(0,2)+" _ _"
 label.font=load("res://prototipo/interface.ttf");label.font_size=40;label.pixel_size=.005
 label.modulate=Color(.10,.18,.50);label.outline_size=0;label.position.z=.05;lousa.add_child(label)   # pincel azul
 escrita=label
 _textos_lousa=["[PROVISÓRIO]  3 x 9 = 27\n"+CODIGO.substr(0,2)+" _ _",
  "[PROVISÓRIO]  3 x 9 = 27    7 x 2 = 14\n"+CODIGO.substr(0,2)+" "+CODIGO.substr(2)]

var escrita: Label3D
var _textos_lousa: Array=[]
var revelada:=false
## Lanterna acesa e perto da lousa: o resto da senha aparece (pincel que reflete).
func atualizar_lousa() -> void:
 if escrita==null: return
 revelada=game.bag_found and game.phone_light and game.player.position.distance_to(lousa.global_position)<5.0
 escrita.text=_textos_lousa[1 if revelada else 0]
## O que está escrito na lousa (inteiro), lido ou não.
func texto_lousa() -> String:
 return _textos_lousa[1] if not _textos_lousa.is_empty() else escrita.text

func _fechaduras() -> void:
 var d=game.objectives.bag_door
 for i in 3:
  var lock=_peca(Vector3(.13,.18,.12),Vector3(d.width*.32,-.4+i*.28,.09),Color(.57,.47,.23),false,d.body)
  lock.name="Fechadura%d"%(i+1);trancas.append(lock)

func ponto_grade() -> Vector3:
 return grade_pivo.position+Basis(Vector3.UP,grade_giro)*Vector3(.15,1.1,grade_largura*.55)
func ponto_queda() -> Vector3: return game.school.cel(88,37,game.school.LEVEL)
func ponto_chute() -> Vector3: return game.school.cel(88,39.2,6.8)
func perto(at: Vector3,distance:=1.9) -> bool:
 if not game._near_looking(at,distance):return false
 var ray=PhysicsRayQueryParameters3D.create(game.player.position+Vector3.UP*.9,at,1)
 var hit=game.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit.is_empty():return true
 # A folha/grade é o alvo da interação, não uma parede ocultando o alvo.
 return (at.distance_to(fundos.center())<.05 and hit.collider==fundos.body) or (at.distance_to(ponto_grade())<.05 and hit.collider==grade_corpo)

func etapa() -> String:
 if game.cozinha!=null and game.cozinha.estado!="feito":return "cozinha"
 if game.video_recorded:return "portao"
 if not game.objectives.has_bag_keys() and not game.bag_found:return "chaves"
 if not fundos_abertos and not game.bag_found:return "cantina"
 if game.player.position.y<6.0 and not telhado_quebrado and not game.bag_found:return "escalada"
 if not telhado_quebrado and not game.bag_found:return "telhado"
 if not game.bag_found:return "bolsa"
 if not senha_lida and not grade_aberta:return "senha"
 if not grade_aberta:return "grade"
 return "ritual"
func objetivo() -> String:
 var e=etapa()
 return game.objectives.text("fluxo_"+e) if game.objectives.texts.has("fluxo_"+e) else game.objectives.text("objetivo_"+e) if game.objectives.texts.has("objetivo_"+e) else ""
func alvo() -> Vector3:
 match etapa():
  "cozinha":return game.cozinha.porta
  "chaves":
   for id in game.objectives.BAG_KEYS:
    if id not in game.objectives.collected:return game.objectives.position_of(id)
  "cantina":return fundos.center()
  "escalada":return degraus[0]+Vector3.UP*.7
  "telhado":return ponto_chute()+Vector3.UP*.5
  "bolsa":return game.objectives.bag_door.center()
  "senha":return lousa.position
  "grade":return ponto_grade()
  "ritual":return game.school.ritual_approach
 return game.school.gate_at

func prompt() -> String:
 if perto(fundos.center()):return game.objectives.text("fluxo_cantina")
 if not grade_aberta and perto(ponto_grade(),2.4):return game.objectives.text("fluxo_grade")
 if not senha_lida and perto(lousa.position,2.6):return game.objectives.text("fluxo_senha")
 if not telhado_quebrado and game.player.position.distance_to(ponto_chute())<2.0:return game.objectives.text("fluxo_telhado")
 if fundos_abertos and game.player.position.distance_to(degraus[0])<2:return game.objectives.text("fluxo_escalada")
 return ""
func interact() -> bool:
 if perto(fundos.center()):
  if not game.objectives.has_key():game.hud.say(game.objectives.text("fluxo_cantina"),4);return true
  fundos.locked=false;fundos_abertos=true;fundos.set_open(not fundos.opened);return true
 if not grade_aberta and perto(ponto_grade(),2.4):
  if game.player.position.y<game.school.LEVEL-.25:game.hud.say(game.objectives.text("fluxo_grade"),4);return true
  abrir_teclado();return true
 if not senha_lida and perto(lousa.position,2.6):
  if not revelada: game.hud.say(game.objectives.text("fluxo_senha_apagada"),5);return true
  senha_lida=true;game.hud.say(game.objectives.text("fluxo_descobriu_senha")+" · "+CODIGO,6);return true
 if not telhado_quebrado and game.player.position.distance_to(ponto_chute())<2.0:
  _comecar("chute",ponto_chute(),"Kicking",1.5);return true
 if fundos_abertos and game.player.position.distance_to(degraus[0])<2:
  _comecar("escalar",degraus[1],"novo/U_Escalada",2.0);return true
 return false

var segmento:=1
var duracao:=2.0
func _comecar(next: String,target: Vector3,clip: String,seconds: float) -> void:
 var p=game.player
 if game.parkour!=null:game.parkour.cancelar()
 modo=next;clock=0;de=p.position;para=target;duracao=seconds
 mascara=p.collision_mask;p.collision_mask=0;p.velocity=Vector3.ZERO;p.state="fluxo"
 if next=="escalar":segmento=1
 p.face(target if next!="chute" else game.school.cel(88,37,6.8),1)
 p.start_action(clip,p.anim.get_animation(clip).length/seconds)
 game.phase="fluxo"
func tick(dt: float) -> void:
 var p=game.player
 clock+=dt
 match modo:
  "escalar":
   var t=clampf(clock/duracao,0,1)
   var meio=Vector3(de.x,para.y,de.z)
   p.position=de.lerp(meio,smoothstep(.15,.65,t)) if t<.65 else meio.lerp(para,smoothstep(.65,1,t))
   if clock>=duracao:
    segmento+=1
    if segmento<5:
     de=p.position;para=degraus[segmento];clock=0;p.face(para,1);p.start_action("novo/U_Escalada",p.anim.get_animation("novo/U_Escalada").length/duracao)
    else:_sair()
  "chute":
   if clock>=.85 and not telhado_quebrado:
    telhado_quebrado=true;telhado.visible=false
    for b in telhado.find_children("*","StaticBody3D",true,false):b.collision_layer=0
   if clock>=duracao:
    modo="queda";clock=0;de=p.position;para=ponto_queda();p.collision_mask=mascara
    p.start_action("novo/Jump_Start",1.0)
  "queda":
   var d=Vector3(para.x-p.position.x,0,para.z-p.position.z)
   p.velocity.x=clampf(d.x*4,-2.5,2.5);p.velocity.z=clampf(d.z*4,-2.5,2.5)
   p.velocity.y-=18*dt;p.move_and_slide()
   if p.is_on_floor() and p.position.y<game.school.LEVEL+.15:
    p.start_action("novo/U_Pouso",p.anim.get_animation("novo/U_Pouso").length/.9);modo="pouso";clock=0
   elif clock>5.0:
    # Falha física explícita: não teletransportar para esconder um acesso quebrado.
    push_error("Fluxo: queda da cantina não encontrou o corredor")
    _sair()
  "pouso":
   p.velocity=Vector3.ZERO
   if clock>=.9:_sair()
 p.animate(dt)
func _sair() -> void:
 var p=game.player
 p.collision_mask=mascara;p.velocity=Vector3.ZERO;p.state="idle";p.play("guarda")
 modo="";game.phase="investigate"
func cancelar() -> void:
 fechar_teclado()
 if modo!="":_sair()

const CADEADO:=preload("res://capitulo1/cadeado_ui.gd")
func _teclado() -> void:
 camada=CanvasLayer.new();camada.layer=85;game.add_child(camada)
 painel=CADEADO.new();painel.visible=false;camada.add_child(painel)
 botoes=painel.botoes
 painel.testar.connect(func(_c):digitar("OK"))
 painel.fechar.connect(fechar_teclado)
 painel.mudou.connect(func():entrada=painel.codigo())
func abrir_teclado() -> void:
 modal=true;painel.reiniciar();_visor();painel.visible=true
 painel.position=((game.get_viewport().get_visible_rect().size-painel.size)*.5-Vector2(0,40)).max(Vector2.ZERO)
 if game.touch!=null:game.touch.release_all()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func _visor() -> void:
 entrada=painel.codigo();painel.titulo="CADEADO DA GRADE"
## Compatível com o teclado antigo: dígito escreve na roda escolhida e avança,
## "←" volta uma roda, "OK" testa a combinação das quatro rodas.
func digitar(value: String) -> void:
 if value=="OK":
  if painel.codigo()==CODIGO:
   painel.acertou()
   grade_aberta=true;grade_pivo.rotation.y=grade_giro+PI*.5;grade_corpo.collision_layer=0
   game.sound.emit_at("portao",ponto_grade(),-8);fechar_teclado();game._build_paths()
   if game.caminho!=null:game.caminho._montar_grade()
  else:
   painel.errou();painel.reiniciar();painel.tremor=.45
   game.hud.say(game.objectives.text("fluxo_codigo_errado"),3)
 elif value=="←":painel.voltar()
 elif value.is_valid_int():painel.escrever(int(value))
 _visor()
func fechar_teclado() -> void:
 modal=false
 if painel!=null:painel.visible=false
 if game!=null:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if game.touch!=null or game.qa_mode or game.paused else Input.MOUSE_MODE_CAPTURED
func handle_key(event: InputEvent) -> bool:
 if not modal:return false
 if event is InputEventKey and event.pressed:
  if event.keycode==KEY_ESCAPE and not event.echo:fechar_teclado()
  elif event.keycode==KEY_BACKSPACE:digitar("←")
  elif event.keycode in [KEY_ENTER,KEY_KP_ENTER] and not event.echo:digitar("OK")
  elif event.keycode in [KEY_UP,KEY_W]:painel.girar_roda(painel.sel,1);_visor()
  elif event.keycode in [KEY_DOWN,KEY_S]:painel.girar_roda(painel.sel,-1);_visor()
  elif event.keycode in [KEY_LEFT,KEY_A]:painel.mover(-1)
  elif event.keycode in [KEY_RIGHT,KEY_D]:painel.mover(1)
  elif event.keycode>=KEY_0 and event.keycode<=KEY_9 and not event.echo:digitar(str(event.keycode-KEY_0))
  elif event.keycode>=KEY_KP_0 and event.keycode<=KEY_KP_9 and not event.echo:digitar(str(event.keycode-KEY_KP_0))
 return true
func handle_touch(event: InputEvent) -> bool:
 if not modal or not (event is InputEventScreenTouch or event is InputEventScreenDrag):return false
 if event is InputEventScreenTouch and event.pressed:
  for b in botoes:
   if b.get_global_rect().has_point(event.position):b.pressed.emit();break
 return true
func save_state() -> Dictionary:
 return {"fundos":fundos_abertos,"telhado":telhado_quebrado,"senha":senha_lida,"grade":grade_aberta,"legado":legado_concluido}
func restore_state(data: Dictionary) -> void:
 cancelar();fundos_abertos=data.get("fundos",false);telhado_quebrado=data.get("telhado",false);senha_lida=data.get("senha",false);grade_aberta=data.get("grade",false);legado_concluido=data.get("legado",false)
 fundos.locked=not fundos_abertos;fundos.set_open(fundos_abertos,true)
 telhado.visible=not telhado_quebrado
 for b in telhado.find_children("*","StaticBody3D",true,false):b.collision_layer=0 if telhado_quebrado else 1
 grade_pivo.rotation.y=grade_giro+(PI*.5 if grade_aberta else 0.0);grade_corpo.collision_layer=0 if grade_aberta else 1
 if legado_concluido:game.objectives.bag_door.locked=false
 atualizar_trancas()

func atualizar_trancas() -> void:
 for i in trancas.size():trancas[i].visible=not game.objectives.unlocked and not legado_concluido

func _luzes() -> void:
 var s=game.school
 for cell in [Vector2(88,36),Vector2(88,25),Vector2(88,14),Vector2(76,13),Vector2(64,13),Vector2(52,13),Vector2(40,13),Vector2(28,13),Vector2(16.5,12)]:
  s._lamp(s.cel(cell.x,cell.y,s.LEVEL+2.7),Color(.74,.79,.80),7.0,.9)
 s._lamp(s.cel(94.7,43,2.8),Color(.72,.77,.78),5.5,.9)
 for cell in [Vector2(92,43),Vector2(92,37)]:
  s._lamp(s.cel(cell.x,cell.y,8.4),Color(.68,.75,.82),8.0,1.0)
