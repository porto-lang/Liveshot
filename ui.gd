extends RefCounted
# Peças visuais reaproveitadas

static func _fundo(cor: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(32)
	s.content_margin_left = 20
	s.content_margin_right = 20
	return s

static func chip(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(72, 64)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 26)
	marcar(b, false)
	b.pressed.connect(acao)
	return b

static func marcar(b: Button, ligado: bool) -> void:
	var cor := Color(1, 0.82, 0.1) if ligado else Color(1, 1, 1, 0.13)
	for e in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(e, _fundo(cor.darkened(0.25) if e == "pressed" else cor))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var letra := Color.BLACK if ligado else Color.WHITE
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(e, letra)

static func texto(t: String, tam: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	return l

static func titulo(t: String) -> Label:
	var l := texto(t, 24)
	l.add_theme_color_override("font_color", Color(1, 0.82, 0.1))
	l.custom_minimum_size = Vector2(0, 60)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l
