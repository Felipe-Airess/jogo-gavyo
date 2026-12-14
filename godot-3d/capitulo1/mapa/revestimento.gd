extends RefCounted
## Revestimento das paredes por ambiente (decisões de Felipe, 09/11/2026):
##  - salas de aula: azulejo branco até meia parede, reboco branco acima;
##  - cozinha, estoque e banheiros: azulejo branco até o teto;
##  - corredores e áreas cobertas de circulação: verde (barrado mais escuro);
##  - demais salas (laboratórios, secretaria, biblioteca…): reboco branco;
##  - fachadas a céu aberto: pintura clara de concreto.
##  - pátio de química e corredor da escada (foto do Felipe, 29/11): azulejo branco
##    até 1,5 m e verde acima;
##  - caixa da escada (foto escada-2andar): azulejo branco do chão ao telhado.
## Cada célula de piso cola uma face fina na parede vizinha (1 cm à frente),
## só do lado daquele ambiente. Tudo é mesclado por região de 16 m e material,
## como o resto do mapa (poucos desenhos por quadro).
## Estilo low poly retrô: texturas pequenas (32 px/m) com filtro nearest.

const KIT=preload("res://capitulo1/mapa/kit.gd")
const AFASTAR:=.112           # meia espessura da parede + 1 cm
const MEIA_AZULEJO:=1.6        # altura do azulejo nas salas de aula
const AZULEJO_PATIO:=1.5       # azulejo branco do pátio de química (foto)


static var _mats: Dictionary={}

## Tipo de acabamento. Salas (com porta) pelo nome; o resto pelo piso, porque
## o nome das áreas abertas se espalha pelos vãos e não é confiável.
static func tipo(nome: String,piso: String,sala: bool) -> String:
 if sala:
  if nome in ["Cozinha","Estoque da cozinha","Laboratório de química","Laboratório de hardware"] or nome.begins_with("Banheiro"): return "azulejo_todo"
  if nome.substr(0,1).is_valid_int() or nome=="Informática 1": return "aula"
  return "reboco"
 if nome in ["Pátio de química","Corredor da escada"]: return "azulejo_verde"
 return "fachada" if piso in [",",":"] else "corredor"

## Texturas pelas fotos da escola (29/11): 60 px por metro, padrão forte o bastante
## para sobreviver ao filtro de baixa resolução do jogo.
const FOTO:=["azulejo","piso_foto","verde_patio","telha","degrau_azulejo",
 "concreto_aspero","concreto_liso","reboco_branco","granilite","forro_pvc","forro_branco",
 "passarela_verde","areia","mato","porta_verde","quadra"]

## Texturas feitas no Blender pelas fotos (arte/texturas/escola-20261129/gerar_texturas.py):
## cor (sRGB), relevo (normal OpenGL), aspereza e sombra de canto (AO). [arquivo, metros por repetição]
const TEXTURAS:="res://capitulo1/assets/texturas/escola/"
const ARQUIVO_FOTO:={"azulejo":["azulejo",1.0],"piso_foto":["piso",.9],"degrau_azulejo":["piso",.9],
 "verde_patio":["verde",1.0],"telha":["telha",1.0],
 # Round de texturas (30/11): concreto, areia e mato repetem a cada 2 m (manchas grandes).
 "concreto_aspero":["concreto_aspero",2.0],"concreto_liso":["concreto_liso",1.0],"reboco_branco":["reboco_branco",1.0],
 "granilite":["granilite",.4],"forro_pvc":["forro_pvc",1.0],"forro_branco":["forro_branco",1.0],
 "passarela_verde":["passarela_verde",1.0],"areia":["areia",2.0],"mato":["mato",2.0],"porta_verde":["porta_verde",1.0],
 "quadra":["quadra",1.0]}
## A quadra é uma imagem só esticada sobre a área dela (colunas 5–28, linhas 15–54 = 24 × 40 m),
## no mundo de x −48 a −24 e z −21 a 19 (ORIGEM −53, 0, −36).
const QUADRA_MUNDO:=Rect2(-48.0,-21.0,24.0,40.0)

