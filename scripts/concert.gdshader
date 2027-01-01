shader_type canvas_item;
render_mode unshaded;
uniform sampler2D band : source_color, filter_linear, repeat_disable;
uniform sampler2D bricks : source_color, filter_nearest, repeat_disable;
uniform sampler2D titles : source_color, filter_linear, repeat_disable;
uniform float beat;
uniform float section;
uniform float head;
uniform float word;
uniform float caption;
uniform float clearway;
uniform float kick;
uniform float scroll;
uniform bool red;
const vec3 C = vec3(.015,.73,.96);
const vec3 M = vec3(1.,.017,.48);
const vec3 Y = vec3(1.,.899,.015);
const vec3 K = vec3(.043,.024,.064);
const vec3 R = vec3(.93,.018,.105);
const vec3 W = vec3(1.,.995,.964);

float inside(vec2 u){
	return step(0.,min(u.x,u.y))*step(max(u.x,u.y),.9999);
}
vec2 rotate(vec2 p,float a){
	return vec2(p.x*cos(a)-p.y*sin(a),p.y*cos(a)+p.x*sin(a));
}
float mask(vec2 p, float id){
	vec2 u=p+vec2(.5);
	return inside(u)*texture(titles,vec2(u.x,(id+u.y)/16.)).a;
}
vec4 photo(vec2 u, float id){
	u+=vec2(.5);
	vec2 tile=vec2(mod(id,2.),floor(id*.5));
	vec4 pic=texture(band,(tile+.006+u*.988)*.5);
	pic.a*=inside(u);
	return pic;
}
vec3 silk(vec2 p, vec2 q, float id, float spread){
	vec3 col=vec3(1.);
	col*=mix(vec3(1.),Y,photo(q+vec2(-spread,.078),id).a);
	col*=mix(vec3(1.),C,photo(q+vec2(spread*.78,.109),id).a);
	col*=mix(vec3(1.),M,photo(q+vec2(spread*1.52,-.04),id).a);
	vec4 mono=photo(q,id);
	float screen=sin(3.1*p.x+1.5*p.y)*sin(3.1*p.y-1.5*p.x);
	float grey=clamp(mono.r*1.27-.057+screen*.17,0.,1.);
	return mix(col,mix(K,vec3(1.),grey)*mix(col,vec3(1.),.64),mono.a);
}
vec3 disc(vec2 p,float t){
	float r=length(p);
	float a=atan(p.y,p.x+.00001)+t;
	vec3 ink=mix(K,vec3(.23,.18,.27),step(.4,sin(r*185.))*.39+.55*pow(abs(sin(a*2.)),26.));
	if(r<.43) ink=mix(C,M,step(0.,cos(a*3.)));
	if(r<.26) ink=Y;
	if(r<.084) ink=W;
	return mix(ink,vec3(1.),smoothstep(.992,1.,r));
}
vec3 funk(vec2 p,float t,float pop){
	vec3 base=W;
	float act=mod(section,6.);
	float dots=step(length(fract(rotate(p,.6)/4.)-.5),.26);
	float bob=sin(t*1.57);
	float span=.19+.037*pop+.05*bob;
	vec2 hub=vec2(332.+18.*bob,156.+8.*sin(t*.78));
	vec2 q=(p-hub)/204.;
	float r=length(q);
	float rad=atan(q.y,q.x+.0001);
	// Screen-printed radial bursts, moving halftones and offset ink.
	if(act==0. || act==3.){
		base*=mix(vec3(1.),Y,step(r,.60+.035*pop));
		base*=mix(vec3(1.),M,step(length(q-vec2(.35,.03)),.46)*dots);
		base*=mix(vec3(1.),C,step(length(q+vec2(.47,.1)),.30)*dots);
	}else if(act==1. || act==4.){
		float f=fract((p.y+35.*sin(p.x*.014+t*.37)+29.*cos(p.x*.027-t*.22))*.006-.22);
		vec3 hue=f<.32?C:(f<.64?M:Y);
		base*=mix(vec3(1.),hue,step(f,.87)*(.23+.77*dots));
		base*=disc((p-vec2(355.,143.))/(115.+pop*6.),t*.52);
	}else{
		float ray=fract(rad*4.45+t*.058);
		float z=fract(r*4.-t*.17);
		base*=mix(vec3(1.),ray<.5?C:M,step(ray,.75)*step(r,.81)*(.18+.64*dots));
		base*=mix(vec3(1.),Y,step(z,.46)*step(r,.69));
	}
	if(mod(section,7.)==5.){
		// Record sleeves in the breaks.
		for(int j=0;j<3;j++){
			vec2 local=rotate(p-vec2(260.+float(j)*112.,109.+54.*float(j)+bob*14.),-.21);
			base*=disc(local/(75.+4.*pop),t*.72+float(j));
		}
	}else if(act==4.){
		for(int j=0;j<3;j++){
			vec2 pt=(p-vec2(90.+float(j)*163.,218.+13.*sin(t*1.57+float(j))))/161.;
			base*=silk(p,pt,mod(head+float(j),4.),.059);
		}
	}else{
		if(mod(section,5.)==2.){
			hub.x=322.+sin(t*.72)*21.;
			hub.y=144.;
		}
		float size=act==3.?265.:(act==1.?164.:214.);
		vec2 uv=(p-hub-vec2(0.,act==1.?47.:23.))/size;
		vec3 print_ink=silk(p,uv,head,span);
		base=mix(base*print_ink,print_ink,photo(uv,head).a);
	}
	return base;
}
vec3 stop_motion(vec2 p,float t,float pop){
	float act=mod(section,6.);
	float snap=floor(t*3.)/3.;
	float size=(act==1.?3.5:4.)+step(5.,act)*.5;
	vec2 cell=floor(p/size);
	vec2 center=vec2(81.+floor(4.*sin(snap*.64)),32.+floor(2.*cos(snap*.8)));
	vec2 q=cell-center;
	float radius=length(q);
	float theta=atan(q.y,q.x+.001);
	float z=cell.x+cell.y*.56+floor(scroll*.012);
	float shape=0.;
	if(act==0.) shape=step(radius,26.+floor(pop*2.));
	if(act==1.) shape=step(.51,fract((z+7.*sin(cell.y*.20+snap*.5))*.054));
	if(act==2.) shape=step(.56,fract((theta+sin(radius*.08-snap*.17)*.41)*2.5))*step(radius,49.);
	if(act==3.) shape=step(38.,cell.y+floor(13.*sin(z*.19+snap*.8)))+step(radius,27.);
	if(act==4.) shape=step(.57,fract(radius*.074-snap*.045));
	if(act==5.) shape=step(0.,cos(.29*z+snap*.5)*cos(.3*cell.y));
	vec3 hue=mix(W,R,min(1.,shape)*(.38+.62*smoothstep(29.,45.,radius)));
	float frame=mod(floor(beat*4.),8.);
	vec2 uv=(cell-(center+vec2(0.,3.))+.5)/64.+.5;
	vec4 art=texture(bricks,(vec2(frame,head)+uv)/vec2(8.,6.));
	float alpha=art.a*inside(uv);
	hue=mix(hue,art.rgb,alpha);
	// Light, recessed seams and extruded circular studs on the physical grid.
	vec2 stud=fract(p/size)-.5;
	float edge=max(abs(stud.x),abs(stud.y));
	float ring=length(stud);
	float shine=1.-.26*smoothstep(.399,.51,edge)-.11*step(ring,.36);
	shine+=.25*step(ring,.32)*(-stud.y-stud.x)*3.;
	float raised=max(alpha,step(.01,shape));
	return mix(W,hue*shine+.18*step(length(stud+vec2(.13)),.116),raised);
}
void fragment(){
	vec2 p=UV*vec2(480.,270.);
	float pop=.55*kick+.45*exp(-fract(beat)*6.);
	vec3 col;
	if(red) col=stop_motion(p,beat,pop);
	else col=funk(p,beat,pop);
	// Hand-set Japanese headlines in a second pass of displaced printing plates.
	float angle=mod(section,3.)==2.?-.064:.098;
	vec2 label=rotate(p-vec2(128.,92.+3.*sin(beat*.8)),angle)/vec2(242.,38.);
	vec2 delta=vec2(.022,.082)*(1.+pop*.71);
	if(!red){
		col*=mix(vec3(1.),C,mask(label-delta,word));
		col*=mix(vec3(1.),M,mask(label+delta,word));
		col*=mix(vec3(1.),Y,mask(label+vec2(.05,.01),word));
	}else {
		col=mix(col,W,.85*max(mask(label+delta,word),mask(label-delta,word)));
	}
	col=mix(col,K,mask(label,word));
	float line=mask(rotate(p-vec2(109.,57.),angle)/vec2(154.,18.),caption);
	col=mix(col,red?K:M,line);
	// A negative-space window opens on approach to a launch or split.
	col=mix(col,W,clearway*.76*smoothstep(70.,165.,p.y));
	float seam=min(mod(beat,16.),16.-mod(beat,16.));
	float edge=mod(beat+1.,16.)*306.-120.;
	if(seam<.99){
		float d=p.x+.32*p.y-edge;
		if(abs(d)<18.) col=red?R:(d<0.?C:M);
		if(abs(d)<6.) col=red?K:Y;
	}
	float noise=fract(sin(dot(floor(p*2.),vec2(117.12,53.79)))*32768.);
	COLOR=vec4(clamp(col+noise*.034-.017,0.,1.),1.);
}
