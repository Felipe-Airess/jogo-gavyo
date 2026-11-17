extends SceneTree
## Edição offline de clipe (17/11): nas trilhas das clavículas, aproxima a
## rotação da média do Idle e conserva só FRACAO do desvio. Nada mais muda.
## Grava como clipe NOVO (<nome>_ombro); os aprovados ficam intactos.
## Uso: godot --headless --path godot-3d -s tools/clavicula_clipes.gd -- Walk,Sprint [fracao] [--salvar]
const DESTINO:="res://capitulo1/animacoes/biblioteca.res"
const OSSOS:=["LeftShoulder","RightShoulder"]
func _initialize() -> void: call_deferred("run")
func _trilha(a: Animation,osso: String) -> int:
 for t in a.get_track_count():
  if a.track_get_type(t)==Animation.TYPE_ROTATION_3D and String(a.track_get_path(t)).ends_with(":"+osso): return t
 return -1
func run() -> void:
 var args:=OS.get_cmdline_user_args()
 var nomes: PackedStringArray=args[0].split(",")
 var fracao:=float(args[1]) if args.size()>1 and args[1].is_valid_float() else .25
 var lib: AnimationLibrary=load(DESTINO)
 var idle: Animation=lib.get_animation("Idle")
 for nome in nomes:
  var orig: Animation=lib.get_animation(nome)
  var novo: Animation=orig.duplicate(true)
  for osso in OSSOS:
   var ti:=_trilha(idle,osso); var tn:=_trilha(novo,osso)
   if ti<0 or tn<0: print("SEM trilha ",osso," em ",nome); continue
   # Média do Idle (média normalizada de quatérnios no mesmo hemisfério).
   var soma:=Vector4.ZERO; var q0: Quaternion=idle.track_get_key_value(ti,0)
   for k in idle.track_get_key_count(ti):
    var q: Quaternion=idle.track_get_key_value(ti,k)
    if q.dot(q0)<0: q=-q
    soma+=Vector4(q.x,q.y,q.z,q.w)
   soma=soma.normalized(); var base:=Quaternion(soma.x,soma.y,soma.z,soma.w)
   var antes:=0.0; var depois:=0.0
   for k in novo.track_get_key_count(tn):
    var q: Quaternion=novo.track_get_key_value(tn,k)
    var r:=base.slerp(q,fracao)
    antes+=rad_to_deg(base.angle_to(q)); depois+=rad_to_deg(base.angle_to(r))
    novo.track_set_key_value(tn,k,r)
   var n:=novo.track_get_key_count(tn)
   print("CLAVICULA %s %s: desvio médio do Idle %.1f° -> %.1f°"%[nome,osso,antes/n,depois/n])
  var destino:=nome+"_ombro"
  if lib.has_animation(destino): lib.remove_animation(destino)
  lib.add_animation(destino,novo)
 if "--salvar" in args: print("SALVO erro=",ResourceSaver.save(lib,DESTINO))
 quit()
