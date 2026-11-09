extends RefCounted
## Caminho claro (decisão de Felipe, 09/11/2026: "o caminho que tu tem que
## seguir não tá muito claro" → luz mais forte, placas de saída acesas,
## marcador no Tab e pensamentos mais cedo).
##  - Rota de cada etapa calculada numa grade A* própria do térreo, que trata
##    portas como passagem (portas fechadas não somem do caminho).
##  - Lâmpadas a até 3,5 m da rota: nunca queimadas nem falhando, mais fortes.
##  - Placas verdes "SAÍDA" acesas, com seta, na rota do pátio de química ao
##    portão (a fuga final).
##  - Marcador do objetivo (HUD, segurando [Tab]): próximo ponto da rota.
## Só monta cenário e calcula pontos; nunca escreve pose de osso.

const LUZ_ROTA:=1.6          # multiplicador das lâmpadas na rota
const RAIO_LUZ:=3.5
const PLACA_A_CADA:=11.0
const VERDE:=Color(.2,1.0,.45)

var game: Node3D
var grade_superior: AStarGrid2D
var grade: AStarGrid2D
var rotas: Dictionary={}      # etapa → PackedVector3Array (térreo)
var placas: Array[Node3D]=[]
var _cache_ate:=-1.0
var _cache: Vector3
var _cache_obj:=""

func setup(owner_game: Node3D) -> void:
 game=owner_game
 _montar_grade()
 var s=game.school
 var porta_cozinha: Vector3=game.cozinha.porta if game.cozinha!=null and game.cozinha.estado!="feito" else s.spawn
 rotas["cozinha"]=rota(s.spawn,porta_cozinha)
 rotas["bolsa"]=rota(porta_cozinha,s.stairs_bottom)
 rotas["ritual"]=rota(s.stairs_bottom,s.ritual_approach)
 rotas["portao"]=rota(s.ritual_approach,s.gate_at)
 _reforcar_luzes()
 _placas_de_saida(rotas["portao"])

## Grade do térreo (células de 0,5 m). Portas contam como passagem.
func _montar_grade() -> void:
 var s=game.school
 grade=_grade_do_andar(0.0)
 grade_superior=_grade_do_andar(s.LEVEL)

func _grade_do_andar(altura: float) -> AStarGrid2D:
 var s=game.school
 var grid=AStarGrid2D.new()
 var area: Rect2=s.limites().grow(2)
 grid.region=Rect2i(floori(area.position.x*2),floori(area.position.y*2),ceili(area.size.x*2),ceili(area.size.y*2))
 grid.cell_size=Vector2(.5,.5)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for body in s.find_children("*","StaticBody3D",true,false):
  if body.has_meta("door") or (body.collision_layer & 1)==0: continue
  var shape: CollisionShape3D=null
  for child in body.get_children():
   if child is CollisionShape3D: shape=child; break
  if shape==null or not shape.shape is BoxShape3D: continue
  var size: Vector3=shape.shape.size
  var mundo: Vector3=body.global_basis.x.abs()*size.x+body.global_basis.y.abs()*size.y+body.global_basis.z.abs()*size.z
  var at: Vector3=body.to_global(shape.position)
  if at.y+mundo.y*.5<altura+.3 or at.y-mundo.y*.5>altura+1.7: continue
  for x in range(ceili((at.x-mundo.x*.5-.2)*2),floori((at.x+mundo.x*.5+.2)*2)+1):
   for z in range(ceili((at.z-mundo.z*.5-.2)*2),floori((at.z+mundo.z*.5+.2)*2)+1):
    var c:=Vector2i(x,z)
    if grid.is_in_boundsv(c): grid.set_point_solid(c,true)

 if altura>1.0:
  for x in range(grid.region.position.x,grid.region.end.x):
   for z in range(grid.region.position.y,grid.region.end.y):
    var cell=s.celula_de(Vector3(x*.5,altura,z*.5))
    if s.andares[1].e_vazio(cell.x,cell.y):grid.set_point_solid(Vector2i(x,z),true)
 return grid

