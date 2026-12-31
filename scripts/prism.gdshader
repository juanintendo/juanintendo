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

uniform float route;
uniform float dusk;
uniform float progress;

float hash(vec2 v){
	vec3 z=fract(vec3(v.xyx)*vec3(.1031,.103,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}

float mist(vec2 v){
	vec2 i=floor(v);
	vec2 u=fract(v);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),
		mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),u.x),u.y);
}

// The two shorelines move at different speeds. Each horizontal band of water
// reflects a displaced strip of the sky rather than a solid gradient.
vec3 salt(vec2 p,float grain){
	float t=pulse*.52;
	float horizon=164.-drift.y*.14;
	float y=p.y-horizon;
	float x=p.x-278.-78.*cos(drift.x*.00062);
	float sy=y+47.+10.*sin(progress*22.);
	float r=length(vec2(x,sy));
	float glow=exp(-r*.009);
	vec3 upper=mix(vec3(.026,.015,.19),vec3(.23,.081,.235),dusk);
	vec3 lower=mix(vec3(.96,.2,.39),vec3(1.,.34,.056),dusk);
	vec3 fire=mix(vec3(.55,.35,.9),vec3(.99,.48,.083),dusk);
	vec3 sky=mix(upper,lower,smoothstep(-174.,-26.,y));
	float air=mist(vec2((p.x+drift.x*.011+t*3.)*.017,y*.14));
	float cloud=mist(vec2((p.x+drift.x*.023-t*5.)*.005,y*.069));
	sky*=.94+.14*air;
	sky+=glow*fire*.78+fire*.21*smoothstep(.57,.84,cloud+.21*air);
	sky+=vec3(1.,.64,.24)*exp(-abs(r-39.)*.065)*.36;
	vec3 sun=mix(vec3(.87,.97,1.),vec3(1.,.99,.65),dusk);
	sky=mix(sky,sun,1.-smoothstep(39.,40.,r));
	sky-=smoothstep(.72,.92,cloud+.19*air)*vec3(.085,.116,.14);
	if(y>0.){
		float row=floor(180.*log(1.+y*.032));
		float glitter=hash(vec2(row,floor(pulse*5.+row*.47)));
		float streak=mist(vec2((x+drift.x*.057)/(8.+.35*y)+t*.78,row));
		float lit=exp(-abs(x+(glitter-.5)*(28.+y*.68))/(16.+.39*y));
		sky=mix(vec3(.06,.018,.16),vec3(.48,.068,.018),dusk);
		sky+=fire*(.62*streak+.24*glitter)*exp(-y*.009);
		sky+=sun*lit*(.18+1.15*smoothstep(.28,.65,streak+.18*glitter));
	}
	for(int j=0;j<2;j++){
		float k=float(j);
		float u=p.x+drift.x*(.05+k*.104);
		float f=mist(vec2(u*.007,7.+k*3.));
		float g=mist(vec2(u*.037,k));
		float cliffs=pow(smoothstep(.25,.96,f),2.)*(25.+34.*g)+3.*g;
		float delta=y+cliffs-5.*k;
		if(delta>0. && y<1.+k*6.) sky=mix(vec3(.34,.051,.056),vec3(.11,.021,.063),k)+glow*fire*.22;
	}
	return sky*(.958+.075*grain);
}

