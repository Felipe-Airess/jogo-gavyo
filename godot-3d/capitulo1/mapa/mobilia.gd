extends RefCounted
## Móveis da escola (arte aprovada por Felipe em 09/11/2026: low poly retrô,
## pela rota principal). Modelos Kenney CC0 (capitulo1/assets/kenney/),
## normalizados para medidas reais. Regras por tipo de sala; nada perto de
## portas, armários-esconderijo, itens, ventilação e pontos da história.
## Visual mesclado por região de 16 m e material (poucos desenhos); colisão
## em caixas simples só nas peças em que se esbarra.
## Quando chegarem os modelos do Tripo (carteira, lousa, armário de aço…),
## basta trocar o nome do modelo em MODELOS.

const DIR:="res://capitulo1/assets/kenney/"
## nome → [arquivo, largura real em m (eixo x do modelo)]
const MODELOS:={
 "carteira":["moveis/desk.glb",1.0],
 # Modelados no Blender (10/11/2026, tools/blender/): caminho completo.
 "carteira_conjunto":["res://capitulo1/assets/modelos/carteira_conjunto.glb",.61],
 "cadeira_carteira":["moveis/chairDesk.glb",.48],
 "mesa_professor":["moveis/desk.glb",1.3],
 "mesa":["moveis/table.glb",1.6],
 "cadeira":["moveis/chair.glb",.45],
 "estante":["moveis/bookcaseClosedWide.glb",1.4],
 "estante_aberta":["moveis/bookcaseOpen.glb",.8],
 "monitor":["moveis/computerScreen.glb",.48],
 "teclado":["moveis/computerKeyboard.glb",.42],
 "lixeira":["moveis/trashcan.glb",.38],
 "fogao":["moveis/kitchenStove.glb",.9],
 "pia":["moveis/kitchenSink.glb",.9],
 "armario_cozinha":["moveis/kitchenCabinetDrawer.glb",.9],
 "geladeira":["moveis/kitchenFridgeLarge.glb",.95],
 "microondas":["moveis/kitchenMicrowave.glb",.5],
 "sofa_refeitorio":["res://capitulo1/assets/modelos/refeitorio/kit_sofa.glb",2.0],
 "sofa":["moveis/loungeSofa.glb",2.0],
 "banco":["moveis/bench.glb",1.2],
 "caixa":["moveis/cardboardBoxClosed.glb",.5],
 "caixa_aberta":["moveis/cardboardBoxOpen.glb",.7],
 "planta":["moveis/pottedPlant.glb",.4],
 "ventilador":["moveis/ceilingFan.glb",1.1],
 "radio":["moveis/radio.glb",.4],
 "tv":["moveis/televisionVintage.glb",.6],
 "carro_sedan":["carros/sedan.glb",1.75],
 "carro_van":["carros/van.glb",1.85],
 "carro_suv":["carros/suv.glb",1.8],
 "casa_a":["rua/building-type-a.glb",7.5],
 "casa_b":["rua/building-type-b.glb",9.5],
 "casa_c":["rua/building-type-c.glb",7.5],
 "casa_d":["rua/building-type-d.glb",9.0],
 "casa_e":["rua/building-type-e.glb",7.5],
}
## Paleta do jogo por nome de material do Kenney (o original é pastel).
const PALETA:={
 "wood":Color(.46,.33,.22),"woodDark":Color(.30,.21,.14),"metal":Color(.56,.58,.59),
 "metalMedium":Color(.40,.42,.43),"metalDark":Color(.20,.21,.22),"carpet":Color(.16,.22,.32),
 "carpetWhite":Color(.72,.72,.69),"carpetDark":Color(.12,.12,.13),"plastic":Color(.62,.60,.55),
 "lamp":Color(.85,.82,.70),"glass":Color(.55,.62,.62),"carpetBrown":Color(.33,.24,.17),
}
const ADMIN:=["Secretaria","Coordenação","Planejamento dos professores"]
const LONGE_PORTA:=1.7

var escola: Node3D
var game: Node3D
var _cache: Dictionary={}
var _grupos: Dictionary={}
var _evitar: Array=[]          # [ponto, raio]
var colisoes:=0
var pecas:=0

