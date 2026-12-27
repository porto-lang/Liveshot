extends Control

const Store = preload("res://store.gd")
const Galeria = preload("res://gallery.gd")
const Config = preload("res://config.gd")
const Botao = preload("res://botao.gd")
const Filtros = preload("res://filtros.gd")
const Ui = preload("res://ui.gd")
const PROPORCOES := ["3:4", "1:1", "9:16"]

var cam = null
var cfg: Dictionary
var preview: TextureRect
var guia: Control
var branco: ColorRect
var textura: ImageTexture
var status: Label
var contagem: Label
var zoom_label: Label
var disparo: Button
var b_flash: Button
var b_timer: Button
var b_prop: Button
var b_filtro: Button
var b_modos: Array = []
var b_zooms: Array = []
var faixa_filtros: ScrollContainer
var faixa_expo: HBoxContainer
var recorte: AtlasTexture
var inclinacao := 0.0
var b_mini: Button
var painel: Control
var galeria = null
var frontal := false
var ocupado := false
var pronta := false
var anel: Tween
var ticket := 0          # cancela a contagem do timer
var zoom := 1.0
var dedos := {}
var pinca_inicial := 0.0
var zoom_inicial := 1.0
var toque_inicio := Vector2.ZERO
var foi_pinca := false

func _ready() -> void:
	cfg = Config.carregar()
	_montar_interface()
	_atualizar_botoes()
	_atualizar_miniatura()
	_iniciar()

func _rotulo(tam: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l

func _cheio(c: Control, pai: Control) -> Control:
	pai.add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return c

func _montar_interface() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	_cheio(fundo, self)

	var v := VBoxContainer.new()
	_cheio(v, self)
	v.offset_top = 56
	v.offset_bottom = -30

	var topo := HBoxContainer.new()
	topo.alignment = BoxContainer.ALIGNMENT_CENTER
	topo.add_theme_constant_override("separation", 30)
	v.add_child(topo)
	b_flash = Botao.new("flash")
	b_flash.pressed.connect(_ciclar_flash)
	topo.add_child(b_flash)
	b_timer = Botao.new("timer")
	b_timer.pressed.connect(_ciclar_timer)
	topo.add_child(b_timer)
	b_prop = Ui.chip("3:4", _ciclar_proporcao)
	topo.add_child(b_prop)
	b_filtro = Ui.chip("Filtros", func(): _mostrar_faixa(faixa_filtros))
	topo.add_child(b_filtro)
	var b_expo := Ui.chip("±EV", func(): _mostrar_faixa(faixa_expo))
	topo.add_child(b_expo)
	var b_ajustes := Botao.new("ajustes")
	b_ajustes.pressed.connect(_abrir_ajustes)
	topo.add_child(b_ajustes)

	var area := Control.new()
	area.size_flags_vertical = SIZE_EXPAND_FILL
	area.clip_contents = true
	v.add_child(area)
	preview = TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = MOUSE_FILTER_IGNORE
	preview.material = Filtros.material(0)
	_cheio(preview, area)
	guia = Control.new()
	guia.mouse_filter = MOUSE_FILTER_IGNORE
	guia.draw.connect(_desenhar_guia)
	guia.resized.connect(guia.queue_redraw)
	_cheio(guia, area)
	contagem = _rotulo(180)
	_cheio(contagem, area)
	status = _rotulo(28)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cheio(status, area)
	status.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	status.text = "Abrindo câmera..."

	faixa_filtros = ScrollContainer.new()
	faixa_filtros.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	faixa_filtros.custom_minimum_size = Vector2(0, 76)
	faixa_filtros.visible = false
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	faixa_filtros.add_child(linha)
	for i in Filtros.NOMES.size():
		var chip := Ui.chip(Filtros.NOMES[i], _escolher_filtro.bind(i))
		chip.mouse_filter = MOUSE_FILTER_PASS
		linha.add_child(chip)
	v.add_child(faixa_filtros)

	faixa_expo = HBoxContainer.new()
	faixa_expo.custom_minimum_size = Vector2(0, 76)
	faixa_expo.visible = false
	var slider := HSlider.new()
	slider.min_value = -1.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(x: float):
		if cam:
			cam.setExposicao(x))
	faixa_expo.add_child(Ui.texto("−", 40))
	faixa_expo.add_child(slider)
	faixa_expo.add_child(Ui.texto("+", 40))
	v.add_child(faixa_expo)

	var zooms := HBoxContainer.new()
	zooms.alignment = BoxContainer.ALIGNMENT_CENTER
	zooms.add_theme_constant_override("separation", 16)
	v.add_child(zooms)
	var folga := Control.new()   # equilibra o rótulo da direita
	folga.custom_minimum_size = Vector2(90, 0)
	zooms.add_child(folga)
	for z in [1.0, 2.0, 4.0]:
		var chip := Ui.chip("%dx" % z, _zoom_para.bind(z))
		zooms.add_child(chip)
		b_zooms.append(chip)
	zoom_label = _rotulo(28)
	zoom_label.custom_minimum_size = Vector2(90, 0)
	zooms.add_child(zoom_label)

	var modos := HBoxContainer.new()
	modos.alignment = BoxContainer.ALIGNMENT_CENTER
	modos.add_theme_constant_override("separation", 30)
	v.add_child(modos)
	for i in 2:
		var chip := Ui.chip(["FOTO", "LIVE"][i], _modo.bind(i == 1))
		modos.add_child(chip)
		b_modos.append(chip)

	var base := HBoxContainer.new()
	base.alignment = BoxContainer.ALIGNMENT_CENTER
	base.add_theme_constant_override("separation", 120)
	v.add_child(base)
	b_mini = Botao.new("miniatura", 140)
	b_mini.pressed.connect(_abrir_galeria)
	base.add_child(b_mini)
	disparo = Botao.new("disparo", 140)
	disparo.disabled = true
	disparo.pressed.connect(_disparar)
	base.add_child(disparo)
	var b_virar := Botao.new("virar", 140)
	b_virar.pressed.connect(_trocar)
	base.add_child(b_virar)

	branco = ColorRect.new()
	branco.color = Color.WHITE
	branco.mouse_filter = MOUSE_FILTER_IGNORE
	branco.visible = false
	_cheio(branco, self)

