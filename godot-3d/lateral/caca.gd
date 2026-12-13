extends "res://lateral/patio.gd"
## Caça-bug: aperta botões ao acaso por vários minutos de jogo e acusa qualquer situação impossível.
## Uso: Godot --headless --fixed-fps 60 --path godot-3d res://lateral/caca.tscn -- [semente] [quadros]
var x_antes:={}; var rng:=RandomNumberGenerator.new(); var quadros:=0; var total:=18000
var achados:={}; var desde_m:=0.0; var desde_c:=0.0; var ant_m:=-1; var ant_c:=-1; var dir_bot:=0.0

func _ready() -> void:
 var args:=OS.get_cmdline_user_args()
 rng.seed=int(args[0]) if args.size()>0 else 1
 seed(rng.seed)
 if args.size()>1: total=int(args[1])
 super._ready()
 pasta="caca"                          # faz o laço chamar _roteiro

func _acusa(chave: String,detalhe: String) -> void:
 if not achados.has(chave): achados[chave]=[0,"quadro %d: %s"%[quadros,detalhe]]
 achados[chave][0]+=1

func _roteiro() -> float:
 quadros+=1
 if quadros>1: _confere_tudo()
 if quadros%12==0:
  match rng.randi()%14:
   0,1,2,3: socar("rapido")
   4,5: socar("forte")
   6: defender(true)
   7: defender(false)
   8: agarrar()
   9: dir_bot=-1.0
   10: dir_bot=1.0
   11: dir_bot=0.0
   12: vel_x=4.0*signf(cultista.position.x-miguel.position.x); socar("rapido" if rng.randf()<.5 else "forte")
   13: vel_x=4.0*signf(cultista.position.x-miguel.position.x); agarrar()
 if quadros>=total:
  print("CACA semente=%d quadros=%d tipos_de_falha=%d"%[rng.seed,quadros,achados.size()])
  for k in achados: print("  ACHADO ",k," x",achados[k][0]," | ",achados[k][1])
  var cont:={}
  for ev in eventos: cont[ev]=cont.get(ev,0)+1
  print("  eventos: ",cont,"  golpes que acertaram: ",acertos.size())
  get_tree().quit()
 return dir_bot

func _confere_tudo() -> void:
 var dt:=1.0/60.0
 var e: String=Estado.keys()[estado]; var c: String=Inimigo.keys()[dele]
 var ctx:="miguel=%s cultista=%s golpe=%s vida=%.0f/%.0f"%[e,c,golpe.get("nome","-"),miguel.health,cultista.health]
 desde_m=desde_m+dt if estado==ant_m else 0.0; ant_m=estado
 desde_c=desde_c+dt if dele==ant_c else 0.0; ant_c=dele
 if (estado in [Estado.AGARRAO,Estado.GOLA,Estado.CENA])!=(dele==Inimigo.AGARRADO): _acusa("agarrao_dessincronizado",ctx)
 if estado==Estado.GOLPE and golpe.is_empty(): _acusa("golpe_vazio",ctx)
 if estado==Estado.AGARRAO and par.is_empty(): _acusa("par_vazio",ctx)
 if dele==Inimigo.ATACANDO and ataque<0.0: _acusa("ataque_sem_tempo",ctx)
 if dele==Inimigo.CAIDO and caido<=0.0: _acusa("caido_sem_tempo",ctx)
 if dele==Inimigo.ATORDOADO and tonto<=0.0: _acusa("atordoado_sem_tempo",ctx)
 for q in [miguel,cultista]:
  if q.position.x>=x_min-.15 and q.position.x<=x_max+.15: x_antes[q]=q.position.x
  if q.position.x<x_min-.15 or q.position.x>x_max+.15: _acusa("saiu_da_arena_"+("miguel" if q==miguel else "cultista"),ctx+" x=%.2f antes=%.2f limites %.2f..%.2f dir=%.0f"%[q.position.x,float(x_antes.get(q,0.0)),x_min,x_max,dir_bot])
 if miguel.health<=0.0 and estado!=Estado.MORTO: _acusa("miguel_sem_vida_de_pe",ctx)
 if dele in [Inimigo.LIVRE,Inimigo.ATACANDO] and cultista.down: _acusa("cultista_de_pe_marcado_como_caido",ctx)
 if estado==Estado.LIVRE and dele==Inimigo.LIVRE and desde_m>1.0 and desde_c>1.0:
  var d:=absf(miguel.position.x-cultista.position.x)
  if d<.35: _acusa("corpos_um_dentro_do_outro",ctx+" distancia=%.2f"%d)
  var h: float=cultista.bone_point("Hips").y-cultista.position.y
  if h<.6: _acusa("cultista_livre_mas_no_chao",ctx+" quadril=%.2f"%h)
 if (estado==Estado.GOLPE and t_golpe>6.0) or (estado in [Estado.CHEGANDO,Estado.ESQUIVA,Estado.ATORDOADO,Estado.TROPECO,Estado.MORTO] and desde_m>12.0): _acusa("miguel_travado",ctx)
 if dele!=Inimigo.LIVRE and dele!=Inimigo.AGARRADO and desde_c>15.0: _acusa("cultista_travado",ctx)
