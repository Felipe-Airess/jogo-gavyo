# Iluminação da rota do capítulo 1 (cultistas) — Plano

> **Para agentes:** REQUIRED SUB-SKILL: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans. Passos em checkbox (`- [ ]`).

**Objetivo:** levar a luz assada, hoje só no trecho 1 (salinha → refeitório → cozinha), para o resto da rota obrigatória do capítulo, até o portão 1.

**Arquitetura:** o sistema de 13/11 (`capitulo1/mapa/luz_assada.gd` + `tools/luz_assada/assar.gd`) já trata uma lista de zonas. O plano:
- passa a descrever as zonas por **célula da grade e andar**, em vez de coordenadas digitadas à mão;
- libera o **andar de cima**;
- acrescenta as zonas da rota em **dois trechos**, cada um com captura e parada para o Felipe avaliar.

Nada de motor novo, nada de Blender: o mesmo assador, o mesmo shader e o mesmo arquivo.

**Stack:** Godot 4.5.1, renderizador Compatibility, GDScript com indentação de 1 espaço (padrão do projeto). Testes do projeto rodam com `--headless --text-driver Dummy`.

**Spec:** `docs/iluminacao-trecho1-20261113/README.md` (o que foi feito, as medições, a autocrítica) e o pedido do Felipe de 25/11: "arrumar a iluminação, que só foi feita no refeitório".

## Rota obrigatória (medida no código em 25/11)

A rota vem do `tests/capitulo1_percurso_test.gd` e as células vêm de `terreo.txt` e `superior.txt`.

| Trecho | Ambiente | Células (x0,z0)–(x1,z1) | Andar | Lâmpadas hoje |
|---|---|---|---|---|
| 1 (pronto) | salinha, refeitório, cozinha | — | 0 | 9 assadas |
| 2 | Fundos da cantina (H) | (86,41)–(94,45) | 0 | 0 (área aberta) |
| 2 | Corredor de cima da cantina (Y) | (87,15)–(89,38) | 1 | 2 dinâmicas |
| 2 | Corredor de cima, longo | (20,12)–(89,14) | 1 | 7 dinâmicas, uma a cada 12 m |
| 2 | Corredor de cima, oeste (U) | (5,12)–(18,13) | 1 | 2 dinâmicas |
| 2 | 3 Informática (bolsa `$`) | (13,5)–(19,10) | 1 | 1 |
| 2 | 3 Enfermagem (lousa com a senha) | (5,5)–(11,10) | 1 | 1 **apagada de propósito** |
| 3 | Pátio de química (escada `<`, checkpoint `+`, ritual `*`) | (21,2)–(40,10) | 0 | 0 (céu aberto, velas) |
| 3 | Passagem para o portão 1 (V) | (77,50)–(80,78) | 0 | 1 em (78,69) |

O trecho da fuga entre o pátio e a passagem atravessa a circulação aberta da escola, que tem 2.445 m². Ele **não** é assado neste plano: só ganha ajuste de lâmpadas (Tarefa 4).

## Restrições globais

- **Godot 4.5.1 Compatibility.** Não atualizar engine nem trocar renderizador.
- **Limite do Compatibility:** 8 luzes por objeto e 32 por quadro. Luz mascarada (`light_cull_mask`) não ocupa as 8 vagas, mas ocupa as 32.
- **Tudo reversível:** `-- --sem-luz-assada` e a ausência do arquivo voltam para a luz antiga; o arquivo desatualizado volta sozinho, avisando no log.
- **Nunca preto:** a oclusão escurece no máximo até 45% do ambiente (`OCLUSAO_MIN:=.45`).
- **Lâmpada que pisca continua dinâmica.** Lâmpadas em `escola.lampadas_falhando` não entram no assado. O pisca é susto, e ninguém tira susto sem o Felipe decidir.
- **A sala da lousa (3 Enfermagem) continua escura.** A senha exige a lanterna (`capitulo1_fluxo_test`: "sem lanterna a senha está meio apagada").
- **Luz é risco:** a percepção dos cultistas usa as mesmas lâmpadas. Toda lâmpada mais forte muda a furtividade naquele ponto, e isso tem de ser dito ao Felipe.
- **Nada visual está pronto sem captura do jogo.** Cada trecho termina com capturas antes e depois e para até o Felipe avaliar.
- **Máquina-alvo:** MacBook Pro 2014, Iris 5100. O mínimo aceitável é **30 FPS** jogando. Neste Mac a GPU é real, ao contrário do llvmpipe de 13/11, então dá para medir de verdade.
- **Falas e textos são do Felipe.** Este plano não cria nenhum.

## Review Focus

