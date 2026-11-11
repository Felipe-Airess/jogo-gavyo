extends RefCounted
## Medo e atmosfera (decisões de Felipe, 05–06/11/2026):
##  - coração audível, acelerando com a pressão/vigilância (soma-se à
##    respiração, ao tremor de câmera e à tensão que já existiam);
##  - lentidão breve depois de um susto;
##  - jumpscare raro: ao abrir a caixa de materiais na salinha, uma ave escura
##    sai voando na cara do jogador (só susto, uma vez);
##  - parado/escondido por muito tempo: um cultista vem rondar;
##  - pensamentos do Miguel quando o jogador fica muito tempo sem avançar
##    (textos de Felipe; [PROVISÓRIO] até lá).
## 09/11/2026 (pedido de Felipe: "a tela tremer quando o Miguel tá muito tenso,
## a visão ficar meio turva"; "não tá dando susto"):
##  - tensão suavizada (0–1) dirige tremor contínuo da câmera, borrão,
##    aberração de cor e vinheta que pulsa no ritmo do coração (retro.gdshader);
##  - susto(): silêncio antes (opcional), estalo alto, flash, soco de FOV,
##    tremor forte e o ambiente abafado logo depois.
## Não escreve pose de osso.

const PARADO_LIMITE:=45.0
const PERDIDO_LIMITE:=60.0     # Felipe (09/11): pensamentos mais cedo (antes 150 s)
const PERDIDO_INTERVALO:=75.0
const LENTO:=.55
const TURVO_INICIO:=.45     # tensão a partir da qual a visão começa a turvar

var game: Node3D
var coracao: AudioStreamPlayer
var susto_lento:=0.0
var parado:=0.0
var sem_avancar:=0.0
var ultimo_pensamento:=-1000.0
var objetivo_atual:=""
var caixa: Node3D
var tampa: Node3D
var caixa_aberta:=false
var ave: Node3D
var ave_clock:=-1.0
const MEDO_LIGA:=.5
const MEDO_DESLIGA:=.3
var tensao:=0.0             # suavizada; lida pela câmera e pelo shader
var batida:=0.0             # fase do coração (0–1) para a vinheta pulsar
var flash:=0.0
var abafar:=0.0             # segundos com o ambiente abafado
var silencio:=0.0           # segundos de silêncio crescente (antes de um susto)
var estalo: AudioStreamPlayer
var fov_soco:=0.0

func setup(owner_game: Node3D) -> void:
 game=owner_game
 coracao=AudioStreamPlayer.new(); coracao.bus="CapituloVoz"
 var wav: AudioStreamWAV=load("res://capitulo1/assets/sons/gerados/coracao.wav").duplicate()
 wav.loop_mode=AudioStreamWAV.LOOP_FORWARD; wav.loop_end=int(wav.get_length()*wav.mix_rate)
 coracao.stream=wav; coracao.volume_db=-60
 game.add_child(coracao)
 estalo=AudioStreamPlayer.new(); estalo.bus="CapituloVoz"; estalo.volume_db=2
 estalo.stream=load("res://capitulo1/assets/sons/gerados/susto.wav")
 game.add_child(estalo)
 _montar_caixa()

func _montar_caixa() -> void:
 var s=game.school
 if not s.rooms.has("Materiais de esportes"): return
 var r: Rect2=s.rooms["Materiais de esportes"]["rect"]
 # Parede do fundo, uma célula ao sul do canto: o canto é do armário-esconderijo
 # (marca & na grade). Na mesma célula a caixa tampava a boca do armário e
 # impedia Miguel de entrar (achado de 11/11/2026).
 var at: Vector3=s.cel(r.end.x-1,r.position.y+1)
 caixa=s.box(Vector3(.8,.5,.55),at+Vector3.UP*.25,"wood",true)
 tampa=Node3D.new(); tampa.position=at+Vector3(0,.5,-.27); s.add_child(tampa)
 var t=s.box(Vector3(.82,.05,.57),Vector3.ZERO,"wood",false); t.reparent(tampa,false); t.position=Vector3(0,.02,.27)

func perto_da_caixa() -> bool:
 if caixa==null or caixa_aberta or not game._near_looking(caixa.position+Vector3.UP*.3,1.5): return false
 # Armário ao lado: o Espaço vai para o que estiver mais no centro da mira.
 var mira: float=_mira(caixa.position+Vector3.UP*.3)
 for h in game.school.hides:
  if game._near_looking(h["entry"]+Vector3.UP*.9,1.5) and _mira(h["inside"]+Vector3.UP*.9)>mira: return false
 return true

func _mira(at: Vector3) -> float:
 var delta: Vector3=at-(game.player.position+Vector3.UP*.9)
 return game.view.direction().dot(delta.normalized())

func texto() -> String:
 return "[Espaço] Abrir caixa de materiais" if perto_da_caixa() else ""

