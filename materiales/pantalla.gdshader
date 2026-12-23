// La imagen de consola: película desteñida, 15 bits de color con tramado y párpados.
// Con la cámara de video arriba es una cinta: líneas corridas, color que se derrama y, a oscuras, visor nocturno.
// Se dibuja dentro de la pasada 3D, que va a unas 480 líneas; los textos van encima, nítidos.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_nearest;
uniform float exposicion = 1.0;
uniform float brillo = 1.0;
uniform float niveles = 31.0;                       // 5 bits por color
uniform float tramado : hint_range(0.0, 1.0) = 1.0;
uniform float saturacion = 0.80;
uniform vec3 tinte_sombra : source_color = vec3(0.40, 0.45, 0.52);
uniform vec3 tinte_luz : source_color = vec3(1.0, 0.94, 0.81);
uniform float apaga : hint_range(0.0, 1.0) = 0.0;   // sin colores primero, sin luz después
uniform float parpado : hint_range(0.0, 1.0) = 0.0; // 0 abiertos, 1 cerrados
uniform float grano_ojo = 1.0;                       // lo que los ojos inventan en lo oscuro
uniform float video : hint_range(0.0, 1.0) = 0.0;    // mirando por la cámara
uniform float nocturna : hint_range(0.0, 1.0) = 0.0; // el visor ruso
uniform float falla : hint_range(0.0, 1.0) = 0.0;    // la cinta se arruga
uniform float aumento = 13.0;                         // cuánto amplifica el visor
uniform float pila = 1.0;                            // sin pila se ve menos, pero se ve

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float bayer(ivec2 p) {
	const int M[16] = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 };
	return (float(M[(p.y & 3) * 4 + (p.x & 3)]) + 0.5) / 16.0 - 0.5;
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float t24 = floor(TIME * 24.0);
	float fila = floor(FRAGCOORD.y);
	if (video > 0.0) {
		// la cinta: cada línea tiembla un poco, abajo se dobla, y cuando falla se va de lado
		float temblor = (azar(vec2(fila, t24)) - 0.5) * 1.2 * px.x;
		float cabezal = smoothstep(0.975, 1.0, uv.y + 0.004 * sin(TIME * 7.0)) * (azar(vec2(fila, t24 + 3.0)) - 0.2) * 14.0 * px.x;
		float banda = smoothstep(0.10, 0.0, abs(fract(uv.y * 0.9 - TIME * 0.31) - 0.5));
		float roto = falla * (banda * 0.09 + (azar(vec2(floor(fila / 5.0), t24)) - 0.5) * 0.05 * step(0.55, azar(vec2(floor(fila / 11.0), t24 + 9.0))));
		uv.x = clamp(uv.x + (temblor + cabezal + roto) * video, 0.001, 0.999);
	}
	vec3 c = textureLod(pantalla, uv, 0.0).rgb;
	if (video > 0.0) {       // el color llega tarde y se derrama a la derecha
		vec3 a = textureLod(pantalla, uv - vec2(2.0 * px.x, 0.0), 0.0).rgb;
		vec3 b = textureLod(pantalla, uv - vec2(4.0 * px.x, 0.0), 0.0).rgb;
		vec3 tarde = (c + a + b) / 3.0;
		float lc = dot(c, vec3(0.30, 0.56, 0.14));
		float lt = dot(tarde, vec3(0.30, 0.56, 0.14));
		vec3 cinta = max(tarde - lt + mix(lc, lt, 0.25), vec3(0.0));
		c = mix(c, cinta, video);
	}
	// película: compresión suave, negros levantados, poca saturación
	c = 1.0 - exp(-c * exposicion * 1.35);
	float L = dot(c, vec3(0.30, 0.56, 0.14));
	c = mix(vec3(L), c, saturacion * (1.0 - smoothstep(0.0, 0.45, apaga)));
	c *= mix(mix(tinte_sombra * 1.9, tinte_luz, smoothstep(0.02, 0.45, L)), vec3(0.9), smoothstep(0.0, 0.45, apaga));
	c *= 1.0 - smoothstep(0.35, 1.0, apaga);
	c = (c + vec3(0.0028, 0.0034, 0.0048)) * brillo;
	vec2 q = SCREEN_UV - 0.5;
	float orilla = dot(q * vec2(1.0, 0.85), q * vec2(1.0, 0.85));
	c *= 1.0 - 0.85 * smoothstep(0.10, 0.52, orilla) * (1.0 - nocturna);
	float r1 = azar(FRAGCOORD.xy + t24 * vec2(17.3, 9.1));
	float r2 = azar(floor(FRAGCOORD.xy / 2.0) + t24 * vec2(5.7, 23.9));
	float ruidito = (r1 * 0.6 + r2 * 0.4 - 0.5);
	c *= 1.0 + ruidito * 0.24 * grano_ojo * (1.0 - smoothstep(0.02, 0.30, L)) * (1.0 - nocturna);
	c += max(ruidito, 0.0) * 0.0035 * grano_ojo * vec3(0.8, 0.9, 1.1) * (1.0 - nocturna);
	if (nocturna > 0.0) {
		float ve = mix(0.20, 1.0, smoothstep(0.0, 0.12, pila));
		float n = 1.0 - exp(-dot(textureLod(pantalla, uv, 0.0).rgb, vec3(0.42, 0.44, 0.14)) * aumento * ve);
		n = max(n, dot(c, vec3(0.33)) * 0.5);
		n += ruidito * (0.16 + 0.20 * (1.0 - n)) + 0.018;
		n += (azar(vec2(fila, t24 * 1.7)) - 0.5) * 0.030;
		n *= 0.90 + 0.10 * sin(FRAGCOORD.y * 3.14159);
		n *= 1.0 - smoothstep(0.13, 0.27, dot(q * vec2(1.05, 0.80), q * vec2(1.05, 0.80)));      // el tubo
		n *= 1.0 - 0.35 * step(0.985, azar(vec2(t24, 4.0))) * (1.0 - pila);
		n = clamp(n, 0.0, 1.0);
		vec3 v = mix(vec3(0.010, 0.030, 0.016), vec3(0.42, 0.72, 0.40), pow(n, 1.55));
		c = mix(c, v, nocturna);
	} else if (video > 0.0) {
		c += ruidito * 0.018 * video;
		c *= 1.0 - 0.07 * video * step(0.5, fract(FRAGCOORD.y * 0.5));
	}
	if (falla > 0.0) {
		float raya = step(0.93 - 0.10 * falla, azar(vec2(fila, t24 + 1.0))) * step(0.35, azar(vec2(floor(FRAGCOORD.x / 9.0), fila + t24)));
		c += raya * falla * vec3(0.30, 0.31, 0.26);
	}
	// nada es blanco puro salvo los hongos, que se dibujan después de este paso
	c = min(c, vec3(0.78, 0.73, 0.62));
	// 15 bits con tramado, en el espacio en que se ve
	vec3 g = pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
	g = floor(g * niveles + 0.5 + bayer(ivec2(FRAGCOORD.xy)) * tramado) / niveles;
	c = pow(max(g, vec3(0.0)), vec3(2.2));
	// párpados
	float py = abs(SCREEN_UV.y - 0.5) * 2.0 + 0.10 * cos((SCREEN_UV.x - 0.5) * 3.14159);
	float cierre = 1.12 * (1.0 - parpado);
	c *= 1.0 - smoothstep(cierre - 0.08, cierre + 0.001, py) * step(0.001, parpado);
	ALBEDO = c;
	ALPHA = 1.0;
}
