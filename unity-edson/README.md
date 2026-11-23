# Gavião no Unity — capítulo Edson

Adaptação para Unity 2022.3.62f3 Intel e URP 14.0.12. A cena `Escola.unity` reúne os dois andares, o depósito, a cozinha, o refeitório e o pátio da montagem original do Godot. As portas e a rampa usam os pivôs e as colisões exportados dessa montagem. O Passa Marcha continua no papel provisório de Edson.

## Abrir e jogar

Abra esta pasta como projeto no Unity Hub, com licença ativa. Use **Gavião → Abrir capítulo na escola** e pressione Play. `Assets/Edson/Cenas/Deposito.unity` serve para revisão isolada da abertura.

- **WASD e mouse** movem Miguel em primeira pessoa. **Shift** corre, **Ctrl ou C** agacha e **E** interage. **Esc** solta o mouse.
- Acenda a luz ao lado da porta, procure a chave perto do banco e abra a porta para sair. O som do trinco vem da versão Godot.
- **Gavião → Abrir revisão de rig** abre os FBXs de Miguel e do aluno que serve provisoriamente como Edson. Em Play, Miguel tem uma respiração discreta. O modelo provisório do Edson tem a caminhada do jogo reorientada para o rig ajustado, com menor flexão do tórax.

## Modelos e iluminação

Os scripts em `../tools/unity/` exportam para FBX a partir do acervo já usado no Godot. O ajuste da pose de referência preserva a curvatura natural da coluna e distribui a correção entre tórax, cervical e cabeça. As articulações dos membros continuam no rig de origem. Os pesos são normalizados com até quatro influências por vértice. [Referência de anatomia](https://openstax.org/books/anatomy-and-physiology-2e/pages/7-3-the-vertebral-column)

A iluminação inicial tem um fluorescente acionável, preenchimento frio, uma luz quente no corredor e um foco azulado na janela. As malhas estáticas foram preparadas para receber lightmaps. A cena da escola usa luzes no Unity, com a bancada e o banheiro acesos durante o apagão. O bake fica para a revisão de desempenho. A direção de luz vem das imagens anotadas em `../docs/ILUMINACAO-EDSON-UNITY.md`.

Para regenerar os FBXs e capturas com Blender 3.6, da raiz do repositório:

```bash
work/ferramentas/godot/Godot.app/Contents/MacOS/Godot --headless --path godot-3d \
  -s res://tools/exportar_miguel_blender.gd -- "$PWD/work/unity-edson/PassaMarcha-Godot-Walk.glb" \
  --modelo=passa_marcha Walk
blender -b -t 2 --python-exit-code 1 --python tools/unity/adaptar_personagens.py -- --revisar \
  --caminhada work/unity-edson/PassaMarcha-Godot-Walk.glb
blender -b -t 3 --python-exit-code 1 --python tools/unity/adaptar_deposito.py -- --revisar

mkdir -p work/unity-edson
work/ferramentas/godot/Godot.app/Contents/MacOS/Godot --headless --path godot-3d \
  --script "$PWD/tools/unity/exportar_escola.gd" -- "$PWD/work/unity-edson"
blender -b -t 3 --python-exit-code 1 --python tools/unity/adaptar_escola.py
```

Depois de importar um novo FBX da escola, rode `Gaviao.Edson.Editor.MontarEdson.PrepararEscola` com `-executeMethod` no Unity para regenerar a cena. A regeneração regrava a cena gerada e a tabela de materiais da escola.

As capturas da escola no Game View começam com `Escola-` em `work/unity-edson/`. As falas, a volta pra casa e a manhã seguinte ainda usam mensagens provisórias. As animações dos colegas e o acabamento de iluminação ficam para uma revisão futura.

Validação em Play no Mac Intel com Metal. A cápsula percorreu o caminho físico do depósito até a cozinha, o banheiro e a bolsa no segundo andar. O teste também acionou captura, checkpoint, fuga pelo portão e fim do capítulo por etapas.
