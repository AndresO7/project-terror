// La línea del valle: millones de hongos vistos desde lejos. Va después del filtro, como los de cerca:
// es lo único de verdad blanco. La orilla se deshace en puntos.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, fog_disabled, shadows_disabled;

uniform sampler2D grano : filter_nearest_mipmap, repeat_enable;
uniform float luz : hint_range(0.0, 1.0) = 1.0;      // de noche no se ve
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float g = texture(grano, w.xz * 0.021).r * 0.6 + texture(grano, w.xz * 0.083).g * 0.4;
	float o = abs(UV.x - 0.5) * 2.0;
	if (o > 0.55 + g * 0.75) discard;
	ALBEDO = vec3(1.0, 0.995, 0.98) * mix(0.80, 1.0, smoothstep(0.35, 0.6, g)) * luz;
	ALPHA = 1.0;
}