static func material(nome: String) -> StandardMaterial3D:
 if _mats.has(nome): return _mats[nome]
 if nome in FOTO:
  var a: Array=ARQUIVO_FOTO[nome]
  var base: String=TEXTURAS+a[0]
  var mf:=StandardMaterial3D.new()
  mf.resource_name="foto_"+nome
  mf.albedo_texture=load(base+"_cor.png")
  mf.normal_enabled=true; mf.normal_texture=load(base+"_normal.png"); mf.normal_scale=1.0
  mf.roughness_texture=load(base+"_aspereza.png"); mf.roughness=1.0
  mf.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
  mf.ao_enabled=true; mf.ao_texture=load(base+"_ao.png"); mf.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED; mf.ao_light_affect=.35
  mf.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  var esc: float=1.0/float(a[1])
  mf.uv1_scale=Vector3(esc,esc,esc)
  if nome=="quadra":
   mf.uv1_scale=Vector3(1.0/QUADRA_MUNDO.size.x,1.0/QUADRA_MUNDO.size.y,1.0)
   mf.uv1_offset=Vector3(-QUADRA_MUNDO.position.x/QUADRA_MUNDO.size.x,-QUADRA_MUNDO.position.y/QUADRA_MUNDO.size.y,0.0)
  mf.cull_mode=BaseMaterial3D.CULL_DISABLED
  # Porta: folha (caixa) e batente (peça do kit) não têm UV em metros — projeta pelo mundo (30/11).
  if nome=="degrau_azulejo" or nome=="porta_verde": mf.uv1_triplanar=true; mf.uv1_world_triplanar=true
  _mats[nome]=mf
  return mf
 var img:=Image.create(32,32,false,Image.FORMAT_RGB8)
 for y in 32:
  for x in 32:
   # Ruído fino de hash (sem padrão quadriculado visível).
   var hsh:=posmod((x*73856093)^(y*19349663),1000)
   var ruido:=float(hsh)/1000.0
   var c: Color
   match nome:
    "azulejo":
     # Azulejo 15 cm (≈5 px): rejunte cinza claro.
     var rejunte:=(x%5==0) or (y%5==0)
     c=Color(.78,.79,.78) if rejunte else Color(.90,.91,.89)*(.97+ruido*.03)
    "madeira":
     # Veio da madeira ao longo de X, nós escuros raros.
     var veio:=sin(float(y)*1.7+sin(float(x)*.21)*2.0)*.5+.5
     c=Color(.40,.27,.17)*(.80+veio*.18+ruido*.06)
   img.set_pixel(x,y,c)
 var m:=StandardMaterial3D.new()
 m.resource_name="revestimento_"+nome
 m.albedo_texture=ImageTexture.create_from_image(img)
 m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
 m.roughness=.9 if nome!="azulejo" else .55
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 _mats[nome]=m
 return m

## Faixas (material, altura inicial, altura final) para um tipo e altura de parede.
## Round de texturas C4 (Felipe, 30/11): tudo pelas fotos; sem barrado verde-escuro, sem rodapé.
##  - corredores e fachadas a céu aberto ("verde como os corredores"): azulejo 1,5 m + verde;
##  - salas de aula: azulejo 1,6 m + parede branca; demais salas: parede branca.
static func faixas(t: String,altura: float) -> Array:
 match t:
  "aula": return [["azulejo",0.0,minf(MEIA_AZULEJO,altura)],["reboco_branco",MEIA_AZULEJO,altura]]
  "azulejo_todo": return [["azulejo",0.0,altura]]
  "muro": return [["verde_patio",0.0,altura]]
  "azulejo_verde","corredor","fachada": return [["azulejo",0.0,minf(AZULEJO_PATIO,altura)],["verde_patio",AZULEJO_PATIO,altura]]
 return [["reboco_branco",0.0,altura]]

