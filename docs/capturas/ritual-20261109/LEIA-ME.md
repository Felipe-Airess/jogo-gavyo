# Arte do pátio do ritual — 09/11/2026

Capturas reais com Godot **4.5.1.stable.official.f62fdbde1**, OpenGL Compatibility no Mac Intel Iris. Script: `godot-3d/tools/capturar_patio_ritual.gd` (960×540). A captura isola a escola e a arte, sem IA/figurantes nem filtro; não é um playtest do fluxo novo.

- `gravar.png`: ponto real de gravação; círculo com 16 chamas, desenho de gavião e altar ao fundo.
- `espiar.png`: ponto real na sombra da escada; passagem e linha de visão livres.
- `detalhe.png`: câmera mais alta para ler asas abertas, bico e cauda do desenho. Ave viva original preservada no centro; sem destino inventado.

Imagens abertas para conferência: desenho legível, luz vermelha concentrada no círculo/altar; exterior do pátio continua com a iluminação da escola. A névoa é fina e baixa: quatro planos de transparência animada, sem volumetria. Manto/figurantes são os modelos já existentes e entram na integração do jogo, não nesta ferramenta isolada.

APIs verificadas na documentação 4.5 e executadas na **4.5.1**: [OmniLight3D](https://docs.godotengine.org/en/4.5/classes/class_omnilight3d.html) (`omni_range`, sem depender de light_cull_mask), [ArrayMesh](https://docs.godotengine.org/en/4.5/classes/class_arraymesh.html) (`add_surface_from_arrays`), [shader spatial](https://docs.godotengine.org/en/4.5/tutorials/shaders/shader_reference/spatial_shader.html) (`unshaded`, `cull_disabled`, `depth_draw_never`, `fog_disabled`, `UV`, `TIME`, `ALPHA`). Shader compilou em OpenGL sem erro. Raios das duas luzes ficam dentro do pátio e abaixo de 3,4 m, para não atingir o piso superior.

Teste dedicado: `Godot --headless --path godot-3d -s res://tests/capitulo1_patio_test.gd`: **16 passed, 0 failed**. Mede as fronteiras dos elementos/efeitos, a preservação do Environment e as duas linhas de visão. Não escreve poses de ossos. Aprovação estética continua com Felipe.
