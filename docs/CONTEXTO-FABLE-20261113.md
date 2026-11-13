# Gavião — contexto para o Fable: animações, iluminação e cenário (13/11/2026)

Responda sempre em **português do Brasil**. Este documento é o seu ponto de
partida. Ele resume o estado real do projeto até 13/11 e aponta os arquivos que
você deve ler. Não confie em documento antigo que contradiga este: confira no
código.

---

## 1. O projeto em 10 linhas

- **Jogo:** Gavião, terror psicológico e furtividade em 3D numa escola pública de
  Fortaleza (E.E.E.P. Joaquim Antônio Albano), inspirada na real. Protagonista:
  Miguel. Só o **capítulo 1** existe (não planejar o capítulo 2).
- **Engine:** Godot **4.5.1**, renderizador **Compatibility**. **Não atualizar a
  engine.** Plataformas: PC modesto, **web** e **Android** (toque).
- **Pasta do jogo:** `godot-3d/` · cena: `godot-3d/capitulo1/main.tscn`.
- **Mapa:** grade de texto `godot-3d/capitulo1/mapa/terreo.txt` e `superior.txt`
  (1 caractere = 1 m), lida por `grade.gd` e montada por `escola_grade.gd`. A
  grade é a fonte de colisão, salas, portas, IA, objetivos e testes.
- **Direção vigente:** `docs/NOVA-DIRECAO-20261111.md`. Leia inteira. Ela
  prevalece sobre tudo.
- **Diagnóstico do cenário:** `docs/DIAGNOSTICO-CENARIO-20261111.md`.
- **Roteiro e decisões do Felipe:** `docs/ROTEIRO-CAPITULO1.md`, com a tabela de
  decisões no fim.
- **Histórico:** `docs/TIMELINE.md` (fim) e `CLAUDE.md`. `AGENTS.md` tem muita
  história das fases antigas (Phaser e combate); não é direção atual.

## 2. Branch para começar

Use **`feat/cozinha-level-design`**. Ela contém, em ordem:

1. salinha de materiais modelada + correção do armário + desgaste;
2. refeitório modelado + posto 6 fora do refeitório (`feat/refeitorio-modelado-v2`);
3. cozinha refeita em cinza (`docs/level-design-cozinha-20261112/ESPACO.md`).

Há também a **`feat/luz-assada-v2-trecho1-20261112`** (lightmap da salinha e do
refeitório). Ela é uma prova ainda não aprovada (seção 5). Não junte nada na
`main`. Mudança grande vai em branch nova, a partir da `feat/cozinha-level-design`.

## 3. Regras do Felipe (obrigatórias)

- Trabalho **pequeno, verificável e reversível**. Uma região ou um sistema por vez.
  Pare ao fim de cada etapa e espere a aprovação dele.
- **Nada visual é "pronto" sem captura real do Godot**: antes e depois, mesmos
  ângulos, luz clara e de noite, visão do jogador e visão geral. Não declare nada
  bonito sem imagem. Render do Blender **não vale** como prova do jogo.
- **Testes não medem a experiência.** O percurso no modo `rota` desliga a
  percepção dos cultistas: não prova furtividade. Diga isso sempre.
- Se não puder testar algo (celular, web, Mac), diga explicitamente. Nunca
  invente resultado.
- **Preservar** os modelos aprovados dos personagens, as animações aprovadas e o
  histórico. Não troque animação aprovada por procedural sem comparação visual.
- **O código nunca escreve pose de osso em tempo de execução.** Editar clipe
  offline no Blender pode.
- **`.blend` nunca dentro de `godot-3d/`**: o Godot trava ao importar. Use
  `arte/` ou `tools/blender/`.
- Textos e falas são do Felipe. Rascunho leva `[PROVISÓRIO]`. Falas do Miguel
  vêm dele.
- Commits terminam com a linha `Co-Authored-By` que o seu ambiente indicar, sem
  identificador de modelo.
- Seja **crítico** (seção 19 da direção): aponte problemas, não concorde por
  reflexo.

## 4. Ambiente (Linux na nuvem)

```bash
# Godot 4.5.1 Linux
mkdir -p ~/ferr && cd ~/ferr
curl -sSLO https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/Godot_v4.5.1-stable_linux.x86_64.zip
unzip -o Godot_v4.5.1-stable_linux.x86_64.zip
export GODOT=~/ferr/Godot_v4.5.1-stable_linux.x86_64
cd <repo> && $GODOT --headless --path godot-3d --import   # se cair, rode de novo

# Blender (4.0 no apt; a 4.5 do Felipe abre os .blend salvos na 4.0)
apt-get update && apt-get install -y blender python3-numpy
```