func _celula(p: Vector3,grid: AStarGrid2D=null) -> Vector2i:
 if grid==null:grid=grade
 var c:=Vector2i(roundi(p.x*2),roundi(p.z*2))
 if not grid.is_in_boundsv(c) or not grid.is_point_solid(c): return c
 # Ponto dentro de algo sólido: a célula livre mais próxima.
 for r in range(1,6):
  for dx in range(-r,r+1):
   for dz in [-r,r]:
    for v in [Vector2i(c.x+dx,c.y+dz),Vector2i(c.x+dz,c.y+dx)]:
     if grid.is_in_boundsv(v) and not grid.is_point_solid(v): return v
 return c

## Rota no térreo entre dois pontos (pontos a cada 0,5 m).
func rota(a: Vector3,b: Vector3) -> PackedVector3Array:
 return _rota_no_andar(a,b,grade,0.0)
func rota_superior(a: Vector3,b: Vector3) -> PackedVector3Array:
 return _rota_no_andar(a,b,grade_superior,game.school.LEVEL)
func _rota_no_andar(a: Vector3,b: Vector3,grid: AStarGrid2D,altura: float) -> PackedVector3Array:
 var saida:=PackedVector3Array()
 var ca:=_celula(a,grid); var cb:=_celula(b,grid)
 if not grid.is_in_boundsv(ca) or not grid.is_in_boundsv(cb): return saida
 for p in grid.get_point_path(ca,cb,true): saida.append(Vector3(p.x,altura,p.y))
 return saida

func _perto_da_rota(p: Vector3,raio: float) -> bool:
 for r in rotas.values():
  for i in range(0,r.size(),2):
   var q: Vector3=r[i]
   if absf(q.x-p.x)<raio and absf(q.z-p.z)<raio and Vector2(q.x-p.x,q.z-p.z).length()<raio: return true
 return false

func _reforcar_luzes() -> void:
 var s=game.school
 for item in s.lampadas:
  var luz: OmniLight3D=item["luz"]
  if luz.global_position.y>s.LEVEL*1.3: continue   # só o térreo (lâmpadas no teto ~3 m)
  if not _perto_da_rota(luz.global_position,RAIO_LUZ): continue
  item["rota"]=true
  s.lampadas_falhando.erase(item)
  if item["lampada"].has_meta("queimada"): item["lampada"].remove_meta("queimada")
  luz.visible=true
  luz.light_energy=float(item["energia"])*LUZ_ROTA
  luz.omni_range=luz.omni_range*1.15

## Placas verdes acesas ao longo da fuga: uma ~2 m antes de cada curva, com a
## seta para o lado da curva, e "↑" nas retas longas.
func _placas_de_saida(r: PackedVector3Array) -> void:
 if r.size()<8: return
 var ultima:=-1000.0
 var andado:=PackedFloat32Array([0.0])
 for i in range(1,r.size()): andado.append(andado[i-1]+r[i].distance_to(r[i-1]))
 var i:=6
 while i<r.size()-6:
  var tras: Vector3=(r[i]-r[i-6]); tras.y=0
  var frente: Vector3=(r[i+6]-r[i]); frente.y=0
  var vira: float=tras.normalized().cross(frente.normalized()).y
  var curva: bool=absf(vira)>.6 and tras.normalized().dot(frente.normalized())<.75
  if curva and andado[i]-ultima>4.0:
   var j: int=maxi(1,i-4)
   _nova_placa(r,j,"← SAÍDA" if vira>0 else "SAÍDA →")
   ultima=andado[i]; i+=8; continue
  if andado[i]-ultima>PLACA_A_CADA and andado[i]>4.0:
   _nova_placa(r,i,"SAÍDA ↑"); ultima=andado[i]
  i+=1

func _nova_placa(r: PackedVector3Array,i: int,seta: String) -> void:
 var frente: Vector3=(r[mini(i+1,r.size()-1)]-r[maxi(i-3,0)]); frente.y=0
 if frente.length()<.01: return
 placas.append(_placa(r[i],frente.normalized(),seta))

