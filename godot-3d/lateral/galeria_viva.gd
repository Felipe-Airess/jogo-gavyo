extends "res://lateral/teste_luta.gd"
## Galeria para ver todas as animações da biblioteca no Miguel (ou no cultista), uma a uma.
## Rodar: Godot --path godot-3d res://lateral/galeria_viva.tscn
##   ← → anterior / próxima · ↑ ↓ pula 10 · Espaço repete · S câmera lenta · Tab troca Miguel e cultista
##   F mostra só as de golpe, R só reações, Q todas
var lista: Array=[]; var todas: Array=[]; var i:=0; var ator: CharacterBody3D; var t:=0.0; var lento:=false; var rotulo: Label
func _ready() -> void:
 super._ready()
 for b in barras: b.get_parent().visible=false
 todas=Array(LUTA.get_animation_list()); todas.sort(); lista=todas.duplicate()
 ator=miguel; miguel.position=game.school.cel(57,LINHA,.05); cultista.position=game.school.cel(59,LINHA,.05)
 rotulo=Label.new(); rotulo.position=Vector2(24,24); rotulo.add_theme_font_size_override("font_size",18)
 barras[0].get_parent().get_parent().add_child(rotulo)
 _tocar_atual()
func _tocar_atual() -> void:
 if lista.is_empty(): return
 i=wrapi(i,0,lista.size()); t=0.0
 miguel.position=game.school.cel(57,LINHA,.05); cultista.position=game.school.cel(59,LINHA,.05)
 miguel.state="idle"; cultista.state="idle"; miguel.strike_yaw_bias=0.0; cultista.strike_yaw_bias=0.0
 miguel.face(cultista.position,1.0); cultista.face(miguel.position,1.0)
 tocadores[miguel].stop(true); tocadores[cultista].stop(true); parar(miguel); parar(cultista)
 var outro: CharacterBody3D=cultista if ator==miguel else miguel
 tocadores[ator].play("luta/"+lista[i],.12)
 var dur: float=LUTA.get_animation(lista[i]).length
 rotulo.text="%d/%d   %s   (%.2f s)   ator: %s%s"%[i+1,lista.size(),lista[i],dur,"Miguel" if ator==miguel else "cultista"," · câmera lenta" if lento else ""]
func _input(ev: InputEvent) -> void:
 if not (ev is InputEventKey and ev.pressed and not ev.echo): return
 match ev.physical_keycode:
  KEY_RIGHT: i+=1
  KEY_LEFT: i-=1
  KEY_UP: i+=10
  KEY_DOWN: i-=10
  KEY_SPACE: pass
  KEY_S: lento=not lento
  KEY_TAB: ator=cultista if ator==miguel else miguel
  KEY_F: lista=todas.filter(func(n): return n in SOCOS or n.begins_with("lead") or n.contains("kick") or n.contains("punch") or n.contains("derrubada") or n.contains("chute")); i=0
  KEY_R: lista=todas.filter(func(n): return n.begins_with("ai_") or n.contains("hit") or n.contains("fall") or n.contains("tombo") or n.contains("nocaute") or n.contains("levantar")); i=0
  KEY_Q: lista=todas.duplicate(); i=0
  _: return
 _tocar_atual()
func _physics_process(dt: float) -> void:
 if lista.is_empty(): return
 var passo: float=dt*(.4 if lento else 1.0)
 t+=passo
 tocadores[ator].advance(passo)
 var outro: CharacterBody3D=cultista if ator==miguel else miguel
 tocadores[outro].advance(dt)
 if t>=LUTA.get_animation(lista[i]).length+.6: _tocar_atual()
 miguel.position.z=z; cultista.position.z=z
 _camera()
