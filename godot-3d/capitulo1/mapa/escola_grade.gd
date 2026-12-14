extends "res://prototipo/school.gd"
## Escola do capítulo 1 montada a partir das grades em texto
## (capitulo1/mapa/terreo.txt e superior.txt, 1 caractere = 1 m) com o kit
## modular (kit.gd) num GridMap. Os acabamentos visuais preservam a grade.
##
## Visual: GridMap (peças do kit). Colisão: caixas mescladas geradas da mesma
## grade (a IA monta a grade de rotas a partir de caixas; poucas caixas longas
## custam menos que uma forma por célula).
const GRADE=preload("res://capitulo1/mapa/grade.gd")
const KIT=preload("res://capitulo1/mapa/kit.gd")
const NIVEL=preload("res://capitulo1/nivel.gd")
const REVESTIMENTO=preload("res://capitulo1/mapa/revestimento.gd")
const DEPOSITO=preload("res://capitulo1/mapa/deposito_esportes.gd")
const REFEITORIO=preload("res://capitulo1/mapa/refeitorio_visual.gd")
const REFEITORIO_LAYOUT=preload("res://capitulo1/mapa/refeitorio_layout.gd")
const COZINHA_VISUAL=preload("res://capitulo1/mapa/cozinha_visual.gd")
const ARQUIVOS:=["res://capitulo1/mapa/terreo.txt","res://capitulo1/mapa/superior.txt"]
const LEVEL:=KIT.ALTURA
## Compatibilidade com p() (pixels do desenho de Felipe, 0,12 m/px).
const SCALE:=.12
## Célula (c, r) ocupa x ∈ [c-53, c-52], z ∈ [r-36, r-35]. Mantém o mundo no
## mesmo lugar do desenho anterior (p() continua apontando perto do mesmo ponto).
const ORIGEM:=Vector3(-53,0,-36)
const DIRECOES:=[Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0),Vector2i(0,-1)]

var andares: Array=[]
## Três GridMaps com o mesmo kit: o GridMap guarda UMA peça por célula, então
## piso, estrutura (paredes/volumes) e telhado não podem dividir o mesmo mapa
## (a parede apagaria a placa de piso 2×2 que começa na célula dela).
var mapa: GridMap
var pisos: GridMap
var telhados: GridMap
var lib: MeshLibrary
var rooms: Dictionary={}
var ambiente_celula: Array[Dictionary]=[{},{}]
var postos: Array[Vector3]=[]
var pursuer_post:=Vector3.ZERO
var bag: Node3D
var ritual_center: Vector3
var bag_at: Vector3
var spawn: Vector3
var gate_at: Vector3
var stairs_bottom: Vector3
var stairs_top: Vector3
var ritual_approach: Vector3
var first_cultist: Vector3
var escada: Dictionary={}
var ritual_figures: Array[Node3D]=[]
var fixtures: Array[Node3D]=[]
var hawk: Node3D
var flicker: OmniLight3D
var avisos: PackedStringArray=[]
var solidos:=0

## Ponto da grade -> mundo (centro da célula). Aceita frações.
func cel(c: float,r: float,y:=0.0) -> Vector3:
 return Vector3(c+.5+ORIGEM.x,y,r+.5+ORIGEM.z)

func celula_de(pos: Vector3) -> Vector2i:
 return Vector2i(floori(pos.x-ORIGEM.x),floori(pos.z-ORIGEM.z))

func andar_de(pos: Vector3) -> int:
 return 1 if pos.y>LEVEL*.75 else 0

func ambiente_de(pos: Vector3) -> String:
 return ambiente_celula[andar_de(pos)].get(celula_de(pos),"")

## Retângulo do mundo coberto pela grade (x, z).
func limites() -> Rect2:
 var w:=0; var h:=0
 for g in andares: w=maxi(w,g.largura); h=maxi(h,g.altura)
 return Rect2(ORIGEM.x,ORIGEM.z,w,h)

func p(x: float,z: float,y:=0.0) -> Vector3:
 return Vector3((x-440)*SCALE,y,(z-300)*SCALE)

func box(size: Vector3,at: Vector3,kind: String,solid:=true) -> Node3D:
 var node=super.box(size,at,kind,solid)
 node.set_meta("kind",kind)
 return node

func build(owner_game: Node3D) -> void:
 game=owner_game
 for data in [["wall",Color(.62,.62,.6)],["metal",Color(.33,.34,.36)],["wood",Color(.44,.40,.35)],
  ["dark",Color(.05,.06,.07)],["paper",Color(.70,.68,.60)],["red",Color(.42,.02,.03)],
  ["tile",Color(.5,.5,.5)],["floor",Color(.36,.36,.35)]]:
  mats[data[0]]=material(data[1])
 for caminho in ARQUIVOS:
  var g=GRADE.ler(caminho)
  andares.append(g)
  for e in g.erros: _aviso(e)
 lib=KIT.construir()
 mapa=GridMap.new()
 mapa.name="MapaGrade"
 mapa.mesh_library=lib
 mapa.cell_size=Vector3(1,LEVEL,1)
 mapa.cell_center_y=false
 mapa.position=ORIGEM
 # Colisão do jogo vem de _colisoes(); a do kit fica para o editor.
 mapa.collision_layer=0
 mapa.collision_mask=0
 add_child(mapa)
 pisos=mapa.duplicate()
 pisos.name="Pisos"
 add_child(pisos)
 telhados=mapa.duplicate()
 telhados.name="Telhados"
 add_child(telhados)
 # A escada é analisada antes dos pisos: o andar de cima não põe laje sob as paredes da caixa.
 _analisar_escada()
 for n in andares.size(): _pisos(n); _paredes(n); _volumes(n)
 _telhados()
 _mesclar_visual()
 _colisoes()
 _escada()
 _ambientes()
 _escadinha_palco()
 # Arte (Felipe, 09/11): revestimento das paredes por ambiente.
 REVESTIMENTO.montar(self,visual_mesclado)
 preload("res://capitulo1/mapa/identidade.gd").montar(self)
 _calcadas()
 _marcas()
 _ritual()
 _itens()
 _environment()
 var env: Environment=find_children("*","WorldEnvironment",true,false)[0].environment
 # Mesma base escura do capítulo (terror); o cinza do bloqueio lê melhor
 # com um pouco mais de ambiente.
 env.ambient_light_color=Color(.38,.42,.52)
 env.ambient_light_energy=.42
 env.fog_enabled=true
 env.fog_light_color=Color(.018,.022,.032)
 env.fog_light_energy=1.0
 env.fog_density=.06
 env.fog_sky_affect=.85
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 for light in find_children("*","DirectionalLight3D",true,false): light.light_energy=.2
 _trilha_do_culto()
 limitar_alcance()
 _iluminacao_noite()
 if DEPOSITO.ativo(): DEPOSITO.montar(self)
 if REFEITORIO.ativo(): REFEITORIO.montar(self)
 if COZINHA_VISUAL.ativo(): COZINHA_VISUAL.montar(self)
 for a in avisos: push_warning("MAPA: "+a)