# ---------- estado ----------
func _atualizar_botoes() -> void:
	b_flash.valor = cfg["flash"]
	b_timer.valor = cfg["timer"]
	disparo.ligado = cfg["live"]
	for b in [b_flash, b_timer, disparo]:
		b.atualizar()
	b_prop.text = PROPORCOES[cfg["proporcao"]]
	Ui.marcar(b_filtro, int(cfg["filtro"]) != 0)
	var chips := faixa_filtros.get_child(0).get_children()
	for i in chips.size():
		Ui.marcar(chips[i], i == int(cfg["filtro"]))
	Ui.marcar(b_modos[0], not cfg["live"])
	Ui.marcar(b_modos[1], cfg["live"])
	Filtros.aplicar(preview.material, cfg["filtro"])
	_recortar()
	guia.queue_redraw()

func _recortar() -> void:
	if textura == null:
		return
	var t := textura.get_size()
	var alvo: float = [t.x / t.y, 1.0, 9.0 / 16.0][cfg["proporcao"]]
	var tam := Vector2(minf(t.x, t.y * alvo), minf(t.y, t.x / alvo)).floor()
	if recorte == null:
		recorte = AtlasTexture.new()
	recorte.atlas = textura
	recorte.region = Rect2(((t - tam) / 2.0).floor(), tam)
	preview.texture = recorte

func _estilo() -> void:
	if cam:
		cam.setEstilo(Filtros.matriz(cfg["filtro"]), cfg["proporcao"])

func _mostrar_faixa(faixa: Control) -> void:
	var abrir := not faixa.visible
	faixa_filtros.visible = false
	faixa_expo.visible = false
	faixa.visible = abrir

func _escolher_filtro(i: int) -> void:
	_mudar("filtro", i)

func _ciclar_proporcao() -> void:
	if not ocupado:
		_mudar("proporcao", (int(cfg["proporcao"]) + 1) % 3)