func _placa(at: Vector3,frente: Vector3,texto: String) -> Node3D:
 var s=game.school
 var no=Node3D.new(); s.add_child(no)
 no.position=Vector3(at.x,2.45,at.z)
 # A face com o texto fica de frente para quem vem pela rota.
 no.rotation.y=atan2(-frente.x,-frente.z)
 var verde=StandardMaterial3D.new(); verde.albedo_color=Color(.05,.35,.12)
 verde.emission_enabled=true; verde.emission=VERDE; verde.emission_energy_multiplier=2.2
 var caixa=MeshInstance3D.new(); var m=BoxMesh.new(); m.size=Vector3(.95,.34,.07); caixa.mesh=m
 caixa.material_override=verde; no.add_child(caixa)
 var rotulo=Label3D.new(); rotulo.text=texto; rotulo.font=load("res://prototipo/interface.ttf")
 rotulo.font_size=56; rotulo.pixel_size=.0045; rotulo.modulate=Color(.95,1,.95)
 rotulo.outline_size=0; rotulo.position=Vector3(0,0,.035); rotulo.double_sided=false
 rotulo.shaded=false; no.add_child(rotulo)
 if s.ceu_aberto(at):
  var poste=MeshInstance3D.new(); var pm=BoxMesh.new(); pm.size=Vector3(.06,2.35,.06); poste.mesh=pm
  var cinza=StandardMaterial3D.new(); cinza.albedo_color=Color(.3,.31,.33); poste.material_override=cinza
  poste.position=Vector3(0,-1.25,-.04); no.add_child(poste)
 else:
  var haste=MeshInstance3D.new(); var hm=BoxMesh.new(); hm.size=Vector3(.02,.5,.02); haste.mesh=hm
  haste.position=Vector3(0,.37,0); no.add_child(haste)
 # Sem OmniLight: na compatibilidade cada luz extra custa uma passada por
 # objeto (desempenho já foi problema). A emissão basta para ler no escuro.
 no.set_meta("texto",texto)
 return no

## Onde fica o objetivo atual (posição final).
func alvo() -> Vector3:
 if game.fluxo!=null: return game.fluxo.alvo()
 var s=game.school
 match _objetivo():
  "cozinha": return game.cozinha.porta
  "bolsa": return game.objectives.bag_door.global_position
  "ritual": return s.ritual_approach
  _: return s.gate_at

func _objetivo() -> String:
 return game.medo.objetivo() if game.medo!=null else "portao"

func nome_objetivo() -> String:
 if game.fluxo!=null:
  return game.fluxo.objetivo()
 match _objetivo():
  "cozinha": return "Cozinha"
  "bolsa": return "Sala do 3º Informática"
  "ritual": return "Pátio de química"
  _: return "Portão 1"

## Próximo ponto para o marcador: ~6 m à frente na rota até o objetivo.
## Mudando de andar, primeiro a escada.
func proximo_ponto() -> Vector3:
 var s=game.school
 var p: Vector3=game.player.position
 var final: Vector3=alvo()
 var em_cima: bool=p.y>s.LEVEL*.5
 var alvo_em_cima: bool=final.y>s.LEVEL*.5
 if em_cima!=alvo_em_cima:
  if game.fluxo!=null and not game.fluxo.grade_aberta and not em_cima: return game.fluxo.degraus[0]
  final=s.stairs_top if em_cima else s.stairs_bottom
 if em_cima:
  if p.y>6:return final
  var superior:=rota_superior(p,final)
  var total:=0.0
  for i in range(1,superior.size()):
   total+=superior[i-1].distance_to(superior[i])
   if total>=6:return superior[i]
  return final
 var obj:=_objetivo()
 if obj==_cache_obj and game.elapsed<_cache_ate: return _cache
 var r:=rota(p,final)
 var ponto: Vector3=final
 var andado:=0.0
 for i in range(1,r.size()):
  andado+=r[i].distance_to(r[i-1])
  if andado>=6.0: ponto=r[i]; break
 _cache=Vector3(ponto.x,0,ponto.z) if ponto!=final else final
 _cache_ate=game.elapsed+.4; _cache_obj=obj
 return _cache

func distancia() -> float:
 return game.player.position.distance_to(alvo())
