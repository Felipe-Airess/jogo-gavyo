extends RefCounted
## Queda com física para um lutador: cada junta é um ponto que cai (Verlet), os ossos são varetas de
## tamanho fixo, e o esqueleto é virado para acompanhar os pontos. Sem motor de ragdoll: assim as
## juntas têm limite (o manto é preso nas pernas e vira asa se elas abrem) e o resultado é o mesmo
## em qualquer motor de física.
const JUNTAS:=["Hips","Spine","UpperChest","Head","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand",
 "LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"]
const RAIO:={"Hips":.13,"Spine":.12,"UpperChest":.14,"Head":.13,"LeftHand":.04,"RightHand":.04,"LeftFoot":.06,"RightFoot":.06}
const VARETAS:=[["Hips","Spine"],["Spine","UpperChest"],["UpperChest","Head"],["Hips","UpperChest"],
 ["UpperChest","LeftUpperArm"],["UpperChest","RightUpperArm"],["LeftUpperArm","RightUpperArm"],["Spine","LeftUpperArm"],["Spine","RightUpperArm"],
 ["Hips","LeftUpperLeg"],["Hips","RightUpperLeg"],["LeftUpperLeg","RightUpperLeg"],["Spine","LeftUpperLeg"],["Spine","RightUpperLeg"],
 ["LeftUpperArm","LeftLowerArm"],["LeftLowerArm","LeftHand"],["RightUpperArm","RightLowerArm"],["RightLowerArm","RightHand"],
 ["LeftUpperLeg","LeftLowerLeg"],["LeftLowerLeg","LeftFoot"],["RightUpperLeg","RightLowerLeg"],["RightLowerLeg","RightFoot"]]
## [a, b, mínimo, máximo] em fração da distância de partida (0 = sem limite) ou metros fixos.
const LIMITES:=[["Head","Spine",.88,1.04]]
const JOELHOS_MAX:=.42; const PES_MAX:=.55
## Osso → junta para onde ele aponta.
const APONTA:={"Spine":"UpperChest","LeftUpperArm":"LeftLowerArm","LeftLowerArm":"LeftHand","RightUpperArm":"RightLowerArm","RightLowerArm":"RightHand",
 "LeftUpperLeg":"LeftLowerLeg","LeftLowerLeg":"LeftFoot","RightUpperLeg":"RightLowerLeg","RightLowerLeg":"RightFoot"}
const TRES:={"Hips":["Spine","Hips","LeftUpperLeg","RightUpperLeg"],"UpperChest":["Head","UpperChest","LeftUpperArm","RightUpperArm"]}
const G:=9.8; const PASSOS:=3; const VOLTAS:=8
var quem: CharacterBody3D; var sk: Skeleton3D
var p:={}; var antes:={}; var tam: Array=[]; var q0:={}; var g0: Array[Basis]=[]
var plano:=true                    # só na vista de lado: o corpo fica no plano da luta
var aberto:={}                     # quanto cada junta já começou afastada desse plano
var barrar: Callable               # opcional: (nome, junta, raio, procurar) -> junta empurrada para fora de parede
var joelhos:=0.0; var pes:=0.0; var chao:=0.0; var linha:=0.0; var limites:=Vector2.ZERO; var tempo:=0.0

