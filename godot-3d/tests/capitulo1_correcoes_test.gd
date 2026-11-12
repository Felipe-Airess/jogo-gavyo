extends SceneTree
## Correções do teste de Felipe (09/11): porta da abertura, escada, brilho,
## ventilação, cozinha legível, medo (tremor, visão turva, sustos) e caminho.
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
 # Medo: tremor e visão turva.
 game.phase="investigate"; game.player.state="idle"
 var m=game.medo; var cam: Camera3D=game.view.camera
 game.view.trauma=0.0; game.pressure.value=0.0; m.tensao=0.0; m.susto_lento=0.0
 tick(.3)
 var calmo: float=absf(cam.h_offset)+absf(cam.v_offset)
 m.susto(1.0); tick(1.0/60.0)
 var mat: ShaderMaterial=game.filter_rect.material
 var maior:=0.0
 for i in 20:
  tick(1.0/60.0); maior=maxf(maior,absf(cam.h_offset)+absf(cam.v_offset))
 check(calmo<.005 and maior>.04,"susto treme a tela de verdade (%.3f → %.3f m)"%[calmo,maior])
 check(float(mat.get_shader_parameter("turvo"))>.5,"susto turva a visão")
 tick(3.0); m.susto_lento=0.0
 for i in 120:
  game.pressure.value=1.0; tick(1.0/60.0)
 check(m.tensao>.8 and float(mat.get_shader_parameter("turvo"))>.6,"tensão alta: visão turva contínua")
 game.pressure.value=0.0
 for i in 600: tick(1.0/60.0)
 check(float(mat.get_shader_parameter("turvo"))<.05,"acalmando, a visão volta ao normal")
 # Caminho claro.
 var c=game.caminho
 check(c.rotas["cozinha"].size()>5 and c.rotas["bolsa"].size()>5 and c.rotas["portao"].size()>20,"rotas de cada etapa calculadas no térreo")
 check(c.placas.size()>=5 and c.placas.any(func(p): return p.get_meta("texto")!="SAÍDA ↑"),"placas de SAÍDA acesas na fuga, com setas nas curvas (%d)"%c.placas.size())
 var firmes: Array=s.lampadas.filter(func(i): return i.get("rota",false))
 check(firmes.size()>=4 and firmes.all(func(i): return (i["luz"].visible or bool(i["luz"].get_meta("luz_assada_ativa",false))) and not s.lampadas_falhando.has(i) and i["luz"].light_energy>float(i["energia"])),"lâmpadas da rota firmes e mais fortes (%d)"%firmes.size())
 game.player.position=s.spawn; c._cache_ate=-1.0
 var prox: Vector3=c.proximo_ponto()
 check(prox.distance_to(s.spawn)>1.0 and prox.distance_to(s.spawn)<8.0,"marcador aponta o próximo trecho da rota")
 check(m.PERDIDO_LIMITE<=60.0,"pensamentos depois de 1 min sem avançar")
 print("CAPITULO1_CORRECOES: %d passed, %d failed"%[passed,failed])
 game.queue_free()
 for i in 3: await process_frame
 await create_timer(.1).timeout
 quit(1 if failed else 0)
