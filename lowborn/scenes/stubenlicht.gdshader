shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 focus;
uniform float hand_light = 0.0;
uniform float table_light = 0.0;
uniform vec2 size_m;
uniform vec2 table;
uniform float night = 0.0;
uniform float cellar = 0.0;
uniform float floor_y = 0.0;
varying vec3 world;



float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}


void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 view = (VIEW_MATRIX * vec4(world - focus, 0.0)).xyz;
	float cut = length((view.xy - vec2(0.0,0.54)) * vec2(0.88,1.0));
	if (view.z > 1.2 && cut < 1.3 && world.y > focus.y + 0.17) discard;
	vec3 tint = COLOR.rgb;
	vec2 p = world.xz;
	float y = world.y - floor_y;
	vec2 lip = min(p,size_m-p);
	float distance_wall = min(lip.x,lip.y);
	float edge = smoothstep(-0.15,1.45,distance_wall);
	float dark = max(night,cellar);
	float join = hash(vec2(1.0,floor(p.y*3.0)));
	float line = p.y*3.0 + 0.035*noise(p*6.1);
	vec2 uv = vec2(p.x*3.1+y*4.0, line*9.0);
	float grain = noise(uv) * 0.21 + noise(uv*0.27) * 0.18 + hash(floor(p*46.0))*0.09;
	if (y<0.015) {
		float seam = fract(p.x*0.31+join);
		float light = smoothstep(0.0,0.04,fract(line));
		tint *= (0.7+grain)*(0.67+0.33*light)*(0.69+0.31*smoothstep(0.0,0.013,seam));
		if (seam<0.03 && abs(fract(line)-0.25)<0.054) tint*=0.52;
	} else {
		tint *= 0.82+grain*0.7;
	}
	vec2 lamp = table+vec2(-0.49,-0.26);
	float candle = 1.0-smoothstep(0.3,4.7,length(p-lamp));
	float flicker = 0.989+0.011*sin(TIME*6.0)+0.007*sin(TIME*15.0);
	vec3 ambient = mix(vec3(0.90,0.82,0.78),vec3(0.31,0.37,0.55),dark);
	vec2 window = p - vec2(size_m.x*0.68,0.0);
	float pane = window.x-window.y*0.32;
	float projection = smoothstep(0.0,0.12,abs(pane))*(1.0-smoothstep(1.08,1.31,abs(pane)));
	projection *= (1.0-smoothstep(2.4,4.9,window.y))*smoothstep(0.04,0.25,abs(window.y-1.6));
	vec3 light = ambient*(0.62+edge*0.38)+vec3(0.52,0.47,0.32)*projection*(1.0-dark);
	light += vec3(1.11,0.63,0.20)*candle*flicker*(0.34+0.58*dark);
	if (y<0.15) {
		vec2 foot = (p-focus.xz)*vec2(0.86,1.0);
		light *= 0.44+0.56*smoothstep(0.15,0.70,length(foot));
		light *= 0.49+0.51*smoothstep(0.0,0.65,length(max(abs(p-table)-vec2(0.64,0.4),vec2(0.0))));
	}
	light += vec3(1.0,0.64,0.25)*flicker*(hand_light*(1.0-smoothstep(0.1,4.0,length(p-focus.xz)))+table_light*(1.0-smoothstep(0.2,3.8,length(p-table))));
	tint *= light;
	if (COLOR.a<0.89) tint = mix(tint,vec3(1.0,0.72,0.33),0.84);
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
}
