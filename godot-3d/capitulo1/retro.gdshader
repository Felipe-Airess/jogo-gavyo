shader_type canvas_item;
// Filtro retrô sobre a imagem 3D já renderizada em baixa resolução (SubViewport).
// Não lê a tela (hint_screen_texture), então funciona igual no PC, web e
// celular. Pixelização vem da própria resolução baixa + filtro nearest.
uniform float intensity : hint_range(0.0,1.0) = 1.0;
uniform float brilho : hint_range(0.5,2.0) = 1.0; // ajuste do jogador (menu)
uniform vec2 low_size = vec2(356.0,200.0);
uniform float color_levels = 20.0;
uniform float dither_amount : hint_range(0.0,2.0) = 1.0;
uniform float contrast = 1.12;
uniform float saturation = 0.78;
// Medo (medo.gd): visão turva, vinheta que pulsa com o coração e flash de susto.
uniform float turvo : hint_range(0.0,1.0) = 0.0;
uniform float pulso : hint_range(0.0,1.0) = 0.0;
uniform float flash : hint_range(0.0,1.0) = 0.0;

float bayer4(vec2 p) {
 int x=int(mod(p.x,4.0)); int y=int(mod(p.y,4.0));
 int m[16]=int[16](0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5);
 return float(m[x+y*4])/16.0-.5;
}

void fragment() {
 vec2 cell=floor(UV*low_size);
 vec2 texel=1.0/low_size;
 vec3 original=texture(TEXTURE,UV).rgb*brilho;
 vec2 v=UV-.5;
 float borda=dot(v,v);
 // Aberração de cor: cresce com o medo e para as bordas da tela.
 vec2 desvio=vec2(texel.x*.5,0)+v*turvo*borda*.09;
 vec3 c;
 c.r=texture(TEXTURE,UV+desvio).r*brilho;
 c.g=original.g;
 c.b=texture(TEXTURE,UV-desvio).b*brilho;
 if (turvo>.01) {
  // Borrão: média de 8 amostras, raio maior nas bordas (o centro fica nítido).
  float raio=turvo*(.6+borda*6.0);
  vec3 b=vec3(0.0);
  for (int i=0;i<8;i++) {
   float a=float(i)*.785398;
   b+=texture(TEXTURE,UV+vec2(cos(a),sin(a))*texel*raio*1.6).rgb;
  }
  c=mix(c,b/8.0*brilho,clamp(turvo*(.35+borda*3.0),0.0,.85));
 }
 float l=dot(c,vec3(.299,.587,.114));
 c=mix(vec3(l),c,saturation*(1.0-turvo*.55));
 c=(c-.5)*contrast+.5;
 c*=mix(vec3(.85,.97,1.05),vec3(1.06,1.0,.86),smoothstep(.1,.7,l));
 c+=bayer4(cell)*dither_amount/color_levels;
 c=floor(clamp(c,0.0,1.0)*color_levels+.5)/color_levels;
 c*=1.0-.55*borda*1.6;
 // Vinheta do medo: aperta a visão e pulsa no ritmo do coração.
 c*=1.0-clamp(turvo*(.85+pulso*.7)*smoothstep(.05,.32,borda),0.0,.8);
 c=mix(c,vec3(1.0),flash);
 COLOR=vec4(mix(original,c,intensity),1.0);
}
