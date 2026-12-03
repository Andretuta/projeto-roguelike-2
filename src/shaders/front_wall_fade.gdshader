shader_type canvas_item;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: 1 leitura de textura por pixel e um
// laço de até 8 elipses (contas, sem leitura). Com o relevo ligado nos pilares
// (relief_on, desligado por padrão): +1 leitura e até 8 voltas de contas.
//
// Paredes da frente cortadas (FrontWalls): o tampo e a massa da frente ficam
// opacos, menos onde cobrem o herói, um aviso, um inimigo ou um projétil. Cada
// buraco é uma elipse com o centro no mundo (xy, px) e os raios (zw, px); dentro
// dela a parede cai até min_alpha, com borda suave em "softness" do raio.
// Modelo provado: docs/architecture/img/adr-0002-interior-front_wall_fade.gdshader.
//
// Relevo de luz dos pilares (01/12/2026, [2] Programador Líder; relief_light.gdshaderinc): o material do
// HoleSet dos pilares pode ligar o mapa de normais do pilar (mode em pé: o pé do nó e o desvio local dão a
// posição do pixel no mundo; mapa R = direita, G = para cima, B = para a câmera). As paredes da frente
// (FrontWalls) não ligam: relief_on fica 0 e nada muda para elas.

#include "res://src/shaders/relief_light.gdshaderinc"

uniform int hole_count = 0;
uniform vec4 holes[8];
uniform float min_alpha = 0.22;
uniform float softness = 0.35;
uniform float relief_on = 0.0;
uniform sampler2D normal_tex : filter_linear;

varying vec2 world_pos;
varying vec2 local_px;
varying vec2 foot_px;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	local_px = VERTEX;
	foot_px = MODEL_MATRIX[3].xy;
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
	if (relief_on > 0.5) {
		vec3 t = texture(normal_tex, UV).rgb * 2.0 - 1.0;
		vec3 n = normalize(vec3(t.xy, max(t.z, 0.05)));
		COLOR.rgb *= relief_factor(n, vec3(foot_px.x + local_px.x, -local_px.y, foot_px.y * 2.0));
	}
}
