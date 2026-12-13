extends Node
## Efeitos que dão peso ao golpe: tranco de câmera, som em camadas e câmera lenta no nocaute.
## Não mexe em nada da luta: só no que se vê e se ouve.
const LENTO:=.28                  # velocidade do jogo no nocaute
const LENTO_S:=1.1                # segundos de relógio em câmera lenta
var coice:=Vector3.ZERO           # quanto a câmera está fora do lugar agora (rad: cima, lado, torção)
var ligado_lento:=true
var _baque: AudioStreamPlayer; var _estalo: AudioStreamPlayer; var _vez:=0
var _tum: AudioStreamPlayer; var _carne: AudioStreamPlayer

func _ready() -> void:
 _baque=_tocador(_gerar(95.0,38.0,.24,.06),-2.0)     # pancada grave: o peso
 _estalo=_tocador(_gerar(900.0,300.0,.055,.85),-9.0) # estalo curto: o osso
 _tum=_tocador(_gerar(62.0,34.0,.16,.0),2.0)         # batida do coração
 _carne=_tocador(_molhado(.20),-6.0)                 # o estalo molhado: carne e sangue

func _exit_tree() -> void: Engine.time_scale=1.0

## forca 0..1; lado -1 ou +1 (de onde o golpe veio: a câmera vai junto); cima: golpe na cabeça levanta a vista.
func bater(forca: float,lado: float,na_cabeca: bool,peso:=1.0) -> void:
 coice=Vector3((.042 if na_cabeca else -.018)*forca,.065*lado*forca,.032*lado*forca)*peso
 _vez+=1
 var pesado:=peso>2.0
 _baque.pitch_scale=(.62 if pesado else lerpf(1.15,.82,forca))+(_vez%3)*.04; _baque.volume_db=4.0 if pesado else lerpf(-9.0,0.0,forca); _baque.play()
 if forca>=.55 or pesado: _carne.pitch_scale=(.75 if pesado else 1.05)+(_vez%5)*.06; _carne.volume_db=-1.0 if pesado else lerpf(-14.0,-5.0,forca); _carne.play()
 if na_cabeca or pesado: _estalo.pitch_scale=(.65 if pesado else .9)+(_vez%4)*.08; _estalo.volume_db=-3.0 if pesado else -9.0; _estalo.play()

## Para o jogo por um instante no impacto: é o que faz o golpe parecer pesado.
## Golpe pesado para bem pouco (quase não se percebe, só se sente); no nível máximo, um pouco mais.
const PARADA_S:=.075; const PARADA_CURTA_S:=.045
func congelar(segundos:=PARADA_S) -> void:
 if not ligado_lento or Engine.time_scale<1.0: return
 Engine.time_scale=.04
 get_tree().create_timer(segundos,true,false,true).timeout.connect(func():
  if Engine.time_scale<.1: Engine.time_scale=1.0)

## Tum-tum: duas batidas, a segunda mais fraca.
func coracao() -> void:
 _tum.pitch_scale=1.0; _tum.volume_db=3.0; _tum.play()
 get_tree().create_timer(.17,true,false,true).timeout.connect(func(): _tum.pitch_scale=.85; _tum.volume_db=-3.0; _tum.play())

func passar(dt: float) -> void: coice*=exp(-13.0*dt)

## Chamar depois do look_at da câmera.
func aplicar(c: Camera3D) -> void:
 c.rotate_object_local(Vector3.RIGHT,coice.x); c.rotate_object_local(Vector3.UP,coice.y); c.rotate_object_local(Vector3.BACK,coice.z)

var _vez_lento:=0
func camera_lenta(velocidade:=LENTO,segundos:=LENTO_S) -> void:
 if not ligado_lento: return
 Engine.time_scale=velocidade; _vez_lento+=1
 var esta:=_vez_lento
 # o relógio deste timer ignora a câmera lenta, senão ela demoraria 4x para acabar.
 # Só o pedido mais novo encerra: senão o fim de um cortava o outro no meio.
 get_tree().create_timer(segundos,true,false,true).timeout.connect(func():
  if esta==_vez_lento: Engine.time_scale=1.0)

func _tocador(som: AudioStreamWAV,db: float) -> AudioStreamPlayer:
 var p:=AudioStreamPlayer.new(); p.stream=som; p.volume_db=db; p.max_polyphony=3; add_child(p); return p

## Chiado abafado em dois solavancos: soa como algo molhado batendo.
func _molhado(dur: float) -> AudioStreamWAV:
 var taxa:=22050; var n:=int(dur*taxa); var dados:=PackedByteArray(); dados.resize(n*2)
 var rng:=RandomNumberGenerator.new(); rng.seed=23
 var liso:=0.0
 for i in n:
  var k:=float(i)/n
  liso=lerpf(liso,rng.randf_range(-1.0,1.0),lerpf(.45,.12,k))
  var forma: float=exp(-14.0*k)+.55*exp(-pow((k-.32)*13.0,2.0))
  dados.encode_s16(i*2,int(clampf(liso*forma*2.2,-1.0,1.0)*30000.0))
 var s:=AudioStreamWAV.new(); s.format=AudioStreamWAV.FORMAT_16_BITS; s.mix_rate=taxa; s.data=dados
 return s

## Som feito na hora: um tom que cai de grave1 para grave2, misturado com chiado, morrendo rápido.
func _gerar(de: float,ate: float,dur: float,chiado: float) -> AudioStreamWAV:
 var taxa:=22050; var n:=int(dur*taxa); var dados:=PackedByteArray(); dados.resize(n*2)
 var rng:=RandomNumberGenerator.new(); rng.seed=7
 var fase:=0.0
 for i in n:
  var k:=float(i)/n
  fase+=TAU*lerpf(de,ate,k)/taxa
  var v: float=(sin(fase)*(1.0-chiado)+rng.randf_range(-1.0,1.0)*chiado)*exp(-5.0*k)*minf(1.0,i/40.0)
  dados.encode_s16(i*2,int(clampf(v,-1.0,1.0)*30000.0))
 var s:=AudioStreamWAV.new(); s.format=AudioStreamWAV.FORMAT_16_BITS; s.mix_rate=taxa; s.data=dados
 return s