vec3 flipper(vec2 p){
	float t=pulse*.47;
	float slide=drift.x*.017;
	vec2 h=p-vec2(310.+94.*sin(progress*25.),105.+29.*cos(progress*22.)-drift.y*.11);
	float k=sin(progress*19.);
	vec3 mint=vec3(.012,1.,.82);
	vec3 cherry=vec3(1.,.052,.39);
	vec3 hue=mix(mint,cherry,smoothstep(-.55,.55,k));
	vec3 accent=mix(cherry,vec3(1.,.67,.04),smoothstep(-.55,.55,k));
	float r=length(h);
	float angle=.32+.18*sin(progress*24.);
	vec2 q=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*h;
	vec3 result=vec3(.018,.014,.095)+grape*(.14+.14*sin(.02*p.x+.03*p.y+slide*.18));
	result+=hue*.27*exp(-abs(r-73.)*.023);
	float ring=length(q*vec2(1.,4.7));
	float radius=73.+kick*1.6;
	if(r<radius){
		float w=sqrt(max(0.,1.-pow(r/radius,2.)));
		float band=q.y+.19*q.x+sin(q.x*.026+t)*9.+w*20.;
		float stripe=fract(.05*band);
		float light=clamp(.24+.54*w-.0036*q.y-.004*q.x,0.,1.);
		result=mix(grape,hue,.54+.32*sin(band*.16))*light;
		result+=accent*.52*step(.79,stripe)*light;
		result*=.68+.32*smoothstep(.13,.41,length(fract(p*.32)-.5));
		result+=hue*pow(1.-w,2.);
	}
	if(q.y>0. || r>radius){
		result+=accent*(line(ring-105.,1.6)+line(ring-124.,2.8));
		result+=hue*.64*(line(ring-114.,3.)+line(ring-131.,.4));
	}
	// Leave the planet, cross the bonus tunnel, then enter a field of steel balls.
	float tube=smoothstep(.22,.28,progress)-smoothstep(.59,.66,progress);
	if(tube>.001){
		vec2 uv=(p-vec2(260.+58.*sin(t*.72),128.+22.*cos(t*.84)))/134.;
		float z=length(uv);
		float a=atan(uv.y,uv.x);
		float depth=log(z+.08)*2.65-slide*.14;
		vec2 cells=vec2(3.82*a+1.5*sin(depth*.45+t),depth*2.);
		float mark=checker(cells);
		vec3 tunnel=mix(black,grape*.38,mark)+accent*.52*line((fract(depth)-.51)*82.,.81);
		tunnel+=hue*.56*line((fract(cells.x*.25)-.5)*77.,1.);
		result=mix(result,tunnel*smoothstep(.08,.61,z),tube);
	}
	float bonus=smoothstep(.59,.67,progress);
	if(bonus>.001){
		vec2 uv=p+vec2(drift.x*.094,0.);
		vec2 ball=mod(uv+vec2(80.*floor(uv.y/119.),0.),vec2(160.,119.))-vec2(80.,59.);
		float b=length(ball);
		float rad=42.+5.*sin(t+floor(uv.x/160.));
		vec3 space=black+mix(grape,cherry,.5+.5*cos(p.x*.014+t))*.35;
		space+=hue*.25*exp(-abs(b-rad)*.18);
		if(b<rad){
			vec2 n=ball/rad;
			float w=sqrt(max(0.,1.-dot(n,n)));
			float band=sin(n.y*6.+n.x*1.7+w*2.7+.3*sin(t));
			space=mix(black,hue*.68,smoothstep(.34,.85,band));
			space+=accent*pow(1.-w,2.)+.82*vec3(1.)*line((band-.7)*26.,.82);
			space+=vec3(.92,.9,1.)*(1.-smoothstep(.11,.18,length(n-vec2(-.43,-.54))));
		}
		result=mix(result,space,bonus);
	}
	// Banks of luminous targets recede into the side of the pinball table.
	float run=p.x+drift.x*.23;
	float strip=p.y-210.+sin(run*.019)*14.;
	if(strip>0.){
		result=mix(black,grape*.48,checker(vec2(run*.053,strip*.056)));
		result+=accent*.75*line(strip-3.,1.);
		float lamp=length(vec2(mod(run,21.)-10.5,strip-12.));
		result+=hue*(1.-smoothstep(2.,4.,lamp))*(.5+.5*cos(floor(run/21.)+t*12.));
	}
	return result;
}

void fragment() {
	vec2 p=UV*vec2(480.,270.);
	float t=pulse*.45;
	float grain=fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	vec3 neon=mix(hot,ice,stage);
	if(route>1.5) neon=route<2.5?vec3(1.,.34,.058):vec3(.02,1.,.76);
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
	} else if(route>2.5){
		col=flipper(p);
	} else if(route>1.5){
		col=salt(p,grain);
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
