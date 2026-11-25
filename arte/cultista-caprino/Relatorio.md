# GAVYO · O Sacristão
Cultista caprino original. A altura em repouso até o chifre é 2,193 m. A origem do modelo fica ao nível dos cascos. O focinho aponta para +Z no Godot.

## Arquivos e reprodução

Abra demo/project.godot no Godot 4.5.1 e execute com F6 na cena Vigilia ou F5 no projeto. As teclas de 1 a 6 selecionam IDLE, WALK, RUN, INVESTIGATE, SCREAM e LUNGE, nessa ordem. V alterna as quatro câmeras. As ações de disparo único podem ser repetidas pela mesma tecla.

Para integrar ao jogo, copie demo/Sacristao.glb e o respectivo .glb.import juntos para o diretório de personagens e deixe o Godot reimportar. O GLB contém os oito PNGs. A cena de demonstração fica em projeto próprio.

## Malha, superfície e rig

- Uma malha skinned com oito superfícies por material. A contagem pelo índice do GLB é 10.048 triângulos no nível de maior detalhe. Os 48 acima da referência de 10 mil preservam a seção curva dos chifres e as mechas laterais da cabeça.
- UVs locais por ilha com reutilização dos mapas. Oito texturas de cor de 256 × 256 px representam derme, pelagem, queratina, linho, esclera, material escuro dos olhos e nariz, gengiva e marfim. Fibras e manchas são pintadas proceduralmente. As mechas maiores têm volume geométrico.
- O arquivo editável foi produzido em Blender 3.6.23. Contém 42 ossos de deformação e dois alvos IK para as pernas. O esqueleto exportado tem 42 ossos, com a solução de IK amostrada nos clipes. Os braços usam FK na clavícula, braço, antebraço e mão. Cada dedo tem duas articulações editáveis.
- No Blender, selecione a armature Sacristao e abra o Action Editor para trocar a ação ativa. As pistas NLA preservam as seis ações. As diferentes regiões anatômicas compartilham ossos e incluem ilhas de malha sobrepostas.

## Locomoção

| Clipe | Segundos | Reprodução | Movimento |
|---|---:|---|---|
| IDLE | 6 | Loop | Respiração, rotação irregular de cabeça e ombros |
| WALK | 2 | Loop | Apoio de 62,5% do ciclo por casco |
| RUN | 1 | Loop | Passada longa, peito inclinado e contrapeso dos braços |
| INVESTIGATE | 4 | Única | Escuta, interrupção e busca lateral |
| SCREAM | 3 | Única | Compressão, extensão cervical e mandíbula aberta |
| LUNGE | 1,5 | Única | Agachamento, avanço de tronco e alcance assimétrico |

O ator permanece no lugar. A translação da bacia transfere peso dentro da pose. Para sincronizar o apoio em piso plano com a translação do controlador, as velocidades nominais a 1× são 0,232 m/s para WALK e 0,90 m/s para RUN. São a excursão horizontal do casco dividida pela duração do apoio. A velocidade final depende da escala e do playback do ator. LUNGE retorna à posição inicial.

## Verificações

Importação e execução local no Godot 4.5.1.stable.official.f62fdbde1, modo Compatibility, Intel Iris OpenGL. Skeleton3D e AnimationPlayer reconhecidos. Os seis clipes têm as durações da tabela. O Movie Maker do Godot reproduziu a sequência em 420 quadros a 24 fps, com 720 × 720 px. As quatro imagens PNG vieram da mesma cena e do mesmo modelo importado.

Um teste headless amostrou as poses importadas a 48 Hz. Mediu um ponto de referência na sola de cada casco e comparou a posição global de cada osso nos dois extremos dos loops. A menor altura medida entre os seis clipes ficou acima de 2 mm. A diferença de posição entre início e fim dos três loops ficou abaixo de 0,001 mm. O teste cobre os pontos amostrados. Clipping de todas as superfícies em todos os quadros e deslizamento com o controlador definitivo do jogo não foram medidos.

Web e mobile usam materiais opacos, skinning convencional e o renderizador Compatibility. O teste gráfico foi feito no Mac. Não houve exportação para navegador nem execução em aparelho móvel.
