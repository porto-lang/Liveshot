extends SceneTree

const Store = preload("res://store.gd")

func _initialize() -> void:
	_rodar()

func _foto(cor: Color) -> Image:
	var img := Image.create(720, 960, false, Image.FORMAT_RGB8)
	img.fill(cor)
	img.fill_rect(Rect2i(180, 300, 360, 360), cor.lightened(0.4))
	return img

func _print_tela(nome: String) -> void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(300, int(img.get_height() * 300.0 / img.get_width()))
	img.save_jpg("user://%s.jpg" % nome, 0.6)
	var b64 := Marshalls.raw_to_base64(FileAccess.get_file_as_bytes("user://%s.jpg" % nome))
	print("TELA ", nome, " ", b64)

func _rodar() -> void:
	for n in 3:
		var pasta := "user://live/100%d_000" % n
		DirAccess.make_dir_recursive_absolute(pasta)
		_foto(Color.from_hsv(n * 0.3, 0.6, 0.6)).save_jpg(pasta + "/foto.jpg")
		for i in 4:
			_foto(Color.from_hsv(n * 0.3 + i * 0.05, 0.6, 0.6)).save_jpg(pasta + "/q%03d.jpg" % i)
		FileAccess.open(pasta + "/info.json", FileAccess.WRITE).store_string('{"fps": 12, "n": 4}')
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.textura = ImageTexture.create_from_image(_foto(Color(0.2, 0.3, 0.35)))
	app._recortar()
	app.cfg["grade"] = true
	app.status.text = ""
	app._atualizar_botoes()
	await _print_tela("camera")
	app.disparo.disabled = false
	app.disparo.progresso = 0.6
	app.status.text = "● GRAVANDO"
	await _print_tela("camera")
	app._gravado()
	app._liberar()
	app._salvo("Live Photo salva!")
	app._mostrar_faixa(app.faixa_filtros)
	app._escolher_filtro(6)
	app._ciclar_proporcao()
	await _print_tela("filtro")
	app._ciclar_proporcao()
	app._ciclar_proporcao()
	app._escolher_filtro(0)
	app._mostrar_faixa(app.faixa_filtros)
	app._abrir_ajustes()
	await _print_tela("ajustes")
	app._fechar_ajustes()
	app._abrir_galeria()
	await _print_tela("visor")
	app.galeria.apertado = true
	await app.galeria._tocar()
	assert(app.galeria.tocando)
	print("TOCOU ", app.galeria.quadros.size())
	await create_timer(1.0).timeout
	app.galeria._favoritar()
	app.galeria._trocar_modo()
	app.galeria._info()
	app.galeria.aviso.hide()
	app.galeria._mostrar_grade()
	await _print_tela("grade")
	app.galeria._abrir(1)
	app.galeria._apagar()
	print("TESTE OK ", Store.listar().size())
	quit()