1. **Apagão e sustos no andar de cima:** quando uma lâmpada de corredor apaga num susto, a luz assada da zona inteira cai junto (`atualizar()` faz isso por zona). Num corredor de 70 m pode apagar coisa demais. Teste na Tarefa 3.
2. **Mesma célula nos dois andares:** `AJUSTES` usa `Vector2i` como chave. Uma lâmpada de cima e outra de baixo na mesma célula colidiriam. Teste na Tarefa 1.
3. **Arquivo maior e assar mais lento:** com 8 zonas novas, o `.scn` cresce, e o tempo de carga do capítulo pode subir no Iris. Medição na Tarefa 5.
4. **Personagem escuro em área assada:** os cultistas de manto preto não recebem luar nem rebatida assados e somem fora das poças. É bom para o medo e ruim para a leitura. Captura obrigatória com um cultista no pátio de química (Tarefa 4).
5. **Lousa legível sem lanterna:** se o luar assado entrar forte pela janela da 3 Enfermagem, o enigma fica sem graça. Teste na Tarefa 3.

---

### Task 1 (Tarefa 1): Zonas por célula e andar, lâmpadas de cima ajustáveis

**Arquivos:**
- Modificar: `godot-3d/capitulo1/mapa/luz_assada.gd`
- Modificar: `godot-3d/tools/luz_assada/assar.gd` (a parte que nomeia `trecho1.json`)
- Teste: `godot-3d/tests/luz_assada_test.gd`

**Interfaces produzidas:**
- `static func caixa(c0: Vector2i, c1: Vector2i, andar: int) -> AABB`. Faz:
  - `pos = ORIGEM + Vector3(c0.x - .401, andar*LEVEL - .2, c0.y - .401)`
  - `tam = Vector3(c1.x - c0.x + .802, 3.54, c1.y - c0.y + .802)`
  - Usa `ORIGEM = Vector3(-53, 0, -36)` e `LEVEL = 3.4`.
- `ZONAS` vira `static var ZONAS: Array`, montada a partir de `const ZONAS_FONTE`. Cada item tem **ou** `{"nome", "caixa", "trecho"}` (as 3 de 13/11, com as caixas antigas intactas) **ou** `{"nome", "c0", "c1", "andar", "trecho"}` (as novas). O formato `{"nome", "caixa"}` que os leitores usam não muda.
- `AJUSTES` passa a usar a chave `Vector3i(x, z, andar)`. O `compor()` deixa de pular `y > LEVEL`.
- `ARQUIVO := "res://capitulo1/assets/luz_assada/capitulo1.scn"`. O `.json` vira `capitulo1.json`. Renomeie os arquivos atuais com `git mv`.

- [ ] **Passo 1: testes que falham** (em `luz_assada_test.gd`, antes de subir o jogo):
  ```gdscript
  check(LA.caixa(Vector2i(96,16),Vector2i(100,20),0).is_equal_approx(AABB(Vector3(42.599,-.2,-21.401),Vector3(4.802,3.54,4.802))),"caixa por célula reproduz a zona do depósito de 13/11")
  check(LA.ZONAS[1]["caixa"].is_equal_approx(AABB(Vector3(24.049,-.2,-21.401),Vector3(18.352,3.54,21.002))),"refeitório igual ao de 13/11")
  check(LA.caixa(Vector2i(13,5),Vector2i(19,10),1).position.y>3.0,"andar de cima fica acima do térreo")
  ```
  Depois de subir o jogo: uma lâmpada de cima com ajuste em `AJUSTES` recebe a energia do ajuste. Use a de `(17,12,1)`, com energia 1.1, num teste temporário.
- [ ] **Passo 2:** rodar `--script res://tests/luz_assada_test.gd`. Esperado: FAIL em `caixa` (função inexistente).
- [ ] **Passo 3:** implementar o descrito em Interfaces. As 3 zonas de 13/11 continuam com a `caixa` explícita: a borda leste-oeste do refeitório cai em meia célula (x = 77,45) e não pode ser expressa por células inteiras. Mudá-la obrigaria a reassar o trecho 1.
- [ ] **Passo 4:** `git mv` dos arquivos `trecho1.*` para `capitulo1.*`. Rodar `luz_assada_test` e `cozinha_visual_test`. Esperado: tudo PASS, e o arquivo assado **casa sem reassar**, porque as zonas são as mesmas.
- [ ] **Passo 5:** commit `Luz assada: zonas por célula e andar; lâmpadas de cima ajustáveis`.

### Task 2 (Tarefa 2): Ferramenta de captura da rota (antes de mudar a luz)

**Arquivos:**
- Criar: `docs/iluminacao-rota-20261125/capturar_rota.gd`. Copie o modelo de `docs/diagnostico-cenario-20261111/capturar_trecho1.gd`, com as funções `olho()`, `jogo()` e os modos `clara` e `noite`.
- Saída: `docs/iluminacao-rota-20261125/pares/<antes|depois>-<noite|clara>-NN-nome.jpg` e `desempenho-<antes|depois>.tsv` (desenhos, triângulos e FPS por ângulo).