## Desempenho (web): o GridMap desenha cada tipo de peça em cada octante
## separado (~1000 desenhos e 23 mil comandos WebGL por quadro, medido no
## Chrome). Aqui as peças viram poucas malhas grandes por região de 16 m e
## material. Os GridMaps continuam com os dados (testes/editor), só invisíveis.
const BLOCO_VISUAL:=16.0
const LUZ_ASSADA=preload("res://capitulo1/mapa/luz_assada.gd")
var luz_assada: RefCounted
var visual_mesclado: Node3D
func _mesclar_visual() -> void:
 visual_mesclado=Node3D.new();visual_mesclado.name="VisualMesclado";add_child(visual_mesclado)
 var grupos:={}
 for gm in [mapa,pisos,telhados]:
  for cell in gm.get_used_cells():
   if REFEITORIO.ativo() and gm==mapa and cell.y==0 and REFEITORIO_LAYOUT.AREA.has_point(Vector2i(cell.x,cell.z)) and andares[0].ch(cell.x,cell.z) in ["%","C","_"]: continue
   if COZINHA_VISUAL.ativo() and gm==mapa and cell.y==0 and andares[0].ch(cell.x,cell.z)=="%" and COZINHA_VISUAL.bloco_coberto(Vector2i(cell.x,cell.z)): continue
   var item=gm.get_cell_item(cell)
   # Etapa 3: o piso do térreo vem do revestimento (até a face da parede).
   if gm==pisos and cell.y==0 and _placa_coberta(cell.x,cell.z,String(gm.mesh_library.get_item_name(item))): continue
   # Andar de cima (30/11): o piso vem do revestimento, mas a placa do kit leva por baixo o
   # forro do térreo ("teto"): fica só essa superfície.
   var so_forro: bool=gm==pisos and cell.y==1 and _placa_coberta(cell.x,cell.z,String(gm.mesh_library.get_item_name(item)),1)
   var mesh: Mesh=gm.mesh_library.get_item_mesh(item)
   if mesh==null: continue
   var base=gm.get_basis_with_orthogonal_index(gm.get_cell_item_orientation(cell))
   var xf: Transform3D=gm.transform*Transform3D(base,gm.map_to_local(cell))*gm.mesh_library.get_item_mesh_transform(item)
   var bloco=Vector2i(floori(xf.origin.x/BLOCO_VISUAL),floori(xf.origin.z/BLOCO_VISUAL))
   # Luar só no que está a céu aberto (pisos externos e telhados vistos de cima).
   var externo: bool=gm==telhados or (gm==pisos and cell.y==0 and _cobertura(andares[0],cell.x,cell.z)=="")
   for i in mesh.get_surface_count():
    var mat=mesh.surface_get_material(i)
    if mat is Material and mat.resource_name in ["blockout_copa","blockout_tronco"]: continue
    if so_forro and not (mat is Material and mat.resource_name=="blockout_teto"): continue
    # Coluna solta: desenhada pelo revestimento (azulejo + verde, 30/11).
    if gm==mapa and mat is Material and mat.resource_name=="blockout_coluna" and REVESTIMENTO.coluna_propria(self,cell.x,cell.z,cell.y): continue
    # Batente das portas com a textura da foto (30/11).
    if mat is Material and mat.resource_name=="blockout_porta": mat=REVESTIMENTO.material("porta_verde")
    # O forro ("teto") é a face de baixo da placa, vista de dentro: sem luar (revisão 30/11).
    var fora: bool=externo and not (mat is Material and mat.resource_name=="blockout_teto")
    var chave=[bloco,mat,fora]
    if not grupos.has(chave):
     var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(_luar(mat) if fora else mat);grupos[chave]=st
    if REFEITORIO.ativo(): REFEITORIO.append_sem_interiores(grupos[chave],mesh,i,xf)
    elif DEPOSITO.ativo(): DEPOSITO.append_sem_interior(grupos[chave],mesh,i,xf)
    else: grupos[chave].append_from(mesh,i,xf)
 for chave in grupos:
  var mi=MeshInstance3D.new();mi.mesh=grupos[chave].commit()
  mi.layers=CAMADA_EXTERNA if chave[2] else CAMADA_INTERNA
  visual_mesclado.add_child(mi)
 for gm in [mapa,pisos,telhados]: gm.visible=false

## Placa de piso do kit (1×1 ou 2×2) que o piso novo substitui por inteiro.
func _placa_coberta(c: int,r: int,nome: String,andar:=0) -> bool:
 # Meia placa na borda do vão da escada (andar de cima) fica do kit: o piso novo não cobre a parede.
 if andar==1 and nome.ends_with("_meia"): return false
 var n:=1 if nome.ends_with("_1m") or nome.ends_with("_meia") else 2
 for dz in n:
  for dx in n:
   if not REVESTIMENTO.piso_proprio(self,c+dx,r+dz,andar): return false
 return true

## Objetos soltos (móveis, placas, portas) somem além de 30 m: a neblina já
## esconde, mas o navegador os desenhava todos a cada quadro.
const ALCANCE_OBJETOS:=30.0
func limitar_alcance() -> void:
 for m in find_children("*","GeometryInstance3D",true,false):
  if m.get_parent()==visual_mesclado or m is GridMap: continue
  m.visibility_range_end=ALCANCE_OBJETOS
  m.visibility_range_end_margin=2.0
  m.layers=CAMADA_EXTERNA if ceu_aberto(m.global_position) else CAMADA_INTERNA

## ---------------------------------------------------------------- iluminação
## Decisões de Felipe (05–06/11): luar frio no pátio e na quadra com neblina;
## corredores com lâmpadas falhando; caminho principal iluminado (sem mapa, a
## luz guia); velas quentes no ritual; trilha de velas apagadas e penas.
## Camadas: o luar (DirectionalLight) só ilumina a camada externa, então não
## vaza para dentro das salas sem precisar de sombras (caras na web).
const CAMADA_EXTERNA:=1
const CAMADA_INTERNA:=2
var lampadas: Array=[]
## Felipe (09/11): "não dá pra enxergar nada" com 0,27. Mais claro, e o
## jogador ainda ajusta no menu (game.brilho multiplica isto).
const AMBIENTE_NOITE:=.46
var ambiente_base:=AMBIENTE_NOITE
var lampadas_falhando: Array=[]
var lua: DirectionalLight3D

## Manhã da abertura (o sol é a mesma luz direcional). abertura.gd liga e desliga.
var dia:=false
var ceu_material: ShaderMaterial

## Céu e luar (Felipe, 30/11): lua cheia do tamanho real, meio nublado mas
## estrelado, luar frio que clareia o que está a céu aberto.
## A lua direcional de verdade foi tentada e medida (30/11, docs/round-ceu-lua-20261130.md):
## no Compatibility 4.5.1 ela não iluminou de forma confiável (chão do pátio igual com
## energia 1 e 8; dependia da direção). Fica apagada à noite; o luar é o brilho frio nos
## materiais a céu aberto (pisos, telhados e, desde 30/11, paredes de fora).
const LUAR_COR:=Color(.62,.74,1.0)
const LUAR_BRILHO:=Color(.20,.25,.38)   # era (.16,.20,.32): "clareia" (Felipe, 30/11)
var _materiais_luar: Dictionary={}
func _luar(mat: Material) -> Material:
 if not mat is StandardMaterial3D: return mat
 if _materiais_luar.has(mat): return _materiais_luar[mat]
 var m: StandardMaterial3D=mat.duplicate()
 m.emission_enabled=true; m.emission=LUAR_BRILHO; m.emission_energy_multiplier=1.0
 _materiais_luar[mat]=m
 return m

func _ceu(env: Environment,l: DirectionalLight3D) -> void:
 if ceu_material==null:
  ceu_material=ShaderMaterial.new(); ceu_material.shader=load("res://capitulo1/ceu_noite.gdshader")
 env.background_mode=Environment.BG_SKY
 if env.sky==null: env.sky=Sky.new()
 env.sky.sky_material=ceu_material
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.fog_sky_affect=.3
 if l!=null: ceu_material.set_shader_parameter("lua_dir",l.global_transform.basis.z.normalized())
 ceu_material.set_shader_parameter("dia",1.0 if dia else 0.0)

## Abertura: manhã (true) ou volta para a noite (false).
func ceu_dia(ligar: bool) -> void:
 dia=ligar
 if ceu_material!=null: ceu_material.set_shader_parameter("dia",1.0 if ligar else 0.0)
 # De manhã não há luar: o brilho azul sai e volta no corte para a noite (revisão 30/11).
 for m in _materiais_luar.values(): m.emission_energy_multiplier=0.0 if ligar else 1.0

func ceu_aberto(pos: Vector3) -> bool:
 if andar_de(pos)!=0 or andares.is_empty(): return false
 var v:=celula_de(pos); var g=andares[0]
 if v.x<0 or v.y<0 or v.x>=g.largura or v.y>=g.altura or g.e_vazio(v.x,v.y): return true
 if g.e_parede(v.x,v.y): return false
 return _cobertura(g,v.x,v.y)==""

## Pontos do caminho principal (células do nível + marcas do mapa).
func _caminho_principal() -> Array:
 var pts: Array=[spawn,ritual_approach,stairs_bottom,stairs_top,gate_at]
 for c in NIVEL.ROUTE_SOUTH: pts.append(cel(c.x,c.y))   # rota norte fechada (10/11)
 for nome in ["frente_3_informatica","patamar","corredor_superior","patio_aberto","refeitorio","vao_do_patio","corredor_aberto"]:
  if NIVEL.PONTOS.has(nome): pts.append(NIVEL.ponto(self,nome))
 for nome in ["Cozinha","Estoque da cozinha","Materiais de esportes"]:
  if rooms.has(nome): pts.append(rooms[nome]["center"])
 return pts

func _iluminacao_noite() -> void:
 var env: Environment=find_children("*","WorldEnvironment",true,false)[0].environment
 env.ambient_light_color=Color(.34,.40,.58)
 env.ambient_light_energy=AMBIENTE_NOITE
 ambiente_base=AMBIENTE_NOITE
 env.fog_light_color=Color(.075,.095,.15)
 env.fog_density=.05
 for l in find_children("*","DirectionalLight3D",true,false):
  lua=l
  # À noite a lua direcional fica apagada (ver _luar); de dia a abertura a usa
  # como sol. A direção ainda posiciona o disco da lua no céu.
  l.light_color=LUAR_COR; l.light_energy=0.0
  l.rotation_degrees=Vector3(-38,-35,0)
  l.light_cull_mask=CAMADA_EXTERNA
 _ceu(env,lua)
 # Lâmpadas: caminho principal firme; resto parte falha e parte queimada.
 var caminho:=_caminho_principal()
 for item in lampadas:
  var luz: OmniLight3D=item["luz"]
  var perto:=INF
  for pt in caminho: perto=minf(perto,Vector2(pt.x-luz.global_position.x,pt.z-luz.global_position.z).length())
  if perto<5.0: continue
  var h: float=fposmod(sin(luz.global_position.x*12.9898+luz.global_position.z*78.233)*43758.5453,1.0)
  if h<.28:
   luz.visible=false; luz.light_energy=0.0
   item["lampada"].set_meta("queimada",true)
  elif h<.62:
   item["fase"]=h*40.0; lampadas_falhando.append(item)

