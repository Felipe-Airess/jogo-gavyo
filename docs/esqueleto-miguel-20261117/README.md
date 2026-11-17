# Ombros do Miguel — esqueleto corrigido (17/11/2026)

**Aguardando avaliação do Felipe.** Pedido dele: "ele tá com os ombros altos
e bem estranho, nada normal". A variação de corrida `SprintB` foi retirada
(commit de reversão; o `Sprint` aprovado nunca mudou).

## Capturas (Godot)

- `ombros-costas.jpg` — **antes | depois** pelas costas, como o jogador vê:
  parado, andando, correndo;
- `ombros-frente.jpg` e `ombros-tres-quartos.jpg` — o mesmo de frente e em 3/4;
- `diagnostico-juntas.jpg` — juntas do esqueleto desenhadas sobre a malha
  (Miguel e Felipe, repouso e parado), usada no diagnóstico.

## A causa (medida)

Não era peso de pele nem o modelo. Era a importação.

1. O Miguel do Tripo foi modelado com **os braços quase colados ao corpo
   (69°)** e a **clavícula caindo 30°** do pescoço para o ombro, como num corpo
   de verdade. Felipe, Bola, Alessandro e Sorriso vieram quase em T, com
   clavícula de 6° a 19°.
2. Na importação, o Godot "corrige" todo esqueleto para a pose em T de
   referência (`retarget/rest_fixer/fix_silhouette`, com tolerância de 1°).
   No Miguel isso **girava a clavícula 30° para cima**, levando junto a malha
   do ombro e a faixa verde do uniforme: ombro encolhido o tempo todo.
3. Medido a partir do pescoço: o topo do ombro (19 cm para fora) **subia**
   0,9 cm quando o Miguel ficava parado; no Felipe desce 2,2 cm.
4. A tentativa de 10/11 (`miguel_rig2`, pesos refeitos) tinha o mesmo defeito,
   porque não mexia nisso.

## A correção

Uma linha na importação do Miguel (`miguel_leve.fbx.import` e o detalhado):
as duas clavículas ficam **fora** da correção de silhueta. A clavícula volta a
ser a do modelo e as animações se aplicam a partir dela. Malha, pesos, clipes
e o resto do esqueleto não mudaram. Testei também tirar os braços da correção:
quebrou os braços (iam para trás) e foi descartado.

Para desfazer: apagar a linha `fix_silhouette/filter` nos dois `.import`.

## Efeito colateral e o que fiz

Com o ombro mais baixo, a mão do Miguel **alcança ~6 cm menos à frente** no
gesto de pegar da mesa (`PickUp_Table`). A bolsa ficou fora de alcance: o jogo
não achava lugar para ele ficar de pé perto da mesa.

- A **mesa da bolsa** passou de **65 para 50 cm de fundo** (tamanho de carteira
  escolar). A bolsa continua no centro e na mesma célula; Miguel chega 7,5 cm
  mais perto pelos dois lados.
- Tentei antes encostar a bolsa na borda norte: resolvia os testes (que chegam
  pelo norte) mas quebrava o percurso (que chega pelo sul, como quem entra pela
  porta). Desfeito.
- Mão no alvo ao pegar a bolsa: erro de **4,3 cm** (base: 2,4 cm; limite: 9 cm).

## Testes

- Suíte do capítulo: **36/36 suítes, nenhuma falha** (rodada depois da mesa nova; desta vez nem o erro antigo do som ao sair apareceu).
- Percurso (modo rota): **22/22, 0 mortes.**
- Antes de tudo isso, `capitulo1_morte_test` (13 regras de contato da morte)
  passou com o ombro corrigido.

**O que não provam:** que o ombro está bonito (só as capturas); que nenhum
outro gesto de mão perdeu precisão sem teste (pegar a bolsa era o único que
falhou, e só o percebi porque havia teste); furtividade (o modo rota desliga a
percepção); celular, navegador e Mac (não testei).

## Autocrítica

- **Pode ter ficado caído demais.** O ombro agora desce mais que o do Felipe
  (a 22 cm do pescoço: −6,6 cm contra +1,3). É o ângulo do modelo; não há como
  pedir "metade" na importação. Se achar caído, a saída é refazer a pose de
  repouso no Blender, um trabalho maior.
- **Correndo, ainda há uma dobra levantada no ombro direito**, antes e depois.
  Vem do clipe (braço alto), não da clavícula.
- **O cultista tem o mesmo problema** (clavícula de 34°, braços colados). O
  manto esconde, mas a mesma linha resolveria. Não mexi: você pediu o Miguel.
- A mesa da bolsa mudou de tamanho por causa do alcance. É uma consequência,
  não uma escolha de cenário.

## Andar e correr: "parece que ele fica encolhido" (Felipe, 17/11)

**Medido:** isso vem dos clipes `Walk` e `Sprint`, não do esqueleto. Parado, o
clipe gira a clavícula 8° a partir do repouso; andando e correndo, 40–41°. A
junta de cada braço vai 4,5 cm para dentro e 6 cm para trás: ombros fechados e
juntos. O Felipe tem o mesmo nos mesmos clipes.

**Variante (rascunho, o jogo ainda não usa):** `Walk_ombro` e `Sprint_ombro`
na biblioteca. Só as trilhas das duas clavículas mudam: ficam perto da média do
`Idle`, guardando 25% do movimento original. Pernas, tronco, braços e cabeça
são idênticos. Edição offline: `godot-3d/tools/clavicula_clipes.gd`.

| Junta do braço vs. pescoço (média do ciclo) | para fora | para trás |
|---|---:|---:|
| Parado (`Idle`) | 16,6 cm | 2,9 cm |
| Andar atual / novo | 12,1 / **15,7** cm | 7,4 / **4,2** cm |
| Correr atual / novo | 12,3 / **15,8** cm | 7,3 / **4,2** cm |

Capturas: `andar-atual-x-novo.jpg` e `correr-atual-x-novo.jpg` (costas,
frente, lado; 4 momentos do ciclo; o rótulo indica qual é qual, de costas a
ordem se inverte).

**Limites:**
- correndo, de lado quase não muda: lá o encolhido é sobretudo o **tronco
  inclinado 40° com a cabeça baixa**, que é o próprio clipe. Isso só se
  resolve com outra corrida;
- é uma atenuação de trilha, não animação nova; ombros sem atraso nem peso;
- olhei quadros parados, não em movimento no jogo.

**No jogo (Felipe aprovou, 17/11):** o Miguel anda e corre com
`Walk_ombro`/`Sprint_ombro`, inclusive a cópia dele em primeira pessoa. Os
cultistas continuam com `Walk`/`Sprint`. A troca está em
`capitulo1/animacoes/controlador.gd` (`MIGUEL`); o ritmo dos passos segue
medido no clipe original, porque as pernas são idênticas. Para voltar, basta
esvaziar esse dicionário.

Testes depois da troca: suíte **36/36 sem falha** (o script acusou só o erro
antigo e intermitente do som ao sair, que também ocorre na base); percurso
**22/22, 0 mortes**. Os testes que esperavam `Walk`/`Sprint` no Miguel foram
ajustados para os nomes novos.
