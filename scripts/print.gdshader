shader_type canvas_item;
render_mode unshaded;

uniform sampler2D glyphs : filter_nearest, repeat_disable;
uniform bool letters;
uniform float stage;
uniform float pulse;

// Project the studio miniature onto a staggered screen of ink dots.
void fragment() {
	vec2 cell=UV*62.;
	cell.x+=.5*mod(floor(cell.y),2.);
	vec2 offset=fract(cell)-.5;
	vec4 ink=texture(TEXTURE,UV-offset/62.);
	float value=dot(ink.rgb,vec3(.32,.54,.14));
	float beam=max(0.,1.-abs(fract(UV.y*.93+pulse*.22)-.5)*22.);
	float radius=.105+value*.51+.1*beam;
	float dots=1.-smoothstep(radius-.08,radius+.07,length(offset));
	vec3 pink=mix(vec3(1.,.04,.36),vec3(.17,.95,1.),stage);
	vec3 lit=mix(pink,vec3(1.,.85,1.),smoothstep(.42,.88,value));
	if(letters) {
		// 6x10 tiles use the same bitmap type as the interface.
		vec2 uv=UV*vec2(48.,32.);
		vec4 source=texture(TEXTURE,(floor(uv)+.5)/vec2(48.,32.));
		float luma=dot(source.rgb,vec3(.32,.54,.14))+.11*beam;
		float code=luma<.18 ? 46. : (luma<.32 ? 43. : (luma<.52 ? 42. : (luma<.7 ? 35. : 48.)));
		vec2 tile=vec2(mod(code,16.),floor(code/16.));
		float mark=texture(glyphs,(tile+fract(uv))/vec2(16.,9.)).a;
		COLOR=vec4(lit+beam*.18,ink.a*.17+mark*source.a*.83);
	} else {
		COLOR=vec4(lit+beam*.18,ink.a*(.13+dots*.76));
	}
}
