shader_type spatial;
uniform vec3 apoios[8];
varying vec3 mundo;

void vertex() {
 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
 vec2 p = mundo.xz;
 vec2 juntas = abs(fract(p / 1.4 + 0.5) - 0.5) * 1.4;
 float junta = 1.0 - smoothstep(0.001, 0.008 + fwidth(p.x), min(juntas.x, juntas.y));
 float contato = 0.0;
 for (int i = 0; i < 8; i++) {
  float altura = max(apoios[i].y, 0.0);
  float raio = (i % 4 < 2 ? 0.11 : 0.20) + altura * 0.20;
  vec2 d = (p - apoios[i].xz) / vec2(raio, raio * 1.38);
  contato += exp(-dot(d,d)) * exp(-altura * 1.7);
 }
 ALBEDO = vec3(0.29,0.30,0.31) * (1.0 - 0.16 * junta) * (1.0 - 0.61 * clamp(contato,0.0,1.0));
 ROUGHNESS = 0.94;
}
