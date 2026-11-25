extends RefCounted
## Primeiro cultista, na cozinha (storyboard de Felipe,
## docs/referencias/storyboard-cozinha.png):
##  Q1 Miguel chega à porta (de costas) · Q2 por cima do ombro, o cultista corta
##  um animal na mesa · Q3 contra-plongée, ele para desconfiado · Q4 vem
##  verificar · Q5 Miguel colado na parede, encurralado: parte jogável.
## Jogo: ritmo/timing. O cultista vira o rosto de um lado para o outro; quando
## olha para longe abre uma janela curta e o jogador aperta para passar à
## próxima parede. Fora da janela, a vigilância sobe. Vigilância cheia na
## cozinha = morte direta (decisão de Felipe) e volta ao checkpoint da porta.
## Legibilidade (pedido de Felipe, 09/11/2026: "não dá pra ver se ele está
## olhando"): luz quente pendurada sobre a mesa; de costas ele CANTAROLA e para
## de cantar logo antes de virar (o aviso); o corpo gira rápido; o HUD mostra
## OLHANDO / DE COSTAS / AGORA.
## Só posiciona atores e toca clipes existentes; nunca escreve pose de osso.

## Suspense (Felipe, 09/11): ouvir antes de ver → revelação lenta → closes
## (faca, sangue, rosto) → silêncio → ele vira devagar → vem verificar.
const Q0:=3.0      # só som: Miguel na porta escutando o corte e o cantarolar
const Q1:=5.5      # revelação lenta por cima do ombro
const Q2:=7.5      # closes rápidos: faca/sangue, rosto
const Q3:=9.0      # silêncio; ele para e vira a cabeça devagar
const Q4:=12.0     # vem verificar; Miguel se encosta na parede
const JANELA_INICIAL:=1.15
const JANELA_FINAL:=.75
const OLHAR_PERTO:=Vector2(1.5,2.3)  # tempo olhando para o lado de Miguel
const PASSO_TEMPO:=.85
const VIRAR:=.8        # aviso: para de cantar, silêncio, gira devagar
const DESVIRAR:=.3     # gira de volta para a mesa antes de abrir a janela
const GIRO:=12.0       # velocidade do giro do corpo (antes .5: ilegível)

const TABUA=preload("res://capitulo1/assets/modelos/cozinha_tabua.glb")
const CUTELO=preload("res://capitulo1/assets/modelos/cutelo.glb")
## Corte: gesto de trabalhar na mesa ("Interact"), não o machado por cima da
## cabeça. [PROVISÓRIO até o corte do Uthana]
const CLIPE_CORTE:="novo/Interact"
var game: Node3D
var estado:="espera"        # espera · cena · jogo · saida · feito
var clock:=0.0
var cultista: CharacterBody3D
var porta: Vector3
var mesa: Vector3
var coberturas: Array[Vector3]=[]
var indice:=0
var vigilancia:=0.0
var olhando_longe:=false
var ciclo:=0.0
var ciclo_fim:=2.0
var passo:=-1.0
var passo_de: Vector3
var bipe:=0.0
var corte:=0.0
var olhar:="perto"          # perto · desvirando · longe · virando
var cantarolar: AudioStreamPlayer3D
var louca: AudioStreamPlayer3D
var louca_ouvida:=false
var lampada: OmniLight3D
var luz_fria: OmniLight3D
var quase_feito:=false
var quase_clock:=0.0