func _modo(live: bool) -> void:
	if not ocupado:
		_mudar("live", live)

func _zoom_para(z: float) -> void:
	if cam:
		zoom = clampf(z, 1.0, cam.getZoomMax())
		cam.setZoom(zoom)
		zoom_label.text = "%.1fx" % zoom

func _process(_delta: float) -> void:
	if not cfg.get("nivel", false) or galeria or painel:
		return
	var a := Input.get_accelerometer()
	if a.length() < 1.0:
		return
	var ang := atan2(a.x, -a.y)
	if absf(ang) > PI / 2.0:
		ang -= PI * signf(ang)
	inclinacao = lerpf(inclinacao, ang, 0.2)
	guia.queue_redraw()

func _mudar(chave: String, valor) -> void:
	cfg[chave] = valor
	Config.salvar(cfg)
	_atualizar_botoes()
	if cam == null:
		return
	if chave == "flash":
		cam.setFlash(valor)
	elif chave == "som":
		cam.setSom(valor)
	elif chave == "filtro" or chave == "proporcao":
		_estilo()
	elif chave == "espelhar" and frontal:
		_abrir_camera()

func _avisar(texto: String, segundos := 2.0) -> void:
	status.text = texto
	if segundos > 0:
		await get_tree().create_timer(segundos).timeout
		if status.text == texto:
			status.text = ""

func _ciclar_flash() -> void:
	_mudar("flash", (int(cfg["flash"]) + 1) % 3)
	_avisar("Flash " + ["desligado", "automático", "ligado"][cfg["flash"]])

func _ciclar_timer() -> void:
	var proximo: int = {0: 3, 3: 10, 10: 0}.get(int(cfg["timer"]), 0)
	_mudar("timer", proximo)
	_avisar("Timer desligado" if proximo == 0 else "Timer de %d s" % proximo)

# ---------- câmera ----------
func _iniciar() -> void:
	if not Engine.has_singleton("LiveShotCam"):
		status.text = "Plugin da câmera não encontrado."
		return
	await _pedir("CAMERA")
	if cfg["som"]:
		await _pedir("RECORD_AUDIO")
	if not "android.permission.CAMERA" in OS.get_granted_permissions():
		status.text = "Sem permissão de câmera. Libere nas configurações e abra de novo."
		return
	cam = Engine.get_singleton("LiveShotCam")
	cam.connect("quadro", _quadro)
	cam.connect("salvo", _salvo)
	cam.connect("gravado", _gravado)
	cam.connect("livre", _liberar)
	cam.connect("erro", _erro)
	cam.setFlash(cfg["flash"])
	cam.setSom(cfg["som"])
	_estilo()
	_abrir_camera()

func _pedir(nome: String) -> void:
	if not OS.request_permission(nome):
		await get_tree().on_request_permissions_result

func _abrir_camera() -> void:
	pronta = false
	disparo.disabled = true
	zoom = 1.0
	zoom_label.text = ""
	cam.abrir(frontal, frontal and cfg["espelhar"])

func _quadro(dados: PackedByteArray, w: int, h: int) -> void:
	if galeria:
		return
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, dados)
	if textura == null or textura.get_width() != w or textura.get_height() != h:
		textura = ImageTexture.create_from_image(img)
		_recortar()
		guia.queue_redraw()
	else:
		textura.update(img)
	if not pronta:
		pronta = true
		disparo.disabled = ocupado
		if not ocupado:
			status.text = ""

# retângulo onde a imagem aparece dentro da área
func _retangulo() -> Rect2:
	var area := guia.size
	if preview.texture == null:
		return Rect2(Vector2.ZERO, area)
	var t := preview.texture.get_size()
	var tam := t * minf(area.x / t.x, area.y / t.y)
	return Rect2((area - tam) / 2.0, tam)

