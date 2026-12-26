extends Control

signal fechada

const Store = preload("res://store.gd")

var grade: GridContainer
var lista_tela: Control
var visor: Control
var video: TextureRect
var foto: TextureRect
var vazio: Label
var quadros: Array = []
var fps := 12.0
var tempo := 0.0
var tocando := false
var pasta_aberta := ""
var fade: Tween
var som: AudioStreamPlayer

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	som = AudioStreamPlayer.new()
	add_child(som)
	_montar_lista()
	_montar_visor()
	_atualizar()

func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 100)
	b.add_theme_font_size_override("font_size", 34)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.pressed.connect(acao)
	return b

func _caixa(pai: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	pai.add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_top = 70
	v.offset_bottom = -40
	return v

func _montar_lista() -> void:
	lista_tela = Control.new()
	add_child(lista_tela)
	lista_tela.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := _caixa(lista_tela)
	v.add_child(_botao("Voltar à câmera", func(): fechada.emit()))
	vazio = Label.new()
	vazio.text = "Nenhuma Live Photo ainda"
	vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vazio.add_theme_font_size_override("font_size", 30)
	v.add_child(vazio)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	grade = GridContainer.new()
	grade.columns = 3
	grade.size_flags_horizontal = SIZE_EXPAND_FILL
	rolagem.add_child(grade)

func _imagem(pai: Control) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = MOUSE_FILTER_IGNORE
	pai.add_child(t)
	t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return t

func _montar_visor() -> void:
	visor = Control.new()
	visor.visible = false
	add_child(visor)
	visor.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := _caixa(visor)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	topo.add_child(_botao("Voltar", _fechar_visor))
	topo.add_child(_botao("Apagar", _apagar))
	var area := Control.new()
	area.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(area)
	video = _imagem(area)
	foto = _imagem(area)
	var toque := Button.new()
	toque.flat = true
	toque.focus_mode = FOCUS_NONE
	for estado in ["normal", "hover", "pressed", "focus"]:
		toque.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	area.add_child(toque)
	toque.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	toque.button_down.connect(_tocar)
	toque.button_up.connect(_parar)
	var dica := Label.new()
	dica.text = "◎ LIVE  •  segure a foto"
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_font_size_override("font_size", 30)
	v.add_child(dica)

func _atualizar() -> void:
	for filho in grade.get_children():
		filho.queue_free()
	var itens := Store.listar()
	vazio.visible = itens.is_empty()
	for pasta in itens:
		var b := TextureButton.new()
		b.texture_normal = Store.textura(pasta + "/foto.jpg", 240)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
		b.custom_minimum_size = Vector2(232, 300)
		b.clip_contents = true
		b.mouse_filter = MOUSE_FILTER_PASS
		b.pressed.connect(_abrir.bind(pasta))
		grade.add_child(b)

func _abrir(pasta: String) -> void:
	pasta_aberta = pasta
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta + "/info.json"))
	fps = float(info["fps"])
	quadros.clear()
	for i in int(info["n"]):
		quadros.append(Store.textura(pasta + "/q%03d.jpg" % i))
	foto.texture = Store.textura(pasta + "/foto.jpg")
	foto.modulate.a = 1.0
	video.texture = null
	som.stream = null
	if FileAccess.file_exists(pasta + "/audio.wav"):
		som.stream = AudioStreamWAV.load_from_file(pasta + "/audio.wav")
	lista_tela.visible = false
	visor.visible = true

func _tocar() -> void:
	if quadros.is_empty():
		return
	tempo = 0.0
	tocando = true
	video.texture = quadros[0]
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
	if i >= quadros.size():
		_parar()  # acabou o vídeo: a foto volta em fade
	else:
		video.texture = quadros[i]

func _fechar_visor() -> void:
	som.stop()
	tocando = false
	quadros.clear()
	visor.visible = false
	lista_tela.visible = true

func _apagar() -> void:
	Store.apagar(pasta_aberta)
	_fechar_visor()
	_atualizar()

func voltar() -> void:
	if visor.visible:
		_fechar_visor()
	else:
		fechada.emit()