func _init(ator: CharacterBody3D,velocidades: Dictionary,dt: float,x_min: float,x_max: float) -> void:
 quem=ator; sk=ator.model.find_children("*","Skeleton3D",true,false)[0]
 chao=ator.global_position.y; linha=ator.global_position.z; limites=Vector2(x_min,x_max)
 var inv: Transform3D=sk.global_transform.affine_inverse()
 for n in JUNTAS:
  p[n]=ator.bone_point(n); q0[n]=inv*(p[n] as Vector3)
  var v: Vector3=velocidades.get(n,velocidades.get("",Vector3.ZERO))
  antes[n]=p[n]-v*(dt/PASSOS)
  aberto[n]=absf((p[n] as Vector3).z-linha)
  # Deitado, há juntas que já nascem dentro do chão. Sobem sem ganhar velocidade (senão o chão as catapulta).
  var fundo: float=chao+float(RAIO.get(n,.08))-(p[n] as Vector3).y
  if fundo>0.0: p[n]+=Vector3(0,fundo,0); antes[n]+=Vector3(0,fundo,0)
 for i in sk.get_bone_count(): g0.append(sk.get_bone_global_pose(i).basis)
 # quem se joga está com as pernas abertas: o limite fecha aos poucos, sem puxão
 joelhos=(p.LeftLowerLeg as Vector3).distance_to(p.RightLowerLeg); pes=(p.LeftFoot as Vector3).distance_to(p.RightFoot)
 for v in VARETAS: tam.append((p[v[0]] as Vector3).distance_to(p[v[1]]))
 for l in LIMITES: tam.append((p[l[0]] as Vector3).distance_to(p[l[1]]))

func _vareta(a: String,b: String,minimo: float,maximo: float) -> void:
 var d: Vector3=p[b]-p[a]; var c:=d.length()
 if c<.0001: return
 var alvo:=clampf(c,minimo,maximo)
 if alvo==c: return
 var corr:=d*((c-alvo)/c*.5)
 p[a]+=corr; p[b]-=corr

## Referencial de três pontos: [acima, abaixo, esquerda, direita].
func _ref(pt: Dictionary,n: Array) -> Basis:
 var cima: Vector3=((pt[n[0]] as Vector3)-(pt[n[1]] as Vector3)).normalized()
 var lado: Vector3=(pt[n[2]] as Vector3)-(pt[n[3]] as Vector3)
 lado=(lado-cima*lado.dot(cima)).normalized()
 return Basis(lado,cima,lado.cross(cima))

## Para onde o peito está virado (mundo).
func frente() -> Vector3: return _ref(p,TRES.UpperChest).z

## Joelho só dobra para a frente do corpo e cotovelo para trás. A correção não move o centro de massa
## (quem empurra o joelho puxa as pontas de volta): sem isso o corpo deitado levitava.
func _dobra(topo: String,meio: String,ponta: String,para: Vector3,sinal: float) -> void:
 var m: Vector3=((p[topo] as Vector3)+(p[ponta] as Vector3))*.5
 var d: float=((p[meio] as Vector3)-m).dot(para)*sinal
 if d>=-.02: return                      # reto pode; do avesso não
 var corr:=para*sinal*(-.02-d)*.3
 for par in [[meio,corr],[topo,-corr*.5],[ponta,-corr*.5]]:
  p[par[0]]+=par[1]; antes[par[0]]+=par[1]

## Pancada num boneco já caído: velocidade extra (m/s) numa junta.
func empurrar(junta: String,v: Vector3) -> void: antes[junta]-=v/(60.0*PASSOS)

## Quem cai já encostado começa com parte do corpo dentro da parede: afasta o corpo INTEIRO, parado, antes de cair.
func _desencostar() -> void:
 for vez in 2:
  var d:=Vector3.ZERO
  for n in JUNTAS:
   var c: Vector3=barrar.call(n,p[n],float(RAIO.get(n,.08)),true)-(p[n] as Vector3)
   if c.length()>d.length(): d=c
  if d==Vector3.ZERO: return
  for n in JUNTAS: p[n]+=d; antes[n]+=d

