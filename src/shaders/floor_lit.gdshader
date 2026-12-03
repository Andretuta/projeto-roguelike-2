shader_type canvas_item;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: 1 leitura de textura a mais por
// pixel do piso (o mapa de luz). Com o relevo ligado (relief_on, desligado por
// padrão): +1 leitura (o mapa de normais) e até 8 voltas de contas.
//
// Piso com o mapa de luz da sala (RoomScenery, "Luz feita pelo código" no
// TIME.md): uma imagem pequena, 4 px por U, calculada em GDScript ao montar a
// sala. O rgb guarda a luz dividida por 2 (até 2x de claridade); o alfa guarda
// quanto daquela luz é de chama, que treme pelo uniform "flicker".
// Os polígonos do piso têm uv = chão x 64 px, então o ponto do chão (U) é
// UV / TEXTURE_PIXEL_SIZE / 64.
//
// Relevo de luz (01/12/2026, [2] Programador Líder; relief_light.gdshaderinc): com
// relief_on = 1 e o mapa de normais do tile em normal_tex, a luz das lanternas
// (e a do herói, se ligada) escorrega pelo relevo da pedra. Mapa do chão: R = +gx,
// G = -gy, B = para cima (convenção OpenGL, como o herói), mesmo UV da cor, sem mipmaps.

#include "res://src/shaders/relief_light.gdshaderinc"

uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec2 room_u = vec2(44.0, 30.0);
uniform float flicker = 0.0;
// Relevo: 0 = igual a antes.
uniform float relief_on = 0.0;
uniform sampler2D normal_tex : filter_linear, repeat_enable;

void fragment() {
	vec2 ground = UV / TEXTURE_PIXEL_SIZE / 64.0;
	vec4 lit = texture(light_map, ground / room_u);
	COLOR.rgb *= lit.rgb * 2.0 * (1.0 + flicker * lit.a);
	if (relief_on > 0.5) {
		vec3 t = texture(normal_tex, UV).rgb * 2.0 - 1.0;
		vec3 n = normalize(vec3(t.x, -t.y, max(t.z, 0.05)));
		COLOR.rgb *= relief_factor(n, vec3(ground * 64.0, 0.0));
	}
}
