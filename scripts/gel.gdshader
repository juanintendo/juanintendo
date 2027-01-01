shader_type canvas_item;
render_mode unshaded;

uniform vec4 flavour : source_color = vec4(1.);
uniform vec4 neon : source_color = vec4(1.);
uniform float silhouette;
uniform vec2 grid;
uniform float eclipse = 0.;
uniform float paint_mix = 0.;
uniform float width_px = 2.;
uniform bool racing = false;
uniform bool back = false;
uniform vec4 rail;
uniform float print_ink;
uniform float cycle;
uniform float tire;
uniform float ghost = 1.;

void fragment(){
	if(racing && (SCREEN_UV.y<.106 || SCREEN_UV.y>.894)) discard;
	if(back && abs(dot(SCREEN_UV*vec2(480.,270.)-rail.xy,rail.zw)) < 6.) discard;
	vec2 uv=UV;
	if(abs(tire)>.001){
		vec2 local=fract(UV*grid);
		vec2 patch=vec2(.5,.85);
		vec2 rubber=(local-patch)/vec2(1.+tire*.68,1.-tire)+patch;
		vec2 st=mix(local-vec2(0.,tire*.35),rubber,smoothstep(.39,.55,local.y));
		uv+=(clamp(st,vec2(.002),vec2(.998))-local)/grid;
	}
	vec4 tex = texture(TEXTURE,uv);
	vec2 d = width_px * TEXTURE_PIXEL_SIZE;
	float left = texture(TEXTURE,uv-vec2(d.x,0.)).a;
	float right = texture(TEXTURE,uv+vec2(d.x,0.)).a;
	float top = texture(TEXTURE,uv-vec2(0.,d.y)).a;
	float below = texture(TEXTURE,uv+vec2(0.,d.y)).a;
	float rim = max(0.,1.-min(min(left,right),min(top,below)));
	float outside = max(max(left,right),max(top,below));
	float luma = dot(tex.rgb,vec3(.30,.58,.12));
	float sat = max(max(tex.r,tex.g),tex.b)-min(min(tex.r,tex.g),tex.b);
	float mask = (1.-smoothstep(.15,.42,sat))*smoothstep(.25,.68,luma)*paint_mix;
	vec3 dye = flavour.rgb*luma*luma*1.08+vec3(.095)*smoothstep(.88,1.,luma);
	vec3 day = mix(tex.rgb,dye,mask);
	vec3 bounce = mix(neon.rgb,flavour.rgb,.28*paint_mix);
	vec3 dark = vec3(.022,.01,.063)+day*.19 + bounce*max(0.,luma-.79)*.56;
	vec3 shade = mix(day,dark,eclipse) + rim*bounce*(.25+.86*eclipse);
	vec3 edge = mix(vec3(.05,.022,.1),bounce,.48*eclipse);
	// Restrict the coloured ink to raised lettering on the cooler.
	vec2 tile=fract(uv*grid);
	float mark=step(.24,tile.x)*step(tile.x,.73)*step(.137,tile.y)*step(tile.y,.34);
	vec3 ink=tex.rgb/max(max(tex.r,tex.g),max(.01,tex.b));
	ink=mix(ink,vec3(1.,.026,.018),step(max(tex.g,tex.b)*1.25,tex.r));
	vec3 night=vec3(.041,.009,.025)+vec3(.18,.059,.006)*rim*.44;
	night=mix(night,ink,mark*smoothstep(.085,.29,sat));
	if(abs(print_ink)>.001){
		float stripe=fract(.6*tile.x+2.7*tile.y+cycle*.81);
		vec3 dye2=stripe<.333?vec3(.0,.8,1.):(stripe<.667?vec3(1.,0.,.39):vec3(1.,.91,0.));
		if(print_ink<0.) dye2=stripe<.52?vec3(.97,.03,.095):vec3(1.);
		shade=mix(shade,dye2*(.33+luma*.9),abs(print_ink)*smoothstep(.2,.52,luma)*(1.-sat));
	}
	edge=mix(edge,vec3(.046,.012,.026),silhouette);
	shade=mix(shade,night,silhouette);
	COLOR=vec4(mix(edge,shade,tex.a),ghost*max(tex.a,outside*.93));
}
