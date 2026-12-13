# Luta dentro do capítulo 1

Decisões de Felipe (13/12): ser pego por um cultista comum abre a luta, **no lugar** do desafio de setas; perdeu, morre
(cena de morte de hoje); vencer é difícil. O perseguidor continua como antes; a luta final no portão fica para depois.

## Como funciona
- `capitulo1/game.gd` (`_grab_player`) chama `lateral/luta_historia.gd`, que estende a luta 3D.
- Começa onde o Miguel foi pego, sem os limites do pátio, com câmera própria para sala fechada.
- Dano do cultista x1,7 (três golpes limpos matam), bloqueia mais, cabeça aguenta 25% mais.
- A luta só vale numa partida de verdade: os testes do capítulo continuam com as setas.

## Teste
`lateral/teste_historia.gd` (7 situações, com fotos opcionais).

## Ainda não
- Testado num único lugar (a salinha onde o Miguel acorda). Corredores, escada e andar de cima: não testados.
- Os outros cultistas ficam parados enquanto a luta acontece.
- A fala ao vencer está marcada como [PROVISÓRIO].
- Os documentos do capítulo ainda descrevem o desafio de setas para os cultistas comuns.
