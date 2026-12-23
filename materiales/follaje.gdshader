// Follaje: recorte duro, dos caras, normal de volumen puesta en el modelo, luz que atraviesa y viento.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

global uniform float viento;
global uniform vec2 inclina;      // hacia dónde se inclina el bosque entero, en radianes (guiones/ambiente.gd)
global uniform float periodo;     // el sendero que se repite: cada copia de un árbol tiene el mismo tono
uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float mece = 0.05;
uniform float alto_mece = 1.0;
uniform float corte = 0.45;
uniform float deja_pasar = 0.55;
uniform float varia = 0.22;

varying float vario;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 casa = floor(mod(o.xz + 0.05, periodo) * 10.0) * 0.1;
	vario = fract(sin(dot(casa, vec2(12.98, 78.23))) * 43758.5);
	float h = clamp(VERTEX.y / alto_mece, 0.0, 1.5);
	float a = sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.27) + 0.4 * sin(TIME * 2.9 + w.x * 1.3);
	VERTEX.xz += vec2(a, 0.6 * a) * mece * h * viento;
	float y = max(VERTEX.y, 0.0);
	float cuanto = length(inclina);
	if (cuanto > 0.0001) {      // no se estira: gira desde la raíz, y arriba se dobla un poco más
		float ang = min(cuanto * (1.0 + 0.02 * y), 1.45);
		VERTEX += (vec4(inclina.x, 0.0, inclina.y, 0.0) * MODEL_MATRIX).xyz / (length(MODEL_MATRIX[1].xyz) * cuanto) * y * sin(ang);
		VERTEX.y -= y * (1.0 - cos(ang));
	}
}

void fragment() {
	vec4 t = texture(textura, UV);
	// los mipmaps se comen el alfa a lo lejos: se compensa
	ALPHA = t.a * (1.0 + clamp(length(VERTEX) - 5.0, 0.0, 40.0) * 0.022);
	ALPHA_SCISSOR_THRESHOLD = corte;
	vec3 c = t.rgb * tinte * COLOR.rgb * mix(1.0 - varia, 1.0 + varia, vario);
	ALBEDO = mix(c, c * vec3(1.16, 1.0, 0.80), fract(vario * 7.3) * 0.35);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;      // la misma normal por los dos lados: el árbol se ilumina como un volumen
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * deja_pasar;
}