func montar(owner_game: Node3D) -> void:
 game=owner_game; escola=game.school
 _pontos_a_evitar()
 for nome in escola.rooms:
  var r: Dictionary=escola.rooms[nome]
  if not r["sala"]: continue
  if nome in ["Cozinha"]: _cozinha(nome,r)
  elif nome.substr(0,1).is_valid_int() or nome=="Informática 1": _aula(nome,r)
  elif nome in ADMIN: _admin(nome,r,false)
  elif nome=="Sala dos professores": _admin(nome,r,true)
  elif nome=="Materiais de esportes" and not escola.DEPOSITO.ativo(): _deposito(nome,r)
  elif nome=="Estoque da cozinha": _deposito(nome,r)
 _palco()
 _barricada()
 _rua()
 _commit()

## Sofá velho preto no meio do palco (Felipe, 09/11). Sentar e a música
## entram com a interação (a fazer).
var sofa_at:=Vector3.ZERO
func _palco() -> void:
 if escola.palco_topo==Vector3.ZERO: return
 sofa_at=escola.palco_topo
 var chave:="sofa_refeitorio" if escola.REFEITORIO.ativo() else "sofa"
 por(chave,sofa_at,0.0,true,Color(.05,.05,.055))
 if escola.REFEITORIO.ativo():
  var tam: Vector3=_modelo(chave)["tam"]
  escola.REFEITORIO.vincular_sofa(escola,AABB(sofa_at-Vector3(tam.x*.5,0,tam.z*.5),tam))

## Barricada de carteiras no corredor de cima (level design 10/11): a parede
## da grade (superior.txt, linha 27) ganha um monte de carteiras e cadeiras na
## frente, empilhadas tortas, para ler como entulho e não como fim de corredor.
const BARRICADA:=[Vector2(87,27),Vector2(88,27),Vector2(89,27)]
func _barricada() -> void:
 var y: float=escola.LEVEL
 var giros:=[.3,-.5,1.2,2.6,-1.9,.9]
 var k:=0
 for c in BARRICADA:
  for lado in [.75,-.75]:   # dos dois lados da parede
   var p: Vector3=escola.cel(c.x,c.y+lado,y)
   por("carteira_conjunto",p,giros[k%giros.size()]); k+=1
   if k%2==0: por("carteira_conjunto",p+Vector3(.15,.78,0),giros[(k+2)%giros.size()]+PI); k+=1

## Rua do lado de fora do portão 1 (Felipe, 09/11): postes de luz amarela,
## carros estacionados e casas atrás do muro do fundo.
func _rua() -> void:
 var g=escola.andares[0]
 var portao: Array=g.celulas("G")
 if portao.is_empty(): return
 var r0: int=portao[0].y
 var cmin:=999; var cmax:=-1
 for v in portao: cmin=mini(cmin,v.x); cmax=maxi(cmax,v.x)
 # Faixa murada além do portão: linhas r0+1 até a parede do fundo.
 var fundo:=r0+1
 while fundo<g.altura and not g.e_parede(cmin,fundo): fundo+=1
 var meio_z: float=(r0+1+fundo)*.5+escola.ORIGEM.z
 var gx: float=(cmin+cmax+1)*.5+escola.ORIGEM.x
 # Carros encostados no muro do fundo, longe de onde Miguel cai.
 var carros:=[["carro_sedan",-6.5],["carro_van",7.0],["carro_suv",-11.0]]
 for c in carros:
  var p:=Vector3(gx+c[1],0,fundo+escola.ORIGEM.z-1.2)
  if livre(p,1.2): por(c[0],p,PI*.5,true)
 # Postes: haste, braço e lâmpada amarela.
 for dx in [-4.5,5.5]:
  var base:=Vector3(gx+dx,0,r0+1.4+escola.ORIGEM.z)
  escola.box(Vector3(.14,4.6,.14),base+Vector3.UP*2.3,"metal",true)
  escola.box(Vector3(.9,.08,.1),base+Vector3(.4,4.55,0),"metal",false)
  var luz:=OmniLight3D.new(); luz.light_color=Color(1.0,.72,.35); luz.light_energy=1.6
  luz.omni_range=9.0; luz.shadow_enabled=false; escola.add_child(luz); luz.global_position=base+Vector3(.8,4.4,0)
  var bulbo: Node3D=escola.box(Vector3(.3,.12,.2),base+Vector3(.8,4.5,0),"paper",false)
  var m:=StandardMaterial3D.new(); m.albedo_color=Color(1,.8,.45); m.emission_enabled=true; m.emission=Color(1,.75,.4); m.emission_energy_multiplier=3.0
  for mi in bulbo.find_children("*","MeshInstance3D",true,false): mi.material_override=m
  if bulbo is MeshInstance3D: bulbo.material_override=m
 # Casas atrás do muro do fundo (aparecem por cima dele).
 var casas:=["casa_a","casa_d","casa_c","casa_b","casa_e","casa_a"]
 var x: float=gx-22.0
 for k in casas.size():
  var chave: String=casas[k]
  var larg: float=float(MODELOS[chave][1])
  por(chave,Vector3(x+larg*.5,0,fundo+escola.ORIGEM.z+1.0+larg*.45),PI,false)
  x+=larg+1.2

