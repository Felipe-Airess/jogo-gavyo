extends SceneTree
## Fotos do mapa vistas de cima, sem telhado, área por área, com grade de 1 m,
## para o Felipe riscar por cima. Só lê a cena; não altera o jogo.
## Uso (da raiz do repositório, com janela):
##   "$GODOT" --path godot-3d --script "$PWD/docs/mapa-para-riscar/fotografar.gd" -- "$PWD/docs/mapa-para-riscar"
## [arquivo, título, andar, coluna inicial, linha inicial, coluna final, linha final]
const AREAS:=[
 ["01-noroeste","Térreo · salas do norte e pátio de química (ritual)",0,3,0,50,17],
 ["02-quadra","Térreo · quadra e vestiário",0,3,13,40,58],
 ["03-corredor-oeste","Térreo · bloco do meio (corredor, salas e laboratórios)",0,28,13,58,58],
 ["04-norte-leste","Térreo · biblioteca e pátio a céu aberto",0,50,6,86,38],
 ["05-refeitorio","Térreo · salinha onde acorda e refeitório",0,72,13,102,38],
 ["06-cozinha","Térreo · cozinha, fundos da cantina e secretaria",0,76,33,106,56],
 ["07-sul-meio","Térreo · coordenação, salas do sul e professores",0,50,33,78,57],
 ["08-portao","Térreo · passagem e portão 1",0,66,53,92,86],
 ["09-andar-bolsa","1º andar · 3 Enfermagem, 3 Informática (bolsa) e corredor",1,3,2,48,17],
 ["10-andar-corredor","1º andar · corredor longo",1,44,6,92,19],
 ["11-andar-leste","1º andar · sala de vídeo, depósito e corredor da cantina",1,82,12,102,42],
# Áreas abertas (29/11): enquadramento à mão pela planta aprovada (elas se ligam umas às outras).
 ["15-corredor-aberto-e-estacionamento-de-bicicletas","Corredor aberto e estacionamento de bicicletas · térreo",0,36,12,48,46],
 ["19-entrada","Entrada (mato, passarela e areia dos carros) · térreo",0,47,53,102,86],
 ["32-passagem-para-o-portão-1","Passagem para o portão 1 · térreo",0,74,33,84,63],
 ["34-pátio-a-céu-aberto","Pátio a céu aberto · térreo",0,51,13,79,37],
 ["35-pátio-de-química","Pátio de química · térreo",0,18,0,44,16],
 ["36-quadra-coberta","Quadra coberta · térreo",0,3,13,31,57],
 ["37-rampa","Rampa e corredor de baixo · térreo",0,27,39,54,57],
 ["38-refeitório-e-auditório","Refeitório e auditório · térreo",0,74,13,97,37],
 ["20-terreo-inteiro","Térreo inteiro · mapa do jogo depois da planta aprovada (29/11)",0,2,0,104,84],
 ["21-andar-inteiro","1º andar inteiro · mapa do jogo depois da planta aprovada (29/11)",1,2,2,28,22],
]
const PPM:=44.0   # pixels por metro (reduzido se a área não couber em 2000 px)
const MARGEM:=70

