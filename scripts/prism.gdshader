shader_type canvas_item;
render_mode unshaded;
uniform vec2 drift;
uniform float pulse;
uniform float kick;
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

// Five backdrops per route. Each wipe sweeps across the screen in track space.
vec3 act(float section,vec2 p,vec3 city){
	if(section<.5) return city;
	vec2 q=(p-vec2(295.,134.))/145.;
	float t=pulse*.32;
	float x=drift.x*.0012;
	float r=length(q);
	float a=atan(q.y,q.x);
	float dots=smoothstep(.15,.31,length(fract(p*.24)-.5));
	vec3 lime=vec3(.69,1.,.04);
	vec3 gold=vec3(1.,.43,.04);
	if(stage<.5){
		if(section<1.5){
			// A pop-art tunnel printed in lime and black.
			float f=fract(1.65*log(.15+r)+.18*sin(5.*a+t*2.)-x*.66);
			vec3 ink=mix(black,vec3(.081,.012,.16),dots);
			vec3 paint=mix(lime,vec3(.96,.82,.08),.5+.5*sin(a*2.+t));
			return mix(ink,paint*(.62+.23*dots),smoothstep(.76,.79,f))+hot*.84*line((f-.65)*95.,1.4);
		}
		if(section<2.5){
			// Melted candy, flowing across a dark sky.
			float w=q.y+.32*sin(q.x*2.7+t)+.24*sin(q.x*3.3+q.y*2.+x);
			float f=fract(w*1.27+.16*q.x+x*.34);
			vec3 c=black+grape*.18*(.5+.5*sin(w*19.));
			c+=hot*.94*line((f-.5)*95.,4.8);
			c+=ice*.82*line((f-.64)*95.,3.6);
			return c+gold*.94*line((f-.76)*95.,2.2);
		}
		if(section<3.5){
			// Solar eclipse through a screen of newsprint.
			float u=length(q*vec2(.73,1.))-.58;
			float crown=sin(a*23.+6.*sin(a*3.+t)+x)*.053;
			vec3 base=mix(vec3(.09,.01,.14),hot*.72+gold*.4,1.-smoothstep(.02,.85,u));
			base*=.6+.38*dots;
			base=mix(black,base,smoothstep(-.012,.013,u));
			return base+gold*.84*line(u*140.,2.)+gold*.73*line((u-.17+crown)*95.,.7);
		}
		float f=fract(.34*q.x+.52*q.y+.11*sin(6.*q.y+t*2.)+x*.56);
		float checks=checker(vec2(q.x*6.+sin(q.y*4.+t),q.y*5.+sin(q.x*4.+t)+x));
		vec3 c=mix(black,vec3(.41,.036,.47),checks);
		return mix(c,vec3(.96,.85,.66)*(.66+checks*.3),smoothstep(.78,.8,f));
	}
	if(section<1.5){
		// Spinning tape spools of a blue-print audio deck.
		float wave=abs(q.y-.28*sin(q.x*9.+t*7.)*sin(q.x*4.-x));
		float tick=step(.85,fract(q.x*14.+x));
		vec3 col=black+ice*.16*exp(-abs(q.y)*1.8);
		col+=ice*(.83*line(wave*145.,.6)+.34*tick*step(wave,.42));
		return col+grape*.76*line((wave-.14)*144.,.63);
	}
	if(section<2.5){
		float d=max(abs(q.x),abs(q.y))+.09*sin(4.*a+x);
		float f=fract(2.*log(.17+d)-t*1.47);
		vec3 ray=mix(grape,ice,.5+.5*cos(a*2.+t));
		return black+ray*(.16+.6*line((f-.45)*50.,1.3)+.19*step(.81,f))+hot*.53*line((f-.33)*85.,.3);
	}
	if(section<3.5){
		float e=sin(7.*a+sin(11.*r-t*2.)+x)+sin(q.x*6.+t);
		return mix(vec3(.025,.037,.14),ice*(.52+.33*dots),smoothstep(.14,.21,e))+grape*.76*line((e+.33)*20.,1.);
	}
	vec2 z=vec2(q.x+.12*sin(q.y*3.+t)+x*.6,q.y+.12*cos(q.x*4.-t));
	float shards=abs(fract(z.x*2.)-.5)+abs(fract(z.y*2.)-.5);
	vec3 c=mix(vec3(.04,.02,.17),grape*.88,smoothstep(.1,.89,shards));
	return c+ice*line((shards-.52)*49.,.72)+hot*.81*line((shards-.37)*49.,.44);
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
		float radius=length(h)-kick*2.;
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
		float progress=drift.x/mix(56960.,60160.,stage);
		float chapter=clamp(5.*progress-.125*UV.x+.064*UV.y+.037*sin(p.y*.067+t),0.,4.9);
		float u=fract(chapter);
		float id=floor(chapter);
		col=act(id,p,col);
		if(u>.82 && id<4.){
			col=mix(col,act(id+1.,p,col),smoothstep(.82,.995,u));
			col+=line((u-.914)*370.,1.2)*neon;
		}
		float afterglow=exp(-abs(r)*.116);
		col=mix(col,col*.74+neon*.16*afterglow,eclipse);
	}
	col+=kick*.092*neon*pow(abs(UV.y-.5)*2.,2.);
	float scan=.97+.03*sin(p.y*3.14159);
	COLOR=vec4(col*scan+vec3((grain-.5)*.032),1.);
}