func abrir_caixa() -> bool:
 if not perto_da_caixa(): return false
 caixa_aberta=true
 # Silêncio: a tampa range devagar, o ambiente some… e a ave sai.
 silenciar(.7)
 game.sound.emit_at("armario_abrir",caixa.position+Vector3.UP*.5,-6)
 var tw=tampa.create_tween(); tw.tween_property(tampa,"rotation:x",-.35,.6)
 tw.tween_callback(_soltar_ave)
 tw.tween_property(tampa,"rotation:x",-1.6,.12)
 return true

## A ave escura sai voando na direção da câmera, batendo as asas.
func _soltar_ave() -> void:
 ave=Node3D.new(); game.add_child(ave)
 ave.global_position=caixa.position+Vector3.UP*.5
 var preto=StandardMaterial3D.new(); preto.albedo_color=Color(.03,.03,.035)
 for parte in [[Vector3(.18,.14,.32),Vector3.ZERO],[Vector3(.12,.1,.12),Vector3(0,.07,.2)]]:
  var m=MeshInstance3D.new(); var b=BoxMesh.new(); b.size=parte[0]; m.mesh=b; m.material_override=preto; m.position=parte[1]; ave.add_child(m)
 for lado in [-1.0,1.0]:
  var asa=MeshInstance3D.new(); var b=BoxMesh.new(); b.size=Vector3(.42,.02,.2); asa.mesh=b; asa.material_override=preto
  asa.position=Vector3(lado*.28,0,0); asa.name="asa_"+("e" if lado<0 else "d"); ave.add_child(asa)
 ave_clock=0.0
 game.sound.emit_at("grito",ave.global_position,0)
 susto(.9)

## Susto forte: estalo, flash, soco de FOV, tremor e ambiente abafado depois.
func susto(forca:=1.0) -> void:
 silencio=0.0
 # Miguel recua e protege o rosto (U_Susto), só explorando e se estiver livre.
 var p=game.player
 if game.phase=="investigate" and p.state=="idle" and not p.hidden and not p.dead and forca>=.5:
  p.state="susto"; p.clock=0.0
  p.start_action("novo/U_Susto",1.0)
 estalo.volume_db=lerpf(-6.0,3.0,forca); estalo.pitch_scale=randf_range(.94,1.06); estalo.play()
 flash=maxf(flash,.42*forca)
 fov_soco=maxf(fov_soco,9.0*forca)
 game.view.trauma=maxf(game.view.trauma,minf(1.0,.75+.25*forca))
 abafar=maxf(abafar,1.8)
 assustar(1.2+.4*forca)

## Antes de um susto roteirizado: o ambiente vai sumindo por alguns segundos.
func silenciar(segundos: float) -> void:
 silencio=maxf(silencio,segundos)

## Qualquer susto chama isto: Miguel fica lento por um instante.
func assustar(segundos:=1.2) -> void:
 susto_lento=maxf(susto_lento,segundos)

func multiplicador_velocidade() -> float:
 return LENTO if susto_lento>0 else 1.0

func tick(dt: float) -> void:
 susto_lento=maxf(0,susto_lento-dt)
 _coracao(dt)
 _visao(dt)
 _ambiente(dt)
 _ave(dt)
 if game.phase!="investigate" or game.paused or game.player.dead or game.walk_mode: return
 _parado(dt)
 _perdido(dt)

func alvo_tensao() -> float:
 var t: float=0.0
 if game.started and not game.paused and not game.player.dead:
  t=maxf(game.pressure.value,game.vigilance_level())
  if game.phase=="chase": t=maxf(t,.85)
  if susto_lento>0: t=maxf(t,.9)
 return t

func _coracao(dt: float) -> void:
 var alvo: float=alvo_tensao()
 # Sobe rápido, desce devagar (o corpo demora a se acalmar).
 tensao=move_toward(tensao,alvo,dt*(3.0 if alvo>tensao else .25))
 # Corpo com medo (U_Armario parado, U_AndarMedo andando), com folga para não piscar.
 var p=game.player
 if game.phase!="investigate" or p.dead: p.com_medo=false
 elif tensao>MEDO_LIGA: p.com_medo=true
 elif tensao<MEDO_DESLIGA: p.com_medo=false
 batida=fmod(batida+dt*lerpf(1.0,2.1,tensao),1.0)
 if tensao>.08:
  if not coracao.playing: coracao.play()
  coracao.volume_db=lerpf(-30.0,-6.0,tensao)
  coracao.pitch_scale=lerpf(1.0,2.1,tensao)   # 60 → ~126 bpm
 elif coracao.playing:
  coracao.volume_db=move_toward(coracao.volume_db,-60,dt*30)
  if coracao.volume_db<=-55: coracao.stop()