## Velas apagadas e penas do corredor até o pátio de química (sem jogo extra).
func _trilha_do_culto() -> void:
 var trilha: Array=[]
 for c in NIVEL.ROUTE_SOUTH.slice(-3): trilha.append(cel(c.x,c.y))
 trilha.append(ritual_approach)
 var passo:=0
 for i in trilha.size()-1:
  var a: Vector3=trilha[i]; var b: Vector3=trilha[i+1]
  var n:=int(a.distance_to(b)/1.4)
  for k in n:
   var t:=float(k)/maxf(1,n)
   var lado: Vector3=(b-a).normalized().cross(Vector3.UP)*(.65 if passo%2==0 else -.65)
   var at: Vector3=a.lerp(b,t)+lado
   box(Vector3(.05,.10+.04*float(passo%3),.05),at+Vector3.UP*.06,"paper",false)
   if passo%2==0:
    var pena=box(Vector3(.13,.006,.035),at+Vector3(.18,.004,.1),"paper",false)
    pena.rotation.y=float(passo)*1.3
   passo+=1

func _aviso(texto: String) -> void:
 avisos.append(texto)

# --------------------------------------------------------------------------- visual

func _orientacao(rot: int) -> int:
 return mapa.get_orthogonal_index_from_basis(Basis(Vector3.UP,-rot*PI/2))

func _por(n: int,c: int,r: int,peca: String,rot:=0) -> void:
 var alvo: GridMap=telhados if peca.begins_with("telhado") else (pisos if peca.begins_with("piso_") else mapa)
 alvo.set_cell_item(Vector3i(c,n,r),KIT.item(lib,peca),_orientacao(rot))

const PISO_PECA:={".":"piso_azulejo",",":"piso_cimento",";":"piso_cimento",":":"piso_quadra","_":"piso_azulejo"}

## Pisos em placas de 2×2 m; 1×1 só onde a placa não cabe.
func _pisos(n: int) -> void:
 var g=andares[n]
 var tipo: Dictionary={}
 for r in g.altura:
  for c in g.largura:
   if g.e_vazio(c,r): continue
   var peca: String=PISO_PECA.get(g.piso(c,r),"piso_cimento")
   # Parede do andar de cima na borda do vão da escada: a placa inteira avançava
   # 40 cm para dentro da caixa e aparecia como viga (29/11). Só meia placa, do lado do piso.
   if n>0 and g.e_parede(c,r) and _borda_do_vao(g,c,r):
    var lados: Array=[]
    for d in DIRECOES:
     if not g.e_vazio(c+d.x,r+d.y) and not g.e_parede(c+d.x,r+d.y): lados.append(d)
    if lados.size()==1: _por(n,c,r,peca+"_meia",_giro([Vector2i(0,-1)],lados))
    elif lados.size()>1: _por(n,c,r,peca+"_1m")
    continue
   tipo[Vector2i(c,r)]=peca
 _placas(n,tipo,"")

func _borda_do_vao(g,c: int,r: int) -> bool:
 for d in DIRECOES:
  var v:=Vector2i(c,r)+Vector2i(d)
  if escada_caixa.has_point(v) and g.e_vazio(v.x,v.y): return true
 return false

## Preenche com peça de 2×2 quando as quatro células têm o mesmo valor.
func _placas(n: int,tipo: Dictionary,sufixo_1m: String) -> void:
 var feito: Dictionary={}
 var chaves: Array=tipo.keys()
 chaves.sort_custom(func(a,b): return a.y<b.y or (a.y==b.y and a.x<b.x))
 for v in chaves:
  if feito.has(v): continue
  var peca: String=tipo[v]
  var quatro:=[v,v+Vector2i(1,0),v+Vector2i(0,1),v+Vector2i(1,1)]
  var cabe:=true
  for q in quatro:
   if feito.has(q) or tipo.get(q,"")!=peca: cabe=false; break
  if cabe:
   for q in quatro: feito[q]=true
   _por(n,v.x,v.y,peca)
  else:
   feito[v]=true
   _por(n,v.x,v.y,peca+"_1m")

## Rotação (passos de -90°) que leva o conjunto-base de braços ao conjunto pedido.
func _giro(base: Array,bracos: Array) -> int:
 for k in 4:
  var girado: Array=[]
  for d in base:
   var v: Vector2i=d
   for i in k: v=Vector2i(-v.y,v.x)
   girado.append(v)
  var igual:=girado.size()==bracos.size()
  for d in bracos:
   if not d in girado: igual=false
  if igual: return k
 return 0

func _paredes(n: int) -> void:
 var g=andares[n]
 # Retas (# e -) em módulos de 2 m; cantos, pontas, T e cruz por célula.
 for simbolo in ["#","-"]:
  var prefixo:="parede" if simbolo=="#" else "meia_parede"
  var reta_x: Dictionary={}; var reta_z: Dictionary={}
  for v in g.celulas(simbolo):
   var b: Array=g.bracos(v.x,v.y)
   var e:=Vector2i(1,0) in b; var w:=Vector2i(-1,0) in b
   var s:=Vector2i(0,1) in b; var nn:=Vector2i(0,-1) in b
   if b.size()==2 and e and w: reta_x[v]=true; continue
   if b.size()==2 and s and nn: reta_z[v]=true; continue
   match b.size():
    0: _por(n,v.x,v.y,prefixo+"_poste")
    1: _por(n,v.x,v.y,prefixo+"_ponta",_giro([Vector2i(1,0)],b))
    2: _por(n,v.x,v.y,prefixo+"_canto",_giro([Vector2i(1,0),Vector2i(0,1)],b))
    3: _por(n,v.x,v.y,prefixo+"_t",_giro([Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1)],b))
    _: _por(n,v.x,v.y,prefixo+"_cruz")
  _modulos(n,reta_x,Vector2i(1,0),prefixo,prefixo+"_1m")
  _modulos(n,reta_z,Vector2i(0,1),prefixo,prefixo+"_1m")
 # Portas, janelas, vãos e portões: peças retas ao longo do eixo.
 var nomes:={"D":["porta",""],"W":["janela","janela_1m"],"P":["passa_prato","passa_prato_1m"],"O":["vao","vao_1m"],"G":["grade","grade_1m"]}
 for simbolo in nomes:
  for seq in g.sequencias(simbolo):
   var passo:=Vector2i(1,0) if seq["eixo"]=="x" else Vector2i(0,1)
   var rot:=0 if seq["eixo"]=="x" else 1
   var i:=0
   if simbolo=="D" and seq["n"]!=2:
    _aviso("porta em %s com %d células (use DD)"%[seq["inicio"],seq["n"]])
   while i<seq["n"]:
    var v: Vector2i=seq["inicio"]+passo*i
    if seq["n"]-i>=2:
     _por(n,v.x,v.y,nomes[simbolo][0],rot); i+=2
    else:
     _por(n,v.x,v.y,nomes[simbolo][1] if nomes[simbolo][1]!="" else "parede_1m",rot); i+=1

## Sequências retas em peças de 2 m; sobra ímpar em 1 m.
func _modulos(n: int,celulas: Dictionary,passo: Vector2i,peca2: String,peca1: String) -> void:
 var rot:=0 if passo.x==1 else 1
 var feito: Dictionary={}
 var chaves: Array=celulas.keys()
 chaves.sort_custom(func(a,b): return a.y<b.y or (a.y==b.y and a.x<b.x))
 for v in chaves:
  if feito.has(v): continue
  if celulas.has(v+passo) and not feito.has(v+passo):
   feito[v]=true; feito[v+passo]=true
   _por(n,v.x,v.y,peca2,rot)
  else:
   feito[v]=true
   _por(n,v.x,v.y,peca1,rot)

func _volumes(n: int) -> void:
 var g=andares[n]
 for v in g.celulas("C"): _por(n,v.x,v.y,"coluna")
 for v in g.celulas("%"):
  _por(n,v.x,v.y,"palco" if n==0 and REFEITORIO_LAYOUT.sofa(v) else "bloco_baixo")
 for v in g.celulas("_"): _por(n,v.x,v.y,"palco")
 for v in g.celulas("="): _por(n,v.x,v.y,"relevo")
 for v in g.celulas("T"): _por(n,v.x,v.y,"arvore")

