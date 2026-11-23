# Iluminação do capítulo Edson no Unity

Referências visuais encontradas em `~/Downloads/`. Usar as imagens como referência de cor, contraste e distribuição da luz.

| Imagem | O que observar | Aplicação no Edson |
| --- | --- | --- |
| `6c51cc49bfc582883c241a5ba6a459b4.jpg` | Cozinha quente em primeiro plano e exterior azul pelas janelas. | Na cozinha da escola, contrastar a luz das luminárias com a luz fria que entra pelas janelas. |
| `6ee62c1ef545cf8f13d991c2e01bfe79.jpg` | Pizzaria com pontos quentes próximos ao balcão e corredores mais escuros ao fundo. | No refeitório, iluminar balcão e passagem em pontos distintos. Reduzir o preenchimento no fundo e manter a saída legível. |
| `ccbff4d71b9ebc390fc2fe1ce63d5a8e.jpg` | Torre em silhueta contra o céu azul-escuro, com um foco quente recortando a névoa. | No pátio, usar céu frio, contornos legíveis e uma luminária com alcance curto para marcar o ponto de interesse. |

No primeiro teste no Unity 2022.3 LTS, usar iluminação assada para a escola estática e reservar luzes em tempo real para interações que precisem delas. Conferir a leitura do trajeto na câmera do jogador e medir desempenho na Intel Iris antes de adicionar efeitos de pós-processamento.

A iluminação do jogo é ajustada no Unity. O Blender serve para converter os modelos e conferir enquadramentos em renders de estudo. As texturas base acompanham os modelos com os dados originais. O bake do Unity gera lightmaps separados.
