shader_type canvas_item;
render_mode unshaded;
uniform vec2 drift;
uniform float pulse;
uniform float stage;
uniform float eclipse;
uniform float cover;
const vec3 black = vec3(.032,.015,.086);
const vec3 hot = vec3(1.,.017,.371);
const vec3 lime = vec3(.895,.99,.042);
const vec3 ice = vec3(.015,.93,1.);
const vec3 cream = vec3(1.,.975,.86);

vec3 spectrum(float u){
	float x=fract(u);
	vec3 c = mix(hot,lime,smoothstep(.071,.087,x));
	c=mix(c,cream,smoothstep(.145,.168,x));
	c=mix(c,ice,smoothstep(.224,.244,x));
	c=mix(c,vec3(.32,.058,.99),smoothstep(.302,.318,x));
	return mix(black,c,smoothstep(.0,.017,x)*(1.-smoothstep(.384,.4,x)));
}
float grid(vec2 uv) {
	vec2 f=fract(uv*.5);
	return abs(step(.5,f.x)-step(.5,f.y));
}
void fragment(){
	vec2 p=UV*vec2(1.77778,1.);
	float t=pulse*.25;
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	vec3 col=black;
	if(cover>.5) {
		vec2 h=p-vec2(1.297,.349);
		float r=length(h);
		float angle=atan(h.y,h.x);
		float bend=sin(p.x*4.+p.y*6.+t)*.21+sin(p.x*6.-p.y*4.-t)*.19;
		float q=p.y*3.+p.x*1.3+bend;
		vec3 lines=spectrum(q+.25*sin(q*2.7+t)+t*.29);
		col=mix(black,lines,.9);
		col=mix(col,black,.55*(1.-smoothstep(.0,.94,p.x)));
		float rays=sin(angle*22.+r*16.-2.*t);
		vec3 burst = mix(lime,vec3(1.,.77,.035),smoothstep(-.04,.04,rays));
		float edge=r+.018*sin(angle*19.+t*.56);
		col=mix(col,black,1.-smoothstep(.383,.39,edge));
		col=mix(col,burst,1.-smoothstep(.364,.368,edge));
		float v=p.y+.065*sin(p.x*4.8-t)-.055*p.x;
		float c=grid(vec2(19.*p.x+sin(8.*p.y),v*23.));
		if(v>.54&&v<.725) col=mix(black,cream,c);
	} else {
		vec2 a=p+drift*vec2(.00039,.00072);
		vec2 hub=vec2(1.15+.36*sin(drift.x*.00059),.37+.102*sin(t));
		float r=length(p-hub);
		float angle=atan(p.y-hub.y,p.x-hub.x);
		float liquid=a.y+.146*sin(a.x*4.5-2.*a.y+t)+.055*sin(7.*a.x+5.*a.y-t);
		float v=liquid*2.98+.52*a.x+.24*sin(a.x*4.+liquid*5.+t);
		vec3 waves=spectrum(v+.5);
		float rib=sin(14.*angle+12.*r-t);
		vec3 glow=mix(vec3(.40,.004,.279),vec3(.035,.008,.179),smoothstep(.1,.83,r));
		if(stage<.5){
			col=glow+waves*.42;
			float line=sin(r*103.+sin(5.*angle+t)*.55);
			col=mix(col,hot,.3*smoothstep(.92,1.,line)*(1.-smoothstep(.29,.64,r)));
			col=mix(col,mix(lime,hot,smoothstep(.1,.6,p.y)),1.-smoothstep(.225,.229,r));
		}else{
			float flag=grid(vec2(a.x*10.+sin(a.y*10.+a.x*2.+t),liquid*11.-a.x*2.));
			col=mix(vec3(.029,.012,.102),vec3(.28,.11,.464),flag);
			col+=.34*spectrum(1.73*liquid-.1*a.x);
			col=mix(col,mix(ice,vec3(.54,.18,.89),smoothstep(-1.,1.,rib)),1.-smoothstep(.25,.26,r));
		}
		float ring=sin(34.*r+2.*sin(angle*3.+t)-3.*t);
		vec3 tunnel=mix(black,mix(ice,hot,.5+.48*sin(6.*r-t)),.12+.55*smoothstep(.64,.74,ring));
		tunnel+=mix(hot,ice,stage)*.46*max(0.,1.-r);
		col=mix(col,tunnel,eclipse);
		col*=1.-.6*smoothstep(.65,1.05,UV.y);
	}
	COLOR=vec4(col+vec3((grain-.5)*.043),1.);
}
