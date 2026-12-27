extends Control

signal fechada

const Store = preload("res://store.gd")
const Botao = preload("res://botao.gd")
const Ui = preload("res://ui.gd")
const MODOS := ["Uma vez", "Loop", "Vai e volta"]

var cfg: Dictionary = {}
var b_fav: Button
var b_modo: Button
var aviso: AcceptDialog
var so_favoritas := false

var camera = null
var itens: Array = []
var indice := 0
var grade: GridContainer
var tela_grade: Control
var visor: Control
var area: Control
var palco: Control
var video: TextureRect
var foto: TextureRect
var legenda: Label
var confirma: ConfirmationDialog
var quadros: Array = []
var fps := 12.0
var tempo := 0.0
var tocando := false
var fade: Tween
var som: AudioStreamPlayer
var dedo_em := Vector2.ZERO
var apertado := false
var deslizando := false
var toque_id := 0
var carga: Thread
var cancelar := false
var tex_video: ImageTexture

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	_cheio(fundo, self)
	som = AudioStreamPlayer.new()
	add_child(som)
	_montar_visor()
	_montar_grade()
	confirma = ConfirmationDialog.new()
	confirma.title = "Apagar"
	confirma.dialog_text = "Apagar esta foto do LiveShot?"
	confirma.ok_button_text = "Apagar"
	confirma.cancel_button_text = "Cancelar"
	confirma.confirmed.connect(_apagar)
	add_child(confirma)
	aviso = AcceptDialog.new()
	aviso.title = "Detalhes"
	add_child(aviso)
	if camera and camera.has_signal("melhorada"):
		camera.connect("melhorada", _melhorada)
	itens = Store.listar()
	if itens.is_empty():
		_mostrar_grade()
	else:
		_abrir(0)

func _cheio(c: Control, pai: Control) -> Control:
	pai.add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return c