- **Testes:** `bash scripts/testar-capitulo1.sh` (34 suítes) e
  `bash scripts/testar-percurso.sh [--real|--furtivo]`.
- **Testes que esperam um quadro desenhado** (`luz_assada_test`, capturas) travam
  em `--headless`. Rode com `xvfb-run -a -s "-screen 0 1920x1080x24"` e sem
  `--headless`.
- **Capturas comparáveis:**
  - `docs/diagnostico-cenario-20261111/capturar_trecho1.gd` (16 ângulos,
    salinha → refeitório → porta da cozinha);
  - `docs/level-design-cozinha-20261112/capturar_cozinha.gd` (10 ângulos da
    cozinha);
  - uso: `xvfb-run -a "$GODOT" --path godot-3d --script "$PWD/<script>" -- <pasta> clara|noite`.
- O render do Blender 4.0 apt **não tem OpenImageDenoise**: desligue o denoise.
- `capitulo1_correcoes_test` ("cantarola cortando") falha ~1 vez em 5 na base:
  rode 3 a 5 vezes antes de concluir.

## 5. Estado e problemas conhecidos

### 5.1 Cenário

- **Feito:** salinha de materiais e refeitório modelados no Blender (GLB,
  scripts reprodutíveis em `godot-3d/tools/blender/deposito_esportes.py` e
  `refeitorio.py`; integração em `capitulo1/mapa/deposito_esportes.gd` e
  `refeitorio_visual.gd`). Cozinha só em cinza.
- **Ainda fraco no refeitório:**
  - verde em tudo (parede, viga, pilar, mesa, cadeira);
  - textura manchada nos pilares;
  - teto liso;
  - a primeira imagem ao sair da salinha não mostra o salão.
- **Resto da escola:** ainda é o kit de caixas (`kit.gd`), com revestimento plano
  e móveis Kenney. Ver o diagnóstico (A1–A10, LD1–LD8).
- **Regras técnicas do cenário (aprendidas na prática):**
  - colisão só em `BoxShape3D`, camada 1. A IA (`caminho.gd` e
    `game.gd::_build_paths`) **ignora** outras formas;
  - objeto com colisão fica sobre célula `%` ou `C` da grade. Há teste de
    amarração (`tests/refeitorio_grade_test.gd`);
  - não duplicar paredes nem colisão: o visual novo recorta o antigo
    (`append_sem_interior`);
  - não mover pontos da história sem atualizar `nivel.gd`, `objetivos.gd` e os
    testes.

### 5.2 Iluminação

- **Achado medido** (`docs/DESEMPENHO.md`, seção de 12/11):
  - **55 lâmpadas acesas** à noite;
  - o Compatibility desenha só **32 luzes por quadro** e **8 por objeto**;
  - malhas grandes perdem lâmpadas conforme a câmera: a luz "some" e a noite fica
    chapada.
- **Luz assada (branch `feat/luz-assada-v2-trecho1-20261112`, `LightmapGI`):**
  - **melhorou:** poças de luz e sombra das mesas no refeitório;
  - **piorou:** onde não chega lâmpada ficou **preto**, porque o lightmap não
    recebe a luz ambiente; as paredes fora dos lotes assados perderam luz; a luz
    do Miguel ainda está ruim;
  - **não reduziu desenhos** (615 na pior vista).
