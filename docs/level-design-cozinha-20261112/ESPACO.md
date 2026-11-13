# Cozinha refeita — espaço em cinza (12/11/2026)

Branch `feat/cozinha-level-design`, a partir de `feat/refeitorio-modelado-v2`
(`c656db1`). Só **level design** na grade: sem arte, sem mudança de IA, câmera ou
história. Pedido do Felipe: "não quero que você use a cozinha atual, refaça ela".
Sem foto da cozinha real: tudo aqui é **[SUPOSIÇÃO]** de cozinha de escola
pública, a substituir se aparecer referência.

## Decisões do Felipe (12/11)

- Maior, quase quadrada.
- Mesmas ligações de antes: porta e passa-prato para o refeitório, porta dos
  fundos para a cantina.
- Tirar o armário que ficava na frente do balcão (84,34).
- Dentro: ilha/bancada central, fogão industrial com o gancho da chave,
  despensa/câmara fria para se esconder, pia grande e prateleiras de panelas.

## Por que cresceu para leste

Ao sul ficam os fundos da cantina, onde Miguel escala até o telhado
(`fluxo.gd::_acesso`, plataformas fixas em x=92, linhas 43→37), e os banheiros
dos professores. Crescer para o sul quebraria a escalada. A leste do mapa
(colunas 100–105) não havia nada: o bloco novo ocupa esse terreno e nada
existente mudou de lugar.

## Planta

`planta-cozinha-antes-depois.png` (esquerda antes, direita depois).

| Parte | Células | Função |
|---|---|---|
| Faixa da frente (a cozinha antiga) | 82–94 × 36–39 | Linha de distribuição atrás do passa-prato; bancadas na parede sul (82–85 e 90–93), porta dos fundos (87–88,40) livre |
| Bloco principal | 95–104 × 36–44 (~10×9 m) | A cozinha de verdade |
| Ilha central | 96–99 × 39 | Mesa do cultista em (97,39), faca em (98,39); volta por todos os lados |
| Fogão industrial | 101–104 × 36 | **Chave no gancho** sobre o fogão (102,36), à altura da bancada |
| Prateleiras de panelas | 96 × 41–42 | Parede oeste do bloco (futuro: panelas que fazem barulho) |
| Pia grande | 96–99 × 44 | Parede sul |
| Câmara fria | 102–104 × 42–44 | Porta em (101,42–43), **armário-esconderijo** em (104,44) |

## Por que a ilha está na linha 39 (e não no centro exato)

O passa-prato tem de mostrar o cultista **antes** de entrar (storyboard Q1–Q2;
teste `refeitorio_grade_test`, raio de (80,34) até a mesa). Com a ilha na linha 40
o raio raspava a quina (95,40). Na 39 ele entra pela abertura entre a faixa e o
bloco. Medido: o teste passa.

## O que mudou no código (mínimo, só por causa da planta)

- `cozinha.gd`:
  - a **mesa** do cultista agora é o bloco baixo da cozinha mais perto da etiqueta
    `s` (antes: "o primeiro `%` da sala", que passaria a ser uma bancada);
  - a **porta da cena** é escolhida explicitamente: a que dá para o refeitório.
- `objetivos.gd`: chave em (102,36), na altura do topo do fogão (0,935 m).
- `nivel.gd`: faca em (98,39), na ilha.
- `mobilia.gd`: a cozinha não recebe mais a fileira automática de
  eletrodomésticos Kenney. Com o retângulo novo eles iriam parar no pátio dos
  fundos. Os móveis de cobertura do **minigame atual** continuam (ver pendências).
- Testes:
  - `capitulo1_objetivos_test`: aproximação pelo lado livre; item sobre `%` só
    se estiver no topo dele;
  - `capitulo1_percurso_test`: chave abordada pelo lado livre, a 0,95 m (fora da
    margem de 0,2 m do fogão);
  - `refeitorio_grade_test`: mesa nova e exceções autorizadas (cozinha e armário).

## Testes (Godot 4.5.1 Linux)

- `scripts/testar-capitulo1.sh`: 34/34 suítes.
- `refeitorio_grade_test`: 24/24, **inclusive o cultista visível pelo passa-prato**.
- `testar-percurso.sh` (rota): 22/22, 470 s, 0 mortes. A trava de 0,5 m no portão
  já existia na base. O modo rota desliga a percepção dos cultistas: **não prova
  furtividade**.
- `--real` (observacional): o robô passa pela cozinha e pega a chave; morre
  depois, na Secretaria (132,8 s). Antes desta mudança morria na Coordenação
  (147,6 s). Robô anda em pé; não é jogador.

## Capturas

`capturas/` (clara e noite, 10 ângulos; `capturar_cozinha.gd` repete os mesmos).
`capturas-antes/` só tem os ângulos que existiam antes (aéreas, passa-prato,
porta, faixa da frente). Pranchas: `prancha-clara.jpg`, `prancha-noite.jpg`.

## Autocrítica e pendências

- **O minigame atual ainda está lá.** Os móveis de cobertura dele (geladeira,
  fogão e armário soltos) aparecem na faixa da frente (vista 03) e não fazem
  sentido na planta nova. Some quando a cozinha virar furtividade livre (decisão
  do roteiro); é o próximo passo, não é level design.
- A **faixa da frente** continua comprida (13 m). Agora ela é a linha de
  distribuição e liga as portas, mas ainda é um corredor. Dá para quebrar com um
  balcão ou um carrinho quando entrar arte.
- Câmara fria sem visual próprio (porta comum, sem frio). É arte.
- O cultista ainda é o do minigame (parado na mesa). A patrulha pela ilha, pela
  câmara fria e pelo fogão é do passo de furtividade.
- Tudo em cinza. Sem foto da cozinha real.
