shader_type canvas_item;
render_mode unshaded;
uniform float time;

float sparkle(vec2 p, float t) {
	float power = pow(max(0.,sin(t)),10.);
	vec2 uv = abs(p) * 90.;
	float star = max(0.,1. - (uv.x+uv.y)*.105 - uv.x*uv.y);
	return power*(star+exp(-dot(uv,uv)*.24));
}

void fragment() {
	vec4 tex = texture(TEXTURE,UV);
	float t = time*2.35;
	float gold = sparkle(UV-vec2(.367,.282),t);
	float lace = sparkle(UV-vec2(.843,.536),t-2.25);
	vec3 shine = vec3(1.,.88,.28)*gold + vec3(.52,1.,1.)*lace;
	COLOR = vec4(tex.rgb+shine, max(tex.a,min(1.,gold+lace)));
}
