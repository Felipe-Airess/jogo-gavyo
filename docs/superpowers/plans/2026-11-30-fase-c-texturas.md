# Fase C — Round de texturas (plano de execução)

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** cada superfície da escola com a textura da foto, num estilo só (texturas do Blender), sem
texturas de 32 px do código nem cores do kit nas superfícies visíveis.

**Architecture:** o gerador `arte/texturas/escola-20261129/gerar_texturas.py` ganha as texturas
novas e passa a aceitar a lista do que gerar; os PNG vão para `godot-3d/capitulo1/assets/texturas/escola/`.
`revestimento.gd` escolhe o material por ambiente numa tabela (`MATERIAL_PISO`, `MATERIAL_TETO`,
`faixas()`), e o `_mesclar_visual` deixa de desenhar as placas do kit onde há material próprio.

**Tech Stack:** Blender 3.6 em linha de comando, Godot 4.5.1 Compatibility, GDScript.

**Spec:** `docs/round-texturas-20261130.md` (inventário + respostas do Felipe de 30/11),
`docs/mapa-definitivo-20261129.md` (Materiais).

## Global Constraints

- Um estilo só: textura do Blender, 1024 px, cor sRGB + normal OpenGL + aspereza + AO; repetição em metros.
- Pátio aberto e corredor aberto: concreto áspero. Calçadas das varandas: concreto mais liso.
- Paredes de corredor e fachadas viradas para o pátio: azulejo até 1,5 m + verde; sem barrado verde-escuro.
- Dentro das salas de aula: azulejo + parede branca. Fachadas a céu aberto: verde. **Rodapé cinza sai.**
- Piso das salas: **granilite**, menos **2 Contabilidade e 2 Enfermagem = azulejo**.
- Teto: corredores = telhado à vista; **3 Informática, 2 Informática, 3 Contabilidade, 3 Enfermagem = forro de PVC**
  (réguas brancas, foto `docs/referencias/escola-fotos/forro-pvc-sala.png`); demais salas = forro branco liso.
- Portas verde-escuras, lisas, com batente. Entrada: passarela verde, areia à direita, mato à esquerda.
- Cada passo: check-only, `tests/capitulo1_texturas_test.gd`, suíte sem falha nova, passeio claro e de noite.
- Sem commit sem pedido; Blender sozinho (sem Unity aberto).

## Review Focus

1. Superfície esquecida que continua com material antigo (kit ou 32 px) — o teste varre o revestimento inteiro.
2. Sala com piso/teto errado por nome (nomes mudaram em 29/11: "1 Enfermagem", "2 Contabilidade") — o teste usa os nomes atuais.
3. Textura com emenda visível na repetição — checagem de borda no gerador (diferença entre colunas 0 e N-1).
4. Escala errada (azulejo gigante ou miúdo) — metros por repetição na tabela, conferidos na captura.
5. Luar (emissão) aplicado sobre material novo de dentro — o teste do céu continua verde.

---

### Task C1: gerador aceita lista e faz as texturas novas

**Files:** Modify `arte/texturas/escola-20261129/gerar_texturas.py`.
Uso: `blender -b --factory-startup --python gerar_texturas.py -- <pasta> [nome ...]` (sem nomes = todas).
Novas funções (nome do arquivo = nome da função): `concreto_aspero` (1 m), `concreto_liso` (1 m, com
junta de dilatação a cada 1 m), `reboco_branco` (1 m), `granilite` (0,4 m, placas de 40 cm), `forro_pvc`
(1 m, réguas de 10 cm), `forro_branco` (1 m), `passarela_verde` (1 m), `areia` (1 m), `mato` (1 m),
`porta_verde` (1 m). Quadra pintada fica para C5 (precisa das linhas).
- [ ] Gerar; esperado: uma linha `TEXTURA <nome>` por textura e os 4 PNG de cada uma.
- [ ] Checagem de emenda: média |col0 − col(N−1)| e |lin0 − lin(N−1)| da cor < 0,03 (script `-I` em python).

### Task C2: pisos de fora (concreto áspero e liso)

**Files:** `revestimento.gd` (`ARQUIVO_FOTO`, `_pisos`), `tests/capitulo1_texturas_test.gd` (novo, registrar em `scripts/testar-capitulo1.sh`).
- [ ] Teste (RED): célula do pátio aberto (63,25) → material `foto_concreto_aspero`; calçada coberta `;`
      → `foto_concreto_liso`; nenhum piso do revestimento com material `blockout_*`, exceto quadra.
- [ ] Implementar e ver GREEN; passeio vistas 07, 08, 10, 11.

### Task C3: pisos de dentro (granilite e azulejo)
- [ ] Teste: piso de "1 Contabilidade" → `foto_granilite`; "2 Contabilidade" e "2 Enfermagem" → `foto_piso`.

### Task C4: paredes
- [ ] Teste: nenhum material `revestimento_*` (32 px) em superfície visível; nenhuma faixa "rodape".
- [ ] `faixas()`: corredor = azulejo 1,5 + verde; aula = azulejo 1,6 + reboco_branco; reboco = reboco_branco;
      fachada = verde. Passeio completo.

### Task C5: tetos
- [ ] Teste: teto das 4 salas do pátio de química → `foto_forro_pvc`; outra sala → `foto_forro_branco`;
      corredor coberto → telha à vista (`foto_telha`).

### Task C6: quadra e entrada
- [ ] Quadra pintada (verde/vermelho + linhas brancas em decalque), passarela, areia, mato.

### Task C7: portas
- [ ] Material `foto_porta_verde` nas folhas de porta do kit.

### Task C8: passeio completo claro e noite + aprovação do Felipe.
