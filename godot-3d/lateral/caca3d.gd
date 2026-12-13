extends "res://lateral/patio3d.gd"
## Caça-bug do modo 3D: aperta tudo ao acaso e acusa teleporte e golpe que devia pegar e não pegou.
## Uso: Godot --headless --fixed-fps 60 --path godot-3d res://lateral/caca3d.tscn -- [semente] [quadros]
var rng:=RandomNumberGenerator.new(); var n:=0; var total:=12000
var ant_m:=Vector3.ZERO; var ant_e:=Vector3.ZERO; var voltas:=0
var teleportes:={}; var eixo:=Vector2.ZERO; var corre:=false
var espera_golpe:=-1; var antes_acertos:=0; var tentados:=0; var falhos:={}; var contexto:=""

func _ready() -> void:
 var args:=OS.get_cmdline_user_args()
 rng.seed=int(args[0]) if args.size()>0 else 1; seed(rng.seed)
 if args.size()>1: total=int(args[1])
 super._ready()
 pasta="caca"; efeitos.ligado_lento=false

func _roteiro() -> float: return _direcao()

func _acertos_agora() -> int: return acertos.size()+eventos.count("ele_bloqueou")

func _conferir() -> void:
 n+=1
 var m:=miguel.position; var e:=cultista.position
 var v:=eventos.count("voltou")
 if n>2 and v==voltas:
  for par_ in [["miguel",m,ant_m],["cultista",e,ant_e]]:
   var d: float=(par_[1] as Vector3).distance_to(par_[2])
   if d>.25:
    var chave:="%s estado=%s cultista=%s mira=%s mov=%s ultimo_evento=%s"%[par_[0],Estado.keys()[estado],Inimigo.keys()[dele],mira,mov.tipo,eventos.back() if not eventos.is_empty() else "-"]
    if not teleportes.has(chave):
     teleportes[chave]=[0,0.0]
     print("DETALHE quadro=",n," de=",par_[2]," para=",par_[1]," impulso=",impulso," tropeco=",tropeco," dash_t=",dash_t," corria=",corria," subindo=",subindo," frente_solta=",_frente_solta()," rumo=",rumo," giro=",giro," origem=",origem," levantando=",levantando," arrasto=",arrasto," caido=",caido," cx=",cultista.position," mx=",miguel.position," anim=",tocadores[cultista].current_animation)
    teleportes[chave][0]+=1; teleportes[chave][1]=maxf(teleportes[chave][1],d)
 voltas=v; ant_m=m; ant_e=e
 # golpe que devia pegar
 if espera_golpe>0:
  espera_golpe-=1
  if _acertos_agora()>antes_acertos: espera_golpe=-1
  elif estado in [Estado.ATORDOADO,Estado.MORTO,Estado.DEFESA,Estado.AGARRAO,Estado.GOLA,Estado.CARREGANDO,Estado.ESPECIAL,Estado.CENA] or dele in [Inimigo.CAIDO,Inimigo.RECUANDO,Inimigo.NOCAUTEADO,Inimigo.AGARRADO]: espera_golpe=-1; tentados-=1
  elif espera_golpe==0:
   if not falhos.has(contexto): falhos[contexto]=0
   falhos[contexto]+=1
 if n%14==0:
  match rng.randi()%32:
   0,1,2,3,4: _apertar("rapido")
   5,6: _apertar("forte")
   7: defender(true)
   8: defender(false)
   9: if rng.randf()<.4: agarrar()
   10: _mirar(not mira)
   11,12: eixo=Vector2(rng.randi_range(-1,1),rng.randi_range(-1,1))
   13: eixo=Vector2.ZERO
   14: dash([Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)][rng.randi()%4])
   15: corre=not corre
   16,17: pegar_gola()
   18: carregar(true)
   19: carregar(false)
   20: rolar()
   21: pular()
   22: agachar_ou_deslizar()
   23: if estado==Estado.ESPECIAL and mov.tipo=="agachado": mov.acabar()
   24: empurrar_ou_investir()
   25: pular()
   26,27: finalizar()
   28: arremessar()
   29: provocar()
   30: if rng.randf()<.15: trocar_inimigo(inimigo+1); voltas=-1
   31: cabeca=maxf(cabeca,CABECA_MAX*.7)
 _eixos_foto=eixo; _corre_foto=corre
 if n>=total:
  var tf:=0
  for k in falhos: tf+=falhos[k]
  print("CACA3D semente=%d golpes_conferidos=%d nao_pegaram=%d tipos_de_teleporte=%d"%[rng.seed,tentados,tf,teleportes.size()])
  for k in teleportes: print("  TELEPORTE x%d maior=%.2f m | %s"%[teleportes[k][0],teleportes[k][1],k])
  for k in falhos: print("  NAO_PEGOU x%d | %s"%[falhos[k],k])
  get_tree().quit()

## Só confere o golpe apertado quando ele claramente devia pegar: perto, de frente, os dois livres.
func _apertar(nome: String) -> void:
 var d:=cultista.position-miguel.position; d.y=0
 var devia: bool=espera_golpe<0 and estado==Estado.LIVRE and dele==Inimigo.LIVRE and d.length()<2.2 and (mira or d.normalized().dot(_frente_solta())>.7) and not corre
 if devia: antes_acertos=_acertos_agora(); espera_golpe=110; tentados+=1; contexto="%s mira=%s girado=%s dist=%.0f"%[nome,mira,absf(giro)>.5,d.length()]
 socar(nome)
