// El hueco que deja un cuerpo dormido. Multiplica lo que ya está dibujado: oscurece y enfría, con la pared del hundido más negra.
shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled, cull_disabled;

uniform sampler2D forma : filter_linear, repeat_disable, hint_default_black;   // 0,5 es el borde; más claro, adentro
uniform sampler2D grano : filter_linear_mipmap, repeat_enable;
uniform float fuerza = 1.0;

void fragment() {
	float d = texture(forma, UV).r + (texture(grano, UV * vec2(3.0, 6.0)).r - 0.5) * 0.10;
	float dentro = smoothstep(0.44, 0.56, d);
	float pared = smoothstep(0.42, 0.52, d) * (1.0 - smoothstep(0.52, 0.80, d));
	float afuera = smoothstep(0.22, 0.46, d) * (1.0 - dentro);
	float g = texture(grano, UV * vec2(5.0, 10.0)).r;
	vec3 hondo = mix(vec3(0.30, 0.31, 0.36), vec3(0.42, 0.40, 0.40), g);
	vec3 c = mix(vec3(1.0), hondo, dentro);
	c *= 1.0 - 0.72 * pared;
	c *= 1.0 - 0.22 * afuera;
	ALBEDO = mix(vec3(1.0), c, fuerza);
}
