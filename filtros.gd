extends RefCounted
# Matriz 4x5 no formato do ColorMatrix do Android (deslocamento de 0 a 255).
# A mesma matriz vale para a prévia (shader) e para o arquivo (Kotlin).

const NOMES := ["Original", "Vívido", "Quente", "Frio", "Desbotado", "P&B", "Sépia"]

static func matriz(i: int) -> PackedFloat32Array:
	var m := [1,0,0,0,0, 0,1,0,0,0, 0,0,1,0,0, 0,0,0,1,0]
	match i:
		1: m = _saturar(1.35, 1.06, -8)
		2: m = [1.08,0,0,0,8, 0,1.01,0,0,2, 0,0,0.9,0,-4, 0,0,0,1,0]
		3: m = [0.92,0,0,0,-4, 0,1.0,0,0,0, 0,0,1.1,0,8, 0,0,0,1,0]
		4: m = _saturar(0.75, 0.86, 28)
		5: m = _saturar(0.0, 1.1, -10)
		6: m = [0.39,0.77,0.19,0,0, 0.35,0.69,0.17,0,0, 0.27,0.53,0.13,0,0, 0,0,0,1,0]
	return PackedFloat32Array(m)

static func _saturar(s: float, contraste: float, brilho: float) -> Array:
	var r := 0.299 * (1 - s)
	var g := 0.587 * (1 - s)
	var b := 0.114 * (1 - s)
	var c := contraste
	return [(r + s) * c, g * c, b * c, 0, brilho,
		r * c, (g + s) * c, b * c, 0, brilho,
		r * c, g * c, (b + s) * c, 0, brilho,
		0, 0, 0, 1, 0]

static func material(i: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://filtro.gdshader")
	aplicar(mat, i)
	return mat

static func aplicar(mat: ShaderMaterial, i: int) -> void:
	var m := matriz(i)
	for l in 3:
		mat.set_shader_parameter("l%d" % l, Vector3(m[l * 5], m[l * 5 + 1], m[l * 5 + 2]))
	mat.set_shader_parameter("soma", Vector3(m[4], m[9], m[14]) / 255.0)
