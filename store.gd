extends RefCounted
# Cada Live Photo é uma pasta: foto.jpg, q000.jpg... e info.json

const RAIZ := "user://live"

static func listar() -> Array:
	var lista: Array = []
	if not DirAccess.dir_exists_absolute(RAIZ):
		return lista
	for nome in DirAccess.get_directories_at(RAIZ):
		var pasta := RAIZ + "/" + nome
		if FileAccess.file_exists(pasta + "/info.json"):
			lista.append(pasta)
	lista.sort()
	lista.reverse()
	return lista

static func textura(caminho: String, largura := 0) -> ImageTexture:
	var img := Image.load_from_file(caminho)
	if largura > 0:
		img.resize(largura, int(img.get_height() * largura / float(img.get_width())))
	return ImageTexture.create_from_image(img)

static func apagar(pasta: String) -> void:
	for arquivo in DirAccess.get_files_at(pasta):
		DirAccess.remove_absolute(pasta + "/" + arquivo)
	DirAccess.remove_absolute(pasta)