## Coberturas: salas e varandas a 3,4 m (onde não há andar de cima); quadra,
## caixa da escada e andar de cima a 6,8 m.
func _telhados() -> void:
 var t=andares[0]; var u=andares[1]
 var baixo: Dictionary={}; var alto: Dictionary={}
 for r in t.altura:
  for c in t.largura:
   if t.e_vazio(c,r): continue
   # Portão sem laje em cima: a marquise para antes, e dá para pular a grade.
   if t.ch(c,r)=="G": continue
   var v:=Vector2i(c,r)
   var cob:=_cobertura(t,c,r)
   if t.e_escada(c,r) or escada_caixa.grow(1).has_point(v) or cob==":": alto[v]="telhado"
   elif cob!="" and u.e_vazio(c,r): baixo[v]="telhado"
 for r in u.altura:
  for c in u.largura:
   if not u.e_vazio(c,r): alto[Vector2i(c,r)]="telhado"
 # Cobertura removível da cantina é um corpo separado no fluxo, não parte da malha mesclada.
 for cell in alto.keys():
  if preload("res://capitulo1/fluxo.gd").PAINEL.has_point(cell): alto.erase(cell)
 _placas(1,baixo,"")
 _placas(2,alto,"")
 telhado_celulas=[baixo,alto]

var telhado_celulas: Array=[{},{}]

## Telhado sobre piso de céu aberto (o caractere do piso não muda): a faixa dos pilares da calçada
## coberta do corredor aberto (Felipe, 30/11: "o telhado tem que estar reto", a beirada passa por
## cima dos pilares da coluna 40, linhas 15–39). Piso da faixa = concreto do corredor.
const COBERTURA_EXTRA:=[Rect2i(40,15,1,25)]

## "." ou ";" = coberto a 3,4 m; ":" = quadra (alto); "" = céu aberto.
func _cobertura(g,c: int,r: int) -> String:
 if g==andares[0]:
  for faixa in COBERTURA_EXTRA:
   if faixa.has_point(Vector2i(c,r)) and not g.e_parede(c,r): return "."
 if g.e_parede(c,r) or not g.ch(c,r) in GRADE.PISOS:
  var achou:=""
  for d in DIRECOES:
   var n: Vector2i=Vector2i(c,r)+d
   if g.e_vazio(n.x,n.y) or g.e_parede(n.x,n.y): continue
   var pz: String=g.piso(n.x,n.y)
   if pz in ".;": return "."
   if pz==":": achou=":"
  if g.e_parede(c,r): return achou
  var proprio: String=g.piso(c,r)
  return proprio if proprio in ".;:" else achou
 var s: String=g.ch(c,r)
 if s=="_": return "."
 return s if s in ".;:" else ""

# --------------------------------------------------------------------------- colisão

## Caixa sólida sem visual (o visual é do GridMap). Mínimo/máximo no mundo.
## Calçada elevada (30/11): placa sólida de 15 cm e, onde a borda dá para chão livre (corredor, pontas,
## portas das salas), uma rampinha invisível de 35 cm — o jogo não tem lógica de subir degrau e a
## cápsula trava em bordas acima de ~7 cm. O visual (degrau reto de azulejo) é do revestimento.
const RAMPA_CALCADA:=.35
func _calcadas() -> void:
 var g=andares[0]; var h: float=REVESTIMENTO.CALCADA_ALTURA
 for faixa in REVESTIMENTO.CALCADAS:
  var a: Vector3=ORIGEM+Vector3(faixa.position.x,0,faixa.position.y)
  _solido(a,a+Vector3(faixa.size.x,h,faixa.size.y),"Calcada")
  for r in range(faixa.position.y,faixa.end.y):
   for c in range(faixa.position.x,faixa.end.x):
    for d in DIRECOES:
     var n: Vector2i=Vector2i(c,r)+d
     if faixa.has_point(n): continue
     if g.e_parede(n.x,n.y) and not g.ch(n.x,n.y) in REVESTIMENTO.ABERTURAS: continue
     _rampa_calcada(Vector2i(c,r),d,h)

## Cunha sob a borda da célula v voltada para d: alto (h) na borda, zero a RAMPA_CALCADA para fora.
func _rampa_calcada(v: Vector2i,d: Vector2i,h: float) -> void:
 var centro: Vector3=cel(v.x,v.y,0.0)
 var fora:=Vector3(d.x,0,d.y); var lado:=Vector3(absf(d.y),0,absf(d.x))*.5
 var borda: Vector3=centro+fora*.5
 var pts:=PackedVector3Array([borda-lado,borda+lado,borda-lado+Vector3.UP*h,borda+lado+Vector3.UP*h,
  borda-lado+fora*RAMPA_CALCADA,borda+lado+fora*RAMPA_CALCADA])
 var body:=StaticBody3D.new(); body.name="RampaCalcada"; body.collision_layer=1; body.collision_mask=2
 add_child(body)
 var cs:=CollisionShape3D.new(); var shape:=ConvexPolygonShape3D.new(); shape.points=pts; cs.shape=shape
 body.add_child(cs)

func _solido(a: Vector3,b: Vector3,nome:="Parede") -> StaticBody3D:
 var body:=StaticBody3D.new()
 body.name=nome
 body.collision_layer=1
 body.collision_mask=2
 body.position=(a+b)*.5
 add_child(body)
 var cs:=CollisionShape3D.new()
 var shape:=BoxShape3D.new()
 shape.size=(b-a).abs()
 cs.shape=shape
 body.add_child(cs)
 solidos+=1
 return body

## Caixas de parede em coordenadas da grade (x, z) e altura (y), mescladas.
func _colisoes() -> void:
 var area:=limites()
 _solido(Vector3(area.position.x-2,-.3,area.position.y-2),Vector3(area.end.x+2,0,area.end.y+2),"Chao")
 var t:=KIT.ESPESSURA*.5
 for n in andares.size():
  var g=andares[n]
  var y0:=n*LEVEL
  var caixas: Array=[]
  for simbolo in ["#","-"]:
   var alto:=LEVEL if simbolo=="#" else KIT.MEIA
   for v in g.celulas(simbolo):
    var cx: float=v.x+.5; var cz: float=v.y+.5
    var b: Array=g.bracos(v.x,v.y)
    caixas.append([cx-t,cx+t,cz-t,cz+t,0.0,alto])
    for d in b:
     if d.x!=0: caixas.append([minf(cx,cx+d.x*.5)-(t if d.x<0 else 0.0),maxf(cx,cx+d.x*.5)+(t if d.x>0 else 0.0),cz-t,cz+t,0.0,alto])
     else: caixas.append([cx-t,cx+t,minf(cz,cz+d.y*.5),maxf(cz,cz+d.y*.5),0.0,alto])
  # Faixas de altura por tipo de peça reta (portas recebem batentes à parte).
  var perfil:={"W":[[0.0,KIT.PEITORIL],[KIT.VERGA_VAO,LEVEL]],"P":[[0.0,KIT.PEITORIL],[KIT.VERGA_PORTA,LEVEL]],"O":[[KIT.VERGA_VAO,LEVEL]],"D":[[KIT.VERGA_PORTA,LEVEL]]}
  for simbolo in perfil:
   for seq in g.sequencias(simbolo):
    for i in seq["n"]:
     var v: Vector2i=seq["inicio"]+(Vector2i(i,0) if seq["eixo"]=="x" else Vector2i(0,i))
     for faixa in perfil[simbolo]:
      if seq["eixo"]=="x": caixas.append([v.x,v.x+1.0,v.y+.5-t,v.y+.5+t,faixa[0],faixa[1]])
      else: caixas.append([v.x+.5-t,v.x+.5+t,v.y,v.y+1.0,faixa[0],faixa[1]])
    if simbolo=="D":
     var b: float=(seq["n"]-KIT.VAO_PORTA)*.5
     var a: Vector2i=seq["inicio"]
     if seq["eixo"]=="x":
      caixas.append([a.x,a.x+b,a.y+.5-t,a.y+.5+t,0.0,KIT.VERGA_PORTA])
      caixas.append([a.x+seq["n"]-b,a.x+seq["n"],a.y+.5-t,a.y+.5+t,0.0,KIT.VERGA_PORTA])
     else:
      caixas.append([a.x+.5-t,a.x+.5+t,a.y,a.y+b,0.0,KIT.VERGA_PORTA])
      caixas.append([a.x+.5-t,a.x+.5+t,a.y+seq["n"]-b,a.y+seq["n"],0.0,KIT.VERGA_PORTA])
  for caixa in _mesclar(caixas):
   _solido(Vector3(caixa[0]+ORIGEM.x,caixa[4]+y0,caixa[2]+ORIGEM.z),Vector3(caixa[1]+ORIGEM.x,caixa[5]+y0,caixa[3]+ORIGEM.z))
  # Volumes baixos e colunas.
  for rect in g.retangulos(func(c,r): return g.ch(c,r)=="%" and not (n==0 and REFEITORIO_LAYOUT.sofa(Vector2i(c,r)))):
   var h: float=REFEITORIO_LAYOUT.ALTURA_MESA if n==0 and REFEITORIO_LAYOUT.mesa(rect.position) else KIT.BLOCO
   _solido(_canto(rect.position,y0),_canto(rect.end,y0+h),"Bloco")
  for rect in g.retangulos(func(c,r): return REFEITORIO_LAYOUT.palco(Vector2i(c,r),g) if n==0 else g.ch(c,r)=="_"):
   _solido(_canto(rect.position,y0),_canto(rect.end,y0+KIT.PALCO),"Palco")
  # Relevo: 8 cm, a cápsula passa por cima (a grade de rotas o ignora).
  for rect in g.retangulos(func(c,r): return g.ch(c,r)=="="):
   _solido(_canto(rect.position,y0),_canto(rect.end,y0+KIT.RELEVO),"Relevo")
  for v in g.celulas("C"):
   _solido(cel(v.x,v.y,y0)-Vector3(.2,0,.2),cel(v.x,v.y,y0+LEVEL)+Vector3(.2,0,.2),"Coluna")
  for v in g.celulas("T"):
   _solido(cel(v.x,v.y,y0)-Vector3(.35,0,.35),cel(v.x,v.y,y0+4.2)+Vector3(.35,0,.35),"Arvore")
 # Laje do andar de cima (piso e teto do térreo).
 var u=andares[1]
 for rect in u.retangulos(func(c,r): return not u.e_vazio(c,r)):
  _solido(_canto(rect.position,LEVEL-.1),_canto(rect.end,LEVEL),"Laje")
 # Telhados também bloqueiam a visão.
 for nivel in 2:
  var cel_tel: Dictionary=telhado_celulas[nivel]
  var g2=andares[0]
  for rect in g2.retangulos(func(c,r): return cel_tel.has(Vector2i(c,r))):
   var y:=(nivel+1)*LEVEL
   _solido(_canto(rect.position,y-.15),_canto(rect.end,y),"Telhado")

