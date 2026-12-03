shader_type canvas_item;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: até ~18 leituras de textura por
// pixel no modo 0 (1 da sombra + side_steps das laterais + 1 da faixa da lateral
// + 1 do mapa de normais na lateral + 2 da face + 1 do mapa de normais, ou 4 do
// chanfro sem ele); a área desenhada é só o retângulo da peça.
// Relevo de parede: dá volume a uma peça desenhada de frente, sem perspectiva.
//
// O quadrado em que este material é desenhado fica no plano da parede (px da
// parede: x ao longo dela, y para baixo), com a origem no pivô da peça. A
// projeção isométrica vem do nó pai (Iso.wall_transform). Num desenho só, de
// trás para a frente:
//   1. sombra projetada na parede, deslocada e suave (gira junto com a peça);
//   2. flange preso na parede e eixo, entre a parede e a peça;
//   3. laterais: a silhueta empilhada ao longo da normal da parede, na cor do
//      material da borda (faixa do Blender ou cor lisa), mais escura ao fundo;
//   4. a face, girada no plano da parede antes de projetar, com chanfro
//      iluminado por uma luz fixa (o brilho varre os dentes enquanto ela gira),
//      reflexo em faixa e a luz quente da lanterna mais próxima;
//   5. cubo na frente.
//
// A peça vem de uma textura (mode 0: enfeite parado ou parte que gira, com mapa
// de normais opcional) ou é uma engrenagem gerada aqui (mode 1), enquanto a arte
// em partes não chega.
//
// Relevo de luz da face (01/12/2026, [2] Programador Líder; relief_light.gdshaderinc): com relief_on = 1
// (desligado por padrão) e o mapa de normais da peça em relief_normal, a cor da face é multiplicada por um fator
// perto de 1 que segue as luzes da sala (lanternas e luz-chave), no quadro da parede. Não mexe no chanfro nem
// na lanterna quente: ficam como estão. +1 leitura de textura na face.

#include "res://src/shaders/relief_light.gdshaderinc"

uniform int mode = 0;
uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform sampler2D art_normal : filter_linear_mipmap, repeat_disable;
uniform bool use_normal = false;
// Relevo de luz da face: 0 = igual a antes. relief_origin = onde fica o pivô da peça no quadro da parede
// (x ao longo dela, y para cima, px). Mapa: R = ao longo da parede, G = para cima, B = para dentro da sala.
uniform float relief_on = 0.0;
uniform sampler2D relief_normal : filter_linear, repeat_disable;
uniform vec2 relief_origin = vec2(0.0);
// Tamanho da arte na parede (px) e quantos px da textura cabem em 1 px da parede.
uniform vec2 art_size = vec2(256.0, 256.0);
uniform float art_scale = 1.0;
// Onde fica o pivô (ponto de giro) em relação ao centro da arte, em px.
uniform vec2 art_offset = vec2(0.0, 0.0);
// Giro no plano da parede, em radianos.
uniform float angle = 0.0;
// Distância da face até a parede e espessura da peça, em px (64 px = 1 U).
uniform float depth = 28.0;
uniform float thickness = 12.0;
// Quantas cópias da silhueta formam a lateral (4 a 8): o custo maior do shader.
// Vem de "relief_side_steps" do kit; é o primeiro corte numa placa fraca.
uniform int side_steps = 8;
// Para onde a normal da parede aponta, em px da parede por px de afastamento, e
// o desvio de paralaxe somado a ela.
uniform vec2 out_dir = vec2(-1.0, 0.7071);
uniform vec2 lean = vec2(0.0, 0.0);
// Direção de onde vem a luz principal, no plano da parede.
uniform vec2 light_dir = vec2(-0.6, -0.8);
uniform float shadow_reach = 0.9;
uniform float shadow_strength = 0.5;
uniform float shadow_soft = 7.0;
// Distância até a superfície em que a sombra cai, em px: a parede (negativo: usa
// depth) ou a parte de trás, quando esta peça fica sobre outra.
uniform float shadow_depth = -1.0;
// Só a sombra: o passe de sombras de um mecanismo de várias partes, desenhado
// antes delas para que a sombra de uma não caia por cima da vizinha.
uniform bool shadow_only = false;
uniform float axle_radius = 0.0;
uniform float hub_radius = 0.0;
uniform float flange_radius = 0.0;
uniform float brightness = 1.0;
uniform float spec_strength = 0.18;
uniform vec3 ink : source_color = vec3(0.043, 0.047, 0.086);
uniform vec3 metal_dark : source_color = vec3(0.42, 0.29, 0.118);
uniform vec3 metal : source_color = vec3(0.722, 0.525, 0.184);
uniform vec3 metal_light : source_color = vec3(0.949, 0.788, 0.298);
uniform vec3 side_color : source_color = vec3(0.227, 0.157, 0.063);
// Lanterna mais próxima: posição no plano da parede (px, relativa ao pivô),
// força (já com a tremulação) e alcance.
uniform vec3 lamp_color : source_color = vec3(1.0, 0.886, 0.659);
uniform vec2 lamp_pos = vec2(0.0, -400.0);
uniform float lamp_power = 0.0;
uniform float lamp_radius = 260.0;
// Engrenagem gerada (mode 1): raio até a ponta dos dentes, número de dentes,
// altura do dente, largura do aro, raios e largura do raio, em px.
uniform float gear_radius = 100.0;
uniform float gear_teeth = 16.0;
uniform float gear_tooth = 14.0;
uniform float gear_rim = 16.0;
uniform float gear_spokes = 6.0;
uniform float gear_spoke_width = 7.0;

