# GAVIÃO — CONTEXTO COMPLETO E NOVA DIREÇÃO DO PROJETO

Texto do Felipe (11/11/2026). Ele prevalece sobre decisões antigas quando houver conflito.
Complementa `docs/CONTEXTO-PROJETO-20261111.md`, que traz o estado técnico do projeto.

## 1. O que é este documento

Estou transferindo o desenvolvimento do meu jogo Gavião (GAVYO) para um fluxo de trabalho com Claude. Você deve utilizar este documento para entender:

- o que é o jogo;
- o que já foi desenvolvido;
- quais problemas precisam ser corrigidos;
- qual será a nova direção artística e de gameplay;
- como devemos reorganizar o desenvolvimento;
- quais erros anteriores não podemos repetir;
- o que você deve fazer primeiro.

**IMPORTANTE:** não quero que você simplesmente execute várias alterações, declare tudo concluído e diga que os testes passaram. O objetivo agora é transformar o Gavião em um jogo que seja visualmente interessante, divertido de explorar e realmente capaz de provocar medo.

Atualmente, considero que o jogo não é suficientemente assustador nem divertido. O maior problema que identifiquei é o cenário: a escola parece um conjunto de blocos e corredores genéricos, com pouco cuidado arquitetônico, visual e espacial. A prioridade do projeto mudou.

## 2. Informações técnicas

- **Repositório:** `Felipe-Airess/jogo-gavyo`.
- **Branch usada anteriormente:** `feat/prototipo-terror-terceira-pessoa`.
- **Engine:** Godot 4.5.1, renderização Compatibility.
- **Plataformas pretendidas:** computadores modestos, navegadores web e Android (incluindo controles por toque).

O projeto precisa continuar relativamente leve, mas não quero sacrificar toda a qualidade visual apenas para economizar recursos.

**Arquivos a consultar especialmente:**
- `godot-3d/capitulo1/game.gd`
- `godot-3d/capitulo1/camera.gd`
- `godot-3d/capitulo1/nivel.gd`
- `godot-3d/capitulo1/mapa/escola_grade.gd`
- `godot-3d/capitulo1/mapa/grade.gd`
- `godot-3d/capitulo1/mapa/kit.gd`
- `godot-3d/capitulo1/mapa/mobilia.gd`
- `godot-3d/capitulo1/mapa/revestimento.gd`
- `godot-3d/capitulo1/mapa/terreo.txt`
- `godot-3d/capitulo1/mapa/superior.txt`
- `godot-3d/capitulo1/cozinha.gd`
- `godot-3d/capitulo1/caca.gd`
- `godot-3d/capitulo1/percepcao.gd`
- `godot-3d/capitulo1/observacao.gd`
- `godot-3d/capitulo1/fuga.gd`
- `docs/DIRECAO-TERROR.md`
- `docs/DESEMPENHO.md`
- `docs/capturas/`

Os caminhos representam a organização verificada anteriormente. Confirme o estado atual da branch antes de trabalhar.

Não presuma que todas as informações dos documentos antigos ainda representam a direção atual. O projeto passou por mudanças grandes, incluindo a transição de um jogo de combate para um terror 3D. A direção definida neste documento substitui decisões antigas quando houver conflito.

## 3. Visão do jogo

O Gavião é um jogo de terror psicológico e furtividade, ambientado em uma escola brasileira inspirada em um lugar real: a E.E.E.P. Joaquim Antônio Albano, em Fortaleza. Os personagens são inspirados em pessoas do nosso grupo de amigos. O protagonista do capítulo 1 é Miguel.

O jogador precisa explorar a escola durante a noite, descobrir o que está acontecendo, evitar cultistas e escapar.

**Identidade desejada:**
- terror psicológico;
- paranoia e sensação de vigilância;
- exploração ambiental;
- furtividade;
- momentos cinematográficos;
- estética retrô, inspirada nos jogos 3D antigos;
- uma escola brasileira reconhecível e cheia de personalidade.

Entre as referências conceituais estão *Silent Hill*, *Amnesia*, *SOMA* e *Visage*. Não quero copiar esses jogos, mas estudar como utilizam espaço, áudio, antecipação, iluminação e vulnerabilidade para construir tensão.