func _canto(v: Vector2i,y: float) -> Vector3:
 return Vector3(v.x+ORIGEM.x,y,v.y+ORIGEM.z)

## Junta caixas vizinhas de mesma seção (primeiro em x, depois em z).
func _mesclar(caixas: Array) -> Array:
 var out:=caixas
 for eixo in [0,2]:
  var outro:=2 if eixo==0 else 0
  out.sort_custom(func(a,b):
   for k in [outro,outro+1,4,5,eixo]:
    if absf(a[k]-b[k])>.001: return a[k]<b[k]
   return false)
  var junto: Array=[]
  for caixa in out:
   if not junto.is_empty():
    var u: Array=junto.back()
    if absf(u[outro]-caixa[outro])<.001 and absf(u[outro+1]-caixa[outro+1])<.001 and absf(u[4]-caixa[4])<.001 and absf(u[5]-caixa[5])<.001 and caixa[eixo]<=u[eixo+1]+.001:
     u[eixo+1]=maxf(u[eixo+1],caixa[eixo+1]); continue
   junto.append(caixa.duplicate())
  out=junto
 return out

# --------------------------------------------------------------------------- escada

var escada_caixa:=Rect2i()        # lances + patamar (células)
var stairs_path: Array[Vector3]=[] # do pé ao topo, passando pelo patamar (para quem anda sozinho)
var stairs_lado:=Vector3.ZERO      # eixo da largura do último lance (grade do cadeado)
var stairs_largura_topo:=0.0
var stairs_fora:=Vector3.ZERO      # ponto no térreo logo fora do pé da escada
var stairs_lances: Array=[]        # [[baixo, alto], ...] de cada lance, com altura (animação de escada)

## Escada reta (um retângulo de setas) ou em U (dois lances de setas opostas e um
## patamar). No U, o patamar fica do lado em que, além dos DOIS lances, há piso.
func _analisar_escada() -> void:
 var lista: Array=andares[0].escadas()
 escada={}
 if lista.size()==1:
  escada={"rect":lista[0]["rect"],"sobe":lista[0]["sobe"],"lances":[lista[0]],"patamar":Rect2i()}
  escada_caixa=lista[0]["rect"]; return
 if lista.size()!=2 or lista[0]["sobe"]!=-lista[1]["sobe"]:
  _aviso("o térreo precisa de uma escada reta ou de dois lances opostos em U (tem %d)"%lista.size()); return
 var g=andares[0]
 for k in 2:
  var a: Dictionary=lista[k]; var b: Dictionary=lista[1-k]
  var d: Vector2i=a["sobe"]
  var uniao: Rect2i=a["rect"].merge(b["rect"])
  var pat:=Rect2i()
  var linha: int=(uniao.end.y if d.y>0 else uniao.position.y-1) if d.y!=0 else (uniao.end.x if d.x>0 else uniao.position.x-1)
  var n:=0
  while true:
   var livre:=true
   var faixa: int=linha+d.y*n if d.y!=0 else linha+d.x*n
   var ini: int=uniao.position.x if d.y!=0 else uniao.position.y
   var fim: int=uniao.end.x if d.y!=0 else uniao.end.y
   for t in range(ini,fim):
    var cel:=Vector2i(t,faixa) if d.y!=0 else Vector2i(faixa,t)
    if g.e_parede(cel.x,cel.y) or g.e_vazio(cel.x,cel.y) or g.e_escada(cel.x,cel.y): livre=false
   if not livre or n>=4: break
   n+=1
  if n==0: continue
  if d.y!=0: pat=Rect2i(uniao.position.x,mini(linha,linha+d.y*(n-1)),uniao.size.x,n)
  else: pat=Rect2i(mini(linha,linha+d.x*(n-1)),uniao.position.y,n,uniao.size.y)
  escada={"rect":a["rect"],"sobe":d,"lances":[a,b],"patamar":pat}
  escada_caixa=uniao.merge(pat)
  return
 _aviso("escada em U sem patamar: precisa de piso além dos dois lances")

func _bordas(lance: Dictionary) -> Array:
 var rect: Rect2i=lance["rect"]; var sobe: Vector2i=lance["sobe"]
 var ao_longo:=Vector3(sobe.x,0,sobe.y)
 var comprimento:=float(rect.size.x if sobe.x!=0 else rect.size.y)
 var centro:=Vector3(rect.position.x+rect.size.x*.5+ORIGEM.x,0,rect.position.y+rect.size.y*.5+ORIGEM.z)
 return [centro-ao_longo*comprimento*.5,centro+ao_longo*comprimento*.5]

func _rampa(nome: String,baixo: Vector3,alto: Vector3,lado: Vector3,esq: float,dir: float) -> void:
 var a:=baixo-lado*esq; var b:=baixo+lado*dir
 var c:=alto+lado*dir; var d:=alto-lado*esq
 var body:=StaticBody3D.new()
 body.name=nome
 body.collision_layer=1; body.collision_mask=2
 add_child(body)
 var cs:=CollisionShape3D.new()
 var rampa:=ConcavePolygonShape3D.new()
 rampa.set_faces(PackedVector3Array([a,c,d,a,b,c]))
 rampa.backface_collision=true
 cs.shape=rampa
 body.add_child(cs)

## Bloco maciço do kit (degrau esticado): da borda "inicio" para "ao_longo", do chão até "altura".
func _bloco(inicio: Vector3,ao_longo: Vector3,largura: float,comprimento: float,altura: float) -> void:
 var m:=MeshInstance3D.new()
 m.mesh=lib.get_item_mesh(KIT.item(lib,"degrau"))
 # Degraus e patamar de azulejo branco (foto escada-2andar).
 m.material_override=REVESTIMENTO.material("degrau_azulejo")
 var giro:=Basis(Vector3.UP,atan2(ao_longo.x,ao_longo.z))
 m.transform=Transform3D(giro*Basis.from_scale(Vector3(largura/2.0,altura/KIT.DEGRAU_ALTURA,comprimento/KIT.DEGRAU_PISO)),Vector3(inicio.x,0,inicio.z))
 add_child(m)

func _degraus(baixo: Vector3,alto: Vector3,largura: float,y0: float,y1: float,desvio:=Vector3.ZERO) -> void:
 baixo+=desvio; alto+=desvio
 var ao_longo:=(alto-baixo).normalized()
 var comprimento:=baixo.distance_to(alto)
 var n:=int(round((y1-y0)/KIT.DEGRAU_ALTURA))
 for i in n: _bloco(baixo+ao_longo*comprimento/n*i,ao_longo,largura,comprimento/n,y0+(i+1)*(y1-y0)/n)

