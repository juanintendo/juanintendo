shader_type canvas_item;
render_mode unshaded;
uniform sampler2D band : source_color, filter_linear, repeat_disable;
uniform sampler2D bricks : source_color, filter_nearest, repeat_disable;
uniform sampler2D titles : source_color, filter_linear, repeat_disable;
uniform sampler2D props : source_color, filter_linear, repeat_disable;
uniform sampler2D dance : source_color, filter_linear, repeat_disable;
uniform sampler2D calls : filter_linear, repeat_disable;
uniform sampler2D blocks : filter_nearest, repeat_disable;
uniform float age;
uniform float height;
uniform float slope;
uniform float lyric;
uniform float shot;
uniform float sign_id;
uniform float approach;
uniform float wall;
uniform float braid;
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
vec3 cutout(vec2 uv, float id){
	vec2 index=vec2(mod(id,4.),floor(id*.25));
	vec2 st=(uv+.5)*.993+.003;
	if(id==6.) st.y=st.y*1.035-.035;
	if(id==2.) st.y*=.95;
	vec3 ink=texture(props,(index+st)*.25).rgb;
	return mix(vec3(1.),ink,inside(uv+.5));
}
vec3 montage(vec2 p,float t,float pop) {
	float snap=floor(t*5.)*.2;
	float swing=sin(snap*3.14159);
	float dots=step(length(fract(rotate(p,.6)/4.)-.5),.24);
	float arrive=1.-smoothstep(0.,.20,age);
	vec2 hub=vec2(340.+arrive*123.,143.+sin(snap*1.57)*6.);
	vec2 d=p-hub;
	float a=atan(d.y,d.x+.001);
	float radius=length(d);
	float outline=step(.73,fract(radius/14.-t*.5))*step(radius,132.);
	vec3 base=W;
	vec3 pic=vec3(1.);
	if(shot==5.){
		// Indexed stop motion with the chorus line a quarter beat behind.
		float i=floor((p.x+12.)/158.);
		float frame=mod(floor(t*4.)-abs(i-2.),8.);
		vec2 uv=(p-vec2(i*158.+68.,i==2.?141.:184.))/(i==2.?216.:144.)+.5;
		vec3 cel=texture(dance,(vec2(mod(frame,4.),floor(frame*.25))+.004+uv*.992)/vec2(4.,2.)).rgb;
		float ring=length(uv-.5);
		vec3 ink=i==0.?C:(i==1.?Y:M);
		base*=mix(vec3(1.),ink,step(ring,.48+.04*pop)*dots);
		pic=mix(vec3(1.),cel,inside(uv));
	}else if(shot==4.){
		// A strip of instruments marches across the record grooves.
		vec2 q=rotate(p-vec2(0.,128.),.19)+vec2(snap*70.,0.);
		float j=floor(q.x/151.);
		vec2 local=vec2(mod(q.x,151.)-75.,q.y-65.+26.*sin(j*3.14+snap*1.57));
		base*=mix(vec3(1.),mod(j,2.)<1.?Y:C,step(length(local),71.)*dots);
		pic=cutout(rotate(local,.21*swing)/(115.+pop*20.),head);
	}else if(shot==3.){
		// Kaleidoscope on the offbeats.
		vec2 spoke=rotate(vec2(radius,0.),mod(a+t*.59+.524,1.047)-.524);
		vec2 local=rotate(spoke-vec2(114.,0.),snap*.8);
		pic=cutout(local/(76.+pop*16.),head);
		base*=mix(vec3(1.),C,outline*dots);
		pic*=cutout(rotate(d,-.13*swing)/(135.+pop*19.),head);
	}else if(shot==2.){
		vec2 q=rotate(d,.14);
		for(int j=2;j>=0;j--){
			float k=float(j);
			vec2 local=q+vec2(94.*k,-39.*k+12.*sin(snap*3.14+k));
			vec3 ink=cutout(local/(181.-k*22.),head);
			if(j>0) ink=mix(vec3(1.),j==1?C:M,1.-dot(ink,vec3(.333)));
			pic*=ink;
		}
		base*=mix(vec3(1.),Y,step(radius,109.));
	}else{
		vec2 q=rotate(d,.08*swing+(head<9.?-.09:.02));
		if(shot==1.){
			base*=mix(vec3(1.),M,outline*dots);
			base*=mix(vec3(1.),C,step(length(d+vec2(49.,-20.)),78.));
			base*=mix(vec3(1.),Y,step(length(d-vec2(57.,24.)),68.)*dots);
		}else{
			float ray=fract(a*2.865+t*.076);
			base*=mix(vec3(1.),ray<.46?Y:M,step(ray,.72)*step(radius,154.)*(.25+.75*dots));
			base*=mix(vec3(1.),C,step(radius,96.));
		}
		pic=cutout(q/((shot==1.?218.:176.)+pop*20.+age*4.),head);
	}
	float alpha=1.-smoothstep(.85,1.,min(pic.r,min(pic.g,pic.b)));
	return mix(base,pic,alpha);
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
	float act=shot;
	float snap=floor(t*3.)/3.;
	float size=(act==1.?3.5:4.)+step(5.,act)*.5;
	vec2 cell=floor(p/size);
	vec2 center=vec2(81.+floor(4.*sin(snap*.64)),32.+floor(2.*cos(snap*.8)));
	center.x+=floor((1.-smoothstep(0.,.19,age))*34.);
	if(act==2.) center.y+=floor(3.*sin(snap*1.6));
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
	if(act==6.) shape=step(.08,fract((cell.x+mod(floor(cell.y/5.),2.)*5.-snap*2.)/10.))*step(.15,fract(cell.y/5.));
	if(act==7.){
		vec2 v=q/vec2(20.,-20.);
		v.y-=.36*sqrt(abs(v.x));
		shape=step(length(v),1.+pop*.33);
	}
	vec3 hue=mix(W,R,min(1.,shape)*(.18+.82*smoothstep(28.,51.,radius)));
	if(lyric==17.) hue=mix(W,K,shape);
	if(lyric==18.) hue=W;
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
// The sign is driven by the rider's approach. The voice runs on song time.
vec3 kinetic(vec2 p,vec3 bg,float id,float elapsed,float pop){
	bool stud=red;
	float size=red?2.5:1.;
	vec2 px=(floor(p/size)+.5)*size;
	float arrive=1.-smoothstep(0.,.21,elapsed);
	float lean=.09*sin(beat*.41);
	vec2 dim=vec2(224.,48.);
	if(id==11. || id==0.) dim.x=169.;
	vec2 center=vec2(132.,78.+height*113.);
	vec2 q=rotate(px-center,lean);
	q.y+=arrive*29.+3.*sin(beat*1.57+q.x*.028);
	q.x+=arrive*54.;
	vec2 u=q/(dim*(1.+pop*.053))+.5;
	vec2 offset=vec2(.018,.075);
	vec2 atlas=vec2(1.,32.);
	vec2 row=vec2(0.,id);
	float fg;
	if(stud){
		fg=texture(blocks,(u+row)/vec2(1.,42.)).r*inside(u);
		float shadow=texture(blocks,(u-offset+row)/vec2(1.,42.)).r*inside(u-offset);
		bg=mix(bg,R,step(.49,shadow));
		vec2 dotUV=fract(p/size)-.5;
		vec3 ink=K+vec3(.19)*step(length(dotUV),.33)*(.75-dotUV.x-dotUV.y);
		return mix(bg,ink,step(.49,fg));
	}
	fg=texture(calls,(u+row)/atlas).r*inside(u);
	for(int j=-1;j<2;j++){
		vec2 local=u+offset*float(j)*(1.7+pop);
		local.y-=.096;
		float plate=texture(calls,(local+row)/atlas).r*inside(local);
		bg*=mix(vec3(1.),j==0?Y:(j<0?C:M),plate);
	}
	return mix(bg,K,fg);
}
float lettering(vec2 u,float id){
	return inside(u)*texture(blocks,(u+vec2(0.,id))/vec2(1.,42.)).r;
}
vec3 direction_card(vec2 p,vec3 video,float id,float elapsed,float pop){
	// Cut to a full-frame title for stunts. Keep vocal answers in shot.
	bool vocal=lyric>=0. && (id==24. || (id>=32. && id<=34.) || id==28. || id==29.);
	bool flying=id==27. || id==35.;
	float open=smoothstep(0.,.085,elapsed+.021);
	float phase3=elapsed*3.;
	float pulse=pow(abs(sin(phase3*3.141593)),2.);
	pop=.35*pop+.95*pulse;
	vec2 center=vocal?vec2(338.,185.):vec2(240.,flying?186.:81.);
	vec2 size=vocal?vec2(187.,36.):vec2(305.,54.);
	if(red && id==31.) center=vec2(239.,68.);
	if(!vocal && (id==26. || id==30.)) size.x=368.;
	if(id==29.) size.x=vocal?204.:300.;
	if(id>=36. || id==27.) size=vec2(342.,45.);
	if(id==35.) size.x*=.57;
	if(id==26. || id==30.){
		center.x+=87.*slope;
		size*=1.-.28*slope;
	}
	// Steep turns keep the rider in the middle. Slide into the free margin.
	center=mix(center,vec2(367.,92.),wall);
	size=mix(size,vec2(164.,34.),wall);
	size*=.77+.23*open+.079*pop;
	center.y-=4.*pulse;
	center.x+=sin(phase3*6.283)*5.;
	float offset=p.y-center.y;
	float window=vocal?1.-smoothstep(.76,1.15,length((p-center)/vec2(153.,45.))):1.-smoothstep(36.,101.,abs(offset));
	vec2 local=(p-center)/size;
	local.y+=.05*sin(local.x*6.+beat*2.)+.54*(1.-open);
	local.x-=.33*(1.-open);
	vec3 result;
	if(red){
		vec2 u=(floor(local*size/2.5)+.5)*2.5/size+.5;
		vec2 z=fract(local*size/2.5)-.5;
		float wave=sin(p.x*.14+sin(p.y*.039+beat*.4)*2.+beat*.86);
		result=K+vec3(.063,.01,.015)*step(.0,wave);
		for(int j=4;j>0;j--){
			float k=float(j);
			vec2 tail=vec2(0.,k*(.21+.068*pop));
			float echo=max(lettering(u+tail,id),lettering(u-tail,id));
			result=mix(result,R,echo*(.75-.15*k));
		}
		float face=step(.49,lettering(u,id));
		result=mix(result,C,lettering(u-vec2(.014,.064),id)*.8);
		result=mix(result,W*(1.-.23*step(length(z),.34)*(.75+z.x+z.y)),face);
	}else{
		vec2 u=local+.5;
		u.x+=.028*(u.y-.5);
		vec2 d=vec2(.018,.087)*(.85+.6*pop+.7*(1.-open));
		result=W;
		result*=mix(vec3(1.),C,lettering(u+d,id));
		result*=mix(vec3(1.),M,lettering(u,id));
		result*=mix(vec3(1.),Y,lettering(u-d,id));
		result=max(K,result);
	}
	// An outlined, slanted ticket separates the cue from the video.
	vec2 card=p-center;
	card.x+=card.y*.22;
	vec2 box=abs(card)-size*vec2(.52,.63)-vec2(10.,1.);
	float edge=max(box.x,box.y);
	vec3 under=mix(video,result,.35*window);
	if(edge>5.) return under;
	if(edge>2.) return K;
	if(edge>0.) return Y;
	if(box.y> -5. && abs(card.x)<24. && card.y>0.){
		float lamp=floor((card.x+24.)/16.);
		return abs(mod(card.x+24.,16.)-8.)<6. && phase3>=lamp ? Y : K;
	}
	if(box.x> -9.) return fract((card.y+beat*6.)/13.)>.5 ? K:Y;
	return result;
}

// Mission clock comes from the rail, so the launch follows each local rider.
uniform float mission = -10.0;
float grain(vec2 cell){
	return fract(sin(dot(cell,vec2(23.71,91.73)))*15721.);
}
vec3 telemetry(vec2 uv,float time){
	float t=floor(time*16.)/16.;
	vec2 p=floor(uv/4.)*4.+2.;
	float lift=max(t,0.);
	float cut=smoothstep(1.7,3.8,lift);
	float n=grain(p);
	float night=.12+.22*p.y/270.;
	vec3 col=vec3(mix(night,.045,smoothstep(-1.,1.,t)));
	if(grain(p+vec2(0.,floor(lift*8.)*4.))>.988) col=vec3(.86);
	// A dim circular moon with pitted highlights and a moving terminator.
	vec2 m=(p-vec2(95.+t*11.,91.+t*6.))/(51.+lift*9.);
	float r=length(m);
	if(r<1.){
		float shade=.28+.64*max(0.,sqrt(1.-r*r)-m.x*.77);
		shade-=.18*step(.74,grain(floor(m*6.)));
		col=vec3(shade*.79+.09*n);
	}
	// Truss, service arms, and concrete plinth pull away on ignition.
	float drop=lift*lift*52.;
	vec2 a=p-vec2(382.+lift*38.,drop);
	if(a.y>61. && abs(a.x)<24. && (abs(a.x)>18. || mod(a.y,28.)<4. || mod(a.y+abs(a.x),36.)<5. || mod(a.y-abs(a.x),36.)<5.)) col=vec3(.055);
	if(a.y>80. && a.x<0. && a.x>-68.+lift*18. && mod(a.y,52.)<8.) col=vec3(.67);
	if(a.y>221.) col=vec3(.06+step(245.,a.y)*.13);
	// Stop-motion expansion of the exhaust, going from a white flash
	// to rings of vermilion and gold, then the blue limb of the earth.
	vec2 blast=p-vec2(314.,226.);
	float ripple=length(blast*vec2(.84,1.3))-lift*143.+n*9.;
	if(t>=0. && ripple<15.){
		col=mix(vec3(.94),R,smoothstep(0.,2.,t));
		if(ripple<0.) col=mix(vec3(.37),K,cut);
		if(ripple< -19.) col=mix(vec3(.11),vec3(.83,.03,.19),cut)*(1.-.52*n);
		if(ripple< -35.) col=mix(vec3(.055),vec3(.035,.025,.11)+vec3(.24,.065,.09)*p.y/270.,cut);
		if(ripple< -48. && n>.984) col=W;
	}
	if(t>=0.){
		vec2 cloud=p-vec2(310.-t*21.,226.-min(118.,lift*49.)+max(0.,lift-3.)*87.);
		float size=min(lift*62.+16.,165.);
		float puff=length(cloud*vec2(.87,2.1))+11.*sin(cloud.x*.09)+n*10.;
		if(puff<size || (cloud.y>0. && abs(cloud.x)<size*.24+cloud.y*.13+n*12.)){
			float edge=clamp(puff/size*.73+.22*n+cloud.y*.004,0.,1.);
			vec3 flame=edge<.56?W:(edge<.73?vec3(1.,.78,.11):(edge<.95?vec3(1.,.18,.025):R));
			col=mix(vec3(1.-edge*.61),flame,smoothstep(.35,2.3,lift));
		}
	}
	float limb=length(p-vec2(136.,765.-min(170.,max(0.,lift-3.5)*82.)))-405.;
	if(limb<11.) col=limb<0. ? mix(vec3(.03,.055,.24),vec3(.1,.49,.8),n*.48+step(-22.,limb)*.48) : (limb<5.?W:C);
	// Block-built booster. Black roll pattern, escape tower, fins and nozzles.
	vec2 q=rotate(p-vec2(310.-cut*13.+max(0.,lift-3.7)*76.,123.-min(44.,lift*lift*22.)-max(0.,lift-3.7)*53.),-.78*cut);
	float x=abs(q.x);
	float y=q.y;
	float width=y< -38.?clamp((y+76.)*.42,3.,15.):(y< -15.?16.+(y+38.)*.36:24.);
	if(y< -77.) width=2.;
	if(y>59.) width+=.48*(y-59.);
	if(y>92. && t>=0. && x<min(39.,(y-90.)*.18+15.)+6.*n && y<154.+n*27.) col=x<12.+6.*n?W:mix(vec3(.6),vec3(1.,.37,.04),cut);
	if(y> -97. && y<93. && x<width){
		float light=q.x< -16.?.72:(q.x>12.?.36:(q.x>6.?.65:.98));
		if((y>37. && y<74. && mod(q.x+6.,24.)<12.) || abs(y-34.)<4. || abs(y+13.)<3. || abs(y+38.)<3. || (y>60. && x>23.) || y>83.) light*=.12;
		col=vec3(light);
		if(y> -9. && y<25. && x<4. && mod(y,9.)<6.) col=mix(K,R,cut);
	}
	vec2 cell=fract(uv/4.)-.5;
	float stud=1.-step(.335,length(cell));
	col*=.98-.22*step(.39,max(cell.x,cell.y))+.18*stud*sign(-cell.x-cell.y);
	col+=.025*sin(uv.y*3.14)+.052*(grain(floor(uv)+t)-.5);
	return col;
}

void fragment(){
	vec2 p=UV*vec2(480.,270.);
	float pop=.55*kick+.45*exp(-fract(beat)*6.);
	vec3 col;
	if(red) col=stop_motion(p,beat,pop);
	else if(lyric<0. && shot==1.) col=funk(p,beat,pop);
	else col=montage(p,beat,pop);
	if(lyric<0.){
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
	}
	// A negative-space window opens on approach to a launch or split.
	float lane=1.-smoothstep(36.,122.,abs(p.y-(144.-74.*height)));
	col=mix(col,W,clearway*.78*lane*(1.-smoothstep(190.,345.,p.x)));
	if(lyric>=0. && !(height>.18 && (sign_id==27. || sign_id>=32. || sign_id==24.))) col=kinetic(p,col,lyric,age,pop);
	float seam=min(mod(beat,16.),16.-mod(beat,16.));
	float edge=mod(beat+1.,16.)*306.-120.;
	if(seam<.99 && clearway<.25 && sign_id<0.){
		float d=p.x+.32*p.y-edge;
		if(abs(d)<18.) col=red?R:(d<0.?C:M);
		if(abs(d)<6.) col=red?K:Y;
	}
	if(braid>0.){
		float strip=1.-smoothstep(108.,204.,abs(p.x-240.));
		col=mix(col,W,braid*strip*.65);
	}
	if(sign_id>=0.) col=direction_card(p,col,sign_id,approach,pop);
	if(mission> -6. && mission<6.9){
		float wipe=smoothstep(-6.,-5.22,mission-p.x*.001)*(1.-smoothstep(6.,6.4,mission-p.x*.001));
		col=mix(col,telemetry(p,mission),wipe);
	}
	float noise=fract(sin(dot(floor(p*2.),vec2(117.12,53.79)))*32768.);
	COLOR=vec4(clamp(col+noise*.034-.017,0.,1.),1.);
}