func setup(owner_game: Node3D) -> void:
 game=owner_game
 var s=game.school
 var sala: Dictionary=s.rooms.get("Cozinha",{})
 if sala.is_empty(): estado="feito"; return
 for d in s.doors:
  if d.title=="Cozinha": porta=d.position
 var rect: Rect2=sala["rect"]
 mesa=s.cel(rect.get_center().x,rect.get_center().y)
 # Mesa do cultista: o bloco baixo da cozinha mais perto da etiqueta da sala
 # (a ilha central, desde a cozinha refeita de 12/11/2026).
 var rotulo: Vector3=sala.get("rotulo",mesa)
 var melhor:=INF
 for v in s.andares[0].celulas("%"):
  if not rect.has_point(Vector2(v)) or s.ambiente_de(s.cel(v.x,v.y))!="Cozinha": continue
  var d: float=s.cel(v.x,v.y).distance_to(rotulo)
  if d<melhor: melhor=d; mesa=s.cel(v.x,v.y)
 _montar_lampada()
 var balcao=s.get_node_or_null("UltimoTurno")
 if balcao!=null:
  louca=AudioStreamPlayer3D.new()
  louca.stream=preload("res://capitulo1/assets/sons/gerados/louca_no_balcao.wav")
  louca.bus="CapituloEfeitos"; louca.unit_size=4.0; louca.max_distance=12.0
  balcao.add_child(louca); louca.position=Vector3(.6,.08,.3)
 # Coberturas ao longo da parede da porta, do batente até o canto.
 var dentro: Vector3=Vector3(porta.x,0,porta.z+.95)
 # Para longe da mesa: Miguel se afasta do cultista, colado na parede da porta.
 var lado:=1.0 if porta.x>=mesa.x else -1.0
 var limite: float=(rect.end.x+s.ORIGEM.x-.6) if lado>0 else (rect.position.x+s.ORIGEM.x+.6)
 for i in 4:
  var x: float=dentro.x+lado*(1.1+i*1.7)
  x=minf(x,limite) if lado>0 else maxf(x,limite)
  coberturas.append(Vector3(x,0,dentro.z))
 cultista=game.PERSON.new(); cultista.cinematic_friend=true
 game.add_child(cultista); cultista.setup(game,mesa+Vector3(0,0,.75),true)
 cultista.collision_layer=0; cultista.collision_mask=0
 for area in cultista.hurt_areas: area.collision_layer=0; area.collision_mask=0
 cultista.face(mesa,1.0)
 # Cutelo preso ao osso da mão direita (só lê o osso).
 var mao:=BoneAttachment3D.new(); mao.bone_name="RightHand"; cultista.rig.add_child(mao)
 var cutelo: Node3D=CUTELO.instantiate(); mao.add_child(cutelo)
 cutelo.position=Vector3(0,.06,.02); cutelo.rotation=Vector3(0,0,PI*.5)
 cantarolar=AudioStreamPlayer3D.new(); cantarolar.bus="CapituloVoz"
 var wav: AudioStreamWAV=load("res://capitulo1/assets/sons/gerados/cantarolar.wav").duplicate()
 wav.loop_mode=AudioStreamWAV.LOOP_FORWARD; wav.loop_end=int(wav.get_length()*wav.mix_rate)
 cantarolar.stream=wav; cantarolar.unit_size=4.0; cantarolar.max_distance=14.0; cantarolar.volume_db=-4
 cantarolar.position=Vector3.UP*1.6; cultista.add_child(cantarolar)

