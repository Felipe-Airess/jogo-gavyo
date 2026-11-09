extends RefCounted
## Arte do ritual aprovada por Felipe (09/11/2026).
## Só geometria de cenário: não altera ossos, IA, grade ou regras de gravação.
## Névoa = quatro planos locais, sem FogVolume/volumetria (Compatibility).
const NEBLINA=preload("res://capitulo1/mapa/patio_neblina.gdshader")
const VELAS:=16
const RAIO_VELAS:=Vector2(2.05,1.55)
const ALTAR_AT:=Vector3(0,0,-2.8)
const ALTAR_SIZE:=Vector3(2.2,.91,.8)
const RAIO_LUZ:=2.65
const AREA_EFEITO:=Vector2(7.6,6.2)

static func montar(escola: Node3D) -> Node3D:
 var patio=Node3D.new();patio.name="PatioRitual"
 patio.position=escola.ritual_center
 escola.add_child(patio)
 patio.set_meta("centro",escola.ritual_center)
 patio.set_meta("neblina_local",true)
 var cera=_material(Color(.68,.62,.47))
 var metal=_material(Color(.11,.12,.13))
 var giz=_material(Color(.52,.46,.34),true)
 # Desenho de ave com asas abertas, bico curvo e cauda, sem pentagrama.
 var simbolo=Node3D.new();simbolo.name="GaviaoNoChao";patio.add_child(simbolo)
 _gaviao(simbolo,giz)
 var velas=Node3D.new();velas.name="CirculoDeVelas";patio.add_child(velas)
 var chama=_material(Color(1,.36,.08),true)
 for i in VELAS:
  var a=TAU*float(i)/VELAS
  var p=Vector3(sin(a)*RAIO_VELAS.x,0,cos(a)*RAIO_VELAS.y)
  var vela=Node3D.new();vela.name="Vela%02d"%i;vela.position=p;velas.add_child(vela)
  var h=.18+.035*float(i%4)
  _caixa(vela,"Base",Vector3(.16,.025,.16),Vector3(0,.0125,0),metal)
  var mi=MeshInstance3D.new();mi.name="Cera"
  var cilindro=CylinderMesh.new();cilindro.top_radius=.044;cilindro.bottom_radius=.052;cilindro.height=h;cilindro.radial_segments=7;cilindro.rings=1
  mi.mesh=cilindro;mi.material_override=cera;mi.position.y=h*.5+.025;vela.add_child(mi)
  _caixa(vela,"Pavio",Vector3(.009,.03,.009),Vector3(0,h+.035,0),metal)
  var fogo=MeshInstance3D.new();fogo.name="Chama"
  var forma=SphereMesh.new();forma.radius=.032;forma.height=.11;forma.radial_segments=5;forma.rings=3
  fogo.mesh=forma;fogo.material_override=chama;fogo.position.y=h+.085;fogo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;vela.add_child(fogo)
 _altar(patio)
 _ave_viva(escola,patio)
 # Emissores pequenos, raios inteiramente dentro do pátio e abaixo do piso
 # superior (3,4 m). Não depende de
 # light_cull_mask (limitação de Compatibility) nem recolore o Environment.
 var luz=OmniLight3D.new();luz.name="LuzVermelhaLocal";luz.position=Vector3(0,.65,-.25)
 luz.light_color=Color(1,.12,.07);luz.light_energy=.70;luz.omni_range=RAIO_LUZ;luz.omni_attenuation=1.25;luz.shadow_enabled=false
 patio.add_child(luz)
 var luz_mesa=OmniLight3D.new();luz_mesa.name="LuzVermelhaAltar"
 luz_mesa.position=ALTAR_AT+Vector3(0,1.25,0);luz_mesa.light_color=Color(1,.08,.045)
 luz_mesa.light_energy=.45;luz_mesa.omni_range=1.4;luz_mesa.shadow_enabled=false;patio.add_child(luz_mesa)
 var nevoa=Node3D.new();nevoa.name="NeblinaLocal";patio.add_child(nevoa)
 for i in 4:
  var folha=MeshInstance3D.new();folha.name="Camada%02d"%i
  var plano=PlaneMesh.new();plano.size=AREA_EFEITO
  folha.mesh=plano;folha.position.y=.10+float(i)*.19
  var mat=ShaderMaterial.new();mat.shader=NEBLINA
  mat.set_shader_parameter("fase",float(i)*2.17)
  mat.set_shader_parameter("opacidade",.075 if i<2 else .045)
  folha.material_override=mat;folha.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  nevoa.add_child(folha)
 return patio

static func _material(cor: Color,aceso:=false) -> StandardMaterial3D:
 var mat=StandardMaterial3D.new();mat.albedo_color=cor;mat.roughness=.92
 if aceso: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 return mat

static func _caixa(parent: Node3D,nome: String,tamanho: Vector3,onde: Vector3,mat: Material) -> MeshInstance3D:
 var visual=MeshInstance3D.new();visual.name=nome
 var cubo=BoxMesh.new();cubo.size=tamanho
 visual.mesh=cubo;visual.material_override=mat;visual.position=onde;parent.add_child(visual)
 return visual

