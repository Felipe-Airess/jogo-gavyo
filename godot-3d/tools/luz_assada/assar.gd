extends SceneTree
## Assa a luz do trecho 1 nos vértices (capitulo1/mapa/luz_assada.gd explica).
## Uso (da raiz do repositório; ~2 a 4 min):
##   "$GODOT" --headless --path godot-3d --script res://tools/luz_assada/assar.gd -- --luz-assada-fonte
## Rode de novo sempre que o mapa, os modelos ou as lâmpadas do trecho mudarem
## (o jogo avisa e volta para a luz antiga se o arquivo ficar desatualizado).
##
## O que entra na conta, por vértice:
##   - lâmpadas fixas das zonas (cor, energia e alcance das OmniLight do jogo),
##     com sombra (3 pontos ao longo do tubo = sombra macia);
##   - luar entrando pelo lado aberto do pátio, com sombra;
##   - céu visto pelas aberturas;
##   - 1 rebatida de tudo isso (luz que bate no piso e volta para parede/teto);
##   - oclusão de canto, que escurece a luz ambiente do jogo (nunca até o preto).
const LA=preload("res://capitulo1/mapa/luz_assada.gd")
const MASCARA:=1<<19
## Direção em que o luar viaja: vem do pátio (oeste), ~28° acima do horizonte.
const LUA_DIR:=Vector3(1.0,-.55,.25)
const LUA_COR:=Vector3(.55,.68,1.0)
const LUA_ENERGIA:=1.7
const CEU_COR:=Vector3(.30,.38,.60)
const CEU_ENERGIA:=.55
const GANHO_LAMPADA:=1.6
const LAMPADA_PARA_CIMA:=.22  # luminária com refletor: pouca luz sobe para o teto
const REFLEXO:=.5           # fração da luz que rebate (albedo médio)
const RAIOS:=32
const PASSO_PISO:=.5        # subdivisão do piso (m)
const PASSO_PAREDE:=.5
const PASSO_TETO:=1.0
const AREA_MINIMA:=.1       # triângulo menor que isto não é cortado (pés de cadeira etc.)
const OCLUSAO_RAIO:=1.0
const OCLUSAO_FORCA:=1.1
const OCLUSAO_MIN:=.45

var s: Node3D
var espaco: PhysicsDirectSpaceState3D
var consulta: PhysicsRayQueryParameters3D
var lampadas: Array=[]     # [{pos,cor,energia,alcance,decaimento}]
var lua: Vector3
var raios_total:=0
var enterrados: Array=[]

func _initialize() -> void: call_deferred("run")

func raio(de: Vector3,para: Vector3) -> Dictionary:
 consulta.from=de; consulta.to=para; raios_total+=1
 return espaco.intersect_ray(consulta)