## Rampa física contínua sob degraus visuais (não prende a cápsula nas quinas).
func _escada() -> void:
 if escada.is_empty(): return
 var lances: Array=escada["lances"]
 if lances.size()==1:
  var e: Dictionary=lances[0]
  var b:=_bordas(e)
  var sobe: Vector2i=e["sobe"]
  var lado:=Vector3(absf(sobe.y),0,absf(sobe.x))
  var largura:=float(e["rect"].size.y if sobe.x!=0 else e["rect"].size.x)
  stairs_bottom=b[0]; stairs_top=b[1]+Vector3.UP*LEVEL
  _rampa("Escada",b[0],stairs_top,lado,largura*.5+.4,largura*.5+.4)
  _degraus(b[0],b[1],largura,0.0,LEVEL)
  stairs_path=[stairs_bottom,stairs_top]
  stairs_lances=[[stairs_bottom,stairs_top]]
  stairs_lado=lado; stairs_largura_topo=largura
  stairs_fora=stairs_bottom-Vector3(sobe.x,0,sobe.y)*1.4
  return
 # Escada em U: lance 1 (do chão ao patamar), patamar, lance 2 (do patamar ao andar).
 var meio:=LEVEL*.5
 var l1: Dictionary=lances[0]; var l2: Dictionary=lances[1]
 var b1:=_bordas(l1); var b2:=_bordas(l2)
 var d: Vector2i=l1["sobe"]
 var ao_longo:=Vector3(d.x,0,d.y)
 var lado:=Vector3(absf(d.y),0,absf(d.x))
 var larg1:=float(l1["rect"].size.y if d.x!=0 else l1["rect"].size.x)
 var larg2:=float(l2["rect"].size.y if d.x!=0 else l2["rect"].size.x)
 # De que lado de cada lance fica o outro (a divisória): só a face de fora entra na parede.
 var para_2:=signf((b2[0]-b1[0]).dot(lado))
 var fora1:=larg1*.5+.4; var dentro1:=larg1*.5
 var fora2:=larg2*.5+.4; var dentro2:=larg2*.5
 if para_2>0: _rampa("EscadaLance1",b1[0],b1[1]+Vector3.UP*meio,lado,fora1,dentro1); _rampa("EscadaLance2",b2[0]+Vector3.UP*meio,b2[1]+Vector3.UP*LEVEL,lado,dentro2,fora2)
 else: _rampa("EscadaLance1",b1[0],b1[1]+Vector3.UP*meio,lado,dentro1,fora1); _rampa("EscadaLance2",b2[0]+Vector3.UP*meio,b2[1]+Vector3.UP*LEVEL,lado,fora2,dentro2)
 # Degraus até a face da parede de fora (Felipe 29/11: "tem literalmente um vão aqui");
 # do lado de dentro, até a divisória.
 var parede:=.5-REVESTIMENTO.AFASTAR
 _degraus(b1[0],b1[1],larg1+parede,0.0,meio,-lado*para_2*parede*.5)
 _degraus(b2[0],b2[1],larg2+parede,meio,LEVEL,lado*para_2*parede*.5)
 # Patamar maciço, encostado nas paredes.
 var pat: Rect2i=escada["patamar"]
 var pc:=Vector3(pat.position.x+pat.size.x*.5+ORIGEM.x,0,pat.position.y+pat.size.y*.5+ORIGEM.z)
 var comp_pat:=float(pat.size.y if d.y!=0 else pat.size.x)
 var larg_pat:=float(pat.size.x if d.y!=0 else pat.size.y)
 var corpo:=StaticBody3D.new(); corpo.name="EscadaPatamar"; corpo.collision_layer=1; corpo.collision_mask=2
 add_child(corpo); corpo.position=pc+Vector3.UP*meio*.5
 var cs:=CollisionShape3D.new(); var caixa:=BoxShape3D.new()
 caixa.size=Vector3(larg_pat+.8,meio,comp_pat) if d.y!=0 else Vector3(comp_pat,meio,larg_pat+.8)
 cs.shape=caixa; corpo.add_child(cs)
 # Patamar até as faces das três paredes da caixa.
 _bloco(pc-ao_longo*comp_pat*.5,ao_longo,larg_pat+parede*2.0,comp_pat+parede,meio)
 # Divisória entre os lances (sem vão, como na foto): do chão até a guarda do andar de cima.
 # Ao longo: só a extensão dos lances (não entra no patamar). De lado: entre os dois lances.
 var comp: float=b1[0].distance_to(b1[1])
 var centro_div: Vector3=(b1[0]+b1[1])*.5+lado*((b2[0]-b1[0]).dot(lado))*.5
 # Trapézio (Felipe, 29/11): o topo acompanha o lance 2 com a guarda de 1,1 m,
 # alto na saída de cima e baixo no patamar, em vez de uma caixa reta.
 var div:=StaticBody3D.new(); div.name="EscadaDivisoria"; div.collision_layer=1; div.collision_mask=2
 add_child(div); div.position=Vector3(centro_div.x,0,centro_div.z)
 var meia_esp:=lado*.075; var meio_comp:=ao_longo*comp*.5
 var topo_saida:=LEVEL+1.1; var topo_patamar:=meio+1.1
 # 0-3: lado -; 4-7: lado +. Em cada lado: base saída, base patamar, topo patamar, topo saída.
 var vs: PackedVector3Array=[]
 for s in [-1.0,1.0]:
  var e: Vector3=meia_esp*float(s)
  vs.append_array([e-meio_comp,e+meio_comp,e+meio_comp+Vector3.UP*topo_patamar,e-meio_comp+Vector3.UP*topo_saida])
 var dcs:=CollisionShape3D.new(); var forma:=ConvexPolygonShape3D.new(); forma.points=vs
 dcs.shape=forma; div.add_child(dcs)
 var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for q in [[0,1,2,3],[7,6,5,4],[4,5,1,0],[3,2,6,7],[0,3,7,4],[1,5,6,2]]:
  var a: Vector3=vs[q[0]]; var b: Vector3=vs[q[1]]; var c: Vector3=vs[q[2]]; var dd: Vector3=vs[q[3]]
  var nrm:=(b-a).cross(c-a).normalized()
  # Normal para fora (o centro do sólido fica perto da origem local, a meia altura).
  var fora:=((a+b+c+dd)*.25-Vector3.UP*LEVEL*.5)
  if nrm.dot(fora)<0:
   nrm=-nrm
   var troca:=b; b=dd; dd=troca
  for v in [a,b,c,a,c,dd]:
   st.set_normal(nrm); st.add_vertex(v)
 var dm:=MeshInstance3D.new(); dm.mesh=st.commit()
 # Azulejo em coordenadas de mundo (a caixa não tem UV em metros).
 var dmat: StandardMaterial3D=REVESTIMENTO.material("azulejo").duplicate()
 dmat.uv1_triplanar=true; dmat.uv1_world_triplanar=true
 dm.material_override=dmat
 div.add_child(dm)
 stairs_bottom=b1[0]; stairs_top=b2[1]+Vector3.UP*LEVEL
 var meio_pat:=ao_longo*comp_pat*.5+Vector3.UP*meio
 stairs_path=[b1[0],b1[1]+Vector3.UP*meio,b1[1]+meio_pat,b2[0]+meio_pat,b2[0]+Vector3.UP*meio,stairs_top]
 stairs_lances=[[b1[0],b1[1]+Vector3.UP*meio],[b2[0]+Vector3.UP*meio,stairs_top]]
 stairs_lado=lado; stairs_largura_topo=larg2
 stairs_fora=stairs_bottom-ao_longo*1.4
 # Lâmpada da escada: no forro da caixa, sobre o patamar (fica acesa: é o caminho).
 _lamp(pc+Vector3.UP*(LEVEL*2.0-.32),Color(.97,.86,.66),7.5,1.1)

## Sombra da caixa da escada (onde Miguel espia o ritual): dentro da caixa e no vão.
func na_sombra_da_escada(pos: Vector3) -> bool:
 if escada.is_empty() or andar_de(pos)!=0: return false
 var rect: Rect2i=escada_caixa
 var sobe: Vector2i=escada["sobe"]
 var zona:=rect.grow(1)
 # Estende 2 células para o lado de baixo (a entrada).
 if sobe.x<0: zona=zona.grow_individual(0,0,2,0)
 elif sobe.x>0: zona=zona.grow_individual(2,0,0,0)
 elif sobe.y<0: zona=zona.grow_individual(0,0,0,2)
 else: zona=zona.grow_individual(0,2,0,0)
 # Escada em U: a faixa na frente da caixa vai até o vão para o pátio (onde se espia).
 if escada["lances"].size()==2: zona=zona.merge(Rect2i(zona.position.x,zona.position.y,zona.size.x+3,2))
 return zona.has_point(celula_de(pos))

# --------------------------------------------------------------------------- salas e portas

## Divide o chão aberto entre as áreas: cada área cresce a partir da sua letra, primeiro só
## pelo mesmo tipo de chão (azulejo, cimento coberto, céu aberto, quadra), depois pelo resto;
## quem chega primeiro fica com a célula. Salas (com porta) não entram: são da própria sala.
func _partilhar_areas(g) -> Dictionary:
 var dono: Dictionary={}
 var nas_salas: Dictionary={}
 for letra in g.salas:
  for onde in g.celulas(letra):
   for v in g.regiao(onde): nas_salas[v]=true
 var fila: Array[Vector2i]=[]
 for letra in g.areas:
  var onde: Array=g.celulas(letra)
  if onde.size()!=1 or nas_salas.has(onde[0]): continue
  dono[onde[0]]=letra; fila.append(onde[0])
 for mesmo_piso in [true,false]:
  var i:=0
  var atual: Array[Vector2i]=fila.duplicate()
  while i<atual.size():
   var v: Vector2i=atual[i]; i+=1
   for d in GRADE.VIZINHOS:
    var n: Vector2i=v+d
    if dono.has(n) or nas_salas.has(n) or g.e_vazio(n.x,n.y) or g.e_parede(n.x,n.y): continue
    if mesmo_piso and g.piso(n.x,n.y)!=g.piso(v.x,v.y): continue
    dono[n]=dono[v]; atual.append(n)
  fila=[]
  for v in dono: fila.append(v)
 var por_letra: Dictionary={}
 for v in dono:
  if not por_letra.has(dono[v]): por_letra[dono[v]]=[]
  por_letra[dono[v]].append(v)
 return por_letra