func _coluna(pai: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	_cheio(v, pai)
	v.offset_top = 56
	v.offset_bottom = -30
	return v

func _rotulo(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 30)
	return l

func _botao(tipo: String, acao: Callable) -> Button:
	var b := Botao.new(tipo)
	b.pressed.connect(acao)
	return b

func _montar_grade() -> void:
	tela_grade = Control.new()
	_cheio(tela_grade, self)
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	_cheio(fundo, tela_grade)
	var v := _coluna(tela_grade)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	topo.add_child(_botao("voltar", func(): fechada.emit()))
	topo.add_child(_rotulo("Galeria"))
	topo.add_child(Ui.chip("★", func():
		so_favoritas = not so_favoritas
		_mostrar_grade()))
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	grade = GridContainer.new()
	grade.columns = 3
	grade.size_flags_horizontal = SIZE_EXPAND_FILL
	rolagem.add_child(grade)
	tela_grade.visible = false

func _imagem(pai: Control) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	_cheio(t, pai)
	return t

func _montar_visor() -> void:
	visor = Control.new()
	_cheio(visor, self)
	var v := _coluna(visor)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	topo.add_child(_botao("voltar", func(): fechada.emit()))
	legenda = _rotulo("")
	topo.add_child(legenda)
	topo.add_child(_botao("grade", _mostrar_grade))
	area = Control.new()
	area.size_flags_vertical = SIZE_EXPAND_FILL
	area.clip_contents = true
	area.gui_input.connect(_gesto)
	v.add_child(area)
	palco = Control.new()
	palco.mouse_filter = MOUSE_FILTER_IGNORE
	_cheio(palco, area)
	video = _imagem(palco)
	foto = _imagem(palco)
	var extras := HBoxContainer.new()
	extras.alignment = BoxContainer.ALIGNMENT_CENTER
	extras.add_theme_constant_override("separation", 14)
	v.add_child(extras)
	b_modo = Ui.chip(MODOS[cfg.get("modo_play", 0)], _trocar_modo)
	extras.add_child(b_modo)
	extras.add_child(Ui.chip("✦ Melhorar", _melhorar))
	b_fav = Ui.chip("★ Favorita", _favoritar)
	extras.add_child(b_fav)
	extras.add_child(Ui.chip("Info", _info))
	var base := HBoxContainer.new()
	base.alignment = BoxContainer.ALIGNMENT_CENTER
	base.add_theme_constant_override("separation", 220)
	v.add_child(base)
	base.add_child(_botao("enviar", _compartilhar))
	base.add_child(_botao("apagar", func(): confirma.popup_centered()))

func _mostrar_grade() -> void:
	_silenciar()
	for filho in grade.get_children():
		filho.queue_free()
	for i in itens.size():
		var favorita := FileAccess.file_exists(itens[i] + "/fav")
		if so_favoritas and not favorita:
			continue
		var b := TextureButton.new()
		b.texture_normal = Store.textura(itens[i] + "/foto.jpg", 240)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
		b.custom_minimum_size = Vector2(236, 236)
		b.clip_contents = true
		b.mouse_filter = MOUSE_FILTER_PASS
		b.pressed.connect(_abrir.bind(i))
		if favorita:
			var estrela := Ui.texto("★", 44)
			estrela.position = Vector2(12, 4)
			estrela.add_theme_color_override("font_color", Color(1, 0.82, 0.1))
			b.add_child(estrela)
		grade.add_child(b)
	visor.visible = false
	tela_grade.visible = true

func _abrir(i: int) -> void:
	_silenciar()
	_esperar_carga()
	indice = i
	var pasta: String = itens[i]
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta + "/info.json"))
	fps = maxf(1.0, float(info["fps"]))
	quadros.clear()
	foto.texture = Store.textura(pasta + "/foto.jpg")
	foto.modulate.a = 1.0
	video.texture = null
	Ui.marcar(b_fav, FileAccess.file_exists(pasta + "/fav"))
	som.stream = null
	var n := int(info["n"])
	legenda.text = "%s   %d/%d" % ["◎ LIVE" if n > 0 else "FOTO", i + 1, itens.size()]
	palco.position.x = 0
	if FileAccess.file_exists(pasta + "/audio.wav"):
		som.stream = AudioStreamWAV.load_from_file(pasta + "/audio.wav")
	if n > 0:
		carga = Thread.new()
		carga.start(_ler_quadros.bind(pasta, n))
	tela_grade.visible = false
	visor.visible = true

# os quadros são lidos em segundo plano assim que a foto abre
func _ler_quadros(pasta: String, n: int) -> Array:
	var lidos: Array = []
	for i in n:
		if cancelar:
			break
		lidos.append(Image.load_from_file(pasta + "/q%03d.jpg" % i))
	return lidos

func _esperar_carga() -> void:
	if carga:
		cancelar = true
		carga.wait_to_finish()
		carga = null
	cancelar = false

func _receber_quadros() -> void:
	if carga and not carga.is_alive():
		quadros = carga.wait_to_finish()
		carga = null

func _exit_tree() -> void:
	_esperar_carga()

