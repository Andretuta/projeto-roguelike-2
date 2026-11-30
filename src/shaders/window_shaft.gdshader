shader_type canvas_item;
render_mode blend_add;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: só contas, nenhuma leitura de
// textura; 1 chamada de desenho por facho (chão) e 1 por coluna de ar.
// Facho de luz da janela ([2] Artista Técnico, 30/11/2026; ADR-0002 item 11:
// forma da engine em mistura aditiva, sem luz 2D). O polígono chega com UV:
// u atravessa o facho (0 a 1), v anda do vidro (ou do pé da parede) para longe.
// mode 0 = mancha no chão, com a grade dos vidros e borda macia; mode 1 =
// coluna de ar, do vidro até o chão, mais fraca, com poeira descendo devagar.

uniform int mode = 0;
uniform vec4 light_color : source_color = vec4(0.56, 0.72, 1.0, 1.0);
uniform float strength = 0.3;
// Grade dos vidros no chão: colunas e linhas, e quanto a barra escurece.
uniform vec2 panes = vec2(3.0, 4.0);
uniform float bar_width = 0.09;
uniform float bar_dark = 0.75;
// Borda macia (fração da largura) e queda ao longo do facho.
uniform float edge_soft = 0.18;
uniform float fade_start = 0.35;
uniform float dust = 0.35;

float soft_edges(float u) {
	return smoothstep(0.0, edge_soft, u) * smoothstep(1.0, 1.0 - edge_soft, u);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float shape = soft_edges(u);
	float fade = 1.0 - smoothstep(fade_start, 1.0, v);
	float light = shape * fade;
	if (mode == 0) {
		// Barras dos caixilhos, com a mesma perspectiva do polígono (u, v).
		vec2 cell = fract(vec2(u, v * 1.0 / max(1.0 - fade_start * 0.5, 0.01)) * panes);
		vec2 dist = min(cell, 1.0 - cell);
		float bar = 1.0 - smoothstep(bar_width * 0.5, bar_width, min(dist.x, dist.y));
		light *= 1.0 - bar * bar_dark;
		light *= smoothstep(0.0, 0.06, v);
	} else {
		// Faixas de poeira descendo ao longo da coluna.
		float streak = 0.5 + 0.5 * sin((u * 9.0 + v * 2.0) * 6.2831 + TIME * 0.35);
		float drift = 0.5 + 0.5 * sin(v * 23.0 - TIME * 0.6 + u * 4.0);
		light *= mix(1.0, 0.65 + 0.35 * streak * drift, dust);
	}
	COLOR = vec4(light_color.rgb * light * strength, 1.0);
}