func run() -> void:
 if not "--luz-assada-fonte" in OS.get_cmdline_user_args():
  printerr("Rode com: -- --luz-assada-fonte"); quit(1); return
 var t0:=Time.get_ticks_msec()
 var game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.begin(); game.end_intro(); game.set_physics_process(false); game.set_process(false)
 s=game.school
 lua=LUA_DIR.normalized()
 for i in 3: await physics_frame
 _colisores()
 for i in 3: await physics_frame
 espaco=s.get_world_3d().direct_space_state
 consulta=PhysicsRayQueryParameters3D.new(); consulta.collision_mask=MASCARA; consulta.hit_back_faces=true; consulta.hit_from_inside=false
 for l in LA.lampadas_assadas(s):
  var o: OmniLight3D=l["luz"]
  lampadas.append({"pos":o.global_position,"cor":Vector3(o.light_color.r,o.light_color.g,o.light_color.b),"energia":o.light_energy,"alcance":o.omni_range,"decaimento":o.omni_attenuation,"zona":l["zona"]})
 print("lâmpadas assadas: ",lampadas.size())
 # 1) Coleta e subdivide.
 var grupos:={}    # [zona,chave] -> {tris:[], fonte:int}
 for mi in LA.fontes(s):
  var k:=LA.chave(mi.mesh.surface_get_material(0))
  var r:=LA.separar(mi)
  for z in r[1]:
   var id:=[z,k]
   if not grupos.has(id): grupos[id]={"tris":[],"fonte":0}
   grupos[id]["fonte"]+=r[1][z].size()
   for tri in r[1][z]: _subdividir(tri,grupos[id]["tris"])
 var total_tris:=0
 for id in grupos: total_tris+=grupos[id]["tris"].size()
 print("grupos: ",grupos.size()," triângulos depois de subdividir: ",total_tris," (",Time.get_ticks_msec()-t0," ms)")
 # 2) Pontos únicos (posição + normal).
 var indice:={}; var pontos: Array=[]   # ponto = [pos,normal,quente,fria,oclusao]
 for id in grupos:
  for tri in grupos[id]["tris"]:
   for v in tri:
    var kp:=[Vector3i((v[0]*400.0).round()),Vector3i((v[1]*3.0).round())]
    if not indice.has(kp):
     indice[kp]=pontos.size(); pontos.append([v[0],v[1],Vector3.ZERO,Vector3.ZERO,1.0])
    v.append(indice[kp])
 print("pontos únicos: ",pontos.size())
 # 3) Luz direta.
 var celulas:={}
 for i in pontos.size():
  var p: Array=pontos[i]
  var d:=_direta(p[0],p[1])
  p[2]=d[0]; p[3]=d[1]
  var kc:=_celula(p[0],p[1])
  if not celulas.has(kc): celulas[kc]=[Vector3.ZERO,Vector3.ZERO,0]
  var c: Array=celulas[kc]; c[0]+=d[0]; c[1]+=d[1]; c[2]+=1
  if i%20000==0: print("  direta ",i,"/",pontos.size())
 for kc in celulas:
  var c: Array=celulas[kc]; c[0]/=float(c[2]); c[1]/=float(c[2])
 print("direta pronta (",Time.get_ticks_msec()-t0," ms, ",raios_total," raios)")
 # 4) Rebatida, céu e oclusão.
 var dirs:=_hemisferio(RAIOS)
 for i in pontos.size():
  var p: Array=pontos[i]
  var n: Vector3=p[1]; var de: Vector3=p[0]+n*.03
  var t:=n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized(); var b:=n.cross(t)
  var quente:=Vector3.ZERO; var fria:=Vector3.ZERO; var tapado:=0.0; var por_dentro:=0
  for dl in dirs:
   var dir: Vector3=t*dl.x+b*dl.y+n*dl.z
   var h:=raio(de,de+dir*30.0)
   if h.is_empty():
    if dir.y>-.05: fria+=CEU_COR*CEU_ENERGIA
    continue
   var dist: float=de.distance_to(h["position"])
   if dist<OCLUSAO_RAIO: tapado+=1.0-dist/OCLUSAO_RAIO
   var hn: Vector3=h["normal"]
   if hn.dot(dir)>0:
    hn=-hn
    if dist<.6: por_dentro+=1   # bateu por trás de uma face próxima: ponto enterrado
   var kc:=_celula(h["position"],hn)
   if not celulas.has(kc):
    # Fora das zonas (pátio, salas vizinhas): só luar e céu, calculados na hora.
    var fora:=_lua(h["position"]+hn*.03,hn)+CEU_COR*CEU_ENERGIA*.25
    celulas[kc]=[Vector3.ZERO,fora,1]
   var c: Array=celulas[kc]
   quente+=c[0]*REFLEXO; fria+=c[1]*REFLEXO
  p[2]+=quente/float(RAIOS); p[3]+=fria/float(RAIOS)
  p[4]=clampf(1.0-OCLUSAO_FORCA*tapado/float(RAIOS),OCLUSAO_MIN,1.0)
  if por_dentro>RAIOS/3: enterrados.append(i)
  if i%20000==0: print("  rebatida ",i,"/",pontos.size())
 _consertar_enterrados(pontos,enterrados)
 print("rebatida pronta (",Time.get_ticks_msec()-t0," ms, ",raios_total," raios)")
 # 5) Malhas.
 var raiz:=Node3D.new(); raiz.name="LuzAssada"
 var resumo: Array=[]; var vertices_total:=0
 for id in grupos:
  var tris: Array=grupos[id]["tris"]
  var vs:=PackedVector3Array(); var ns:=PackedVector3Array(); var uvs:=PackedVector2Array(); var uv2:=PackedVector2Array(); var cs:=PackedColorArray(); var idx:=PackedInt32Array()
  var visto:={}
  for tri in tris:
   for v in tri:
    var p: Array=pontos[v[4]]
    var kv:=[v[4],Vector2i((v[2]*2048.0).round()),v[3].to_rgba32()]
    if not visto.has(kv):
     visto[kv]=vs.size()
     vs.append(v[0]); ns.append(v[1]); uvs.append(v[2])
     uv2.append(Vector2(_fechar(p[2]),_fechar(p[3])))
     cs.append(Color(v[3].r,v[3].g,v[3].b,p[4]))
    idx.append(visto[kv])
  var a: Array=[]; a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=vs; a[Mesh.ARRAY_NORMAL]=ns; a[Mesh.ARRAY_TEX_UV]=uvs; a[Mesh.ARRAY_TEX_UV2]=uv2; a[Mesh.ARRAY_COLOR]=cs; a[Mesh.ARRAY_INDEX]=idx
  var m:=ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  var mi:=MeshInstance3D.new(); mi.mesh=m
  mi.name="%s_%03d"%[LA.ZONAS[id[0]]["nome"],raiz.get_child_count()]
  # Trecho 2 sem alcance de visibilidade: as malhas são pequenas e o corredor é longo.
  if id[0]!=2 and LA.ZONAS[id[0]]["trecho"]==1: mi.visibility_range_end=45.0; mi.visibility_range_end_margin=2.0   # como os setores modelados
  mi.set_meta("zona",id[0]); mi.set_meta("chave",id[1]); mi.set_meta("triangulos_fonte",grupos[id]["fonte"])
  raiz.add_child(mi); mi.owner=raiz
  vertices_total+=vs.size()
  resumo.append({"zona":LA.ZONAS[id[0]]["nome"],"material":id[1],"triangulos_fonte":grupos[id]["fonte"],"triangulos":tris.size(),"vertices":vs.size()})
 var cena:=PackedScene.new(); cena.pack(raiz)
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LA.ARQUIVO.get_base_dir()))
 var erro:=ResourceSaver.save(cena,LA.ARQUIVO,ResourceSaver.FLAG_COMPRESS)
 var luzes: Array=[]
 for l in lampadas: luzes.append({"celula":[s.celula_de(l["pos"]).x,s.celula_de(l["pos"]).y],"zona":LA.ZONAS[l["zona"]]["nome"],"energia":l["energia"],"alcance":l["alcance"],"cor":[l["cor"].x,l["cor"].y,l["cor"].z]})
 var f:=FileAccess.open(LA.ARQUIVO.get_base_dir()+"/capitulo1.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"gerado_por":"tools/luz_assada/assar.gd","malhas":resumo.size(),"vertices":vertices_total,"triangulos":total_tris,"pontos_calculados":pontos.size(),"raios":raios_total,"segundos":(Time.get_ticks_msec()-t0)/1000.0,
  "parametros":{"lua_dir":[LUA_DIR.x,LUA_DIR.y,LUA_DIR.z],"lua_energia":LUA_ENERGIA,"ceu_energia":CEU_ENERGIA,"reflexo":REFLEXO,"raios_por_ponto":RAIOS,"passo_piso":PASSO_PISO,"passo_parede":PASSO_PAREDE,"passo_teto":PASSO_TETO},
  "lampadas":luzes,"grupos":resumo},"\t"))
 f.close()
 print("SALVO ",LA.ARQUIVO," erro=",erro," malhas=",resumo.size()," vértices=",vertices_total," em ",(Time.get_ticks_msec()-t0)/1000.0," s")
 raiz.free()
 quit(0 if erro==OK else 1)

