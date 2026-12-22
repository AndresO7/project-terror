// Suelo: hojarasca, musgo y tierra pisada según el color por vértice (r musgo, g camino, b hondura).
// El agua se junta en lo bajo: charcos que devuelven la imagen del reflejo plano (guiones/reflejo.gd).
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

global uniform float mojado;      // 0 seco, 1 recién llovido
uniform sampler2D suelo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D musgo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tierra : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grano : filter_linear_mipmap, repeat_enable;
uniform sampler2D reflejo : source_color, hint_default_black, filter_linear, repeat_disable;
uniform float hay_reflejo = 0.0;
uniform float tam = 1.8;
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 g = texture(grano, w.xz * 0.21).rgb;
	vec3 g2 = texture(grano, w.xz * 0.047).rgb;
	float m = smoothstep(0.40, 0.60, COLOR.r + (g.r - 0.5) * 0.55 + (g2.g - 0.5) * 0.25);
	float k = smoothstep(0.38, 0.62, COLOR.g + (g.g - 0.5) * 0.5);
	// dos escalas giradas para que la baldosa no se note
	vec2 uv = w.xz / tam;
	vec2 uv2 = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * w.xz / (tam * 1.37) + 0.37;
	vec3 a = mix(texture(suelo, uv).rgb, texture(suelo, uv2).rgb, smoothstep(0.42, 0.58, g2.b)) * mix(0.72, 1.22, g2.r);
	vec3 t = texture(tierra, w.xz / 1.6).rgb * mix(0.72, 1.12, g2.r);
	a = mix(a, texture(musgo, w.xz / 1.1).rgb * mix(0.75, 1.2, g.b), m);
	a = mix(a, t, k);
	a *= mix(1.0, 0.50, COLOR.b);      // al fondo de una hondonada le llega menos cielo
	// agua: solo en la tierra pisada, donde el pie hundió el suelo
	float llano = smoothstep(0.985, 0.998, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	float ch = smoothstep(0.50, 0.57, g2.g * 0.55 + g.r * 0.35 + COLOR.g * 0.22 - 0.05) * smoothstep(0.35, 0.8, COLOR.g) * llano * step(0.05, mojado);
	float hum = mojado * mix(0.45, 1.0, k);
	a *= mix(1.0, 0.62, hum);
	a = mix(a, a * 0.45, ch);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec2 onda = (texture(grano, w.xz * 0.6 + TIME * 0.02).rg - 0.5) * 0.012;
	vec3 r = texture(reflejo, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + onda).rgb;
	r = min(r * 0.85, vec3(0.36, 0.34, 0.31));      // un cielo claro en el charco no puede competir con los hongos
	float cuanto = ch * mix(0.30, 0.90, f) * hay_reflejo;
	ALBEDO = a * (1.0 - cuanto);
	EMISSION = r * cuanto;
	ROUGHNESS = mix(mix(1.0, 0.62, hum), 0.12, ch);
	SPECULAR = mix(0.12 + 0.2 * hum, 0.28, ch);
}