class Grade extends Node2D:
 var area: Array
 var ppm: float
 var escola: Node3D
 func _draw() -> void:
  var fonte: Font=ThemeDB.fallback_font
  var c0: int=area[3]; var r0: int=area[4]; var c1: int=area[5]; var r1: int=area[6]
  var w: float=(c1-c0)*ppm; var h: float=(r1-r0)*ppm
  draw_rect(Rect2(0,0,w+MARGEM*2,MARGEM),Color.WHITE)
  draw_rect(Rect2(0,h+MARGEM,w+MARGEM*2,MARGEM),Color.WHITE)
  draw_rect(Rect2(0,MARGEM,MARGEM,h),Color.WHITE)
  draw_rect(Rect2(w+MARGEM,MARGEM,MARGEM,h),Color.WHITE)
  draw_string(fonte,Vector2(MARGEM,32),area[1],HORIZONTAL_ALIGNMENT_LEFT,-1,24 if w>900 else 17,Color.BLACK)
  for c in range(c0,c1+1):
   var x: float=MARGEM+(c-c0)*ppm
   var forte:=c%5==0
   draw_line(Vector2(x,MARGEM),Vector2(x,MARGEM+h),Color(0,0,0,.45 if forte else .14),2.0 if forte else 1.0)
   if forte:
    draw_string(fonte,Vector2(x-10,MARGEM-8),str(c),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.BLACK)
    draw_string(fonte,Vector2(x-10,MARGEM+h+24),str(c),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.BLACK)
  for r in range(r0,r1+1):
   var y: float=MARGEM+(r-r0)*ppm
   var forte:=r%5==0
   draw_line(Vector2(MARGEM,y),Vector2(MARGEM+w,y),Color(0,0,0,.45 if forte else .14),2.0 if forte else 1.0)
   if forte:
    draw_string(fonte,Vector2(MARGEM-34,y+6),str(r),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.BLACK)
    draw_string(fonte,Vector2(MARGEM+w+10,y+6),str(r),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color.BLACK)
  var g=escola.andares[area[2]]
  _paredes(g,c0,r0,c1,r1)
  _legenda(fonte,h,w)
  var nomes: Dictionary={}
  for k in g.salas: nomes[k]=g.salas[k]
  for k in g.areas: nomes[k]=g.areas[k]
  for k in nomes: for v in g.celulas(k):
   if v.x<c0 or v.x>=c1 or v.y<r0 or v.y>=r1: continue
   _etiqueta(fonte,Vector2(MARGEM+(v.x+.5-c0)*ppm,MARGEM+(v.y+.5-r0)*ppm),nomes[k],16,Color(1,1,1,.88),Color.BLACK)
  var marcas:={"@":"MIGUEL ACORDA","$":"BOLSA","*":"RITUAL","+":"CHECKPOINT","&":"armário","G":""}
  for s in marcas:
   if marcas[s]=="": continue
   for v in g.celulas(s):
    if v.x<c0 or v.x>=c1 or v.y<r0 or v.y>=r1: continue
    _etiqueta(fonte,Vector2(MARGEM+(v.x+.5-c0)*ppm,MARGEM+(v.y+.5-r0)*ppm+22),marcas[s],13,Color(1,.85,.2,.92),Color.BLACK)
 const CORES:={"#":Color(.08,.08,.08),"-":Color(.55,.35,.15),"D":Color(.9,.1,.1),"W":Color(.1,.45,1),"P":Color(.75,.2,.85),"O":Color(1,.55,0),"G":Color(0,.6,.25)}
 const LEGENDA:=[["#","parede"],["-","mureta"],["D","porta"],["W","janela"],["P","passa-prato"],["O","vão aberto"],["G","portão"]]
 func _ponto(v: Vector2) -> Vector2:
  return Vector2(MARGEM+(v.x+.5-area[3])*ppm,MARGEM+(v.y+.5-area[4])*ppm)
 func _traco(a: Vector2,b: Vector2,s: String) -> void:
  var quadro:=Rect2(MARGEM,MARGEM,(area[5]-area[3])*ppm,(area[6]-area[4])*ppm).grow(1.0)
  if not quadro.has_point(a) or not quadro.has_point(b): return
  draw_line(a,b,CORES[s],maxf(5.0,ppm*.2))
 ## Mesma regra de ligação do jogo (grade.gd): cada parede passa pelo centro da célula.
 func _paredes(g,c0: int,r0: int,c1: int,r1: int) -> void:
  for r in range(r0-1,r1+1):
   for c in range(c0-1,c1+1):
    var s: String=g.ch(c,r)
    if not CORES.has(s): continue
    var meio:=Vector2(c,r)
    if s=="#" or s=="-":
     var bracos=g.bracos(c,r)
     for d in bracos: _traco(_ponto(meio),_ponto(meio+Vector2(d)*.5),s)
     if bracos.is_empty(): _traco(_ponto(meio-Vector2(.5,0)),_ponto(meio+Vector2(.5,0)),s)
    else:
     var d:=Vector2(.5,0) if g.eixo(c,r)=="x" else Vector2(0,.5)
     _traco(_ponto(meio-d),_ponto(meio+d),s)
 func _legenda(fonte: Font,h: float,w: float) -> void:
  var x:=float(MARGEM); var y:=h+MARGEM+52.0
  var passo:=minf(150.0,w/LEGENDA.size())
  for item in LEGENDA:
   draw_line(Vector2(x,y),Vector2(x+24,y),CORES[item[0]],7.0)
   draw_string(fonte,Vector2(x+30,y+5),item[1],HORIZONTAL_ALIGNMENT_LEFT,-1,14 if passo>110 else 11,Color.BLACK)
   x+=passo
 func _etiqueta(fonte: Font,centro: Vector2,texto: String,tam: int,fundo: Color,cor: Color) -> void:
  var t: Vector2=fonte.get_string_size(texto,HORIZONTAL_ALIGNMENT_LEFT,-1,tam)
  var limite: float=(area[5]-area[3])*ppm+MARGEM*2
  var x: float=clampf(centro.x-t.x/2.0,4.0,limite-t.x-4.0)
  draw_rect(Rect2(x-4,centro.y-tam*.75,t.x+8,tam*1.35),fundo)
  draw_string(fonte,Vector2(x,centro.y+tam*.35),texto,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,cor)

