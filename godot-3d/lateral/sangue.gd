extends Node3D
## Sangue em camadas, no lugar dos quadradinhos:
##  1. respingo: um estouro irregular no ponto do golpe, que dura um piscar;
##  2. névoa: um borrifo fino que abre e some;
##  3. gotas: voam com peso, ESTICADAS na direção em que vão, e caem;
##  4. manchas: nascem exatamente onde cada gota bate no chão, alongadas no sentido da queda, e ficam;
##  5. poça: cresce devagar embaixo da cabeça de quem apagou.
## Todos os desenhos são feitos pelo código quando o jogo abre (não há imagem para baixar).
## O renderizador usado não tem "decal", por isso as manchas são placas deitadas, desenhadas em lote.
const MAX_GOTAS:=320
const MAX_MANCHAS:=140            # de cada um dos 3 desenhos; cheio, a mais antiga é reaproveitada
const G:=9.8
var camera: Camera3D
var espelho: Callable            # multiplayer: avisa o outro jogador de cada jorro, poça e marca na parede
var chao:=0.0
var gotas: Array=[]               # [posição, velocidade, tamanho, cor]
var jatos: Array=[]               # esguichos que continuam soltando gotas por um instante
var soltas: Array=[]              # respingos e névoas vivos: [nó, idade, dura, de, até, alfa]
var pocas: Array=[]               # poças crescendo: [multimesh, índice, posição, giro, tamanho final, idade]
var mm_gotas: MultiMesh
var manchas: Array[MultiMesh]=[]; var proxima:=[0,0,0]
var respingos: Array[MeshInstance3D]=[]; var nevoas: Array[MeshInstance3D]=[]; var i_r:=0; var i_n:=0
var rng:=RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed=29
	mm_gotas=_lote(_desenho_gota(),MAX_GOTAS,0)
	for tipo in 3: manchas.append(_lote(_desenho_mancha(tipo),MAX_MANCHAS,-1))
	var d_resp:=_desenho_respingo()
	var d_nev:=_desenho_nevoa()
	for i in 8: respingos.append(_placa(d_resp))
	for i in 10: nevoas.append(_placa(d_nev))

# ---------------------------------------------------------------- uso

## ponto = onde bateu · rumo = para onde o golpe foi (no chão) · forca 0,4 (leve) a 1,5 (brutal)
func jorrar(ponto: Vector3,rumo: Vector3,forca: float) -> void:
	if espelho.is_valid(): espelho.call("jorrar",[ponto,rumo,forca])
	rumo.y=0.0; rumo=rumo.normalized()
	# o ponto do golpe fica na pele: puxado um pouco para a câmera, senão o respingo nasce escondido no corpo
	var frente:=ponto+((camera.global_position-ponto).normalized()*.28 if camera else Vector3.ZERO)
	_soltar(respingos[i_r%respingos.size()],frente,.22+.15*forca,.48+.40*forca,.15,Color(.62,.012,.018),.95); i_r+=1
	for k in (3 if forca>=.8 else 2):
		var p:=frente+rumo*(.12*k)+Vector3(rng.randf_range(-.09,.09),rng.randf_range(-.05,.10),rng.randf_range(-.09,.09))
		_soltar(nevoas[i_n%nevoas.size()],p,.18,.55+.45*forca,.38+.10*k,Color(.55,.015,.02),.85); i_n+=1
	for k in int(18+forca*40):
		var d:=(rumo*rng.randf_range(.45,1.0)+_acaso()*.62+Vector3.UP*rng.randf_range(.05,.75)).normalized()
		var grande:=rng.randf()<.14
		_gota(ponto.lerp(frente,rng.randf())+_acaso()*.05,d*rng.randf_range(1.0,2.4+forca*2.4),rng.randf_range(.018,.038)*(2.0 if grande else 1.0))
	if forca>=.8:                                       # golpe pesado: um fio que continua saindo
		jatos.append([ponto,(rumo+Vector3.UP*.55).normalized(),2.6+forca,0.18])

## Poça embaixo de alguém caído: começa pequena e vai abrindo.
func poca(onde: Vector3,tam:=1.0) -> void:
	if espelho.is_valid(): espelho.call("poca",[onde,tam])
	var i: int=proxima[0]%MAX_MANCHAS; proxima[0]+=1
	pocas.append([manchas[0],i,Vector3(onde.x,chao+.016,onde.z),rng.randf()*TAU,tam,0.0])

