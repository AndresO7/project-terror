// Lago quieto: casi todo es reflejo; dos ruidos cruzados lo rizan apenas.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D grano : filter_linear_mipmap, repeat_enable;
uniform sampler2D reflejo : source_color, hint_default_black, filter_linear, repeat_disable;
uniform float hay_reflejo = 0.0;
uniform float gana = 1.0;            // un lago visto desde arriba, encendido
uniform vec3 destello : source_color = vec3(0.0);
uniform vec3 fondo : source_color = vec3(0.13, 0.17, 0.16);
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 a = texture(grano, w.xz * vec2(0.05, 0.16) + vec2(TIME * 0.006, TIME * 0.010)).rg - 0.5;
	vec2 b = texture(grano, w.xz * vec2(0.13, 0.41) - vec2(TIME * 0.009, TIME * 0.004)).gr - 0.5;
	vec2 onda = a + b * 0.6;
	float f = mix(0.38, 0.94, pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2)) * hay_reflejo;
	vec3 r = texture(reflejo, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + onda * vec2(0.012, 0.045)).rgb;
	ALBEDO = fondo * (1.0 - f) * (1.0 + onda.x * 0.8);
	EMISSION = r * f * gana * vec3(0.90, 0.94, 0.92) * (1.0 + onda.y * 0.35);
	EMISSION += destello * (0.8 + onda.y * 1.5);
	ROUGHNESS = 0.18;
	SPECULAR = 0.5;
}
