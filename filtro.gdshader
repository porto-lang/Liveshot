shader_type canvas_item;

uniform vec3 l0 = vec3(1.0, 0.0, 0.0);
uniform vec3 l1 = vec3(0.0, 1.0, 0.0);
uniform vec3 l2 = vec3(0.0, 0.0, 1.0);
uniform vec3 soma = vec3(0.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 f = vec3(dot(l0, c.rgb), dot(l1, c.rgb), dot(l2, c.rgb)) + soma;
	COLOR = vec4(clamp(f, 0.0, 1.0), c.a * COLOR.a);
}