# --------------------------------------------------------------- utilidades

func _pontos_a_evitar() -> void:
 for d in escola.doors: _evitar.append([d.global_position,LONGE_PORTA])
 for h in escola.hides: _evitar.append([h["entry"],1.3])
 for it in escola.pickups: _evitar.append([it["at"],1.0])
 _evitar.append([escola.spawn,1.6]); _evitar.append([escola.bag_at,1.8])
 for nome in ["frente_3_informatica","dentro_3_informatica","mesa_da_bolsa"]:
  _evitar.append([escola.NIVEL.ponto(escola,nome),1.3])
 if game.ventilacao!=null:
  for g in game.ventilacao.grades: _evitar.append([g["pos"],1.6])
 if game.medo!=null and game.medo.caixa!=null: _evitar.append([game.medo.caixa.position,1.4])
 if game.laboratorio!=null and "esconderijo" in game.laboratorio: _evitar.append([game.laboratorio.esconderijo,1.5])
 # Lousa da senha e cadeado da grade (fluxo): ler e operar exigem chegar perto.
 if game.fluxo!=null:
  var lousa: Vector3=game.fluxo.lousa.global_position
  _evitar.append([Vector3(lousa.x,lousa.y-1.65,lousa.z),2.4])
  _evitar.append([game.fluxo.ponto_grade(),1.6])
 # Itens de objetivo (chave, faca, notas, pistas): o jogo exige linha de
 # visão do peito de Miguel até o item, então nada em volta.
 if game.objectives!=null:
  for id in game.objectives.props: _evitar.append([game.objectives.position_of(id),1.6])
 # Postos dos cultistas e o caminho reto de cada um até o esconderijo mais
 # próximo (o nível exige abrigo a até 10 m de caminho).
 for posto in escola.postos:
  _evitar.append([posto,1.3])
  var melhor=null; var d:=INF
  for h in escola.hides:
   var e: Vector3=h["entry"]
   if absf(e.y-posto.y)<1.0 and e.distance_to(posto)<d: d=e.distance_to(posto); melhor=e
  if melhor!=null and d<12.0:
   var k:=0.0
   while k<=1.0:
    _evitar.append([posto.lerp(melhor,k),.9]); k+=.5/maxf(1.0,d)
 # Blocos baixos (%) já são mesas/caixotes do jogo: não empilhar.
 for n in escola.andares.size():
  for v in escola.andares[n].celulas("%"): _evitar.append([escola.cel(v.x,v.y,n*escola.LEVEL),.9])

func livre(p: Vector3,raio:=.5) -> bool:
 for e in _evitar:
  var q: Vector3=e[0]
  if absf(q.y-p.y)<1.5 and Vector2(q.x-p.x,q.z-p.z).length()<e[1]+raio: return false
 # Dentro do próprio ambiente (não atravessa parede nem vão).
 var g=escola.andares[escola.andar_de(p)]
 var c: Vector2i=escola.celula_de(p)
 return not g.e_parede(c.x,c.y) and not g.e_vazio(c.x,c.y)

