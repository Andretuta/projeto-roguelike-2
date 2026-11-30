shader_type canvas_item;
// Parede da frente cortada: abre buracos suaves onde cobre personagens e avisos.
// Uma leitura de textura por pixel; laço com limite constante (OpenGL ES 3.0).
uniform int hole_count = 0;
uniform vec4 holes[8]; // xy: centro no mundo (px); zw: raios da elipse (px)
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
