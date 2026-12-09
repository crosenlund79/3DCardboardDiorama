class_name DemoUI
extends CanvasLayer
## Minimal control surface for the visual pilot, styled like a game's card UI.

const FONT_UI := preload("res://art/fonts/BarlowCondensed-Medium.ttf")
const FONT_UI_BOLD := preload("res://art/fonts/BarlowCondensed-SemiBold.ttf")
const FONT_TITLE := preload("res://art/fonts/IMFellEnglishSC.ttf")

const CREAM := Color(0.91, 0.86, 0.75)
const DIM := Color(0.62, 0.58, 0.5)
const ACCENT := Color(0.85, 0.38, 0.25)
const GOLD := Color(0.86, 0.7, 0.42)

var main: Node
var root: Control
var perf_label: Label
var sel_label: Label
var target_label: Label
var cards := {}
var panel: PanelContainer
var panel_body: Control
var toggles := {}
var _acc := 0.0
var _frames := 0
var _ft_avg := 16.6


func setup(m: Node) -> void:
	main = m
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	_title_card()
	_side_panel()
	_card_bar()
	_hint_line()
	refresh_selection()


func toggle_hidden() -> void:
	root.visible = not root.visible


# ------------------------------------------------------------------ theme

func _box(bg: Color, border: Color, bw := 1, margin := 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(2)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.7
	s.content_margin_bottom = margin * 0.7
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	return s


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT_UI
	t.default_font_size = 17
	t.set_color("font_color", "Label", CREAM)
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.065, 0.058, 0.056, 0.9), Color(0.36, 0.3, 0.22, 0.9)))
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var c := Color(0.12, 0.105, 0.095, 0.96)
		var bc := Color(0.38, 0.31, 0.22)
		if st == "hover":
			c = Color(0.19, 0.16, 0.13, 1.0)
			bc = GOLD
		elif st in ["pressed", "hover_pressed"]:
			c = Color(0.32, 0.17, 0.12, 1.0)
			bc = ACCENT
		elif st == "focus":
			c = Color(0, 0, 0, 0)
			bc = Color(GOLD.r, GOLD.g, GOLD.b, 0.5)
		var b := _box(c, bc, 1, 8)
		b.shadow_size = 0
		t.set_stylebox(st, "Button", b)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color(1, 0.95, 0.85))
	t.set_color("font_pressed_color", "Button", Color(1, 0.92, 0.82))
	t.set_font("font", "Button", FONT_UI_BOLD)
	t.set_font_size("font_size", "Button", 16)
	t.set_color("font_color", "CheckBox", CREAM)
	t.set_color("font_hover_color", "CheckBox", Color(1, 0.95, 0.85))
	t.set_color("font_pressed_color", "CheckBox", CREAM)
	t.set_font_size("font_size", "CheckBox", 16)
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		t.set_stylebox(st, "CheckBox", empty)
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color(0.25, 0.21, 0.17)
	slider.content_margin_top = 2
	slider.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", slider)
	var area := StyleBoxFlat.new()
	area.bg_color = Color(0.72, 0.5, 0.3)
	area.content_margin_top = 2
	area.content_margin_bottom = 2
	t.set_stylebox("grabber_area", "HSlider", area)
	t.set_stylebox("grabber_area_highlight", "HSlider", area)
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	return t


