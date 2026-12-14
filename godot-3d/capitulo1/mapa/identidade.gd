extends RefCounted
## Detalhes sem colisão. Cada conjunto usa uma malha por material e região.

static func _lote(pai: Node3D, nome: String, forma: Mesh, poses: Array, cor: Color) -> void:
 var material:=StandardMaterial3D.new()
 material.albedo_color=cor
 material.roughness=.92
 material.emission_enabled=true
 material.emission=cor*Color(.15,.19,.29)
 var lote:=MultiMesh.new()
 lote.transform_format=MultiMesh.TRANSFORM_3D
 lote.mesh=forma
 lote.instance_count=poses.size()
 for i in poses.size(): lote.set_instance_transform(i,poses[i])
 var visual:=MultiMeshInstance3D.new()
 visual.name=nome
 visual.multimesh=lote
 visual.material_override=material
 visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 pai.add_child(visual)

static func _peca(pos: Vector3, tamanho: Vector3, giro:=0.0) -> Transform3D:
 return Transform3D(Basis(Vector3.BACK,giro)*Basis.from_scale(tamanho),pos)

static func _copa(pai: Node3D, centro: Vector3) -> void:
 var madeira:=CylinderMesh.new()
 madeira.radial_segments=9
 madeira.top_radius=.31
 madeira.bottom_radius=.5
 madeira.height=1
 var galhos:=[_peca(centro+Vector3.UP*2.05,Vector3(.78,4.1,.78))]
 var folha:=SphereMesh.new()
 folha.radial_segments=8
 folha.rings=4
 var poses:=[_peca(centro+Vector3.UP*5.9,Vector3(4.7,3.3,4.3))]
 var pontas:=[]
 for i in 7:
  var angulo:=TAU*i/7.0
  var radial:=Vector3(cos(angulo),0,sin(angulo))
  var pos:=centro+radial*(2.05+.35*cos(3*angulo))+Vector3.UP*(4.85+.53*sin(3*angulo))
  var base:=centro+Vector3.UP*(2.2+i*.16)
  var ramo:=pos-base
  galhos.append(Transform3D(Basis(Quaternion(Vector3.UP,ramo.normalized()))*Basis.from_scale(Vector3(.32,ramo.length(),.32)),base+ramo*.5))
  poses.append(_peca(pos,Vector3(3.5,2.65,3.2),.27*cos(angulo)))
  pontas.append(_peca(pos+radial*.82+Vector3.UP*.45,Vector3(2.6,1.55,2.5),.34*sin(angulo)))
 _lote(pai,"Tronco",madeira,galhos,Color(.32,.24,.18))
 _lote(pai,"CopaPatio",folha,poses,Color(.14,.29,.19))
 _lote(pai,"Folhagem",folha,pontas,Color(.25,.41,.21))