**O principal diferencial:** o jogo não acontece em um castelo, laboratório futurista ou hospital abandonado genérico. Acontece em uma escola que os personagens conhecem. O terror deve surgir da transformação de um lugar cotidiano e familiar em um ambiente profundamente estranho. A escola precisa funcionar quase como um personagem.

## 4. História atual do capítulo 1

Não quero reescrever completamente a história neste momento. A estrutura existente deve ser preservada como ponto de partida. O fluxo planejado é aproximadamente:

1. **Abertura diurna:** apresentação do ambiente escolar e dos personagens, incluindo Miguel e Felipe.
2. **Despertar:** Miguel acorda de noite, sozinho, em um espaço ligado aos materiais esportivos. Está sem seus pertences e precisa descobrir como sair.
3. **Exploração inicial:** procura um caminho pela escola. Começam acontecimentos estranhos, ruídos e sinais de que algo está errado.
4. **Cozinha:** primeiro encontro importante com um cultista. Miguel precisa atravessar a área sem ser descoberto.
5. **Busca e progressão:** exploração de setores como secretaria, coordenação e áreas próximas à quadra para obter os recursos ou chaves necessários.
6. **Acesso ao andar superior:** passagem pela região da cantina e acesso pelo telhado, seguindo para o corredor superior.
7. **Recuperação dos pertences:** Miguel chega ao 3º Informática, recupera bolsa e celular e encontra novas informações.
8. **Enigma:** utiliza a iluminação do celular para identificar uma senha na lousa e acessar uma passagem bloqueada.
9. **Ritual:** presencia um ritual envolvendo cultistas e o gavião e precisa gravar uma evidência com o celular.
10. **Perseguição final:** após a gravação, o grande perseguidor aparece. A fuga acontece obrigatoriamente, mas suas condições podem variar conforme as ações anteriores do jogador.
11. **Escape:** Miguel chega ao portão e consegue sair da escola.
12. **Encerramento:** o vídeo chega aos outros personagens, incluindo Felipe e Bola, encerrando o capítulo com o contraste entre terror e humor característico do grupo.

Existem também elementos secundários, como empanados colecionáveis, segredos, áreas opcionais e referências internas. Esses elementos não são prioridade agora.

**Observação:** investigue a implementação real antes de alterar os objetivos. A descrição acima representa a direção narrativa, não uma garantia de que todos os eventos atuais funcionem exatamente assim.

## 5. O maior problema: level design e arte do cenário

Este é o foco principal da nova etapa. Atualmente, sinto que a escola é simplesmente um conjunto de blocos, salas retangulares e corredores sem personalidade. Não tenho vontade de explorar os ambientes. O mapa parece um protótipo que recebeu alguns móveis e texturas, não uma escola convincente ou um cenário cuidadosamente projetado para um jogo de terror.

### 5.1. Problemas identificados no código

O cenário utiliza um sistema baseado em grades de texto:
- os arquivos `terreo.txt` e `superior.txt` descrevem a planta da escola em células de um metro;
- o arquivo `escola_grade.gd` monta a estrutura a partir dessas grades;
- o arquivo `kit.gd` cria grande parte das peças usando geometria simples, principalmente caixas: paredes, pilares, pisos, telhados e outros volumes;
- o arquivo `mobilia.gd` distribui móveis automaticamente, seguindo padrões por categoria de ambiente;
- o arquivo `revestimento.gd` aplica acabamentos e materiais por tipo de sala.

Essa abordagem é útil para prototipagem, colisões, testes de navegação, construção rápida e otimização. Entretanto, não deve continuar sendo a principal solução visual do jogo final. O código consegue gerar uma escola funcional, mas não necessariamente uma escola arquitetonicamente interessante.

### 5.2. Problemas observados nas capturas