func _label(text: String, size := 16, col := CREAM, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font:
		l.add_theme_font_override("font", font)
	return l


func _section(text: String) -> Label:
	var l := _label(text.to_upper(), 14, DIM, FONT_UI_BOLD)
	l.add_theme_constant_override("line_spacing", 0)
	return l


# ------------------------------------------------------------------ title card

func _title_card() -> void:
	var pc := PanelContainer.new()
	pc.position = Vector2(18, 16)
	root.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pc.add_child(v)
	var t := _label("The Tabletop Diorama", 34, ACCENT, FONT_TITLE)
	v.add_child(t)
	var s := _label("Visual pilot   /   Godot 4.5   /   every asset painted & built in code", 15, CREAM)
	v.add_child(s)
	perf_label = _label("", 14, DIM, FONT_UI_BOLD)
	v.add_child(perf_label)


func _process(delta: float) -> void:
	_acc += delta
	_frames += 1
	_ft_avg = lerpf(_ft_avg, delta * 1000.0, 0.05)
	if _acc > 0.35 and perf_label:
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var prim := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		perf_label.text = "FPS %d     FRAME %.1f ms     DRAW CALLS %d     TRIS %.0fk" % [
			Engine.get_frames_per_second(), _ft_avg, dc, prim / 1000.0]
		_acc = 0.0


# ------------------------------------------------------------------ side panel

func _side_panel() -> void:
	panel = PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -318
	panel.offset_right = -16
	panel.offset_top = 16
	panel.anchor_bottom = 1.0
	panel.offset_bottom = -150
	root.add_child(panel)
	var outer := VBoxContainer.new()
	panel.add_child(outer)
	var head := HBoxContainer.new()
	outer.add_child(head)
	var title := _label("Controls", 22, GOLD, FONT_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var collapse := Button.new()
	collapse.text = "–"
	collapse.custom_minimum_size = Vector2(30, 0)
	head.add_child(collapse)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	panel_body = scroll
	collapse.pressed.connect(func():
		scroll.visible = not scroll.visible
		collapse.text = "–" if scroll.visible else "+"
		panel.anchor_bottom = 1.0 if scroll.visible else 0.0
		panel.offset_bottom = -150 if scroll.visible else 70)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	scroll.add_child(v)

	# camera
	v.add_child(_section("Camera"))
	var g := GridContainer.new()
	g.columns = 3
	v.add_child(g)
	for p in [["1  Tactical", "tactical"], ["2  Cinematic", "cinematic"], ["3  Close-up", "closeup"]]:
		var b := Button.new()
		b.text = p[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): main.rig.apply_preset(p[1]))
		g.add_child(b)
	v.add_child(_check("Orthographic projection  (P)", false, func(on): main.rig.set_orthographic(on), "ortho"))
	v.add_child(_check("Dynamic wall cut-away  (U)", true, func(on): main.rig.cutaway_enabled = on, "cutaway"))
	v.add_child(_slider_row("Field of view", 18.0, 60.0, main.rig.fov, func(x): main.rig.fov = x))
	v.add_child(_label("Q/E rotate · R/F tilt · WASD pan · Z/X zoom", 14, DIM))
	v.add_child(HSeparator.new())

	# animation
	v.add_child(_section("Figures & animation"))
	sel_label = _label("", 17, CREAM, FONT_UI_BOLD)
	v.add_child(sel_label)
	target_label = _label("", 14, DIM)
	v.add_child(target_label)
	var ag := GridContainer.new()
	ag.columns = 2
	v.add_child(ag)
	var acts := [
		["Turn around  (T)", func(): main.do_turn()],
		["Melee lunge  (V)", func(): main.do_melee()],
		["Ranged attack  (B)", func(): main.do_ranged()],
		["Take a hit  (N)", func(): main.do_hit()],
		["Defeat / revive  (G)", func(): main.do_defeat_toggle()],
		["Face camera  (C)", func(): main.face_camera_all()],
		["Play showcase  (Space)", func(): main.play_showcase()],
		["Reset  (Backspace)", func(): main.reset_scene()],
	]
	for a in acts:
		var b := Button.new()
		b.text = a[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(a[1])
		ag.add_child(b)
	v.add_child(_check("Idle sway  (O)", true, func(on): Standee.idle_enabled = on, "idle"))
	v.add_child(_label("Click floor or I/J/K/L to move · Tab cycles", 14, DIM))
	v.add_child(HSeparator.new())

	# lighting & post
	v.add_child(_section("Lighting & post-processing"))
	var post: PostStack = main.post
	for k in ["torches", "ambient", "shadows", "ssao", "ssil", "haze", "volumetric", "glow", "dof", "grade", "vignette", "grain", "aberration", "exposure"]:
		var s: Dictionary = post.settings[k]
		var key: String = k
		v.add_child(_check(s.label, s.on, func(on): post.set_on(key, on), "post_" + key))
		if k != "shadows":
			v.add_child(_slider_row("", s.min, s.max, s.value, func(x): post.set_value(key, x)))
	var both := HBoxContainer.new()
	v.add_child(both)
	var off := Button.new()
	off.text = "All post off"
	off.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var snap := [null]
	off.pressed.connect(func():
		snap[0] = post.snapshot()
		post.all_post_off()
		_sync_post())
	both.add_child(off)
	var on := Button.new()
	on.text = "Restore"
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	on.pressed.connect(func():
		if snap[0] != null:
			post.restore(snap[0])
		_sync_post())
	both.add_child(on)


func _sync_post() -> void:
	for k in main.post.settings.keys():
		if toggles.has("post_" + k):
			toggles["post_" + k].set_pressed_no_signal(main.post.settings[k].on)


func _check(text: String, on: bool, cb: Callable, key := "") -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.toggled.connect(cb)
	c.focus_mode = Control.FOCUS_NONE
	if key != "":
		toggles[key] = c
	return c


func _slider_row(text: String, mn: float, mx: float, val: float, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	if text != "":
		var l := _label(text, 15, DIM)
		l.custom_minimum_size = Vector2(90, 0)
		h.add_child(l)
	else:
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(26, 0)
		h.add_child(pad)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = (mx - mn) / 200.0
	s.value = val
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(cb)
	h.add_child(s)
	return h


# ------------------------------------------------------------------ card bar

func _card_bar() -> void:
	var bar := HBoxContainer.new()
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -132
	bar.offset_bottom = -34
	bar.offset_left = 18
	bar.add_theme_constant_override("separation", 10)
	root.add_child(bar)
	for f: Standee in main.figures:
		var card := Button.new()
		card.custom_minimum_size = Vector2(232, 96)
		card.focus_mode = Control.FOCUS_NONE
		card.toggle_mode = false
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 8
		h.offset_top = 8
		h.offset_right = -8
		h.offset_bottom = -8
		h.add_theme_constant_override("separation", 10)
		card.add_child(h)
		var por := TextureRect.new()
		por.texture = main.portrait(f.get_meta("id"))
		por.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		por.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		por.custom_minimum_size = Vector2(66, 78)
		por.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(por)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		var n := _label(f.display_name, 19, CREAM, FONT_UI_BOLD)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(n)
		var st := _label(f.subtitle, 13, DIM)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.autowrap_mode = TextServer.AUTOWRAP_WORD
		st.custom_minimum_size = Vector2(130, 0)
		v.add_child(st)
		var tag := _label("HERO" if f.team == "hero" else "MONSTER", 12, Color(0.45, 0.68, 0.7) if f.team == "hero" else Color(0.85, 0.42, 0.32), FONT_UI_BOLD)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tag)
		var who := f
		card.pressed.connect(func():
			if Input.is_key_pressed(KEY_SHIFT):
				main.target_override = who
				refresh_selection()
			else:
				main.select(who)
				main.rig.focus_on(who.global_position + Vector3(0, 0.4, 0)))
		bar.add_child(card)
		cards[f] = {"button": card, "tag": tag}


func _hint_line() -> void:
	var l := _label("LEFT-CLICK  select figure / move to tile     SHIFT-CLICK  choose target     RIGHT-DRAG  orbit     WHEEL  zoom     H  hide UI     1 2 3  camera presets",
			13, DIM, FONT_UI_BOLD)
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_top = -28
	l.offset_left = 20
	root.add_child(l)


func refresh_selection() -> void:
	if sel_label == null:
		return
	var s: Standee = main.selected
	var t: Standee = main.current_target()
	sel_label.text = "Selected:  %s" % (s.display_name if s else "—")
	target_label.text = "Target:  %s   (shift-click a figure to choose)" % (t.display_name if t else "—")
	for f in cards.keys():
		var b: Button = cards[f].button
		var border := GOLD if f == s else (ACCENT if f == t else Color(0.36, 0.3, 0.22))
		var bg := Color(0.16, 0.13, 0.1, 0.97) if f == s else Color(0.08, 0.07, 0.065, 0.92)
		var sb := _box(bg, border, 2 if f == s or f == t else 1, 8)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", _box(bg.lightened(0.06), GOLD, 2, 8))
	if toggles.has("cutaway"):
		toggles.cutaway.set_pressed_no_signal(main.rig.cutaway_enabled)
	if toggles.has("idle"):
		toggles.idle.set_pressed_no_signal(Standee.idle_enabled)
	if toggles.has("ortho"):
		toggles.ortho.set_pressed_no_signal(main.rig.orthographic)
