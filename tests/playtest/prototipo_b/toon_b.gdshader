// Protótipo do caminho B (3D ao vivo), só para registro ([2] Artista Técnico,
// 01/12/2026). Toon de 3 valores com borda dura (a mesma luz das tiras: claro
// quente de cima e da frente-esquerda, base, sombra azulada) mais as lanternas
// da sala: até 4 luzes, na mesma conta de "px" do actor_sprite.gdshader (x para a
// direita, y para cima, z para a câmera, relativo ao pé), que acendem uma faixa
// quente de borda dura onde a normal olha para elas.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform vec3 key_dir = vec3(-0.30, 0.85, 0.43);
uniform vec3 light_warm : source_color = vec3(1.0, 0.886, 0.659);
uniform vec3 shade_col = vec3(0.31, 0.35, 0.55);
uniform float px_unit = 0.01;
// o mesmo ambiente da sala que o actor_sprite.gdshader do herói recebe
uniform vec4 ambient : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform int light_count = 0;
uniform vec4 light_pos[4];
uniform vec4 light_col[4];

varying vec3 world_pos;
varying vec3 feet;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	feet = MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	vec3 n_view = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float d = dot(n_view, normalize(key_dir));
	vec3 c = d > 0.62 ? a * light_warm * 1.0 : (d > 0.12 ? a : a * shade_col);
	c *= mix(vec3(1.0), ambient.rgb, ambient.a);
	vec3 n_world = normalize((INV_VIEW_MATRIX * vec4(n_view, 0.0)).xyz);
	vec3 rel = (world_pos - feet) / px_unit;
	vec3 add = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		if (i >= light_count) break;
		vec3 l = normalize(light_pos[i].xyz - rel);
		float k = dot(n_world, l);
		add += k > 0.35 ? light_col[i].rgb * light_col[i].a : vec3(0.0);
	}
	ALBEDO = c + a * add * 0.9;
}
