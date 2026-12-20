shader_type canvas_item;
// 시트를 그리드 셀로 반복하고 셀·시간 해시로 프레임을 고른다. 사각형 하나로 그린다.

instance uniform vec4 sheet_grid = vec4(3.0, 3.0, 4.0, 4.0);      // 시트 분할 xy, 그리드 셀 수 zw
instance uniform vec4 cell_gap_inset = vec4(0.1, 0.1, 0.005, 0.0); // 간격 xy, 프레임 인셋 z
instance uniform vec4 flow_state = vec4(0.0);                      // 스크롤 xy(셀), 교체 슬롯 z

varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

// sin 기반 해시는 모바일 GPU에서 큰 값일수록 정밀도가 무너져 쓰지 않는다(Hoskins hash).
float hash21(vec2 p) {
	vec3 p3 = fract(p.xyx * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 region = vec4(REGION_RECT.xy, abs(REGION_RECT.zw));
	vec2 tiles = sheet_grid.xy;
	vec2 gap = cell_gap_inset.xy;
	float inset = cell_gap_inset.z;

	vec2 flow = (UV - region.xy) / region.zw * sheet_grid.zw + flow_state.xy;
	vec2 cell = floor(flow);
	vec2 inner = (flow - cell - gap * 0.5) / (1.0 - gap);
	vec2 inside = step(vec2(0.0), inner) * step(inner, vec2(1.0));

	// 셀마다 위상을 달리해 한꺼번에 바뀌지 않게 한다.
	vec2 cell_id = mod(cell, 289.0);
	float slot = floor(flow_state.z + hash21(cell_id + 0.17));

	float frame_count = tiles.x * tiles.y;
	float rnd = hash21(cell_id + mod(slot, 263.0) * 37.719);
	float frame = min(floor(rnd * frame_count), frame_count - 1.0);
	float row = floor((frame + 0.5) / tiles.x);
	vec2 frame_xy = vec2(frame - tiles.x * row, row);

	vec2 frame_scale = region.zw / tiles;
	vec2 frame_uv = clamp(inner, 0.0, 1.0) * (1.0 - inset * 2.0) + inset;
	vec2 continuous = flow / (1.0 - gap) * frame_scale;

	vec4 color = textureGrad(TEXTURE, region.xy + (frame_xy + frame_uv) * frame_scale, dFdx(continuous), dFdy(continuous));
	COLOR = color * vertex_color;
	COLOR.a *= inside.x * inside.y;
}