// Lateral por material ([2] Artista Técnico, 30/11/2026; bloco "relief_sides" do
// kit, WallRelief.set_side). Faixa do Blender (tools/blender/engrenagens_relevo.py):
// x = volta da peça, y = da frente (0) para trás (1).
uniform sampler2D side_band : source_color, filter_linear, repeat_enable;
uniform bool use_band = false;
// Quantas vezes a faixa cabe numa volta (inteiro: sem emenda).
uniform float band_turns = 1.0;
// Brilho da cópia mais funda (1 = igual à da frente).
uniform float side_back_shade = 1.0;
// Quanto a luz principal clareia (ou escurece) a lateral virada para ela.
uniform float side_light = 0.0;
// Desfoque do mapa de normais ao ler a direção da borda na lateral.
uniform float side_normal_lod = 1.5;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

// Desfaz o giro: do plano da parede para o desenho da peça.
vec2 unspin(vec2 p) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
}

// Refaz o giro: do desenho da peça para o plano da parede.
vec2 respin(vec2 q) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c * q.x - s * q.y, s * q.x + c * q.y);
}

float gear_hub() {
	return max(hub_radius * 1.3, gear_radius * 0.25);
}

// Distância com sinal até a engrenagem gerada (negativa dentro do metal). Um
// dente aponta para a direita no ângulo 0, como na arte.
float gear_sd(vec2 q) {
	float r = length(q);
	float a = atan(q.y, q.x);
	float profile = smoothstep(-0.5, 0.5, cos(a * gear_teeth));
	float outer = r - (gear_radius - gear_tooth * (1.0 - profile));
	float ring_in = gear_radius - gear_tooth - gear_rim;
	float sector = TAU / gear_spokes;
	float folded = mod(a + sector * 0.5, sector) - sector * 0.5;
	float across = abs(r * sin(folded));
	float hole = max(max(gear_hub() - r, r - ring_in), gear_spoke_width - across);
	return max(outer, -hole);
}

float art_alpha(vec2 q, float lod) {
	vec2 uv = (q + art_offset) / art_size + 0.5;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return 0.0;
	}
	return textureLod(art, uv, lod).a;
}

// Distância com sinal até a peça, em px da parede (aproximada na textura: sai
// da alfa borrada pelos mipmaps). soft é a largura da transição.
float shape_sd(vec2 p, float soft) {
	vec2 q = unspin(p);
	if (mode == 1) {
		return gear_sd(q);
	}
	float lod = log2(max(soft * art_scale, 1.0));
	return (0.5 - art_alpha(q, lod)) * 2.0 * soft;
}

