extends RefCounted
## Revestimento das paredes por ambiente (decisões de Felipe, 09/11/2026):
##  - salas de aula: azulejo branco até meia parede, reboco branco acima;
##  - cozinha, estoque e banheiros: azulejo branco até o teto;
##  - corredores e áreas cobertas de circulação: verde (barrado mais escuro);
##  - demais salas (laboratórios, secretaria, biblioteca…): reboco branco;
##  - fachadas a céu aberto: pintura clara de concreto.
## Cada célula de piso cola uma face fina na parede vizinha (1 cm à frente),
## só do lado daquele ambiente. Tudo é mesclado por região de 16 m e material,
## como o resto do mapa (poucos desenhos por quadro).
## Estilo low poly retrô: texturas pequenas (32 px/m) com filtro nearest.

const KIT=preload("res://capitulo1/mapa/kit.gd")
const AFASTAR:=.112           # meia espessura da parede + 1 cm
const MEIA_AZULEJO:=1.6        # altura do azulejo nas salas de aula
const BARRADO:=1.0             # faixa verde-escura dos corredores


static var _mats: Dictionary={}

## Tipo de acabamento. Salas (com porta) pelo nome; o resto pelo piso, porque
## o nome das áreas abertas se espalha pelos vãos e não é confiável.
static func tipo(nome: String,piso: String,sala: bool) -> String:
 if sala:
  if nome in ["Cozinha","Estoque da cozinha"] or nome.begins_with("Banheiro"): return "azulejo_todo"
  if nome.substr(0,1).is_valid_int() or nome=="Informática 1": return "aula"
  return "reboco"
 return "fachada" if piso in [",",":"] else "corredor"

static func material(nome: String) -> StandardMaterial3D:
 if _mats.has(nome): return _mats[nome]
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
    "reboco": c=Color(.84,.82,.77)*(.975+ruido*.025)
    "verde": c=Color(.36,.50,.38)*(.96+ruido*.04)
    "verde_escuro": c=Color(.22,.33,.25)*(.96+ruido*.04)
    "fachada": c=Color(.70,.68,.62)*(.95+ruido*.05)
    "rodape": c=Color(.30,.30,.29)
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
static func faixas(t: String,altura: float) -> Array:
 match t:
  "aula": return [["azulejo",0.0,minf(MEIA_AZULEJO,altura)],["reboco",MEIA_AZULEJO,altura]]
  "azulejo_todo": return [["azulejo",0.0,altura]]
  "corredor": return [["verde_escuro",0.0,minf(BARRADO,altura)],["verde",BARRADO,altura]]
  "fachada": return [["rodape",0.0,minf(.12,altura)],["fachada",.12,altura]]
 return [["rodape",0.0,minf(.12,altura)],["reboco",.12,altura]]

## Monta o revestimento da escola dentro de "pai" (o visual mesclado).
static func montar(escola: Node3D,pai: Node3D) -> int:
 var grupos: Dictionary={}
 var dirs:=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
 for n in escola.andares.size():
  var g=escola.andares[n]
  var y0: float=n*KIT.ALTURA
  for r in g.altura:
   for c in g.largura:
    if g.e_vazio(c,r) or g.e_parede(c,r) or g.e_escada(c,r): continue
    var nome: String=escola.ambiente_celula[n].get(Vector2i(c,r),"")
    if nome=="Materiais de esportes" and escola.DEPOSITO.ativo(): continue
    var sala: bool=escola.rooms.has(nome) and escola.rooms[nome]["sala"]
    var t:=tipo(nome,g.piso(c,r),sala)
    for d in dirs:
     var w: Vector2i=Vector2i(c,r)+d
     var s: String=g.ch(w.x,w.y)
     if s!="#" and s!="-": continue
     var altura: float=KIT.ALTURA if s=="#" else KIT.MEIA
     # Centro da face: no eixo da parede, recuado para o lado desta célula.
     var centro: Vector3=escola.cel(w.x,w.y,y0)-Vector3(d.x,0,d.y)*AFASTAR
     if escola.REFEITORIO.ativo() and escola.REFEITORIO.dentro(centro+Vector3.UP): continue
     var normal:=-Vector3(d.x,0,d.y)
     var ao_longo:=Vector3(absf(d.y),0,absf(d.x))
     var bloco:=Vector2i(floori(centro.x/16.0),floori(centro.z/16.0))
     for f in faixas(t,altura):
      if f[2]<=f[1]: continue
      var chave=[bloco,f[0]]
      if not grupos.has(chave):
       var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(material(f[0])); grupos[chave]=st
      _face(grupos[chave],centro,ao_longo,normal,f[1],f[2])
 for chave in grupos:
  var mi:=MeshInstance3D.new(); mi.mesh=grupos[chave].commit(); mi.name="Rev_%s"%chave[1]
  pai.add_child(mi)
 return grupos.size()

## Retângulo vertical de 1 m de largura, de h0 a h1, virado para "normal".
static func _face(st: SurfaceTool,centro: Vector3,ao_longo: Vector3,normal: Vector3,h0: float,h1: float) -> void:
 var a:=centro-ao_longo*.5; var b:=centro+ao_longo*.5
 var v:=[a+Vector3.UP*h0,b+Vector3.UP*h0,b+Vector3.UP*h1,a+Vector3.UP*h1]
 # UV em metros (a textura é 1 m × 1 m).
 var u0:=centro.x+centro.z-.5
 var uv:=[Vector2(u0,-h0),Vector2(u0+1,-h0),Vector2(u0+1,-h1),Vector2(u0,-h1)]
 # Ordem para a face olhar para "normal".
 var ordem:=[0,1,2,0,2,3]
 if ao_longo.cross(Vector3.UP).dot(normal)<0: ordem=[0,2,1,0,3,2]
 for i in ordem:
  st.set_normal(normal); st.set_uv(uv[i]); st.add_vertex(v[i])
