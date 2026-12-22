shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform vec3 focus;
uniform float hand_light = 0.0;
uniform vec3 eye_axis;
uniform sampler2D ground_mask : filter_linear, repeat_disable;
uniform float night = 0.0;
uniform float sunset = 0.0;
uniform vec3 lanterns[12];
uniform vec4 cuts;
uniform vec2 market;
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

float bond(vec2 p,float seam) {
	p.x+=floor(p.y)*0.5;
	vec2 id=floor(p);
	float n=hash(id);
	vec2 f=fract(p);
	vec2 side=min(f,1.0-f);
	float edge=smoothstep(0.0,seam,min(side.x,side.y));
	float lip=1.0-smoothstep(0.0,seam*1.6,min(f.y,1.0-f.x));
	return (0.83+0.29*n)*(0.65+0.35*edge+0.13*lip);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// In der Schattenkarte die Rückflächen um eine halbe Fugenbreite versetzen.
	if(dot(INV_VIEW_MATRIX[2].xyz,eye_axis)<0.9999){
		VERTEX -= INV_VIEW_MATRIX[2].xyz*0.082;
	}
}

void fragment() {
	vec3 eye=(VIEW_MATRIX * vec4(world-focus,0.0)).xyz;
	float id=abs(UV2.x);
	bool slice=id>0.5 && any(lessThan(abs(cuts-vec4(id)),vec4(0.2)));
	if ((slice && world.y>UV2.y && UV2.x>0.0) || (!slice && UV2.x<0.0)) { discard; }
	if(UV2.y < -800.0) {
		// Ein Torturm verschwindet bis auf den Sockel als Ganzes.
		vec2 delta=vec2(UV2.x-1000.0,-UV2.y-1000.0)-focus.xz;
		float dist=dot(delta,normalize(eye_axis.xz));
		float side=dot(delta,normalize(vec2(eye_axis.z,-eye_axis.x)));
		if(dist>0.0 && dist<18.5 && abs(side)<2.33){discard;}
	}
	float cut=length((eye.xy-vec2(0.0,0.72))*vec2(1.22,0.85));
	if(id>0.5 && !slice && eye.z>2.65){cut*=0.34;}
	// Die Krone vor der Figur weiträumig öffnen, damit der Boden sichtbar bleibt.
	if(COLOR.a>0.825 && COLOR.a<0.875 && eye.z>1.05){cut*=0.28;}
	if (eye.z>1.05 && cut<1.02 && world.y>focus.y+0.12) {
		if (cut<0.80 || hash(floor(FRAGCOORD.xy))>smoothstep(0.80,1.02,cut)) { discard; }
	}
	vec3 surf=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL=surf.z>0.0?surf:-surf;
	vec3 normal=abs((INV_VIEW_MATRIX * vec4(NORMAL,0.0)).xyz);
	vec2 plane=vec2(normal.x>normal.z?world.z:world.x,world.y);
	if(normal.y>0.75) { plane=world.xz; }
	vec3 tint=COLOR.rgb;
	float tag=COLOR.a;
	float grain=noise(plane*7.0);
	float fleck=hash(floor(plane*39.0));
	float cloud=noise(plane*0.41);
	float glow=0.0;
	if (tag<0.15) {
		vec2 soil=world.xz;
		vec3 mask=texture(ground_mask,(soil+vec2(24.25,28.25))/vec2(640.0,544.0)).rgb;
		float wide=noise(soil*0.17);
		float grass=smoothstep(0.45,0.74,wide+0.31*(cloud-0.5)+0.26*(grain-0.5));
		float square=1.0-smoothstep(8.0,15.0,length(soil-market)+2.3*cloud);
		float coverage=smoothstep(0.04,1.0,mask.r+0.48*(grain-0.44)+0.41*(cloud-0.5));
		float dirt=smoothstep(0.05,0.85,mask.g+0.21*(cloud-0.5));
		float patches=smoothstep(0.51,0.84,cloud+0.2*grain);
		vec3 earth=mix(vec3(0.48,0.38,0.29),vec3(0.30,0.35,0.17),grass*(1.0-dirt));
		earth*=0.71+0.29*cloud+0.29*grain;
		vec2 uv=soil*vec2(2.4,3.8);
		uv+=vec2(noise(soil*1.1),noise(soil*1.6))*0.49+grain*0.22;
		vec3 paving=vec3(0.55,0.48,0.409)*bond(uv,0.16)*(0.80+0.31*cloud);
		tint=mix(earth,paving,max(square,mix(0.31*patches+0.16*dirt,0.82+0.12*patches,coverage)));
		tint*=1.0-0.46*mask.b;
	} else if (tag<0.25) {
		tint*=bond(UV*vec2(3.1,2.88),0.14);
		tint*=0.68+0.31*fract(UV.y*2.88)+0.19*cloud;
	} else if (tag<0.35) {
		tint*=bond(plane*vec2(1.8,3.5)+grain*0.09,0.11)*(0.78+0.34*cloud);
	} else if (tag<0.45) {
		tint*=0.77+0.18*cloud+0.15*grain;
		tint*=mix(0.70,1.0,smoothstep(0.0,0.46,UV.y+grain*0.17));
	} else if (tag<0.55) {
		tint*=0.73+noise(UV*vec2(2,27))*0.37;
	} else if (tag<0.75) {
		float lit=step(0.65,tag);
		tint=mix(vec3(0.165,0.18,0.19),vec3(0.96,0.58,0.22),lit*(0.18+0.51*sunset+0.82*night));
		glow=lit*(0.23+0.29*sunset+0.72*night+0.024*sin(TIME*3.0+world.x));
	} else if (tag<0.825) {
		float wave=noise(vec2(world.x*1.44-TIME*0.67,world.z*8.6+sin(world.x+TIME)*0.6));
		tint=vec3(0.135,0.255,0.28)*(0.63+0.79*wave+0.22*cloud);
		tint+=smoothstep(0.778,0.94,wave)*vec3(0.19,0.21,0.19);
	} else if (tag<0.875) {
		tint*=0.68+noise(plane*4.68)*0.49+0.14*fleck;
	} else if(tag<0.925) {
		tint*=0.83+0.17*sin(plane.x*26.0+0.6*sin(TIME*1.7+world.y));
	}
	if(UV2.x<0.0){
		if(tag>0.94){
			vec2 f=UV*vec2(0.26,3.76);
			tint*=bond(f,0.13)*(0.58+0.21*grain+0.16*cloud);
		}
	}
	float warmth=hand_light*(1.0-smoothstep(0.15,4.0,length(world-focus-vec3(0,0.9,0))));
	if (night+sunset>0.02) {
		for(int j=0;j<12;j++){
			vec3 delta=lanterns[j]-world;
			float w=max(0.0,1.0-dot(delta,delta)/19.0);
			warmth+=w*w;
		}
	}
	float shadow=1.0;
	if(world.y<focus.y+0.14){shadow=mix(0.48,1.0,smoothstep(0.14,0.76,length((world-focus).xz)));}
	tint*=(0.92+0.078*fleck+0.07*grain)*shadow;
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
	vec3 indirect=mix(vec3(0.56,0.57,0.62),vec3(0.24,0.30,0.44),night);
	indirect+=vec3(1.15,0.55,0.17)*min(warmth,1.44)*(night+0.5*sunset);
	EMISSION=ALBEDO*(indirect+glow*vec3(1.10,0.84,0.38));
}

void light() {
	float slope=max(dot(NORMAL,LIGHT),0.0);
	vec3 sun=mix(vec3(0.69,0.60,0.47),vec3(0.94,0.51,0.23),sunset);
	sun=mix(sun,vec3(0.16,0.22,0.37),night);
	DIFFUSE_LIGHT+=sun*(0.18+0.86*slope)*ATTENUATION;
}
