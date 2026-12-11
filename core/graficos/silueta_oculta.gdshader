// Pasada de silueta de SiluetaOculta: pinta un color plano donde el objeto no
// marcó el stencil (lo tapa otra cosa) y marca el píxel al pintarlo, así las
// partes que se solapan se pintan una sola vez y el tono es uniforme.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back;
stencil_mode read, write, compare_not_equal, 1;

// Color de la silueta; el alfa da su opacidad.
uniform vec4 color : source_color = vec4(1.0, 0.88, 0.55, 0.6);

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
