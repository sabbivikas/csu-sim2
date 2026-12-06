shader_type canvas_item;
uniform int style = 0;
uniform float exposure = 0.0;
float grain(vec2 p){
	return fract(sin(dot(mod(p,256.0),vec2(12.9898,78.233)))*4375.5453)-0.5;
}
void fragment(){
	vec2 uv = UV;
	if(style == 5) uv=(floor(uv*vec2(128.,96.))+.5)/vec2(128.,96.);
	vec3 c = texture(TEXTURE,uv).rgb;
	float n = grain(floor(UV*vec2(640.,480.))+exposure);
	if(style==0) c = c*1.12+vec3(.058,.045,.055)+n*.055;
	if(style==1) c = (c-.5)*1.09+.5+vec3(.005,.005,.04);
	if(style==2) c = mix(c,c*vec3(1.11,.88,1.03)+vec3(.06,.01,.045),.65);
	if(style==3) c = vec3(dot(c,vec3(.30,.59,.11))*1.10-.055+n*.052);
	if(style==4) c = c*vec3(1.09,.99,.85)+vec3(.045,.018,0.)+vec3(.65,.17,.02)*pow(1.-uv.x,6.)+n*.045;
	if(style==5) c = floor(c*18.)/18.*(.92+.08*step(.45,fract(uv.y*96.)));
	COLOR=vec4(clamp(c,0.,1.),1.);
}
