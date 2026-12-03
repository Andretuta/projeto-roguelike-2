shader_type canvas_item;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: 1 leitura de textura a mais por pixel (o mapa de normais) e
// até 8 voltas de contas.
//
// Relevo de luz da parede e dos objetos em pé (01/12/2026, [2] Programador Líder; relief_light.gdshaderinc).
// A peça é desenhada como sempre (cor, vertex_colors, modulate); o mapa de normais só multiplica a cor por um
// fator perto de 1 (preso pelos tetos do kit). Só entra em peça que tem mapa: "_n_<tamanho>" ao lado da cor.
//   mode = 0 (parede): o nó mora no quadro da parede (x ao longo, y para cima); as luzes já vêm nesse
//     quadro. Mapa: R = ao longo da parede, G = para cima, B = para dentro da sala.
//   mode = 1 (em pé): o objeto é um cartaz de pé no chão, de frente para a câmera; a posição do pixel é a do
//     pé do nó (MODEL_MATRIX) mais o desvio local, em px do mundo; as luzes vêm em px do mundo (x, altura,
//     y x 2). Mapa: R = direita, G = para cima, B = para a câmera; mesmo pivô e tamanho da cor.

#include "res://src/shaders/relief_light.gdshaderinc"

// Com repeat: a parede em lajotas repete a textura (o mapa de normais acompanha o mesmo UV).
uniform sampler2D normal_tex : filter_linear, repeat_enable;
uniform float mode = 0.0;

varying vec2 local_px;
varying vec2 foot_px;

void vertex() {
	local_px = VERTEX;
	foot_px = MODEL_MATRIX[3].xy;
}

void fragment() {
	vec3 t = texture(normal_tex, UV).rgb * 2.0 - 1.0;
	vec3 n = normalize(vec3(t.xy, max(t.z, 0.05)));
	vec3 p = vec3(local_px.x, -local_px.y, 0.0);
	if (mode > 0.5) {
		p = vec3(foot_px.x + local_px.x, -local_px.y, foot_px.y * 2.0);
	}
	COLOR.rgb *= relief_factor(n, p);
}
