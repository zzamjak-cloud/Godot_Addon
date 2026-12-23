shader_type canvas_item;
// UV.x = 타일 단위 거리, UV.y = 띠의 위(0)~아래(1). 스크롤은 인스턴스 값만 바꾼다.

instance uniform float ribbon_scroll = 0.0;
// 아틀라스 안의 영역(UV). z가 0이면 독립 텍스처로 보고 texture_repeat로 반복한다.
instance uniform vec4 ribbon_region = vec4(0.0);

varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
}

void fragment() {
	vec2 uv = vec2(UV.x - ribbon_scroll, UV.y);
	vec2 half_texel = TEXTURE_PIXEL_SIZE * 0.5;
	vec4 color;
	if (ribbon_region.z > 0.0) {
		// 되감는 경계에서 미분값이 튀어 밉맵 줄이 생기지 않게 연속된 좌표의 미분을 쓴다.
		vec2 continuous = uv * ribbon_region.zw;
		vec2 local = clamp(vec2(fract(uv.x), uv.y) * ribbon_region.zw, half_texel, ribbon_region.zw - half_texel);
		color = textureGrad(TEXTURE, ribbon_region.xy + local, dFdx(continuous), dFdy(continuous));
	} else {
		// 세로 반복으로 반대쪽 가장자리가 번지지 않게 막는다.
		uv.y = clamp(uv.y, half_texel.y, 1.0 - half_texel.y);
		color = texture(TEXTURE, uv);
	}
	COLOR = color * vertex_color;
}
