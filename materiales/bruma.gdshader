// Banco de niebla: un plano que mira a la cámara, con ruido que corre y orillas blandas.
// Va después del filtro de pantalla, por eso repite su película.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

global uniform float visor;       // lo que va después del filtro también tiene que verse verde

vec3 en_visor(vec3 c, float gana) {
	float n = 1.0 - exp(-dot(c, vec3(0.42, 0.44, 0.14)) * gana);
	return mix(c, vec3(0.62, 1.0, 0.64) * n * 0.55 + vec3(0.01, 0.03, 0.015), visor);
}

uniform vec3 color : source_color = vec3(0.5);
uniform float fuerza = 0.4;
uniform sampler2D nubes : filter_linear_mipmap, repeat_enable;
varying float lejos;
varying float azar;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 der = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	azar = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5);
	vec3 w = o + der * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	lejos = distance(o.xz, INV_VIEW_MATRIX[3].xz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec2 u = UV;
	float n = texture(nubes, vec2(u.x * 0.55 + azar + TIME * 0.004 * (azar - 0.35), u.y * 0.30 + azar * 3.7)).r;
	n = 0.45 * n + 0.55 * texture(nubes, vec2(u.x * 0.9 - TIME * 0.006 + azar * 5.0, u.y * 0.5)).g + 0.25;
	float b = smoothstep(0.0, 0.32, u.x) * smoothstep(1.0, 0.68, u.x) * smoothstep(0.0, 0.55, u.y) * smoothstep(1.0, 0.72, u.y);
	vec3 c = 1.0 - exp(-color * 1.35);
	float L = dot(c, vec3(0.30, 0.56, 0.14));
	ALBEDO = en_visor(min(mix(vec3(L), c, 0.80), vec3(0.62, 0.58, 0.50)), 3.2);
	ALPHA = clamp(b * n * fuerza * smoothstep(3.5, 10.0, lejos), 0.0, 0.85);
}
