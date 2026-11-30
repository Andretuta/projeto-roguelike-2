shader_type canvas_item;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: 1 leitura de textura por pixel (2
// com mapa de normais), mais 8 (a luz de borda) só nos pixels transparentes ou
// de borda da figura, e até 4 luzes (laço de limite constante, só contas).
// Personagem desenhado de uma tira de animação (ActorSprite): o piscar branco do
// dano, um brilho de cor (esquiva, aviso de golpe) e a luz de borda que separa a
// figura do chão escuro. A luz de borda fica por fora do contorno de tinta da
// arte, só onde a imagem é transparente e há figura a poucos px.
//
// Luz da sala no personagem (30/11/2026, [2] Artista Técnico; ADR-0002 item 11:
// sem luz 2D da engine, a luz é calculada aqui): o mapa de normais da tira
// (mesmo layout da tira; convenção OpenGL, R direita, G cima) recebe até 4 luzes
// da sala (lanternas, braseiros, lustres) passadas pelo ActorSprite. O tom do
// ambiente puxa a cor para o azul da sala; o lado virado para a luz ganha luz e
// um contorno quente; a tinta preta do contorno vira a tinta do cenário. Sem
// mapa (use_normals = 0) e com lighting = 0, o resultado é o de antes.

uniform float flash = 0.0;
// Cor do brilho e, no alfa, quanto dela entra (0 = nada).
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float opacity = 1.0;
// Cor da luz de borda; o alfa é a força (0 = sem borda).
uniform vec4 rim_color : source_color = vec4(0.435, 0.659, 1.0, 0.5);
uniform float rim_px = 2.0;
// O quadro atual dentro da tira, em UV (canto de cima à esquerda e de baixo à
// direita): a borda não lê o quadro vizinho.
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);

// --- Luz da sala ---
// 0 = desligada (igual a antes), 1 = ligada.
uniform float lighting = 0.0;
uniform sampler2D normal_tex : filter_linear;
uniform float use_normals = 0.0;
// -1 quando a figura está espelhada (flip_h): o x da normal inverte.
uniform float normal_flip = 1.0;
// Multiplicador do ambiente (rgb) e quanto dele entra (a).
uniform vec4 ambient : source_color = vec4(0.62, 0.68, 0.92, 0.5);
uniform float light_gain = 0.9;
uniform float rim_gain = 0.7;
// Tinta do contorno (rgb) e quanto o preto da arte vira essa tinta (a).
uniform vec4 ink : source_color = vec4(0.043, 0.047, 0.086, 0.6);
// Até 4 luzes: posição em px relativa ao pé (x para a direita, y = altura da
// chama acima do chão, z = quanto está à frente, para a câmera) e cor (rgb) com
// a força já atenuada pela distância (a).
uniform int light_count = 0;
uniform vec4 light_pos[4];
uniform vec4 light_col[4];
// Luz principal, para a luz de borda de fora: direção na tela (x direita, y
// para baixo), cor (rgb) e força (a). Do lado oposto, a borda fria cai para
// rim_dark da força.
// Sombra (30/11/2026, pedido do [2] Diretor de Arte: "o que está na sombra
// fica azul; a luz quente só toca o lado virado para ela"): o ambiente
// multiplica a cor com contraste (shade_contrast) e tira parte do creme dos tons
// claros (shade_desat); a luz entra só onde a normal olha para ela (light_band,
// faixa de n.l) e puxa a cor de volta para a pintada, aquecida, sem passar dela
// (light_cap).
uniform float shade_contrast = 1.0;
uniform float shade_desat = 0.0;
uniform vec2 light_band = vec2(0.0, 1.0);
uniform float light_cap = 1.08;
// Leitura (v5, pedido do [2] Diretor de Arte): a cabeça (acima de head_px.x px
// do pé, cheia em head_px.y) leva só head_shade da sombra e nenhum contraste a
// mais; shade_gain clareia a sombra do corpo inteiro; o ciano do poder do tempo
// (mecha, ponta da arma) fica fora da sombra, como luz própria (signature).
uniform vec2 head_px = vec2(98.0, 110.0);
uniform float head_shade = 0.5;
uniform float shade_gain = 1.0;
uniform float signature = 0.0;
uniform vec2 key_dir = vec2(0.0, -1.0);
uniform vec4 key_col : source_color = vec4(1.0, 0.8, 0.5, 0.0);
uniform float rim_dark = 1.0;

varying vec4 tint;
varying vec2 local_px;

