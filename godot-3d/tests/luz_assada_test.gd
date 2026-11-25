extends SceneTree
## Luz assada do trecho 1: o arquivo casa com o mapa atual, as superfícies
## assadas ficam na camada própria, as lâmpadas assadas não as iluminam de novo
## e continuam valendo para personagens e percepção. Roda em --headless.
## NÃO prova que a luz está bonita nem legível: isso é só por captura.
const LA=preload("res://capitulo1/mapa/luz_assada.gd")
var passed:=0
var failed:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok: passed+=1; print("PASS ",message)
 else: failed+=1; push_error("FAIL "+message)
func run() -> void:
 check(ResourceLoader.exists(LA.ARQUIVO),"arquivo assado existe (%s)"%LA.ARQUIVO)
 check(LA.caixa(Vector2i(96,15),Vector2i(100,19),0).is_equal_approx(AABB(Vector3(42.599,-.2,-21.401),Vector3(4.802,3.54,4.802))),"caixa por célula reproduz a zona do depósito de 13/11")
 check(LA.ZONAS[1]["caixa"].is_equal_approx(AABB(Vector3(24.049,-.2,-21.401),Vector3(18.352,3.54,21.002))),"refeitório igual ao de 13/11")
 check(LA.caixa(Vector2i(13,5),Vector2i(19,10),1).position.y>3.0,"andar de cima fica acima do térreo")
 var game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.begin(); game.end_intro(); game.set_physics_process(false)
 for i in 3: await process_frame
 var s=game.school
 check(s.luz_assada!=null,"arquivo assado casa com o mapa e os modelos atuais (senão: rodar tools/luz_assada/assar.gd)")
 if s.luz_assada==null:
  print("LUZ_ASSADA: %d passed, %d failed"%[passed,failed]); quit(1); return
 var cima:=OmniLight3D.new(); cima.position=s.cel(17,12,s.LEVEL+2.0); s.add_child(cima)
 var baixo:=OmniLight3D.new(); baixo.position=s.cel(98,16,2.0); s.add_child(baixo)
 check(LA.chave_ajuste(s,cima)==Vector3i(17,12,1),"lâmpada de cima em (17,12) tem chave (17,12,1)")
 check(LA.chave_ajuste(s,baixo)==Vector3i(98,16,0),"lâmpada do térreo em (98,16) tem chave (98,16,0)")
 cima.free(); baixo.free()
 var raiz: Node3D=s.get_node("LuzAssada")
 var fora_camada:=0; var sem_material:=0; var sem_luz:=0
 for mi in raiz.get_children():
  if mi.layers!=LA.CAMADA: fora_camada+=1
  if not mi.material_override is ShaderMaterial: sem_material+=1
  var a: Array=mi.mesh.surface_get_arrays(0)
  if a[Mesh.ARRAY_TEX_UV2]==null or a[Mesh.ARRAY_COLOR]==null: sem_luz+=1
 check(raiz.get_child_count()>0 and fora_camada==0,"malhas assadas só na camada %d"%LA.CAMADA)
 check(sem_material==0 and sem_luz==0,"toda malha assada tem material e luz nos vértices")
 # Nada do trecho ficou duplicado: nenhuma fonte ainda tem triângulo nas zonas.
 var sobra:=0
 for mi in LA.fontes(s):
  var r:=LA.separar(mi,false)
  for z in r[1]: sobra+=r[1][z]
 check(sobra==0,"nenhum triângulo do trecho ficou desenhado duas vezes")
 var assadas:=LA.lampadas_assadas(s)
 var mascaradas:=0
 for l in assadas:
  if (l["luz"].light_cull_mask & LA.CAMADA)==0 and (l["luz"].light_cull_mask & (s.CAMADA_INTERNA|s.CAMADA_EXTERNA))!=0: mascaradas+=1
 check(assadas.size()>=3 and mascaradas==assadas.size(),"lâmpadas assadas ignoram a camada assada e seguem iluminando personagens (%d)"%assadas.size())
 var dinamicas_ok:=true
 for l in [game.flashlight]:
  if (l.light_cull_mask & LA.CAMADA)==0: dinamicas_ok=false
 check(dinamicas_ok,"lanterna continua iluminando as superfícies assadas")
 # Percepção: a luz sobre Miguel continua vindo das mesmas lâmpadas.
 var alvo: OmniLight3D=assadas[0]["luz"]
 game.player.position=Vector3(alvo.global_position.x,0,alvo.global_position.z)
 game.percepcao._luz_relogio=0; game.percepcao.atualizar_luz(game,.3)
 check(game.percepcao.luz>.3,"Miguel sob lâmpada assada continua contando como iluminado (%.2f)"%game.percepcao.luz)
 # Apagão: zerar as lâmpadas de uma zona escurece a luz assada dessa zona.
 var z: Dictionary=s.luz_assada.por_zona[assadas[0]["zona"]]
 for l in z["lampadas"]: l["luz"].light_energy=0.0
 s.luz_assada.atualizar()
 check(z["fator"]<.01 and absf(z["materiais"][0].get_shader_parameter("lampadas"))<.01,"apagar as lâmpadas apaga a luz assada da zona")
 for l in z["lampadas"]: l["luz"].light_energy=l["energia"]
 s.luz_assada.atualizar()
 check(absf(z["fator"]-1.0)<.01,"reacender devolve a luz assada")
 print("LUZ_ASSADA: %d passed, %d failed"%[passed,failed])
 quit(1 if failed>0 else 0)
