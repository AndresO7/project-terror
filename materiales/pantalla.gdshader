// La imagen de consola: película desteñida, 15 bits de color con tramado y párpados.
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

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float bayer(ivec2 p) {
	const int M[16] = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 };
	return (float(M[(p.y & 3) * 4 + (p.x & 3)]) + 0.5) / 16.0 - 0.5;
}

void fragment() {
	vec3 c = textureLod(pantalla, SCREEN_UV, 0.0).rgb;
	// película: compresión suave, negros levantados, poca saturación
	c = 1.0 - exp(-c * exposicion * 1.35);
	float L = dot(c, vec3(0.30, 0.56, 0.14));
	c = mix(vec3(L), c, saturacion * (1.0 - smoothstep(0.0, 0.45, apaga)));
	c *= mix(mix(tinte_sombra * 1.9, tinte_luz, smoothstep(0.02, 0.45, L)), vec3(0.9), smoothstep(0.0, 0.45, apaga));
	c *= 1.0 - smoothstep(0.35, 1.0, apaga);
	c = (c + vec3(0.0028, 0.0034, 0.0048)) * brillo;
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
