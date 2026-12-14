extends RefCounted
## Luz assada por vértice do trecho 1 (salinha -> refeitório -> cozinha).
##
## Por quê (medido em 13/11/2026, ver docs/iluminacao-trecho1-20261113/):
## - o Compatibility desenha 8 luzes por objeto e 32 por quadro; o refeitório
##   tinha só 2 luminárias para 18 x 21 m, e as malhas grandes perdiam lâmpadas;
## - `light_cull_mask` FUNCIONA no Compatibility 4.5.1 e luz mascarada não
##   ocupa as 8 vagas do objeto. Então: a arquitetura e os móveis fixos do
##   trecho recebem a luz das lâmpadas já calculada (com sombra, rebatida e
##   luar entrando pelo pátio) e ficam numa camada que as lâmpadas ignoram.
##   Personagens e objetos soltos continuam recebendo as lâmpadas de verdade.
##
## O arquivo assado guarda só a geometria + luz. Os materiais continuam vindo
## do jogo (kit, revestimento, GLBs). Quem gera: tools/luz_assada/assar.gd.
## Sem o arquivo, ou com `-- --sem-luz-assada`, o jogo roda como antes.
const ARQUIVO:="res://capitulo1/assets/luz_assada/capitulo1.scn"
const CAMADA:=4          # camada visual 3: superfícies assadas
const ESCALA:=4.0        # luz guardada como sqrt(l/ESCALA) em 8 bits
const ORIGEM:=Vector3(-53,0,-36)   # origem da grade (igual a escola_grade.gd)
const LEVEL:=3.4                   # altura de um andar
## Caixa de uma zona a partir de células da grade (c0..c1 inclusive) e do andar.
## A borda fica no meio da parede: a face de dentro é assada, a de fora não.
static func caixa(c0: Vector2i,c1: Vector2i,andar: int) -> AABB:
 return AABB(ORIGEM+Vector3(c0.x-.401,andar*LEVEL-.2,c0.y-.401),Vector3(c1.x-c0.x+.802,3.54,c1.y-c0.y+.802))
## Zonas: ou {"nome","caixa","trecho"} (caixa explícita em coordenadas do mundo)
## ou {"nome","c0","c1","andar","trecho"} (por células). ZONAS sempre tem "caixa".
const ZONAS_FONTE:=[
 {"nome":"deposito","caixa":AABB(Vector3(42.599,-.2,-21.401),Vector3(4.802,3.54,4.802)),"trecho":1},
 {"nome":"refeitorio","caixa":AABB(Vector3(24.049,-.2,-21.401),Vector3(18.352,3.54,21.002)),"trecho":1},
 {"nome":"cozinha","caixa":AABB(Vector3(28.5,-.2,-.399),Vector3(24.0,3.54,9.899)),"trecho":1},
 # Trecho 2 (25/11): fundos da cantina e subida até a bolsa. O corredor longo é
 # dividido em 3 para que o apagão de uma lâmpada não escureça os 70 m.
 # ATENÇÃO c1: caixa() cobre de c0-.4 até c1+.4 em coordenadas de célula, mas a
 # célula c1 vai até c1+1. Para a zona alcançar a parede do fundo (meio da parede),
 # c1 abaixo é a ÚLTIMA CÉLULA + 1. Vizinhas se sobrepõem (sem vão de 0,2 m onde
 # lâmpada ou parede ficaria sem zona); zona_de vale a primeira da lista.
 # fundos_cantina fica inteira dentro da cozinha (índice 2, vem antes): zona_de nunca
 # a devolve e ela não guarda geometria. Fica só como registro do trecho.
 {"nome":"fundos_cantina","c0":Vector2i(86,41),"c1":Vector2i(94,45),"andar":0,"trecho":2},
 {"nome":"corredor_cantina_cima","c0":Vector2i(87,14),"c1":Vector2i(90,39),"andar":1,"trecho":2},
 {"nome":"corredor_longo_leste","c0":Vector2i(68,12),"c1":Vector2i(90,15),"andar":1,"trecho":2},
 {"nome":"corredor_longo_meio","c0":Vector2i(44,12),"c1":Vector2i(68,15),"andar":1,"trecho":2},
 {"nome":"corredor_longo_oeste","c0":Vector2i(20,12),"c1":Vector2i(44,15),"andar":1,"trecho":2},
 {"nome":"corredor_oeste","c0":Vector2i(5,12),"c1":Vector2i(20,15),"andar":1,"trecho":2},   # inclui a chegada da escada (16–17,14)
 {"nome":"informatica3","c0":Vector2i(13,5),"c1":Vector2i(20,11),"andar":1,"trecho":2},
 # 3 Enfermagem (5,5)-(11,10) NÃO é zona: a sala da lousa continua escura (a senha exige a lanterna).
 # Trecho 3 (29/11, área refeita): pátio de química, corredor da escada e a caixa da escada em U
 # (dois andares de altura). O piso/parede desses blocos mesclados passava de 8 luzes por objeto.
 {"nome":"patio_quimica","c0":Vector2i(21,2),"c1":Vector2i(41,14),"andar":0,"trecho":3},
 {"nome":"corredor_escada","c0":Vector2i(5,12),"c1":Vector2i(20,14),"andar":0,"trecho":3},
 {"nome":"escada_caixa","c0":Vector2i(14,14),"c1":Vector2i(18,20),"andar":0,"trecho":3},
 {"nome":"escada_caixa_cima","c0":Vector2i(14,15),"c1":Vector2i(18,20),"andar":1,"trecho":3},
]
static func _montar_zonas() -> Array:
 var r: Array=[]
 for z in ZONAS_FONTE:
  var d: Dictionary=z.duplicate()
  if not d.has("caixa"): d["caixa"]=caixa(d["c0"],d["c1"],d["andar"])
  r.append(d)
 return r
