# Pátio do ritual e fluxo integrado — 09/11/2026

Implementado após Felipe autorizar o repasse. Godot **4.5.1 Compatibility**, sem atualizar engine. Textos novos permanecem `[PROVISÓRIO]`. Esta entrega cobre os dois próximos blocos aprovados: arte do pátio e estrutura completa do fluxo. Terror por observação, nova IA e novas cutscenes continuam para os blocos seguintes.

## O que mudou

- Pátio de química: pentagrama substituído por **gavião desenhado no chão**, círculo de 16 velas e mesa de laboratório como altar. Ave viva preservada, sem presumir sacrifício. Duas luzes vermelhas de alcance contido no pátio e névoa baixa em quatro planos com shader Compatibility. Nenhum Environment global é tingido de vermelho, sem neblina volumétrica.
- Chave da cozinha é separada e abre os **fundos da cantina**. A bolsa exige as três chaves do térreo: **Secretaria, Coordenação e Sala dos professores**, pickups sobre pequenos suportes, sem novos encontros nessas salas.
- **Três fechaduras visíveis** na folha do 3º Informática. Com as três chaves, a interação existente abre a porta com clipe original e som.
- Grade física com cadeado na escada principal. A abertura diurna passa normalmente; a grade fecha à noite. Não se atravessa ou destranca pelo térreo.
- Fundos da cozinha dão num pátio de serviço. **Espaço / botão de ação** no acesso lateral inicia a escalada pelos apoios (desníveis de 1,70 m) com `U_Escalada` intacto. Em cima, o jogador anda pela passarela; ação no painel toca **`Kicking` existente**, quebra a cobertura sem emitir som e cai usando gravidade/`move_and_slide` no corredor superior. `U_Pouso` entrega o controle.
- A cantina ficava longe do núcleo superior antigo. Foi preciso **estender de verdade o corredor na grade**: braço leste sobre a cantina/refeitório, ligado à ala norte até o corredor antigo. Queda de 6,8 m para piso de 3,4 m; nenhuma troca instantânea entre prédios. Salas antigas e trajetória da abertura preservadas. Lâmpadas discretas orientam o corredor novo.
- Código do cadeado rabiscado na lousa do **3º Enfermagem**, sala vizinha da bolsa. O jogador lê a senha e abre o cadeado pelo lado superior com teclado numérico PC/toque, liberando o atalho da escada.
- Objetivos, marcador e pensamentos após ~1 minuto sem progresso acompanham a nova sequência. A navegação também considera paredes/carteiras no andar superior; não aponta uma linha reta através delas.
- Checkpoint versão **6** conserva inventário, fundos, painel quebrado, leitura da senha e grade. Saves v4/v5 com bolsa já obtida conservam o progresso e liberam a saída/atalho; não fabricam três chaves. Save antigo sem bolsa que estivesse em cima retorna à salinha para entrar no fluxo novo. F9 libera temporariamente a grade para revisão e restaura o checkpoint ao sair.

Código principal: `capitulo1/fluxo.gd`, `objetivos.gd`, `caminho.gd` e `mapa/patio_ritual.gd`. A geometria estrutural permanece nas grades `terreo.txt`/`superior.txt`. Nenhum código ou teste novo escreve pose de osso; o controlador escolhe clipe e time scale como antes.

## Como Felipe testa

1. Baixar o APK novo da Release `apk-teste` quando o workflow terminar, ou abrir `JOGAR-PROTOTIPO.command` no Mac. Começar **do início** para conferir todo o fluxo novo.
2. Jogar a abertura e a cozinha; receber a chave da cozinha. Conferir que a bolsa continua fechada só com essa chave.
3. Buscar as três chaves no térreo. Ordem livre. Conferir os três cadeados na porta da bolsa quando chegar lá.
4. Na cozinha, abrir a porta dos fundos com a chave; sair para o pátio de serviço, ir até os apoios na lateral e apertar **Espaço / ação** para subir.
5. Andar até a parte frágil do telhado e apertar ação. Miguel chuta, a cobertura abre sem som e ele cai no corredor superior. Seguir o braço do corredor até o 3º Informática.
6. Abrir a sala com as três chaves e pegar a bolsa/celular. Entrar na sala vizinha, ler a lousa e voltar à grade no topo da escada. Digitar os quatro números; **Enter/OK** confirma, **Backspace/←** apaga, **Esc/Fechar** cancela. Testar também senha errada.
7. Descer pelo atalho, gravar o ritual da posição atual e fugir até o portão. Conferir o gavião, altar e vermelho localizado no pátio. Morrer/recarregar um checkpoint e conferir portas, chaves e painel restaurados.

A senha de teste é **2714**, visível na lousa; não é segredo fora do jogo. É provisória, assim como os rascunhos de texto.

## Imagens e limites

Capturas reais OpenGL Compatibility: [ritual](capturas/ritual-20261109/detalhe.png), [acesso da cantina](capturas/fluxo-20261109/cantina-acesso.png), [corredor](capturas/fluxo-20261109/corredor-superior.png), [grade](capturas/fluxo-20261109/grade-escada.png), [três fechaduras](capturas/fluxo-20261109/fechaduras.png), [lousa](capturas/fluxo-20261109/senha-lousa.png). Conferidas visualmente: gavião claro, vermelho concentrado no chão, corredor iluminado por trechos, barras da grade e três fechaduras distinguíveis. A vista externa elevada é escura na iluminação noturna; o teste de legibilidade do caminho deve ser feito também na câmera do jogador.

A escalada usa deslocamento de corpo por apoios com clipes intactos, como o parkour existente. Não há animação nova de pisar/chutar para baixo: foi usado o chute frontal `Kicking` na borda solta da cobertura, sem alterar a pose para produzir contato. Precisa da avaliação visual de Felipe.

O percurso automático isola a IA comum (como antes já isolava percepção e colisão desses inimigos) e mede **geometria e progressão**. Não atesta justiça da IA, medo, desempenho no aparelho ou duração de exploração humana. Os testes separados de caça continuam usando o jogo real. APK/celular físico aguardam Felipe; não declarar essa avaliação feita.

## Compatibilidade

APIs exercitadas no executável 4.5.1, com referência oficial 4.5: [AStarGrid2D](https://docs.godotengine.org/en/4.5/classes/class_astargrid2d.html), [PhysicsBody3D/test_move](https://docs.godotengine.org/en/4.5/classes/class_physicsbody3d.html), [shader spatial](https://docs.godotengine.org/en/4.5/tutorials/shaders/shader_reference/spatial_shader.html). Cenas usam StaticBody3D, BoxShape3D, AnimationTree existente e shader sem recursos exclusivos de Forward+.