Consulte as imagens existentes em `docs/capturas/`, particularmente as de arte, corredores, refeitório e ritual. Foram identificados:
- corredores longos, uniformes e repetitivos;
- paredes excessivamente planas;
- tetos sem estrutura visual interessante;
- portas com pouca variação;
- janelas e aberturas pouco trabalhadas;
- salas que parecem iguais;
- móveis distribuídos de maneira matemática e artificial;
- refeitório e pátios com espaços grandes e vazios;
- poucos pontos de referência;
- falta de profundidade e composição visual;
- pouca identidade de escola brasileira;
- cenários que ficam desinteressantes mesmo com iluminação.

O corredor superior é especialmente problemático: visualmente parece um túnel comprido, com pouquíssima informação ou oportunidades interessantes de interação. O pátio do ritual também precisa de mais composição espacial para que a descoberta tenha impacto.

### 5.3. Uma distinção importante

Melhorar os gráficos e melhorar o level design não são exatamente a mesma coisa.

A arte de ambiente precisa melhorar:
- geometria;
- silhuetas;
- materiais;
- objetos;
- iluminação;
- identidade arquitetônica.

O level design precisa melhorar:
- distribuição dos espaços;
- navegação;
- exploração;
- visibilidade;
- pontos de referência;
- oportunidades de furtividade;
- caminhos alternativos;
- ritmo entre ambientes;
- relação entre cenário e acontecimentos.

Não quero que você resolva tudo apenas adicionando móveis e texturas. Se o percurso continuar monótono, teremos uma escola mais detalhada, porém ainda sem graça.

## 6. Nova direção do cenário

### 6.1. Identidade arquitetônica

Quero que a escola pareça uma escola pública brasileira de verdade. Elementos importantes:
- paredes com revestimentos característicos;
- colunas e vigas estruturais;
- janelas com grades, molduras e peitoris;
- portas escolares com batentes e detalhes;
- coberturas e telhados coerentes;
- ventiladores e luminárias;
- murais e avisos;
- bebedouros e bancos;
- carteiras escolares e quadros brancos;
- equipamentos específicos de cada laboratório;
- objetos que indiquem uso cotidiano;
- sinais de desgaste e manutenção.

Mas não quero que todos esses elementos sejam colocados indiscriminadamente. Cada ambiente deve ter uma composição deliberada.

**Referência real:** sempre que possível, usaremos fotografias e referências da escola verdadeira. Não quero que a IA invente completamente como o prédio é. Entretanto, fidelidade absoluta à planta real não é obrigatória quando prejudicar a jogabilidade. Podemos ajustar proporções e passagens, desde que a identidade da escola seja preservada.

### 6.2. Estilo visual

Quero continuar com uma estética de terror 3D retrô, de baixa complexidade poligonal. Mas existe uma diferença enorme entre low-poly artístico e intencional e objetos simplesmente feitos de cubos. Não quero um cenário que lembre Minecraft, Roblox ou um protótipo cinza.

Quero:
- modelos simples, mas bem desenhados;
- silhuetas convincentes;
- geometria arquitetônica trabalhada;
- texturas de baixa resolução com identidade;
- materiais coerentes;
- boa composição;
- uso intencional de cores;
- atmosfera retrô sem aparência de jogo inacabado.

A estética de PS1 não deve servir como justificativa para má modelagem.

## 7. Nova estratégia técnica para a escola

Minha preferência é preservar a lógica funcional da grade, mas melhorar radicalmente a apresentação visual do cenário. O sistema existente ainda pode ser aproveitado para coordenadas, definição de salas, portas, colisões, navegação dos inimigos, objetivos e testes automatizados. O que quero reconsiderar é o modo como as estruturas são representadas visualmente.

### 7.1. Criar um kit arquitetônico modular

Em vez de produzir todo o prédio exclusivamente com caixas criadas em código, vamos construir um conjunto consistente de peças arquitetônicas. Por exemplo:

- **Estrutura:** paredes de comprimentos diferentes, cantos internos e externos, colunas, vigas, vergas e batentes, portas, janelas, muretas, pisos, tetos, telhados e escadas.
- **Detalhes:** rodapés, tubulações, luminárias, grelhas, ventilação, grades e elementos de fachada.
- **Objetos ambientais:** carteiras, cadeiras, armários, mesas, bebedouros, equipamentos e objetos escolares.

O kit deve ser reutilizável, mas não pode deixar todas as salas visualmente idênticas.

