extends RefCounted

const ARQUIVO := "user://config.cfg"
const PADRAO := {"live": true, "alta": false, "som": true, "longa": true, "grade": false,
	"galeria": true, "espelhar": true, "flash": 0, "timer": 0}

static func carregar() -> Dictionary:
	var d := PADRAO.duplicate()
	var c := ConfigFile.new()
	if c.load(ARQUIVO) == OK:
		for k in d:
			d[k] = c.get_value("app", k, d[k])
	return d

static func salvar(d: Dictionary) -> void:
	var c := ConfigFile.new()
	for k in d:
		c.set_value("app", k, d[k])
	c.save(ARQUIVO)