var _malhas:={}
var _escondidos:=[]

## Corta tudo acima de "teto" e abaixo de "chao" (telhados, laje, o outro andar).
func cortar(s,chao: float,teto: float,xz:=Rect2()) -> void:
 for mi in s.find_children("*","MeshInstance3D",true,false):
  if mi.mesh==null or not mi.is_visible_in_tree() or mi.skin!=null: continue
  var caixa: AABB=mi.global_transform*mi.get_aabb()
  if caixa.position.y>teto or caixa.end.y<chao: mi.visible=false; _escondidos.append(mi); continue
  # Fora do enquadramento: não precisa cortar (a câmera nem vê).
  if xz.size!=Vector2.ZERO and not xz.intersects(Rect2(caixa.position.x,caixa.position.z,caixa.size.x,caixa.size.z)): continue
  if caixa.end.y<=teto and caixa.position.y>=chao: continue
  var src: Mesh=mi.mesh
  var novo:=ArrayMesh.new()
  for i in src.get_surface_count():
   var a: Array=src.surface_get_arrays(i)
   var v: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var idx: PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   if idx.is_empty():
    for k in v.size(): idx.append(k)
   var fica:=PackedInt32Array()
   for t in range(0,idx.size(),3):
    var y0: float=mi.to_global(v[idx[t]]).y; var y1: float=mi.to_global(v[idx[t+1]]).y; var y2: float=mi.to_global(v[idx[t+2]]).y
    if (y0>teto and y1>teto and y2>teto) or (y0<chao and y1<chao and y2<chao): continue
    fica.append(idx[t]); fica.append(idx[t+1]); fica.append(idx[t+2])
   if fica.is_empty(): continue
   a[Mesh.ARRAY_INDEX]=fica
   novo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
   novo.surface_set_material(novo.get_surface_count()-1,src.surface_get_material(i))
  _malhas[mi]=[src,mi.material_override]
  mi.mesh=novo

func restaurar() -> void:
 for mi in _malhas: mi.mesh=_malhas[mi][0]
 _malhas.clear()
 for g in _escondidos: g.visible=true
 _escondidos.clear()

func _initialize() -> void: call_deferred("run")

