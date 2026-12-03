shader_type canvas_item;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: 1 leitura de textura por pixel e um
// laço de até 8 elipses (contas, sem leitura).
//
// Paredes da frente cortadas (FrontWalls): o tampo e a massa da frente ficam
// opacos, menos onde cobrem o herói, um aviso, um inimigo ou um projétil. Cada
// buraco é uma elipse com o centro no mundo (xy, px) e os raios (zw, px); dentro
// dela a parede cai até min_alpha, com borda suave em "softness" do raio.
// Modelo provado: docs/architecture/img/adr-0002-interior-front_wall_fade.gdshader.

uniform int hole_count = 0;
uniform vec4 holes[8];
uniform float min_alpha = 0.22;
uniform float softness = 0.35;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float keep = 1.0;
	for (int i = 0; i < 8; i++) {
		if (i >= hole_count) {
			break;
		}
		vec2 d = (world_pos - holes[i].xy) / max(holes[i].zw, vec2(1.0));
		keep = min(keep, smoothstep(1.0 - softness, 1.0, length(d)));
	}
	COLOR.a *= mix(min_alpha, 1.0, keep);
}