## Malhas do modelo (achatadas) com escala para a largura real.
func _modelo(chave: String) -> Dictionary:
 if _cache.has(chave): return _cache[chave]
 var info: Array=MODELOS[chave]
 var cena: Node=load(info[0] if String(info[0]).begins_with("res://") else DIR+info[0]).instantiate()
 var partes: Array=[]; var caixa:=AABB(); var primeiro:=true
 for m in cena.find_children("*","MeshInstance3D",true,false):
  var t:=Transform3D(); var n: Node=m
  while n!=cena and n!=null: t=n.transform*t; n=n.get_parent()
  partes.append([m.mesh,t])
  var a: AABB=t*m.get_aabb()
  caixa=a if primeiro else caixa.merge(a); primeiro=false
 cena.free()
 var escala: float=float(info[1])/maxf(.01,caixa.size.x)
 var d:={"partes":partes,"caixa":caixa,"escala":escala,"tam":caixa.size*escala}
 _cache[chave]=d
 return d

## Coloca um modelo com a base no chão em "p", girado "yaw" (rad), centrado.
## cor: troca a cor de todas as superfícies (ex.: sofá preto).
func por(chave: String,p: Vector3,yaw: float,colide:=false,cor:=Color(0,0,0,0)) -> void:
 var d: Dictionary=_modelo(chave)
 var c: AABB=d["caixa"]; var e: float=d["escala"]
 var centro:=Vector3(c.position.x+c.size.x*.5,c.position.y,c.position.z+c.size.z*.5)
 var base:=Transform3D(Basis(Vector3.UP,yaw)*Basis().scaled(Vector3.ONE*e),p)*Transform3D(Basis(),-centro)
 var bloco:=Vector2i(floori(p.x/16.0),floori(p.z/16.0))
 for parte in d["partes"]:
  var mesh: Mesh=parte[0]
  for s in mesh.get_surface_count():
   var mat: Material=mesh.surface_get_material(s)
   if cor.a>0: mat=_material_cor(cor)
   elif mat!=null and PALETA.has(mat.resource_name): mat=_material_cor(PALETA[mat.resource_name])
   var k=[bloco,mat]
   if not _grupos.has(k):
    var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); _grupos[k]=st
   _grupos[k].append_from(mesh,s,base*parte[1])
 pecas+=1
 if colide:
  var tam: Vector3=d["tam"]
  var corpo:=StaticBody3D.new(); corpo.collision_layer=1; corpo.collision_mask=0
  var forma:=CollisionShape3D.new(); var b:=BoxShape3D.new(); b.size=tam; forma.shape=b
  corpo.add_child(forma); escola.add_child(corpo)
  corpo.global_transform=Transform3D(Basis(Vector3.UP,yaw),p+Vector3.UP*tam.y*.5)
  colisoes+=1

var _mats_cor: Dictionary={}
func _material_cor(c: Color) -> StandardMaterial3D:
 if _mats_cor.has(c): return _mats_cor[c]
 var m:=StandardMaterial3D.new(); m.albedo_color=c; m.roughness=.85
 _mats_cor[c]=m
 return m

func _commit() -> void:
 for k in _grupos:
  var mi:=MeshInstance3D.new(); mi.mesh=_grupos[k].commit(); mi.name="Moveis"
  mi.layers=escola.CAMADA_INTERNA
  escola.visual_mesclado.add_child(mi)

## Retângulo do ambiente em metros do mundo (x,z), já sem as paredes.
func _area(r: Dictionary) -> Rect2:
 var rc: Rect2=r["rect"]
 return Rect2(rc.position.x+escola.ORIGEM.x+.6,rc.position.y+escola.ORIGEM.z+.6,rc.size.x-1.2,rc.size.y-1.2)

## Lados (0=norte z-,1=sul z+,2=oeste x-,3=leste x+) que têm porta.
func _lados_com_porta(nome: String,a: Rect2) -> Array:
 var lados: Array=[]
 for d in escola.doors:
  if d.title!=nome: continue
  var p: Vector3=d.global_position
  var dist=[absf(p.z-a.position.y),absf(p.z-a.end.y),absf(p.x-a.position.x),absf(p.x-a.end.x)]
  lados.append(dist.find(dist.min()))
 return lados

