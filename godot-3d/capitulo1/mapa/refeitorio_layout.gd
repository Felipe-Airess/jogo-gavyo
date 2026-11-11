extends RefCounted
## Espaço aprovado para produção nesta branch, em células (1 m).
## A grade é a fonte física; estes grupos dão função/medida aos seus marcadores.
const AREA:=Rect2i(74,13,21,23)
const PALCO:=Rect2i(80,15,10,3)
const SOFA:=Rect2i(84,16,2,1)
## Escada traseira original, subindo de oeste para leste (correção de Felipe).
const ESCADA:=Rect2i(80,15,5,1)
## Felipe corrigiu a foto antiga: duas fileiras de mesas verdes, mantendo
## o passo de 3 m anterior; cadeiras escolares verdes soltas, sem pilha.
const ALTURA_MESA:=.78
const MESAS:=[Rect2i(80,21,4,2),Rect2i(87,21,4,2),Rect2i(80,24,4,2),Rect2i(87,24,4,2),Rect2i(80,27,4,2),Rect2i(87,27,4,2),Rect2i(80,30,4,2),Rect2i(87,30,4,2)]
const CARRINHO:=Rect2i(81,33,1,1)
const PASSA_PRATO:=Rect2i(83,35,4,1)
const COLUNAS_PATIO:=77
const COLUNAS_LESTE:=92
const LINHAS_PATIO:=[16,19,22,25,28,31,34]
const LINHAS_LESTE:=[19,22,25,28,31,34]
static func escada(v: Vector2i) -> bool: return ESCADA.has_point(v)
static func sofa(v: Vector2i) -> bool: return SOFA.has_point(v)
static func palco(v: Vector2i,g) -> bool: return g.chv(v)=="_" or (SOFA.has_point(v) and g.chv(v)=="%")
static func mesa(v: Vector2i) -> bool:
 for r in MESAS:
  if r.has_point(v): return true
 return false