func _ambientes() -> void:
 for n in andares.size():
  var g=andares[n]
  var y:=n*LEVEL
  var rotulos: Dictionary=g.salas.duplicate()
  rotulos.merge(g.areas)
  var partilha: Dictionary=_partilhar_areas(g)
  for letra in rotulos:
   var onde: Array=g.celulas(letra)
   if onde.size()!=1:
    _aviso("%s: a letra %s aparece %d vezes"%[rotulos[letra],letra,onde.size()]); continue
   # Sala: a região inteira dentro das paredes. Área aberta: só as células dela na partilha
   # (29/11: antes a primeira área da lista ficava com todo o chão aberto ligado a ela).
   var regiao: Array=g.regiao(onde[0]) if g.salas.has(letra) else partilha.get(letra,[])
   if regiao.is_empty(): continue
   var lo: Vector2i=regiao[0]; var hi: Vector2i=regiao[0]
   for v in regiao:
    lo=Vector2i(mini(lo.x,v.x),mini(lo.y,v.y)); hi=Vector2i(maxi(hi.x,v.x),maxi(hi.y,v.y))
    if not ambiente_celula[n].has(v) or g.salas.has(letra): ambiente_celula[n][v]=rotulos[letra]
   var rect:=Rect2(Vector2(lo),Vector2(hi-lo+Vector2i.ONE))
   rooms[rotulos[letra]]={"rect":rect,"floor":y,"center":Vector3(rect.get_center().x+ORIGEM.x,y,rect.get_center().y+ORIGEM.z),
    "celulas":regiao.size(),"andar":n,"sala":g.salas.has(letra),"rotulo":cel(onde[0].x,onde[0].y,y)}
   if g.salas.has(letra):
    _lamp(Vector3(rect.get_center().x+ORIGEM.x,y+2.9,rect.get_center().y+ORIGEM.z),Color(.98,.80,.49),4.5,.75)
  for seq in g.sequencias("D"): _porta(n,seq)

func _porta(n: int,seq: Dictionary) -> void:
 var g=andares[n]
 var a: Vector2i=seq["inicio"]
 var meio: Vector3
 var lados: Array
 if seq["eixo"]=="x":
  meio=Vector3(a.x+seq["n"]*.5,0,a.y+.5)
  lados=[[Vector2i(a.x,a.y+1),Vector3.FORWARD],[Vector2i(a.x,a.y-1),Vector3.BACK]]
 else:
  meio=Vector3(a.x+.5,0,a.y+seq["n"]*.5)
  lados=[[Vector2i(a.x+1,a.y),Vector3.LEFT],[Vector2i(a.x-1,a.y),Vector3.RIGHT]]
 # Normal aponta para fora da sala (a folha abre para dentro dela).
 var titulo:="Porta"
 var normal: Vector3=lados[1][1]
 for lado in lados:
  var nome: String=ambiente_celula[n].get(lado[0],"")
  if nome!="" and rooms.has(nome) and rooms[nome]["sala"]:
   titulo=nome; normal=lado[1]
   # Na ligação interna, a folha abre para a sala de reuniões.
   if nome!="Sala dos professores": break
 var at:=Vector3(meio.x+ORIGEM.x,n*LEVEL,meio.z+ORIGEM.z)
 var door=load("res://capitulo1/porta_som.gd").new()
 add_child(door)
 door.width=KIT.VAO_PORTA-.06
 door.setup(game,at,normal,titulo)
 door.swing=1.65
 # Folha e travessas com a textura da foto (verde-escura, lisa; round de texturas 30/11).
 var porta_mat: Material=REVESTIMENTO.material("porta_verde")
 for m in door.body.get_children():
  if m is MeshInstance3D and m.mesh is BoxMesh: m.material_override=porta_mat
 doors.append(door)
 sign_at(titulo,at+Vector3.UP*2.6+normal*.13,rad_to_deg(atan2(normal.x,normal.z)))

# --------------------------------------------------------------------------- marcas da história

func _marcas() -> void:
 var postos_por_numero: Dictionary={}
 for n in andares.size():
  var g=andares[n]
  var y:=n*LEVEL
  for v in g.celulas("@"): spawn=cel(v.x,v.y,y)
  for v in g.celulas("*"): ritual_center=cel(v.x,v.y,y)
  for v in g.celulas("+"): ritual_approach=cel(v.x,v.y,y)
  for v in g.celulas("1234567"): postos_por_numero[int(g.ch(v.x,v.y))]=cel(v.x,v.y,y)
  for v in g.celulas("8"): pursuer_post=cel(v.x,v.y,y)
  for v in g.celulas("$"):
   var mesa:=cel(v.x,v.y,y)
   # 17/11: ombros do Miguel corrigidos (clavícula fora do fix_silhouette)
   # encurtaram ~6 cm o alcance do PickUp_Table. A mesa passou de 65 para
   # 50 cm de fundo (carteira escolar): a bolsa continua no centro e Miguel
   # chega 7,5 cm mais perto pelos dois lados (o percurso vem do sul, os
   # testes de animação do norte).
   box(Vector3(1.2,.85,.50),mesa+Vector3.UP*.425,"wood")
   bag_at=mesa+Vector3.UP*1.01
   bag=box(Vector3(.42,.32,.30),bag_at,"dark",false)
   var alca=box(Vector3(.15,.05,.12),bag_at+Vector3(0,.19,0),"metal",false)
   alca.reparent(bag)
  for v in g.celulas("&"): _armario(g,v,y+(REVESTIMENTO.CALCADA_ALTURA if n==0 and REVESTIMENTO.na_calcada(v) else 0.0))
  for v in g.celulas("L"):
   if n==0 and REFEITORIO_LAYOUT.AREA.has_point(v):
    _lamp(cel(v.x,v.y,y+2.9),Color(.86,.90,.78),7.0,1.5)
   else: _lamp(cel(v.x,v.y,y+2.9),Color(.95,.78,.5),6,.7)
  for seq in g.sequencias("G"):
   var a: Vector2i=seq["inicio"]
   var largura: float=seq["n"]
   var eixo_x: bool=seq["eixo"]=="x"
   gate_at=Vector3(a.x+(largura*.5 if eixo_x else .5)+ORIGEM.x,y,a.y+(.5 if eixo_x else largura*.5)+ORIGEM.z)
   gate=_solido(gate_at-Vector3(largura*.5 if eixo_x else .07,0,.07 if eixo_x else largura*.5),gate_at+Vector3(largura*.5 if eixo_x else .07,KIT.GRADE,.07 if eixo_x else largura*.5),"Portao1")
   sign_at("PORTÃO 1",gate_at+Vector3(0,2.7,-.13))
 var numeros: Array=postos_por_numero.keys()
 numeros.sort()
 for k in numeros: postos.append(postos_por_numero[k])
 if not postos.is_empty(): first_cultist=postos[0]
 for nome in ["spawn","ritual_center","ritual_approach","bag_at","gate_at"]:
  if get(nome)==Vector3.ZERO: _aviso("marca ausente no mapa: "+nome)
 # Lâmpada que falha: a mais próxima do portão.
 var melhor:=INF
 for luz in find_children("*","OmniLight3D",true,false):
  var d: float=luz.global_position.distance_to(gate_at)
  if d<melhor: melhor=d; flicker=luz

const ARMARIO_CORPO=preload("res://capitulo1/assets/modelos/armario_esconderijo_corpo.glb")
const ARMARIO_PORTA=preload("res://capitulo1/assets/modelos/armario_esconderijo_porta.glb")
## Armário encostado na parede vizinha, aberto para o lado livre.
## Armário do capítulo com folha móvel; mantém as medidas do modelo anterior.
func locker(at: Vector3,normal: Vector3) -> void:
 var cabinet=Node3D.new(); cabinet.position=at
 cabinet.rotation.y=atan2(normal.x,normal.z); add_child(cabinet)
 for part in [[Vector3(1,2.15,.1),Vector3(0,1.075,-.45)],
  [Vector3(.08,2.15,1),Vector3(-.5,1.075,0)],
  [Vector3(.08,2.15,1),Vector3(.5,1.075,0)],
  [Vector3(1,.08,1),Vector3(0,2.15,0)]]:
  var node=box(part[0],Vector3.ZERO,"metal")
  remove_child(node); cabinet.add_child(node); node.position=part[1]
 var hinge=Node3D.new(); cabinet.add_child(hinge); hinge.position=Vector3(-.5,0,.48)
 for part in [[Vector3(1,.65,.08),Vector3(.5,1.8,0)],
  [Vector3(1,1,.08),Vector3(.5,.5,0)]]:
  var node=box(part[0],Vector3.ZERO,"metal")
  remove_child(node); hinge.add_child(node); node.position=part[1]
 # Visual modelado no Blender (10/11/2026): corpo e porta nas mesmas medidas;
 # as caixas continuam só como colisão (a porta abre pela mesma dobradiça).
 if ARMARIO_CORPO!=null:
  for m in cabinet.find_children("*","MeshInstance3D",true,false): m.visible=false
  cabinet.add_child(ARMARIO_CORPO.instantiate())
  hinge.add_child(ARMARIO_PORTA.instantiate())
 hides.append({"inside":at,"entry":at+normal*.95,"normal":normal,"hinge":hinge,"opened":false})