func run() -> void:
 var saida: String=OS.get_cmdline_user_args()[0]
 var game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.qa_mode=true
 game.begin(); game.end_intro(); game.set_physics_process(false)
 for i in 6: await process_frame
 game.set_process(false)
 game.film_enabled=false; game._resize_low()
 var s=game.school
 var env: Environment=s.find_children("*","WorldEnvironment",true,false)[0].environment
 env.fog_enabled=false; env.ambient_light_energy=1.25; env.ambient_light_color=Color(.86,.87,.9)
 env.background_mode=Environment.BG_COLOR; env.background_color=Color(.93,.93,.91)
 for l in s.find_children("*","DirectionalLight3D",true,false): l.light_energy=.9
 s.telhados.visible=false
 for g in s.find_children("*","GeometryInstance3D",true,false): g.visibility_range_end=0.0
 var so: Array=OS.get_cmdline_user_args().slice(1)
 var lista: Array=AREAS
 # "salas": uma foto por ambiente do jogo (sala ou área), com 1 m de folga em volta.
 if "salas" in so:
  so=[]; lista=[]
  var nomes: Array=s.rooms.keys(); nomes.sort()
  var k:=0
  for nome in nomes:
   var info: Dictionary=s.rooms[nome]; var rr: Rect2=info["rect"]
   # Áreas abertas se ligam umas às outras: enquadra só as células que são deste ambiente.
   var lo:=Vector2i(9999,9999); var hi:=Vector2i(-1,-1)
   var cels: Dictionary=s.ambiente_celula[info["andar"]]
   for v in cels:
    if cels[v]==nome: lo=Vector2i(mini(lo.x,v.x),mini(lo.y,v.y)); hi=Vector2i(maxi(hi.x,v.x),maxi(hi.y,v.y))
   if hi.x>=0: rr=Rect2(Vector2(lo),Vector2(hi-lo+Vector2i.ONE))
   k+=1
   var arq:="%02d-%s"%[k,String(nome).to_lower().replace(" ","-").replace("·","").replace("--","-")]
   lista.append([arq,"%s · %s"%[nome,"térreo" if info["andar"]==0 else "1º andar"],info["andar"],int(rr.position.x)-1,int(rr.position.y)-1,int(rr.end.x)+1,int(rr.end.y)+1])
 for area in lista:
  if not so.is_empty() and not area[0] in so: continue
  if FileAccess.file_exists(saida+"/"+area[0]+".jpg"): continue   # já feita (retomada)
  var c0: int=area[3]; var r0: int=area[4]; var c1: int=area[5]; var r1: int=area[6]
  var ppm: float=minf(PPM,minf(1860.0/(c1-c0),1860.0/(r1-r0)))
  var w: int=int((c1-c0)*ppm); var h: int=int((r1-r0)*ppm)
  var base: float=float(area[2])*s.LEVEL
  var canto: Vector3=s.cel(c0-.5,r0-.5,base)
  cortar(s,base-.45,base+2.7,Rect2(canto.x-1,canto.z-1,c1-c0+2,r1-r0+2))
  var foto:=SubViewport.new()
  foto.size=Vector2i(w,h); foto.world_3d=game.low_view.find_world_3d()
  foto.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(foto)
  var cam:=Camera3D.new(); foto.add_child(cam)
  cam.projection=Camera3D.PROJECTION_ORTHOGONAL
  cam.size=h/ppm; cam.near=1.0; cam.far=200.0
  var centro: Vector3=s.cel((c0+c1)/2.0-.5,(r0+r1)/2.0-.5,base)
  cam.global_position=centro+Vector3.UP*60.0
  cam.rotation=Vector3(-PI/2.0,0,0)
  cam.current=true
  for i in 20: await process_frame
  await RenderingServer.frame_post_draw
  var vista: Image=foto.get_texture().get_image()
  # Segunda passada: a foto com a grade e os nomes por cima.
  var folha:=SubViewport.new()
  folha.size=Vector2i(w+MARGEM*2,h+MARGEM*2); folha.disable_3d=true
  folha.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(folha)
  var fundo:=Sprite2D.new(); fundo.texture=ImageTexture.create_from_image(vista)
  fundo.centered=false; fundo.position=Vector2(MARGEM,MARGEM); folha.add_child(fundo)
  var grade:=Grade.new(); grade.area=area; grade.ppm=ppm; grade.escola=s; folha.add_child(grade)
  for i in 4: await process_frame
  await RenderingServer.frame_post_draw
  folha.get_texture().get_image().save_jpg(saida+"/"+area[0]+".jpg",.9)
  print("FOTO ",area[0])
  foto.queue_free(); folha.queue_free()
  restaurar()
  await process_frame
 quit()