## Marca na parede (a mesma mancha do chão, em pé) com um escorrido embaixo.
func parede(ponto: Vector3,normal: Vector3,tam:=1.0) -> void:
	if espelho.is_valid(): espelho.call("parede",[ponto,normal,tam])
	var n:=Vector3(normal.x,0,normal.z).normalized()
	if n==Vector3.ZERO: return
	var de_frente:=Basis.looking_at(-n,Vector3.UP)
	for k in 2:
		var tipo:=rng.randi()%2 if k==0 else 2
		var i: int=proxima[tipo]%MAX_MANCHAS; proxima[tipo]+=1
		var largo:=(.34 if k==0 else .09)*tam*rng.randf_range(.85,1.2)
		var alto:=(.30 if k==0 else .55)*tam*rng.randf_range(.85,1.2)
		var giro:=rng.randf()*TAU if k==0 else 0.0
		var onde:=ponto+n*(.014+(i%9)*.0005)+Vector3(0,0.0 if k==0 else -alto*.55,0)
		manchas[tipo].set_instance_transform(i,Transform3D(de_frente*Basis(Vector3.BACK,giro)*Basis.from_scale(Vector3(largo,alto,1.0)),onde))
		manchas[tipo].set_instance_color(i,Color(rng.randf_range(.30,.42),.004,.008,.95))

func limpar() -> void:
	gotas.clear(); jatos.clear(); pocas.clear(); proxima=[0,0,0]
	for m in manchas:
		for i in m.instance_count: m.set_instance_transform(i,_nada())
	for i in mm_gotas.instance_count: mm_gotas.set_instance_transform(i,_nada())
	for s in soltas: s[0].visible=false
	soltas.clear()

# ---------------------------------------------------------------- por dentro

func _process(dt: float) -> void:
	for j in jatos.duplicate():
		j[3]-=dt
		for k in 4: _gota(j[0],(j[1]+_acaso()*.13).normalized()*(j[2]*rng.randf_range(.7,1.05)),rng.randf_range(.024,.044))
		if j[3]<=0.0: jatos.erase(j)
	var olho: Vector3=camera.global_position if camera else Vector3(0,2,3)
	var vivas: Array=[]
	for g in gotas:
		var v: Vector3=g[1]
		v.y-=G*dt; v*=exp(-.7*dt)
		var p: Vector3=g[0]+v*dt
		if p.y<=chao+.015:
			if rng.randf()<.85: _manchar(p,v,g[2])
			continue
		g[0]=p; g[1]=v; vivas.append(g)
	gotas=vivas
	for i in MAX_GOTAS:
		if i>=gotas.size(): mm_gotas.set_instance_transform(i,_nada()); continue
		var g: Array=gotas[i]
		var v: Vector3=g[1]
		var cima:=v.normalized() if v.length()>.05 else Vector3.DOWN
		var para_olho: Vector3=(olho-g[0]).normalized()
		var lado:=cima.cross(para_olho)
		lado=lado.normalized() if lado.length()>.01 else Vector3.RIGHT
		var tam: float=g[2]
		var estica:=1.0+minf(v.length()*.75,4.2)        # quanto mais rápida, mais comprida
		mm_gotas.set_instance_transform(i,Transform3D(Basis(lado*tam*1.5,cima*tam*1.5*estica,lado.cross(cima)),g[0]))
		mm_gotas.set_instance_color(i,g[3])
	for s in soltas.duplicate():
		s[1]+=dt
		var k: float=clampf(s[1]/s[2],0.0,1.0)
		var no: MeshInstance3D=s[0]
		if k>=1.0: no.visible=false; soltas.erase(s); continue
		no.scale=Vector3.ONE*lerpf(s[3],s[4],1.0-(1.0-k)*(1.0-k))
		var mat: StandardMaterial3D=no.material_override
		var c:=mat.albedo_color; c.a=s[5]*(1.0-k*k); mat.albedo_color=c
		no.position.y-=dt*.25*k
	for p in pocas.duplicate():
		p[5]+=dt
		var k: float=clampf(p[5]/3.5,0.0,1.0)
		var tam: float=lerpf(.12,float(p[4]),1.0-pow(1.0-k,2.0))
		p[0].set_instance_transform(p[1],_deitada(p[2],p[3],tam,tam))
		p[0].set_instance_color(p[1],Color(.29,.004,.008,.97))
		if k>=1.0: pocas.erase(p)