void vertex() {
	tint = COLOR;
	local_px = VERTEX;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	vec3 base = texel.rgb;
	vec3 rgb = base;
	if (lighting > 0.0 && texel.a > 0.01) {
		vec3 n = vec3(0.0, 0.0, 1.0);
		if (use_normals > 0.5) {
			vec2 t = texture(normal_tex, UV).rg * 2.0 - 1.0;
			t.x *= normal_flip;
			n = vec3(t, sqrt(max(0.0, 1.0 - dot(t, t))));
		}
		// Altura do pixel acima do pé = -local_px.y (a tela desce em y).
		vec3 key_sum = vec3(0.0);
		float key_amount = 0.0;
		vec3 edge = vec3(0.0);
		float side = pow(clamp(1.0 - n.z, 0.0, 1.0), 1.5);
		vec2 flat_n = n.xy / max(length(n.xy), 0.001);
		for (int i = 0; i < 4; i++) {
			if (i >= light_count) {
				break;
			}
			vec3 to_light = vec3(light_pos[i].x - local_px.x, light_pos[i].y + local_px.y, light_pos[i].z);
			vec3 l = normalize(to_light);
			float facing_light = smoothstep(light_band.x, light_band.y, max(dot(n, l), 0.0));
			key_sum += light_col[i].rgb * light_col[i].a * facing_light;
			key_amount += light_col[i].a * facing_light;
			vec2 flat_l = l.xy / max(length(l.xy), 0.001);
			// Luz atrás do personagem (z < 0) não alcança a frente: vira contorno
			// quente na borda virada para ela.
			float behind = clamp(-l.z * 2.0, 0.0, 1.0);
			edge += light_col[i].rgb * light_col[i].a * side * (0.5 + behind)
					* smoothstep(0.35, 1.0, dot(flat_n, flat_l));
		}
		float lum = dot(base, vec3(0.299, 0.587, 0.114));
				vec3 toned = mix(base, vec3(lum), shade_desat * smoothstep(0.45, 0.85, lum));
		float head = smoothstep(head_px.x, head_px.y, -local_px.y);
		vec3 amb_here = mix(vec3(1.0), ambient.rgb, ambient.a * mix(1.0, head_shade, head));
		vec3 shade = pow(clamp(toned, 0.0, 1.0), vec3(mix(shade_contrast, 1.0, head))) * amb_here * shade_gain;
		vec3 key_hue = key_amount > 0.0001 ? key_sum / key_amount : vec3(1.0);
		vec3 k = clamp(key_sum * light_gain, 0.0, 1.0);
		vec3 lit = mix(shade, base * key_hue * light_cap, k);
		lit += edge * rim_gain * 0.25 * dot(base, vec3(0.3333));
		lit = min(lit, base * light_cap + 0.04);
		float inkness = smoothstep(0.16, 0.05, lum) * ink.a;
		lit = mix(lit, ink.rgb, inkness);
		// Ciano saturado (verde e azul altos, vermelho baixo): luz própria.
		float cyan = smoothstep(0.08, 0.22, min(base.g, base.b) - base.r)
				* smoothstep(0.35, 0.55, max(base.g, base.b)) * signature;
		lit = mix(lit, min(base * (1.0 + 0.2 * clamp(key_amount * light_gain, 0.0, 1.0)), vec3(1.0)), cyan);
		rgb = mix(base, lit, lighting);
	}
	rgb = mix(rgb, glow.rgb, glow.a);
	rgb = mix(rgb, vec3(1.0), flash);
	float alpha = texel.a;
	if (rim_color.a > 0.0 && alpha < 0.99) {
		vec2 step_uv = TEXTURE_PIXEL_SIZE * rim_px;
		// Leituras dos 8 vizinhos; a soma ponderada aponta para dentro da figura.
		vec2 o0 = vec2(step_uv.x, 0.0);
		vec2 o1 = vec2(0.0, step_uv.y);
		vec2 o2 = step_uv * 0.7071;
		vec2 o3 = vec2(step_uv.x, -step_uv.y) * 0.7071;
		float a0 = texture(TEXTURE, clamp(UV + o0, frame_uv.xy, frame_uv.zw)).a;
		float a1 = texture(TEXTURE, clamp(UV - o0, frame_uv.xy, frame_uv.zw)).a;
		float a2 = texture(TEXTURE, clamp(UV + o1, frame_uv.xy, frame_uv.zw)).a;
		float a3 = texture(TEXTURE, clamp(UV - o1, frame_uv.xy, frame_uv.zw)).a;
		float a4 = texture(TEXTURE, clamp(UV + o2, frame_uv.xy, frame_uv.zw)).a;
		float a5 = texture(TEXTURE, clamp(UV - o2, frame_uv.xy, frame_uv.zw)).a;
		float a6 = texture(TEXTURE, clamp(UV + o3, frame_uv.xy, frame_uv.zw)).a;
		float a7 = texture(TEXTURE, clamp(UV - o3, frame_uv.xy, frame_uv.zw)).a;
		float near = max(max(max(a0, a1), max(a2, a3)), max(max(a4, a5), max(a6, a7)));
		vec3 rim_rgb = rim_color.rgb;
		float rim_alpha = rim_color.a;
		if (lighting > 0.0) {
			// Para onde a borda olha, na tela (para fora da figura).
			vec2 inward = vec2(a0 - a1, a2 - a3) + vec2(a4 - a5, a4 - a5) * 0.7071
					+ vec2(a6 - a7, a7 - a6) * 0.7071;
			vec2 outward = -inward / max(length(inward), 0.001);
			outward.x *= normal_flip;
			float facing = clamp(dot(outward, key_dir), 0.0, 1.0) * key_col.a;
			rim_rgb = mix(rim_color.rgb, key_col.rgb, clamp(facing * 1.5, 0.0, 1.0));
			rim_alpha = mix(rim_color.a * mix(1.0, rim_dark, lighting), min(1.0, rim_color.a * 1.25), facing);
		}
		float rim = near * rim_alpha * (1.0 - alpha);
		float total = alpha + rim;
		if (total > 0.0001) {
			rgb = (rgb * alpha + mix(rim_rgb, vec3(1.0), flash) * rim) / total;
		}
		alpha = total;
	}
	COLOR = vec4(rgb, alpha * opacity) * tint;
}
