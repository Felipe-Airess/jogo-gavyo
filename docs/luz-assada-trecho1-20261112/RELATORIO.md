# Luz assada — primeira prova salinha → refeitório

12/11/2026. Base: `feat/refeitorio-modelado-v2`, commit `c656db1e8fc670b21b08ac8d7b64910384c9aa06`.
Entrega na branch `feat/luz-assada-v2-trecho1-20261112`. Esta é uma prova local de iluminação, para avaliação visual; a escola inteira ainda usa luzes em tempo real.

## Resultado

Dois LightmapGI nativos iluminam as 30 malhas estáticas já existentes da salinha e do refeitório. Três lâmpadas fixas saíram da iluminação em tempo real durante a noite. Os mapas acrescentam sombras sob móveis e iluminação indireta sem desenhar uma segunda cópia do cenário. O jogo continua no Godot 4.5.1, renderizador Compatibility. A geração dos mapas usa temporariamente o editor Mobile/Vulkan.

![Mesas, antes e depois sem filtro noturno](comparacao-mesas.jpg)
![Salinha, antes e depois sem filtro noturno](comparacao-salinha.jpg)
![Saída com a noite normal do jogo](comparacao-noite.jpg)

As duas primeiras comparações removem somente o filtro de imagem para inspeção; conservam a névoa e a iluminação noturna. A terceira mantém o filtro normal. Não houve clareamento posterior das imagens. A [galeria completa](galeria.html) contém 19 vistas claras e 19 noturnas de cada versão, mais as capturas do experimento de 32 m e do personagem.

## Escopo e comportamento

- O controlador aplica UV2/lightmaps nas malhas originais. Mantém os nós, transformações e corpos físicos existentes; não muda a grade, as mesas, cadeiras, escada, portas, rotas ou a história da v2.
- A cozinha, a lanterna e as lâmpadas que piscam continuam dinâmicas. De dia, os mapas noturnos são desligados e as lâmpadas originais são restauradas.
- O cálculo de exposição da furtividade reconhece uma lâmpada assada como logicamente acesa. Energia, alcance e fórmula permanecem os mesmos; a comparação passou em dez combinações de posição/postura.
- A fuga ainda pode estourar essas lâmpadas. Quando isso acontece, o setor afetado volta às luzes originais em tempo real, preservando a lâmpada sobrevivente e apagando a quebrada. O outro setor permanece assado.
- Com as opções antigas que removem um modelo, suas lâmpadas continuam em tempo real. Um bake incompleto não é ativado.

## Medições locais

GPU real deste PC: Intel UHD Graphics 620, runtime OpenGL 3.3 Compatibility. São contadores de desenho, não FPS nem estimativa de velocidade em Mac/celular.

| Medida | Antes | Depois |
|---|---:|---:|
| Omnis acesas/visíveis na cena noturna | 55 | 52 |
| Objetos, saída da salinha, blocos padrão 16 m | 607 | 607 |
| Objetos, mesma vista, experimento 32 m | 470 | 470 |
| Primitivas, saída, padrão 16 m | 270237 | 270237 |
| Primitivas, saída, experimento 32 m | 271370 | 271370 |

O experimento assado de 32 m desenhou 22.6% menos objetos que a referência de 16 m nessa vista. Isso vem do agrupamento; aplicar o bake sozinho não diminui a geometria. **O padrão permanece 16 m**: a maioria da escola ainda não foi convertida, portanto 32 m fica apenas atrás da opção `--luz-assada-comparar-32m`.

Os valores de 32 luzes por quadro e 8 por objeto são os limites padrão configuráveis do Compatibility, confirmados no projeto. Ainda restam 52 Omnis ativas na cena. O contador `omni_esfera_frustum` é uma aproximação geométrica de esferas de alcance na câmera, incluindo luzes atrás de paredes; não mede a seleção final feita pela GPU. As [19 vistas em TSV](comparacao-metricas.tsv) conservam os números completos. Várias continuam acima do orçamento de geometria pretendido.

O giro de câmera de −12°, 0° e +12° amostrou o mesmo ponto da parede. Neste teste o salto abrupto relatado anteriormente **não foi reproduzido na versão original**. A variação relativa antes/depois ficou próxima de 2,6%; a parede assada ficou mais escura. Esses dados não comprovam que todo desaparecimento de luz foi resolvido. Os arquivos `giro-parede.json` e imagens estão na galeria.

## Validação e resultados negativos

| Verificação | Resultado |
|---|---|
| Luz assada, padrão 16 m | 16 passaram, 0 falharam |
| Luz assada, opção 32 m | 16 passaram, 0 falharam |
| Refeitório / depósito da v2 | 24/0 e 32/0 |
| Refeitório com blocos 32 m | 24/0 |
| Correções do capítulo, incluindo cantarola | 22/0 |
| Ausência de refeitório / depósito / bake | 2/0, 2/0 e 1/0 |
| Bateria geral, repetição completa | 34 suítes, 743 passaram e 1 falhou |
| Percurso de rota, percepção/bloqueio desativados pelo teste | 22/0; 460,4 s simulados, 0 mortes |
| Percurso com IA real, antes / depois | 5/14 em ambos; uma morte a caminho da Coordenação |