# deslizar troca de foto, segurar toca a live
func _gesto(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			apertado = true
			deslizando = false
			dedo_em = ev.global_position
			toque_id += 1
			var meu := toque_id
			await get_tree().create_timer(0.18).timeout
			if apertado and not deslizando and meu == toque_id:
				_tocar()
		else:
			apertado = false
			var dx: float = ev.global_position.x - dedo_em.x
			if deslizando:
				if absf(dx) > 120 and indice - int(signf(dx)) >= 0 and indice - int(signf(dx)) < itens.size():
					_abrir(indice - int(signf(dx)))
				else:
					create_tween().tween_property(palco, "position:x", 0.0, 0.15)
			else:
				_parar()
	elif ev is InputEventMouseMotion and apertado and not tocando:
		var dx: float = ev.global_position.x - dedo_em.x
		if absf(dx) > 30:
			deslizando = true
		if deslizando:
			palco.position.x = dx

func _tocar() -> void:
	# se ainda está carregando, espera enquanto o dedo estiver na tela
	var meu := toque_id
	while carga and carga.is_alive():
		await get_tree().process_frame
		if meu != toque_id or not apertado:
			return
	_receber_quadros()
	if quadros.is_empty():
		return
	tex_video = ImageTexture.create_from_image(quadros[0])
	video.texture = tex_video
	tempo = 0.0
	tocando = true
	if som.stream:
		som.play()
	Input.vibrate_handheld(20)
	_fade_foto(0.0, 0.12)

func _parar() -> void:
	if not tocando:
		return
	tocando = false
	som.stop()
	_fade_foto(1.0, 0.45)

func _silenciar() -> void:
	apertado = false
	tocando = false
	if som:
		som.stop()
	if fade:
		fade.kill()

func _fade_foto(alfa: float, duracao: float) -> void:
	if fade:
		fade.kill()
	fade = create_tween()
	fade.tween_property(foto, "modulate:a", alfa, duracao).set_trans(Tween.TRANS_SINE)

func _process(delta: float) -> void:
	if not tocando:
		return
	tempo += delta
	var i := int(tempo * fps)
	var n := quadros.size()
	match int(cfg.get("modo_play", 0)):
		1:
			if i >= n and som.stream and not som.playing:
				som.play()
			i %= n
		2:
			var ciclo := maxi(1, 2 * n - 2)
			i %= ciclo
			if i >= n:
				i = ciclo - i
			som.stop()   # o som não toca de trás para frente
	if i >= n:
		_parar()  # acabou o vídeo: a foto volta em fade
	else:
		tex_video.update(quadros[i])

func _compartilhar() -> void:
	if camera:
		camera.compartilhar(ProjectSettings.globalize_path(itens[indice]))

func _trocar_modo() -> void:
	cfg["modo_play"] = (int(cfg.get("modo_play", 0)) + 1) % 3
	b_modo.text = MODOS[cfg["modo_play"]]
	preload("res://config.gd").salvar(cfg)

func _favoritar() -> void:
	var marca: String = itens[indice] + "/fav"
	if FileAccess.file_exists(marca):
		DirAccess.remove_absolute(marca)
	else:
		FileAccess.open(marca, FileAccess.WRITE).store_string("1")
	Ui.marcar(b_fav, FileAccess.file_exists(marca))

func _melhorar() -> void:
	if camera:
		legenda.text = "Melhorando..."
		camera.melhorar(ProjectSettings.globalize_path(itens[indice]))

func _melhorada(texto: String) -> void:
	_abrir(indice)
	legenda.text = texto

func _info() -> void:
	var pasta: String = itens[indice]
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta + "/info.json"))
	var segundos := int(pasta.get_file().get_slice("_", 0))
	var fuso: int = Time.get_time_zone_from_system()["bias"] * 60
	var bytes := 0
	for arquivo in DirAccess.get_files_at(pasta):
		var f := FileAccess.open(pasta + "/" + arquivo, FileAccess.READ)
		bytes += f.get_length()
	var t := foto.texture.get_size()
	aviso.dialog_text = "Data: %s\nFoto: %d × %d\nQuadros: %d (%.0f fps)\nTamanho: %.1f MB" % [
		Time.get_datetime_string_from_unix_time(segundos + fuso, true), t.x, t.y,
		dados["n"], dados["fps"], bytes / 1048576.0]
	aviso.popup_centered()

func _apagar() -> void:
	var uri: String = itens[indice] + "/uri.txt"
	if camera and cfg.get("apagar_copia", false) and FileAccess.file_exists(uri):
		camera.apagarCopia(FileAccess.get_file_as_string(uri))
	Store.apagar(itens[indice])
	itens = Store.listar()
	if itens.is_empty():
		_mostrar_grade()
	else:
		_abrir(mini(indice, itens.size() - 1))

func voltar() -> void:
	if tela_grade.visible and not itens.is_empty():
		_abrir(indice if indice < itens.size() else 0)
	else:
		_silenciar()
		fechada.emit()