func _desenhar_guia() -> void:
	var r := _retangulo()
	if cfg.get("grade", false):
		for i in [1, 2]:
			var x: float = r.position.x + r.size.x * i / 3.0
			var y: float = r.position.y + r.size.y * i / 3.0
			guia.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(1, 1, 1, 0.45), 2)
			guia.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.45), 2)
	if cfg.get("nivel", false):
		var c := r.get_center()
		var reto := absf(inclinacao) < 0.02
		var cor := Color(1, 0.82, 0.1) if reto else Color(1, 1, 1, 0.8)
		var d := Vector2.from_angle(inclinacao) * 110
		guia.draw_line(c - d, c + d, cor, 4, true)

# toque foca, pinça dá zoom
func _input(ev: InputEvent) -> void:
	if cam == null or galeria or painel:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if not guia.get_global_rect().has_point(ev.position):
				return
			dedos[ev.index] = ev.position
			if dedos.size() == 1:
				toque_inicio = ev.position
				foi_pinca = false
			elif dedos.size() == 2:
				foi_pinca = true
				pinca_inicial = maxf(1.0, _distancia())
				zoom_inicial = zoom
		elif dedos.has(ev.index):
			dedos.erase(ev.index)
			if dedos.is_empty() and not foi_pinca and ev.position.distance_to(toque_inicio) < 30:
				_focar(ev.position)
	elif ev is InputEventScreenDrag and dedos.has(ev.index):
		dedos[ev.index] = ev.position
		if dedos.size() == 2:
			zoom = clampf(zoom_inicial * _distancia() / pinca_inicial, 1.0, cam.getZoomMax())
			cam.setZoom(zoom)
			zoom_label.text = "%.1fx" % zoom

func _distancia() -> float:
	var p := dedos.values()
	return p[0].distance_to(p[1])

func _focar(pos: Vector2) -> void:
	var local := pos - guia.get_global_rect().position
	var r := _retangulo()
	if not r.has_point(local):
		return
	var u := (local - r.position) / r.size
	if recorte:
		u = (recorte.region.position + u * recorte.region.size) / textura.get_size()
	cam.focar(u.x, u.y)
	var marca := Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.draw_center = false
	estilo.border_color = Color(1, 0.82, 0.1)
	estilo.set_border_width_all(3)
	marca.add_theme_stylebox_override("panel", estilo)
	marca.mouse_filter = MOUSE_FILTER_IGNORE
	marca.size = Vector2(110, 110)
	marca.position = local - marca.size / 2.0
	guia.add_child(marca)
	var t := create_tween()
	t.tween_interval(0.6)
	t.tween_property(marca, "modulate:a", 0.0, 0.3)
	t.tween_callback(marca.queue_free)

# ---------- captura ----------
func _disparar() -> void:
	if cam == null:
		return
	if ocupado:
		return
	if contagem.text != "":
		_cancelar_contagem()
		return
	ticket += 1
	var meu := ticket
	for s in range(int(cfg["timer"]), 0, -1):
		contagem.text = str(s)
		await get_tree().create_timer(1.0).timeout
		if meu != ticket:
			return
	contagem.text = ""
	_capturar()

func _cancelar_contagem() -> void:
	ticket += 1
	contagem.text = ""

func _capturar() -> void:
	if cam == null or ocupado or not pronta:
		return
	ocupado = true
	disparo.disabled = true
	if frontal and int(cfg["flash"]) == 2:
		branco.visible = true   # flash de tela na selfie
		await get_tree().create_timer(0.45).timeout
	if cfg["live"]:
		status.text = "● GRAVANDO"
		anel = create_tween()
		anel.tween_property(disparo, "progresso", 1.0, 1.5 if cfg["longa"] else 0.75).from(0.01)
	else:
		status.text = ""
		if cfg["clique"]:
			cam.tocarClique()
		preview.modulate.a = 0.0   # piscada do obturador
		create_tween().tween_property(preview, "modulate:a", 1.0, 0.25)
	Input.vibrate_handheld(30)
	var nome := "%d_%03d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec() % 1000]
	var janela := 1500 if cfg["longa"] else 750
	cam.capturar(ProjectSettings.globalize_path(Store.RAIZ + "/" + nome), cfg["live"], janela, cfg["galeria"], cfg["alta"])
	if branco.visible:
		await get_tree().create_timer(0.8).timeout
		branco.visible = false