A falha na repetição geral foi **“livro jogado atrai o leitor para o barulho sem alertar”**. A biblioteca passou 8/0 na primeira bateria e nas quatro repetições isoladas (duas sem bake e duas com bake). Isso indica intermitência, mas não determina sua causa. A primeira bateria também encontrou uma suposição antiga no teste das lâmpadas visíveis: o teste foi corrigido para aceitar a lâmpada logicamente acesa e continua exigindo a energia e o estado de não piscar. O cálculo da furtividade tem uma comparação separada contra o comportamento original.

O percurso com IA real morreu fora deste trecho tanto antes quanto depois: 173,3 s na referência e 143,7 s depois. A igualdade da contagem de falhas não prova equivalência completa da furtividade; a vitória do capítulo com IA real continua sem validação.

A geração nativa completa foi repetida com o script entregue: 26 s para o refeitório e 9 s para o depósito, além da importação/preparação. O editor registrou um erro de árvore de nós ao sair após salvar os dois mapas. A etapa de importação também registrou avisos/erros de leitura PNG; a geração prosseguiu e os mapas foram carregados pelos testes e capturas. Os logs foram preservados. Houve um aviso de recurso de áudio no encerramento da primeira bateria; não reapareceu na segunda, nem nos testes de áudio isolados antes/depois (30/0 cada). Não apresentamos os logs de ferramentas como inteiramente livres de erros.

Os testes novos e as capturas finais devem ser conferidos em [evidências](evidencias/). Exportação PCK/Web, Android, Mac e FPS real nessas plataformas ainda não foram testados.

## Autocrítica visual e próximos limites

O chão ganhou manchas de luz e sombras de contato mais convincentes. O filtro noturno original reduz a diferença percebida. Algumas superfícies ficaram escuras demais; ainda falta ajustar a direção visual com o jogo em movimento. Miguel recebe sondas indiretas, mas perdeu parte da iluminação quente direta no rosto/camisa sob essas lâmpadas. A [comparação do personagem](comparacao-miguel.jpg) deixa essa limitação visível. A prova não fecha a qualidade da iluminação dos personagens, a iluminação de toda a escola ou o desempenho final.

![Personagem sob lâmpada fixa, sem filtro](comparacao-miguel.jpg)

## Arquivos e reprodução

`godot-3d/capitulo1/mapa/luz_assada.gd` integra os mapas. Os ajustes em `percepcao.gd` e `fuga.gd` preservam o significado lógico de uma lâmpada acesa. Os recursos estão em `godot-3d/capitulo1/assets/luz_assada/`: refeitório 1024×1024×2 camadas, depósito 512×256×2, UV2 de 0,10 m, qualidade média, dois rebotes, sem denoiser. Energia de bake: 2× no refeitório e 1,5× no depósito; as energias usadas pela lógica do jogo permanecem originais. O manifesto registra as três fontes.

Com Godot 4.5.1 instalado, na raiz do repositório:

```powershell
.\scripts\assar-luz-trecho1.ps1 -GodotExe 'C:\caminho\Godot_v4.5.1-stable_win64_console.exe'
```

O script abre o editor oculto, exporta somente as malhas estáticas para UV2, aciona o comando nativo Gerar Lightmaps e restaura `project.godot` ao final. Precisa de uma GPU/driver com suporte ao renderizador Mobile para a geração; o jogo usa Compatibility. A criação dos mapas é uma operação de desenvolvimento, nunca acontece ao jogar. O editor pode atualizar arquivos de importação do projeto: revise essas alterações antes de publicar. Regenere os mapas se mudar as malhas, posições ou luzes fixas deste trecho.

Para comparar no jogo, passe `--luz-assada-antes` depois de `--` ao executar o Godot. Para o agrupamento experimental, use `--luz-assada-comparar-32m`. Sem opções, o bake fica ativo e os blocos permanecem em 16 m.

Teste dedicado: `Godot --headless --path godot-3d --script res://tests/luz_assada_test.gd -- --qa-inspect`. Captura normal: `docs/diagnostico-cenario-20261111/capturar_trecho1.gd`, argumentos pasta e `clara`/`noite`. Captura sem filtro: `res://tools/luz_assada/capturar_luz.gd`, argumento pasta. Use diretórios de saída diferentes para antes/depois. A captura normal refaz os vínculos de lightmap após seus cortes aéreos; isso é uma correção da ferramenta de inspeção.

Referências oficiais: [LightmapGI no Godot 4.5](https://docs.godotengine.org/en/4.5/tutorials/3d/global_illumination/using_lightmap_gi.html), [limites do renderizador](https://docs.godotengine.org/en/4.5/tutorials/3d/lights_and_shadows.html), [ProjectSettings](https://docs.godotengine.org/en/4.5/classes/class_projectsettings.html).
