// Carretera vieja y mojada: raya pintada gastada, huellas de llanta más lisas y charcos en los baches.
// UV.x: metros desde el eje; UV.y: metros a lo largo.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

global uniform float mojado;
uniform sampler2D asfalto : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grava : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grano : filter_linear_mipmap, repeat_enable;
uniform sampler2D reflejo : source_color, hint_default_black, filter_linear, repeat_disable;
uniform float hay_reflejo = 0.0;
uniform float medio = 2.7;
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 g = texture(grano, w.xz * 0.23).rgb;
	vec3 g2 = texture(grano, w.xz * 0.055).rgb;
	float x = UV.x, y = UV.y;
	vec3 a = texture(asfalto, vec2(x, y) / 3.2).rgb * mix(0.80, 1.18, g2.r);
	float huella = exp(-pow((abs(abs(x) - 1.35) - 0.72) / 0.26, 2.0));
	a *= 1.0 - 0.18 * huella;
	// pintura: doble amarilla al centro y crema en la orilla, comida por los años
	float come = smoothstep(0.36, 0.52, g.g * 0.7 + g2.b * 0.4);
	float am = step(abs(abs(x) - 0.11), 0.045) * come;
	float cr = step(abs(abs(x) - (medio - 0.32)), 0.05) * come;
	a = mix(a, vec3(0.42, 0.27, 0.055), am * 0.85);
	a = mix(a, vec3(0.40, 0.37, 0.29), cr * 0.75);
	// orilla rota contra la grava
	float orilla = smoothstep(medio - 0.10, medio + 0.02, abs(x) + (g.r - 0.5) * 0.45);
	a = mix(a, texture(grava, w.xz / 1.5).rgb * vec3(0.62, 0.60, 0.58), orilla);
	float ch = smoothstep(0.50, 0.555, g2.g * 0.62 + g.b * 0.18 + huella * 0.16 + orilla * 0.10) * step(0.05, mojado);
	float hum = mojado * (1.0 - orilla * 0.5);
	a *= mix(1.0, 0.55, hum);
	a = mix(a, a * 0.40, ch);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y);
	vec2 onda = (texture(grano, w.xz * 0.5 + TIME * 0.015).rg - 0.5) * 0.010;
	vec3 limpio = texture(reflejo, uv + onda).rgb;
	// en el asfalto mojado el reflejo se estira hacia abajo: cinco muestras a lo alto
	vec3 corrido = vec3(0.0);
	float tiembla = (texture(grano, w.xz * 1.9).r - 0.5) * 0.03;
	for (int i = 0; i < 5; i++) corrido += texture(reflejo, uv + vec2(tiembla * 0.4, (float(i) - 2.0) * 0.030 + tiembla)).rgb;
	corrido = min(corrido * 0.2, vec3(0.42, 0.39, 0.34));
	limpio = min(limpio, vec3(0.50, 0.46, 0.38));
	float lam = hum * mix(0.05, 0.62, f);
	float cuanto = mix(lam, mix(0.40, 0.96, f), ch) * hay_reflejo;
	ALBEDO = a * (1.0 - cuanto);
	EMISSION = mix(corrido, limpio, ch) * cuanto;
	ROUGHNESS = mix(mix(0.95, 0.42, hum), 0.10, ch);
	SPECULAR = mix(0.15, 0.55, max(hum * 0.8, ch));
}
