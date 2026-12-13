extends "res://lateral/patio.gd"
## Teste automático da luta. Uso:
##   Godot --path godot-3d res://lateral/teste_luta.tscn -- teste <pasta> [cenas 6,12] [golpes jab,chute]

func _ready() -> void:
 var args:=OS.get_cmdline_user_args()
 if "cenas" in args:        # só estas cenas; sem isto roda todas
  for c in String(args[args.find("cenas")+1]).split(","): so_cenas.append(int(c))
  _cena=so_cenas.min()
 super._ready()

## Teste por cenas, com o cultista atacando só quando mandado: socos, apanhar, bloquear,
## esquivar + contra-ataque, morrer e voltar.
var _prev:=Vector2.ZERO; var _apertos:=0; var _longe_max:=0.0; var _tombo:=0.0; var _giro:=0.0; var _pe:=Vector2.ZERO; var _yaw:={}; var _perto:=0.0; var _salto:=0.0; var _lado:=0.0; var _lado2:=0.0; var _alto:=0.0; var _abre:=0.0; var _quedas: Array=[]; var so_cenas: Array[int]=[]; var _cena:=0; var _t:=0; var _falhas: Array[String]=[]; var _antes:=0.0
func _confere(ok: bool,texto: String) -> void:
 print("  ",("ok " if ok else "FALHOU "),texto)
 if not ok: _falhas.append(texto)

## O cultista acerta o Miguel agora, sem esperar o soco dele.
func _contato_teste() -> void:
 _mudar(Estado.LIVRE); atacar(); golpe_dele.zona="Head"; _contato(miguel.bone_point("Head"))

func _preparar() -> void:
 _recomecar(); eventos.clear(); acertos.clear(); miguel.position=game.school.cel(58,LINHA,.05)
 cultista.position=miguel.position+Vector3(1.0,0,0); _mudar(Estado.LIVRE); espera=99.0

