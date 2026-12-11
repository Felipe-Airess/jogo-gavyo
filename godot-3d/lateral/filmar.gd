extends "res://lateral/teste_luta.gd"
## Filma cada golpe em tira de quadros (luz de dia, resolução cheia, só para análise) e mede
## quando e onde o punho chega. Uso: Godot --path godot-3d res://lateral/filmar.tscn -- teste <pasta>
const PASSO:=5                    # um quadro a cada 5 (12 por segundo)
const COLS:=6
var _larg:=320; var _n:=0; var _i:=0; var _tiles: Array[Image]=[]; var _eventos_antes:=0
var _pico:=-9.0; var _pico_t:=0.0; var _toque_t:=-1.0
## nome, quadros filmados, distância inicial (m)
var _so: Array=[]
const CENAS:=[["jab",70,1.0],["direto",80,1.0],["figado",80,1.0],["gancho",80,1.0],["soco_alto",80,1.0],["soco_corpo",80,1.0],
 ["giratorio",90,1.1],["chute_alto",90,1.8],["rasteira",120,1.1],["combo",330,1.1],["dele",108,1.0],["bloqueio",108,1.0],["esquiva",108,1.0],
 ["derrubada",420,1.25],["andar",60,2.6],["animal",270,2.6],["voadora",110,2.4]]

func _ready() -> void:
 super._ready()
 var args:=Array(OS.get_cmdline_user_args())
 if "so" in args: _so=args.slice(args.find("so")+1)
 game.school.ceu_dia(true)
 var env: Environment=game.school.find_children("*","WorldEnvironment",true,false)[0].environment
 env.ambient_light_energy=1.3; env.ambient_light_color=Color(.9,.9,.92); env.fog_density=.004
 game.film_enabled=false; game._resize_low()
 for b in barras: b.get_parent().visible=false

func _roteiro() -> float:
 parado=true
 if _i>=CENAS.size():
  _n+=1
  if _n>40: get_tree().quit()     # tempo para a última folha ser salva
  return 0.0
 var nome: String=CENAS[_i][0]; var total: int=CENAS[_i][1]
 if not _so.is_empty() and nome not in _so: _i+=1; return 0.0
 var dir:=0.0
 _n+=1
 if _n==1:
  _preparar(); cultista.position.x=miguel.position.x+float(CENAS[_i][2]); _tiles=[]; _pico=-9.0; _toque_t=-1.0; combo=0
 if _n<20: return 0.0
 var f:=_n-20
 match nome:
  "animal":
   if f==0: vel_x=4.0; socar("rapido")
   if f==75 or f==85: socar("rapido")
  "dele": if f==0: atacar()
  "bloqueio":
   if f==0: defender(true); atacar()
  "esquiva":
   if f==0: atacar()
   if f==58: defender(true)
   if f==76: defender(false)
  "derrubada":
   if f==0: agarrar(); _larg=560; _closeup=true
   if f==230 or f==280 or f==330: socar("rapido")
   if f==420: agarrar()
  "andar": dir=1.0 if f<40 else 0.0
  "combo": if f==0 or f==40 or f==85 or f==135: socar("rapido")
  _: if SOCOS.has(nome) and f==0: socar(nome)
 var quem: CharacterBody3D=cultista if nome in ["dele","bloqueio","esquiva"] else miguel
 var outro: CharacterBody3D=miguel if quem==cultista else cultista
 var para:=signf(outro.position.x-quem.position.x)
 for mao in ["LeftHand","RightHand"]:
  var alcance: float=(quem.bone_point(mao).x-quem.position.x)*para
  if alcance>_pico: _pico=alcance; _pico_t=f/60.0
 if eventos.size()+acertos.size()>_eventos_antes:
  if _toque_t<0.0 and f>1 and (not acertos.is_empty() or "levou" in eventos or "bloqueio" in eventos or "esquiva" in eventos or "bateu" in eventos): _toque_t=f/60.0
 _eventos_antes=eventos.size()+acertos.size()
 if f%(9 if nome=="derrubada" else (PASSO*2 if total>150 else PASSO))==0: _quadro()
 if f>=total:
  var clipes:={"jab":SOCOS.jab.clipe,"direto":SOCOS.direto.clipe,"gancho":SOCOS.gancho.clipe,"dele":DELE.dele_a.clipe}
  var dur:=""
  if clipes.has(nome): dur=" clipe=%.2fs"%LUTA.get_animation(corte(clipes[nome])).length
  print("MEDIDA %s: contato=%.2fs pico_do_punho=%.2fs alcance=%.2fm dist=%.2fm eventos=%s%s"%[nome,_toque_t,_pico_t,_pico,absf(cultista.position.x-miguel.position.x),str(eventos+acertos),dur])
  _folha(nome); _i+=1; _n=0
 return dir

var _closeup:=false
func _camera() -> void:
 super._camera()
 if _closeup: game.low_camera.fov=20.0

func _quadro() -> void:
 var lista:=_tiles; var slot:=lista.size(); lista.append(null)
 await RenderingServer.frame_post_draw
 var im:=get_viewport().get_texture().get_image(); var w:=im.get_width(); var h:=im.get_height()
 var corte:=im.get_region(Rect2i(w/4,h/5,w/2,h*3/5)); corte.resize(_larg,int(float(_larg)*corte.get_height()/corte.get_width()))
 lista[slot]=corte

func _folha(nome: String) -> void:
 var tiles:=_tiles
 await RenderingServer.frame_post_draw
 await get_tree().process_frame
 var t: Image=tiles[0]; var tw:=t.get_width(); var th:=t.get_height()
 var folha:=Image.create(tw*COLS,th*ceili(tiles.size()/float(COLS)),false,t.get_format())
 for k in tiles.size():
  if tiles[k]!=null: folha.blit_rect(tiles[k],Rect2i(0,0,tw,th),Vector2i((k%COLS)*tw,(k/COLS)*th))
 folha.save_png(pasta+"/folha-"+nome+".png")