## Lâmpada pendurada sobre a mesa: o cultista fica sempre bem iluminado.
func _montar_lampada() -> void:
 var s=game.school
 var no=Node3D.new(); no.position=mesa+Vector3.UP*2.15; s.add_child(no)
 var fio=MeshInstance3D.new(); var fm=CylinderMesh.new(); fm.top_radius=.008; fm.bottom_radius=.008; fm.height=.8
 fio.mesh=fm; fio.position=Vector3.UP*.45; no.add_child(fio)
 var cupula=MeshInstance3D.new(); var cm=CylinderMesh.new(); cm.top_radius=.06; cm.bottom_radius=.24; cm.height=.16
 var metal=StandardMaterial3D.new(); metal.albedo_color=Color(.16,.17,.16); cupula.material_override=metal
 cupula.mesh=cm; no.add_child(cupula)
 var bulbo=MeshInstance3D.new(); var bm=SphereMesh.new(); bm.radius=.06; bm.height=.12; bulbo.mesh=bm
 var luz=StandardMaterial3D.new(); luz.albedo_color=Color(1,.85,.6); luz.emission_enabled=true
 luz.emission=Color(1,.8,.5); luz.emission_energy_multiplier=4.0; bulbo.material_override=luz
 bulbo.position=Vector3.DOWN*.07; no.add_child(bulbo)
 lampada=OmniLight3D.new(); lampada.light_color=Color(1,.8,.55); lampada.light_energy=2.6
 lampada.omni_range=5.5; lampada.omni_attenuation=1.2; lampada.shadow_enabled=false
 lampada.position=Vector3.DOWN*.15; no.add_child(lampada)
 # Luz fria por cima, recortando a silhueta do cultista (Felipe: "quase não dá
 # pra ver o cultista").
 luz_fria=OmniLight3D.new(); luz_fria.light_color=Color(.6,.74,1.0); luz_fria.light_energy=1.5
 luz_fria.omni_range=4.5; luz_fria.shadow_enabled=false
 s.add_child(luz_fria); luz_fria.position=mesa+Vector3(.4,2.5,1.4)
 # Tábua com carne, osso e sangue (Blender, 10/11) no lugar das caixas vermelhas.
 var tabua: Node3D=TABUA.instantiate(); s.add_child(tabua)
 tabua.global_position=mesa+Vector3(0,s.KIT.BLOCO+.002,0); tabua.rotation.y=.25

func ouvir_do_refeitorio() -> void:
 if louca_ouvida or estado!="espera" or louca==null: return
 var pos: Vector3=game.player.position
 var delta: Vector3=pos-louca.global_position
 # Só do lado do salão. O som termina antes de disputar a cena da porta.
 if pos.y<1.0 and delta.z<-.8 and delta.length_squared()<49.0:
  louca_ouvida=true
  louca.play()

func entrou() -> bool:
 return estado=="espera" and game.player.position.distance_to(porta)<1.7 and game.player.position.y<1.0

func iniciar() -> void:
 estado="cena"; clock=0.0; indice=0; vigilancia=0.0; passo=-1.0; corte=0.0
 var p=game.player
 p.velocity=Vector3.ZERO; p.state="intro"
 p.position=Vector3(porta.x,0,porta.z-.6)
 p.face(mesa,1.0)
 cultista.position=mesa+Vector3(0,0,.75); cultista.face(mesa,1.0)
 olhar="perto"; quase_feito=false
 # Miguel começa um pouco antes da porta: ouve antes de ver.
 p.position=Vector3(porta.x,0,porta.z-1.6)
 # Ensina a regra na cena: cantarola cortando, para de cantar quando desconfia.
 cantarolar.play()