# --------------------------------------------------------------- salas

## Sala de aula: lousa na parede sem porta (de preferência oposta), mesa do
## professor e fileiras de carteiras viradas para a lousa.
func _aula(nome: String,r: Dictionary) -> void:
 var a:=_area(r); var y: float=r["floor"]
 var com_porta:=_lados_com_porta(nome,a)
 var frente:=-1
 for lado in [0,1,2,3]:
  if not lado in com_porta: frente=lado; break
 if frente<0: frente=0
 # Direção "para a lousa" e eixos da sala.
 var para_lousa: Vector3=[Vector3(0,0,-1),Vector3(0,0,1),Vector3(-1,0,0),Vector3(1,0,0)][frente]
 var lateral:=Vector3(absf(para_lousa.z),0,absf(para_lousa.x))
 var centro:=Vector3(a.get_center().x,y,a.get_center().y)
 var meia_prof: float=(a.size.y if frente<2 else a.size.x)*.5
 var meia_larg: float=(a.size.x if frente<2 else a.size.y)*.5
 var parede: Vector3=centro+para_lousa*(meia_prof+.48)
 var yaw:=atan2(para_lousa.x,para_lousa.z)   # modelo olha para +z → vira para a lousa
 _lousa(parede,para_lousa,minf(3.6,meia_larg*1.3))
 var prof: Vector3=centro+para_lousa*(meia_prof-1.1)
 if livre(prof,.7): por("mesa_professor",prof,yaw+PI,true)
 # Carteiras: de 2,4 m da lousa até 0,9 m da parede do fundo.
 var fila:=meia_prof-2.4
 while fila>-meia_prof+.9:
  var col:=-meia_larg+.9
  while col<meia_larg-.6:
   var p: Vector3=centro+para_lousa*fila+lateral*col
   if livre(p,.55):
    # Mesa e cadeira presas (conjunto do Blender); a mesa fica em "p".
    por("carteira_conjunto",p-para_lousa*.28,yaw,true)
   col+=1.25
  fila-=1.3

## Quadro branco de pincel (Felipe, 10/11/2026): superfície branca um pouco
## manchada, moldura de alumínio, bandeja com dois pincéis e apagador.
func _lousa(parede: Vector3,normal: Vector3,largura: float) -> void:
 var branco:=Color(.80,.80,.77); var aluminio:=Color(.55,.56,.58)
 var lateral:=Vector3(absf(normal.z),0,absf(normal.x))
 var meio: Vector3=parede+Vector3.UP*1.55
 _caixa(meio,lateral*largura+Vector3.UP*1.15+normal.abs()*.025,branco)
 # Moldura: topo, base e laterais.
 for dy in [.6,-.6]: _caixa(meio+Vector3.UP*dy-normal*.012,lateral*(largura+.06)+Vector3.UP*.04+normal.abs()*.04,aluminio)
 for dx in [-.5,.5]: _caixa(meio+lateral*(largura+.02)*dx-normal*.012,lateral*.04+Vector3.UP*1.24+normal.abs()*.04,aluminio)
 # Bandeja com pincéis (azul e preto) e apagador.
 var bandeja: Vector3=meio-Vector3.UP*.66-normal*.05
 _caixa(bandeja,lateral*largura*.9+Vector3.UP*.02+normal.abs()*.08,aluminio)
 _caixa(bandeja+lateral*largura*.2-normal*.01+Vector3.UP*.025,lateral*.13+Vector3.UP*.02+normal.abs()*.02,Color(.10,.18,.45))
 _caixa(bandeja+lateral*largura*.26-normal*.01+Vector3.UP*.025,lateral*.13+Vector3.UP*.02+normal.abs()*.02,Color(.06,.06,.07))
 _caixa(bandeja-lateral*largura*.25-normal*.01+Vector3.UP*.03,lateral*.15+Vector3.UP*.04+normal.abs()*.05,Color(.30,.30,.32))