func _gota(p: Vector3,v: Vector3,tam: float) -> void:
	if gotas.size()>=MAX_GOTAS: gotas.pop_front()
	var tom:=rng.randf_range(.48,.76)
	gotas.append([p,v,tam,Color(tom,rng.randf_range(0.0,.018),.012,1.0)])

## Onde a gota caiu: mancha pequena; caindo de lado, sai comprida no sentido em que vinha.
func _manchar(p: Vector3,v: Vector3,tam: float) -> void:
	var deitado:=Vector2(v.x,v.z)
	var tipo:=2 if deitado.length()>1.1 else (1 if rng.randf()<.7 else 0)
	var largura:=tam*rng.randf_range(5.5,9.5)
	var comprido:=largura*(1.0+minf(deitado.length()*.45,1.6) if tipo==2 else 1.0)
	var giro:=atan2(-deitado.y,deitado.x) if tipo==2 else rng.randf()*TAU
	var i: int=proxima[tipo]%MAX_MANCHAS; proxima[tipo]+=1
	manchas[tipo].set_instance_transform(i,_deitada(Vector3(p.x,chao+.008+(i%9)*.0006,p.z),giro,comprido,largura))
	manchas[tipo].set_instance_color(i,Color(rng.randf_range(.30,.44),.004,.008,rng.randf_range(.88,1.0)))

func _deitada(onde: Vector3,giro: float,largo: float,fundo: float) -> Transform3D:
	var b:=Basis(Vector3.UP,giro)*Basis(Vector3.RIGHT,-PI/2)
	return Transform3D(b*Basis.from_scale(Vector3(largo,fundo,1.0)),onde)

func _nada() -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE*.00001),Vector3(0,-50,0))

func _acaso() -> Vector3:
	return Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1))

func _soltar(no: MeshInstance3D,p: Vector3,de: float,ate: float,dura: float,cor: Color,alfa: float) -> void:
	for s in soltas.duplicate():
		if s[0]==no: soltas.erase(s)
	no.position=p; no.scale=Vector3.ONE*de; no.visible=true
	var mat: StandardMaterial3D=no.material_override
	cor.a=alfa; mat.albedo_color=cor
	soltas.append([no,0.0,dura,de,ate,alfa])

func _material(desenho: Texture2D) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture=desenho; m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func _lote(desenho: Texture2D,quantos: int,prioridade: int) -> MultiMesh:
	var q:=QuadMesh.new(); q.size=Vector2(1,1)
	var mat:=_material(desenho); mat.vertex_color_use_as_albedo=true; mat.render_priority=prioridade; q.material=mat
	var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=true; mm.mesh=q; mm.instance_count=quantos
	for i in quantos: mm.set_instance_transform(i,_nada())
	var no:=MultiMeshInstance3D.new(); no.multimesh=mm; no.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.custom_aabb=AABB(Vector3(-200,-60,-200),Vector3(400,120,400))      # senão some quando a câmera vira
	add_child(no)
	return mm

func _placa(desenho: Texture2D) -> MeshInstance3D:
	var no:=MeshInstance3D.new(); var q:=QuadMesh.new(); q.size=Vector2(1,1); no.mesh=q
	var mat:=_material(desenho); mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED; mat.billboard_keep_scale=true
	no.material_override=mat; no.visible=false; add_child(no)
	return no

# ---------------------------------------------------------------- desenhos (brancos; a cor vem de cada uso)

