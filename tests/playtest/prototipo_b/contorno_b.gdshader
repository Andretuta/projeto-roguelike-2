// Contorno do protótipo B: casco invertido (só as faces de trás, empurradas pela
// normal), tinta #0B0C16. A largura é em unidades do modelo.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform float width = 0.01;
uniform vec3 ink : source_color = vec3(0.043, 0.047, 0.086);

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = ink;
}
