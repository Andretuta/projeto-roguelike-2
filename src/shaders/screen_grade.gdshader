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
// Hora Parada (versão do jam, 01/12/2026, [2] Artista Técnico; desligado por
// padrão). freeze de 0 a 1: a tela esfria (tira cor, puxa para freeze_tint,
// escurece e achata o contraste), menos o ciano saturado, que é a cor do poder
// do tempo e fica viva (keep_cyan). flash de 0 a 1: o clarão do Estalo, por um
// instante. Como este passe fica abaixo do HUD, nem a tela fria nem o clarão
// cobrem o HUD. Custo: só contas, nenhuma leitura a mais.
uniform float freeze = 0.0;
uniform vec3 freeze_tint : source_color = vec3(0.62, 0.71, 0.88);
uniform float freeze_desat = 0.75;
uniform float freeze_darken = 0.12;
uniform float freeze_contrast = 0.92;
uniform float keep_cyan = 1.0;
// As luzes altas (o marfim do herói) escurecem e perdem cor menos: o herói
// continua o ponto mais claro da tela fria.
uniform float freeze_keep_light = 0.6;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(0.875, 0.988, 1.0);

void fragment() {
	vec3 col = texture(screen, SCREEN_UV).rgb;
	float cyan = smoothstep(0.08, 0.22, min(col.g, col.b) - col.r) * smoothstep(0.35, 0.55, max(col.g, col.b)) * keep_cyan;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	col += shadow_color * shadow_tint * (1.0 - smoothstep(0.0, 0.45, luma));
	vec2 from_middle = SCREEN_UV - 0.5;
	float corner = dot(from_middle, from_middle) * 2.0;
	col = mix(col, ink, smoothstep(0.3, 1.05, corner) * vignette);
	if (freeze > 0.0) {
		float grey = dot(col, vec3(0.299, 0.587, 0.114));
		float high = smoothstep(0.55, 0.85, grey) * freeze_keep_light;
		vec3 cold = mix(col, vec3(grey), freeze_desat * (1.0 - high)) * mix(vec3(1.0), freeze_tint * 1.25, 0.8 * (1.0 - high));
		cold = (cold - 0.4) * freeze_contrast + 0.4;
		cold *= 1.0 - freeze_darken * (1.0 - high);
		col = mix(col, cold, freeze * (1.0 - cyan));
	}
	col = mix(col, flash_color, flash);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
