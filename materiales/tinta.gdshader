// Foto desteñida con las sombras dibujadas a tinta.
// La trama está anclada al mundo (no a la pantalla) para que no vibre al mover la cámara.
// Los materiales con rugosidad >= 0.97 (follaje, suelo) no llevan línea de contorno.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normales : hint_normal_roughness_texture, repeat_disable, filter_nearest;

uniform float exposicion = 1.0;
uniform float brillo = 1.0;
uniform float trama_fuerza : hint_range(0.0, 1.0) = 1.0;
uniform float periodo_px = 6.5;
uniform float linea_px = 1.35;
uniform float linea_fuerza : hint_range(0.0, 1.0) = 0.85;
uniform float saturacion = 0.72;
uniform vec3 tinte_sombra : source_color = vec3(0.36, 0.42, 0.47);
uniform vec3 tinte_luz : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 tinta_color : source_color = vec3(0.085, 0.075, 0.09);
uniform float parpado : hint_range(0.0, 1.0) = 0.0; // 0 abiertos, 1 cerrados

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 en_vista(vec2 uv, mat4 inv_proj) {
	float d = textureLod(profundidad, uv, 0.0).r;
	vec4 p = inv_proj * vec4(uv * 2.0 - 1.0, max(d, 1e-6), 1.0);
	return p.xyz / p.w;
}