### 7.2. Blender como ferramenta de produção

Podemos utilizar Blender, scripts e recursos de IA para produzir ou ajustar modelos. Quando apropriado, importar usando `.glb` ou outro formato bem suportado pelo Godot. A IA pode automatizar trabalhos repetitivos e gerar bases para os modelos, mas as decisões de aparência devem ser verificadas por imagens.

Não quero que a IA simplesmente crie centenas de modelos e considere a tarefa concluída. Quero poucos modelos bons, usados corretamente.

### 7.3. Evitar duplicação e problemas de arquitetura

Ao substituir a geometria visual de uma região:
- não criar paredes novas sobre paredes antigas;
- não manter duas colisões sobrepostas;
- não quebrar as referências de posições existentes;
- não bloquear pontos necessários para a história;
- não invalidar as rotas dos cultistas;
- não destruir as otimizações já implementadas.

Avalie se faz mais sentido utilizar MeshLibrary, cenas reutilizáveis, malhas importadas ou uma combinação. Não escolha uma técnica apenas por ser mais fácil para a IA escrever código. Escolha pela qualidade final, manutenção e desempenho.

## 8. Cada região precisa ter identidade própria

O jogo não deve parecer um labirinto de corredores iguais.

**Sala de materiais esportivos.** É o início da experiência noturna. Quero um ambiente pequeno, reconhecível e interessante. Deve transmitir a sensação de que Miguel acordou em um local real. Possíveis elementos:
- prateleiras;
- equipamentos esportivos;
- caixas e armários;
- bancos;
- objetos guardados de forma imperfeita;
- iluminação característica.

**Refeitório.** Atualmente parece excessivamente aberto e composto por volumes simples. O jogador não deve atravessar um salão vazio apenas seguindo um marcador. Quero uma composição espacial mais rica:
- balcões bem modelados;
- mesas e bancos;
- pilares;
- diferenças de cobertura;
- áreas de sombra e iluminação;
- pontos de observação;
- possibilidades de usar objetos como cobertura.

**Cozinha.** Será uma das primeiras áreas de furtividade. O espaço precisa permitir decisões:
- observar o inimigo;
- escolher o momento de avançar;
- utilizar móveis como cobertura;
- avaliar rotas;
- reagir a barulhos e mudanças no comportamento do cultista.

Quero combinar movimentação livre com momentos roteirizados. Não quero um minigame em que o jogador apenas espera a mensagem certa e aperta espaço para mudar automaticamente de posição.

**Corredores.** O jogador deve reconhecer um corredor sem depender exclusivamente de um texto no HUD. Eles precisam ter ritmo visual:
- recuos;
- portas e janelas;
- mudanças de largura quando fizer sentido;
- pilares;
- pontos de referência;
- oportunidades de enxergar outros setores;
- lugares onde observadores possam aparecer de forma natural.

**Salas de aula e laboratórios.** Não devem ser simplesmente salas retangulares preenchidas com fileiras iguais. Cada ambiente importante precisa de uma função visual. Um laboratório de informática deve ser reconhecível como tal. O laboratório de química deve ter elementos próprios. Secretaria, coordenação e depósitos não devem parecer a mesma sala com móveis diferentes.

**Quadra e pátios.** Devem manter a identidade da escola, mas oferecer composição espacial e oportunidades de navegação. Espaços grandes precisam de elementos intermediários, não apenas paredes nas extremidades.

**Corredor superior.** Precisa de uma revisão significativa. Hoje sua composição é simples demais. Quero um trecho memorável, visualmente distinto e integrado à tensão da história.

**Pátio do ritual.** O ritual é um dos acontecimentos mais importantes do capítulo. Não quero um ritual representado apenas por objetos colocados no centro de um piso vazio. A área deve ter:
- enquadramentos interessantes;
- aproximação com tensão crescente;
- elementos arquitetônicos que permitam observar sem ser visto;
- composição visual forte;
- contraste de iluminação;
- espaço adequado para a gravação;
- uma transição convincente para a fuga final.

## 9. Nova direção de gameplay

### 9.1. Primeira pessoa