static var ZONAS: Array=_montar_zonas()

static func desligada() -> bool:
 var a:=OS.get_cmdline_user_args()
 return "--sem-luz-assada" in a or "--luz-assada-fonte" in a
static func ativa() -> bool:
 return not desligada() and ResourceLoader.exists(ARQUIVO)

static func zona_de(p: Vector3) -> int:
 for i in ZONAS.size():
  if ZONAS[i]["caixa"].has_point(p): return i
 return -1

## Chave estável de um material (o arquivo assado não guarda materiais).
static func chave(mat: Material) -> String:
 if not mat is BaseMaterial3D: return "?"
 var t: Texture2D=mat.albedo_texture
 var tex:=""
 if t!=null: tex="%dx%d"%[t.get_width(),t.get_height()]
 return "%s|%s|%s|%d%d"%[mat.resource_name,mat.albedo_color.to_html(),tex,int(mat.uv1_triplanar),int(mat.cull_mode)]

## Malhas que podem ter parte assada: visual mesclado da grade e os setores
## modelados. Luminárias (emissão) e transparentes ficam de fora.
static func fontes(escola: Node3D) -> Array:
 var r: Array=[]
 var nos: Array=escola.visual_mesclado.get_children()
 for nome in ["DepositoEsportesModelado","RefeitorioModelado","CozinhaModelada"]:
  var n=escola.get_node_or_null(nome)
  if n!=null: nos.append_array(n.get_children())
 for mi in nos:
  if not mi is MeshInstance3D or mi.mesh==null or not mi.visible or mi.mesh.get_surface_count()==0: continue
  var mat: Material=mi.mesh.surface_get_material(0)
  if not mat is BaseMaterial3D or mat.emission_enabled or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: continue
  var bb: AABB=mi.global_transform*mi.get_aabb()
  for z in ZONAS:
   if z["caixa"].intersects(bb): r.append(mi); break
 return r