static func _quadra(pai: Node3D, centro: Vector3) -> void:
 # Vãos de 24 m. A primeira tesoura começa depois da caixa da escada.
 var barras:=[]
 for fila in 5:
  var p:=centro+Vector3(0,6.12,-11+7*fila)
  for y in [-.44,.44]:
   barras.append(_peca(p+Vector3.UP*y,Vector3(24,.11,.12)))
  for i in 16:
   barras.append(_peca(p+Vector3.RIGHT*(1.5*i-11.25),Vector3(1.74,.075,.08),atan2(.88,1.5)*(1 if i%2==0 else -1)))
  for x in [-12.0,12.0]:
   barras.append(_peca(p+Vector3(x,-1.12,0),Vector3(.18,3.2,.18)))
 _lote(pai,"TesourasQuadra",BoxMesh.new(),barras,Color(.32,.39,.41))
 var nervuras:=[]
 for i in 47:
  nervuras.append(_peca(centro+Vector3(i*.5-11.5,6.62,3),Vector3(.055,.1,34)))
 _lote(pai,"TelhaMetalica",BoxMesh.new(),nervuras,Color(.57,.61,.61))

 # A tabela do lado da escada fica adiante do patamar.
 var tabelas:=[]
 var ferros:=[]
 var aros:=[]
 var redes:=[]
 for lado in [-1,1]:
  var t:=centro+Vector3(0,3.33,18.7 if lado==1 else -13.2)
  tabelas.append(_peca(t,Vector3(1.84,1.1,.08)))
  for x in [-.67,.67]:
   ferros.append(_peca(t+Vector3(x,1.39,.12*lado),Vector3(.07,3.8,.07)))
  for y in [-.30,.12]:
   ferros.append(_peca(t+Vector3(0,y,-.055*lado),Vector3(.62,.04,.025)))
  for x in [-.29,.29]:
   ferros.append(_peca(t+Vector3(x,-.09,-.055*lado),Vector3(.04,.42,.025)))
  var eixo:=t+Vector3(0,-.28,-.35*lado)
  aros.append(_peca(eixo,Vector3.ONE))
  ferros.append(_peca(t+Vector3(0,-.28,-.09*lado),Vector3(.14,.045,.16)))
  for i in 12:
   var v:=Vector3(cos(i*TAU/12),0,sin(i*TAU/12))
   var fio:=Vector3.DOWN*.37-v*.09
   redes.append(Transform3D(Basis(Quaternion(Vector3.UP,fio.normalized()))*Basis.from_scale(Vector3(.012,fio.length(),.012)),eixo+v*.23+fio*.5))
 var aro:=TorusMesh.new()
 aro.inner_radius=.217
 aro.outer_radius=.247
 aro.rings=20
 aro.ring_segments=6
 _lote(pai,"Tabelas",BoxMesh.new(),tabelas,Color(.73,.76,.74))
 _lote(pai,"Suportes",BoxMesh.new(),ferros,Color(.16,.19,.20))
 _lote(pai,"Aros",aro,aros,Color(.82,.31,.11))
 _lote(pai,"Redes",BoxMesh.new(),redes,Color(.8,.8,.73))

static func _fachada(pai: Node3D, eixo: Vector3, fonte: Font) -> void:
 var branco:=[_peca(eixo+Vector3(0,2.76,.16),Vector3(16,1.28,.08))]
 for lado in [-1,1]:
  branco.append(_peca(eixo+Vector3(5*lado,1.06,.16),Vector3(6,2.12,.08)))
 _lote(pai,"RebocoEntrada",BoxMesh.new(),branco,Color(.92,.91,.84))
 _lote(pai,"FaixaLaranja",BoxMesh.new(),[_peca(eixo+Vector3(0,2.33,.26),Vector3(16,.29,.28))],Color(.93,.37,.09))
 _lote(pai,"FundoLetreiro",BoxMesh.new(),[_peca(eixo+Vector3(0,2.94,.23),Vector3(16,.91,.08))],Color(.04,.35,.24))
 var caixilhos:=[]
 for lado in [-1,1]:
  var janela:=eixo+Vector3(lado*5,1.28,.22)
  caixilhos.append(_peca(janela,Vector3(3.85,1.24,.045)))
 var grades:=[]
 for janela in caixilhos:
  for i in 13:
   grades.append(_peca(janela.origin+Vector3((i-6)*.3,0,.04),Vector3(.035,1.2,.04)))
  grades.append(_peca(janela.origin+Vector3(0,-.63,.07),Vector3(4,.09,.23)))
  grades.append(_peca(janela.origin+Vector3(0,0,.04),Vector3(3.86,.04,.04)))
 _lote(pai,"Vidros",BoxMesh.new(),caixilhos,Color(.075,.135,.145))
 _lote(pai,"Grades",BoxMesh.new(),grades,Color(.34,.48,.43))
 var placa:=Label3D.new()
 placa.text="EEEP JOAQUIM ANTÔNIO ALBANO"
 placa.font=fonte
 placa.font_size=64
 placa.pixel_size=.012
 placa.outline_size=0
 placa.position=eixo+Vector3(0,2.94,.29)
 pai.add_child(placa)

static func montar(escola: Node3D) -> void:
 var g=escola.andares[0]
 for v in g.celulas("T"):
  _copa(escola,escola.cel(v.x,v.y))
 _quadra(escola,escola.cel(16.5,34.5))
 # Vão da passarela, colunas 77–80, linha 61.
 if g.ch(77,61)=="O" and g.ch(80,61)=="O":
  _fachada(escola,escola.cel(78.5,61),load("res://prototipo/interface.ttf"))