## Monta o revestimento da escola dentro de "pai" (o visual mesclado).
static func montar(escola: Node3D,pai: Node3D) -> int:
 _escola_luar=escola._luar
 var grupos: Dictionary={}
 var feitos: Dictionary={}
 var dirs:=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
 for n in escola.andares.size():
  var g=escola.andares[n]
  var y0: float=n*KIT.ALTURA
  for r in g.altura:
   for c in g.largura:
    if g.e_vazio(c,r) or g.e_parede(c,r): continue
    # Caixa da escada (lances e patamar): azulejo do chão até o telhado, nos dois andares.
    var caixa_escada: bool=n==0 and (g.e_escada(c,r) or escola.escada_caixa.has_point(Vector2i(c,r)))
    if g.e_escada(c,r) and not caixa_escada: continue
    var nome: String=escola.ambiente_celula[n].get(Vector2i(c,r),"")
    if nome=="Materiais de esportes" and escola.DEPOSITO.ativo(): continue
    var sala: bool=escola.rooms.has(nome) and escola.rooms[nome]["sala"]
    var t:=tipo(nome,g.piso(c,r),sala)
    if caixa_escada: t="azulejo_todo"
    # Face de parede a céu aberto recebe o luar (30/11); por dentro e sob cobertura, não.
    var externo: bool=n==0 and not caixa_escada and escola.ceu_aberto(escola.cel(c,r,0.0)+Vector3.UP*.5)
    for d in dirs:
     var w: Vector2i=Vector2i(c,r)+d
     var s: String=g.ch(w.x,w.y)
     if s in VERGAS and s!="":
      _abertura(escola,g,grupos,feitos,w,d,s,t,y0,externo)
      continue
     if s!="#" and s!="-": continue
     var altura: float=KIT.ALTURA if s=="#" else KIT.MEIA
     if caixa_escada and s=="#": altura=KIT.ALTURA*2.0
     # Centro da face: no eixo da parede, recuado para o lado desta célula.
     var centro: Vector3=escola.cel(w.x,w.y,y0)-Vector3(d.x,0,d.y)*AFASTAR
     if escola.REFEITORIO.ativo() and escola.REFEITORIO.dentro(centro+Vector3.UP): continue
     var normal:=-Vector3(d.x,0,d.y)
     var ao_longo:=Vector3(absf(d.y),0,absf(d.x))
     var bloco:=Vector2i(floori(centro.x/16.0),floori(centro.z/16.0))
     # A face só vai até onde a parede existe: sem braço para um lado, a parede
     # (20 cm) acaba no meio da célula, e a face de 1 m saltava como um pilar (29/11).
     var bracos: Array=g.bracos(w.x,w.y)
     var passo:=Vector2i(int(ao_longo.x),int(ao_longo.z))
     var a0: float=-.5 if -passo in bracos else -AFASTAR
     var a1: float=.5 if passo in bracos else AFASTAR
     # Muro em volta da escola (foto quadra-2, 30/11): face de fora com o vazio atrás = verde liso.
     var tf: String=t
     if t=="fachada" and g.e_vazio(w.x+d.x,w.y+d.y): tf="muro"
     for f in faixas(tf,altura):
      if f[2]<=f[1]: continue
      _face(_grupo(grupos,bloco,f[0],externo),centro,ao_longo,normal,f[1],f[2],a0,a1)
 _pisos(escola,grupos)
 _piso_e_telha(escola,grupos)
 _forros(escola,grupos)
 _colunas(escola,grupos)
 for chave in grupos:
  var mi:=MeshInstance3D.new(); mi.mesh=grupos[chave].commit(); mi.name="Rev_%s"%str(chave[1])
  # Camada da luz certa: o luar só pega o que está a céu aberto (pisos: chave[3];
  # paredes de fora: chave com 3 itens; o resto fica na interna).
  var fora: bool=chave[3] if chave.size()==4 else chave.size()==3
  mi.layers=escola.CAMADA_EXTERNA if fora else escola.CAMADA_INTERNA
  pai.add_child(mi)
 return grupos.size()

## Vãos (abertura de baixo, de cima) por tipo: porta, vão aberto, janela, passa-prato.
const VERGAS:={"D":[0.0,KIT.VERGA_PORTA],"O":[0.0,KIT.VERGA_VAO],"W":[KIT.PEITORIL,KIT.VERGA_VAO],"P":[KIT.PEITORIL,KIT.VERGA_PORTA]}

static func _mat_em(t: String,h: float) -> String:
 for f in faixas(t,KIT.ALTURA):
  if h>=f[1]-.001 and h<=f[2]+.001: return f[0]
 return "reboco_branco"

## Revestimento das aberturas (29/11): a parede acima do vão (verga) e abaixo da janela
## (peitoril) continua o acabamento do ambiente; a face de baixo da verga, o topo do peitoril
## e as laterais do vão (ombreiras) também. Portas guardam o batente do kit nas laterais.
static func _abertura(escola: Node3D,g,grupos: Dictionary,feitos: Dictionary,w: Vector2i,d: Vector2i,s: String,t: String,y0: float,externo:=false) -> void:
 var lo: float=VERGAS[s][0]; var hi: float=VERGAS[s][1]
 var eixo_parede: Vector3=escola.cel(w.x,w.y,y0)
 var centro: Vector3=eixo_parede-Vector3(d.x,0,d.y)*AFASTAR
 var normal:=-Vector3(d.x,0,d.y)
 var ao_longo:=Vector3(absf(d.y),0,absf(d.x))
 var travessa:=Vector3(absf(d.x),0,absf(d.y))
 var bloco:=Vector2i(floori(centro.x/16.0),floori(centro.z/16.0))
 for f in faixas(t,KIT.ALTURA):
  for faixa in [[f[1],minf(f[2],lo)],[maxf(f[1],hi),f[2]]]:
   if faixa[1]-faixa[0]>.001: _face(_grupo(grupos,bloco,f[0],externo),centro,ao_longo,normal,faixa[0],faixa[1])
 # Sofito (de baixo da verga) e topo do peitoril: um só por célula de abertura.
 if not feitos.has([w,"sofito"]):
  feitos[[w,"sofito"]]=true
  _horizontal(_grupo(grupos,bloco,_mat_em(t,hi-.01)),eixo_parede+Vector3.UP*(hi-.004),ao_longo,1.0,travessa,AFASTAR*2.0,Vector3.DOWN)
  if lo>0: _horizontal(_grupo(grupos,bloco,_mat_em(t,lo+.01)),eixo_parede+Vector3.UP*(lo+.004),ao_longo,1.0,travessa,AFASTAR*2.0,Vector3.UP)
 if s=="D": return
 # Ombreiras: nas pontas do vão em que a sequência encosta numa parede.
 for lado in [-1,1]:
  var viz: Vector2i=w+Vector2i(int(ao_longo.x),int(ao_longo.z))*int(lado)
  if g.ch(viz.x,viz.y)!="#" or feitos.has([w,lado]): continue
  feitos[[w,lado]]=true
  var plano: Vector3=eixo_parede+ao_longo*(.5*lado-.004*lado)
  for f in faixas(t,KIT.ALTURA):
   var h0: float=maxf(f[1],lo); var h1: float=minf(f[2],hi)
   if h1-h0>.001: _vertical(_grupo(grupos,bloco,f[0]),plano,travessa,AFASTAR*2.0,-ao_longo*lado,h0,h1)

