shader_type canvas_item;
render_mode unshaded;

// 只让远岸海水波动，绝不移动角色脚下的栈桥、按钮或碰撞边缘。
uniform float phase = 0.0;
uniform float shore = 710.0;
uniform float level = 1.0;

void fragment() {
	vec2 p = UV * vec2(1536.0, 1024.0);
	float sea = smoothstep(shore - level * 18., shore + 42., p.y);
	float swell = sin(p.x*.034 + p.y*.063 + phase * 1.7);
	float wave = cos(p.x*.017 - p.y*.121 + phase * 2.1);
	vec2 flow = sea * vec2((swell + wave) * 1.8, wave * 1.1 + 5.0 * (level - 1.0));
	vec4 base = texture(TEXTURE, UV + flow * TEXTURE_PIXEL_SIZE);
	float water = sea * smoothstep(.0,.07, base.b + .21 * base.g - base.r);
	base.rgb = mix(base.rgb, base.rgb * vec3(.76,.85,.97), water * .44 * level);
	base.rgb += water * vec3(.06,.13,.14) * pow(max(0.,.5 * (swell+wave)), 8.);
	COLOR = base;
}
