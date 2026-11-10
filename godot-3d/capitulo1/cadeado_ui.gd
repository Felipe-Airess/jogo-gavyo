extends Control
## Cadeado de segredo da grade: quatro rodas numeradas.
## PC: setas ←→ escolhem a roda, ↑↓ giram, números escrevem e avançam,
## Enter testa, Backspace volta. Toque: ▲▼ em cada roda e o botão abrir.
## Só desenho e estado da UI; a regra (senha, abrir a grade) fica em fluxo.gd.

signal testar(codigo: String)
signal fechar
signal mudou

const LARG:=440.0
const ALT:=420.0
const RODA:=Vector2(64,118)
const COR_CORPO:=Color(.20,.21,.22)
const COR_BORDA:=Color(.42,.43,.42)
const COR_RODA:=Color(.78,.74,.62)
const COR_SEL:=Color(1,.74,.25)

var rodas:=[0,0,0,0]
var giro:=[0.0,0.0,0.0,0.0]   # valor exibido, animado até rodas[i]
var sel:=0
var tremor:=0.0
var aberto:=0.0               # 0..1: a haste sobe quando acerta
var titulo:=""
var botoes: Array[Button]=[]
var fonte: Font

func _init() -> void:
	custom_minimum_size=Vector2(LARG,ALT); size=custom_minimum_size
	mouse_filter=Control.MOUSE_FILTER_STOP
	fonte=ThemeDB.fallback_font
	for i in 4:
		for d in [-1,1]:
			var b:=_botao("▲" if d<0 else "▼",Vector2(64,48))
			b.position=_roda_pos(i)+Vector2(0,-52 if d<0 else RODA.y+4)
			b.pressed.connect(girar_roda.bind(i,-d))
	var ok:=_botao("ABRIR",Vector2(150,52)); ok.position=Vector2(LARG*.5+8,ALT-62)
	ok.pressed.connect(func(): testar.emit(codigo()))
	var sair:=_botao("FECHAR",Vector2(150,52)); sair.position=Vector2(LARG*.5-158,ALT-62)
	sair.pressed.connect(func(): fechar.emit())

func _botao(t: String,tam: Vector2) -> Button:
	var b:=Button.new(); b.text=t; b.size=tam; b.custom_minimum_size=tam; b.flat=true
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_color_override("font_color",Color(.9,.88,.8))
	b.add_theme_font_size_override("font_size",18)
	add_child(b); botoes.append(b); return b

func _roda_pos(i: int) -> Vector2:
	var total:=4*RODA.x+3*16
	return Vector2((LARG-total)*.5+i*(RODA.x+16),178)

func codigo() -> String:
	return "".join(rodas.map(func(v): return str(v)))

func reiniciar() -> void:
	rodas=[0,0,0,0]; sel=0; aberto=0.0; tremor=0.0
	for i in 4: giro[i]=0.0
	queue_redraw()

func girar_roda(i: int,passo: int) -> void:
	sel=i; rodas[i]=posmod(rodas[i]+passo,10); queue_redraw(); mudou.emit()

func escrever(d: int) -> void:
	rodas[sel]=d; sel=mini(sel+1,3); queue_redraw()

func voltar() -> void:
	sel=maxi(sel-1,0); rodas[sel]=0; queue_redraw()

func mover(passo: int) -> void:
	sel=clampi(sel+passo,0,3); queue_redraw()

func errou() -> void:
	tremor=.45

func acertou() -> void:
	aberto=.01

func _process(dt: float) -> void:
	if not visible: return
	var mudou:=false
	for i in 4:
		var alvo: float=rodas[i]
		var diff:=fposmod(alvo-float(giro[i])+5.0,10.0)-5.0
		if absf(diff)>.002:
			giro[i]=fposmod(float(giro[i])+diff*minf(1.0,dt*16.0),10.0); mudou=true
	if tremor>0: tremor=maxf(0,tremor-dt); mudou=true
	if aberto>0 and aberto<1: aberto=minf(1,aberto+dt*4); mudou=true
	if mudou: queue_redraw()

func _draw() -> void:
	var dx:=sin(tremor*70.0)*tremor*18.0
	draw_set_transform(Vector2(dx,0))
	# Haste (arco) do cadeado.
	var c:=Vector2(LARG*.5,96-aberto*22)
	draw_arc(c,92,PI,TAU,32,COR_BORDA,20,true)
	draw_arc(c,92,PI,TAU,32,Color(.6,.6,.58),6,true)
	draw_line(c+Vector2(-92,0),c+Vector2(-92,28+aberto*22),COR_BORDA,20)
	draw_line(c+Vector2(92,0),c+Vector2(92,28+aberto*22),COR_BORDA,20)
	# Corpo.
	var corpo:=Rect2(20,90,LARG-40,ALT-100)
	draw_rect(corpo,COR_CORPO)
	draw_rect(corpo,COR_BORDA,false,4)
	draw_rect(Rect2(corpo.position+Vector2(6,6),Vector2(corpo.size.x-12,8)),Color(1,1,1,.06))
	draw_string(fonte,Vector2(0,118),titulo,HORIZONTAL_ALIGNMENT_CENTER,LARG,15,Color(.8,.78,.7))
	# Rodas.
	for i in 4:
		var p:=_roda_pos(i)
		var r:=Rect2(p,RODA)
		draw_rect(r,Color(.08,.08,.08))
		var g: float=giro[i]; var base:=floori(g); var frac:=g-base
		for k in range(-2,3):
			var v:=posmod(base+k,10)
			var y: float=RODA.y*.5+(k-frac)*38.0
			if y<6 or y>RODA.y-6: continue
			var luz:=1.0-absf(y-RODA.y*.5)/(RODA.y*.5)
			var cor:=COR_RODA.darkened(.75-.75*luz)
			draw_string(fonte,p+Vector2(0,y+13),str(v),HORIZONTAL_ALIGNMENT_CENTER,RODA.x,34,cor)
		# Sombra cilíndrica: escurece em cima e embaixo.
		for s in 6:
			var a:=.45*(1.0-s/6.0)
			draw_rect(Rect2(p+Vector2(0,s*4),Vector2(RODA.x,4)),Color(0,0,0,a))
			draw_rect(Rect2(p+Vector2(0,RODA.y-(s+1)*4),Vector2(RODA.x,4)),Color(0,0,0,a))
		draw_line(p+Vector2(0,RODA.y*.5-20),p+Vector2(RODA.x,RODA.y*.5-20),Color(1,1,1,.12),1)
		draw_line(p+Vector2(0,RODA.y*.5+20),p+Vector2(RODA.x,RODA.y*.5+20),Color(1,1,1,.12),1)
		var borda:=COR_SEL if i==sel else COR_BORDA
		draw_rect(r,borda,false,3 if i==sel else 2)
		# Setas desenhadas atrás dos botões transparentes.
		var cx:=p.x+RODA.x*.5
		draw_colored_polygon(PackedVector2Array([Vector2(cx,p.y-44),Vector2(cx-14,p.y-16),Vector2(cx+14,p.y-16)]),borda)
		var yb:=p.y+RODA.y
		draw_colored_polygon(PackedVector2Array([Vector2(cx,yb+44),Vector2(cx-14,yb+16),Vector2(cx+14,yb+16)]),borda)
	# Fundo dos botões de baixo.
	for b in botoes.slice(8):
		draw_rect(Rect2(b.position,b.size),Color(.32,.12,.10) if b.text=="ABRIR" else Color(.14,.14,.15))
		draw_rect(Rect2(b.position,b.size),COR_BORDA,false,2)
