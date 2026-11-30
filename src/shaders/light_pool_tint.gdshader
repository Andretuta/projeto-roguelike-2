shader_type canvas_item;
render_mode blend_mul;
// Alvo: Compatibility. Custo: só contas, nenhuma leitura de textura.
// Poça de luz quente no chão, a parte que tinge ([2] Artista Técnico,
// 30/11/2026): multiplica o piso por uma cor âmbar, para a poça ler quente sobre
// o chão azul (só somar luz deixaria a poça lilás). Branco fora da poça.
// A força de cada poça vem no alfa da cor do desenho; tint_amount escala.

uniform vec4 tint : source_color = vec4(1.0, 0.84, 0.55, 1.0);
uniform float tint_amount = 1.0;

varying float strength;

void vertex() {
	strength = COLOR.a;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float fall = 1.0 - smoothstep(0.0, 1.0, r);
	COLOR = vec4(mix(vec3(1.0), tint.rgb, clamp(fall * strength * tint_amount, 0.0, 1.0)), 1.0);
}
