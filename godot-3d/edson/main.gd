extends Node3D
## Capítulo "Edson" (22/11/2026). Primeira pessoa, PC.
## A escola por enquanto é a montagem em grade do capítulo antigo, usada como
## caixa provisória: cada lugar do trajeto vai sendo trocado por um modelado.
const ESCOLA=preload("res://capitulo1/mapa/escola_grade.gd")
const JOGADOR=preload("res://edson/jogador.gd")
const HUD=preload("res://edson/hud.gd")
const ROTEIRO=preload("res://edson/roteiro.gd")
var roteiro: Node
# Campos que a montagem da escola e as portas perguntam ao dono.
var sound=null
var lightweight:=false
var brilho:=1.0
func _build_paths() -> void: pass
var school: Node3D
var jogador: CharacterBody3D
var hud: CanvasLayer
var tempo:=0.0

func _ready() -> void:
 school=ESCOLA.new(); add_child(school); school.build(self)
 jogador=JOGADOR.new(); add_child(jogador)
 jogador.global_position=school.spawn; jogador.rotation.y=PI*.5
 hud=HUD.new(); add_child(hud)
 roteiro=ROTEIRO.new(); add_child(roteiro); roteiro.setup(self)

func _process(dt: float) -> void:
 tempo+=dt
 school.update(dt,tempo)
 hud.dica.text=jogador.texto_mira()