static func _gaviao(parent: Node3D,mat: Material) -> void:
 # Contorno poligonal em giz. A malha plana fica 18 mm acima do piso.
 var pontos=PackedVector2Array([
  Vector2(.08,-.79),Vector2(.26,-.72),Vector2(.30,-.55),Vector2(.14,-.50),
  Vector2(.18,-.18),Vector2(.53,-.31),Vector2(1.18,-.78),Vector2(1.30,-.65),
  Vector2(.98,-.18),Vector2(1.18,-.28),Vector2(.83,.17),Vector2(.95,.10),
  Vector2(.60,.41),Vector2(.30,.35),Vector2(.17,.31),Vector2(.18,.66),
  Vector2(.34,.97),Vector2(.08,.84),Vector2(0,1.08),Vector2(-.10,.84),
  Vector2(-.34,.97),Vector2(-.18,.66),Vector2(-.17,.31),Vector2(-.30,.35),
  Vector2(-.60,.41),Vector2(-.95,.10),Vector2(-.83,.17),Vector2(-1.18,-.28),
  Vector2(-.98,-.18),Vector2(-1.30,-.65),Vector2(-1.18,-.78),Vector2(-.53,-.31),
  Vector2(-.17,-.18),Vector2(-.13,-.49),Vector2(-.19,-.62),Vector2(-.08,-.79)])
 var indices=Geometry2D.triangulate_polygon(pontos)
 assert(not indices.is_empty(),"Desenho do gavião deve triangular")
 var vertices=PackedVector3Array();var normais=PackedVector3Array()
 for p in pontos: vertices.append(Vector3(p.x,.018,p.y));normais.append(Vector3.UP)
 var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normais;arrays[Mesh.ARRAY_INDEX]=indices
 var malha=ArrayMesh.new();malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var visual=MeshInstance3D.new();visual.name="AsasBicoCauda";visual.mesh=malha
 var giz=mat.duplicate();giz.cull_mode=BaseMaterial3D.CULL_DISABLED
 visual.material_override=giz;parent.add_child(visual)
 # Linhas interrompidas de pena dão leitura de desenho no chão em vez de adesivo.
 var escuro=_material(Color(.16,.12,.09),true)
 for lado in [-1,1]:
  for i in 3:
   var p=Vector3(float(lado)*(.42+.18*i),.020,-.06-.12*i)
   var pena=_caixa(parent,"TracoPena",Vector3(.018,.002,.27),p,escuro)
   pena.rotation.y=float(lado)*.72

static func _altar(patio: Node3D) -> void:
 var altar=StaticBody3D.new();altar.name="AltarMesaLaboratorio";altar.position=ALTAR_AT
 altar.collision_layer=1;altar.collision_mask=2;patio.add_child(altar)
 altar.set_meta("tipo","mesa_laboratorio")
 var tampo=_material(Color(.28,.30,.29));var estrutura=_material(Color(.16,.20,.18))
 _caixa(altar,"Tampo",Vector3(ALTAR_SIZE.x,.09,ALTAR_SIZE.z),Vector3(0,.865,0),tampo)
 _caixa(altar,"FaixaFrontal",Vector3(2.10,.12,.035),Vector3(0,.74,.35),estrutura)
 for x in [-.96,.96]:
  for z in [-.28,.28]: _caixa(altar,"PeMesa",Vector3(.07,.80,.07),Vector3(x,.40,z),estrutura)
 # Colisão única, simples, lida também pela navegação da escola.
 var colisao=CollisionShape3D.new();colisao.name="ColisaoMesa"
 var forma=BoxShape3D.new();forma.size=ALTAR_SIZE
 colisao.shape=forma;colisao.position.y=ALTAR_SIZE.y*.5;altar.add_child(colisao)
 # Vela e pano sobre a mesa, sem corpo/vítima e sem destino inventado para a ave.
 _caixa(altar,"PanoVermelho",Vector3(.62,.012,.74),Vector3(0,.918,0),_material(Color(.27,.025,.025)))

static func _ave_viva(escola: Node3D,patio: Node3D) -> void:
 # Mantém a ave viva que já existia no ritual, pousada na mesma altura.
 var ave=Node3D.new();ave.name="AveViva";ave.position=Vector3.UP*.32;patio.add_child(ave);escola.hawk=ave
 var madeira=_material(Color(.30,.21,.14));var claro=_material(Color(.68,.62,.47));var preto=_material(Color(.035,.03,.025))
 var corpo=MeshInstance3D.new();corpo.name="Corpo"
 var forma=SphereMesh.new();forma.radius=.15;forma.height=.40;forma.radial_segments=10;forma.rings=5
 corpo.mesh=forma;corpo.material_override=madeira;ave.add_child(corpo)
 _caixa(ave,"Cabeca",Vector3(.17,.15,.18),Vector3(0,.25,.04),madeira)
 _caixa(ave,"Bico",Vector3(.08,.06,.14),Vector3(0,.23,.17),claro)
 for x in [-.075,.075]: _caixa(ave,"Olho",Vector3(.025,.025,.025),Vector3(x,.27,.11),preto)
