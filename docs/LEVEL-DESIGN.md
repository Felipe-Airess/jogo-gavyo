# Level design — capítulo 1 (rota principal)

Processo (skill `level-design`): ritmo como dados → portões validados →
blockout no mapa de texto → percurso automático → só então decorar.
Ferramenta de análise: `godot-3d/tools/mapa_rota.gd` (mapa visto de cima com a
rota e a distância de cada trecho).

## Curva de tensão (dente de serra)

| # | Trecho | Dinâmica | Tensão |
|---|---|---|---|
| 1 | Salinha → refeitório | aprender: sons, palco (1º parkour sem perigo), 1º observador | 0,1 |
| 2 | Cozinha | timing entre paredes, "quase pega" | 0,7 |
| 3 | Secretaria | busca (chave) com caçador no corredor ao lado | 0,4 |
| 4 | Coordenação | contorno pelo jardim (parede nova de Felipe) | 0,4 |
| 5 | Sala dos professores → **quadra** | bilhete manda à quadra; stealth a céu aberto entre bancos, caçador patrulhando; chave no vestiário | **0,8** |
| 6 | Cantina → telhado | escalada e chute (respiro) | 0,2 |
| 7 | Corredor de cima | **barricada** de carteiras força o desvio por duas salas escuras (vãos abertos, esconderijo) | 0,6 |
| 8 | Bolsa → senha | 3 fechaduras; senha **meio apagada**, o resto só com a lanterna do celular | 0,3 |
| 9 | Grade → ritual | gravar pela fresta | 0,9 |
| 10 | Fuga | perseguidor, placas de SAÍDA | **1,0** |

## Portões (ordem validada pelo percurso automático)
acordar → cozinha (chave da cozinha) → 3 chaves (secretaria, coordenação,
vestiário da quadra) → fundos da cantina (chave da cozinha) → telhado →
corredor de cima (desvio pelas salas c/d) → bolsa (3 chaves) → senha (lanterna,
que vem com a bolsa) → grade → ritual → portão 1.

## Feito em 10/11/2026
- Quadra: vestiário (sala J) com a chave dos professores, banco e armário;
  9 bancos (blocos baixos) espalhados como cobertura; armário na parede oeste;
  posto 7 no meio da quadra virou caçador (CACADORES 1, 5, 7; o 6 virou observador).
- Sala dos professores: bilhete [PROVISÓRIO] mandando ao vestiário.
- Andar de cima: salas c (Sala de vídeo) e d (Depósito do 3º andar) ao lado do
  corredor da cantina, ligadas por vãos abertos; barricada de carteiras na
  linha 27 do corredor; armário na sala d.
- Senha: "27 _ _" sem luz; com a lanterna do celular perto, aparece "7 x 2 = 14"
  e o "14". Sem lanterna, interagir diz que está apagado.
- Percurso automático: 22/22 (com a etapa da lanterna); ~470 s em linha reta.

## Próxima etapa (proposta)
- Coordenação trancada, entrada pela ventilação (duto com caçador passando embaixo).
- Secretaria: gavetas com barulho (rápido = range; devagar = demora).
- Fuga com duas saídas do pátio do ritual e a estante que o perseguidor derruba.
- Decorar a quadra (traves, arquibancada) e o vestiário com os modelos de Felipe.