func tick(dt: float) -> void:
 clock+=dt
 var p=game.player
 if estado=="cena":
  if clock<Q0:
   # Devagar até o batente, escutando.
   p.velocity=Vector3(0,0,.35); p.position+=p.velocity*dt; p.play("andaFrente")
  elif clock<Q3:
   p.velocity=Vector3.ZERO; p.play("guarda")
  if clock<Q3:
   _cortar(dt)
  elif clock<Q4:
   # Silêncio: o corte e o cantarolar param; ele vira devagar e vem verificar.
   if clock-dt<Q3:
    cultista.play("guarda"); cantarolar.stop()
    if game.medo!=null: game.medo.silenciar(Q4-Q3)
   var alvo: Vector3=Vector3(porta.x,0,porta.z+2.0)
   if clock>Q3+1.6:
    var dir: Vector3=alvo-cultista.position; dir.y=0
    cultista.velocity=dir.normalized()*.9 if dir.length()>.2 else Vector3.ZERO
    cultista.position+=cultista.velocity*dt
    cultista.play("andaFrente" if cultista.velocity!=Vector3.ZERO else "guarda")
   cultista.face(p.position,dt*(.9 if clock<Q3+1.6 else 3.0))
   if clock>Q3+2.0 and p.position.distance_to(coberturas[0])>.05:
    p.position=coberturas[0]; p.crouched=true; p.velocity=Vector3.ZERO
    _encostar(p)
  else:
   estado="jogo"; clock=0.0; _novo_ciclo(false)
 elif estado=="jogo":
  ciclo+=dt
  if ciclo>=ciclo_fim: _proxima_fase()
  var de_costas: bool=olhar in ["longe","virando"]
  cultista.velocity=Vector3.ZERO
  if olhar=="quase": _quase(dt)
  elif de_costas and olhar=="longe": _cortar(dt)
  elif olhar=="virando":
   # Silêncio primeiro (de costas, parado), depois a cabeça vira devagar.
   cultista.play("guarda")
   if ciclo>VIRAR*.5: cultista.face(p.position,dt*GIRO*.35)
  else: cultista.play("guarda"); cultista.face(p.position if not de_costas else mesa,dt*GIRO)
  if passo>=0:
   passo+=dt
   var u=clampf(passo/PASSO_TEMPO,0,1)
   var destino: Vector3=coberturas[mini(indice,coberturas.size()-1)]
   p.position=passo_de.lerp(destino,u)
   p.velocity=(destino-passo_de)/PASSO_TEMPO
   # Agachado, olhando para onde vai (antes andava de lado, sem direção).
   p.crouched=true; p.face(destino,dt*12.0); p.play("andaFrente")
   # Passo começado na janela termina em paz durante o aviso (virando).
   # Mexer-se enquanto ele olha: ele vê (o móvel só esconde quem está parado).
   if olhar in ["perto","desvirando","quase"]: vigilancia+=dt*1.6
   if u>=1.0:
    passo=-1.0; p.velocity=Vector3.ZERO
    _encostar(p)
    if indice>=coberturas.size()-1:
     estado="saida"; clock=0.0
     # A chave está no canto da cozinha: a cena é obrigatória (decisão de Felipe).
     game.objectives.pegar_na_cena("chave")
  else:
   # Parado atrás do móvel: escondido. Olhar não acusa nada; de costas, acalma.
   p.velocity=Vector3.ZERO
   if olhar in ["longe","desvirando"]: vigilancia=maxf(0,vigilancia-dt*.12)
  _bipar(dt)
  if vigilancia>=1.0: _morrer()
 elif estado=="saida":
  # Ele desiste e volta à mesa; Miguel sai pela porta.
  var dir: Vector3=mesa+Vector3(0,0,.75)-cultista.position; dir.y=0
  if dir.length()>.2:
   cultista.velocity=dir.normalized()*1.0; cultista.position+=cultista.velocity*dt
   cultista.play("andaFrente"); cultista.face(mesa+Vector3(0,0,.75),dt)
  else:
   cultista.velocity=Vector3.ZERO; _cortar(dt)
  vigilancia=maxf(0,vigilancia-dt*.5)
  if clock>.6 and not cantarolar.playing: cantarolar.play()
  if clock>3.0:
   estado="visto"; clock=0.0; cantarolar.stop()
   p.crouched=false
   p.position=Vector3(porta.x,0,porta.z-1.1)
   _mostrar_perseguidor()
 elif estado=="visto":
  # Primeira aparição do perseguidor: só observa, ao longe, e some no corte.
  p.velocity=Vector3.ZERO; p.play("guarda")
  if is_instance_valid(observador):
   p.face(observador.position,dt*.5)
   observador.face(p.position,1.0); observador.play("guarda"); observador.animate(dt)
   if clock>=VISTO_SOME:
    observador.visible=false
    if is_instance_valid(contraluz): contraluz.visible=false
  if clock>=VISTO_FIM:
   estado="feito"; p.state="idle"
   game.cozinha_concluida()
 p.animate(dt)
 cultista.animate(dt)

const VISTO_SOME:=4.3
const VISTO_FIM:=6.0
var observador: CharacterBody3D
var contraluz: OmniLight3D