## Vértice dentro de outra peça (nervura que cruza viga, móvel encostado) sai
## preto e mancha o trecho visível do mesmo triângulo. Recebe a média dos
## vizinhos bons de mesma orientação, até 0,75 m.
func _consertar_enterrados(pontos: Array,ruins: Array) -> void:
 var ruim:={}
 for i in ruins: ruim[i]=true
 var bons:={}
 for i in pontos.size():
  if ruim.has(i): continue
  var k:=_celula(pontos[i][0],pontos[i][1])
  if not bons.has(k): bons[k]=[]
  bons[k].append(i)
 var feitos:=0
 for i in ruins:
  var p: Array=pontos[i]; var k:=_celula(p[0],p[1])
  var q:=Vector3.ZERO; var f:=Vector3.ZERO; var o:=0.0; var peso:=0.0
  for dx in [-1,0,1]:
   for dy in [-1,0,1]:
    for dz in [-1,0,1]:
     var kk:=[k[0]+Vector3i(dx,dy,dz),k[1]]
     if not bons.has(kk): continue
     for j in bons[kk]:
      var d: float=p[0].distance_to(pontos[j][0])
      if d>.75: continue
      var w:=1.0/(d+.05)
      q+=pontos[j][2]*w; f+=pontos[j][3]*w; o+=pontos[j][4]*w; peso+=w
  if peso>0.0:
   p[2]=q/peso; p[3]=f/peso; p[4]=o/peso; feitos+=1
 print("pontos enterrados: ",ruins.size()," consertados: ",feitos)

