shader_type canvas_item;
render_mode unshaded;
uniform int wallpaper = 0;
uniform bool launcher = true;
uniform bool night = false;
uniform vec2 extent = vec2(320.,600.);
uniform sampler2D campus : source_color, filter_linear;

void fragment() {
	vec2 p = UV;
	vec3 c = night ? vec3(.075,.085,.12) : vec3(.953,.958,.977);
	if (launcher) {
		if (wallpaper == 1) {
			float ratio = extent.x/extent.y;
			vec2 photo_uv = vec2(.49 + (p.x-.5)*ratio*.5625,p.y);
			c = texture(campus, photo_uv).rgb * mix(vec3(.57,.65,.78), vec3(.38,.46,.59), p.y);
		} else if (wallpaper == 2) {
			c = mix(vec3(.035,.04,.09),vec3(.22,.23,.37),(1.-smoothstep(.13,.9,length(p-vec2(.8,.36)))));
		} else if (wallpaper == 3) {
			float wave = .5+.5*cos(9.*p.y + 6.*p.x*p.x + 1.8*sin(p.x*5.));
			c = mix(vec3(.28,.12,.58),vec3(.17,.69,.74),wave);
			c += vec3(.42,.26,.45)*pow(wave,9.);
		} else {
			// Broad defocused pools of cornflower, lilac and apricot.
			c = mix(vec3(.21,.31,.57),vec3(.50,.57,.82),p.y);
			c = mix(c,vec3(.84,.57,.63),exp(-4.*dot(p-vec2(.98,.46),p-vec2(.98,.46))));
			c = mix(c,vec3(.43,.72,.78),exp(-5.*dot(p-vec2(.06,.96),p-vec2(.06,.96))));
			c += .045*sin(p.y*7.2+p.x*3.);
		}
	}
	float radius = 27.;
	vec2 d = abs((UV-.5)*extent) - extent*.5 + radius;
	float mask = 1.-smoothstep(-1.,.3,length(max(d,0.))+min(max(d.x,d.y),0.)-radius);
	COLOR = vec4(c,mask);
}