## Ponto ao longe, à vista da porta, onde o perseguidor fica parado.
func _ponto_observador() -> Vector3:
 var olho: Vector3=Vector3(porta.x,1.5,porta.z-1.1)
 for dist in [15.0,12.0,9.0,7.0]:
  for lado in [0.0,3.0,-3.0,6.0,-6.0]:
   var alvo: Vector3=Vector3(porta.x+lado,0,porta.z-1.1-dist)
   if game.visible_between(olho,alvo+Vector3.UP*1.8) and game.visible_between(olho,alvo+Vector3.UP*.3): return alvo
 return Vector3(porta.x,0,porta.z-8.0)

func _mostrar_perseguidor() -> void:
 if not is_instance_valid(observador):
  observador=game.PERSON.new(); observador.model_role="cultista_perseguidor"; observador.cinematic_friend=true
  game.add_child(observador); observador.setup(game,_ponto_observador(),true)
  observador.collision_layer=0; observador.collision_mask=0
  for area in observador.hurt_areas: area.collision_layer=0; area.collision_mask=0
  if observador.warning: observador.warning.visible=false
 observador.position=_ponto_observador(); observador.visible=true
 # Contraluz fria atrás dele: silhueta legível na neblina.
 if not is_instance_valid(contraluz):
  contraluz=OmniLight3D.new(); contraluz.light_color=Color(.6,.72,1.0); contraluz.light_energy=1.6
  contraluz.omni_range=4.5; contraluz.shadow_enabled=false; game.add_child(contraluz)
 var atras: Vector3=(observador.position-game.player.position); atras.y=0
 contraluz.global_position=observador.position+atras.normalized()*1.4+Vector3.UP*2.2
 contraluz.visible=true
 observador.face(game.player.position,1.0)
 game.sound.emit_at("roupa",observador.position,-12)
 if game.medo!=null: game.medo.assustar(.8)

func _cortar(dt: float) -> void:
 corte-=dt
 cultista.face(mesa,dt*6.0)
 if corte<=0:
  var clipe: Animation=cultista.anim.get_animation(CLIPE_CORTE)
  corte=clipe.length/1.6 if clipe else .9
  cultista.start_action(CLIPE_CORTE,1.6)
  game.sound.emit_at("impacto_madeira",mesa+Vector3.UP,-6)

## perto → desvirando → longe (janela, cantarolando) → virando (aviso) → perto.
## Uma vez, a partir da 3ª parede: "quase pega" no lugar de um "perto".
func _proxima_fase() -> void:
 match olhar:
  "quase": _fase("perto")
  "perto": _fase("desvirando")
  "desvirando": _fase("longe")
  "longe": _fase("virando")
  _: _fase("perto")

func _fase(nova: String) -> void:
 olhar=nova; ciclo=0.0
 olhando_longe=nova=="longe"
 var progresso=float(indice)/maxf(1,coberturas.size()-1)
 match nova:
  "perto":
   ciclo_fim=randf_range(OLHAR_PERTO.x,OLHAR_PERTO.y)
   if not quase_feito and indice>=2: olhar="quase"; olhando_longe=false; ciclo_fim=7.0; quase_clock=0.0; quase_feito=true
  "desvirando": ciclo_fim=DESVIRAR
  "longe":
   ciclo_fim=lerpf(JANELA_INICIAL,JANELA_FINAL,progresso)
   corte=0.0
   if is_instance_valid(cantarolar) and not cantarolar.playing: cantarolar.play(randf()*5.0)
  "virando":
   ciclo_fim=VIRAR
   if is_instance_valid(cantarolar): cantarolar.stop()
   if game.medo!=null: game.medo.silenciar(VIRAR)
   game.sound.emit_at("roupa",cultista.position+Vector3.UP*1.2,-4)
  "quase":
   ciclo_fim=7.0; quase_clock=0.0; quase_feito=true

