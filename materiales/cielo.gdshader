// Cielo pintado: degradado, dos capas de nubes, halo del sol, estrellas y la línea del bosque a lo lejos.
// Es una esfera pegada a la cámara y al fondo de la profundidad, así también sale en los reflejos.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled, fog_disabled, ambient_light_disabled;

uniform vec3 alto : source_color = vec3(0.2, 0.25, 0.35);
uniform vec3 bajo : source_color = vec3(0.6, 0.5, 0.4);
uniform vec3 nube : source_color = vec3(0.7, 0.6, 0.5);
uniform vec3 halo : source_color = vec3(0.0);
uniform vec3 sol = vec3(0.0, 1.0, 0.0);
uniform vec3 niebla : source_color = vec3(0.5);
uniform float nublado = 0.8;
uniform float estrellas = 0.0;
uniform float giro = 0.0;              // las estrellas dan la vuelta con el reloj; si el reloj se traba, ellas también
uniform float lejania = 0.78;          // cuánta niebla tapa el bosque del fondo
uniform sampler2D nubes : filter_linear_mipmap, repeat_enable;
uniform sampler2D bosque : filter_linear, repeat_enable;
varying vec3 d;

void vertex() {
	d = VERTEX;
	vec4 p = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION = vec4(p.xy, 0.00001 * p.w, p.w);
}

float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void fragment() {
	vec3 v = normalize(d);
	float h = max(v.y, 0.0);
	vec3 c = mix(bajo, alto, pow(smoothstep(0.0, 0.75, h), 0.62));
	float s = max(dot(v, normalize(sol)), 0.0);
	c += halo * (pow(s, 5.0) * 0.55 + pow(s, 60.0) * 0.9);
	if (estrellas > 0.0) {
		// alrededor del polo, a 45 grados sobre el norte
		vec3 eje = normalize(vec3(0.0, 1.0, -1.0));
		vec3 s_ = v * cos(giro) + cross(eje, v) * sin(giro) + eje * dot(eje, v) * (1.0 - cos(giro));
		vec2 q = vec2(atan(s_.x, s_.z) * 46.0 * sqrt(max(1.0 - s_.y * s_.y, 0.02)), asin(clamp(s_.y, -1.0, 1.0)) * 46.0);
		float e = azar(floor(q));
		vec2 f = fract(q) - 0.5;
		c += vec3(0.17, 0.19, 0.23) * step(0.955, e) * step(dot(f, f), 0.004 + 0.010 * fract(e * 91.0)) * estrellas * smoothstep(0.08, 0.35, h) * fract(e * 57.0);
	}
	// nubes en un techo plano: más juntas hacia el horizonte
	vec2 u = v.xz / (h + 0.16);
	float n1 = texture(nubes, u * 0.055 + vec2(TIME * 0.0006, 0.1)).r;
	float n2 = texture(nubes, u * 0.110 + vec2(0.3, TIME * 0.0010)).g;
	float n = clamp((n1 * 0.85 + n2 * 0.5) * nublado * 1.35, 0.0, 1.0) * smoothstep(0.02, 0.20, h);
	vec3 cn = mix(nube * 0.62, nube, smoothstep(0.1, 0.8, n1 - n2 * 0.4)) + halo * pow(s, 4.0) * 0.45;
	c = mix(c, cn, smoothstep(0.18, 0.85, n) * 0.85);
	// bosque del fondo: dos hileras
	float a = atan(v.x, v.z) / TAU;
	float e = v.y / max(length(v.xz), 0.001);
	for (int i = 0; i < 2 && lejania < 2.0; i++) {
		float alt = (i == 0) ? 0.30 : 0.20;
		vec4 t = texture(bosque, vec2(a * (i == 0 ? 4.0 : 5.0) + float(i) * 0.37, 1.0 - clamp((e + 0.05) / alt, 0.0, 1.0)));
		float l = lejania - float(i) * 0.12 - (1.0 - t.r) * 0.10;
		c = mix(c, mix(alto * 0.10 + niebla * 0.05, niebla, clamp(l, 0.0, 1.0)), step(0.5, t.a) * step(e, alt - 0.055));
	}
	c = mix(c, niebla, smoothstep(0.03, -0.02, v.y));
	// el filtro de consola (pantalla.gdshader) tiñe y aplasta: aquí se le devuelve casi todo lo que va a quitar
	const vec3 G = vec3(0.30, 0.56, 0.14);
	vec3 q = c;
	for (int i = 0; i < 3; i++) {
		vec3 tinte = mix(vec3(0.253, 0.325, 0.431), vec3(1.0, 0.872, 0.620), smoothstep(0.02, 0.45, dot(q, G)));
		q = mix(q, c / tinte, 0.7);
	}
	q = mix(c, q, 0.80);
	q = max(mix(vec3(dot(q, G)), q, 1.18), vec3(0.0));
	ALBEDO = -log(1.0 - min(q, vec3(0.92))) / 1.35;
}