A direção desejada é jogabilidade predominantemente em primeira pessoa, com cutscenes cinematográficas. Miguel deve continuar existindo como personagem completo no mundo. Na primeira pessoa:
- braços podem aparecer em interações;
- pernas podem aparecer em movimentos específicos;
- escalar, cair, abrir portas e resistir a agarrões devem transmitir presença física;
- a câmera não deve se movimentar excessivamente;
- precisamos de controles adequados para PC e Android.

Porém, não quero converter o capítulo inteiro antes de melhorar o cenário e validar um protótipo. A primeira pessoa será testada inicialmente em uma região pequena.

### 9.2. Cutscenes

Quero manter cutscenes cinematográficas, com direção de câmera. Elas devem ser usadas para momentos narrativos importantes. Evite interromper continuamente a exploração apenas para mostrar pequenos sustos.

### 9.3. Combate e resistência

O Gavião não deve voltar a ser um jogo centrado em combate. O protagonista é vulnerável. As formas principais de sobrevivência serão:
- fugir;
- se esconder;
- evitar ser percebido;
- resistir a agarrões;
- escapar de situações físicas perigosas.

Não quero transformar Miguel em um personagem capaz de derrotar repetidamente os cultistas com combos. A resistência física deve criar oportunidades breves de escapar, não substituir a furtividade.

## 10. Nova direção do terror

O medo principal será a paranoia de estar sendo observado. Não quero sustos constantes nem uma perseguição a cada minuto. Quero que o jogador duvide do que viu e comece a prestar atenção nos ambientes espontaneamente.

### 10.1. Cultistas observadores

Esses cultistas possuem uma função diferente dos caçadores. Eles podem:
- aparecer em janelas;
- permanecer parados no fim de um corredor;
- observar Miguel de lugares parcialmente ocultos;
- surgir em locais que o jogador acreditava estarem vazios;
- desaparecer fora do campo de visão.

A proposta central é que eles observem, não necessariamente ataquem. Mas os encontros precisam ter variedade e consequência narrativa. Evite repetir a mesma aparição tantas vezes que o jogador descubra o padrão.

### 10.2. Caçadores reais

Apenas uma quantidade pequena de cultistas deve exercer perseguição e investigação contínua. Eles precisam:
- perceber movimento e barulho;
- investigar acontecimentos;
- procurar o jogador;
- responder a esconderijos e caminhos;
- criar situações justas, mas tensas.

Não quero inimigos oniscientes nem inimigos tão previsíveis que possam ser ignorados.

### 10.3. Grande perseguidor

O perseguidor gigantesco deve ser reservado principalmente para o final. Depois de Miguel gravar o ritual, sua aparição é obrigatória. Entretanto, as condições da fuga podem depender do comportamento anterior do jogador. Evite que a criatura pareça estar artificialmente presa a uma distância fixa de Miguel durante toda a perseguição.

### 10.4. Terror ambiental

Explorar recursos como:
- passos que acompanham o jogador;
- portas em estados diferentes do esperado;
- ruídos cuja origem é incerta;
- silêncios repentinos;
- mudanças pequenas em locais já visitados;
- silhuetas em pontos distantes;
- sinais de presença humana;
- locais aparentemente seguros que deixam de parecer seguros.

Esses eventos devem ser cuidadosamente distribuídos pelo cenário. O ambiente precisa oferecer lugares interessantes para esses acontecimentos ocorrerem. Portanto, o level design vem antes da expansão dos sistemas de sustos.

## 11. Iluminação e áudio

Não quero que a escuridão seja utilizada para esconder a simplicidade do cenário. Primeiro, o cenário deve funcionar visualmente com iluminação suficiente para enxergar sua arquitetura. Depois construiremos a iluminação noturna.

**Diretrizes de iluminação:**
- o jogador deve enxergar onde pode andar;
- as ameaças podem ficar parcialmente ocultas;
- pontos importantes devem ser destacados naturalmente;
- o contraste deve orientar a atenção;
- áreas escuras precisam preservar legibilidade;
- o luar, as lâmpadas e as fontes de luz devem parecer coerentes.

