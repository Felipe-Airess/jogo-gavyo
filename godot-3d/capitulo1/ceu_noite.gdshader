shader_type sky;
// Céu da escola (Felipe, 30/11/2026): lua cheia do tamanho real, meio nublado
// mas estrelado, luar frio. Leve (sem textura) e pensado para o filtro de
// 200 px do jogo: estrelas do tamanho de ~1 pixel baixo, halo largo na lua
// (o disco de 0,5° fica com 1–2 pixels na tela baixa).
// "dia" (0..1) é a manhã da abertura: céu azul, nuvens claras, sem estrelas.

uniform vec3 lua_dir = vec3(-0.452, 0.616, 0.646);   // direção PARA a lua
uniform float dia : hint_range(0.0, 1.0) = 0.0;
uniform float cobertura : hint_range(0.0, 1.0) = 0.42; // "meio nublado"
uniform float raio_lua = 0.0045;                      // 0,26° (tamanho real)

float hash3(vec3 p) {
	p = fract(p * vec3(.1031, .1030, .0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x),
	           mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = .5;
	for (int k = 0; k < 5; k++) { v += a * ruido(p); p = p * 2.03 + vec2(1.7, 9.2); a *= .5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float alto = clamp(d.y, 0.0, 1.0);
	vec3 L = normalize(lua_dir);
	float cosl = dot(d, L);
	float ang = acos(clamp(cosl, -1.0, 1.0));

	// Degradê: horizonte azul-acinzentado frio, alto quase preto.
	vec3 zen_n = vec3(.006, .009, .022);
	vec3 hor_n = vec3(.045, .060, .095);
	vec3 zen_d = vec3(.20, .38, .66);
	vec3 hor_d = vec3(.62, .72, .82);
	float t = pow(1.0 - alto, 3.0);
	vec3 cor = mix(mix(zen_n, hor_n, t), mix(zen_d, hor_d, t), dia);

	// Nuvens: plano projetado, andando devagar.
	vec2 uv = d.xz / (d.y + .18) * .9 + vec2(TIME * .004, TIME * .0015);
	float n = fbm(uv * 1.6);
	float nuvem = smoothstep(1.0 - cobertura - .12, 1.0 - cobertura + .22, n);
	nuvem *= smoothstep(0.0, .12, d.y);                 // some no horizonte

	// Estrelas: grade 3D na direção do olhar (~0,5° por célula).
	vec3 p = d * 115.0;
	vec3 c = floor(p);
	float h = hash3(c);
	float estrela = 0.0;
	if (h > .972) {
		vec3 centro = c + .5 + (vec3(hash3(c + 7.1), hash3(c + 3.3), hash3(c + 5.9)) - .5) * .4;
		float dist = length(p - centro);
		float brilho = (h - .972) / .028;
		float pisca = .75 + .25 * sin(TIME * (1.5 + h * 3.0) + h * 40.0);
		estrela = smoothstep(.42, .1, dist) * (.35 + brilho * .9) * pisca;
	}
	estrela *= smoothstep(.02, .18, d.y) * (1.0 - dia);
	// O luar apaga as estrelas perto da lua.
	estrela *= smoothstep(.10, .45, ang);

	// Lua: disco do tamanho real + halo frio (o halo é o que se vê na tela baixa).
	float disco = smoothstep(raio_lua * 1.25, raio_lua * .75, ang);
	float halo = exp(-ang * 7.0) * .16 + exp(-ang * 30.0) * .45 + exp(-ang * 160.0) * .9;
	vec3 cor_lua = vec3(.80, .88, 1.0);

	vec3 ceu = cor + vec3(.85, .90, 1.0) * estrela * (1.0 - nuvem);
	ceu += cor_lua * halo * (1.0 - dia) * (1.0 - nuvem * .55);
	ceu += cor_lua * 2.2 * disco * (1.0 - dia) * (1.0 - nuvem * .7);

	// Nuvem: escura, com borda prateada perto da lua; branca de dia.
	// (30/11: mais clara que o céu, senão some na tela baixa.)
	vec3 nuvem_n = vec3(.075, .085, .108) + cor_lua * (exp(-ang * 3.0) * .32 + exp(-ang * 12.0) * .35);
	vec3 nuvem_d = vec3(.86, .88, .90);
	ceu = mix(ceu, mix(nuvem_n, nuvem_d, dia), nuvem * .92);

	// Abaixo do horizonte: escuro (quase nunca aparece, a escola tapa).
	if (d.y < 0.0) ceu = mix(hor_n, vec3(.012, .014, .02), clamp(-d.y * 6.0, 0.0, 1.0)) * (1.0 - dia) + hor_d * .6 * dia;
	COLOR = ceu;
}
