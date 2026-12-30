shader_type canvas_item;
// Lies over the finished picture: skin of the parchment, light that runs over the gold leaf, or the grain of a print.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 camera;
uniform bool print_look = false;
uniform vec3 gold : source_color = vec3(0.86, 0.65, 0.17);

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec2 at = UV * vec2(960.0, 540.0);
	vec2 w = at + camera + vec2(5000.0);
	float cloud = noise(w * 0.011) * 0.6 + noise(w * 0.03) * 0.4;
	float fibre = noise(w * vec2(0.9, 0.16)) * 0.5 + noise(w * 1.3) * 0.5;
	float edge = length((UV - 0.5) * vec2(1.0, 0.9));
	if (print_look) {
		float bare = smoothstep(0.72, 0.86, noise(w * 0.75) * 0.6 + noise(w * 0.21) * 0.4);
		float light = dot(c, vec3(0.3, 0.6, 0.1));
		c = mix(c, vec3(0.93, 0.89, 0.79), bare * 0.30 * (1.0 - light));
		c *= 1.0 - 0.10 * fibre * light;
	} else {
		float is_gold = smoothstep(0.17, 0.05, distance(c, gold));
		c *= mix(vec3(1.0), vec3(0.90, 0.82, 0.70), smoothstep(0.45, 0.85, cloud) * 0.7);
		c *= 1.03 - 0.10 * fibre;
		float leaf = noise(w * 0.22);
		float run = pow(0.5 + 0.5 * sin((at.x + at.y * 0.7 + camera.x * 1.5) * 0.018 + leaf * 1.5), 10.0);
		c += is_gold * (vec3(1.0, 0.92, 0.6) * run * 0.42 + (leaf - 0.5) * 0.14);
		c = mix(c, c * vec3(0.66, 0.50, 0.36), smoothstep(0.40, 0.72, edge));
	}
	COLOR = vec4(c, 1.0);
}