- **Pedido do Felipe:** a noite tem de ser legível ("o jogador deve enxergar onde
  pode andar") e composta por contraste, não por breu.
- **Caminho sugerido** (a validar com capturas):
  - assar a luz no **Blender (Cycles)** em textura ou cor de vértice, com um
    mínimo de ambiente;
  - manter poucas luzes dinâmicas: pendente da cozinha, lâmpadas que piscam,
    lanterna;
  - personagens iluminados por sondas de luz ou por uma luz de preenchimento
    local;
  - fazer as fotos de revisão no Blender **com a luz da noite do jogo**.
- **Testado e descartado** (não repita):
  - ocultação por setor da grade: piorou;
  - blocos de 32 m sem resolver as luzes: lâmpadas somem.

### 5.3 Animações

- **Personagens:** Tripo, em `godot-3d/capitulo1/assets/definitivos/`.
- **Clipes:** biblioteca única `godot-3d/capitulo1/animacoes/biblioteca.res`
  (~121 clipes, de Mixamo, Quaternius e Uthana), com retarget no Godot pelo
  perfil humanoide.
- **Rig do Blender:** `docs/RIG-MIGUEL.md`. Jogo → Blender com IK/FK e polos →
  jogo, com ida e volta exata (< 0,1 mm). Scripts em `tools/blender/`
  (`rig_miguel.py`, `exporta.py`, `poses.py`, `punhalada.py`, `cena_punhalada.py`)
  e importação com `godot-3d/tools/importar_clipe_blender.gd`.
- **Padrão de qualidade:**
  - `docs/PADRAO-ANIMACAO-MORTE.md`;
  - teste `tests/capitulo1_morte_test.gd` (13 regras: contato, pés sem deslizar,
    mãos na ferida, corpos sem atravessar);
  - `tools/revisar_clipes_capitulo.gd`, `tools/revisar_par.gd`.
- **Opinião do Felipe:** acha as animações feitas por IA "amadoras".
  - A **corrida** é a mais artificial.
  - Pedidos pendentes **no rig**: corrida (braços e postura), flash da câmera e
    mancar depois do agarrão.
  - A **luta do agarrão** deve ser refeita com os dois corpos, como foi a morte.
- **Atenção:**
  - a direção nova prevê **1ª pessoa** na maior parte do jogo. Antes de polir
    corrida e corpo inteiro, confirme com o Felipe o que continua visível (braços
    em 1ª pessoa, cutscenes, outros personagens);
  - a direção pede para **não** passar semanas em animação enquanto o cenário
    está ruim.

## 6. Skills disponíveis (`.claude/skills/`)

Leia o `SKILL.md` da frente em uso. Algumas citam Godot 4.7: confira as APIs
contra a 4.5.1.

| Frente | Skills |
|---|---|
| Diagnóstico | `investigate-first`, `router` |
| Cenário / level design | `level-design`, `godot-3d-world-building`, `godot-3d-essentials`, `godot-genre-horror`, `godot-genre-stealth` |
| Modelagem / arte | `blender-modeling`, `blender-asset-qa` (**obrigatória** antes de dar modelo por pronto), `reference-to-3d`, `multiview-fit-loop`, `create-game-assets`, `text-to-blender` |
| Iluminação / materiais | `godot-3d-essentials`, `godot-shaders`, `performance-optimization` |
| Animação | `blender-character-workflow`, `blender-animation`, `game-dev-combat-animation` (padrão e testes de golpes, agarrão e morte), `godot-animation`, `godot-animation-player`, `godot-animation-tree-mastery` |
| Câmera (1ª pessoa, depois) | `camera-systems` |
| IA / furtividade | `game-ai`, `godot-state-machine-advanced`, `godot-genre-stealth` |
| Física | `godot-physics`, `physics-tuning` |
| Git | `git-workflow-and-versioning` |

As skills não instalam Blender, MCPs nem modelos. Se faltar um recurso, registre
a limitação e use o caminho local disponível.

## 7. Ordem recomendada (uma etapa por vez, parando para aprovação)

1. **Iluminação do trecho 1** (salinha → refeitório → cozinha):
   - luz noturna legível e composta;
   - sem preto onde se anda;
   - Miguel e cultistas iluminados;
   - medir desenhos e luzes antes e depois;
   - capturas clara e noite nos ângulos dos scripts.
2. **Acabamento do cenário do trecho:**
   - refeitório: cores com contraste, teto, primeira imagem ao sair da salinha;
   - cozinha: arte sobre a planta cinza, seguindo
     `docs/level-design-cozinha-20261112/ESPACO.md` (ilha, fogão com a chave,
     panelas, pia, câmara fria). Sem foto real: marque como suposição.
3. **Animações:** só depois de confirmar com o Felipe o que fica visível em
   1ª pessoa. Comece pelo que aparece mais (andar e correr dos cultistas,
   agarrão), no rig, com medição no padrão da morte e capturas por quadro.

Para cada etapa entregue:
- o que mudou e por quê;
- capturas antes e depois;
- testes, dizendo o que eles **não** provam;
- desempenho;
- autocrítica (o que ainda parece artificial).