## Retângulo vertical de largura qualquer ao longo de "eixo", virado para "normal".
static func _vertical(st: SurfaceTool,centro: Vector3,eixo: Vector3,largura: float,normal: Vector3,h0: float,h1: float) -> void:
 var a:=centro-eixo*largura*.5; var b:=centro+eixo*largura*.5
 var v:=[a+Vector3.UP*h0,b+Vector3.UP*h0,b+Vector3.UP*h1,a+Vector3.UP*h1]
 var u0:=(a.x+a.z)
 var uv:=[Vector2(u0,-h0),Vector2(u0+largura,-h0),Vector2(u0+largura,-h1),Vector2(u0,-h1)]
 var ordem:=[0,1,2,0,2,3]
 if eixo.cross(Vector3.UP).dot(normal)<0: ordem=[0,2,1,0,3,2]
 for i in ordem:
  st.set_normal(normal); st.set_uv(uv[i]); st.add_vertex(v[i])

## Retângulo horizontal (eixo1 × eixo2) virado para cima ou para baixo, UV em metros.
static func _horizontal(st: SurfaceTool,centro: Vector3,e1: Vector3,l1: float,e2: Vector3,l2: float,normal: Vector3) -> void:
 var a:=e1*l1*.5; var b:=e2*l2*.5
 var v:=[centro-a-b,centro+a-b,centro+a+b,centro-a+b]
 var ordem:=[0,1,2,0,2,3]
 if e1.cross(e2).dot(normal)<0: ordem=[0,2,1,0,3,2]
 for i in ordem:
  st.set_normal(normal); st.set_uv(Vector2(v[i].x,v[i].z)); st.add_vertex(v[i])

## Etapa 3 (29/11, docs/mapa-definitivo-20261129.md): o piso do térreo é gerado aqui, célula
## por célula, e vai até a FACE da parede (a parede tem 20 cm no meio de uma célula de 1 m).
## As placas do kit no térreo saem da malha mesclada (escola_grade._mesclar_visual), menos onde
## há arte própria (refeitório, depósito) e na caixa da escada.
const ABERTURAS:="DOG"         # vãos por onde se anda: têm piso
const PISO_KIT:={".":"azulejo",",":"cimento",";":"cimento",":":"quadra","_":"azulejo"}
## Round de texturas (30/11): piso pela foto, por tipo de célula. "," = a céu aberto (pátio, corredor
## aberto, rampa, entrada): concreto áspero; ";" = coberto (passagem do portão 1): concreto mais liso;
## "." = dentro das salas: granilite.
## Calçada elevada (Felipe, 30/11): corredor aberto da 2 Contabilidade/2 Enfermagem, 2 m junto às
## salas (colunas 38–39, linhas 15–39), 15 cm acima, piso de azulejo. Colisão e rampinhas: escola_grade._calcadas().
const CALCADA_ALTURA:=.15
const CALCADAS:=[Rect2i(38,15,2,25)]
static func na_calcada(v: Vector2i) -> bool:
 for r in CALCADAS: if r.has_point(v): return true
 return false

const PISO_FOTO:={",":"concreto_aspero",";":"concreto_liso",".":"granilite",":":"quadra"}
## Entrada (fotos entrada-7/8, planta aprovada): mato à esquerda da passarela (colunas ≤ 76),
## passarela verde (77–80, do portão 1 à fachada), areia dos carros à direita (≥ 81).
static func chao_da_entrada(coluna: int) -> String:
 if coluna<=76: return "mato"
 return "passarela_verde" if coluna<=80 else "areia"