## Caixa simples (lousa, moldura) direto no visual mesclado.
func _caixa(centro: Vector3,tam: Vector3,cor: Color) -> void:
 var m:=BoxMesh.new(); m.size=tam
 var bloco:=Vector2i(floori(centro.x/16.0),floori(centro.z/16.0))
 var mat:=_material_cor(cor); var k=[bloco,mat]
 if not _grupos.has(k):
  var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); _grupos[k]=st
 _grupos[k].append_from(m,0,Transform3D(Basis(),centro))

## Cozinha: bancada (armários, fogão, pia) e geladeira na parede oposta à
## porta. A mesa do cultista e o caminho dele ficam livres.
func _cozinha(nome: String,r: Dictionary) -> void:
 var a:=_area(r); var y: float=r["floor"]
 var com_porta:=_lados_com_porta(nome,a)
 var fundo:=1 if 0 in com_porta else 0
 var z: float=(a.end.y-.35) if fundo==1 else (a.position.y+.35)
 var yaw:=PI if fundo==1 else 0.0
 var seq:=["geladeira","armario_cozinha","fogao","fogao","armario_cozinha","pia","armario_cozinha","armario_cozinha","fogao","armario_cozinha"]
 var x:=a.position.x+.6; var i:=0
 while x<a.end.x-.5 and i<seq.size():
  var p:=Vector3(x,y,z)
  if livre(p,.4): por(seq[i],p,yaw,true)
  x+=.92; i+=1
 # Móveis de cobertura do minijogo (Miguel se esconde atrás deles).
 if game.cozinha!=null and game.cozinha.has_method("moveis_cobertura"):
  for m in game.cozinha.moveis_cobertura(): por(m[0],Vector3(m[1].x,y,m[1].z),m[2],true)

## Secretaria, coordenação, sala dos professores: mesas com computador,
## estantes nas paredes; professores com mesa grande no meio.
func _admin(nome: String,r: Dictionary,professores: bool) -> void:
 var a:=_area(r); var y: float=r["floor"]
 var centro:=Vector3(a.get_center().x,y,a.get_center().y)
 if professores:
  for dx in [-1.0,1.0]:
   var p:=centro+Vector3(dx*.85,0,0)
   if livre(p,.9): por("mesa",p,0.0,true)
  for dx in [-1.5,-.5,.5,1.5]:
   for dz in [-.75,.75]:
    var c:=centro+Vector3(dx,0,dz)
    if livre(c,.3): por("cadeira",c,PI if dz<0 else 0.0)
 else:
  var x:=a.position.x+1.2
  while x<a.end.x-1.0:
   var p:=Vector3(x,y,a.position.y+1.6)
   if livre(p,.8):
    por("mesa_professor",p,PI,true)
    por("monitor",p+Vector3(0,.75,-.1),0.0)
    por("cadeira",p+Vector3(0,0,.7),0.0)
   x+=2.4
 # Estantes ao longo da parede do fundo.
 var x2:=a.position.x+.9
 while x2<a.end.x-.8:
  var e:=Vector3(x2,y,a.end.y-.3)
  if livre(e,.7): por("estante",e,PI,true)
  x2+=1.6
 var lx:=Vector3(a.end.x-.4,y,a.position.y+.4)
 if livre(lx,.3): por("lixeira",lx,0.0)

## Depósitos (salinha de materiais, estoque): caixas encostadas e um banco.
func _deposito(nome: String,r: Dictionary) -> void:
 var a:=_area(r); var y: float=r["floor"]
 var cantos:=[Vector3(a.position.x+.4,y,a.end.y-.4),Vector3(a.end.x-.4,y,a.end.y-.4),Vector3(a.position.x+.4,y,a.position.y+.4)]
 var k:=0
 for c in cantos:
  for j in 3:
   var p: Vector3=c+Vector3((j%2)*.55*(1 if c.x<a.get_center().x else -1),0,(j/2)*.55*(1 if c.z<a.get_center().y else -1))
   if livre(p,.35): por("caixa" if (k+j)%3 else "caixa_aberta",p,float(k*j)*.4)
  k+=1
 var b:=Vector3(a.get_center().x,y,a.end.y-.35)
 if livre(b,.7): por("banco",b,PI,true)
