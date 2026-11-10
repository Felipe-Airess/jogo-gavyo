extends SceneTree
## Conquistas (Felipe, 09/11): progresso, zoeira, habilidade e segredos;
## notificação no topo e app no celular; salvas entre partidas.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,m: String) -> void:
 if ok: passed+=1; print("PASS ",m)
 else: failed+=1; print("FAIL ",m)
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.end_intro(); game.phase="investigate"
 var c=game.conquistas
 c.feitas.clear(); for k in c.contadores: c.contadores[k]=0
 c.nova_partida()
 var cats:={}
 for item in c.LISTA: cats[item[3]]=true
 check(cats.has("progresso") and cats.has("zoeira") and cats.has("habilidade") and cats.has("segredo"),"quatro categorias")
 game.bag_found=true; c._relogio=0; c.tick(.1)
 check(c.feita("bolsa"),"pegar a bolsa libera Recuperado")
 check(not game.celular._avisos.is_empty() or game.celular._aviso_tempo>0,"notificação no topo")
 game.celular._tick_aviso(.1)
 check(game.celular.aviso.visible and game.celular._aviso_texto.text=="Recuperado","aviso mostra o nome")
 for i in 9: c.contar("morte")
 check(not c.feita("morte10"),"9 mortes ainda não")
 c.contar("morte")
 check(c.feita("morte10"),"10 mortes: Teimoso")
 for i in 20: c.contar("mesa")
 check(c.feita("mesas20"),"20 obstáculos: Parkour de refeitório")
 game.sofa.sentar(); c._relogio=0; c.tick(.1); game.sofa.levantar()
 check(c.feita("sofa"),"sentar no sofá")
 c.nova_partida(); game.elapsed=300
 c.fugiu()
 check(c.feita("fuga") and c.feita("imortal") and c.feita("invisivel") and c.feita("rapido"),"fuga limpa: fuga, intocável, fantasma, rápido")
 c.feitas.erase("invisivel"); c.feitas.erase("imortal"); c.nova_partida()
 c.contar("grito"); c.contar("morte"); c.fugiu()
 check(not c.feita("invisivel") and not c.feita("imortal"),"gritaram e morreu: sem habilidade")
 game.celular.abrir("conquistas"); game.celular.desenho.queue_redraw()
 check(game.celular.app=="conquistas","app Conquistas abre")
 var segredo: bool=false
 for a in game.celular.APPS_JOGO: segredo=segredo or a[0]=="conquistas"
 check(segredo,"app na tela do jogo e do menu")
 # Salvamento: com a meta de teste, grava e uma instância nova lê.
 game.set_meta("conquistas_salvar",true); c._salvar()
 var outra=load("res://capitulo1/conquistas.gd").new(); outra.setup(game)
 check(outra.feita("bolsa") and outra.contadores["mortes"]==c.contadores["mortes"],"salvas entre partidas")
 # Limpa o arquivo de teste.
 var cfg:=ConfigFile.new(); cfg.load(c.CONFIG); if cfg.has_section("conquistas"): cfg.erase_section("conquistas")
 if cfg.has_section("contadores"): cfg.erase_section("contadores")
 cfg.save(c.CONFIG)
 print("CAPITULO1_CONQUISTAS: %d passed, %d failed"%[passed,failed])
 quit(1 if failed else 0)