## Piso das salas (Felipe, 30/11): granilite em todas, menos estas duas, de azulejo.
const SALAS_AZULEJO:=["2 Contabilidade","2 Enfermagem","Laboratório de hardware"]
## Azulejo (Felipe, 30/11): as duas salas acima, banheiros, cozinha e o corredor de cima.
static func piso_azulejo(nome: String,andar: int) -> bool:
 if nome in SALAS_AZULEJO or nome.begins_with("Banheiro") or nome in ["Cozinha","Estoque da cozinha"]: return true
 return andar==1 and nome=="Corredor superior"
static func piso_proprio(escola: Node3D,c: int,r: int,andar:=0) -> bool:
 var g=escola.andares[andar]
 if g.e_vazio(c,r): return false
 if andar==0 and escola.escada_caixa.has_point(Vector2i(c,r)): return false
 var p: Vector3=escola.cel(c,r,andar*escola.LEVEL)+Vector3.UP*.5
 if escola.REFEITORIO.ativo() and escola.REFEITORIO.dentro(p): return false
 if escola.DEPOSITO.ativo() and escola.DEPOSITO.dentro(p): return false
 return true

static func _pisos(escola: Node3D,grupos: Dictionary) -> void:
 # 30/11: os dois andares (o de cima: salas em granilite, corredor em azulejo).
 for andar in escola.andares.size(): _pisos_do_andar(escola,grupos,andar)

static func _pisos_do_andar(escola: Node3D,grupos: Dictionary,andar: int) -> void:
 var g=escola.andares[andar]
 var y0: float=andar*escola.LEVEL
 var dirs:=[Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]
 for r in g.altura:
  for c in g.largura:
   if not piso_proprio(escola,c,r,andar): continue
   var s: String=g.ch(c,r)
   if g.e_parede(c,r) and not s in ABERTURAS: continue
   var v:=Vector2i(c,r)
   var centro: Vector3=escola.cel(c,r,y0)
   var bloco:=Vector2i(floori(centro.x/16.0),floori(centro.z/16.0))
   var externo: bool=escola.ceu_aberto(centro+Vector3.UP*.5)
   # Vão/porta: o piso é o do lado de fora da sala (corredor/área), como uma soleira.
   var ref:=v
   if g.e_parede(c,r):
    for d in dirs:
     var n: Vector2i=v+Vector2i(d)
     if g.e_parede(n.x,n.y) or g.e_vazio(n.x,n.y): continue
     var amb: String=escola.ambiente_celula[andar].get(n,"")
     ref=n
     if not (escola.rooms.has(amb) and escola.rooms[amb]["sala"]): break
   var nome: String
   var mat: Material
   var amb_ref: String=escola.ambiente_celula[andar].get(ref,"")
   if amb_ref in AREA_FOTO or piso_azulejo(amb_ref,andar): nome="piso_foto"
   elif amb_ref.begins_with("Entrada"): nome=chao_da_entrada(ref.x)
   else: nome=PISO_FOTO.get(g.piso(ref.x,ref.y),"")
   if nome!="": mat=material(nome)
   else: nome="kit_"+String(PISO_KIT.get(g.piso(ref.x,ref.y),"cimento")); mat=KIT.material(nome.substr(4))
   if externo: mat=escola._luar(mat)
   elif nome=="quadra":
    # Luar indireto sob a cobertura, mais fraco que no pátio aberto.
    if not _mats.has("quadra_coberta"):
     var coberta: StandardMaterial3D=mat.duplicate()
     coberta.emission_enabled=true
     coberta.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
     coberta.emission=Color(.28,.34,.48)
     coberta.emission_texture=coberta.albedo_texture
     _mats["quadra_coberta"]=coberta
    mat=_mats["quadra_coberta"]
   # Calçada (Felipe, 30/11): 15 cm acima, azulejo, com a borda (espelho) onde não encosta em parede.
   var calcada: bool=andar==0 and na_calcada(v)
   if calcada: nome="piso_foto"; mat=material(nome)
   var chave=[bloco,nome,"piso",externo]
   if not grupos.has(chave):
    var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); grupos[chave]=st
   # Até a face da parede vizinha (não entra em vão, que tem piso próprio).
   var e: Array=[]
   for d in dirs:
    var n: String=g.ch(c+d.x,r+d.y)
    e.append(.5-AFASTAR if g.e_parede(c+d.x,r+d.y) and not n in ABERTURAS else 0.0)
   _retangulo(grupos[chave],centro+Vector3.UP*(.006+(CALCADA_ALTURA if calcada else 0.0)),-.5-e[0],.5+e[1],-.5-e[2],.5+e[3])
   if calcada:
    for d in dirs:
     var n: Vector2i=v+Vector2i(d)
     if na_calcada(n): continue
     if g.e_parede(n.x,n.y) and not g.ch(n.x,n.y) in ABERTURAS: continue
     var borda: Vector3=centro+Vector3(d.x,0,d.y)*.5
     _vertical(grupos[chave],borda,Vector3(absf(d.y),0,absf(d.x)),1.0,Vector3(d.x,0,d.y),0.0,CALCADA_ALTURA+.006)

