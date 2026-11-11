extends SceneTree
## Exporta o Miguel EXATAMENTE como no jogo (malha, skin, esqueleto com nomes
## do perfil humanoide do Godot e postura de repouso do jogo) mais clipes da
## biblioteca já retargetados para o corpo dele, para editar no Blender.
## Uso: godot --headless --path . -s tools/exportar_miguel_blender.gd -- <saida.glb> [--modelo=id] [clipe ...]
## --modelo: id do catálogo (padrão miguel; ex. cultista). Sem clipes: U_MortePunhal e Idle.
## Lê; não altera assets do jogo.
const DEF:=preload("res://capitulo1/modelos_definitivos.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var args:=OS.get_cmdline_user_args()
 var saida: String=args[0] if args.size()>0 else "user://miguel.glb"
 var id:="miguel"
 var clipes: Array=[]
 for x in args.slice(1):
  if x.begins_with("--modelo="): id=x.substr(9)
  else: clipes.append(x)
 if clipes.is_empty(): clipes=["U_MortePunhal","Idle"]
 var raiz:=Node3D.new(); raiz.name=id.capitalize(); root.add_child(raiz)
 var modelo: Node3D=DEF.instantiate(id); raiz.add_child(modelo); modelo.name="Modelo"
 for ap in modelo.find_children("*","AnimationPlayer",true,false): ap.get_parent().remove_child(ap); ap.free()
 var ap:=AnimationPlayer.new(); ap.name="AnimationPlayer"; raiz.add_child(ap); ap.root_node=NodePath("..")
 var lib_jogo: AnimationLibrary=load("res://capitulo1/animacoes/biblioteca.res")
 var lib:=AnimationLibrary.new()
 for c in clipes:
  var a: Animation=lib_jogo.get_animation(c).duplicate(true)
  # Só trilhas que existem neste modelo.
  for t in range(a.get_track_count()-1,-1,-1):
   var np: NodePath=a.track_get_path(t)
   var no=modelo.get_node_or_null(NodePath(String(np).get_slice(":",0)))
   if no==null or (no is Skeleton3D and no.find_bone(String(np).get_slice(":",1))<0): a.remove_track(t); continue
   # O exportador glTF resolve a partir da raiz da cena, não do root_node.
   a.track_set_path(t,NodePath("Modelo/"+String(np)))
  lib.add_animation(c,a)
  print("CLIPE ",c," trilhas=",a.get_track_count()," dur=%.2f"%a.length)
 ap.add_animation_library("",lib)
 var sk: Skeleton3D=modelo.find_children("*","Skeleton3D",true,false)[0]
 print("ESQUELETO ",modelo.get_path_to(sk)," ossos=",sk.get_bone_count())
 var doc:=GLTFDocument.new(); var st:=GLTFState.new()
 var err:=doc.append_from_scene(raiz,st)
 if err==OK: err=doc.write_to_filesystem(st,saida)
 print("EXPORTADO ",saida," erro=",err)
 quit(err)
