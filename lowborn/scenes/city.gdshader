shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 focus;
uniform float night = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Nur Geometrie vor der Figur aufschneiden. Boden und Decke bleiben getrennt.
	vec3 view = (VIEW_MATRIX * vec4(world - focus, 0.0)).xyz;
	float cut = length((view.xy - vec2(0.0,0.54)) * vec2(0.88,1.0));
	if (view.z > 1.58 && cut < 1.27 && world.y > focus.y + 0.25) { discard; }
	vec3 tint = COLOR.rgb;
	vec2 uv = world.xz;
	if (COLOR.a < 0.25) {
		// Gebrochenes Pflaster und versetzte Dachschindeln im Rohbau.
		if (COLOR.a > 0.15) { uv.y += 0.78 * world.y; }
		uv *= vec2(1.48,2.38);
		uv.x += 0.5*mod(floor(uv.y),2.0);
		float grain = fract(52.982 * fract(dot(floor(uv),vec2(0.0671,0.00584))));
		tint *= 0.93 + 0.12 * grain;
		if (min(fract(uv.x),fract(uv.y))<0.043) { tint *= 0.86; }
	}
	if (COLOR.a > 0.95 || COLOR.a < 0.25) {
		vec2 foot = (world.xz - focus.xz) * vec2(0.8,1.0);
		if (world.y < focus.y + 0.08) { tint *= mix(0.53,1.0,smoothstep(0.18,0.74,length(foot))); }
		tint *= mix(vec3(1.0), vec3(0.39,0.47,0.66),night);
	} else {
		tint = mix(tint,vec3(1.0,0.69,0.26),night);
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
}