func _roteiro() -> float:
 parado=true; _t+=1
 match _cena:
  0:
   if _t==1: _preparar()
   if _t==30: socar("rapido")
   if _t==55: socar("rapido")
   if _t==180: socar("forte")
   if _t==300:
    _confere(acertos==["jab","direto_curto","chute_baixo"],"socos: %s"%str(acertos)); _proxima()
  1:
   if _t==1: _preparar()
   # (reposiciona depois de alguns quadros: no teleporte a física ainda empurra os corpos)
   if _t==20: cultista.position=miguel.position+Vector3(1.0,0,0)
   if _t==30: atacar()
   if "levou" in eventos and _antes!=-9.0: _antes=-9.0; _foto("def-1-apanhou")
   if _t==130:
    _confere("levou" in eventos and absf(miguel.health-(100.0-DANO_CULTISTA))<.1,"sem defesa leva o dano (vida %.1f)"%miguel.health); _proxima()
  2:
   if _t==1: _preparar()
   if _t==10: defender(true)
   if _t==30: atacar()
   if "bloqueio" in eventos and _antes!=-8.0: _antes=-8.0; get_tree().create_timer(.12).timeout.connect(func(): _foto("def-2-bloqueio"))
   if _t==130:
    _confere("bloqueio" in eventos and absf(miguel.health-(100.0-DANO_CULTISTA*NO_BLOQUEIO))<.1,"guarda segura quase tudo (vida %.1f)"%miguel.health); defender(false); _proxima()
  3:
   if _t==1: _preparar(); _antes=-1.0
   if _t==30: atacar()
   if ataque>=t_contato-.1 and _antes<0.0: defender(true); _antes=0.0
   if "esquiva" in eventos and _antes==0.0: _antes=float(_t); _foto("def-3-esquiva"); defender(false); socar("forte")
   if _t==240:
    _confere("esquiva" in eventos and miguel.health==100.0,"esquiva no tempo não leva dano (%s)"%str(eventos))
    _confere("contra" in eventos and cultista.health<=100.0-float(SOCOS.chute_baixo.dano)*CONTRA+.1,"contra-ataque dói mais (vida do cultista %.1f)"%cultista.health); _proxima()
  4:
   if _t==1: _preparar(); miguel.health=10.0
   if _t==30: atacar()
   if _t==150: _foto("def-4-morte")
   if _t==330:
    _confere("morreu" in eventos and "voltou" in eventos and miguel.health==100.0,"morre e volta ao começo (%s)"%str(eventos)); _proxima()
  5:
   if _t==1: _preparar(); miguel.position=cultista.position-Vector3(2.6,0,0); espera=0.0
   parado=false
   if _t==240:
    _confere("levou" in eventos,"sozinho o cultista chega e ataca (%s)"%str(eventos))
    _proxima()
  6:
   if _t==1: _preparar(); _antes=cultista.health; _salto=0.0; _prev=Vector2.ZERO
   if _t==20: agarrar()
   if _t>20 and _t<700:
    var pm:=Vector2(miguel.position.x,cultista.position.x)
    if _prev!=Vector2.ZERO: _salto=maxf(_salto,maxf(absf(pm.x-_prev.x),absf(pm.y-_prev.y)))
    _prev=pm
   if _t==235:
    _confere("montou" in eventos and par.get("fase",0)==1 and not par.get("toca",true),"a derrubada para em cima dele, esperando (fase %s, %s)"%[str(par.get("fase")),str(eventos)])
    _confere(float(par.get("t",0.0))<=float(PAR.pausas[0])+.05,"parou no primeiro ponto de pausa (t=%.2f s)"%float(par.get("t",0.0)))
    socar("rapido")
   if _t==300: socar("rapido")
   if _t==308: _foto("chao-sangue")
   if _t==360: socar("rapido")
   if _t==450:
    _confere(eventos.count("soco_no_chao")==3,"cada J é exatamente um soco (D, E, D): %d socos (vida %.0f → %.0f)"%[eventos.count("soco_no_chao"),_antes,cultista.health])
    _confere(par.get("k",0)==3,"e avançou 3 pausas (k=%s)"%str(par.get("k")))
    _confere(not par.get("toca",true) and tocadores[miguel].current_animation=="luta/montado_a","depois do soco volta à pose parada em cima dele (%s)"%tocadores[miguel].current_animation)
    agarrar()
   if _t==470: _confere("saiu" in eventos and par.is_empty(),"L de novo levanta (%s)"%str(eventos))
   if _t==760:
    _confere(caido<=0.0 and not levantando or caido<=0.0,"depois levanta sozinho")
    _confere(absf(cultista.bone_point("Hips").y-cultista.position.y)>.85 and miguel.bone_point("Hips").y-miguel.position.y>.6,"os dois de pé no fim")
    _confere(_salto<.12,"sem teleporte (maior passo num quadro %.3f m)"%_salto); _cena=8; _proxima()   # 7 e 8 eram o agarrão antigo
  9:
   if _t==1: _preparar()
   if _t==20: atacar()
   if _t==56: agarrar()
   if _t==130:
    _confere("agarrao_errou" in eventos and "levou" in eventos,"agarrar no meio do soco dele não pega (%s)"%str(eventos))
    _proxima()
  10:
   if _t==1: _preparar(); miguel.position=cultista.position-Vector3(2.5,0,0); _antes=miguel.position.x; _salto=0.0
   if _t==10: socar("rapido")
   if _t>1: _salto=maxf(_salto,absf(miguel.position.x-_antes))
   _antes=miguel.position.x
   if _t==150:
    _confere("jab" in acertos,"de 2,5 m ele anda até o alvo e o soco conecta (%s)"%str(acertos))
    _confere(_salto<.12,"sem teleporte: maior avanço num quadro %.3f m"%_salto)
    _cena=11; _proxima()   # 11 era o agarrão antigo
  12:
   var lista: Array=SOCOS.keys()
   var so:=OS.get_cmdline_user_args()          # "golpes a,b": confere só estes
   if "golpes" in so: lista=Array(String(so[so.find("golpes")+1]).split(","))
   var i: int=(_t-1)/130; var k: int=(_t-1)%130
   if i<lista.size():
    var nome: String=lista[i]
    if k==0:
     _preparar(); cultista.position=miguel.position+Vector3(2.4 if SOCOS[nome].has("longe") else 1.25,0,0)
    if k==15:
     if nome in CHUTES: chute_i=CHUTES.find(nome); socar("forte")
     else: socar(nome)
    if k==129:
     var r: Array=sincronia.filter(func(x): return x.nome==nome)
     var n: int=_hits(SOCOS[nome]).size()
     var ok: bool=r.size()==n and r.all(func(x): return absf(x.folga)<.06 and x.altura<.45)
     _confere(ok,"%s encosta %d/%d (%s)"%[nome,r.size(),n,", ".join(r.map(func(x): return "%s folga=%.3f alt=%.2f"%[x.zona,x.folga,x.altura]))])
     if SOCOS[nome].has("derruba"): _confere(cultista.down,"%s derruba"%nome)
   else: _proxima(); sincronia.clear()
  13:
   var lista: Array=DELE.keys()
   var i: int=(_t-1)/160; var k: int=(_t-1)%160
   if i<lista.size():
    if k==0: _preparar()
    if k==20: cultista.position=miguel.position+Vector3(1.1,0,0)
    if k==30: forcar_dele=lista[i]; atacar()
    if k==159:
     var r: Array=sincronia.filter(func(x): return x.nome==lista[i])
     _confere(not r.is_empty() and absf(r[0].folga)<.06 and r[0].altura<.45,"cultista %s encosta (%s)"%[lista[i],"nada" if r.is_empty() else "%s folga=%.3f alt=%.2f"%[r[0].zona,r[0].folga,r[0].altura]])
   else: _proxima()
  14:
   if _t==1: _preparar(); _apertos=0
   if _t>=20 and _t<=330 and _apertos<4 and (golpe.is_empty() or (proximo=="" and golpe.get("i",0)>=1)): socar("rapido"); _apertos+=1
   if _t==380:
    _confere("tonto" in eventos and "gancho_cab" in acertos,"o combo inteiro (4 golpes) deixa o cultista tonto (%s %s)"%[str(eventos),str(acertos)]); _proxima()
  15:
   if _t==1: _preparar()
   if _t==20: provocar()
   if _t==30: miguel.health=20.0
   if _t==120:
    _confere("provocou" in eventos and tocadores[miguel].current_animation=="luta/male_injured__injured_idle","provoca e, ferido, fica na pose de machucado (%s)"%tocadores[miguel].current_animation)
    _proxima()
  16:   # quedas: cada golpe tem a sua, e o manto não vira asa (pés do cultista nunca muito separados)
   var lista:=["voadora","chute_cabeca"]
   var i: int=(_t-1)/480; var k: int=(_t-1)%480   # 8 s por queda: dá tempo de levantar no ritmo do clipe
   if i<lista.size():
    var nome: String=lista[i]
    if k==0: _preparar(); _abre=0.0; cultista.position=miguel.position+Vector3(2.4 if nome=="voadora" else 1.2,0,0)
    if k==15:
     socar(nome)
    if k>15 and caido>0.0 and not levantando: _abre=maxf(_abre,cultista.bone_point("LeftFoot").distance_to(cultista.bone_point("RightFoot")))
    if k==75: _quedas.append(tocadores[cultista].assigned_animation)
    if k>15 and caido>0.0:
     var lado: float=cultista.bone_point("Head").x-cultista.bone_point("Hips").x
     if not levantando:
      _lado=lado; _perto=absf(cultista.bone_point("Head").x-miguel.position.x)
     else:
      if caido>1.9: _lado2=lado
      _alto=cultista.bone_point("Hips").y-cultista.position.y
    if k==479:
     _confere(signf(_lado)==signf(_lado2),"levantar de %s começa para o mesmo lado em que caiu (cabeça %.2f → %.2f m)"%[nome,_lado,_lado2])
     _confere(_perto>.35,"caído de %s, a cabeça não fica em cima do Miguel (%.2f m)"%[nome,_perto])
     _confere(_alto>.9,"levantar de %s termina em pé antes de voltar a lutar (quadril %.2f m)"%[nome,_alto])
     _confere(_abre>0.0 and _abre<.85,"queda de %s sem manto aberto: pés a %.2f m no máximo (%s)"%[nome,_abre,_quedas[-1]])
   else:
    var unicas:={}
    for q in _quedas: unicas[q]=true
    _confere(unicas.size()>=2,"cada golpe tem a sua queda (%s)"%str(_quedas))
    _proxima()
  17:   # fluidez: combo e apanhar sem inclinar o boneco, sem giro brusco e com os pés no chão
   if _t==1: _preparar(); _apertos=0; _tombo=0.0; _giro=0.0; _pe=Vector2.ZERO; _yaw={}
   if _t>=20 and _t<=230 and _apertos<4 and (golpe.is_empty() or (proximo=="" and golpe.get("i",0)>=1)): socar("rapido"); _apertos+=1
   if _t==230: _preparar(); _yaw={}
   if _t==240: atacar()
   if _t>5 and _t!=230:
    for q in [miguel,cultista]:
     _tombo=maxf(_tombo,absf(q.model.rotation.x))
     var d: Vector3=q.bone_point("LeftUpperLeg")-q.bone_point("RightUpperLeg")
     var y:=atan2(-d.z,d.x)
     if _yaw.has(q) and _t>231 or _yaw.has(q) and _t<225: _giro=maxf(_giro,absf(angle_difference(_yaw[q],y)))
     _yaw[q]=y
    if _t<170:
     var h:=minf(_alt_pe("LeftFoot"),_alt_pe("RightFoot"))
     _pe=Vector2(minf(_pe.x,h),maxf(_pe.y,h))
   if _t==330:
    _confere(_tombo<.01,"ninguém é inclinado pelo código (%.2f rad)"%_tombo)
    _confere(rad_to_deg(_giro)<20.0,"sem giro brusco do quadril: no máximo %.0f° por quadro"%rad_to_deg(_giro))
    _confere(_pe.x>-.035 and _pe.y<.09,"pé de apoio no chão no combo (de %.2f a %.2f m)"%[_pe.x,_pe.y])
    var ev:=InputEventKey.new(); ev.physical_keycode=KEY_J; ev.pressed=true
    _preparar(); _input(ev)
    _confere(golpe.get("nome","")=="jab" or chegando.get("acao","")=="jab","J soca na hora do aperto (%s)"%str(golpe.get("nome",chegando.get("acao",""))))
    ev.physical_keycode=KEY_I; _preparar(); _input(ev)
    _confere(golpe.get("nome",chegando.get("acao",""))=="chute_baixo","I chuta (%s)"%str(golpe.get("nome",chegando.get("acao",""))))
    _proxima()
  18:   # contexto: correndo, J pula em cima; com ele caído, nenhum botão dá soco em sequência
   if _t==1: _preparar(); cultista.position=miguel.position+Vector3(2.6,0,0); vel_x=4.0; socar("rapido")
   if _t==2: _confere(golpe.get("nome",chegando.get("acao","")) in COMBO,"correndo, J é um soco normal, sem pulo (%s)"%golpe.get("nome",chegando.get("acao","")))
   if _t==150: _preparar(); cultista.position=miguel.position+Vector3(1.4,0,0); _derrubar("luta/tombo",8.0); vel_x=0.0
   if _t==200: socar("forte")
   if _t==201: _confere(golpe.get("nome","") in CHUTES,"com ele caído, I é um chute normal (%s)"%golpe.get("nome",""))
   if _t==280:
    _preparar(); cultista.position=miguel.position+Vector3(1.0,0,0); miguel.face(cultista.position,1.0); cultista.face(miguel.position,1.0)
    _confere(not _de_costas(cultista,miguel) and not _de_costas(miguel,cultista),"de frente um para o outro: ninguém é pego pelas costas")
    var casos:=[["Head",8.0,"jab","LeftMiddleProximal","receiving_a_light_hit_to_the_head_from_a_right_punch"],["Head",13.0,"gancho","RightMiddleProximal","receiving_a_medium_hit_to_the_head_from_a_right_punch"],
     ["Head",13.0,"gancho_cab","LeftMiddleProximal","receiving_a_medium_hit_to_the_head_from_a_left_punch"],["Head",20.0,"direto","RightMiddleProximal","receiving_a_big_hit_to_the_head_from_a_straight_punch"],
     ["Head",16.0,"upper_e","LeftMiddleProximal","receive_an_uppercut_punch_to_the_face"],["Spine",20.0,"figado","LeftMiddleProximal","receiving_a_big_hit_in_the_kidneys"],
     ["UpperChest",20.0,"chute","LeftToes","receiving_a_big_hit_in_the_ribs"],["UpperChest",12.0,"upper_d","RightMiddleProximal","receiving_a_body_hit_by_a_right_uppercut"],
     ["LeftLowerLeg",14.0,"chute_baixo","RightToes","male_reaction_hit_on_the_right_side"],["Hips",12.0,"gancho","RightMiddleProximal","receiving_a_medium_hit_from_a_right_punch"]]
    for c in casos:
     reac_i=4                          # (5 mod 3 = 2: a volta "de base" do rodízio; ímpar como no teste original)  a 3ª volta do rodízio é a reação "de base"; as outras (r4_*) são variações do lote 1
     var r:=_reacao(c[0],c[1],c[2],c[3],cultista,miguel)
     _confere(r=="luta/r_"+c[4] and LUTA.has_animation(r.trim_prefix("luta/")),"reação de %s em %s com dano %.0f: %s"%[c[2],c[0],c[1],r.trim_prefix("luta/r_")])
     for volta in 3:                   # todas as variações do rodízio existem na biblioteca
      reac_i=volta
      var rv:=_reacao(c[0],c[1],c[2],c[3],cultista,miguel)
      _confere(LUTA.has_animation(rv.trim_prefix("luta/")),"variação %d de %s existe: %s"%[volta,c[2],rv])
   if _t==300: _preparar(); cultista.position=miguel.position+Vector3(1.4,0,0); vel_x=4.0; _antes=cultista.health; agarrar()
   if _t==301: _confere(not par.is_empty() and PAR.a=="luta/derrubada_longa_a","correndo, L faz a mesma derrubada (%s)"%PAR.a)
   if _t==360: _foto("derrubada-correndo-1")
   if _t==405: _foto("derrubada-correndo-2")
   if _t==480:
    _confere(par.get("fase",0)==1 and "montou" in eventos and cultista.health<_antes,"correndo, derruba e fica por cima (vida %.0f)"%cultista.health)
   if _t==520: _preparar(); _mudar(Estado.ATORDOADO); ferido=.3; socar("rapido")                       # apertou apanhando
   if _t==560: _confere(not golpe.is_empty() or not chegando.is_empty(),"botão apertado enquanto apanha sai logo depois")
   if _t==640: _preparar(); _mudar(Estado.ATORDOADO); ferido=1.2; socar("rapido")                       # cedo demais
   if _t==730: _confere(golpe.is_empty() and chegando.is_empty() and proximo=="","botão velho é esquecido, não sai atrasado do nada")
   if _t==736: _preparar(); cultista.position=miguel.position+Vector3(1.25,0,0); acertos.clear(); _iniciar("chute_alto")
   if _t==738: socar("rapido")                                        # apertou logo no começo do chute pesado
   if _t==860:
    _confere(combo==1,"botão apertado no começo de um chute pesado não se perde (soco do combo saiu %d vez)"%combo)
   if _t==870:
    var espera_de:={}
    for nome in ["jab_curto","gancho","chute_alto"]:            # leve, médio, pesado: emenda o próximo e mede quando sai
     _preparar(); cultista.position=miguel.position+Vector3(1.25,0,0); _iniciar(nome); proximo="rapido"; proximo_t=9.0
     var depois:=-1.0
     for i in 240:
      var antes: String=golpe.get("nome","")
      _tick_golpe(1.0/60.0)
      if golpe.get("nome","")!=antes: depois=i/60.0-float(SOCOS[nome].contato); break
     espera_de[nome]=snappedf(depois,.01)
    _confere(espera_de.jab_curto>0.0 and espera_de.jab_curto<espera_de.gancho and espera_de.gancho<espera_de.chute_alto,"leve emenda antes do médio, e o médio antes do pesado (s depois do contato: %s)"%str(espera_de))
   # cultista esperto: cada comportamento forçado em 100% para conferir
   if _t==880: esperto=true; chance_bloqueio=1.0; chance_emenda=0.0; chance_recuo=0.0; _preparar(); cultista.position=miguel.position+Vector3(1.25,0,0); _iniciar("jab")
   if _t==960:
    _confere("ele_bloqueou" in eventos and cultista.health>=97.0,"o cultista bloqueia o jab e quase não perde vida (vida %.1f, %s)"%[cultista.health,str(eventos)])
    _preparar(); cultista.position=miguel.position+Vector3(1.25,0,0); _iniciar("chute_alto")
   if _t==1050:
    _confere("quebrou_guarda" in eventos and cultista.health<80.0,"chute pesado quebra a guarda dele (vida %.1f)"%cultista.health)
    chance_bloqueio=0.0; chance_emenda=1.0; _preparar(); atacar()
   if _t==1250:
    _confere(eventos.count("emendou")==1,"ele emenda um segundo soco, e só um (%s)"%str(eventos))
    chance_emenda=0.0; chance_recuo=1.0; _preparar(); _mudar_cultista(Inimigo.ATORDOADO); tonto=.2; _antes=absf(cultista.position.x-miguel.position.x)
   if _t==1330:
    _confere("recuou" in eventos and absf(cultista.position.x-miguel.position.x)>_antes+.3 and dele==Inimigo.LIVRE,"recupera, dá um passo atrás e volta a lutar (%.2f → %.2f m)"%[_antes,absf(cultista.position.x-miguel.position.x)])
    esperto=false
   # violência que sobe com o combo
   if _t==1332:
    escalar=true; _preparar()
    var fraco:=_soco_da_vez(); _iniciar("jab"); var d0: float=golpe.dano; var r0: float=golpe.ritmo
    _mudar(Estado.LIVRE); sequencia=12; combo=0; var forte:=_soco_da_vez(); _iniciar("jab")
    _confere(_nivel()==3 and fraco in NIVEIS[0].socos and forte in NIVEIS[3].socos and is_equal_approx(golpe.dano,d0) and golpe.ritmo>r0*1.3 and NIVEIS[3].socos.map(func(n): return SOCOS[n].dano).max()>NIVEIS[0].socos.map(func(n): return SOCOS[n].dano).max()*2.0,"combo alto: mesmo dano por golpe, mais rápido, e golpes mais pesados no repertório (%s %.1f x%.2f → %s %.1f x%.2f)"%[fraco,d0,r0,forte,golpe.dano,golpe.ritmo])
    _preparar(); cultista.position=miguel.position+Vector3(1.25,0,0); _iniciar("jab")
    for i in 60:
     if not golpe.is_empty(): _tick_golpe(1.0/60.0)
    var depois:=sequencia
    _contato_teste()
    _confere(depois==1 and sequencia==0,"acertar soma no combo e apanhar zera (%d → %d)"%[depois,sequencia])
    for i in 14: _somar_combo()
   if _t==1337: _foto("combo-carniceiro")
   if _t==1338: escalar=false; _zerar_combo()
   # cabeça e nocaute definitivo
   if _t==1340: _preparar(); cultista.position=miguel.position+Vector3(1.25,0,0); cabeca=CABECA_MAX-1.0; _iniciar("chute_baixo")
   if _t==1440:
    _confere(dele!=Inimigo.NOCAUTEADO and cabeca==CABECA_MAX-1.0,"chute na perna não conta para a cabeça (%.0f)"%cabeca)
    _preparar(); cultista.position=miguel.position+Vector3(1.25,0,0); cabeca=CABECA_MAX-1.0; _iniciar("jab")
   if _t==1475: _foto("nocaute-1")
   if _t==1500: _confere(dele==Inimigo.NOCAUTEADO and "nocaute" in eventos,"com a cabeça cheia, um jab apaga ele (%s)"%str(eventos))
   if _t==1640:
    _foto("nocaute-2")
    var alto: float=cultista.bone_point("Hips").y-cultista.position.y
    _confere(alto<.45 and cultista.bone_point("Head").y-cultista.position.y<.5,"o corpo caiu e ficou no chão (quadril %.2f m)"%alto)
   if _t==1960:
    _confere(dele==Inimigo.LIVRE and cabeca==0.0 and cultista.bone_point("Hips").y-cultista.position.y>.6,"o treino recomeça com ele de pé (%.2f m)"%(cultista.bone_point("Hips").y-cultista.position.y))
    _proxima()
  19:   # a distância de hoje não muda o encaixe depois da pegada
   if _t==1:
    var dist_final: Array[float]=[]
    for d in [.8,1.1,1.6]:
     _preparar(); cultista.position=miguel.position+Vector3(d,0,0); agarrar()
     for i in 600:
      _tick_par(1.0/60.0)
      if par.get("fase",0)==1 and not par.get("toca",true): break
     dist_final.append(absf(miguel.bone_point("Hips").x-cultista.bone_point("Hips").x))
    _confere(dist_final.max()-dist_final.min()<.12,"montado, os dois ficam no mesmo encaixe saindo de 0,8, 1,1 ou 1,6 m (%s)"%str(dist_final.map(func(x): return snappedf(x,.01))))
    print("LUTA_TESTE: %s"%("OK" if _falhas.is_empty() else "FALHOU "+str(_falhas)))
    get_tree().quit(0 if _falhas.is_empty() else 1)
 return 0.0

## Altura do pé acima da posição de repouso do boneco (0 = sola no chão).
func _alt_pe(osso: String) -> float:
 var sk: Skeleton3D=miguel.model.find_children("*","Skeleton3D",true,false)[0]
 var repouso: float=(sk.global_transform*sk.get_bone_global_rest(sk.find_bone(osso))).origin.y
 return miguel.bone_point(osso).y-repouso

const CENA_FINAL:=19
func _proxima() -> void:
 _cena+=1; _t=0
 if not so_cenas.is_empty():
  while _cena<=CENA_FINAL and not (_cena in so_cenas): _cena+=1
  if _cena>CENA_FINAL:
   print("LUTA_TESTE: %s"%("OK" if _falhas.is_empty() else "FALHOU "+str(_falhas)))
   get_tree().quit(0 if _falhas.is_empty() else 1)

func _foto(nome: String) -> void:
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(pasta+"/"+nome+".png")