func _textura(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## Pinta uma bolinha de borda macia.
func _bola(img: Image,c: Vector2,r: float,alfa:=1.0) -> void:
	var n:=img.get_width()
	for y in range(maxi(0,int(c.y-r-1)),mini(n,int(c.y+r+2))):
		for x in range(maxi(0,int(c.x-r-1)),mini(n,int(c.x+r+2))):
			var a:=clampf((r-Vector2(x,y).distance_to(c))/1.5+.4,0.0,1.0)*alfa
			if a>img.get_pixel(x,y).a: img.set_pixel(x,y,Color(1,1,1,a))

## Gota: cabeça redonda na frente e rabo afinando atrás (o "para cima" da imagem é a direção do voo).
func _desenho_gota() -> ImageTexture:
	var img:=Image.create(64,64,false,Image.FORMAT_RGBA8); img.fill(Color(1,1,1,0))
	for k in 40:
		var f:=k/39.0
		_bola(img,Vector2(32,15+f*44),lerpf(11.0,1.0,pow(f,.7)),lerpf(1.0,.55,f))
	return _textura(img)

## Mancha de chão. 0: poça larga; 1: pingo com satélites; 2: pingo que caiu de lado (aponta para +x).
func _desenho_mancha(tipo: int) -> ImageTexture:
	var n:=128; var img:=Image.create(n,n,false,Image.FORMAT_RGBA8); img.fill(Color(1,1,1,0))
	var ruido:=FastNoiseLite.new(); ruido.seed=40+tipo; ruido.frequency=.9
	var centro:=Vector2(46,64) if tipo==2 else Vector2(64,64)
	var raio: float=[40.0,24.0,19.0][tipo]
	for y in n:
		for x in n:
			var d:=Vector2(x,y)-centro
			var a:=atan2(d.y,d.x)
			# a borda ondula: raio diferente em cada direção
			var r: float=raio*(1.0+ruido.get_noise_2d(cos(a)*2.2,sin(a)*2.2)*(.30 if tipo==0 else .45))
			var falta:=r-d.length()
			if falta>-1.0: img.set_pixel(x,y,Color(1,1,1,clampf(falta/2.0+.5,0.0,1.0)))
	if tipo==2:
		for k in 24: _bola(img,Vector2(46+k*2.7,64+sin(k*.7)*2.0),maxf(1.2,13.0-k*.6))
		for k in 5: _bola(img,Vector2(rng.randf_range(100,122),64+rng.randf_range(-13,13)),rng.randf_range(1.5,4.0))
	else:
		for k in (16 if tipo==0 else 11):
			var a:=rng.randf()*TAU; var dist:=rng.randf_range(raio*1.15,60.0)
			var p:=centro+Vector2.from_angle(a)*dist
			_bola(img,p,rng.randf_range(1.2,5.0 if tipo==0 else 3.5))
			if rng.randf()<.4: _bola(img,centro+Vector2.from_angle(a)*(dist*.82),rng.randf_range(1.0,2.4))
	return _textura(img)

## Estouro do impacto: massa irregular, alguns fiapos tortos e curtos, muito pingo solto em volta.
## (Raios retos e iguais ficavam com cara de estrela de desenho.)
func _desenho_respingo() -> ImageTexture:
	var n:=128; var img:=Image.create(n,n,false,Image.FORMAT_RGBA8); img.fill(Color(1,1,1,0))
	var c:=Vector2(64,64)
	for k in 22: _bola(img,c+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0,19),rng.randf_range(3,10),rng.randf_range(.65,1.0))
	for k in 9:
		var a:=rng.randf()*TAU; var comp:=rng.randf_range(20,44); var grosso:=rng.randf_range(2.0,4.5); var entorta:=rng.randf_range(-.6,.6)
		for j in 12:
			var f:=j/11.0
			if f>.55 and rng.randf()<.35: continue            # o fio se parte em pingos
			_bola(img,c+Vector2.from_angle(a+entorta*f*f)*lerpf(12.0,comp,f),lerpf(grosso,.7,f)*rng.randf_range(.6,1.25),lerpf(1.0,.6,f))
	for k in 75:
		var d:=rng.randf_range(16,60)
		_bola(img,c+Vector2.from_angle(rng.randf()*TAU)*d,rng.randf_range(.6,3.4)*(1.0-d/90.0),rng.randf_range(.6,1.0))
	return _textura(img)

## Névoa: nuvem de pontinhos, mais densa no meio.
func _desenho_nevoa() -> ImageTexture:
	var n:=128; var img:=Image.create(n,n,false,Image.FORMAT_RGBA8); img.fill(Color(1,1,1,0))
	var ruido:=FastNoiseLite.new(); ruido.seed=91; ruido.frequency=.07
	for y in n:
		for x in n:
			var d:=Vector2(x-64,y-64).length()/60.0
			if d>=1.0: continue
			var v:=clampf(ruido.get_noise_2d(x,y)*1.4+.45,0.0,1.0)
			img.set_pixel(x,y,Color(1,1,1,v*pow(1.0-d,1.4)*.75))
	for k in 110:
		var p:=Vector2(64,64)+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*56.0
		_bola(img,p,rng.randf_range(.6,2.2),rng.randf_range(.5,.95))
	return _textura(img)