## Ele anda até perto da parede de Miguel, para farejando e volta.
func _quase(dt: float) -> void:
 quase_clock+=dt
 var base: Vector3=mesa+Vector3(0,0,.75)
 var p=game.player
 var perto: Vector3=p.position+((base-p.position)*Vector3(1,0,1)).normalized()*1.6
 var alvo: Vector3=perto if quase_clock<4.6 else base
 var dir: Vector3=alvo-cultista.position; dir.y=0
 if quase_clock>=2.0 and quase_clock<4.6 and dir.length()<.25:
  # Parado, farejando.
  cultista.velocity=Vector3.ZERO; cultista.play("guarda"); cultista.face(p.position,dt*2.0)
  if int(quase_clock*2)!=int((quase_clock-dt)*2): game.sound.emit_at("roupa",cultista.position+Vector3.UP*1.6,-10)
  if game.view!=null: game.view.trauma=maxf(game.view.trauma,.12)
 elif dir.length()>.2:
  cultista.velocity=dir.normalized()*.8; cultista.position+=cultista.velocity*dt
  cultista.play("andaFrente"); cultista.face(alvo,dt*3.0)
 else:
  cultista.velocity=Vector3.ZERO; cultista.play("guarda")

## Encostado no móvel, de costas para ele e para o cultista (U_Encurralado).
func _encostar(p) -> void:
 var fora: Vector3=p.position-mesa; fora.y=0
 p.face(p.position+fora.normalized(),1.0)
 p.crouched=true
 p.start_action("novo/U_Encurralado")

## Móvel de cozinha entre Miguel e o cultista em cada cobertura (montado pela
## mobília, que o mescla ao cenário com colisão).
func moveis_cobertura() -> Array:
 var r: Array=[]
 var seq:=["armario_cozinha","geladeira","fogao","armario_cozinha"]
 for i in coberturas.size():
  var c: Vector3=coberturas[i]
  var para: Vector3=mesa-c; para.y=0
  r.append([seq[i%seq.size()],c+Vector3(0,0,signf(para.z))*.6,0.0 if para.z>0 else PI])
 return r

func _novo_ciclo(longe: bool) -> void:
 _fase("longe" if longe else "perto")

## Espaço/toque: só passa se ele estiver olhando para longe.
func apertar() -> void:
 if estado!="jogo" or passo>=0: return
 if olhando_longe:
  passo_de=game.player.position; indice+=1; passo=0.0
  game.sound.ui("seta")
 else:
  vigilancia=minf(1.0,vigilancia+.45)
  game.sound.ui("erro")
  # Ele ouviu: vira na hora para o lado de Miguel e o corpo enrijece.
  cultista.face(game.player.position,1.0)
  game.sound.emit_at("roupa",cultista.position+Vector3.UP*1.2,-2)
  if game.view!=null: game.view.trauma=maxf(game.view.trauma,.35)

func _bipar(dt: float) -> void:
 if vigilancia<.25: return
 bipe-=dt
 if bipe<=0:
  bipe=lerpf(.9,.16,vigilancia)
  game.sound.ui("seta")

func _morrer() -> void:
 estado="espera"; vigilancia=0.0
 if is_instance_valid(cantarolar): cantarolar.stop()
 game.morte_direta(cultista)

func janela_aberta() -> bool:
 return estado=="jogo" and olhando_longe and passo<0

