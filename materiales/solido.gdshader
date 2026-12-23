// Material común: color por vértice, textura opcional, estampado y tejido por triplanar en espacio del objeto.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;

global uniform vec2 inclina;
uniform float se_inclina = 0.0;    // los troncos: acompañan al follaje cuando el bosque se inclina
uniform vec3 tinte : source_color = vec3(1.0);
uniform sampler2D textura : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D patron : source_color, hint_default_transparent, filter_linear_mipmap, repeat_enable;
uniform float patron_tam = 0.26;
uniform float patron_fuerza = 0.0;
uniform sampler2D tejido : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float tejido_tam = 0.08;
uniform float tejido_fuerza = 0.0;
uniform sampler2D grano : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float grano_tam = 0.5;
uniform float grano_fuerza = 0.25;
uniform sampler2D musgo_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float musgo = 0.0;
uniform float rugosidad = 0.85;
uniform float especular = 0.25;
uniform vec3 emision : source_color = vec3(0.0);
uniform float emision_fuerza = 0.0;
uniform float emision_mapa = 0.0;   // 1: brilla según su propia textura (ventanas con luz adentro)
uniform float emision_grano = 0.0;  // brasas: grietas apagadas
uniform float respira = 0.0;       // amplitud en metros
uniform vec3 respira_centro = vec3(0.0);
uniform float respira_radio = 0.3;

uniform vec3 franja_color : source_color = vec3(0.6);
uniform float franja = 0.0;
uniform vec3 franja_a = vec3(0.0);     // centros en la coordenada 1 (pecho o gorro)
uniform vec3 franja_aw = vec3(-1.0);    // medio ancho de cada una
uniform vec2 franja_b = vec2(0.0);      // centros en la coordenada 2 (antebrazo)
uniform vec2 franja_bw = vec2(-1.0);
uniform float franja_luz = 2.0;

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
	if (respira > 0.0) {
		float w = exp(-pow(length(VERTEX - respira_centro) / respira_radio, 2.0));
		float t = sin(TIME * 1.35);
		VERTEX += NORMAL * respira * w * (t + 0.25 * sin(TIME * 2.7));
	}
	if (se_inclina > 0.5) {
		float y = max(VERTEX.y, 0.0);
		float cuanto = length(inclina);
		if (cuanto > 0.0001) {      // no se estira: gira desde la raíz, y arriba se dobla un poco más
			float ang = min(cuanto * (1.0 + 0.02 * y), 1.45);
			VERTEX += (vec4(inclina.x, 0.0, inclina.y, 0.0) * MODEL_MATRIX).xyz / (length(MODEL_MATRIX[1].xyz) * cuanto) * y * sin(ang);
			VERTEX.y -= y * (1.0 - cos(ang));
		}
	}
}

vec4 tri(sampler2D t, vec3 p, vec3 n, float tam) {
	vec3 b = pow(abs(n), vec3(8.0));
	b /= b.x + b.y + b.z;
	p /= tam;
	return texture(t, vec2(p.z * sign(n.x), -p.y)) * b.x
		+ texture(t, vec2(p.x, p.z)) * b.y
		+ texture(t, vec2(p.x * sign(n.z), -p.y)) * b.z;
}

vec4 tri_color(sampler2D t, vec3 p, vec3 n, float tam) {
	vec3 b = pow(abs(n), vec3(8.0));
	b /= b.x + b.y + b.z;
	p /= tam;
	return texture(t, vec2(p.z * sign(n.x), -p.y)) * b.x
		+ texture(t, vec2(p.x, p.z)) * b.y
		+ texture(t, vec2(p.x * sign(n.z), -p.y)) * b.z;
}

void fragment() {
	vec3 n = normalize(on);
	vec3 c = tinte * COLOR.rgb * texture(textura, UV).rgb;
	if (grano_fuerza > 0.0) {
		vec4 g = tri(grano, op, n, grano_tam);
		c *= 1.0 + (g.r * 0.65 + g.g * 0.35 - 0.5) * 2.0 * grano_fuerza;
	}
	if (tejido_fuerza > 0.0) {
		c *= mix(1.0, tri(tejido, op, n, tejido_tam).r * 1.18, tejido_fuerza);
	}
	if (franja > 0.0) {
		float s = abs(fract((op.x + op.z * 0.7) / 0.021) - 0.5) * 0.012 - 0.003;
		float d = 1.0;
		if (COLOR.a > 0.5) {
			for (int i = 0; i < 3; i++) d = min(d, abs(UV.x - franja_a[i] + s) - franja_aw[i]);
		} else {
			for (int i = 0; i < 2; i++) d = min(d, abs(1.0 - UV.y - franja_b[i] + s) - franja_bw[i]);
		}
		float aa = max(fwidth(op.y) + fwidth(op.x), 0.0006);
		vec3 f = franja_color * clamp(COLOR.r * franja_luz, 0.0, 1.0) * mix(1.0, tri(tejido, op, n, tejido_tam).r * 1.18, tejido_fuerza);
		c = mix(c, f, (1.0 - smoothstep(-aa, aa, d)) * franja);
	}
	if (patron_fuerza > 0.0) {
		vec4 q = tri_color(patron, op, n, patron_tam);
		c = mix(c, q.rgb / max(q.a, 0.02) * (0.35 + 0.65 * smoothstep(0.0, 0.5, dot(COLOR.rgb * texture(textura, UV).rgb, vec3(0.6)))), smoothstep(0.25, 0.75, q.a) * patron_fuerza);
	}
	vec3 nm = NORMAL;      // el motor ya voltea la normal de las caras traseras
	if (musgo > 0.0) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nm, 0.0)).xyz);
		float m = smoothstep(0.35, 0.8, wn.y + (texture(grano, op.xz * 0.9).r - 0.5) * 0.9) * musgo;
		c = mix(c, texture(musgo_tex, op.xz * 0.9).rgb, m);
	}
	NORMAL = nm;
	ALBEDO = c;
	ROUGHNESS = rugosidad;
	SPECULAR = especular;
	EMISSION = emision * emision_fuerza * mix(vec3(1.0), texture(textura, UV).rgb, emision_mapa);
	if (emision_grano > 0.0) {
		float g = tri(grano, op, n, 0.16).r;
		float late = 0.85 + 0.15 * sin(TIME * 1.7 + op.x * 40.0);
		EMISSION *= mix(1.0, 0.06 + 1.9 * pow(smoothstep(0.40, 0.70, g), 1.5) * late, emision_grano);
	}
}
