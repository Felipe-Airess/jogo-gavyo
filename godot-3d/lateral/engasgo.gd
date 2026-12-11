extends "res://lateral/teste_luta.gd"
## Mede o tempo de cada quadro enquanto bate. Uso: Godot --path godot-3d res://lateral/engasgo.tscn -- teste x
var _quando: Array[float]=[]; var _n:=0; var _t0:=0; var _ms: Array[float]=[]; var _marcas: Array=[]; var _golpes:=0; var _ac:=0
func _roteiro() -> float:
 parado=true; _n+=1
 if _n==1: _preparar()
 if _n>200 and _n%80==0 and _golpes<8 and OS.get_environment("SEM_GOLPE")=="":
  _golpes+=1; _preparar(); socar("rapido" if _golpes%2 else "forte")
 if (_golpes>=8 or (OS.get_environment("SEM_GOLPE")!="" and _n>900)) and _n%80==70: _fim(); get_tree().quit()
 return 0.0
func _process(_d: float) -> void:
 var agora:=Time.get_ticks_usec()
 if _t0>0 and _n>180:
  var bateu: bool=acertos.size()>_ac
  _ms.append((agora-_t0)/1000.0); _quando.append(agora/1000000.0); _marcas.append([bateu,get("pausa")!=null and float(get("pausa"))>0.0,_golpes])
 _ac=acertos.size(); _t0=agora
func _fim() -> void:
 var o:=_ms.duplicate(); o.sort(); var med: float=o[o.size()/2]
 print("QUADROS %d | mediana %.1f ms | 95%% até %.1f ms | pior %.1f ms"%[o.size(),med,o[int(o.size()*.95)],o[-1]])
 var perto: Array[String]=[]
 for i in _ms.size():
  if _marcas[i][0]: perto.append("golpe %d: %.0f ms"%[_marcas[i][2],maxf(_ms[i],maxf(_ms[mini(i+1,_ms.size()-1)],_ms[mini(i+2,_ms.size()-1)]))])
 print("QUADRO MAIS LENTO NO IMPACTO: ",", ".join(perto))
 for i in _ms.size():
  if _ms[i]>60.0: print("PICO %.0f ms em t=%.2f s bateu=%s"%[_ms[i],_quando[i]-_quando[0],_marcas[i][0]])
 print("QUADROS CONGELADOS DE PROPÓSITO: %d"%_marcas.filter(func(m): return m[1]).size())