## Enquadramento: [posição, alvo, fov].
func shot() -> Array:
 var p=game.player
 var head: Vector3=p.bone_point("Head")
 var ch: Vector3=cultista.bone_point("Head")
 if estado=="cena":
  # Ouvir: close lateral em Miguel no batente; o cultista não aparece.
  if clock<Q0: return [head+Vector3(.75,.05,.35),head+Vector3(0,-.05,0),45.0]
  # Revelação lenta por cima do ombro (desliza do batente para o vão).
  if clock<Q1:
   var u: float=smoothstep(Q0,Q1,clock)
   return [head+Vector3(lerpf(-.9,-.45,u),.12,lerpf(-.2,-.45,u)),(head+Vector3(0,0,2)).lerp(ch,u),lerpf(50.0,38.0,u)]
  # Closes rápidos: faca e sangue na mesa; depois o rosto.
  if clock<Q1+1.0: return [mesa+Vector3(.55,game.school.KIT.BLOCO+.55,.55),mesa+Vector3(0,game.school.KIT.BLOCO,0),40.0]
  if clock<Q2: return [ch+Vector3(.35,-.05,.85),ch,34.0]
  # Silêncio e virada da cabeça: plano baixo (contra-plongée).
  # Do lado da porta (o fundo é parede e armários: antes tapava o plano).
  if clock<Q3: return _vista(_longe_da_porta([mesa+Vector3(2.2,.3,-1.0),mesa+Vector3(-2.2,.3,-1.0),mesa+Vector3(1.4,.3,-1.3)]),ch,48.0)
  if clock<Q3+1.6: return _vista(_longe_da_porta([cultista.position+Vector3(1.6,.35,-1.1),cultista.position+Vector3(-1.6,.35,-1.1)]),ch,46.0)
  if clock<Q3+2.0: return _vista(_longe_da_porta([cultista.position+Vector3(2.0,1.6,-1.2),cultista.position+Vector3(-2.0,1.6,-1.2)]),ch,50.0)
 if estado=="visto" and is_instance_valid(observador):
  var oh: Vector3=observador.position+Vector3.UP*2.2
  if clock<2.0: return [head+(head-oh).normalized()*.9+Vector3(.35,.15,0),oh,50.0]
  if clock<VISTO_SOME: return [head+Vector3(0,.05,0),oh,16.0]
  return [head+(oh-head).normalized()*1.1+Vector3(.2,0,.2),head,40.0]
 # Q5 e jogo: câmera fixa no fundo da cozinha, olhando de volta para a porta
 # ao longo do corredor da sala; Miguel vem agachado na direção dela, atrás dos
 # móveis, e o cultista fica do outro lado. Os dois sempre no quadro.
 var rect: Rect2=game.school.rooms["Cozinha"]["rect"]
 var o: Vector3=game.school.ORIGEM
 var ultimo: Vector3=coberturas[-1]
 var lado: float=signf(ultimo.x-porta.x)
 var x: float=clampf(ultimo.x+lado*1.4,rect.position.x+o.x+.5,rect.end.x+o.x-.5)
 var z_meio: float=(p.position.z+cultista.position.z)*.5
 var cam: Vector3=Vector3(x,1.95,z_meio)
 var alvo: Vector3=Vector3((p.position.x+cultista.position.x)*.5-lado*.5,.7,z_meio)
 return [cam,alvo,64.0]

## A folha da porta aberta não tem colisão no raio, mas tapa a lente: as
## posições a menos de 1,6 m da porta vão para o fim da lista.
func _longe_da_porta(cands: Array) -> Array:
 var bons: Array=cands.filter(func(c): return Vector2(c.x-porta.x,c.z-porta.z).length()>1.6)
 return bons+cands.filter(func(c): return not c in bons)

## Primeira posição com vista livre até o alvo (nos dois sentidos).
func _vista(cands: Array,alvo: Vector3,fov: float) -> Array:
 for c in cands:
  if game.visible_between(c,alvo) and game.visible_between(alvo,c) and game.visible_between(c,game.player.position+Vector3.UP*.7): return [c,alvo,fov]
 return [cands[0],alvo,fov]

func save_state() -> Dictionary: return {"estado":estado if estado=="feito" else "espera"}
func load_state(data: Dictionary) -> void:
 estado=str(data.get("estado","espera")); clock=0.0; vigilancia=0.0; passo=-1.0
 if is_instance_valid(cultista):
  cultista.position=mesa+Vector3(0,0,.75); cultista.velocity=Vector3.ZERO; cultista.face(mesa,1.0)