## Separa os triângulos de uma malha: [fora (ArrayMesh ou null), dentro].
## `dentro` é um dicionário zona -> lista de triângulos; cada vértice é
## [posição no mundo, normal no mundo, uv, cor]. Com `so_contar`, devolve só
## o número de triângulos por zona (rápido; usado para conferir o arquivo).
static func separar(mi: MeshInstance3D,guardar_dentro:=true) -> Array:
 var xf: Transform3D=mi.global_transform
 var dentro:={}
 var fora:=ArrayMesh.new()
 for s in mi.mesh.get_surface_count():
  var a: Array=mi.mesh.surface_get_arrays(s)
  var v: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var n: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
  var uv=a[Mesh.ARRAY_TEX_UV]; var cor=a[Mesh.ARRAY_COLOR]
  var idx=a[Mesh.ARRAY_INDEX]
  var com_indice: bool=idx!=null and not idx.is_empty()
  var total: int=idx.size() if com_indice else v.size()
  var fica:=PackedInt32Array()
  for t in range(0,total,3):
   var i0: int=idx[t] if com_indice else t
   var i1: int=idx[t+1] if com_indice else t+1
   var i2: int=idx[t+2] if com_indice else t+2
   var z:=zona_de(xf*((v[i0]+v[i1]+v[i2])/3.0))
   if z<0:
    fica.append(i0); fica.append(i1); fica.append(i2); continue
   if not dentro.has(z): dentro[z]=[] if guardar_dentro else 0
   if not guardar_dentro: dentro[z]+=1; continue
   var tri: Array=[]
   for i in [i0,i1,i2]:
    tri.append([xf*v[i],(xf.basis*n[i]).normalized(),uv[i] if uv!=null else Vector2.ZERO,cor[i] if cor!=null else Color.WHITE])
   dentro[z].append(tri)
  if not fica.is_empty():
   a[Mesh.ARRAY_INDEX]=fica
   fora.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
   fora.surface_set_material(fora.get_surface_count()-1,mi.mesh.surface_get_material(s))
 return [fora if fora.get_surface_count()>0 else null,dentro]

## Lâmpadas cuja luz está assada: fixas (não falham nem estão queimadas) e
## dentro de uma zona. Mesma regra na ferramenta e no jogo.
static func lampadas_assadas(escola: Node3D) -> Array:
 var r: Array=[]
 for item in escola.lampadas:
  var l: OmniLight3D=item["luz"]
  if not l.visible or l.light_energy<=0.0 or escola.lampadas_falhando.has(item): continue
  if AJUSTES.get(chave_ajuste(escola,l),{}).get("dinamica",false): continue
  var z:=zona_de(l.global_position)
  if z>=0: r.append({"item":item,"luz":l,"zona":z})
 return r

## Composição das lâmpadas do trecho (célula da grade -> ajuste). As lâmpadas
## nascem das letras L do mapa com valores iguais; chave = (coluna, linha, andar); aqui cada uma ganha o papel
## que tem na cena. "fixa": nunca falha (está assada). "dinamica": fica fora do
## assado (continua luz de verdade, pode ser mexida pelo pisca/sustos).
const AJUSTES:={
 Vector3i(98,16,0):{"energia":1.4,"alcance":5.2,"fixa":true},   # salinha (sala pequena, paredes claras)
 # Refeitório: 4 poças quentes no caminho salinha -> porta da cozinha.
 Vector3i(93,20,0):{"energia":2.4,"alcance":8.5,"fixa":true},   # saída da salinha
 Vector3i(86,23,0):{"energia":2.6,"alcance":9.5,"fixa":true},   # centro, entre as mesas
 Vector3i(88,32,0):{"energia":2.8,"alcance":8.5,"fixa":true},   # porta da cozinha e passa-prato
 Vector3i(78,31,0):{"energia":2.0,"alcance":8.0,"fixa":true},   # boca do corredor oeste
 # Cozinha: fundo morno e fraco; o pendente sobre a ilha continua sendo a luz forte.
 Vector3i(93,40,0):{"energia":1.4,"alcance":6.5,"fixa":true},
 Vector3i(83,42,0):{"energia":1.4,"alcance":6.5,"fixa":true},
 Vector3i(103,43,0):{"energia":1.2,"alcance":6.0,"fixa":true},
 # Trecho 2, andar de cima (valores iniciais para a captura; o Felipe aprova ou não).
 Vector3i(88,25,1):{"energia":1.3,"alcance":7.5,"fixa":true},   # corredor da cantina
 Vector3i(88,14,1):{"energia":1.3,"alcance":7.5,"fixa":true},
 Vector3i(76,13,1):{"energia":1.5,"alcance":8.0,"fixa":true},   # corredor longo: uma sim, uma não
 Vector3i(52,13,1):{"energia":1.5,"alcance":8.0,"fixa":true},
 Vector3i(28,13,1):{"energia":1.5,"alcance":8.0,"fixa":true},
 Vector3i(64,13,1):{"dinamica":true},                           # entre as poças: fica de luz de verdade
 Vector3i(40,13,1):{"dinamica":true},
 Vector3i(17,12,1):{"energia":1.6,"alcance":7.0,"fixa":true},   # corredor oeste, frente da 3 Informática
 Vector3i(16,8,1):{"energia":1.2,"alcance":5.5,"fixa":true},    # 3 Informática (bolsa)
 # (8,8,1) 3 Enfermagem: SEM ajuste e apagada de propósito (a senha exige a lanterna).
 # Área refeita em 29/11 (escada em U, corredor da escada, pátio de química): pontos fixos.
 Vector3i(8,12,0):{"energia":1.0,"alcance":6.5,"fixa":true},    # corredor da escada, frente da 3 Contabilidade
 Vector3i(17,12,0):{"energia":1.1,"alcance":6.5,"fixa":true},   # corredor da escada, entrada da escada
 Vector3i(26,3,0):{"energia":1.9,"alcance":9.5,"fixa":true},    # pátio de química, lado oeste (longe da passagem sul)
 Vector3i(33,3,0):{"energia":1.4,"alcance":8.5,"fixa":true},    # pátio de química, perto do ritual
 Vector3i(16,19,1):{"energia":1.1,"alcance":7.5,"fixa":true},   # forro da caixa da escada, sobre o patamar
 Vector3i(17,13,1):{"energia":1.0,"alcance":6.5,"fixa":true},   # chegada da escada, frente da 3 Informática
}
## Chave de AJUSTES de uma lâmpada: (coluna, linha, andar).
static func chave_ajuste(escola: Node3D,luz: OmniLight3D) -> Vector3i:
 var c: Vector2i=escola.celula_de(luz.global_position)
 return Vector3i(c.x,c.y,1 if luz.global_position.y>escola.LEVEL else 0)
