// Suelo: hojarasca, musgo y tierra pisada según el color por vértice (r musgo, g camino, b humedad).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D suelo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D suelo_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D musgo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D musgo_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grano : filter_linear_mipmap, repeat_enable;
uniform vec3 camino : source_color = vec3(0.42, 0.34, 0.25);
uniform float tam = 1.7;
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 uv = w.xz / tam;
	vec3 g = texture(grano, w.xz * 0.21).rgb;
	vec3 g2 = texture(grano, w.xz * 0.047).rgb;
	float m = smoothstep(0.38, 0.62, COLOR.r + (g.r - 0.5) * 0.55 + (g2.g - 0.5) * 0.25);
	float k = smoothstep(0.35, 0.65, COLOR.g + (g.g - 0.5) * 0.4);
	vec3 a = texture(suelo, uv).rgb * mix(0.72, 1.25, g2.r);
	a = mix(a, texture(musgo, uv * 1.9).rgb * mix(0.75, 1.2, g.b), m);
	a = mix(a, camino * mix(0.7, 1.15, g.r) * mix(0.85, 1.1, texture(grano, w.xz * 1.7).g), k);
	a *= mix(1.0, 0.50, COLOR.b);      // al fondo de una hondonada le llega menos cielo
	ALBEDO = a;
	NORMAL_MAP = mix(mix(texture(suelo_n, uv).rgb, texture(musgo_n, uv * 1.9).rgb, m), vec3(0.5, 0.5, 1.0), k * 0.75);
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = mix(1.0, 0.98, COLOR.b);
	SPECULAR = 0.1;
}