**No áudio:**
- sons ambientes precisam acompanhar os espaços;
- corredores, quadra, cozinha e salas devem ter identidades acústicas diferentes;
- nem todo som deve significar perigo;
- a ausência de som também pode ser utilizada;
- o áudio deve ajudar o jogador a interpretar o espaço e desconfiar dele.

Não quero depender de música alta ou sustos repentinos para tentar compensar a falta de atmosfera.

## 12. Problemas que já tivemos com desenvolvimento assistido por IA

Este ponto é extremamente importante. Anteriormente, utilizei bastante IA no desenvolvimento. O projeto cresceu rapidamente, ganhou muitos sistemas, scripts, animações e testes. Entretanto, tivemos problemas recorrentes.

### 12.1. Código funcional, resultado visual ruim
A IA conclui tarefas, os testes passam, mas o jogo continua visualmente inadequado.

### 12.2. Alterações grandes demais
Ao solicitar melhorias amplas, a IA altera muitos sistemas ao mesmo tempo. Isso dificulta descobrir o que melhorou ou piorou.

### 12.3. Excesso de recursos
O projeto recebe novas mecânicas antes de as mecânicas existentes estarem realmente boas.

### 12.4. Animações artificiais
Já houve bastante trabalho com modelos, Mixamo, Uthana, Blender, rigging e animações. Mesmo com avanços técnicos, diversas animações não apresentaram a qualidade visual desejada. Por isso, não quero que você passe semanas refinando animações enquanto a escola continuar parecendo um protótipo.

### 12.5. Testes que não medem a experiência
Os testes automatizados são úteis para verificar se o jogador consegue concluir objetivos. Entretanto, parte dos testes de percurso desativa comportamentos dos inimigos. Portanto, concluir o percurso automaticamente não comprova que a experiência real de furtividade funciona. Também não comprova:
- qualidade visual;
- medo;
- diversão;
- ritmo;
- legibilidade;
- naturalidade das animações.

### 12.6. Falta de revisão visual
Não aceito mais concluir tarefas visuais sem capturas reais do Godot. Uma IA que não avaliou a aparência final não pode afirmar que o resultado ficou bom.

## 13. Novo método de trabalho

Quero trabalhar com um processo de produção por etapas.

### Etapa A — Diagnóstico
Antes de implementar, você deve:
1. examinar o estado atual do repositório;
2. identificar os arquivos envolvidos;
3. verificar a arquitetura do cenário;
4. analisar as capturas existentes;
5. identificar riscos de regressão;
6. propor uma solução técnica e artística.

Não comece alterando a escola inteira.

### Etapa B — Referências e composição
Para cada ambiente, preparar:
- referências arquitetônicas;
- objetivo visual;
- papel na jogabilidade;
- elementos obrigatórios;
- pontos de referência;
- caminhos;
- coberturas;
- oportunidades de observação.

Se faltarem referências essenciais da escola real, identifique exatamente quais são, sem inventá-las.

### Etapa C — Prototipagem pequena
Implementar apenas um ambiente ou trecho. Criar os modelos necessários, integrar e testar. Não expandir automaticamente para outras áreas.

### Etapa D — Evidência visual
Gerar capturas reais do jogo, preferencialmente:
- antes e depois, nos mesmos ângulos;
- com iluminação clara;
- com iluminação noturna;
- com visão do jogador;
- com visão geral do espaço.

A comparação deve permitir identificar se houve melhoria objetiva.

### Etapa E — Revisão
Você deve criticar o próprio resultado. Não basta listar o que foi implementado. Quero saber:
- o que ainda parece artificial;
- o que está repetitivo;
- onde falta identidade;
- o que está desproporcional;
- onde a jogabilidade espacial ainda é ruim;
- o que precisa mudar antes de avançar.

### Etapa F — Testes
Verificar:
- colisões;
- portas e interações;
- rotas da IA;
- objetivos;
- desempenho;
- compatibilidade com o Godot;
- impacto nas plataformas pretendidas.

Se você não puder executar algum teste, declare isso explicitamente. Não invente resultados.

### Etapa G — Minha aprovação
A aprovação final de um ambiente depende de mim. Você não deve interpretar a conclusão de um script ou o sucesso de um teste como autorização para expandir a mesma solução para a escola inteira.

