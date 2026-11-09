shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
// Névoa baixa recortada no próprio plano do pátio. Sem leitura de tela,
// textura de profundidade, partículas, FogVolume ou volumetria.
uniform float fase = 0.0;
uniform float opacidade : hint_range(0.0, 0.15) = 0.06;
float mancha(vec2 p) {
 return sin(p.x * 2.1 + sin(p.y * 1.7)) * sin(p.y * 1.3 + cos(p.x * 1.6));
}
void fragment() {
 vec2 p = (UV - vec2(0.5)) * 2.0;
 float borda = 1.0 - smoothstep(0.55, 1.0, length(p));
 float tempo = TIME * 0.10 + fase;
 float vapor = 0.55 + 0.20 * mancha(p * 3.0 + vec2(tempo, -tempo * 0.4));
 ALBEDO = vec3(0.34, 0.025, 0.018);
 ALPHA = borda * vapor * opacidade;
}