static func _retangulo(st: SurfaceTool,centro: Vector3,x0: float,x1: float,z0: float,z1: float) -> void:
 var v:=[centro+Vector3(x0,0,z0),centro+Vector3(x1,0,z0),centro+Vector3(x1,0,z1),centro+Vector3(x0,0,z1)]
 # Ordem horária vista de cima (frente do triângulo no Godot); conferido na captura 29/11.
 for i in [0,1,2,0,2,3]:
  st.set_normal(Vector3.UP); st.set_uv(Vector2(v[i].x,v[i].z)); st.add_vertex(v[i])

## Área refeita pelas fotos (29/11): piso branco de 30 cm e forro de telha à vista
## no pátio de química, no corredor da escada e na caixa da escada.
const AREA_FOTO:=["Pátio de química","Corredor da escada"]

## C5 tetos (Felipe, 30/11): forro de PVC nas 4 salas do lado do pátio de química, forro branco
## liso nas outras salas, telhado à vista nos corredores cobertos (sob telhado). O forro fica 1 cm
## abaixo da laje/placa do kit (que continua por cima, escondida). Quadra (":") e área nova
## (pátio de química, corredor e caixa da escada) ficam como estão.
const FORRO_PVC:=["3 Informática","2 Informática","3 Contabilidade","3 Enfermagem"]
static func _forros(escola: Node3D,grupos: Dictionary) -> void:
 var dirs:=[Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]
 for andar in escola.andares.size():
  var g=escola.andares[andar]
  var telhado: Dictionary=escola.telhado_celulas[andar]
  for r in g.altura:
   for c in g.largura:
    var v:=Vector2i(c,r)
    if g.e_vazio(c,r) or g.e_parede(c,r) or g.e_escada(c,r): continue
    if not piso_proprio(escola,c,r,andar): continue
    var nome: String=escola.ambiente_celula[andar].get(v,"")
    if andar==0 and (nome in AREA_FOTO or escola.escada_caixa.grow(1).has_point(v)): continue
    if andar==0 and escola._cobertura(g,c,r) in ["",":"]: continue     # céu aberto ou quadra
    # Altura: sob a placa do andar de cima ou sob o telhado deste andar.
    var y_teto:=-1.0
    var sob_telhado:=false
    if andar==0 and not escola.andares[1].e_vazio(c,r): y_teto=escola.LEVEL-.11
    elif telhado.has(v): y_teto=andar*escola.LEVEL+KIT.ALTURA-.16; sob_telhado=true
    if y_teto<0: continue
    var sala: bool=escola.rooms.has(nome) and escola.rooms[nome]["sala"]
    var centro: Vector3=escola.cel(c,r,0.0)
    var bloco:=Vector2i(floori(centro.x/16.0),floori(centro.z/16.0))
    var e: Array=[]
    for d in dirs: e.append(.5-AFASTAR if g.e_parede(c+d.x,r+d.y) else 0.0)
    if not sala and sob_telhado:
     _telhado(grupos,bloco,centro,y_teto,-.5-e[0],.5+e[1],-.5-e[2],.5+e[3])
     continue
    var mat: String="forro_pvc" if nome in FORRO_PVC else "forro_branco"
    _retangulo_baixo(_grupo(grupos,bloco,mat),centro+Vector3.UP*y_teto,-.5-e[0],.5+e[1],-.5-e[2],.5+e[3])

## Colunas soltas (Felipe, 30/11; pilares da foto refeitorio-colunas): 40 × 40 cm, azulejo até
## 1,5 m e verde acima. As do refeitório vêm do modelo dele. A peça do kit sai do mesclado.
const COLUNA_MEIA:=.2
static func coluna_propria(escola: Node3D,c: int,r: int,andar: int) -> bool:
 if not escola.andares[andar].ch(c,r)=="C": return false
 var p: Vector3=escola.cel(c,r,andar*escola.LEVEL)+Vector3.UP*.5
 return not (escola.REFEITORIO.ativo() and escola.REFEITORIO.dentro(p))
