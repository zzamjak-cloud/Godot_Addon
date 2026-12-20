shader_type canvas_item;
// 텍스처(또는 아틀라스 영역)를 회전·타일링·오프셋한 좌표로 반복 샘플링한다.
// 값은 노드별 instance uniform으로 받아 머티리얼 하나를 모두가 공유한다.

instance uniform vec4 flow_matrix = vec4(1.0, 0.0, 0.0, 1.0);
instance uniform vec4 flow_st = vec4(1.0, 1.0, 0.0, 0.0);

// fragment의 COLOR에는 원래 UV로 읽은 텍스처가 이미 곱해져 있어 정점 색을 따로 넘긴다.
varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

void fragment() {
	// 좌우·상하 반전은 크기의 부호로만 표시되고 정점에서 처리되므로 절댓값을 쓴다.
	vec4 region = vec4(REGION_RECT.xy, abs(REGION_RECT.zw));
	vec2 p = (UV - region.xy) / region.zw - 0.5;
	p = vec2(dot(flow_matrix.xy, p), dot(flow_matrix.zw, p)) + 0.5;
	vec2 pattern = p * flow_st.xy + flow_st.zw;

	vec2 uv = region.xy + fract(pattern) * region.zw;
	// 아틀라스 영역이면 선형 필터가 이웃 스프라이트를 섞지 않게 반 텍셀 안쪽으로 제한한다.
	vec2 half_texel = min(TEXTURE_PIXEL_SIZE, region.zw) * 0.5 * step(region.zw, vec2(0.9999));
	uv = clamp(uv, region.xy + half_texel, region.xy + region.zw - half_texel);

	// fract의 불연속이 밉맵 경계선을 만들지 않게 연속 좌표의 미분을 쓴다.
	vec2 continuous = pattern * region.zw;
	COLOR = textureGrad(TEXTURE, uv, dFdx(continuous), dFdy(continuous)) * vertex_color;
}