# ------------------------------------------------------------------- colisão
func _colisores() -> void:
 var area:=AABB()
 for i in LA.ZONAS.size(): area=LA.ZONAS[i]["caixa"] if i==0 else area.merge(LA.ZONAS[i]["caixa"])
 area=area.grow(18.0); area.size.y+=8.0
 var portas: Array=s.doors
 var faces:=PackedVector3Array()
 for mi in s.find_children("*","MeshInstance3D",true,false):
  if mi.mesh==null or not mi.is_visible_in_tree(): continue
  var bb: AABB=mi.global_transform*mi.get_aabb()
  if not area.intersects(bb): continue
  var mat: Material=mi.get_active_material(0)
  if mat is BaseMaterial3D and (mat.emission_enabled or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED): continue
  var em_porta:=false; var pai: Node=mi.get_parent()
  while pai!=null and pai!=s:
   if pai in portas: em_porta=true; break
   pai=pai.get_parent()
  if em_porta: continue
  var xf: Transform3D=mi.global_transform
  for v in mi.mesh.get_faces(): faces.append(xf*v)
 var corpo:=StaticBody3D.new(); corpo.collision_layer=MASCARA; corpo.collision_mask=0
 var forma:=ConcavePolygonShape3D.new(); forma.backface_collision=true; forma.set_faces(faces)
 var cs:=CollisionShape3D.new(); cs.shape=forma; corpo.add_child(cs); s.add_child(corpo)
 print("colisão de assar: ",faces.size()/3," triângulos")

# --------------------------------------------------------------------- luz
func _atenuacao(d: float,alcance: float,decaimento: float) -> float:
 var nd:=d/alcance; nd*=nd; nd*=nd
 nd=maxf(1.0-nd,0.0); nd*=nd
 return nd*pow(maxf(d,1.0),-decaimento)   # sem estourar a parede colada na lâmpada

func _lua(de: Vector3,n: Vector3) -> Vector3:
 var ndl:=n.dot(-lua)
 if ndl<=0.0: return Vector3.ZERO
 if not raio(de,de-lua*80.0).is_empty(): return Vector3.ZERO
 return LUA_COR*LUA_ENERGIA*ndl

## [quente (lâmpadas), fria (luar)] num ponto.
func _direta(p: Vector3,n: Vector3) -> Array:
 var de:=p+n*.03
 var quente:=Vector3.ZERO
 for l in lampadas:
  var centro: Vector3=l["pos"]
  if centro.distance_to(p)>l["alcance"]+.5: continue
  for k in 3:
   # 22 cm abaixo do ponto da luz: fora da carcaça da luminária (senão ela faz sombra em si mesma).
   var lp:=centro+Vector3((k-1)*.4,-.22,0)
   var para:=lp-p; var d:=para.length()
   if d>l["alcance"]: continue
   var ndl:=n.dot(para)/d
   if ndl<=0.0: continue
   if not raio(de,lp-para/d*.06).is_empty(): continue
   var foco:=lerpf(LAMPADA_PARA_CIMA,1.0,clampf(-para.y/d*2.0+.7,0.0,1.0))
   quente+=l["cor"]*(l["energia"]*ndl*foco*_atenuacao(d,l["alcance"],l["decaimento"])*GANHO_LAMPADA/3.0)
 return [quente,_lua(de,n)]