static func _colunas(escola: Node3D,grupos: Dictionary) -> void:
 for andar in escola.andares.size():
  var g=escola.andares[andar]
  for v in g.celulas("C"):
   if not coluna_propria(escola,v.x,v.y,andar): continue
   var centro: Vector3=escola.cel(v.x,v.y,andar*escola.LEVEL)
   var bloco:=Vector2i(floori(centro.x/16.0),floori(centro.z/16.0))
   var externo: bool=andar==0 and escola.ceu_aberto(centro+Vector3.UP*.5)
   for d in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
    var eixo:=Vector3(absf(d.z),0,absf(d.x))
    for f in faixas("fachada",KIT.ALTURA):
     _vertical(_grupo(grupos,bloco,f[0],externo),centro+d*COLUNA_MEIA,eixo,COLUNA_MEIA*2.0,d,f[1],f[2])

## Retângulo horizontal virado para baixo (forro visto de dentro), UV em metros.
static func _retangulo_baixo(st: SurfaceTool,centro: Vector3,x0: float,x1: float,z0: float,z1: float) -> void:
 var v:=[centro+Vector3(x0,0,z0),centro+Vector3(x1,0,z0),centro+Vector3(x1,0,z1),centro+Vector3(x0,0,z1)]
 for i in [0,2,1,0,3,2]:
  st.set_normal(Vector3.DOWN); st.set_uv(Vector2(v[i].x,v[i].z)); st.add_vertex(v[i])
static func _piso_e_telha(escola: Node3D,grupos: Dictionary) -> void:
 var g=escola.andares[0]; var u=escola.andares[1]
 var baixo: Dictionary=escola.telhado_celulas[0]; var alto: Dictionary=escola.telhado_celulas[1]
 for r in g.altura:
  for c in g.largura:
   var v:=Vector2i(c,r)
   var na_caixa: bool=escola.escada_caixa.grow(1).has_point(v) and not g.e_parede(c,r)
   if not na_caixa and not (escola.ambiente_celula[0].get(v,"") in AREA_FOTO): continue
   if g.e_vazio(c,r) or g.e_parede(c,r): continue
   var centro: Vector3=escola.cel(c,r,0.0)
   var bloco:=Vector2i(floori(centro.x/16.0),floori(centro.z/16.0))
   # (o piso agora vem de _pisos, até a face da parede)
   # Forro: só onde a cobertura é telhado (sem andar de cima por cima).
   var y_teto:=-1.0
   if baixo.has(v): y_teto=KIT.ALTURA-.16
   elif alto.has(v) and u.e_vazio(c,r): y_teto=KIT.ALTURA*2.0-.16
   if y_teto<=0: continue
   # Ao lado de parede, a telha vai até a face dela: senão a borda da laje do kit
   # (40 cm entre a célula e a parede) aparecia como faixa clara sob a lâmpada (29/11).
   var ext: Array=[]
   for d in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]:
    ext.append(.5-AFASTAR if g.e_parede(c+d.x,r+d.y) else 0.0)
   _telhado(grupos,bloco,centro,y_teto,-.5-ext[0],.5+ext[1],-.5-ext[2],.5+ext[3])

## Telhado à vista em geometria (29/11): telha colonial ondulada (5 bicas por metro, alinhadas
## com a textura), ripas cruzando a cada 33 cm e um caibro por metro, de madeira.
## x0..x1 e z0..z1: extensão em relação ao centro da célula (padrão: a célula toda).
const TELHA_FUNDO:=.05
static func _telhado(grupos: Dictionary,bloco: Vector2i,centro: Vector3,y_teto: float,x0:=-.5,x1:=.5,z0:=-.5,z1:=.5) -> void:
 var st: SurfaceTool=_grupo(grupos,bloco,"telha")
 var n:=ceili((x1-x0)*20.0-.001)
 for i in n:
  var xa:=lerpf(x0,x1,float(i)/n); var xb:=lerpf(x0,x1,float(i+1)/n)
  var pa:=_onda(xa); var pb:=_onda(xb)
  var na:=Vector3(-_onda_d(xa),-1,0).normalized(); var nb:=Vector3(-_onda_d(xb),-1,0).normalized()
  var v:=[centro+Vector3(xa,y_teto-pa,z0),centro+Vector3(xb,y_teto-pb,z0),centro+Vector3(xb,y_teto-pb,z1),centro+Vector3(xa,y_teto-pa,z1)]
  var ns:=[na,nb,nb,na]
  for k in [0,1,2,0,2,3]:
   st.set_normal(ns[k]); st.set_uv(Vector2(v[k].x,v[k].z)); st.add_vertex(v[k])
 var madeira: SurfaceTool=_grupo(grupos,bloco,"madeira")
 # Ripas no meio de cada fiada (cobrem a faixa escura da textura), abaixo da telha.
 var base: float=floorf(centro.z)
 for k in range(-2,6):
  var z: float=base+(float(k)+.5)/3.0
  if z-centro.z<z0 or z-centro.z>z1: continue
  _caixa(madeira,Vector3(centro.x+(x0+x1)*.5,y_teto-TELHA_FUNDO-.015,z),Vector3(x1-x0,.025,.045))
 _caixa(madeira,Vector3(centro.x,y_teto-TELHA_FUNDO-.065,centro.z+(z0+z1)*.5),Vector3(.07,.075,z1-z0))