func _parar_anel() -> void:
	if anel:
		anel.kill()
	disparo.progresso = 0.0

# fim da gravação (o salvamento continua em segundo plano)
func _gravado() -> void:
	_parar_anel()
	status.text = "✓ Capturado! Salvando..."
	Input.vibrate_handheld(60)

func _liberar() -> void:
	ocupado = false
	branco.visible = false
	disparo.disabled = not pronta

func _salvo(aviso: String) -> void:
	_atualizar_miniatura()
	if not ocupado:   # não apaga o aviso de uma nova gravação
		_avisar(aviso)

func _erro(aviso: String) -> void:
	_parar_anel()
	_liberar()
	_avisar(aviso, 4.0)

func _trocar() -> void:
	if cam == null or ocupado:
		return
	_cancelar_contagem()
	frontal = not frontal
	_abrir_camera()

# ---------- galeria e ajustes ----------
func _atualizar_miniatura() -> void:
	var itens := Store.listar()
	b_mini.miniatura = null if itens.is_empty() else Store.textura(itens[0] + "/foto.jpg", 200)
	b_mini.atualizar()

func _abrir_galeria() -> void:
	if ocupado or galeria or painel:
		return
	_cancelar_contagem()
	dedos.clear()
	galeria = Galeria.new()
	galeria.camera = cam
	galeria.cfg = cfg
	galeria.fechada.connect(_fechar_galeria)
	add_child(galeria)

func _fechar_galeria() -> void:
	galeria.queue_free()
	galeria = null
	_atualizar_miniatura()

func _abrir_ajustes() -> void:
	if painel or ocupado:
		return
	_cancelar_contagem()
	dedos.clear()
	painel = ColorRect.new()
	painel.color = Color(0.06, 0.06, 0.08, 0.98)
	_cheio(painel, self)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	_cheio(v, painel)
	v.offset_top = 70
	v.offset_left = 36
	v.offset_right = -36
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var voltar := Botao.new("voltar")
	voltar.pressed.connect(_fechar_ajustes)
	topo.add_child(voltar)
	var titulo := _rotulo(40)
	titulo.text = "Ajustes"
	topo.add_child(titulo)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 10)
	rolagem.add_child(lista)
	lista.add_child(Ui.titulo("LIVE PHOTO"))
	_opcao(lista, "som", "Gravar som")
	_opcao(lista, "longa", "Live de 3 s (desligado: 1,5 s)")
	lista.add_child(Ui.titulo("CÂMERA"))
	_opcao(lista, "alta", "Foto em alta (pode travar a live)")
	_opcao(lista, "espelhar", "Espelhar selfie")
	_opcao(lista, "grade", "Grade de enquadramento")
	_opcao(lista, "nivel", "Nível")
	_opcao(lista, "clique", "Som do obturador no modo foto")
	lista.add_child(Ui.titulo("ARQUIVOS"))
	_opcao(lista, "galeria", "Salvar na galeria do celular")
	_opcao(lista, "apagar_copia", "Apagar também da galeria do celular")
	lista.add_child(Ui.titulo("LiveShot 4.0 • funciona offline"))

func _opcao(pai: Control, chave: String, texto: String) -> void:
	var c := CheckButton.new()
	c.text = texto
	c.button_pressed = cfg[chave]
	c.focus_mode = FOCUS_NONE
	c.custom_minimum_size = Vector2(0, 90)
	c.add_theme_font_size_override("font_size", 32)
	for icone in ["checked", "unchecked"]:
		c.add_theme_icon_override(icone, load("res://icones/%s.svg" % icone))
	c.toggled.connect(func(ligado: bool):
		if chave == "som" and ligado:
			await _pedir("RECORD_AUDIO")
		_mudar(chave, ligado))
	pai.add_child(c)

func _fechar_ajustes() -> void:
	painel.queue_free()
	painel = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if galeria:
			galeria.voltar()
		elif painel:
			_fechar_ajustes()
		else:
			get_tree().quit()