## 14. Princípio mais importante: qualidade antes de quantidade

Quero interromper temporariamente a tendência de adicionar recursos. A prioridade é melhorar o que já existe. Portanto, por enquanto, não priorizar:
- novos personagens;
- novas armas;
- novos combos;
- novos colecionáveis;
- novos sistemas secundários;
- expansões grandes da história;
- mais animações sem necessidade imediata;
- novos sustos sem relação com o cenário.

Essas coisas podem ser revisitadas depois. Prefiro um trecho de cinco minutos excelente a um capítulo inteiro medíocre.

## 15. Primeiro marco de desenvolvimento

Quero começar pela região **sala de materiais esportivos → refeitório → caminho até a cozinha**. Esse trecho deve funcionar como prova de qualidade.

Por que começar nele:
1. fica no início da experiência;
2. o jogador terá contato com ele antes das grandes ameaças;
3. possui áreas internas e de circulação;
4. inclui o refeitório, que precisa melhorar bastante;
5. conecta exploração e primeiro encontro perigoso;
6. permite testar a futura câmera em primeira pessoa.

**Entrega desejada:** um protótipo jogável e visualmente trabalhado desse trecho. O protótipo precisa:
- ter arquitetura convincente;
- ser reconhecível como uma escola brasileira;
- não parecer uma construção de blocos genéricos;
- ter pontos de referência claros;
- possuir uma composição espacial interessante;
- permitir exploração;
- ter iluminação legível;
- oferecer oportunidades para o futuro sistema de furtividade;
- preservar os caminhos e objetivos existentes;
- funcionar com desempenho adequado.

Não quero que você reconstrua todo o capítulo durante este primeiro marco.

## 16. Ordem de prioridades

1. **Level design e arquitetura:** revisar a qualidade dos espaços, a navegação, a composição e os pontos de referência.
2. **Arte de ambiente:** construir módulos melhores, substituir a aparência excessivamente primitiva e criar identidade visual.
3. **Protótipo em primeira pessoa:** testar câmera, controles, braços, pernas em situações específicas e interação com o cenário aprimorado.
4. **Terror ambiental:** revisar observadores, sons, eventos e a distribuição da tensão.
5. **Furtividade e encontros:** melhorar cozinha, patrulhas, escondidas, agarrões e reação dos inimigos.
6. **Cutscenes e animações:** aprimorar direção cinematográfica e qualidade de movimento após estabilizar os espaços em que essas cenas acontecem.
7. **Integração e acabamento:** revisar o capítulo completo, desempenho, fluxo, interface, controles e testes com jogadores.

Não interprete essa lista como obrigação de completar toda uma categoria antes de tocar em qualquer outra. Podemos fazer pequenas adaptações necessárias para validar cada marco.

## 17. Critérios de qualidade

Antes de aprovar uma região, quero que ela responda satisfatoriamente às seguintes questões.

**Visual**
- O espaço continua interessante com iluminação clara?
- Parece uma escola real estilizada, e não um protótipo?
- Os objetos possuem proporções coerentes?
- A geometria evita repetição excessiva?
- Existem detalhes arquitetônicos que dão identidade ao lugar?

**Level design**
- O jogador entende para onde pode ir?
- Existem elementos memoráveis?
- Há oportunidades de exploração?
- O espaço oferece decisões relevantes?
- O percurso tem variedade?
- A disposição dos elementos favorece o terror e a furtividade?

**Terror**
- O ambiente permite construir antecipação?
- Existem lugares onde alguém poderia observar Miguel?
- Há enquadramentos interessantes?
- O jogador tem motivos para prestar atenção ao cenário?
- A área parece perturbadora sem depender exclusivamente de jumpscares?

**Técnico**
- As colisões funcionam?
- Os inimigos conseguem navegar?
- Portas e interações continuam válidas?
- O desempenho não piorou de forma inaceitável?
- O cenário continua compatível com as plataformas previstas?

Se uma área falhar nesses critérios, precisamos corrigir essa área antes de expandir a produção.

## 18. Regras para suas alterações no repositório

