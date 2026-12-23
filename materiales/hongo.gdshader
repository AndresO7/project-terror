// El único blanco puro del juego. Se dibuja en la pasada transparente, después del filtro de pantalla.
shader_type spatial;
render_mode depth_draw_always, cull_back, specular_schlick_ggx;

uniform float brillo_minimo = 0.055;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float pureza = 0.28;        // cuánto lo tiñe el color de la luz (los comunes, del todo)
uniform float tope = 10.0;          // los comunes nunca llegan a blanco, ni pegados a una lámpara
uniform float ganancia = 1.0;       // baja de día para que el blanco no se queme
uniform float parpado : hint_range(0.0, 1.0) = 0.0;

varying vec3 col;

void vertex() {
	col = COLOR.rgb;
}

void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float orilla = smoothstep(0.10, 0.42, f);
	ALBEDO = tinte * mix(vec3(1.0), col, 0.92) * mix(0.12, 1.0, orilla);
	ROUGHNESS = 0.45;
	SPECULAR = 0.35;
	EMISSION = tinte * col * brillo_minimo * mix(0.1, 1.0, orilla) * (1.0 - parpado);
	ALPHA = 1.0;
}

void light() {
	float n = clamp(dot(NORMAL, LIGHT) * 0.62 + 0.38, 0.0, 1.0);
	vec3 luz = mix(vec3(max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b))), LIGHT_COLOR, pureza);     // una luz naranja no los vuelve naranjas
	DIFFUSE_LIGHT += n * ATTENUATION * luz * 0.9 * ganancia;
	float alto = max(DIFFUSE_LIGHT.r, max(DIFFUSE_LIGHT.g, DIFFUSE_LIGHT.b));
	DIFFUSE_LIGHT = mix(min(DIFFUSE_LIGHT, vec3(tope)), DIFFUSE_LIGHT * min(1.0, tope / max(alto, 0.001)), 0.35);   // entre cortar parejo y respetar el color
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), 40.0) * ATTENUATION * LIGHT_COLOR * 0.05 * ganancia * SPECULAR_AMOUNT;
}