**Ângulos (16, na altura do olho, salvo onde indicado):**

| Nº | De | Para |
|---|---|---|
| 01 | porta dos fundos da cantina | para o pátio dos fundos |
| 02 | fundos da cantina | olhando a parede de escalada |
| 03 | corredor da cantina, em cima | olhando para o sul |
| 04 | corredor longo, x=88 | olhando para oeste |
| 05 | corredor longo, x=55 | olhando para oeste |
| 06 | corredor longo, x=25 | olhando para oeste |
| 07 | corredor oeste | olhando a porta da 3 Informática |
| 08 | 3 Informática, porta | olhando a bolsa |
| 09 | 3 Informática, fundo | olhando a porta |
| 10 | 3 Enfermagem, sem lanterna | olhando a lousa |
| 11 | 3 Enfermagem, com lanterna | olhando a lousa |
| 12 | pé da escada (`+`) | olhando o pátio |
| 13 | pátio | olhando o ritual (`*`), com cultistas |
| 14 | pátio, agachado atrás do `%` | — |
| 15 | passagem V, x=78 z=55 | olhando o portão |
| 16 | portão | olhando de volta |

- [ ] **Passo 1:** escrever o script. Ele só lê a cena e nunca altera o jogo. Uso:
  ```
  "$GODOT" --path godot-3d --script "$PWD/docs/iluminacao-rota-20261125/capturar_rota.gd" -- <pasta> <noite|clara> <antes|depois>
  ```
  Rode **com janela** (sem `--headless`), porque é a GPU do Mac que vale.
- [ ] **Passo 2:** rodar os modos `antes noite` e `antes clara`. Esperado: 32 JPGs e um `.tsv` com 16 linhas. Abra 4 delas (04, 08, 10, 13) e confirme que o ângulo mostra o que a tabela diz.
- [ ] **Passo 3:** commit `Capturas "antes" da rota do capítulo 1 (iluminação)`.

### Task 3 (Tarefa 3): Trecho 2 — subida até a bolsa

**Arquivos:**
- Modificar: `godot-3d/capitulo1/mapa/luz_assada.gd` (`ZONAS_CELULAS` e `AJUSTES`)
- Modificar: `godot-3d/capitulo1/mapa/superior.txt` **só** se for preciso acrescentar `L`. Avise o Felipe de cada `L` novo.
- Teste: `godot-3d/tests/luz_assada_test.gd`
- Arquivo gerado: `godot-3d/capitulo1/assets/luz_assada/capitulo1.scn` (reassar)

**Zonas** (com `"trecho": 2`): as 6 da tabela da rota, com as células de lá.

**Lâmpadas: valores iniciais para a captura** (o Felipe aprova ou não):

| Chave `Vector3i` | Lugar | Energia | Alcance | Fixa |
|---|---|---|---|---|
| (88,25,1), (88,14,1) | corredor da cantina | 1.3 | 7.5 | sim |
| (76,13,1), (52,13,1), (28,13,1) | corredor longo, uma sim, uma não | 1.5 | 8.0 | sim |
| (64,13,1), (40,13,1) | corredor longo, entre elas | **não entram** | — | — |
| (17,12,1) | corredor oeste, frente da 3 Informática | 1.6 | 7.0 | sim |
| (16,8,1) | 3 Informática | 1.2 | 5.5 | sim |
| (8,8,1) | 3 Enfermagem | **fica apagada** | — | — |

As de (64,13,1) e (40,13,1) ficam dinâmicas e podem piscar. Assim o corredor alterna poça, escuro e pisca, em vez de ficar uniforme.

- [ ] **Passo 1: testes que falham:**
  - **Cobertura:** os pontos da rota caem numa zona do trecho 2. Use `LA.zona_de` nas células (90,43,0), (88,30,1), (55,13,1), (10,12,1), (15,7,1) e (8,7,1), convertidas com `escola.cel(x, z, altura)`.
  - **Lousa escura:** com Miguel em (8,7,1), sem lanterna, `fluxo.senha_lida` continua `false` depois de 2 s olhando a lousa. Reaproveite a checagem do `capitulo1_fluxo_test`.
  - **Apagão de corredor** (Review Focus 1): apagar a lâmpada de (76,13,1) não pode zerar a luz assada perto de (28,13,1). Se o assado é por zona, isso **falha** e obriga a dividir o corredor longo em 3 zonas: (20,12)–(43,14), (44,12)–(67,14) e (68,12)–(89,14).
