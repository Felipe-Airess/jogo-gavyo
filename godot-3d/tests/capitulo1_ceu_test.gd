extends SceneTree
## Round de céu e lua (30/11, docs/round-ceu-lua-20261130.md): céu noturno com shader
## próprio, manhã na abertura, luar só no que está a céu aberto.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok: passed+=1; print("PASS ",message)
 else: failed+=1; push_error("FAIL "+message)
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 var s=game.school
 var env: Environment=s.find_children("*","WorldEnvironment",true,false)[0].environment
 # --- Céu de noite ---
 var mat=env.sky.sky_material if env.sky!=null else null
 check(env.background_mode==Environment.BG_SKY,"fundo é céu (não cor chapada)")
 check(mat is ShaderMaterial and mat.shader!=null and mat.shader.resource_path=="res://capitulo1/ceu_noite.gdshader","céu usa ceu_noite.gdshader")
 check(mat is ShaderMaterial and is_equal_approx(float(mat.get_shader_parameter("dia")),0.0),"de noite o céu está em modo noite (dia=0)")
 check(env.fog_sky_affect<=.35,"neblina não apaga o céu (fog_sky_affect %.2f)"%env.fog_sky_affect)
 var dir: Vector3=mat.get_shader_parameter("lua_dir") if mat is ShaderMaterial else Vector3.ZERO
 check(dir.y>.3,"lua acima do horizonte (%s)"%dir)
 check(s.lua!=null and s.lua.light_energy<=.001,"lua direcional apagada à noite (decisão medida em 30/11)")
 # --- Manhã da abertura e volta para a noite ---
 game.begin()
 check(s.dia and is_equal_approx(float(mat.get_shader_parameter("dia")),1.0),"abertura liga o céu de dia")
 game.abertura.finish()
 check(not s.dia and is_equal_approx(float(mat.get_shader_parameter("dia")),0.0),"fim da abertura volta o céu para a noite")
 # Revisão 30/11: de manhã o luar (emissão azul) não pode ficar ligado.
 game.abertura=null
 s.ceu_dia(true)
 var luar_de_dia: int=s._materiais_luar.values().filter(func(m): return m.emission_energy_multiplier>.001).size()
 check(s._materiais_luar.size()>0 and luar_de_dia==0,"de dia o luar desliga (%d de %d ainda acesos)"%[luar_de_dia,s._materiais_luar.size()])
 s.ceu_dia(false)
 var luar_noite: int=s._materiais_luar.values().filter(func(m): return m.emission_energy_multiplier>.001).size()
 check(luar_noite==s._materiais_luar.size(),"de noite o luar volta (%d de %d)"%[luar_noite,s._materiais_luar.size()])
 # Revisão 30/11: o forro (face de baixo do telhado, vista de dentro) não recebe luar.
 var forro_com_luar:=0
 for mi in s.visual_mesclado.get_children():
  if not mi is MeshInstance3D or mi.mesh==null: continue
  for k in mi.mesh.get_surface_count():
   var fm=mi.mesh.surface_get_material(k)
   if fm is StandardMaterial3D and fm.resource_name=="blockout_teto" and fm.emission_enabled: forro_com_luar+=1
 check(forro_com_luar==0,"forro por baixo do telhado sem luar (%d malhas com luar)"%forro_com_luar)
 # --- Luar só a céu aberto ---
 var externas:=0; var erradas: Array=[]
 # (os nomes "Rev_*" se repetem e o Godot renomeia as cópias: buscar pelo pai)
 var rev: Array=s.visual_mesclado.get_children().filter(func(x): return x is MeshInstance3D)
 for mi in rev:
  if mi.layers!=s.CAMADA_EXTERNA or mi.mesh==null: continue
  # Só paredes do revestimento (as bordas finas das placas de telhado do kit não contam).
  var rm=mi.mesh.surface_get_material(0)
  if rm==null or not (String(rm.resource_name).begins_with("revestimento_") or String(rm.resource_name).begins_with("foto_")): continue
  var arr: Array=mi.mesh.surface_get_arrays(0)
  var vs: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
  for t in range(0,vs.size(),3):
   var centro: Vector3=(vs[t]+vs[t+1]+vs[t+2])/3.0
   var n: Vector3=ns[t]
   if absf(n.y)>.5: continue                     # só faces de parede
   externas+=1
   # A face fica a .112 do eixo da parede: .6 à frente já é a célula do ambiente.
   var frente: Vector3=centro+n*.6; frente.y=.5
   if not s.ceu_aberto(frente) and erradas.size()<5: erradas.append([mi.name,centro,n,s.celula_de(frente)])
 check(externas>0,"há paredes de fora com luar (%d triângulos)"%externas)
 check(erradas.is_empty(),"toda parede com luar olha para céu aberto %s"%str(erradas))
 var luar_dentro:=false; var luar_fora:=false
 for mi in rev:
  if mi.mesh==null or mi.mesh.get_surface_count()==0: continue
  var m=mi.mesh.surface_get_material(0)
  if not m is StandardMaterial3D: continue
  # Pisos: os do kit e os das fotos (30/11: pátio/corredor em concreto da foto).
  if not m.resource_name in ["blockout_cimento","blockout_azulejo","blockout_quadra","foto_concreto_aspero","foto_concreto_liso","foto_granilite","foto_piso_foto"]: continue
  if not m is StandardMaterial3D: continue
  if mi.layers==s.CAMADA_EXTERNA and m.emission_enabled: luar_fora=true
  if mi.layers==s.CAMADA_INTERNA and m.emission_enabled: luar_dentro=true
 check(luar_fora,"piso a céu aberto recebe luar")
 check(not luar_dentro,"piso coberto não recebe luar")
 print("CAPITULO1_CEU: %d passed, %d failed"%[passed,failed])
 quit(1 if failed else 0)
