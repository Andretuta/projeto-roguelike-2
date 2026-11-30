shader_type canvas_item;
// Alvo: Compatibility (OpenGL ES 3.0). Custo: 1 leitura de textura a mais por
// pixel do piso (o mapa de luz).
//
// Piso com o mapa de luz da sala (RoomScenery, "Luz feita pelo código" no
// TIME.md): uma imagem pequena, 4 px por U, calculada em GDScript ao montar a
// sala. O rgb guarda a luz dividida por 2 (até 2x de claridade); o alfa guarda
// quanto daquela luz é de chama, que treme pelo uniform "flicker".
// Os polígonos do piso têm uv = chão x 64 px, então o ponto do chão (U) é
// UV / TEXTURE_PIXEL_SIZE / 64.

uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec2 room_u = vec2(44.0, 30.0);
uniform float flicker = 0.0;

void fragment() {
	vec2 ground = UV / TEXTURE_PIXEL_SIZE / 64.0;
	vec4 lit = texture(light_map, ground / room_u);
	COLOR.rgb *= lit.rgb * 2.0 * (1.0 + flicker * lit.a);
}