1. Sempre confirme em qual branch está trabalhando.
2. Para mudanças significativas, utilize uma branch separada.
3. Não faça merge na `main` sem minha aprovação.
4. Preserve os arquivos originais quando a substituição ainda não estiver aprovada.
5. Evite mudanças não relacionadas ao objetivo atual.
6. Não reformate ou reorganize grandes partes do código sem necessidade.
7. Documente decisões arquitetônicas importantes.
8. Gere capturas e evidências quando a tarefa for visual.
9. Diferencie claramente o que foi implementado, o que foi testado e o que ainda não foi validado.
10. Não trate testes automatizados como substitutos da avaliação humana.
11. Não considere documentos antigos automaticamente superiores às decisões mais recentes.
12. Não altere a história principal sem discutir o impacto.
13. Preserve os modelos aprovados dos personagens.
14. Não substitua animações aprovadas por versões procedurais sem comparação visual.
15. Não adicione recursos apenas para demonstrar produtividade.

## 19. Como você deve se comportar neste projeto

Não quero um assistente que concorde automaticamente comigo ou diga que tudo está bom. Quero que você funcione como um diretor técnico e de produção crítico.

- Se uma ideia minha prejudicar a qualidade do jogo, explique por quê.
- Se uma tarefa estiver mal definida, aponte os problemas.
- Se existir uma alternativa melhor, apresente os custos e benefícios.
- Se o cenário continuar ruim, diga isso mesmo que os testes estejam passando.

Prefiro que você me mostre uma falha cedo a descobrir depois de várias horas de implementação. Evite prometer melhorias visuais que não consegue demonstrar. Não declare que um modelo está bonito sem examinar uma captura ou renderização. Não confunda quantidade de código com progresso real.

## 20. Sua primeira tarefa

Antes de modificar qualquer arquivo, faça o seguinte:

1. **Investigue o estado atual do repositório.** Confira a branch, os commits recentes, a implementação do cenário e as capturas mais atualizadas.
2. **Faça um diagnóstico crítico.** Identifique os principais problemas de arquitetura, composição, mobiliário, navegação, iluminação e integração técnica. Diferencie o que é problema visual do que é problema de level design.
3. **Proponha uma nova arquitetura de produção para os cenários.** Explique como preservar a lógica da grade e substituir ou complementar os visuais por peças arquitetônicas melhores. Analise o uso de Blender, MeshLibrary, cenas importadas e módulos reutilizáveis.
4. **Desenhe um plano para o primeiro trecho.** Foque exclusivamente na sala de materiais esportivos, no refeitório e no acesso à cozinha. Defina:
   - o que preservar;
   - o que reconstruir;
   - quais modelos criar;
   - quais espaços redesenhar;
   - como produzir as referências;
   - quais capturas gerar;
   - como verificar o resultado.
5. **Apresente os riscos.** Explique os riscos para colisões, IA, desempenho, compatibilidade, posicionamento de objetos e continuidade do capítulo.
6. **Recomende a sequência exata de implementação.** Divida o primeiro marco em tarefas pequenas, verificáveis e reversíveis.
7. **Não comece uma reconstrução ampla por conta própria.** Primeiro quero avaliar seu diagnóstico e seu plano. Depois da aprovação, poderemos implementar a primeira região e revisar o resultado visual.

## 21. O resultado que estou buscando

Quero que, ao abrir o Gavião, a sensação seja de entrar em uma escola brasileira abandonada durante a noite, e não de caminhar por um mapa composto de primitivas geométricas.

- Quero ter vontade de explorar.
- Quero reconhecer ambientes.
- Quero que cada corredor tenha personalidade.
- Quero que olhar pela janela de uma sala possa ser perturbador.
- Quero que os objetos e a arquitetura ajudem a contar a história.
- Quero ter motivos para desconfiar do ambiente.
- Quero que a exploração seja interessante antes mesmo de aparecer um inimigo.

E quero que toda essa qualidade seja construída de maneira controlada, sem depender de grandes prompts que fazem a IA alterar o projeto inteiro de uma vez.

A missão agora não é adicionar mais coisas ao Gavião. É fazer com que o que já existe finalmente funcione como um bom jogo de terror.
