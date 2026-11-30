shader_type canvas_item;
render_mode blend_add;
// Alvo: Compatibility. Custo: só contas, nenhuma leitura de textura.
// Poça de luz quente no chão, a parte que soma luz ([2] Artista Técnico,
// 30/11/2026). Desenhada deitada no piso (Iso.floor_transform); UV de 0 a 1 no
// quadrado da poça; a força de cada poça vem no alfa da cor do desenho.
// Par de light_pool_tint.gdshader, que antes tira o azul do piso sob a poça.

uniform vec4 pool_color : source_color = vec4(1.0, 0.702, 0.361, 1.0);

varying float strength;

void vertex() {
	strength = COLOR.a;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float fall = 1.0 - smoothstep(0.0, 1.0, r);
	fall *= fall;
	COLOR = vec4(pool_color.rgb * fall * strength, 1.0);
}