## Visão turva: borrão, aberração, vinheta pulsando e flash (retro.gdshader).
func _visao(dt: float) -> void:
 flash=move_toward(flash,0.0,dt*2.2)
 fov_soco=move_toward(fov_soco,0.0,dt*18.0)
 var turvo: float=clampf((tensao-TURVO_INICIO)/(1.0-TURVO_INICIO),0,1)
 if susto_lento>0: turvo=maxf(turvo,.7)
 # Opção "reduzir efeitos" (acessibilidade/enjoo): visão turva e flash leves.
 var reduzir: bool=game.get("opcoes")!=null and bool(game.opcoes.get("reduzir",false))
 if reduzir: turvo*=.25
 if game.paused or not game.started: turvo=0.0
 # Batida: pico curto no "tum" e outro menor no "tum" seguinte.
 var p: float=exp(-pow(batida*9.0,2))+.6*exp(-pow((batida-.22)*9.0,2))
 if game.filter_rect!=null and game.filter_rect.material!=null:
  var m: ShaderMaterial=game.filter_rect.material
  m.set_shader_parameter("turvo",turvo)
  m.set_shader_parameter("pulso",p)
  m.set_shader_parameter("flash",flash)

## Ambiente: some antes do susto (silêncio) e fica abafado logo depois.
func _ambiente(dt: float) -> void:
 abafar=maxf(0,abafar-dt)
 var antes: float=silencio
 silencio=maxf(0,silencio-dt)
 # O silêncio antes só tira o ambiente (o rangido da tampa continua);
 # o abafado depois começa 0,35 s após o estalo, para não engolir o grito.
 var amb: float=-30.0 if antes>0 else 0.0
 var ef: float=0.0
 if abafar>0 and abafar<1.45:
  var a: float=-18.0*clampf(abafar/1.0,0,1)
  amb=minf(amb,a); ef=a*.5
 for bus in ["CapituloAmbiente","CapituloEfeitos"]:
  var i: int=AudioServer.get_bus_index(bus)
  if i<0: continue
  if not has_meta("base_"+bus): set_meta("base_"+bus,AudioServer.get_bus_volume_db(i))
  var base: float=get_meta("base_"+bus)
  var alvo: float=base+(amb if bus=="CapituloAmbiente" else ef)
  AudioServer.set_bus_volume_db(i,move_toward(AudioServer.get_bus_volume_db(i),alvo,dt*(90.0 if alvo<AudioServer.get_bus_volume_db(i) else 25.0)))

func _ave(dt: float) -> void:
 if ave_clock<0 or not is_instance_valid(ave): return
 ave_clock+=dt
 var cam: Vector3=game.view.camera.global_position
 var alvo: Vector3=cam+(cam-ave.global_position).normalized()*-.2+Vector3.UP*.4
 ave.global_position=ave.global_position.lerp(alvo,minf(1.0,dt*4.0))
 ave.look_at(alvo+Vector3.UP*.01)
 for asa in ave.get_children():
  if asa.name.begins_with("asa_"): asa.rotation.z=sin(ave_clock*38.0)*.9*(1 if asa.name=="asa_d" else -1)
 if ave_clock>.9: ave.queue_free(); ave_clock=-1.0

## Parado ou escondido por muito tempo: o cultista livre mais próximo vem rondar.
func _parado(dt: float) -> void:
 var p=game.player
 var v: float=Vector2(p.velocity.x,p.velocity.z).length()
 parado=parado+dt if v<.15 else 0.0
 if parado<PARADO_LIMITE: return
 parado=0.0
 var melhor=null; var d:=INF
 for e in game.enemies:
  if e.dead or e.down or e.aware or e.has_meta("leitor"): continue
  var dist: float=e.position.distance_to(p.position)
  if dist<d: d=dist; melhor=e
 if melhor==null: return
 var ang:=randf()*TAU
 melhor.last_seen=p.position+Vector3(cos(ang),0,sin(ang))*2.5
 melhor.memory=maxf(melhor.memory,25.0); melhor.suspicion=maxf(melhor.suspicion,.45)
 game.sound.emit_at("cimento",melhor.position,-6)

## Objetivo atual, na ordem do capítulo.
func objetivo() -> String:
 if game.fluxo!=null: return game.fluxo.etapa()
 if game.cozinha!=null and game.cozinha.estado!="feito": return "cozinha"
 if not game.bag_found: return "bolsa"
 if not game.video_recorded: return "ritual"
 return "portao"

func _perdido(dt: float) -> void:
 var agora: String=objetivo()
 if agora!=objetivo_atual: objetivo_atual=agora; sem_avancar=0.0; return
 sem_avancar+=dt
 if sem_avancar>=PERDIDO_LIMITE and game.elapsed-ultimo_pensamento>=PERDIDO_INTERVALO:
  ultimo_pensamento=game.elapsed
  game.hud.say(game.objectives.text("pensamento_"+agora),6)