func set_hide_open(index: int,on: bool,instant:=false) -> void:
 var spot: Dictionary=hides[index]
 if spot.get("opened",false)==on and not instant: return
 spot["opened"]=on
 if not instant and game.sound!=null: game.sound.emit_at("armario_abrir" if on else "armario_fechar",spot["entry"])
 if not spot.has("hinge"): return
 var hinge: Node3D=spot["hinge"]
 for body in hinge.find_children("*","StaticBody3D",true,false): body.collision_layer=0 if on else 1
 if spot.has("tween") and is_instance_valid(spot["tween"]): spot["tween"].kill()
 if instant: hinge.rotation.y=-1.8 if on else 0.0
 else:
  var tween=hinge.create_tween(); spot["tween"]=tween
  tween.tween_property(hinge,"rotation:y",-1.8 if on else 0.0,.22)

func _armario(g,v: Vector2i,y: float) -> void:
 var parede:=Vector2i.ZERO
 for d in DIRECOES:
  if g.e_parede(v.x+d.x,v.y+d.y): parede=d; break
 if parede==Vector2i.ZERO:
  _aviso("armário em %s sem parede ao lado"%v)
  parede=Vector2i(0,-1)
 var normal:=Vector3(-parede.x,0,-parede.y)
 locker(cel(v.x,v.y,y)-normal*.35,normal)

func _lamp(at: Vector3,color: Color,reach: float,energy: float) -> void:
 var bulb=box(Vector3(.6,.06,.16),at,"paper",false)
 # Luminária de verdade (29/11, como as do pátio): calha branca de chapa e tubo aceso.
 # A caixa "bulb" continua sendo o objeto da lâmpada (meta "queimada", pisca).
 var calha:=MeshInstance3D.new(); var cm:=BoxMesh.new(); cm.size=Vector3(1.24,.05,.14); calha.mesh=cm
 var mc:=StandardMaterial3D.new(); mc.albedo_color=Color(.86,.86,.84); mc.metallic=.3; mc.roughness=.45; calha.material_override=mc
 bulb.add_child(calha); calha.position=Vector3(0,.04,0)
 var tubo:=MeshInstance3D.new(); var tm:=CylinderMesh.new(); tm.top_radius=.016; tm.bottom_radius=.016; tm.height=1.18; tubo.mesh=tm
 var mt:=StandardMaterial3D.new(); mt.albedo_color=Color(1,.97,.9); mt.emission_enabled=true; mt.emission=color; mt.emission_energy_multiplier=2.2
 tubo.material_override=mt; tubo.rotation.z=PI*.5; bulb.add_child(tubo); tubo.position=Vector3(0,-.01,0)
 if bulb is MeshInstance3D: bulb.visible=true
 for m in bulb.get_children(): if m is MeshInstance3D and m!=calha and m!=tubo: m.visible=false
 var light=OmniLight3D.new()
 light.position=at-Vector3.UP*.15
 light.light_color=color
 light.omni_range=reach
 light.light_energy=energy
 light.shadow_enabled=false
 add_child(light)
 fixtures.append(bulb)
 lampadas.append({"luz":light,"lampada":bulb,"energia":energy})

## Itens de jogo sobre blocos do mapa (posições em nivel.gd, em células).
func _itens() -> void:
 for item in NIVEL.ITENS:
  var at: Vector3=topo(item[1],item[2])
  pickup(item[0],at+Vector3.UP*.06)

## Topo da superfície de uma célula: bloco baixo, mesa da bolsa ou piso.
func topo(celula: Vector2,andar:=0) -> Vector3:
 var g=andares[andar]
 var s: String=g.ch(int(celula.x),int(celula.y))
 var y:=andar*LEVEL+(KIT.BLOCO if s=="%" else (.85 if s=="$" else (KIT.PALCO if s=="_" else 0.0)))
 if andar==0 and REVESTIMENTO.na_calcada(Vector2i(celula)): y+=REVESTIMENTO.CALCADA_ALTURA
 if andar==0 and REFEITORIO.ativo() and REFEITORIO_LAYOUT.mesa(Vector2i(celula)):
  y=REFEITORIO_LAYOUT.ALTURA_MESA
 return cel(celula.x,celula.y,y)

# --------------------------------------------------------------------------- ritual (elementos de jogo)

func _ritual() -> void:
 preload("res://capitulo1/mapa/patio_ritual.gd").montar(self)

func sign_at(text: String,at: Vector3,yaw:=0.0) -> void:
 var label=Label3D.new()
 label.text=text
 label.position=at
 label.rotation_degrees.y=yaw
 label.font=load("res://prototipo/interface.ttf")
 label.font_size=32
 label.pixel_size=.005
 label.outline_size=2
 label.modulate=Color(.92,.92,.86)
 label.double_sided=false
 var normal=Vector3(sin(deg_to_rad(yaw)),0,cos(deg_to_rad(yaw)))
 var largura: float=label.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x
 label.pixel_size=minf(label.pixel_size,3.4/maxf(largura,1.0))
 var plate=box(Vector3(maxf(.8,largura*label.pixel_size+.20),.32,.025),at-normal*.018,"metal",false)
 plate.get_child(0).material_override=REVESTIMENTO.material("porta_verde")
 plate.rotation_degrees.y=yaw
 add_child(label)

func open_exit() -> void:
 pass # Saída por transposição do portão, não abrindo-o.

func reset_exit() -> void:
 gate.collision_layer=1

func update(dt: float,time: float) -> void:
 super.update(dt,time)
 if hawk: hawk.rotation.y=.12*sin(time*.7)
 if flicker:
  var n=sin(time*13.1)+sin(time*7.3+1.7)+sin(time*2.9)
  flicker.light_energy=0.0 if n>2.1 else .9
 for l in lampadas_falhando:
  var f: float=l["fase"]
  var n2=sin(time*11.7+f)+sin(time*5.3+f*1.9)+sin(time*1.7+f*.4)
  var luz: OmniLight3D=l["luz"]
  luz.light_energy=0.0 if n2>1.55 else (l["energia"]*(.35 if n2>1.1 else 1.0))

## Palco do refeitório (Felipe, 09/11/2026): bloco de ~1,40 m com uma
## escadinha atrás. Degraus na faixa de trás (linha mais ao norte do palco),
## subindo de oeste para leste; colisão em rampa por baixo (a cápsula sobe).
var palco_topo:=Vector3.ZERO
func _escadinha_palco() -> void:
 var g=andares[0]
 var celulas: Array=g.celulas("_")
 if celulas.is_empty(): return
 var tras:=999; var c0:=999
 var lo:=Vector2i(999,999); var hi:=Vector2i(-1,-1)
 for v in celulas:
  tras=mini(tras,v.y)
  lo=Vector2i(mini(lo.x,v.x),mini(lo.y,v.y)); hi=Vector2i(maxi(hi.x,v.x),maxi(hi.y,v.y))
 for v in celulas: if v.y==tras: c0=mini(c0,v.x)
 palco_topo=Vector3((lo.x+hi.x+1)*.5+ORIGEM.x,KIT.PALCO,(lo.y+hi.y+1)*.5+ORIGEM.z)
 var n:=5
 for k in n:
  var altura: float=KIT.PALCO*float(k+1)/float(n+1)
  var c: int=c0-n+k
  var a:=Vector3(c+ORIGEM.x,0,tras+ORIGEM.z)
  var visual=box(Vector3(1,altura,1),a+Vector3(.5,altura*.5,.5),"tile",false)
  visual.visible=not REFEITORIO.ativo()
 # Rampa de colisão: do chão (c0-n) até o topo (c0), na largura da faixa.
 var x0: float=c0-n+ORIGEM.x; var x1: float=c0+ORIGEM.x
 var comp:=Vector2(x1-x0,KIT.PALCO).length()
 var rampa:=StaticBody3D.new(); rampa.name="RampaPalco"; rampa.collision_layer=1; rampa.collision_mask=2
 var cs:=CollisionShape3D.new(); var b:=BoxShape3D.new(); b.size=Vector3(comp,.1,.9); cs.shape=b; rampa.add_child(cs)
 add_child(rampa)
 rampa.position=Vector3((x0+x1)*.5,KIT.PALCO*.5-.05,tras+.5+ORIGEM.z)
 rampa.rotation.z=atan2(KIT.PALCO,x1-x0)
