extends SceneTree
var game
func _initialize() -> void: call_deferred("run")
const PX:=8
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 var s=game.school; var f=game.fluxo; var o=game.objectives; var c=game.caminho
 var pts:=[["acorda",s.spawn],["cozinha",game.cozinha.porta]]
 for id in o.BAG_KEYS: pts.append([id.replace("chave_","chave "),o.position_of(id)])
 pts+= [["cantina",f.fundos.center()],["escalada",f.degraus[0]],["telhado",f.ponto_chute()],["bolsa",o.bag_door.center()],["senha",f.lousa.position],["grade",f.ponto_grade()],["ritual",s.ritual_approach],["portao",s.gate_at]]
 var imgs:=[]
 for n in s.andares.size():
  var g=s.andares[n]
  var img:=Image.create(g.largura*PX,g.altura*PX,false,Image.FORMAT_RGB8)
  img.fill(Color(.08,.08,.09))
  for r in g.altura:
   for col in g.largura:
    var ch: String=g.ch(col,r)
    var cor:=Color(.08,.08,.09)
    if g.e_vazio(col,r): cor=Color(.08,.08,.09)
    elif g.e_parede(col,r): cor=Color(.35,.35,.38)
    elif ch=="D": cor=Color(.75,.6,.2)
    elif ch==",": cor=Color(.18,.30,.18)
    elif ch==":": cor=Color(.22,.30,.38)
    elif ch=="&": cor=Color(.5,.3,.6)
    elif ch=="%": cor=Color(.4,.32,.22)
    elif ch in "<>^v": cor=Color(.6,.6,.8)
    else: cor=Color(.62,.60,.56)
    img.fill_rect(Rect2i(col*PX,r*PX,PX,PX),cor)
  imgs.append(img)
 var cores:=[Color(1,.2,.2),Color(1,.6,.1),Color(1,1,.2),Color(.3,1,.3),Color(.2,1,1),Color(.3,.5,1),Color(.8,.3,1),Color(1,.3,.7),Color(1,1,1),Color(.6,1,.6),Color(1,.8,.6),Color(.7,.7,1),Color(1,.5,.5)]
 var total:=0.0
 for i in range(1,pts.size()):
  var a: Vector3=pts[i-1][1]; var b: Vector3=pts[i][1]
  var cima_a: bool=a.y>s.LEVEL*.5; var cima_b: bool=b.y>s.LEVEL*.5
  var rota: PackedVector3Array
  if cima_a==cima_b: rota=c.rota_superior(a,b) if cima_a else c.rota(a,b)
  else: rota=PackedVector3Array([a,b])
  var L:=0.0
  for k in range(1,rota.size()): L+=Vector2(rota[k].x-rota[k-1].x,rota[k].z-rota[k-1].z).length()
  total+=L
  print("TRECHO %2d %-16s -> %-16s %6.1f m %s"%[i,pts[i-1][0],pts[i][0],L,"(troca de andar)" if cima_a!=cima_b else ""])
  var n:=1 if cima_a and cima_b else 0
  var cor: Color=cores[(i-1)%cores.size()]
  for k in rota.size():
   var cel=s.celula_de(rota[k])
   imgs[n].fill_rect(Rect2i(cel.x*PX+2,cel.y*PX+2,PX-4,PX-4),cor)
 for p in pts:
  var cel=s.celula_de(p[1]); var n:=1 if p[1].y>s.LEVEL*.5 else 0
  imgs[n].fill_rect(Rect2i(cel.x*PX-PX,cel.y*PX-PX,PX*3,PX*3),Color(1,1,1))
  imgs[n].fill_rect(Rect2i(cel.x*PX-PX+2,cel.y*PX-PX+2,PX*3-4,PX*3-4),Color(.9,0,0))
  print("PONTO %-16s andar %d celula %s"%[p[0],n,cel])
 print("TOTAL %.1f m"%total)
 for n in imgs.size(): imgs[n].save_png("%s/rota_andar%d.png"%[OS.get_environment("S"),n])
 quit()
