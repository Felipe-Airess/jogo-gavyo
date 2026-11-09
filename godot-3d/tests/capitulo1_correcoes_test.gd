extends SceneTree
## Correções do teste de Felipe (09/11): porta da abertura, escada, brilho,
## ventilação e cozinha legível.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok: passed+=1; print("PASS ",message)
 else: failed+=1; print("FAIL ",message)
func tick(seconds: float) -> void:
 for i in int(seconds*60):
  game._physics_process(1.0/60.0); game._process(1.0/60.0)
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 var porta=game.objectives.bag_door
 check(porta.locked,"sala da bolsa começa trancada")
 game.begin(); tick(.5)
 check(porta.opened,"na abertura (de dia) a porta do 3º Informática abre de verdade")
 tick(game.abertura.DEITADO_FIM)
 check(porta.locked and not porta.opened,"no corte para a noite ela volta trancada e fechada")
 game.end_intro()
 check(porta.locked,"depois da abertura continua trancada até a chave")
 # Escada: a velocidade do corpo não é mais travada pelo clipe.
 var s=game.school
 var desce: Vector3=(s.stairs_bottom-s.stairs_top); desce.y=0; desce=desce.normalized()
 game.player.position=s.stairs_top.lerp(s.stairs_bottom,.5)
 game.player.velocity=desce*1.45
 game.player.motion.travelling=true
 game.player.motion.prepare_velocity()
 var plano: float=Vector2(game.player.velocity.x,game.player.velocity.z).length()
 check(plano>1.4,"descer a escada mantém 1,45 m/s (antes travava em 0,39)")
 # Brilho.
 var env: Environment=s.find_children("*","WorldEnvironment",true,false)[0].environment
 check(s.ambiente_base>=.45,"ambiente da noite mais claro")
 game.brilho=1.0; game.mudar_brilho(.25)
 check(is_equal_approx(env.ambient_light_energy,s.ambiente_base*game.brilho) and game.brilho>1.2,"[+] aumenta o brilho")
 game.mudar_brilho(-.25)
 # Ventilação maior.
 var grade=game.ventilacao.grades[0]["no"].get_child(0)
 check(grade.mesh.size.x>=.85,"grade da ventilação maior (90 cm)")
 # Cozinha legível.
 var cz=game.cozinha
 check(is_instance_valid(cz.lampada) and cz.lampada.light_energy>=2.0,"lâmpada quente sobre a mesa da cozinha")
 game.player.position=cz.porta+Vector3(0,0,-1.3); tick(.2)
 check(game.phase=="cozinha" and cz.cantarolar.playing,"na cena ele cantarola cortando (ensina a regra)")
 tick(cz.Q4+.2)
 check(cz.estado=="jogo" and cz.olhar=="perto" and not cz.cantarolar.playing,"no jogo começa olhando, em silêncio")
 var ordem:=[]; var cantou_longe:=true; var calou_virando:=true
 for i in 900:
  tick(1.0/60.0); cz.vigilancia=0.0
  if ordem.is_empty() or ordem[-1]!=cz.olhar: ordem.append(cz.olhar)
  if cz.olhar=="longe" and cz.ciclo>.05 and not cz.cantarolar.playing: cantou_longe=false
  if cz.olhar=="virando" and cz.cantarolar.playing: calou_virando=false
  if ordem.size()>=5: break
 check(ordem==["perto","desvirando","longe","virando","perto"],"fases: olhando → vira de costas → janela → aviso → olhando "+str(ordem))
 check(cantou_longe and calou_virando,"cantarola de costas e para de cantar antes de virar")
 print("CAPITULO1_CORRECOES: %d passed, %d failed"%[passed,failed])
 game.queue_free()
 for i in 3: await process_frame
 await create_timer(.1).timeout
 quit(1 if failed else 0)
