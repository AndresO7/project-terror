// Llama dibujada: lenguas con borde duro, en dos tonos. Se dibuja después del filtro de pantalla.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform float fuerza = 1.0;
global uniform float visor;       // lo que va después del filtro también tiene que verse verde

vec3 en_visor(vec3 c, float gana) {
	float n = 1.0 - exp(-dot(c, vec3(0.42, 0.44, 0.14)) * gana);
	return mix(c, vec3(0.62, 1.0, 0.64) * n * 0.55 + vec3(0.01, 0.03, 0.015), visor);
}


float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float r(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }

void vertex() {
	mat4 m = MODELVIEW_MATRIX;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 der = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 w = MODEL_MATRIX[3].xyz + der * VERTEX.x * s.x + vec3(0, 1, 0) * VERTEX.y * s.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 1.7;
	float n = r(vec2(u.x * 3.0, u.y * 2.6 - t * 1.6)) * 0.65 + r(vec2(u.x * 7.0 + 4.0, u.y * 5.0 - t * 2.6)) * 0.35;
	u.x += (n - 0.5) * 0.55 * u.y;
	float lengua = 0.5 + 0.5 * cos(u.x * 7.5 + sin(t * 0.8) * 0.8);
	float alto = (0.95 - u.x * u.x * 1.5) * (0.55 + 0.45 * lengua) * (0.72 + 0.5 * n);
	float d = alto - u.y;
	float cuerpo = smoothstep(0.0, 0.05, d) * smoothstep(1.0, 0.8, abs(u.x)) * smoothstep(0.0, 0.10, u.y);
	float centro = smoothstep(0.22, 0.30, d);
	vec3 c = mix(vec3(0.86, 0.26, 0.05), vec3(0.95, 0.62, 0.20), centro);
	c = mix(c, vec3(0.93, 0.76, 0.42), smoothstep(0.45, 0.55, d));
	ALBEDO = en_visor(c * 0.80, 4.0);
	ALPHA = cuerpo * 0.92;
}
