shader_type canvas_item;
render_mode unshaded;
uniform vec2 drift;
uniform float pulse;
uniform float stage;
uniform float eclipse;
uniform float cover;

const vec3 black = vec3(.022,.011,.078);
const vec3 hot = vec3(1.,.029,.365);
const vec3 ice = vec3(.016,.86,1.);
const vec3 grape = vec3(.385,.111,1.);

float checker(vec2 uv) {
	vec2 f=fract(uv*.5);
	return abs(step(.5,f.x)-step(.5,f.y));
}

float line(float distance_from_line,float thickness) {
	return 1.-smoothstep(thickness,thickness+.9,abs(distance_from_line));
}

void fragment() {
	vec2 p=UV*vec2(480.,270.);
	float t=pulse*.45;
	float grain=fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	vec3 neon=mix(hot,ice,stage);
	vec3 col=black;
	if(cover>.5) {
		vec2 h=p-vec2(350.,96.);
		float r=length(h);
		float angle=atan(h.y,h.x);
		float rays=.5+.5*sin(angle*26.+r*.055-2.*t);
		col+=grape*(.04+.21*rays)*smoothstep(80.,290.,p.x);
		float v=p.y+13.*sin(p.x*.018-t)-.11*p.x;
		float ribbon=checker(vec2(.051*p.x+sin(.046*p.y),v*.067));
		if(v>117. && v<161.) col=mix(black,vec3(.36,.29,.57),ribbon);
		col+=neon*.49*exp(-abs(r-91.)*.082);
		col+=mix(ice,hot,stage)*(line(r-100.,.5)+line(r-104.,.12))*.65;
		vec3 disk=mix(neon,grape,clamp((h.y+75.)/150.,0.,1.));
		disk*=.8+.16*step(.18,fract((h.y+t*2.)/5.));
		col=mix(col,disk,1.-smoothstep(89.,90.,r));
		col+=line(r-90.,.65)*vec3(.96,.81,1.);
	} else {
		float horizon=202.-round(drift.y*.16);
		float d=p.y-horizon;
		vec2 hub=vec2(338.+28.*cos(drift.x*.0008),horizon-104.+4.*sin(t));
		vec2 h=p-hub;
		float radius=length(h);
		float rise=smoothstep(-192.,-25.,d);
		col+=mix(vec3(.25,.023,.47),vec3(.045,.1,.39),stage)*rise;
		col+=neon*.27*rise*rise;
		col+=neon*.55*exp(-abs(radius-53.)*.036);
		// Thin laser arcs run through the sky, well behind the solid rail.
		float x=p.x+drift.x*.049;
		float band=p.y-52.+.045*p.x+22.*sin(x*.012+t)+7.*sin(x*.036-t);
		float gap=abs(band);
		col+=mix(ice,hot,stage)*(.11*exp(-gap*.05)+.25*line(band,.11));
		col+=grape*(.57*line(band-4.,.27)+.49*line(band-8.,.14));
		float r=radius-54.;
		float arc=atan(h.y,h.x);
		float tail=mod(arc+t*.09,1.57);
		col+=neon*.38*line(r-7.,.1);
		col+=mix(ice,hot,stage)*line(r-13.,.32)*smoothstep(.85,1.5,tail);
		// A striped sunset on Oso Ácido and an annular eclipse on Boca Disco.
		float fade=clamp(.5+h.y/108.,0.,1.);
		vec3 sun=mix(vec3(1.,.91,.37),hot,smoothstep(.04,.77,fade));
		sun=mix(sun,grape,smoothstep(.74,1.,fade));
		float cut=smoothstep(.26,.9,fade)*.68;
		float shutter=smoothstep(cut,cut+.07,fract((h.y+54.)/6.));
		vec3 moon=black+grape*.18+ice*(.08+.83*exp(min(0.,r)*.135));
		moon+=mix(ice,grape,fade)*(.1+.26*fade)*checker(h*.11+vec2(t*.3,0.));
		col=mix(col,mix(sun,moon,stage),(1.-smoothstep(-.4,.4,r))*mix(shutter,1.,stage));
		col+=ice*stage*(.6*line(r+1.,1.)+.28*exp(-abs(r)*.28));
		if(d>0.){
			float z=1./(d+23.);
			float u=(p.x-240.)*z*.57+drift.x*.00083;
			float vertical=line((fract(u)-.5)/z,.15);
			float horizontal=line((fract(274.*z)-.5)/(274.*z*z),.15);
			col=black+grape*.23+neon*.37*exp(-d*.095);
			col+=mix(grape,neon,.37)*max(horizontal,vertical)*.58;
			col*=1.-.7*smoothstep(29.,74.,d);
		}
		float afterglow=exp(-abs(r)*.116);
		col=mix(col,col*.53+neon*.21*afterglow,eclipse);
	}
	float scan=.97+.03*sin(p.y*3.14159);
	COLOR=vec4(col*scan+vec3((grain-.5)*.032),1.);
}
