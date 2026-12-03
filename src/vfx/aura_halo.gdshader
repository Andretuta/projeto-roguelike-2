shader_type canvas_item;
render_mode blend_add, unshaded;
// Clarão da aura da escolha ([2] Artista Técnico, 02/12/2026): a silhueta do quadro do herói, na cor do naipe,
// atrás do corpo. mode 0 = halo borrado (blur_px); mode 1 = contorno (silhueta engordada rim_px).
// Só roda nos ~0,55 s do clarão. Amostras fora do quadro (region_uv) contam como vazio: o vizinho da tira não vaza.

uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.0;
uniform float mode = 0.0;
uniform float blur_px = 8.0;
uniform float rim_px = 2.0;
uniform vec4 region_uv = vec4(0.0, 0.0, 1.0, 1.0);
// a textura do quadro vem por uniforme (passar TEXTURE para uma função quebra o compilador de shader)
uniform sampler2D frame_tex : filter_linear;

float alpha_at(vec2 uv) {
	if (uv.x < region_uv.x || uv.y < region_uv.y || uv.x > region_uv.z || uv.y > region_uv.w) {
		return 0.0;
	}
	return texture(frame_tex, uv).a;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float a = 0.0;
	if (mode < 0.5) {
		a = alpha_at(UV) * 2.0;
		for (int i = 0; i < 12; i++) {
			float ang = float(i) * 0.5235988;
			vec2 dir = vec2(cos(ang), sin(ang)) * px;
			a += alpha_at(UV + dir * blur_px * 0.5);
			a += alpha_at(UV + dir * blur_px);
		}
		a /= 26.0;
	} else {
		for (int i = 0; i < 12; i++) {
			float ang = float(i) * 0.5235988;
			a = max(a, alpha_at(UV + vec2(cos(ang), sin(ang)) * px * rim_px));
		}
	}
	COLOR = vec4(tint.rgb * a * strength, 1.0);
}