void over(inout vec3 under, inout float under_a, vec3 top, float top_a) {
	float out_a = top_a + under_a * (1.0 - top_a);
	if (out_a > 0.0001) {
		under = (top * top_a + under * under_a * (1.0 - top_a)) / out_a;
	}
	under_a = out_a;
}

float segment_sd(vec2 p, vec2 from, vec2 to) {
	vec2 along = to - from;
	float t = clamp(dot(p - from, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
	return length(p - from - along * t);
}

void fragment() {
	vec2 out_px = out_dir + lean;
	float face_at = depth;
	float back_at = max(depth - thickness, 0.0);
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	// 1. Sombra projetada na parede.
	float fall = shadow_depth >= 0.0 ? shadow_depth : depth;
	float soft = clamp(fall * 0.35, 1.5, shadow_soft);
	vec2 cast = -light_dir * fall * shadow_reach;
	float shade = 1.0 - smoothstep(-soft, soft, shape_sd(local - cast, soft));
	over(col, alpha, ink, shade * shadow_strength);

	if (!shadow_only) {
		// 2. Flange preso na parede, com sombra de contato, e o eixo.
		if (flange_radius > 0.0) {
			float d = length(local) - flange_radius;
			over(col, alpha, ink, (1.0 - smoothstep(-2.0, 9.0, d)) * 0.45);
			vec3 plate = mix(metal_dark, metal, 0.35 + 0.3 * dot(normalize(local + vec2(0.001)), light_dir));
			float bolt_sector = TAU / 4.0;
			float bolt_a = mod(atan(local.y, local.x) + bolt_sector * 0.5, bolt_sector) - bolt_sector * 0.5;
			vec2 bolt = vec2(length(local) * cos(bolt_a) - flange_radius * 0.72, length(local) * sin(bolt_a));
			plate = mix(plate, ink, 1.0 - smoothstep(2.0, 3.2, length(bolt)));
			plate = mix(plate, metal_light, 1.0 - smoothstep(0.8, 1.8, length(bolt)));
			plate = mix(plate, ink, smoothstep(-2.4, -0.8, d));
			over(col, alpha, plate, 1.0 - smoothstep(-1.0, 1.0, d));
		}
		if (axle_radius > 0.0) {
			vec2 tip = out_px * back_at;
			float t = clamp(dot(local, tip) / max(dot(tip, tip), 0.0001), 0.0, 1.0);
			vec2 off = local - tip * t;
			float d = length(off) - axle_radius;
			float lit = dot(normalize(off + vec2(0.0001)), light_dir);
			vec3 axle = mix(metal_dark * 0.55, metal, clamp(0.45 + 0.55 * lit, 0.0, 1.0));
			axle = mix(axle, ink, smoothstep(-2.2, -0.7, d));
			over(col, alpha, axle, 1.0 - smoothstep(-1.0, 1.0, d));
		}

		// 3. Laterais: a silhueta empilhada da parte de trás até a face.
		// Lateral por material ([2] Artista Técnico, 30/11/2026): a cópia mais à frente
		// que cobre o pixel dá a cor; mais escura quanto mais funda, cor da faixa
		// de latão do Blender (lida na volta da peça, gira junto) e luz pela
		// direção da borda, tirada do chanfro do mapa de normais.
		if (thickness > 0.5) {
			float side = 100000.0;
			float hit_t = 0.0;
			vec2 hit_p = local;
			// Limite fixo de 8 com saída antecipada: laço seguro no OpenGL ES 3.0.
			float steps = float(clamp(side_steps, 1, 8));
			// Distância entre duas cópias, em px da parede: serve para achar a
			// profundidade contínua entre elas (sem degraus de cor).
			float step_px = max(length(out_px) * (face_at - back_at) / steps, 0.5);
			float frac = 0.0;
			bool last_hit = false;
			for (int i = 0; i < 8; i++) {
				if (i >= side_steps) {
					break;
				}
				float t = float(i) / steps;
				vec2 p = local - out_px * mix(back_at, face_at, t);
				float d = shape_sd(p, 2.5);
				if (d < 0.0) {
					hit_t = t;
					hit_p = p;
					frac = 0.0;
				} else if (last_hit) {
					// Fora da cópia da frente por d px: quanto mais perto dela, mais
					// perto da profundidade dela.
					frac = 1.0 - clamp(d / step_px, 0.0, 1.0);
				}
				last_hit = d < 0.0;
				side = min(side, d * 0.6);
			}
			hit_t += frac / steps;
			vec3 side_col = side_color;
			vec2 q = unspin(hit_p);
			if (use_band) {
				float turn = atan(q.y, q.x) / TAU + 0.5;
				side_col = texture(side_band, vec2(turn * band_turns, 1.0 - hit_t)).rgb;
			}
			side_col *= mix(side_back_shade, 1.0, hit_t);
			if (mode == 0 && use_normal) {
				vec3 m = textureLod(art_normal, (q + art_offset) / art_size + 0.5, side_normal_lod).xyz * 2.0 - 1.0;
				vec2 rim = respin(vec2(m.x, -m.y));
				float rim_len = length(rim);
				if (rim_len > 0.02) {
					rim /= rim_len;
					float reach = smoothstep(0.02, 0.2, rim_len);
					side_col *= 1.0 + side_light * dot(rim, light_dir) * reach;
					vec2 to_lamp = lamp_pos - hit_p;
					float warm = lamp_power / (1.0 + dot(to_lamp, to_lamp) / (lamp_radius * lamp_radius));
					side_col += lamp_color * warm * 0.5 * max(dot(rim, normalize(to_lamp + vec2(0.0001))), 0.0) * reach;
				}
			}
			side_col = mix(side_col, ink, smoothstep(-2.2, -0.5, side));
			over(col, alpha, side_col, 1.0 - smoothstep(-1.0, 1.0, side));
		}

		// 4. A face.
		vec2 face = local - out_px * face_at;
		vec2 drawn = unspin(face);
		float face_sd = shape_sd(face, 1.5);
		float face_a = 1.0 - smoothstep(-1.0, 1.0, face_sd);
		vec3 base = metal;
		if (mode == 0) {
			vec2 uv = (drawn + art_offset) / art_size + 0.5;
			vec4 texel = vec4(0.0);
			if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
				texel = texture(art, uv);
			}
			base = texel.rgb;
			face_a = texel.a;
		}
		if (face_a > 0.002) {
			// Chanfro: a normal sai do mapa de normais, se houver, ou da borda da forma.
			vec2 normal = vec2(0.0);
			float edge = 0.0;
			if (mode == 0 && use_normal) {
				vec3 mapped = texture(art_normal, (drawn + art_offset) / art_size + 0.5).xyz * 2.0 - 1.0;
				normal = respin(vec2(mapped.x, -mapped.y));
				edge = clamp(length(normal) * 1.6, 0.0, 1.0);
				normal = edge > 0.01 ? normalize(normal) : vec2(0.0);
			} else {
				float reach = 3.0;
				vec2 grad = vec2(
						shape_sd(face + vec2(reach, 0.0), reach) - shape_sd(face - vec2(reach, 0.0), reach),
						shape_sd(face + vec2(0.0, reach), reach) - shape_sd(face - vec2(0.0, reach), reach));
				normal = length(grad) > 0.0001 ? normalize(grad) : vec2(0.0);
				float inside = clamp(-shape_sd(face, reach) / reach, 0.0, 1.0);
				edge = 1.0 - smoothstep(0.3, 1.0, inside);
				if (mode == 1) {
					edge = 1.0 - smoothstep(1.5, 6.5, -face_sd);
				}
			}
			vec3 bright = mode == 1 ? metal_light : clamp(base * 1.75 + 0.05, 0.0, 1.0);
			vec3 dark = mode == 1 ? metal_dark * 0.6 : base * 0.42;
			vec3 face_col = base;
			if (mode == 1) {
				// Detalhes que giram com a roda: filete gravado no aro e rebites.
				float r = length(drawn);
				float ring_mid = gear_radius - gear_tooth - gear_rim * 0.5;
				face_col = mix(face_col, metal_dark, (1.0 - smoothstep(0.5, 1.7, abs(r - ring_mid))) * 0.6);
				float sector = TAU / gear_spokes;
				float folded = mod(atan(drawn.y, drawn.x) + sector * 0.5, sector) - sector * 0.5;
				float rivet = length(vec2(r * cos(folded) - ring_mid, r * sin(folded)));
				face_col = mix(face_col, ink, 1.0 - smoothstep(2.6, 3.6, rivet));
				face_col = mix(face_col, metal_light, 1.0 - smoothstep(1.0, 2.0, rivet));
				float brushed = sin(atan(drawn.y, drawn.x) * 46.0 + r * 0.35);
				face_col *= 1.0 + 0.035 * brushed;
			}
			float lit = dot(normal, light_dir) * edge;
			face_col = mix(face_col, bright, clamp(lit, 0.0, 1.0) * 0.8);
			face_col = mix(face_col, dark, clamp(-lit, 0.0, 1.0) * 0.75);
			if (relief_on > 0.5 && mode == 0) {
				vec3 rt = texture(relief_normal, (drawn + art_offset) / art_size + 0.5).xyz * 2.0 - 1.0;
				vec3 rn = normalize(vec3(rt.xy, max(rt.z, 0.05)));
				// A face fica a "depth" px da parede; face tem y para baixo, o quadro da parede tem y para cima.
				face_col *= relief_factor(rn, vec3(relief_origin.x + face.x, relief_origin.y - face.y, depth));
			}
			// Reflexo em faixa, parado no espaço: os dentes passam por ele.
			float span = mode == 1 ? gear_radius : max(art_size.x, art_size.y) * 0.5;
			float across = (dot(face, light_dir) - span * 0.42) / (span * 0.2);
			face_col += bright * exp(-across * across) * spec_strength;
			// Luz quente da lanterna mais próxima.
			vec2 to_lamp = lamp_pos - face;
			float warm = lamp_power / (1.0 + dot(to_lamp, to_lamp) / (lamp_radius * lamp_radius));
			float facing = max(dot(normal, normalize(to_lamp + vec2(0.0001))), 0.0) * edge;
			face_col += lamp_color * warm * (0.12 + 0.55 * facing);
			if (mode == 1) {
				face_col = mix(face_col, ink, smoothstep(-2.3, -0.8, face_sd));
			}
			over(col, alpha, face_col, face_a);
		}

		// 5. Cubo: tampa do centro, um pouco à frente da face.
		if (hub_radius > 0.0) {
			float lift = 6.0;
			float body = segment_sd(local, out_px * face_at, out_px * (face_at + lift)) - hub_radius;
			vec3 body_col = mix(side_color, ink, smoothstep(-2.2, -0.6, body));
			over(col, alpha, body_col, 1.0 - smoothstep(-1.0, 1.0, body));
			vec2 cap = local - out_px * (face_at + lift);
			float cap_r = length(cap);
			float d = cap_r - hub_radius;
			float rim = smoothstep(hub_radius * 0.45, hub_radius, cap_r);
			float lit = dot(normalize(cap + vec2(0.0001)), light_dir) * rim;
			vec3 cap_col = metal;
			cap_col = mix(cap_col, metal_light, clamp(lit, 0.0, 1.0) * 0.85);
			cap_col = mix(cap_col, metal_dark * 0.6, clamp(-lit, 0.0, 1.0) * 0.75);
			vec2 to_lamp = lamp_pos - cap;
			cap_col += lamp_color * lamp_power * 0.14 / (1.0 + dot(to_lamp, to_lamp) / (lamp_radius * lamp_radius));
			float pin = cap_r - hub_radius * 0.34;
			cap_col = mix(cap_col, ink, 1.0 - smoothstep(0.0, 1.3, abs(pin)));
			cap_col = mix(cap_col, ink, smoothstep(-2.3, -0.8, d));
			over(col, alpha, cap_col, 1.0 - smoothstep(-1.0, 1.0, d));
		}
	}

	COLOR = vec4(col * brightness, alpha) * COLOR;
}