- [ ] **Passo 2:** rodar. Esperado: FAIL na cobertura.
- [ ] **Passo 3:** acrescentar as zonas e os ajustes. Reassar:
  ```
  "$GODOT" --headless --path godot-3d --script res://tools/luz_assada/assar.gd -- --luz-assada-fonte
  ```
  Anote o tempo e o tamanho do `.scn`.
- [ ] **Passo 4:** rodar `luz_assada_test`, `capitulo1_fluxo_test`, `capitulo1_fluxo_chaves_test` e `capitulo1_percepcao_test`. Esperado: tudo PASS.
- [ ] **Passo 5:** capturas `depois` (Tarefa 2, ângulos 01–11, `noite` e `clara`). Monte as pranchas antes|depois. Escreva em `docs/iluminacao-rota-20261125/README.md`:
  - o que mudou;
  - o que os testes **não** provam;
  - a autocrítica;
  - onde Miguel ficou mais exposto.
- [ ] **Passo 6:** commit `Luz assada no trecho 2 (fundos da cantina, andar de cima, bolsa)`. **Parar para o Felipe avaliar as capturas.**

### Task 4 (Tarefa 4): Trecho 3 — pátio do ritual, fuga e portão

**Arquivos:** os mesmos da Tarefa 3. Se precisar, também `godot-3d/tools/luz_assada/assar.gd` (`LUA_DIR`), mas só com aprovação.

**Zonas** (com `"trecho": 3`):
- pátio de química (21,2)–(40,10);
- passagem do portão (77,50)–(80,78).

**Lâmpadas:**
- (78,69,0): energia 1.8, alcance 8.0, fixa. É a única luz da passagem, então vira o "alvo" da fuga.
- No trecho de fuga fora das zonas, **só ajuste**, sem assar: (78,44,0) e (54,41,0), energia 1.4 e alcance 7.5, nas viradas da rota.

**O pátio não ganha lâmpada.** Lá a luz é o luar assado mais as velas vermelhas do ritual, que continuam dinâmicas.

- [ ] **Passo 1: testes que falham:**
  - **Cobertura:** (29,9,0) checkpoint, (36,6,0) ritual, (78,58,0) e (78,77,0) caem em zona.
  - **Ritual:** as velas do ritual (luzes de `patio_ritual.gd`) **não** estão mascaradas contra a camada assada. Elas têm de iluminar o pátio assado.
  - **Furtividade:** "agachado, passa pelo pátio sem o ritual notar". É o mesmo do `capitulo1_percurso_test` no modo pátio, e continua PASS.
- [ ] **Passo 2:** rodar. Esperado: FAIL na cobertura.
- [ ] **Passo 3:** implementar e reassar.
- [ ] **Passo 4:** rodar a suíte completa (`bash scripts/testar-capitulo1.sh`) e o percurso (`bash scripts/testar-percurso.sh`). Esperado: 0 falhas nos dois.
- [ ] **Passo 5:** capturas `depois`, ângulos 12–16. O ângulo 13 tem de mostrar um cultista (Review Focus 4). Acrescente ao README do trecho.
- [ ] **Passo 6:** commit `Luz assada no trecho 3 (pátio do ritual, passagem do portão)`. **Parar para o Felipe avaliar.**

### Task 5 (Tarefa 5): Desempenho no Mac (Iris 5100) e partida gravada

**Arquivos:** `docs/iluminacao-rota-20261125/README.md` (seção Desempenho).

- [ ] **Passo 1:** comparar `desempenho-antes.tsv` com `desempenho-depois.tsv` por ângulo: desenhos, triângulos e FPS. Medir o tempo de carga do capítulo com e sem `--sem-luz-assada`, 3 vezes cada.
- [ ] **Passo 2:** o Felipe joga a rota inteira uma vez (`JOGAR-PROTOTIPO.command`). Rodar `python3 tools/analisar-partida.py`. Esperado: FPS do pior 5% de cada fase **≥ 30**, e nenhum quadro acima de 100 ms fora do carregamento.
- [ ] **Passo 3:** se algum trecho ficar abaixo de 30 FPS, a primeira medida é subir `PASSO_PAREDE` e `PASSO_TETO` do assador **só daquele trecho** e reassar. Não mexa nas lâmpadas antes disso.
- [ ] **Passo 4:** commit `Iluminação da rota: desempenho medido no Mac`.

### Task 6 (Tarefa 6) (opcional, só se o Felipe pedir): pendências do trecho 1

São as duas da autocrítica de 13/11:
- a salinha ficou mais escura do que antes (subir a energia em `AJUSTES[(98,16,0)]`);
- a mancha estourada na parede da cozinha atrás do cultista (`noite-12`).

Cada uma é uma tarefa com captura antes e depois. Fica de fora do escopo a menos que o Felipe peça.
