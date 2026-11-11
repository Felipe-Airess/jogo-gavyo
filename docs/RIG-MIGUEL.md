# Rig de animação do Miguel (Blender ↔ jogo)

Pedido do Felipe (11/11): trocar o rig do Miguel por um que dê para animar
direito. Skills usadas: `blender-character-workflow` (contrato do rig, poses de
aceitação de dobra, alcance e torção, exportar e reimportar e comparar) e
`game-dev-combat-animation` (medir antes de olhar).

## O problema do rig anterior

- No Blender, o FBX do Miguel e os da Uthana trazem ossos-toco: a ponta de um osso não encosta no seguinte. O IK do Blender mira a ponta do toco, então foi preciso escrever IK à mão em cada script (como em `punhalada.py`).
- O jogo não usa o esqueleto do FBX: o Godot renomeia os ossos para o perfil humanoide e retarget os clipes. Editar o FBX no Blender não garantia o mesmo resultado no jogo.

## O fluxo novo

1. **Do jogo para o Blender.** `godot-3d/tools/exportar_miguel_blender.gd` exporta um glb com o Miguel exatamente como no jogo e os clipes pedidos já retargetados para o corpo dele:
   - malha e pesos;
   - esqueleto com os nomes do jogo;
   - mesmo repouso.

   ```
   godot --headless --path godot-3d -s tools/exportar_miguel_blender.gd -- saida.glb U_MortePunhal Idle
   ```
2. **Montar o rig.** O comando gera `tools/blender/miguel_rig.blend`:
   ```
   blender -b --python tools/blender/rig_miguel.py -- montar saida.glb tools/blender/miguel_rig.blend
   ```
   - **Ossos de deformação:** são os 65 do jogo, intocados. No glb do jogo as pontas encostam no filho (distância 0,0000 m), então o IK nativo funciona.
   - **Controles** (não deformam, não são exportados):
     - `CTRL_mao.L/R` e `CTRL_pe.L/R`: posição do IK e rotação da mão ou do pé;
     - `POLO_cotovelo.L/R` e `POLO_joelho.L/R`: direção do cotovelo e do joelho.
   - **Troca FK/IK:** a propriedade `ik` em cada `CTRL_` vai de 0 a 1 e pode ter quadros-chave.
     - `ik=0` é o clipe original, intacto.
     - `ik=1` é o membro guiado pelo controle.
     - Liga-se o IK só no trecho a editar, com transição suave.
   - **Controles casados:** em cada clipe, os controles seguem o FK quadro a quadro. Ligar o IK não dá salto: no máximo 1,9 mm e 2,7° de torção, medidos no U_MortePunhal, e zero no Idle.
   - **Polos calibrados:** dobrando o membro a partir do repouso, o joelho ou o cotovelo vai na direção do polo, com alinhamento de 0,93 a 0,99.
   - Tronco, pescoço, cabeça e dedos ficam em FK.
3. **Do Blender para o jogo.** O primeiro comando grava a pose final nos ossos de deformação e exporta só eles. O segundo traz o clipe para a biblioteca no formato dos outros: rotações, quadril e o caminho `MiguelRig/Skeleton3D:<osso>`.
   ```
   blender -b --python tools/blender/rig_miguel.py -- exportar tools/blender/miguel_rig.blend volta.glb U_MortePunhal
   ```
   ```
   godot --headless --path godot-3d -s tools/importar_clipe_blender.gd -- volta.glb NOME --comparar U_MortePunhal [--salvar]
   ```

## Provas (11/11)

- **Ida e volta sem edição:** a diferença para o original foi de 0,0000 m em 400 amostras (10 ossos × 40 instantes) no Miguel do jogo.
  - Controle negativo: comparar U_MortePunhal com Idle dá 0,358 m, então a medida funciona.
- **Poses de aceitação** (`rig_miguel.py poses`), de frente e de perfil, em `docs/capturas/rig-miguel-poses-20261111.png`:
  - neutra;
  - alcance a 85% do braço;
  - cotovelo extremo (159°, além do limite de 152° do padrão, só como teste da malha);
  - agachamento de 30 cm com os pés plantados;
  - torção de 36° do tronco.
  - O IK chega ao alvo com erro zero, joelhos e cotovelos vão para o lado certo e a malha não quebra.
- **Defeitos achados e corrigidos no caminho:**
  - polo calibrado no repouso (membro quase reto) mandava o joelho direito 21 cm para dentro;
  - calibrar num quadro torcido do clipe também falhava;
  - medida de rotação sem tratar o sinal do quatérnio (340° que eram 20°).

## Limites conhecidos

- **Torção do antebraço:** não há osso de torção (o rig do jogo não tem). Torções fortes do antebraço dependem dos pesos atuais.
- **Fundo do tronco:** a raiz do personagem continua no `Hips`. Não há osso de raiz separado; o jogo descarta o deslocamento horizontal do quadril.
- **Pés:** sem controles de pé com rolagem de calcanhar ou ponta. Por enquanto o pé é girado pelo `CTRL_pe`.

## Cena a dois (11/11)

`tools/blender/cena_punhalada.py`. Os comandos ficam em blocos separados e rodam nesta ordem:

1. **Montar a cena** com os dois rigs (`montar`):
   ```
   blender -b --python tools/blender/cena_punhalada.py -- montar tools/blender/miguel_rig.blend tools/blender/cultista_rig.blend cena.blend
   ```
2. **Aplicar as edições** (`corrigir`): mãos na ferida, recuo em passos, pés plantados.
   ```
   blender -b --python tools/blender/cena_punhalada.py -- corrigir cena.blend tools/blender/cena_punhalada.blend
   ```
3. **Medir** nas malhas deformadas e gerar fotos de lado e 3/4 (`medir`):
   ```
   blender -b --python tools/blender/cena_punhalada.py -- medir tools/blender/cena_punhalada.blend pasta
   ```
4. **Exportar os dois clipes** (`exportar` e `exportar_cultista`), depois `importar_clipe_blender.gd ... --salvar`:
   ```
   blender -b --python tools/blender/cena_punhalada.py -- exportar tools/blender/cena_punhalada.blend miguel.glb
   ```
   ```
   blender -b --python tools/blender/cena_punhalada.py -- exportar_cultista tools/blender/cena_punhalada.blend cultista.glb
   ```

**Cuidados aprendidos:**
- Objetos do glTF vêm em modo quatérnio. Mude para `XYZ` antes de girar.
- O corpo deformado vem deslocado para cima, e cada modelo de um jeito. Calibre pela altura do quadril medida no jogo (`QUADRIL_JOGO`; refaça se o modelo mudar).
- A frente de um corpo se mede pelos pés, do tornozelo aos dedos. A medida pelo nariz dava uma diagonal.
