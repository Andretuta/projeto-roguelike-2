shader_type canvas_item;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: 1 leitura da tela por pixel; é o
// único passe que lê a tela e pode ser desligado em scenery_kits.json ("screen").
// Acabamento final da imagem do mundo, por baixo do HUD: um ajuste leve de cor
// (contraste, saturação e sombras puxadas para o azul da torre) e a vinheta.
// Os valores vêm de assets/data/scenery_kits.json, chave "screen". É leve de
// propósito: o herói continua a figura mais clara e o vermelho dos avisos não muda.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float contrast = 1.05;
uniform float saturation = 1.08;
uniform float shadow_tint = 0.1;
uniform float vignette = 0.3;
uniform vec3 shadow_color : source_color = vec3(0.07, 0.1, 0.26);
uniform vec3 ink : source_color = vec3(0.043, 0.047, 0.086);

void fragment() {
	vec3 col = texture(screen, SCREEN_UV).rgb;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	col += shadow_color * shadow_tint * (1.0 - smoothstep(0.0, 0.45, luma));
	vec2 from_middle = SCREEN_UV - 0.5;
	float corner = dot(from_middle, from_middle) * 2.0;
	col = mix(col, ink, smoothstep(0.3, 1.05, corner) * vignette);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