static func _onda(x: float) -> float:
 return TELHA_FUNDO*absf(sin(5.0*PI*(x+.5)))
static func _onda_d(x: float) -> float:
 var a:=5.0*PI*(x+.5)
 return TELHA_FUNDO*5.0*PI*cos(a)*signf(sin(a))

## Caixa fechada (6 faces) no SurfaceTool, UV em metros.
static func _caixa(st: SurfaceTool,c: Vector3,t: Vector3) -> void:
 var h:=t*.5
 for f in [[Vector3.RIGHT,Vector3.FORWARD,Vector3.UP],[Vector3.LEFT,Vector3.BACK,Vector3.UP],[Vector3.UP,Vector3.RIGHT,Vector3.BACK],
   [Vector3.DOWN,Vector3.RIGHT,Vector3.FORWARD],[Vector3.BACK,Vector3.RIGHT,Vector3.UP],[Vector3.FORWARD,Vector3.LEFT,Vector3.UP]]:
  var n: Vector3=f[0]; var u: Vector3=f[1]; var w: Vector3=f[2]
  var o:=c+n*h.abs()
  var hu:=(u*h).length(); var hw:=(w*h).length()
  var v:=[o-u*hu-w*hw,o+u*hu-w*hw,o+u*hu+w*hw,o-u*hu+w*hw]
  var ordem:=[0,1,2,0,2,3]
  if u.cross(w).dot(n)<0: ordem=[0,2,1,0,3,2]
  for i in ordem:
   st.set_normal(n); st.set_uv(Vector2(v[i].x+v[i].y,v[i].z+v[i].y)); st.add_vertex(v[i])

## externo: face a céu aberto (luar); vai para a CAMADA_EXTERNA ao montar.
static var _escola_luar: Callable
static func _grupo(grupos: Dictionary,bloco: Vector2i,mat: String,externo:=false) -> SurfaceTool:
 var chave=[bloco,mat,true] if externo else [bloco,mat]
 if not grupos.has(chave):
  var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
  # Parede de fora: luar frio (brilho), como os pisos a céu aberto (30/11).
  st.set_material(_escola_luar.call(material(mat)) if externo and _escola_luar.is_valid() else material(mat)); grupos[chave]=st
 return grupos[chave]

## Quadrado horizontal de 1 m virado para cima ou para baixo, UV em metros.
static func _plano(st: SurfaceTool,centro: Vector3,normal: Vector3) -> void:
 var v:=[centro+Vector3(-.5,0,-.5),centro+Vector3(.5,0,-.5),centro+Vector3(.5,0,.5),centro+Vector3(-.5,0,.5)]
 var ordem:=[0,1,2,0,2,3] if normal.y<0 else [0,2,1,0,3,2]
 for i in ordem:
  st.set_normal(normal); st.set_uv(Vector2(v[i].x,v[i].z)); st.add_vertex(v[i])

## Retângulo vertical de 1 m de largura, de h0 a h1, virado para "normal".
static func _face(st: SurfaceTool,centro: Vector3,ao_longo: Vector3,normal: Vector3,h0: float,h1: float,a0:=-.5,a1:=.5) -> void:
 var a:=centro+ao_longo*a0; var b:=centro+ao_longo*a1
 var v:=[a+Vector3.UP*h0,b+Vector3.UP*h0,b+Vector3.UP*h1,a+Vector3.UP*h1]
 # UV em metros (a textura é 1 m × 1 m).
 var u0:=centro.x+centro.z
 var uv:=[Vector2(u0+a0,-h0),Vector2(u0+a1,-h0),Vector2(u0+a1,-h1),Vector2(u0+a0,-h1)]
 # Ordem para a face olhar para "normal".
 var ordem:=[0,1,2,0,2,3]
 if ao_longo.cross(Vector3.UP).dot(normal)<0: ordem=[0,2,1,0,3,2]
 for i in ordem:
  st.set_normal(normal); st.set_uv(uv[i]); st.add_vertex(v[i])