func passo(dt: float) -> void:
 if tempo==0.0 and barrar.is_valid(): _desencostar()
 tempo+=dt
 var h:=dt/PASSOS
 for s in PASSOS:
  for n in JUNTAS:
   var v: Vector3=((p[n] as Vector3)-(antes[n] as Vector3))*.996
   antes[n]=p[n]; p[n]+=v+Vector3(0,-G*h*h,0)
  for k in VOLTAS:
   for i in VARETAS.size(): _vareta(VARETAS[i][0],VARETAS[i][1],tam[i],tam[i])
   for i in LIMITES.size():
    var l: Array=LIMITES[i]; var t: float=tam[VARETAS.size()+i]
    _vareta(l[0],l[1],t*l[2],t*l[3])
   _vareta("LeftLowerLeg","RightLowerLeg",.12,maxf(JOELHOS_MAX,joelhos-tempo*.8))
   _vareta("LeftFoot","RightFoot",.10,maxf(PES_MAX,pes-tempo*1.2))
   _vareta("Hips","LeftFoot",.42,9.0); _vareta("Hips","RightFoot",.42,9.0)
   _vareta("LeftUpperArm","LeftHand",.2,9.0); _vareta("RightUpperArm","RightHand",.2,9.0)
   for n in JUNTAS:
    var r: float=RAIO.get(n,.08)
    var pt: Vector3=p[n]
    if pt.y<chao+r:
     pt.y=chao+r
     var a: Vector3=antes[n]; antes[n]=Vector3(lerpf(a.x,pt.x,.12),a.y,lerpf(a.z,pt.z,.12))   # atrito
    pt.x=clampf(pt.x,limites.x,limites.y)
    if plano:      # braço aberto fecha aos poucos: puxado de uma vez, o corpo saía voando
     var folga: float=maxf(.45,float(aberto[n])-tempo*.8)
     pt.z=clampf(pt.z,linha-folga,linha+folga)
    if barrar.is_valid():        # parede e pilar, como o chão: resolvidos junto com os ossos (depois, o corpo era arremessado)
     var fora: Vector3=barrar.call(n,pt,r,k==0)
     if fora!=pt:
      var nn: Vector3=(fora-pt).normalized(); pt=fora                  # some só o movimento contra a parede
      var a2: Vector3=antes[n]; antes[n]=a2+nn*(fora-a2).dot(nn)
    p[n]=pt
 # a coluna fica no plano da luta (virado para o fundo, o corpo sumia de comprido na tela)
  for n in (["Hips","Spine","UpperChest","Head"] if plano else []):
   var pt: Vector3=p[n]; var dz: float=(linha-pt.z)*.04; pt.z+=dz; p[n]=pt; antes[n]+=Vector3(0,0,dz*.5)
  var fq:=_ref(p,TRES.Hips).z; var fp:=_ref(p,TRES.UpperChest).z
  for l in ["Left","Right"]:
   _dobra(l+"UpperLeg",l+"LowerLeg",l+"Foot",fq,1.0)
   _dobra(l+"UpperArm",l+"LowerArm",l+"Hand",fp,-1.0)
 _vestir()

## Vira os ossos para os pontos.
func _vestir() -> void:
 var inv: Transform3D=sk.global_transform.affine_inverse()
 var q:={}
 for n in JUNTAS: q[n]=inv*(p[n] as Vector3)
 var g: Array[Basis]=[]; var d: Array[Basis]=[]
 for i in sk.get_bone_count():
  var nome:=sk.get_bone_name(i); var pai:=sk.get_bone_parent(i)
  var herdado: Basis=Basis.IDENTITY if pai<0 else d[pai]
  var b: Basis=herdado*g0[i]
  if TRES.has(nome):
   b=_ref(q,TRES[nome])*_ref(q0,TRES[nome]).inverse()*g0[i]
  elif APONTA.has(nome):
   var tinha: Vector3=(herdado*((q0[APONTA[nome]] as Vector3)-(q0[nome] as Vector3))).normalized()
   var quer: Vector3=((q[APONTA[nome]] as Vector3)-(q[nome] as Vector3)).normalized()
   b=Basis(Quaternion(tinha,quer))*b
  b=b.orthonormalized()
  g.append(b); d.append(b*g0[i].inverse())
  var local: Basis=b if pai<0 else g[pai].inverse()*b
  sk.set_bone_pose_rotation(i,local.get_rotation_quaternion())
  if nome=="Hips":
   sk.set_bone_pose_position(i,q[nome] if pai<0 else sk.get_bone_global_pose(pai).affine_inverse()*(q[nome] as Vector3))

## Parou de rolar?
func assentou() -> bool:
 var m:=0.0
 for n in ["Hips","UpperChest","Head"]: m=maxf(m,((p[n] as Vector3)-(antes[n] as Vector3)).length())
 return tempo>.5 and m<.004
