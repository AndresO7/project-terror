// Ramas, helechos, hojas y pasto: recorte por alfa, dos caras, luz que atraviesa y viento.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, depth_prepass_alpha;

global uniform float viento;
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float mece = 0.05;
uniform float alto_mece = 1.0;
uniform float corte = 0.42;
uniform float deja_pasar = 0.55;

varying float vario;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vario = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.98, 78.23))) * 43758.5);
	float h = clamp(UV.y > 0.0 ? VERTEX.y / alto_mece : 0.0, 0.0, 1.5);
	float a = sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.27) + 0.4 * sin(TIME * 2.9 + w.x * 1.3);
	VERTEX.xz += vec2(a, 0.6 * a) * mece * h * viento;
}

void fragment() {
	vec4 t = texture(textura, UV);
	// los mipmaps se comen el alfa a lo lejos: se compensa
	ALPHA = t.a * (1.0 + max(0.0, length(VERTEX) - 6.0) * 0.03);
	ALPHA_SCISSOR_THRESHOLD = corte;
	ALBEDO = t.rgb * tinte * COLOR.rgb * mix(0.72, 1.22, vario);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * deja_pasar;
}
