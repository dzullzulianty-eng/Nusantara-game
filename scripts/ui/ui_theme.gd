# Tema menu: kayu gelap dan emas
extends RefCounted
const GOLD := Color(0.96, 0.82, 0.46)

static func box(bg: Color, border := Color(0.72, 0.56, 0.24), pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(pad)
	return s

static func make() -> Theme:
	var t := Theme.new()
	var styles := {"normal": Color(0.28, 0.18, 0.09, 0.96), "hover": Color(0.40, 0.26, 0.12), "pressed": Color(0.14, 0.09, 0.05), "disabled": Color(0.16, 0.13, 0.11, 0.9)}
	for k in styles:
		t.set_stylebox(k, "Button", box(styles[k], Color(0.35, 0.3, 0.22) if k == "disabled" else Color(0.72, 0.56, 0.24), 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.5, 0.42))
	t.set_color("font_color", "Label", Color(0.97, 0.91, 0.74))
	t.set_stylebox("panel", "PanelContainer", box(Color(0.09, 0.055, 0.03, 0.86), Color(0.72, 0.56, 0.24), 20))
	t.set_stylebox("background", "ProgressBar", box(Color(0.1, 0.06, 0.03), Color(0.72, 0.56, 0.24), 0))
	t.set_stylebox("fill", "ProgressBar", box(Color(0.90, 0.68, 0.24), Color(0.96, 0.82, 0.46), 0))
	return t

# latar bergambar yang memenuhi layar; mengembalikan akar bertema
static func backdrop(layer: Node, shade: float) -> Control:
	var root := Control.new()
	root.theme = make()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = load("res://art/menu_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.06, shade)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return root

static func text(p: Node, s: String, size: int, color = null) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.03))
	if color != null:
		l.add_theme_color_override("font_color", color)
	p.add_child(l)
	return l
