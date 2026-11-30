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
 var inf:=-1
 for i in LA.ZONAS.size():
  if LA.ZONAS[i]["nome"]=="informatica3": inf=i
 check(inf>=0 and LA.ZONAS[inf]["caixa"].is_equal_approx(LA.caixa(Vector2i(13,5),Vector2i(20,11),1)) and LA.ZONAS[inf]["trecho"]==2,"zona por c0/c1 (informatica3) passa pelo montador de ZONAS com a caixa certa")
 var game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.begin(); game.end_intro(); game.set_physics_process(false)
 for i in 3: await process_frame
 var s=game.school
 # Cobertura da rota do trecho 2 (célula, andar) -> zona de trecho 1 ou 2.
 # (90,43,0) cai na cozinha (trecho 1): os fundos da cantina estão dentro dela.
 for r in [[90,43,0],[88,30,1],[55,13,1],[10,12,1],[15,7,1],[19,12,1],[19,13,1]]:
  var z:=LA.zona_de(s.cel(r[0],r[1],r[2]*s.LEVEL+1.0))
  check(z>=0 and LA.ZONAS[z]["trecho"]<=2,"rota (%d,%d,andar %d) cai numa zona assada (%s)"%[r[0],r[1],r[2],LA.ZONAS[z]["nome"] if z>=0 else "nenhuma"])
 # 3 Enfermagem (8,7,1) NÃO está em zona de propósito: a sala da lousa fica escura (senha exige lanterna).
 check(LA.zona_de(s.cel(8,7,s.LEVEL+1.0))<0,"3 Enfermagem (8,7,1) fica fora de qualquer zona assada")
 # Apagão de corredor: a lâmpada de (76,13,1) e a de (28,13,1) não podem cair na mesma zona.
 var z76:=LA.zona_de(s.cel(76,13,s.LEVEL+2.7)); var z28:=LA.zona_de(s.cel(28,13,s.LEVEL+2.7))
 check(z76>=0 and z28>=0 and z76!=z28,"corredor longo dividido: (76,13,1) e (28,13,1) em zonas diferentes")
 # Lousa escura: sem lanterna, a senha não é lida mesmo olhando 2 s.
 var f=game.fluxo
 game.player.position=f.lousa.position+Vector3(0,-1.65,.95); game.player.velocity=Vector3.ZERO
 game.phone_light=false; f.atualizar_lousa()
 for i in 120: await process_frame
 f.interact()
 check(not f.senha_lida and not f.revelada,"lousa da 3 Enfermagem continua escura: sem lanterna a senha não é lida")
 # compor() aplica ajuste de lâmpada do andar de cima.
 var l16: OmniLight3D=null; var l8: OmniLight3D=null
 for item in s.lampadas:
  var k:=LA.chave_ajuste(s,item["luz"])
  if k==Vector3i(16,8,1): l16=item["luz"]
  if k==Vector3i(8,8,1): l8=item["luz"]
 check(l16!=null and is_equal_approx(l16.light_energy,1.2) and is_equal_approx(l16.omni_range,5.5),"compor() aplicou AJUSTES de cima: (16,8,1) energia 1.2 alcance 5.5")
 check(l8!=null and not l8.visible and l8.light_energy<=0.0 and not LA.lampadas_assadas(s).any(func(a):return a["luz"]==l8),"lâmpada da 3 Enfermagem (8,8,1) continua apagada e fora do assado")
 # Todo AJUSTES "fixa" com energia tem de estar de fato no assado; "dinamica" não.
 var assadas0: Array=LA.lampadas_assadas(s)
 for item in s.lampadas:
  var luz0: OmniLight3D=item["luz"]
  var k0:=LA.chave_ajuste(s,luz0)
  if not LA.AJUSTES.has(k0): continue
  var aj: Dictionary=LA.AJUSTES[k0]
  var esta:=assadas0.any(func(a):return a["luz"]==luz0)
  if aj.get("fixa",false) and aj.has("energia"): check(esta,"AJUSTES fixa %s está no assado"%k0)
  if aj.get("dinamica",false): check(not esta and (luz0.light_cull_mask & LA.CAMADA)!=0,"AJUSTES dinamica %s fora do assado e ainda ilumina a camada assada"%k0)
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
 # Uma lâmpada de teto do térreo (a da escada em U fica a 6,3 m, sobre o patamar).
 var alvo: OmniLight3D=assadas[0]["luz"]
 for l in assadas:
  if l["luz"].global_position.y<s.LEVEL-.2: alvo=l["luz"]; break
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
 # Apagão no corredor: apagar (76,13,1) não mexe na luz assada de (28,13,1).
 var l76: OmniLight3D=null
 for item in s.lampadas:
  if LA.chave_ajuste(s,item["luz"])==Vector3i(76,13,1): l76=item["luz"]
 var zona76: Dictionary=s.luz_assada.por_zona[z76]; var zona28: Dictionary=s.luz_assada.por_zona[z28]
 var e76:=l76.light_energy; l76.light_energy=0.0
 s.luz_assada.atualizar()
 check(zona76["fator"]<.01 and absf(zona28["fator"]-1.0)<.01,"apagar (76,13,1) apaga a poça dela e deixa (28,13,1) como estava")
 l76.light_energy=e76; s.luz_assada.atualizar()
 print("LUZ_ASSADA: %d passed, %d failed"%[passed,failed])
 quit(1 if failed>0 else 0)
