extends Button
# Botão que desenha o próprio ícone (sem depender de emoji)

var tipo := ""
var valor := 0
var ligado := false
var progresso := 0.0:   # anel de gravação da live
	set(v):
		progresso = v
		queue_redraw()
var miniatura: Texture2D

func _init(t := "", tam := 96) -> void:
	tipo = t
	custom_minimum_size = Vector2(tam, tam)
	focus_mode = Control.FOCUS_NONE
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(e, StyleBoxEmpty.new())
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)

func atualizar() -> void:
	queue_redraw()

func _texto(t: String, pos: Vector2, tam: int, cor: Color) -> void:
	var f := ThemeDB.fallback_font
	var larg := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, pos - Vector2(larg / 2.0, -tam * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _draw() -> void:
	var c := size / 2.0
	var amarelo := Color(1, 0.82, 0.1)
	var cor := amarelo if ligado else Color.WHITE
	if disabled:
		cor.a = 0.4
	if button_pressed or is_pressed():
		cor = cor.darkened(0.3)
	match tipo:
		"disparo":
			draw_arc(c, 62, 0, TAU, 64, cor, 7, true)
			draw_circle(c, 50 if not is_pressed() else 44, cor, true, -1.0, true)
			if ligado:
				draw_arc(c, 62, 0, TAU, 64, amarelo, 7, true)
			if progresso > 0.0:
				draw_circle(c, 44, Color(1, 0.23, 0.19), true, -1.0, true)
				draw_arc(c, 62, -PI / 2, -PI / 2 + TAU * progresso, 64, Color(1, 0.23, 0.19), 10, true)
		"miniatura":
			var r := Rect2(c - Vector2(48, 48), Vector2(96, 96))
			draw_rect(r, Color(0.15, 0.15, 0.17))
			if miniatura:
				var t := miniatura.get_size()
				var lado := minf(t.x, t.y)
				draw_texture_rect_region(miniatura, r, Rect2((t - Vector2(lado, lado)) / 2.0, Vector2(lado, lado)))
			draw_rect(r, Color.WHITE, false, 3)
		"virar":
			draw_circle(c, 48, Color(1, 1, 1, 0.14))
			for i in 2:
				var a := PI * i + 0.5
				draw_arc(c, 24, a, a + 2.3, 24, cor, 5, true)
				var p := c + Vector2.from_angle(a + 2.3) * 24
				var d := Vector2.from_angle(a + 2.3 + PI / 2)
				var n := d.orthogonal()
				draw_colored_polygon(PackedVector2Array([p + d * 13, p + n * 9, p - n * 9]), cor)
		"flash":
			var cor_f := amarelo if valor == 2 else Color.WHITE
			draw_colored_polygon(PackedVector2Array([c + Vector2(4, -28), c + Vector2(-16, 4),
				c + Vector2(-2, 4), c + Vector2(-6, 28), c + Vector2(16, -6), c + Vector2(2, -6)]), cor_f)
			if valor == 0:
				draw_line(c + Vector2(-24, -24), c + Vector2(24, 24), Color.WHITE, 5, true)
			elif valor == 1:
				_texto("A", c + Vector2(24, 18), 26, Color.WHITE)
		"timer":
			cor = amarelo if valor > 0 else Color.WHITE
			draw_arc(c, 25, 0, TAU, 40, cor, 4, true)
			if valor > 0:
				_texto(str(valor), c, 24, cor)
			else:
				draw_line(c, c + Vector2(0, -16), cor, 4, true)
				draw_line(c, c + Vector2(11, 6), cor, 4, true)
		"live":
			draw_arc(c + Vector2(-34, 0), 14, 0, TAU, 32, cor, 3, true)
			draw_circle(c + Vector2(-34, 0), 6, cor, true, -1.0, true)
			_texto("LIVE", c + Vector2(18, 0), 30, cor)
			if not ligado:
				draw_line(c + Vector2(-50, 16), c + Vector2(-18, -16), cor, 3, true)
		"ajustes":
			draw_arc(c, 17, 0, TAU, 32, cor, 8, true)
			for i in 8:
				var v := Vector2.from_angle(TAU * i / 8.0)
				draw_line(c + v * 18, c + v * 28, cor, 8, true)
		"voltar":
			draw_polyline(PackedVector2Array([c + Vector2(8, -22), c + Vector2(-14, 0), c + Vector2(8, 22)]), cor, 6, true)
		"grade":
			for x in 2:
				for y in 2:
					draw_rect(Rect2(c + Vector2(x * 26 - 24, y * 26 - 24), Vector2(21, 21)), cor, false, 4)
		"enviar":
			var pts := [c + Vector2(-18, 0), c + Vector2(16, -20), c + Vector2(16, 20)]
			draw_line(pts[0], pts[1], cor, 4, true)
			draw_line(pts[0], pts[2], cor, 4, true)
			for p in pts:
				draw_circle(p, 9, cor, true, -1.0, true)
		"apagar":
			draw_line(c + Vector2(-24, -18), c + Vector2(24, -18), cor, 5, true)
			draw_line(c + Vector2(-8, -26), c + Vector2(8, -26), cor, 5, true)
			draw_polyline(PackedVector2Array([c + Vector2(-17, -18), c + Vector2(-13, 25),
				c + Vector2(13, 25), c + Vector2(17, -18)]), cor, 5, true)
