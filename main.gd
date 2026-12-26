extends Control

const Store = preload("res://store.gd")
const Galeria = preload("res://gallery.gd")

var cam = null
var preview: TextureRect
var textura: ImageTexture
var status: Label
var disparo: Button
var galeria = null
var frontal := false
var ocupado := false

func _ready() -> void:
	_montar_interface()
	_iniciar()

func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 100)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(acao)
	return b

func _montar_interface() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var v := VBoxContainer.new()
	add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_top = 70
	v.offset_bottom = -40

	var topo := HBoxContainer.new()
	v.add_child(topo)
	topo.add_child(_botao("Trocar câmera", _trocar))

	preview = TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(preview)

	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 30)
	status.text = "Abrindo câmera..."
	v.add_child(status)

	disparo = _botao("◉  CAPTURAR LIVE", _capturar)
	disparo.custom_minimum_size = Vector2(0, 140)
	disparo.disabled = true
	v.add_child(disparo)
	v.add_child(_botao("Galeria", _abrir_galeria))

func _iniciar() -> void:
	if not Engine.has_singleton("LiveShotCam"):
		status.text = "Plugin não encontrado. Exporte o APK com Use Gradle Build ligado e o plugin ativado."
		return
	await _pedir("CAMERA")
	await _pedir("RECORD_AUDIO")
	if not _tem("android.permission.CAMERA"):
		status.text = "Sem permissão de câmera. Libere nas configurações e abra de novo."
		return
	cam = Engine.get_singleton("LiveShotCam")
	cam.connect("quadro", _quadro)
	cam.connect("salvo", _salvo)
	cam.connect("erro", _erro)
	cam.abrir(frontal)

func _tem(permissao: String) -> bool:
	return permissao in OS.get_granted_permissions()

func _pedir(nome: String) -> void:
	if not OS.request_permission(nome):
		await get_tree().on_request_permissions_result

func _quadro(dados: PackedByteArray, w: int, h: int) -> void:
	if galeria:
		return
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, dados)
	if textura == null or textura.get_width() != w or textura.get_height() != h:
		textura = ImageTexture.create_from_image(img)
		preview.texture = textura
	else:
		textura.update(img)
	if disparo.disabled and not ocupado:
		disparo.disabled = false
		status.text = "Pronto"

func _capturar() -> void:
	if cam == null or ocupado:
		return
	ocupado = true
	disparo.disabled = true
	status.text = "● LIVE"
	Input.vibrate_handheld(30)
	var nome := "%d_%03d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec() % 1000]
	cam.capturar(ProjectSettings.globalize_path(Store.RAIZ + "/" + nome))

func _salvo(aviso: String) -> void:
	ocupado = false
	disparo.disabled = false
	status.text = aviso

func _erro(aviso: String) -> void:
	ocupado = false
	disparo.disabled = false
	status.text = aviso

func _trocar() -> void:
	if cam == null or ocupado:
		return
	frontal = not frontal
	disparo.disabled = true
	cam.abrir(frontal)

func _abrir_galeria() -> void:
	if ocupado or galeria:
		return
	galeria = Galeria.new()
	galeria.fechada.connect(_fechar_galeria)
	add_child(galeria)

func _fechar_galeria() -> void:
	galeria.queue_free()
	galeria = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if galeria:
			galeria.voltar()
		else:
			get_tree().quit()
