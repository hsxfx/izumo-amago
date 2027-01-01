shader_type canvas_item;
render_mode blend_mix;

uniform float stroke_width : hint_range(0.0, 4.0) = 1.35;
uniform vec4 stroke_color : source_color = vec4(0.08, 0.09, 0.11, 0.92);
uniform bool stroke_enabled = true;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (!stroke_enabled || stroke_width <= 0.0) {
		COLOR = tex;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE * stroke_width;
		float a = tex.a;
		float n = a;
		n = max(n, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		n = max(n, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
		n = max(n, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		n = max(n, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
		n = max(n, texture(TEXTURE, UV + vec2(px.x, px.y)).a);
		n = max(n, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);
		n = max(n, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
		n = max(n, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a);
		vec4 outc = tex;
		if (a < 0.98 && n > 0.12) {
			float s = clamp((n - a) * 1.35, 0.0, 1.0);
			outc.rgb = mix(stroke_color.rgb, tex.rgb, clamp(a * 1.4, 0.0, 1.0));
			outc.a = max(a, s * stroke_color.a);
		}
		COLOR = outc;
	}
}