func _celula(p: Vector3,n: Vector3) -> Array:
 var a:=n.abs(); var eixo:=0
 if a.y>=a.x and a.y>=a.z: eixo=1
 elif a.z>=a.x: eixo=2
 return [Vector3i((p*2.0).floor()),eixo*2+(1 if n[eixo]>0 else 0)]

## Direções fixas ponderadas pelo cosseno (z = normal).
func _hemisferio(n: int) -> Array:
 var r: Array=[]
 for i in n:
  var u:=(i+.5)/n
  var v:=fposmod(i*.61803398875,1.0)
  var raio_disco:=sqrt(u); var ang:=TAU*v
  r.append(Vector3(raio_disco*cos(ang),raio_disco*sin(ang),sqrt(1.0-u)))
 return r

func _fechar(c: Vector3) -> float:
 var r:=roundf(255.0*sqrt(clampf(c.x/LA.ESCALA,0,1)))
 var g:=roundf(255.0*sqrt(clampf(c.y/LA.ESCALA,0,1)))
 var b:=roundf(255.0*sqrt(clampf(c.z/LA.ESCALA,0,1)))
 return r*65536.0+g*256.0+b

# -------------------------------------------------------------- subdivisão
## Corta o triângulo pela grade do mundo para a luz ter onde variar.
func _subdividir(tri: Array,saida: Array) -> void:
 var n: Vector3=(tri[1][0]-tri[0][0]).cross(tri[2][0]-tri[0][0])
 if n.length()*.5<AREA_MINIMA: saida.append(tri); return
 var ny:=n.normalized().y
 var passo:=PASSO_PISO if ny>.7 else (PASSO_TETO if ny<-.7 else PASSO_PAREDE)
 var pedacos: Array=[tri]
 for eixo in 3:
  var prox: Array=[]
  for poli in pedacos:
   var lo:=INF; var hi:=-INF
   for v in poli: lo=minf(lo,v[0][eixo]); hi=maxf(hi,v[0][eixo])
   if hi-lo<=passo*1.5: prox.append(poli); continue
   var resto: Array=poli
   var k:=ceilf(lo/passo+.001)*passo
   while k<hi-.001 and resto.size()>=3:
    var r:=_cortar(resto,eixo,k)
    if r[0].size()>=3: prox.append(r[0])
    resto=r[1]
    k+=passo
   if resto.size()>=3: prox.append(resto)
  pedacos=prox
 for poli in pedacos:
  for i in range(1,poli.size()-1):
   var a: Array=poli[0]; var b: Array=poli[i]; var c: Array=poli[i+1]
   if (b[0]-a[0]).cross(c[0]-a[0]).length_squared()<1e-10: continue
   saida.append([a.duplicate(),b.duplicate(),c.duplicate()])

## [abaixo do plano, acima do plano]
func _cortar(poli: Array,eixo: int,limite: float) -> Array:
 var menor: Array=[]; var maior: Array=[]
 for i in poli.size():
  var a: Array=poli[i]; var b: Array=poli[(i+1)%poli.size()]
  var da: float=a[0][eixo]-limite; var db: float=b[0][eixo]-limite
  if da<=0: menor.append(a)
  if da>=0: maior.append(a)
  if (da<0 and db>0) or (da>0 and db<0):
   var t:=da/(da-db)
   var v: Array=[a[0].lerp(b[0],t),a[1].lerp(b[1],t).normalized(),a[2].lerp(b[2],t),a[3].lerp(b[3],t)]
   v[0][eixo]=limite
   menor.append(v); maior.append(v)
 return [menor,maior]
