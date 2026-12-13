extends Control
## Contador de combo carniceiro: número em sangue que pulsa a cada golpe, respinga e escorre.
var golpes:=0; var nivel:=0; var nome:=""; var resta:=1.0     # resta: 1 → 0, quanto falta para o combo zerar
var _pulo:=0.0; var _alfa:=0.0; var _t:=0.0; var _gotas: Array=[]; var _manchas: Array=[]
var _rng:=RandomNumberGenerator.new()
var _tela: ColorRect; var _sangue:=0.0; var _pancada:=0.0
## Quanto a tela fica suja em cada nível.
const SUJEIRA:=[0.0,.18,.44,1.0]
## Sangue nas bordas: manchas e fios que descem do alto, mais fundo quanto maior a sujeira. O meio fica limpo.
const SHADER:="""
shader_type canvas_item;
uniform float sujeira = 0.0;
uniform float pancada = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float ruido(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
void fragment(){
 vec2 uv=UV;
 vec2 d=(uv-0.5)*vec2(1.0,1.08);
 float borda=smoothstep(0.66-0.18*sujeira, 0.78, length(d));
 float n=ruido(uv*vec2(14.0,9.0))*0.65+ruido(uv*vec2(43.0,27.0))*0.35;
 float manchas=smoothstep(0.78-0.34*sujeira, 0.86-0.34*sujeira, n+borda*0.42) *smoothstep(0.42,0.68,length(d));
 float coluna=floor(uv.x*70.0);
 float tem=step(1.0-0.5*sujeira, h(vec2(coluna,3.0)));
 float desce=(0.05+0.30*h(vec2(coluna,7.0)))*sujeira*(0.85+0.15*sin(TIME*0.7+coluna));
 float meio=abs(fract(uv.x*70.0)-0.5);
 float fio=tem*step(meio,0.26)*step(uv.y,desce);
 float gota=tem*smoothstep(0.55,0.35,length(vec2((fract(uv.x*70.0)-0.5),(uv.y-desce)*40.0)));
 float a=max(max(manchas*0.85, max(fio,gota)*0.9), borda*sujeira*(0.42+0.33*pancada));
 vec3 cor=mix(vec3(0.20,0.0,0.0), vec3(0.55,0.01,0.01), ruido(uv*22.0));
 COLOR=vec4(cor, a*step(0.01,sujeira));
}
"""
const LARGURA:=330.0
const CORES:=[Color(.62,.07,.06),Color(.74,.04,.03),Color(.86,.02,.02),Color(1.0,.05,.02)]

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _tela=ColorRect.new(); _tela.mouse_filter=Control.MOUSE_FILTER_IGNORE; _tela.show_behind_parent=true
 var sh:=Shader.new(); sh.code=SHADER
 var mat:=ShaderMaterial.new(); mat.shader=sh; _tela.material=mat; add_child(_tela)

## Mais um golpe acertado.
func acertou(total: int,qual_nivel: int,texto: String) -> void:
 golpes=total; var subiu:=qual_nivel>nivel; nivel=qual_nivel; nome=texto
 _pulo=1.0 if subiu else .6; _alfa=1.0
 if nivel>=2: _pancada=1.0
 if golpes<2: return
 var forca:=nivel+(2 if subiu else 0)
 for i in 3+forca*3:                                   # respingos em volta do número
  _manchas.append({"p":Vector2(_rng.randf_range(-130,130),_rng.randf_range(-70,45)),"r":_rng.randf_range(1.5,4.0+forca*1.6),"a":1.0})
 for i in 2+forca:                                     # fios que começam a escorrer
  _gotas.append({"x":_rng.randf_range(-105,105),"y":_rng.randf_range(14,54),"tam":0.0,"max":_rng.randf_range(18,40+forca*22),"v":_rng.randf_range(22,70),"l":_rng.randf_range(2.0,4.5+nivel),"a":1.0})
 while _gotas.size()>46: _gotas.pop_front()
 while _manchas.size()>60: _manchas.pop_front()

func zerar() -> void: golpes=0; nivel=0

func _process(dt: float) -> void:
 _t+=dt; _pulo=maxf(0.0,_pulo-dt*4.0); _pancada=maxf(0.0,_pancada-dt*3.0)
 var quer: float=SUJEIRA[nivel] if golpes>=2 else 0.0
 _sangue=move_toward(_sangue,quer,dt*(1.6 if quer>_sangue else .45))     # suja rápido, limpa devagar
 _tela.size=get_viewport_rect().size
 _tela.material.set_shader_parameter("sujeira",_sangue); _tela.material.set_shader_parameter("pancada",_pancada)
 if golpes<2: _alfa=maxf(0.0,_alfa-dt*1.4)
 for g in _gotas:
  g.tam=minf(g.max,g.tam+g.v*dt); g.v=maxf(5.0,g.v*(1.0-dt*.9))      # escorre rápido e vai parando
  if g.tam>=g.max-.5 or golpes<2: g.a-=dt*.45
 for m in _manchas: m.a-=dt*(.22 if golpes>=2 else 1.2)
 _gotas=_gotas.filter(func(g): return g.a>0.0); _manchas=_manchas.filter(func(m): return m.a>0.0)
 queue_redraw()

func _draw() -> void:
 if _alfa<=0.0: return
 var fonte:=ThemeDB.fallback_font
 var centro:=Vector2(get_viewport_rect().size.x-LARGURA*.5-20.0,118.0)
 if nivel>=2: centro+=Vector2(sin(_t*53.0),cos(_t*47.0))*(nivel-1)*1.3      # nos níveis altos o número treme
 var cor: Color=CORES[nivel]
 for m in _manchas: draw_circle(centro+m.p,m.r,Color(.32,0.0,0.0,m.a*.85*_alfa))
 for g in _gotas:
  var de: Vector2=centro+Vector2(g.x,g.y); var ate: Vector2=de+Vector2(0,g.tam)
  var c:=Color(cor.r*.72,0.0,0.0,g.a*_alfa)
  draw_line(de,ate,c,g.l); draw_circle(ate,g.l*.85,c)
 var tam:=int(66+nivel*8+_pulo*26)
 draw_set_transform(centro,-.07,Vector2.ONE)
 _texto(fonte,"%d"%golpes,Vector2(0,10),tam,cor)
 _texto(fonte,nome,Vector2(0,48),int(24+nivel*3+_pulo*6),cor.lightened(.12))
 draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
 if golpes>=2:                                         # filete que mostra o tempo para o combo morrer
  draw_rect(Rect2(centro+Vector2(-80,62),Vector2(160*resta,4)),Color(cor.r,0.0,0.0,.9))

func _texto(fonte: Font,t: String,onde: Vector2,tam: int,cor: Color) -> void:
 var p:=onde+Vector2(-LARGURA*.5,0)
 draw_string_outline(fonte,p+Vector2(3,4),t,HORIZONTAL_ALIGNMENT_CENTER,LARGURA,tam,16,Color(0,0,0,.75*_alfa))
 draw_string_outline(fonte,p,t,HORIZONTAL_ALIGNMENT_CENTER,LARGURA,tam,9,Color(.2,0,0,_alfa))
 draw_string_outline(fonte,p,t,HORIZONTAL_ALIGNMENT_CENTER,LARGURA,tam,3,Color(cor.r,cor.g,cor.b,_alfa))       # engrossa a letra
 draw_string(fonte,p,t,HORIZONTAL_ALIGNMENT_CENTER,LARGURA,tam,Color(cor.r,cor.g,cor.b,_alfa))
