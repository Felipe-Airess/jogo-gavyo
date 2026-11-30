# Roadmap do mapa do capítulo 1 (30/11/2026)

> **For agentic workers:** este é um roadmap de várias frentes. Cada fase vira um plano próprio
> (`docs/superpowers/plans/2026-MM-DD-<fase>.md`) antes de executar, usando
> superpowers:writing-plans; execução com superpowers:executing-plans ou subagent-driven-development.

**Goal:** a escola do capítulo 1 fiel às fotos e à planta aprovada, jogável do começo ao fim, com
clima de noite convincente.

**Architecture:** grade (`terreo.txt`/`superior.txt`) → `escola_grade.gd` monta estrutura e luz →
`revestimento.gd` põe pisos/paredes/forros por ambiente → módulos visuais (refeitório, cozinha,
depósito) e mobília → luz assada por cima. Cada fase mexe numa camada só.

**Tech Stack:** Godot 4.5.1 (Compatibility), GDScript, Blender 3.6 (texturas e peças), Python
(planta e conferência).

**Spec:** `docs/mapa-definitivo-20261129.md` (decisões aprovadas), `docs/moveis-por-sala-20261129.md`,
`docs/round-texturas-20261130.md`, `docs/round-ceu-lua-20261130.md`.

## Global Constraints

- Só fazer o que o Felipe pediu; falas e textos são dele (provisórios marcados `[PROVISÓRIO]`).
- Nada visual é "pronto" sem captura real do jogo; testes não medem medo — dizer o que não provam.
- Entregas pequenas, verificáveis e reversíveis; uma fase por vez, com aprovação do Felipe entre fases.
- Blender e Unity um de cada vez; downloads e instaladores, quem roda é o Felipe.
- Sem commit/push sem pedido. Nunca senha no chat.
- GDScript: tipos explícitos (nada de `:=` em Variant); check-only antes de rodada longa.
- `rm` só com caminho literal.

## Verificação comum a toda fase (o "portão")

1. Check-only dos scripts mexidos.
2. Suíte: `GODOT=$G bash scripts/testar-capitulo1.sh`, comparada com a anterior falha por falha
   (`diff` dos `FAIL`). Nenhuma falha nova sem explicação.
3. Passeio fixo (`docs/mapa-para-riscar/passeio.gd`, 26 vistas + 27–29 de céu), antes e depois,
   de dia claro e de noite; vistas ao lado das fotos de referência.
4. Resumo honesto ao Felipe: o que mudou, o que não foi verificado.

---

## Onde estamos

| Fase | Estado |
|---|---|
| Etapa 1 — grade igual à planta aprovada | **feita** (conferida célula por célula) |
| Etapa 3 — piso/parede até a face da parede, áreas certas | **feita** (estrutura) |
| Round céu e lua | **feito** (30/11): suíte sem falha nova (24/36), teste próprio 12/12, custo dentro do ruído; falta você aprovar as fotos |
| Etapa 2 — gameplay | pendente, 3 perguntas abertas |
| Round de texturas (antiga etapa 4) | **feito** (30/11): C1–C8, suíte sem falha nova (26/38), texturas 32/32; falta você aprovar o passeio final. Fora: refeitório (módulo próprio), topo das paredes, coluna C |
| Etapa 5 — telhados e altura | pendente |
| Etapa 6 — peças no Blender | pendente |
| Mobília sala por sala | depois do mapa (combinado) |
| Luz assada | última (refazer depois que o mapa parar de mudar) |

Suíte na etapa 3: 24/36 suítes OK; as 12 que falham são todas da etapa 2.

---

## Fase A — Fechar o round de céu e lua

**Depende de:** nada. **Arquivos:** `capitulo1/ceu_noite.gdshader`, `mapa/escola_grade.gd`
(`_ceu`, `ceu_dia`, `_luar`, `LUAR_BRILHO`), `mapa/revestimento.gd` (paredes de fora), `abertura.gd`,
`mapa/luz_assada.gd`, `game.gd` (`luar_local`).

- [ ] Suíte sem falha nova em relação à etapa 3.
- [ ] Teste novo em `tests/capitulo1_test.gd`: à noite `env.background_mode==BG_SKY`, o material do
      céu é `ceu_noite.gdshader` com `dia==0`; na abertura `dia==1` e volta a 0 no corte.
- [ ] Teste novo: nenhuma face de parede de ambiente com porta (sala) está na `CAMADA_EXTERNA`.
- [ ] Felipe aprova as fotos `docs/mapa-para-riscar/ceu-lua-20261130/depois/`.
- [ ] Medir FPS antes/depois no pátio (monitor de desempenho) e anotar no doc do round.

## Fase B — Etapa 2: gameplay no mapa novo (fecha as 12 suítes)

**Depende de:** respostas do Felipe: (1) cobertura da rampa; (2) chave dos professores no banheiro
masculino (A) ou na sala dos professores (B); (3) o enigma da senha/lousa sai?

