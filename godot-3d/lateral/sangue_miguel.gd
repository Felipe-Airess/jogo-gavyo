extends RefCounted
## O corpo do Miguel guarda a luta: sangue que se acumula nas mãos e na camisa, e um contorno vermelho na fúria.
## Funciona pintando numa textura à parte, por cima do modelo (a textura dele não muda).
## Para saber ONDE pintar, lê no modelo quais pontos da textura são de cada parte do corpo (pelos ossos).
const TAM:=512
const PARTES:={"mao_e":["LeftHand","LeftThumb","LeftIndex","LeftMiddle","LeftRing","LeftLittle"],
 "mao_d":["RightHand","RightThumb","RightIndex","RightMiddle","RightRing","RightLittle"],
 "camisa":["Chest","UpperChest","Spine"]}
var pontos:={"mao_e":[],"mao_d":[],"camisa":[]}
var imagem: Image; var textura: ImageTexture; var brilho: ShaderMaterial
var _rng:=RandomNumberGenerator.new()

func _init(modelo: Node3D) -> void:
	_rng.seed=11
	imagem=Image.create(TAM,TAM,false,Image.FORMAT_RGBA8)
	textura=ImageTexture.create_from_image(imagem)
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=textura; mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; mat.roughness=.45
	var s:=Shader.new()
	s.code="shader_type spatial;\nrender_mode unshaded,blend_add,depth_draw_never;\nuniform float forca=0.0;\nvoid fragment(){ ALBEDO=vec3(0.75,0.04,0.02)*forca*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0); }"
	brilho=ShaderMaterial.new(); brilho.shader=s
	mat.next_pass=brilho
	var sk: Skeleton3D=modelo.find_children("*","Skeleton3D",true,false)[0]
	for m in modelo.find_children("*","MeshInstance3D",true,false):
		if m.mesh==null or m.skin==null: continue
		m.material_overlay=mat
		_ler(m,sk)

func _ler(m: MeshInstance3D,sk: Skeleton3D) -> void:
	var skin: Skin=m.skin
	var parte_do_bind:={}
	for b in skin.get_bind_count():
		var nome:=String(skin.get_bind_name(b))
		if nome=="": nome=sk.get_bone_name(skin.get_bind_bone(b))
		for parte in PARTES:
			for começo in PARTES[parte]:
				if nome.begins_with(começo): parte_do_bind[b]=parte
	for s in m.mesh.get_surface_count():
		var a: Array=m.mesh.surface_get_arrays(s)
		var uv=a[Mesh.ARRAY_TEX_UV]; var ossos=a[Mesh.ARRAY_BONES]; var pesos=a[Mesh.ARRAY_WEIGHTS]
		if uv==null or ossos==null or pesos==null or uv.size()==0: continue
		var por: int=ossos.size()/uv.size()
		for v in uv.size():
			var maior:=0
			for k in range(1,por):
				if pesos[v*por+k]>pesos[v*por+maior]: maior=k
			var parte=parte_do_bind.get(ossos[v*por+maior])
			if parte!=null: pontos[parte].append(uv[v])

## Espirra n gotas numa parte. tam = raio em pixels da textura.
func sujar(parte: String,n: int,tam: float) -> void:
	var lista: Array=pontos[parte]
	if lista.is_empty(): return
	for i in n:
		var centro: Vector2=(lista[_rng.randi()%lista.size()] as Vector2)*TAM
		var r:=tam*_rng.randf_range(.5,1.4)
		var cor:=Color(_rng.randf_range(.28,.45),.0,.01,_rng.randf_range(.75,.95))
		for y in range(int(-r),int(r)+1):
			for x in range(int(-r),int(r)+1):
				if x*x+y*y>r*r*_rng.randf_range(.5,1.0): continue
				var p:=Vector2i(posmod(int(centro.x)+x,TAM),posmod(int(centro.y)+y,TAM))
				imagem.set_pixelv(p,cor)
	textura.update(imagem)

func limpar() -> void:
	imagem.fill(Color(0,0,0,0)); textura.update(imagem)

func furia(forca: float) -> void: brilho.set_shader_parameter("forca",forca)

## Mancha de chão com cara de sangue: um miolo irregular e gotas em volta.
static func mancha() -> ImageTexture:
	var n:=128; var img:=Image.create(n,n,false,Image.FORMAT_RGBA8)
	var rng:=RandomNumberGenerator.new(); rng.seed=5
	var bolas: Array=[]
	for i in 9: bolas.append([Vector2(64,64)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0,20),rng.randf_range(9,22)])
	for i in 26: bolas.append([Vector2(64,64)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(26,60),rng.randf_range(1,4)])
	for y in n:
		for x in n:
			for b in bolas:
				if Vector2(x,y).distance_to(b[0])<b[1]:
					img.set_pixel(x,y,Color(1,1,1,1)); break
	return ImageTexture.create_from_image(img)
