# Corrida do Miguel — variação rápida para você ver (13/11/2026)

**Rascunho, não aprovado, e o jogo NÃO usa.** O clipe aprovado `Sprint`
continua intacto e continua sendo o da corrida. A variação entrou na
biblioteca com outro nome, `SprintB`, só para comparar.

Feito às pressas, a seu pedido, **antes** de confirmar o que continua visível
em 1ª pessoa (o contexto pedia essa confirmação primeiro).

## O que eu vi no clipe atual

- o tronco vai ~45° caído para a frente o ciclo inteiro (a inclinação está toda
  no quadril; a coluna nem tem chave);
- os braços quase não balançam: ficam baixos e abertos, as duas mãos perto da
  cintura.

## O que a variação muda

Edição offline no rig do Blender (`tools/blender/corrida_variacao.py`), sem
código escrevendo pose em tempo de execução:
- tronco ~17° mais ereto (coluna e peito), pescoço compensando 5°;
- braços dobrados e bombeando para frente e para trás, cada um acompanhando a
  perna oposta (o sinal vem das próprias pernas do clipe);
- cotovelos um pouco mais junto do corpo.

Pernas, quadril, duração (0,67 s) e laço não mudaram.

## Capturas

- `corrida-lado.jpg` e `corrida-frente.jpg`: **Godot**, os dois clipes lado a
  lado no Miguel do jogo, 8 instantes do ciclo
  (`capturar_corrida.gd` refaz).
- `blender-original-x-variacao.jpg`: Blender, só para revisão da edição (não
  vale como prova do jogo).

## Autocrítica

- **A mão da frente sobe demais**: em alguns quadros chega na altura do rosto.
  Exagerei o balanço e o fechamento do cotovelo; precisa baixar.
- É uma correção procedural por cima de um clipe ruim, não uma corrida animada
  de verdade. Ombros, cabeça e mãos não têm atraso nem peso.
- Só olhei quadros parados. **Não vi em movimento** nem dentro do jogo, com a
  câmera e a velocidade reais.
- Sem medição no padrão da morte (pés deslizando, etc.): as pernas não mudaram,
  mas não medi.
- Não rodei a suíte de testes depois de gravar o clipe na biblioteca. Como o
  jogo não referencia `SprintB`, o risco é baixo, mas não está verificado.

Para remover: apagar `SprintB` de `capitulo1/animacoes/biblioteca.res` (ou
reverter o commit).
