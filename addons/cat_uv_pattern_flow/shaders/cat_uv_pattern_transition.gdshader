shader_type canvas_item;
// 텍스처의 알파를 모양으로 삼아 칸마다 키우며 영역을 한 색으로 덮거나 걷는다.

instance uniform vec4 cover_color = vec4(0.0, 0.0, 0.0, 1.0);
// xy = 영역에 들어가는 칸 수, z = 모양의 최대 배율(칸 대비), w = 칸마다 시작이 벌어지는 정도
instance uniform vec4 cell_param = vec4(8.0, 5.0, 3.0, 0.5);
// xy = 번지는 방향(0이면 가운데에서 바깥으로), z = 진행도, w = 1이면 걷는 중
instance uniform vec4 wave_param = vec4(1.0, 0.0, 0.0, 0.0);

varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

// 칸 하나가 덮인 정도(0~1). cell은 영역 가운데가 (0, 0)인 칸 번호.
float cell_cover(vec2 cell, vec4 cells, vec4 wave) {
	vec2 p = cell / cells.xy;
	float order = dot(wave.xy, wave.xy) > 0.0 ? dot(p, wave.xy) + 0.5 : length(cell) / (0.5 * length(cells.xy));
	float t = clamp((wave.z - clamp(order, 0.0, 1.0) * cells.w) / (1.0 - cells.w), 0.0, 1.0);
	return mix(t, 1.0 - t, wave.w);
}

void fragment() {
	vec4 region = vec4(REGION_RECT.xy, abs(REGION_RECT.zw));
	vec2 q = ((UV - region.xy) / region.zw - 0.5) * cell_param.xy;
	vec2 dx = dFdx(q);
	vec2 dy = dFdy(q);
	vec2 half_texel = min(TEXTURE_PIXEL_SIZE, region.zw) * 0.5;

	// 커진 모양은 옆 칸으로 넘어가므로 주변 아홉 칸을 합친다. 자기 칸부터 보고, 덮였으면 바로 끝낸다.
	float mask = 0.0;
	vec2 nearest = round(q);
	for (int i = 0; i < 9 && mask < 0.999; i++) {
		int n = (i + 4) % 9;
		vec2 cell = nearest + vec2(float(n % 3), float(n / 3)) - 1.0;
		float size = cell_cover(cell, cell_param, wave_param) * cell_param.z;
		vec2 local = (q - cell) / max(size, 0.001);
		if (max(abs(local.x), abs(local.y)) < 0.5) {
			vec2 uv = region.xy + (local + 0.5) * region.zw;
			uv = clamp(uv, region.xy + half_texel, region.xy + region.zw - half_texel);
			vec2 scale = region.zw / max(size, 0.001);
			mask = max(mask, textureGrad(TEXTURE, uv, dx * scale, dy * scale).a);
		}
	}
	// 가운데가 빈 모양이라도 끝에서는 빈틈없이 덮는다.
	mask = max(mask, smoothstep(0.85, 1.0, cell_cover(nearest, cell_param, wave_param)));
	COLOR = vec4(cover_color.rgb, cover_color.a * mask) * vertex_color;
}
