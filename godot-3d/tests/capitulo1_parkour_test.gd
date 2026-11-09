extends SceneTree
## Parkour (Felipe, 09/11): pulo, subir, pular por cima, escalada alta,
## deslizar e rolamento, numa arena montada longe do mapa.
var passed:=0
var failed:=0
var game
const O:=Vector3(300,0,300)
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok: passed+=1; print("PASS ",message)
 else: failed+=1; print("FAIL ",message)
func tick(seconds: float) -> void:
 for i in int(seconds*60):
  game._physics_process(1.0/60.0); game._process(1.0/60.0)
func bloco(tamanho: Vector3,centro: Vector3) -> void:
 var b=StaticBody3D.new(); b.collision_layer=1
 var c=CollisionShape3D.new(); var s=BoxShape3D.new(); s.size=tamanho; c.shape=s; b.add_child(c)
 game.add_child(b); b.global_position=centro
func preparar(onde: Vector3,dir: Vector3,vel:=0.0) -> void:
 var p=game.player
 p.state="idle"; p.hidden=false; game._crouch(false)
 p.global_position=onde; p.velocity=dir*vel
 p.face(onde+dir,1.0)
 for i in 4: await physics_frame
 p.velocity=dir*vel
func ate_terminar(limite:=3.0) -> void:
 var t:=0.0
 while game.parkour.ativo() and t<limite:
  tick(1.0/60.0); t+=1.0/60.0
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.skip_intro(); tick(.3)
 game.phase="investigate"
 for e in game.enemies: e.position+=Vector3(0,-50,0)
 # Arena: chão e obstáculos ao longo de +X.
 bloco(Vector3(60,1,60),O+Vector3(0,-.5,0))
 bloco(Vector3(1.6,.8,3),O+Vector3(3.0,.4,0))           # caixa baixa (subir)
 bloco(Vector3(.3,.9,3),O+Vector3(3.0,.45,8))            # mureta fina (por cima)
 bloco(Vector3(1.6,1.8,3),O+Vector3(3.0,.9,16))          # caixa alta (escalada)
 bloco(Vector3(.4,3.2,3),O+Vector3(3.0,1.6,24))          # parede
 bloco(Vector3(.6,.5,3),O+Vector3(4.0,1.25,32))          # barra a 1 m (deslizar)
 bloco(Vector3(3,3,3),O+Vector3(-6,1.5,-8))              # plataforma para a queda
 var x:=Vector3(1,0,0)
 var p=game.player
 var pk=game.parkour
 # Pulo no limpo.
 await preparar(O+Vector3(-3,0,-14),x)
 var y0: float=p.position.y
 check(pk.tentar(x) and pk.modo=="pulo","espaço sem obstáculo: pulo")
 var pico:=0.0
 var ouviu:=0.0
 for i in 90:
  tick(1.0/60.0); pico=maxf(pico,p.position.y-y0)
  if pk.modo=="pouso" and ouviu==0.0: ouviu=pk.barulho
  if not pk.ativo(): break
 check(pico>.5 and pico<1.0,"pulo sobe ~0,7 m (%.2f)"%pico)
 check(not pk.ativo() and p.state=="idle" and absf(p.position.y-y0)<.1,"pousa e devolve o controle")
 check(ouviu>0,"pouso faz barulho (cultistas ouvem)")
 # Subir na caixa baixa.
 await preparar(O+Vector3(1.8,0,0),x)
 var o: Dictionary=pk.obstaculo(p.position,x)
 check(not o.is_empty() and absf(o["altura"]-.8)<.08 and o["cabe"],"acha a caixa de 80 cm (%.2f)"%float(o.get("altura",-1)))
 check(game._dica_parkour()=="[Espaço] Subir","dica [Espaço] Subir perto da caixa")
 check(pk.tentar(x) and pk.modo=="subir" and String(p.motion.requested)=="novo/ClimbUp_1m","subir usa ClimbUp_1m")
 await ate_terminar(); tick(.2)
 check(p.position.y>.7 and p.position.y<.95 and p.collision_mask!=0,"termina em cima da caixa (y=%.2f)"%p.position.y)
 # Pular por cima da mureta, correndo.
 await preparar(O+Vector3(2.1,0,8),x,3.8)
 check(pk.tentar(x) and pk.modo=="por_cima" and String(p.motion.requested)=="novo/U_Vault","correndo na mureta fina: vault do Uthana")
 await ate_terminar()
 check(p.position.x>O.x+3.2 and p.position.y<.2,"aterrissa do outro lado (x=%.2f)"%(p.position.x-O.x))
 # Escalada alta.
 await preparar(O+Vector3(1.8,0,16),x)
 check(pk.tentar(x) and pk.modo=="subir" and pk.duracao>1.0 and String(p.motion.requested)=="novo/U_Escalada","caixa de 1,8 m: escalada alta (animação do Uthana)")
 await ate_terminar(); tick(.2)
 check(p.position.y>1.7,"termina em cima da caixa alta (y=%.2f)"%p.position.y)
 # Parede: nada.
 await preparar(O+Vector3(2.4,0,24),x)
 check(not pk.tentar(x) and not pk.ativo(),"parede de 3 m: não sobe nem pula")
 # Deslizar sob a barra.
 await preparar(O+Vector3(.5,0,32),x,3.8)
 check(pk.tentar_deslizar() and pk.modo=="deslizar" and p.crouched,"correndo + Ctrl: desliza agachado")
 await ate_terminar()
 check(p.position.x>O.x+4.4,"passa por baixo da barra de 1 m (x=%.2f)"%(p.position.x-O.x))
 # Queda alta correndo: rolamento.
 await preparar(O+Vector3(-4.75,3.02,-8),x)
 p.state="idle"
 game._crouch(false)
 pk.frente=x; pk._entrar("pulo"); pk.vel_plano=x*3.8; p.velocity=x*3.8; pk.maior_y=p.position.y
 var rolou:=false
 for i in 200:
  tick(1.0/60.0)
  if pk.modo=="rolar": rolou=true
  if not pk.ativo(): break
 check(rolou and p.state=="idle","queda de 3 m correndo: rola e levanta")
 # Agarrão cancela o parkour e devolve a colisão.
 await preparar(O+Vector3(1.8,0,0),x)
 pk.tentar(x); tick(.1)
 pk.cancelar()
 check(not pk.ativo() and p.collision_mask!=0,"cancelar devolve colisão e estado")
 print("CAPITULO1_PARKOUR: %d passed, %d failed"%[passed,failed])
 game.queue_free()
 for i in 3: await process_frame
 await create_timer(.1).timeout
 quit(1 if failed else 0)
