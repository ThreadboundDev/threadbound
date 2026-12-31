shader_type canvas_item;
render_mode unshaded;

uniform vec2 pivot;
uniform vec2 radius;
uniform float seconds;

varying vec2 local;

void vertex(){
	local = VERTEX/42.;
}

void fragment(){
	float r = length(local);
	float a = seconds*.65;
	vec2 spun = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*local;
	vec4 sigil = texture(TEXTURE,pivot+spun*radius);
	vec3 energy = vec3(0.);
	for(int i=0;i<3;i++){
		vec3 tint = i==0 ? vec3(.96,.14,.07) : (i==1 ? vec3(.06,.47,1.) : vec3(1.,.65,.06));
		float phase = float(i)*2.0944 - a;
		vec2 dir = vec2(cos(phase),sin(phase));
		energy += tint*.55*exp(-5.*length(local-dir*.63));
		for(int j=0;j<5;j++){
			float t = fract(seconds*.4+float(j)*.2+float(i)*.12);
			float theta = phase+3.2*t+float(j)*.18;
			vec2 point = vec2(cos(theta),sin(theta))*(.8+t*1.62);
			float d = length(local-point);
			energy += tint*(.28*exp(-9.*d)+1.-smoothstep(.012,.067,d))*sin(t*3.14159);
		}
	}
	float mask = 1.-smoothstep(.95,1.,r);
	float power = max(energy.r,max(energy.g,energy.b));
	COLOR = vec4(mix(energy/max(power,.001),sigil.rgb+energy,mask),max(mask,power));
}