static func compor(escola: Node3D) -> void:
 for item in escola.lampadas:
  var l: OmniLight3D=item["luz"]
  var c:=chave_ajuste(escola,l)
  if not AJUSTES.has(c): continue
  var a: Dictionary=AJUSTES[c]
  if not a.has("energia"): continue
  # item["energia"] (base do mapa) fica como está: é a referência das rotas e do pisca.
  l.light_energy=a["energia"]; l.omni_range=a["alcance"]
  if a.has("cor"): l.light_color=a["cor"]
  if a.get("fixa",false):
   escola.lampadas_falhando.erase(item); l.visible=true
   if item["lampada"].has_meta("queimada"): item["lampada"].remove_meta("queimada")

# ---------------------------------------------------------------- materiais
const _SHADER:="""shader_type spatial;
render_mode ambient_light_disabled%s;
// Gerado por capitulo1/mapa/luz_assada.gd. Luz das lâmpadas fixas, rebatida,
// luar e oclusão vêm prontos nos vértices; luzes dinâmicas somam por cima.
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, %s, repeat_enable;
uniform float roughness = 0.9;
uniform float metallic = 0.0;
uniform vec3 uv1_scale = vec3(1.0);
uniform vec3 uv1_offset = vec3(0.0);
uniform float lampadas = 1.0; // 0 = lâmpadas da zona apagadas
global uniform vec3 luz_assada_ambiente;
global uniform float luz_assada_noite;
varying vec3 luz_quente;
varying vec3 luz_fria;
varying float oclusao;
varying vec3 tinta;
%s
vec3 abrir(float f) {
 float r=floor(f/65536.0); float g=floor((f-r*65536.0)/256.0); float b=f-r*65536.0-g*256.0;
 vec3 c=vec3(r,g,b)/255.0;
 return c*c*%f;
}
void vertex() {
 luz_quente=abrir(UV2.x); luz_fria=abrir(UV2.y);
 oclusao=COLOR.a; tinta=%s;
%s}
void fragment() {
 vec4 t=%s;
 ALBEDO=albedo.rgb*t.rgb*tinta;
 ROUGHNESS=roughness; METALLIC=metallic;
 EMISSION=ALBEDO*(luz_assada_ambiente*oclusao+luz_quente*lampadas+luz_fria*luz_assada_noite);
}
"""
const _TRI_DECL:="""varying vec3 tri_peso;
varying vec3 tri_pos;
vec4 tri(sampler2D s,vec3 w,vec3 p) {
 return texture(s,p.xy)*w.z+texture(s,p.xz)*w.y+texture(s,p.zy*vec2(-1.0,1.0))*w.x;
}"""
const _TRI_VERT:=""" vec3 nm=MODEL_NORMAL_MATRIX*NORMAL;
 tri_peso=abs(nm); tri_peso/=dot(tri_peso,vec3(1.0));
 tri_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz*uv1_scale+uv1_offset;
 tri_pos*=vec3(1.0,-1.0,1.0);
"""
## `cache` pertence ao controlador (nada de recurso em variável estática:
## ficaria preso até o fim do processo e o Godot acusa erro ao sair).
static func material(mat: BaseMaterial3D,cache: Dictionary) -> ShaderMaterial:
 var tri: bool=mat.uv1_triplanar
 var perto: bool=mat.texture_filter in [BaseMaterial3D.TEXTURE_FILTER_NEAREST,BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS,BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC]
 var vcor: bool=mat.vertex_color_use_as_albedo
 var sem_cull: bool=mat.cull_mode==BaseMaterial3D.CULL_DISABLED
 var k:=[tri,perto,vcor,sem_cull]
 if not cache.has(k):
  var sh:=Shader.new()
  sh.code=_SHADER%[",cull_disabled" if sem_cull else "",
   "filter_nearest_mipmap" if perto else "filter_linear_mipmap",
   _TRI_DECL if tri else "",ESCALA,
   "COLOR.rgb" if vcor else "vec3(1.0)",
   _TRI_VERT if tri else "",
   "tri(texture_albedo,tri_peso,tri_pos)" if tri else "texture(texture_albedo,UV*uv1_scale.xy+uv1_offset.xy)"]
  cache[k]=sh
 if not cache.has("branco"):
  var img:=Image.create(2,2,false,Image.FORMAT_RGB8); img.fill(Color.WHITE); cache["branco"]=ImageTexture.create_from_image(img)
 var m:=ShaderMaterial.new(); m.shader=cache[k]
 m.set_shader_parameter("albedo",mat.albedo_color)
 m.set_shader_parameter("texture_albedo",mat.albedo_texture if mat.albedo_texture!=null else cache["branco"])
 m.set_shader_parameter("roughness",mat.roughness)
 m.set_shader_parameter("metallic",mat.metallic)
 m.set_shader_parameter("uv1_scale",mat.uv1_scale)
 m.set_shader_parameter("uv1_offset",mat.uv1_offset)
 return m

