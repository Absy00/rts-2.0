shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform sampler2D mask_tex;

void fragment() {
    float m = texture(mask_tex, UV).r; // 0 = widoczne, 0.6 = explored, 1 = ciemna mgła
    COLOR = vec4(0.0, 0.0, 0.0, m);
}