Tarefas (uma por item, cada uma com o teste que hoje falha virando verde):
- [ ] Rota só pela escada; tirar tranca e a rota telhado/corredor longo (`nivel.gd`, `fluxo.gd`).
- [ ] Posto 6 em (64.5, 42.5).
- [ ] Esconderijos: armário (42,43) → (38,44); pilha de armários de metal ao lado da 1 Contabilidade (69,41).
- [ ] Cobertura: pilares da varanda, bicicletário, mesas brancas empilhadas.
- [ ] Chaves e nota: `chave_secretaria` na Secretaria nova (~87,58); `nota_4` na Sala dos professores;
      chave dos professores conforme resposta 2.
- [ ] Cozinha: fogão e gancho/chave de (102,36) para dentro; câmara fria fora.
- [ ] Rua do lado de fora do portão 1 (saída do capítulo).
- [ ] `PONTOS.frente_3_informatica` para a porta nova (18–19).
- [ ] Teste da escada correndo: régua ajustada à escada em U, sem afrouxar o que mede.

**Pronto quando:** 36/36 suítes OK (ou cada falha restante explicada e aceita pelo Felipe).

## Fase C — Round de texturas

**Depende de:** respostas 2–5 em `docs/round-texturas-20261130.md` (teto, piso das salas, fachadas
abertas, rodapé). **Ferramenta:** Blender (`arte/texturas/escola-20261129/gerar_texturas.py`).

- [ ] 8 texturas novas pelas fotos: concreto áspero, concreto liso, reboco branco, quadra pintada,
      passarela verde, areia, mato, porta verde-escura — cada uma com prévia no Blender antes.
- [ ] Um estilo só: sai a textura de 32 px do código e as cores do kit das superfícies visíveis.
- [ ] Ordem: pisos de fora → paredes (azulejo 1,5 m + verde; branco nas salas; sem barrado
      verde-escuro) → tetos → quadra e entrada → portas.
- [ ] Teste: todo material de superfície visível do revestimento vem de `TEXTURAS` (nenhum `ImageTexture` de 32 px).
- [ ] Depois: decidir com o Felipe o filtro de 200 px (`LOW_HEIGHT`, F3) — "o pixelado também está ruim".

## Fase D — Etapa 5: telhados e altura

**Depende de:** C (os materiais do telhado). **Medido em 30/11:** Miguel 1,65 m (cápsula), cabeça a 1,49 m;
câmera 1,66 m acima do pé e 2,05 m atrás, FOV 64°; andar 3,4 m; verga da porta 2,3 m.
3,4 m já é um pé-direito real de escola; a sensação de teto baixo pode vir da câmera (FOV 64 e
tela de 200 px) e não só da altura. Opções para o Felipe: (a) subir o andar para 3,8–4,0 m;
(b) manter 3,4 m e abrir a câmera (FOV 70–75); (c) as duas. Decidir com capturas lado a lado.

- [ ] Pé-direito novo (hoje 3,4 m por andar) — mexe em `LEVEL`, escada, luz assada e testes de movimento.
- [ ] Pátio de química: duas águas com tesouras de madeira.
- [ ] Varandas: telha colonial inclinada, beiral, pilares; calçada um degrau acima.
- [ ] Escada: telha vã e cobogó de buraquinhos.
- [ ] Quadra: treliça metálica, rede, piso pintado.
- [ ] Perguntar: a coluna `C` no meio do corredor aberto existe?
- [ ] Tirar as colunas fixas do refeitório (`COLUNAS_LESTE=92` em `refeitorio_layout.gd`).

## Fase E — Etapa 6: peças no Blender

**Depende de:** D. Letreiro JOAQUIM ANTÔNIO ALBANO, fachada com faixa laranja, portão 1 de grade
verde, portão dos carros, extintores (2), pilhas de armários de metal, mesas brancas empilhadas.
Uma peça por entrega, com captura no jogo.

## Fase F — Mobília sala por sala

**Depende de:** E. Fonte: `docs/moveis-por-sala-20261129.md` e `redesenhos/12-salas-de-aula.py`
(o `confere()` já falha se móvel atravessar parede). Começa na foto 09 das salas.
- [ ] Salas de aula 01–08 (quadro 3,6 m, mesa do professor, carteiras, uma porta).
- [ ] Demais salas, na ordem das fotos, com o Felipe dizendo os móveis de cada uma.

## Fase G — Luz assada

**Depende de:** F (é a última porque qualquer mudança de mapa a invalida).
- [ ] `tools/luz_assada/assar.gd` nas zonas novas (as do corredor longo saem).
- [ ] `luz_assada_test.gd` verde; passeio de noite comparado.

---

## Review Focus

1. Mudança de mapa que deixa uma porta bloqueada por móvel ou esconderijo (já aconteceu na 2 Contabilidade) — rodar o teste de vãos em toda fase.
2. Luz vazando para dentro (luar em parede interna, céu aparecendo por fresta) — conferir vistas 22–26 de noite.
3. Material antigo sobrevivendo numa área esquecida (faixas de 40 cm, kit no pátio) — passeio inteiro, não só a área mexida.
4. Altura nova (fase D) quebrando escada, câmera ou colisão do teto — testes de movimento e animação.
5. Luz assada aplicada sobre mapa desatualizado — ela se desliga sozinha com aviso; tratar o aviso como falha antes da fase G.

## Ordem recomendada

A → B → C → D → E → F → G. A e B não dependem uma da outra; C pode começar logo que você
responder as perguntas de textura, em paralelo com B.