// Una familia de líneas. u: coordenada en metros, wpp: metros por píxel sobre esa coordenada.
// cobertura: 0 nada, 1 todo tinta. Devuelve la fracción de tinta.
float lineas(float u, float wpp, float cobertura) {
	float deseado = periodo_px * wpp;
	float nivel = log2(deseado / 0.004);
	float n = floor(nivel);
	float f = nivel - n;
	float periodo = 0.004 * exp2(n);
	float x = u / periodo;
	float i = floor(x);
	float par = mod(i, 2.0);
	// al alejarse, las líneas impares adelgazan hasta desaparecer: no hay saltos
	float ancho = cobertura * mix(1.0, par > 0.5 ? max(0.0, 1.0 - 1.6 * f) : 1.0 + 0.8 * f, 1.0);
	float d = abs(fract(x) - 0.5) * 2.0;
	float aa = 2.0 * wpp / periodo;
	return smoothstep(-aa, aa, ancho - d) * step(0.004, cobertura);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float escala = VIEWPORT_SIZE.y / 1080.0;
	vec3 c = textureLod(pantalla, uv, 0.0).rgb;
	float dcrudo = textureLod(profundidad, uv, 0.0).r;
	vec3 pv = en_vista(uv, INV_PROJECTION_MATRIX);
	float dist = length(pv);
	vec3 pm = (INV_VIEW_MATRIX * vec4(pv, 1.0)).xyz;
	vec4 nr = textureLod(normales, uv, 0.0);
	vec3 nv = normalize(nr.xyz * 2.0 - 1.0);
	vec3 nm = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	bool cielo = dcrudo <= 1e-6;

	// --- película: compresión suave, negros levantados, poca saturación
	c = 1.0 - exp(-c * exposicion * 1.35);
	float L = dot(c, vec3(0.30, 0.56, 0.14));
	c = mix(vec3(L), c, saturacion);
	c *= mix(tinte_sombra * 1.9, tinte_luz, smoothstep(0.02, 0.45, L));

	c *= 0.93;      // el blanco puro queda reservado a los hongos, que se dibujan después

	// --- trama
	float oscuro = 1.0 - smoothstep(0.012, 0.30, sqrt(max(L, 0.0)) * 0.66);
	float tinta = 0.0;
	if (!cielo) {
		vec3 rayo = pm - CAMERA_POSITION_WORLD;
		rayo /= max(dist, 1e-4);
		vec3 a = abs(nm);
		vec2 q;
		vec3 e1, e2;
		if (a.y > a.x && a.y > a.z) { q = pm.xz; e1 = vec3(1,0,0); e2 = vec3(0,0,1); }
		else if (a.x > a.z) { q = pm.zy; e1 = vec3(0,0,1); e2 = vec3(0,1,0); }
		else { q = pm.xy; e1 = vec3(1,0,0); e2 = vec3(0,1,0); }
		float ang = 2.0 * dist * px.y / PROJECTION_MATRIX[1][1] * escala;
		vec3 dx = INV_VIEW_MATRIX[0].xyz, dy = INV_VIEW_MATRIX[1].xyz;
		float rn = dot(rayo, nm);
		rn = sign(rn) * max(abs(rn), 0.12);
		vec3 gx = (dx - rayo * dot(dx, nm) / rn) * ang;
		vec3 gy = (dy - rayo * dot(dy, nm) / rn) * ang;
		float gr = ang * 2.2;   // el temblor crece con la distancia, igual que la trama
		float tiembla = (ruido(q * 9.0) - 0.5) * (0.022 + gr * 2.0) + (ruido(q * 34.0 + 7.0) - 0.5) * (0.0045 + gr * 0.6);
		float pulso = mix(0.72, 1.22, ruido(q * 14.0 + 51.0));   // la pluma aprieta y afloja
		float gana[3] = {
			smoothstep(0.10, 0.75, oscuro) * 0.62,
			smoothstep(0.52, 0.95, oscuro) * 0.60,
			smoothstep(0.80, 1.0, oscuro) * 0.75 };
		float ang_l[3] = { 0.62, -0.75, 1.45 };
		for (int k = 0; k < 3; k++) {
			vec2 dir = vec2(cos(ang_l[k]), sin(ang_l[k]));
			vec3 dm = e1 * dir.x + e2 * dir.y;
			float wpp = max(length(vec2(dot(gx, dm), dot(gy, dm))), ang * 0.5);
			float t = lineas(dot(q, dir) + tiembla * (k == 1 ? -1.0 : 1.0), wpp, gana[k] * pulso);
			tinta = max(tinta, t);
		}
		tinta = max(tinta, smoothstep(0.93, 1.0, oscuro) * 0.85);
	} else {
		tinta = smoothstep(0.90, 1.0, oscuro) * 0.7;
	}

	// --- línea de contorno irregular, por saltos de profundidad y de normal
	float borde = 0.0;
	if (!cielo || true) {
		vec2 tem = (vec2(ruido(pm.xz * 18.0 + pm.y * 11.0), ruido(pm.zy * 18.0 + 31.0)) - 0.5) * 1.5;
		float r = linea_px * escala * mix(0.65, 1.35, ruido(pm.xz * 5.0 + pm.y * 7.0));
		vec2 o[4] = { vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1) };
		float dz = 0.0, dn = 0.0, liso = 1.0;
		float z0 = -pv.z;
		for (int i = 0; i < 4; i++) {
			vec2 u2 = uv + (o[i] * r + tem * 0.6 * escala) * px;
			vec3 p2 = en_vista(u2, INV_PROJECTION_MATRIX);
			vec4 n2 = textureLod(normales, u2, 0.0);
			float plano = abs(dot(p2 - pv, nv));
			dz = max(dz, plano / max(min(z0, -p2.z), 0.05));
			dn = max(dn, 1.0 - dot(nv, normalize(n2.xyz * 2.0 - 1.0)));
			liso = min(liso, n2.a);
		}
		liso = min(liso, nr.a);
		float dibuja = 1.0 - smoothstep(0.93, 0.965, liso);
		borde = max(smoothstep(0.020, 0.055, dz), smoothstep(0.35, 0.8, dn) * 0.8);
		borde *= dibuja * linea_fuerza * (1.0 - smoothstep(14.0, 45.0, z0));
	}

	// entre línea y línea queda el color, un poco levantado para compensar
	vec3 papel = c * (1.0 + 0.65 * oscuro) + vec3(0.0030, 0.0038, 0.0052) * brillo;
	vec3 fin = mix(papel, min(tinta_color * 0.35, papel), max(tinta * trama_fuerza, borde));
	fin *= brillo;
	// nada es blanco puro salvo los hongos, que se dibujan después de este paso
	fin = min(fin, vec3(0.80, 0.745, 0.63));
	// párpados
	float py = abs(uv.y - 0.5) * 2.0 + 0.10 * cos((uv.x - 0.5) * 3.14159);
	float cierre = 1.12 * (1.0 - parpado);
	fin *= 1.0 - smoothstep(cierre - 0.08, cierre + 0.001, py) * step(0.001, parpado);
	ALBEDO = fin;
	ALPHA = 1.0;
}