static var _globais_feitos:=false
static func _globais() -> void:
 if _globais_feitos: return
 _globais_feitos=true
 RenderingServer.global_shader_parameter_add(&"luz_assada_ambiente",RenderingServer.GLOBAL_VAR_TYPE_VEC3,Vector3.ZERO)
 RenderingServer.global_shader_parameter_add(&"luz_assada_noite",RenderingServer.GLOBAL_VAR_TYPE_FLOAT,1.0)

# ------------------------------------------------------------------- no jogo
## Estado por escola (uma por vez): materiais e lâmpadas de cada zona.
var escola: Node3D
var env: Environment
var raiz: Node3D
var por_zona: Array=[]     # [{materiais:[], lampadas:[{luz,energia}], fator}]
var avisos: PackedStringArray=[]
var cache:={}
var _ambiente:=Vector3(-1,-1,-1)
var _noite:=-1.0

## Troca as superfícies do trecho pelas assadas. Devolve o controlador (guardar
## em escola.luz_assada) ou null se não aplicou (o jogo segue como antes).
static func aplicar(p_escola: Node3D) -> RefCounted:
 if not ativa(): return null
 var cena: PackedScene=load(ARQUIVO)
 if cena==null: return null
 var eu=new(); eu.escola=p_escola
 eu.raiz=cena.instantiate()
 # 1) Conferir antes de mexer: cada malha assada tem de casar com a fonte.
 var achado:={}     # "zona|chave" -> triângulos na fonte
 var mats:={}       # chave -> material do jogo
 var cortes: Array=[]
 for mi in fontes(p_escola):
  var mat: BaseMaterial3D=mi.mesh.surface_get_material(0)
  var k:=chave(mat); mats[k]=mat
  var r:=separar(mi,false)
  if r[1].is_empty(): continue
  cortes.append([mi,r[0]])
  for z in r[1]: achado["%d|%s"%[z,k]]=achado.get("%d|%s"%[z,k],0)+r[1][z]
 var esperado:={}
 for mi in eu.raiz.get_children():
  var id:="%d|%s"%[mi.get_meta("zona"),mi.get_meta("chave")]
  esperado[id]=esperado.get(id,0)+int(mi.get_meta("triangulos_fonte"))
 if achado!=esperado:
  if "--luz-assada-diagnostico" in OS.get_cmdline_user_args():
   for id in esperado: if achado.get(id,-1)!=esperado[id]: print("LUZ ASSADA difere: ",id," arquivo=",esperado[id]," jogo=",achado.get(id,-1))
   for id in achado: if not esperado.has(id): print("LUZ ASSADA só no jogo: ",id," ",achado[id])
  push_warning("LUZ ASSADA desatualizada (o mapa ou os modelos mudaram). Rode tools/luz_assada/assar.gd. O jogo segue com a luz antiga.")
  eu.raiz.free(); return null
 # 2) Trocar.
 _globais()
 for c in cortes:
  var mi: MeshInstance3D=c[0]
  if c[1]==null: mi.visible=false; mi.set_meta("luz_assada_trocada",true)
  else: mi.mesh=c[1]
 eu.raiz.name="LuzAssada"; p_escola.add_child(eu.raiz)
 for z in ZONAS.size(): eu.por_zona.append({"materiais":[],"lampadas":[],"fator":-1.0})
 var feitos:={}
 for mi in eu.raiz.get_children():
  var z: int=mi.get_meta("zona"); var id:="%d|%s"%[z,mi.get_meta("chave")]
  if not feitos.has(id):
   feitos[id]=material(mats[mi.get_meta("chave")],eu.cache); eu.por_zona[z]["materiais"].append(feitos[id])
  mi.material_override=feitos[id]
  mi.layers=CAMADA
 # 3) As lâmpadas assadas deixam de iluminar a camada assada (continuam
 # iluminando personagens e objetos soltos, e valendo para a percepção).
 for l in lampadas_assadas(p_escola):
  var luz: OmniLight3D=l["luz"]
  luz.light_cull_mask=luz.light_cull_mask & ~CAMADA
  eu.por_zona[l["zona"]]["lampadas"].append({"luz":luz,"energia":luz.light_energy})
 eu.env=p_escola.find_children("*","WorldEnvironment",true,false)[0].environment
 RenderingServer.frame_pre_draw.connect(eu.atualizar)
 p_escola.tree_exiting.connect(eu.soltar)
 eu.atualizar()
 return eu

func soltar() -> void:
 if RenderingServer.frame_pre_draw.is_connected(atualizar): RenderingServer.frame_pre_draw.disconnect(atualizar)
 por_zona.clear(); cache.clear(); env=null

## Antes de cada quadro: ambiente (brilho do menu, abertura de dia), noite e
## quanto das lâmpadas de cada zona está aceso (apagões e sustos).
func atualizar() -> void:
 if not is_instance_valid(escola) or not is_instance_valid(raiz) or env==null:
  soltar(); return
 var c:=env.ambient_light_color*env.ambient_light_energy
 var amb:=Vector3(c.r,c.g,c.b)
 if amb!=_ambiente:
  _ambiente=amb; RenderingServer.global_shader_parameter_set(&"luz_assada_ambiente",amb)
 # De dia (abertura) o sol direcional está aceso: sem luar assado.
 var noite:=1.0
 # 30/11: a lua agora fica acesa à noite (só na camada de fora); o que vale é ser dia.
 if escola.get("dia")==true: noite=0.0
 if noite!=_noite:
  _noite=noite; RenderingServer.global_shader_parameter_set(&"luz_assada_noite",noite)
 for z in por_zona:
  var soma:=0.0; var base:=0.0
  for l in z["lampadas"]:
   base+=l["energia"]
   if is_instance_valid(l["luz"]) and l["luz"].visible: soma+=l["luz"].light_energy
  var f: float=clampf(soma/base,0.0,1.6) if base>0 else 1.0
  if absf(f-z["fator"])>.004:
   z["fator"]=f
   for m in z["materiais"]: m.set_shader_parameter("lampadas",f)
