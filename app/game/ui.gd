extends CanvasLayer
## Interfaz del juego: tarjetas, organizador, Leif, editor, ajustes y avisos.

var main: Node
var store: Node
var theme_: Theme
var root: Control
var F_BODY: FontFile
var F_BOLD: FontFile
var F_HEAD: FontFile
const GOLD := Color(0.95, 0.80, 0.52)
const INK := Color(0.93, 0.91, 0.86)
const MUT := Color(0.66, 0.66, 0.64)
const ORANGE := Color(0.91, 0.53, 0.23)

var lbl_village: Label
var lbl_rank: Label
var bar_rank: ProgressBar
var lbl_stats: Label
var lbl_wx: Label
var lbl_wx2: Label
var lbl_load: Label
var bar_load: ProgressBar
var org: PanelContainer
var org_tabs: HBoxContainer
var org_list: VBoxContainer
var org_tab = "hoy"
var leif_panel: PanelContainer
var chat: VBoxContainer
var chat_scroll: ScrollContainer
var ask_in: LineEdit
var btn_mic: Button
var btn_voice: Button
var mic_status: Label
var quick: LineEdit
var toast_box: PanelContainer
var toast_lbl: Label
var modal: Control
var intro: Control

func setup(m: Node) -> void:
	main = m
	store = m.store
	F_BODY = load("res://fonts/AlegreyaSans-Regular.ttf")
	F_BOLD = load("res://fonts/AlegreyaSans-Bold.ttf")
	F_HEAD = load("res://fonts/Alegreya.ttf")
	_theme()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_
	add_child(root)
	_top()
	_organizer()
	_leif()
	_quick()
	_toast()
	store.changed.connect(refresh)
	refresh()

# ---------- tema ----------
func _sb(bg: Color, radius := 14, border := Color(1, 1, 1, 0.07), pad := 14) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(1)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

func _theme() -> void:
	theme_ = Theme.new()
	theme_.default_font = F_BODY
	theme_.default_font_size = 17
	var glass = _sb(Color(0.06, 0.07, 0.09, 0.84), 16)
	glass.shadow_color = Color(0, 0, 0, 0.35)
	glass.shadow_size = 18
	theme_.set_stylebox("panel", "PanelContainer", glass)
	theme_.set_color("font_color", "Label", INK)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var c = {"normal": Color(1, 1, 1, 0.06), "hover": Color(1, 1, 1, 0.13), "pressed": Color(1, 1, 1, 0.2), "focus": Color(1, 1, 1, 0.08), "disabled": Color(1, 1, 1, 0.03)}[st] as Color
		var b = _sb(c, 10, Color(1, 1, 1, 0.1 if st != "focus" else 0.35), 10)
		b.content_margin_top = 7
		b.content_margin_bottom = 7
		theme_.set_stylebox(st, "Button", b)
		var p = _sb(ORANGE.lightened(0.12 if st == "hover" else 0.0).darkened(0.15 if st == "pressed" else 0.0), 10, Color(1, 0.8, 0.6, 0.3), 12)
		p.content_margin_top = 7
		p.content_margin_bottom = 7
		theme_.set_stylebox(st, "Primary", p)
	theme_.set_type_variation("Primary", "Button")
	theme_.set_color("font_color", "Button", INK)
	theme_.set_color("font_hover_color", "Button", Color.WHITE)
	theme_.set_color("font_pressed_color", "Button", GOLD)
	theme_.set_color("font_color", "Primary", Color(0.12, 0.07, 0.03))
	theme_.set_color("font_hover_color", "Primary", Color(0.1, 0.05, 0.0))
	theme_.set_color("font_pressed_color", "Primary", Color(0.1, 0.05, 0.0))
	theme_.set_font("font", "Primary", F_BOLD)
	theme_.set_font("font", "Button", F_BOLD)
	var le = _sb(Color(0, 0, 0, 0.35), 10, Color(1, 1, 1, 0.12), 10)
	theme_.set_stylebox("normal", "LineEdit", le)
	var lef = _sb(Color(0, 0, 0, 0.45), 10, GOLD.darkened(0.2), 10)
	theme_.set_stylebox("focus", "LineEdit", lef)
	theme_.set_color("font_color", "LineEdit", INK)
	theme_.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.38))
	theme_.set_color("caret_color", "LineEdit", GOLD)
	theme_.set_stylebox("normal", "TextEdit", le)
	theme_.set_stylebox("focus", "TextEdit", lef)
	theme_.set_color("font_color", "TextEdit", INK)
	theme_.set_stylebox("normal", "OptionButton", _sb(Color(0, 0, 0, 0.35), 10, Color(1, 1, 1, 0.12), 10))
	theme_.set_stylebox("hover", "OptionButton", _sb(Color(0, 0, 0, 0.45), 10, Color(1, 1, 1, 0.2), 10))
	theme_.set_stylebox("panel", "PopupMenu", _sb(Color(0.08, 0.09, 0.11, 0.97), 10, Color(1, 1, 1, 0.12), 8))
	theme_.set_color("font_color", "PopupMenu", INK)
	var bg = _sb(Color(1, 1, 1, 0.1), 4, Color(0, 0, 0, 0), 0)
	var fill = _sb(GOLD, 4, Color(0, 0, 0, 0), 0)
	theme_.set_stylebox("background", "ProgressBar", bg)
	theme_.set_stylebox("fill", "ProgressBar", fill)
	theme_.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	var grab = _sb(Color(1, 1, 1, 0.18), 4, Color(0, 0, 0, 0), 0)
	theme_.set_stylebox("grabber", "VScrollBar", grab)
	theme_.set_stylebox("grabber_highlight", "VScrollBar", grab)
	theme_.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	theme_.set_constant("separation", "VBoxContainer", 8)
	theme_.set_constant("separation", "HBoxContainer", 8)

func _label(text: String, size := 17, color := INK, font: Font = null) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l

func _btn(text: String, cb: Callable, primary := false) -> Button:
	var b = Button.new()
	b.text = text
	if primary:
		b.theme_type_variation = "Primary"
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	return b

func _panel(anchor: int, pos: Vector2, size: Vector2) -> PanelContainer:
	var p = PanelContainer.new()
	p.set_anchors_preset(anchor)
	p.custom_minimum_size = size
	p.position = pos
	root.add_child(p)
	return p

# ---------- parte superior ----------
func _top() -> void:
	var left = PanelContainer.new()
	left.position = Vector2(18, 18)
	left.custom_minimum_size = Vector2(300, 0)
	root.add_child(left)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	left.add_child(v)
	lbl_village = _label("FarToTheWest", 30, GOLD, F_HEAD)
	v.add_child(lbl_village)
	lbl_rank = _label("", 15, MUT, F_BOLD)
	v.add_child(lbl_rank)
	bar_rank = ProgressBar.new()
	bar_rank.custom_minimum_size = Vector2(0, 6)
	bar_rank.show_percentage = false
	v.add_child(bar_rank)
	lbl_stats = _label("", 15, MUT)
	v.add_child(lbl_stats)
	# tiempo y carga
	var mid = PanelContainer.new()
	mid.position = Vector2(334, 18)
	root.add_child(mid)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	mid.add_child(h)
	var wv = VBoxContainer.new()
	wv.add_theme_constant_override("separation", 0)
	h.add_child(wv)
	lbl_wx = _label("Madrid", 24, INK, F_HEAD)
	wv.add_child(lbl_wx)
	lbl_wx2 = _label("Cargando el tiempo…", 14, MUT)
	wv.add_child(lbl_wx2)
	var sep = VSeparator.new()
	h.add_child(sep)
	var lv = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	h.add_child(lv)
	lv.add_child(_label("Carga 7 días", 13, MUT))
	lbl_load = _label("", 22, INK, F_BOLD)
	lv.add_child(lbl_load)
	bar_load = ProgressBar.new()
	bar_load.custom_minimum_size = Vector2(150, 5)
	bar_load.show_percentage = false
	lv.add_child(bar_load)
	# botones
	var right = PanelContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.position = Vector2(-18, 18)
	root.add_child(right)
	var bh = HBoxContainer.new()
	right.add_child(bh)
	bh.add_child(_btn("Añadir", func(): open_editor("task"), true))
	bh.add_child(_btn("Organizador", func(): org.visible = not org.visible))
	bh.add_child(_btn("Leif", func(): leif_panel.visible = not leif_panel.visible; if leif_panel.visible: ask_in.grab_focus()))
	bh.add_child(_btn("Mi pueblo", open_settings))

# ---------- organizador ----------
func _organizer() -> void:
	org = PanelContainer.new()
	org.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	org.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	org.offset_left = -430
	org.offset_right = -18
	org.offset_top = 92
	org.offset_bottom = -96
	root.add_child(org)
	var v = VBoxContainer.new()
	org.add_child(v)
	var hh = HBoxContainer.new()
	v.add_child(hh)
	var t = _label("Organizador", 26, GOLD, F_HEAD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(t)
	hh.add_child(_btn("×", func(): org.visible = false))
	var tabs_scroll = ScrollContainer.new()
	tabs_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tabs_scroll.custom_minimum_size = Vector2(0, 44)
	v.add_child(tabs_scroll)
	org_tabs = HBoxContainer.new()
	org_tabs.add_theme_constant_override("separation", 4)
	tabs_scroll.add_child(org_tabs)
	for tab in [["hoy", "Hoy"], ["semana", "Semana"], ["todas", "Todas"], ["proyectos", "Proyectos"], ["ideas", "Ideas"], ["habitos", "Hábitos"], ["hechas", "Hechas"]]:
		var b = _btn(tab[1], func(): org_tab = tab[0]; refresh())
		b.name = tab[0]
		b.toggle_mode = true
		org_tabs.add_child(b)
	var sc = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	org_list = VBoxContainer.new()
	org_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	org_list.add_theme_constant_override("separation", 6)
	sc.add_child(org_list)
	org.visible = false

func _row(it: Dictionary) -> Control:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.045), 12, Color(1, 1, 1, 0.06), 10))
	var h = HBoxContainer.new()
	p.add_child(h)
	var type = str(it.get("type"))
	if type in ["task", "habit"]:
		var done: bool = it.get("done", false) if type == "task" else it.get("log", {}).has(store.today())
		var c = _btn("✓" if done else "", func(): store.complete(it); main.on_completed(it))
		c.custom_minimum_size = Vector2(34, 34)
		c.tooltip_text = "Marcar como hecha"
		if done:
			c.add_theme_color_override("font_color", GOLD)
		h.add_child(c)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var title = _label(str(it.get("title", "")), 17, INK, F_BOLD)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(200, 0)
	v.add_child(title)
	var sub = []
	if type == "task":
		var pid = str(it.get("projectId", ""))
		if pid != "" and store.items.has(pid):
			sub.append(store.items[pid]["title"])
		if str(it.get("due", "")) != "":
			sub.append(main.leif.nice_date(str(it["due"])))
		sub.append("prioridad " + str(it.get("priority", "media")))
		sub.append(str(snappedf(float(it.get("hours", 1)), 0.25)) + " h")
		if str(it.get("repeat", "")) != "":
			sub.append("se repite: " + str(it["repeat"]))
	elif type == "project":
		var pr: Vector2i = store.project_progress(it)
		sub.append("%d de %d tareas hechas" % [pr.x, pr.y])
	elif type == "habit":
		sub.append("racha de %d días" % store.habit_streak(it))
	elif type == "idea":
		sub.append("barco en el fiordo")
	var s = _label(" · ".join(sub), 14, MUT)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(s)
	if type == "task" and str(it.get("due", "")) != "" and str(it["due"]) < store.today() and not it.get("done", false):
		s.add_theme_color_override("font_color", Color(1, 0.55, 0.4))
	if type == "task" and not it.get("done", false):
		var b = _btn("Mañana", func(): store.postpone(it))
		b.tooltip_text = "Pasar a mañana"
		h.add_child(b)
	var e = _btn("···", func(): main.world.focus(it["id"]); open_editor(type, it))
	e.tooltip_text = "Ver y editar"
	h.add_child(e)
	return p

# ---------- Leif ----------
func _leif() -> void:
	leif_panel = PanelContainer.new()
	leif_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	leif_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	leif_panel.offset_left = 18
	leif_panel.offset_right = 470
	leif_panel.offset_top = -470
	leif_panel.offset_bottom = -18
	root.add_child(leif_panel)
	var v = VBoxContainer.new()
	leif_panel.add_child(v)
	var hh = HBoxContainer.new()
	v.add_child(hh)
	var tv = VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(tv)
	tv.add_child(_label("Leif", 26, GOLD, F_HEAD))
	var st = _label("Tu consejero junto a la hoguera", 13, MUT)
	st.name = "AiState"
	tv.add_child(st)
	btn_voice = _btn("Voz: sí", func():
		main.voice.enabled = not main.voice.enabled
		store.set_setting("voiceOn", main.voice.enabled)
		if not main.voice.enabled: main.voice.stop()
		_voice_btn())
	hh.add_child(btn_voice)
	hh.add_child(_btn("–", func(): leif_panel.visible = false))
	chat_scroll = ScrollContainer.new()
	chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(chat_scroll)
	chat = VBoxContainer.new()
	chat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat.add_theme_constant_override("separation", 8)
	chat_scroll.add_child(chat)
	mic_status = _label("", 13, GOLD)
	mic_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mic_status.visible = false
	v.add_child(mic_status)
	var ih = HBoxContainer.new()
	v.add_child(ih)
	btn_mic = Button.new()
	btn_mic.icon = _mic_icon()
	btn_mic.expand_icon = false
	btn_mic.tooltip_text = "Mantén pulsado para hablar (o la tecla V)"
	btn_mic.focus_mode = Control.FOCUS_NONE
	btn_mic.custom_minimum_size = Vector2(44, 40)
	btn_mic.button_down.connect(func(): main.mic.start())
	btn_mic.button_up.connect(func(): main.mic.stop())
	ih.add_child(btn_mic)
	ask_in = LineEdit.new()
	ask_in.placeholder_text = "Habla con Leif…"
	ask_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask_in.text_submitted.connect(func(t): _send())
	ih.add_child(ask_in)
	ih.add_child(_btn("Enviar", _send, true))
	var sug = HFlowContainer.new()
	sug.add_theme_constant_override("h_separation", 6)
	sug.add_theme_constant_override("v_separation", 6)
	v.add_child(sug)
	for s in ["¿Qué hago ahora?", "Planifica mi día", "Cuéntame un mito", "Dame ánimo"]:
		var b = _btn(s, func(): ask_in.text = s; _send())
		b.add_theme_font_size_override("font_size", 14)
		sug.add_child(b)
	_voice_btn()

func _voice_btn() -> void:
	btn_voice.text = "Voz: sí" if main.voice.enabled else "Voz: no"

func set_ai_state(text: String) -> void:
	(leif_panel.find_child("AiState", true, false) as Label).text = text

func _send() -> void:
	var t = ask_in.text.strip_edges()
	if t == "":
		return
	ask_in.text = ""
	add_msg("yo", t)
	main.ask_leif(t)

func add_msg(who: String, text: String, actions: Array = []) -> void:
	var p = PanelContainer.new()
	var mine = who == "yo"
	p.add_theme_stylebox_override("panel", _sb(Color(0.91, 0.53, 0.23, 0.18) if mine else Color(1, 1, 1, 0.06), 12, Color(1, 1, 1, 0.05), 10))
	var box = VBoxContainer.new()
	p.add_child(box)
	var l = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(340, 0)
	l.add_theme_color_override("font_color", INK)
	box.add_child(l)
	if not actions.is_empty():
		var ah = HFlowContainer.new()
		box.add_child(ah)
		for a in actions:
			var b = _btn(a[0], func():
				a[1].call()
				ah.queue_free())
			b.add_theme_font_size_override("font_size", 14)
			ah.add_child(b)
	var wrap = HBoxContainer.new()
	if mine:
		var sp = Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wrap.add_child(sp)
	wrap.add_child(p)
	p.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_EXPAND_FILL
	chat.add_child(wrap)
	while chat.get_child_count() > 60:
		chat.get_child(0).free()
	await get_tree().process_frame
	await get_tree().process_frame
	chat_scroll.scroll_vertical = int(chat_scroll.get_v_scroll_bar().max_value)

func set_mic_status(t: String) -> void:
	mic_status.text = t
	mic_status.visible = t != ""

# ---------- añadido rápido ----------
func _quick() -> void:
	var p = PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_left = -300
	p.offset_right = 300
	p.offset_top = -76
	p.offset_bottom = -18
	root.add_child(p)
	var h = HBoxContainer.new()
	p.add_child(h)
	quick = LineEdit.new()
	quick.placeholder_text = "Añadir rápido: «Pagar el alquiler el viernes alta 30min #mudanza», «idea: …»"
	quick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick.text_submitted.connect(func(t):
		if t.strip_edges() == "": return
		var it: Dictionary = main.quick_add(t)
		quick.text = ""
		toast("Añadido: " + it["title"]))
	h.add_child(quick)
	h.add_child(_btn("Añadir", func(): quick.text_submitted.emit(quick.text), true))

# ---------- avisos ----------
func _toast() -> void:
	toast_box = PanelContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_box.offset_top = 104
	toast_box.visible = false
	root.add_child(toast_box)
	toast_lbl = _label("", 17, INK, F_BOLD)
	toast_box.add_child(toast_lbl)

var _toast_tw: Tween
func toast(t: String) -> void:
	toast_lbl.text = t
	toast_box.visible = true
	toast_box.modulate.a = 1.0
	toast_box.reset_size()
	toast_box.offset_left = -toast_box.size.x / 2
	toast_box.offset_right = toast_box.size.x / 2
	if _toast_tw:
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(3.2)
	_toast_tw.tween_property(toast_box, "modulate:a", 0.0, 0.5)
	_toast_tw.tween_callback(func(): toast_box.visible = false)

# ---------- refresco ----------
func refresh() -> void:
	var r: Dictionary = store.renown()
	lbl_village.text = str(store.setting("village", "FarToTheWest"))
	lbl_rank.text = "Nivel %d · %s · %d de renombre" % [r["lv"], r["title"], r["pts"]]
	bar_rank.value = 100.0 * r["into"] / r["need"]
	lbl_stats.text = "%d hechas hoy   ·   %d oro   ·   %d vencidas" % [store.done_today(), store.gold(), store.overdue().size()]
	var lr: float = store.load_ratio()
	lbl_load.text = "%d %%  %s" % [int(lr * 100), "Holgado" if lr < 0.6 else ("Buen rumbo" if lr < 0.9 else ("Al límite" if lr < 1.15 else "Tormenta"))]
	bar_load.value = clampf(lr * 100.0, 0, 100)
	bar_load.add_theme_stylebox_override("fill", _sb(Color(0.5, 0.8, 1.0) if lr < 0.9 else (GOLD if lr < 1.15 else Color(1, 0.45, 0.3)), 4, Color(0, 0, 0, 0), 0))
	for b in org_tabs.get_children():
		(b as Button).button_pressed = b.name == org_tab
	for c in org_list.get_children():
		c.queue_free()
	var list: Array = store.view(org_tab)
	if list.is_empty():
		var msg = {"hoy": "Nada para hoy. Disfruta o adelanta algo de la semana.", "semana": "Semana despejada.", "todas": "No hay tareas pendientes.", "proyectos": "Sin proyectos. Crea uno con «proyecto: nombre».", "ideas": "El fiordo está vacío. Escribe «idea: …».", "habitos": "Crea un hábito con «hábito: leer 20 minutos».", "hechas": "Aún no hay hazañas."}.get(org_tab, "") as String
		var l = _label(msg, 16, MUT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		org_list.add_child(l)
	for it in list:
		org_list.add_child(_row(it))

func set_weather(w: Dictionary) -> void:
	if w.is_empty():
		return
	lbl_wx.text = "Madrid  %d °C" % int(w.get("temp", 0))
	var names = {"claro": "Despejado", "nubes": "Nubes", "niebla": "Niebla", "lluvia": "Lluvia", "nieve": "Nieve", "tormenta": "Tormenta", "ventisca": "Ventisca"}
	var t = Time.get_time_dict_from_system()
	lbl_wx2.text = "%s · viento %d km/h · %02d:%02d" % [names.get(w.get("kind", "claro"), "Despejado"), int(w.get("wind", 0)), t["hour"], t["minute"]]

# ---------- ventanas ----------
func _modal(title: String, width := 520) -> VBoxContainer:
	close_modal()
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(modal)
	var dim = ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.04, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close_modal())
	modal.add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(center)
	var p = PanelContainer.new()
	p.custom_minimum_size = Vector2(width, 0)
	center.add_child(p)
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(width - 28, mini(700, int(root.get_viewport_rect().size.y) - 120))
	p.add_child(sc)
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	var hh = HBoxContainer.new()
	v.add_child(hh)
	var t = _label(title, 28, GOLD, F_HEAD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(t)
	hh.add_child(_btn("×", close_modal))
	return v

func close_modal() -> void:
	if modal and is_instance_valid(modal):
		modal.queue_free()
	modal = null

func _field(v: VBoxContainer, label: String, c: Control) -> Control:
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.add_child(_label(label, 14, MUT))
	box.add_child(c)
	v.add_child(box)
	return c

func _seg(options: Array, current: String) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var group = ButtonGroup.new()
	for o in options:
		var b = Button.new()
		b.text = o[1]
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.set_meta("v", o[0])
		b.button_pressed = o[0] == current
		h.add_child(b)
	return h

func _seg_value(h: HBoxContainer) -> String:
	for b in h.get_children():
		if (b as Button).button_pressed:
			return str(b.get_meta("v"))
	return ""

func open_editor(type := "task", it: Dictionary = {}) -> void:
	var is_new = it.is_empty()
	var names = {"task": "tarea", "project": "proyecto", "idea": "idea", "habit": "hábito", "reward": "recompensa"}
	var v = _modal(("Nueva " if type in ["task", "idea"] else "Nuevo ") + names.get(type, "tarea") if is_new else str(it.get("title", "")))
	var tsel = _seg([["task", "Tarea"], ["project", "Proyecto"], ["idea", "Idea"], ["habit", "Hábito"]], type)
	if is_new:
		v.add_child(tsel)
		for b in tsel.get_children():
			(b as Button).pressed.connect(func(): open_editor(str(b.get_meta("v"))))
	var title = LineEdit.new()
	title.text = str(it.get("title", ""))
	title.max_length = 140
	_field(v, "Título", title)
	var proj = OptionButton.new()
	var prio = _seg([["baja", "Baja"], ["media", "Media"], ["alta", "Alta"]], str(it.get("priority", "media")))
	var due = LineEdit.new()
	var hours = SpinBox.new()
	var rep = OptionButton.new()
	if type == "task":
		proj.add_item("Sin proyecto")
		proj.set_item_metadata(0, "")
		var i = 1
		for p in store.of_type("project"):
			proj.add_item(str(p["title"]))
			proj.set_item_metadata(i, p["id"])
			if p["id"] == str(it.get("projectId", "")):
				proj.select(i)
			i += 1
		_field(v, "Proyecto", proj)
		_field(v, "Prioridad", prio)
		due.text = str(it.get("due", ""))
		due.placeholder_text = "AAAA-MM-DD (vacío = sin fecha)"
		var dh = HBoxContainer.new()
		due.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dh.add_child(due)
		dh.add_child(_btn("Hoy", func(): due.text = store.today()))
		dh.add_child(_btn("Mañana", func(): due.text = store.add_days(store.today(), 1)))
		dh.add_child(_btn("+1 sem", func(): due.text = store.add_days(store.today(), 7)))
		_field(v, "Fecha límite", dh)
		hours.min_value = 0.25
		hours.max_value = 200
		hours.step = 0.25
		hours.value = float(it.get("hours", 1.0))
		hours.suffix = "h"
		_field(v, "Horas estimadas", hours)
		var reps = [["", "No se repite"], ["diaria", "Cada día"], ["laborables", "Días laborables"], ["semanal", "Cada semana"], ["mensual", "Cada mes"]]
		for k in reps.size():
			rep.add_item(reps[k][1])
			rep.set_item_metadata(k, reps[k][0])
			if reps[k][0] == str(it.get("repeat", "")):
				rep.select(k)
		_field(v, "Repetir", rep)
	var notes = TextEdit.new()
	notes.text = str(it.get("notes", ""))
	notes.custom_minimum_size = Vector2(0, 90)
	notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_field(v, "Notas", notes)
	var acts = HBoxContainer.new()
	v.add_child(acts)
	acts.add_child(_btn("Guardar", func():
		if title.text.strip_edges() == "":
			title.grab_focus()
			return
		var obj: Dictionary = it if not is_new else store.new_item(type, {})
		obj["title"] = title.text.strip_edges()
		obj["notes"] = notes.text
		if type == "task":
			obj["projectId"] = str(proj.get_item_metadata(proj.selected))
			obj["priority"] = _seg_value(prio)
			obj["due"] = due.text.strip_edges()
			obj["hours"] = hours.value
			obj["repeat"] = str(rep.get_item_metadata(rep.selected))
		store.put(obj)
		close_modal()
		toast("Guardado: " + obj["title"]), true))
	if not is_new:
		if type in ["task", "habit"]:
			acts.add_child(_btn("Hecha" if type == "task" else "Hoy hecho", func(): store.complete(it); main.on_completed(it); close_modal()))
		acts.add_child(_btn("Borrar", func():
			store.remove(it["id"])
			close_modal()
			toast("Borrado.")))
	acts.add_child(_btn("Cancelar", close_modal))
	title.grab_focus.call_deferred()

func open_settings() -> void:
	var v = _modal("Mi pueblo", 600)
	var two = HBoxContainer.new()
	v.add_child(two)
	var vn = LineEdit.new()
	vn.text = str(store.setting("village", "FarToTheWest"))
	vn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cm = LineEdit.new()
	cm.text = str(store.setting("callme", "mi jarl"))
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var a = VBoxContainer.new(); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; two.add_child(a)
	var b = VBoxContainer.new(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; two.add_child(b)
	_field(a, "Nombre del pueblo", vn)
	_field(b, "Cómo te llama Leif", cm)
	var tone = _seg([["cercano", "Cercano"], ["sabio", "Sabio"], ["epico", "Épico"], ["directo", "Directo"]], str(store.setting("tone", "cercano")))
	_field(v, "Carácter de Leif", tone)
	# voz
	var vo = OptionButton.new()
	var vs: Array = main.voice.voices()
	var cur: String = main.voice.current_voice()
	for i in vs.size():
		vo.add_item(("Hombre · " if main.voice.is_male(vs[i]) else "") + str(vs[i]["name"]) + " (" + str(vs[i]["language"]) + ")")
		vo.set_item_metadata(i, vs[i]["id"])
		if vs[i]["id"] == cur:
			vo.select(i)
	var vh = HBoxContainer.new()
	vo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vh.add_child(vo)
	vh.add_child(_btn("Probar", func():
		if vo.item_count > 0:
			store.set_setting("voice", str(vo.get_item_metadata(vo.selected)))
		main.voice.speak("Soy Leif, consejero de " + vn.text + ". Que los vientos te sean favorables.", true)))
	_field(v, "Voz de Leif" if not vs.is_empty() else "Voz de Leif (no hay voces en español instaladas en el sistema)", vh)
	var light = _seg([["", "Madrid en vivo"], ["dia", "Día"], ["tarde", "Atardecer"], ["noche", "Noche"]], str(store.setting("light", "")))
	_field(v, "Luz", light)
	var cap = SpinBox.new()
	cap.min_value = 1
	cap.max_value = 120
	cap.value = store.capacity()
	cap.suffix = "h por semana"
	_field(v, "Tiempo disponible", cap)
	var key = LineEdit.new()
	key.secret = true
	key.placeholder_text = "sk-ant-…  (opcional)"
	key.text = str(store.setting("apikey", ""))
	_field(v, "Clave de Claude para que Leif piense con IA (se guarda solo en este equipo)", key)
	# recuerdos
	v.add_child(_label("Lo que Leif recuerda de ti", 14, MUT))
	for m in store.memories():
		var mh = HBoxContainer.new()
		var ml = _label("· " + str(m["texto"]), 15, INK)
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mh.add_child(ml)
		mh.add_child(_btn("Olvidar", func(): store.forget(int(m["id"])); open_settings()))
		v.add_child(mh)
	var data = HFlowContainer.new()
	data.add_theme_constant_override("h_separation", 8)
	data.add_theme_constant_override("v_separation", 8)
	v.add_child(_label("Datos y app", 14, MUT))
	v.add_child(data)
	data.add_child(_btn("Pedir un cambio", open_request, true))
	data.add_child(_btn("Exportar copia", func(): _file_dialog(true)))
	data.add_child(_btn("Importar (también de la versión web)", func(): _file_dialog(false)))
	data.add_child(_btn("Borrar conversación", func(): store.chat_clear(); for c in chat.get_children(): c.queue_free()))
	var info = _label("Versión del pueblo: %s · tus datos se guardan en %s" % [main.content_version(), ProjectSettings.globalize_path("user://fartothewest.db")], 12, MUT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var acts = HBoxContainer.new()
	v.add_child(acts)
	acts.add_child(_btn("Guardar", func():
		store.set_setting("village", vn.text.strip_edges() if vn.text.strip_edges() != "" else "FarToTheWest")
		store.set_setting("callme", cm.text.strip_edges() if cm.text.strip_edges() != "" else "mi jarl")
		store.set_setting("tone", _seg_value(tone))
		if vo.item_count > 0:
			store.set_setting("voice", str(vo.get_item_metadata(vo.selected)))
		store.set_setting("light", _seg_value(light))
		store.set_setting("capacity", cap.value)
		store.set_setting("apikey", key.text.strip_edges())
		main.apply_settings()
		close_modal()
		toast("Guardado."), true))
	acts.add_child(_btn("Cancelar", close_modal))

func _file_dialog(save: bool) -> void:
	var fd = FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.file_mode = FileDialog.FILE_MODE_SAVE_FILE if save else FileDialog.FILE_MODE_OPEN_FILE
	fd.filters = PackedStringArray(["*.json ; Copia de FarToTheWest"])
	fd.current_file = "fartothewest-%s.json" % store.today()
	fd.file_selected.connect(func(path):
		if save:
			toast("Copia guardada." if store.export_json(path) else "No pude guardar la copia.")
		else:
			var n: int = store.import_json(path)
			toast("Importados %d elementos." % n if n >= 0 else "Ese archivo no es una copia de FarToTheWest.")
		fd.queue_free())
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered(Vector2i(900, 600))

func open_request() -> void:
	var v = _modal("Pedir un cambio")
	var hint = _label("Cuenta qué quieres que cambie o se añada. Se guarda como petición en GitHub (pulsa «Create» allí), se programa y la app se actualiza sola: no tendrás que volver a descargarla.", 15, MUT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	var kind = OptionButton.new()
	for k in ["Mejora o idea nueva", "Algo no funciona", "Gráficos y mundo", "Leif"]:
		kind.add_item(k)
	_field(v, "Tipo", kind)
	var t = LineEdit.new()
	t.placeholder_text = "Ej.: que los cuervos se posen en mi casa"
	t.max_length = 120
	_field(v, "Qué quieres, en una frase", t)
	var d = TextEdit.new()
	d.custom_minimum_size = Vector2(0, 110)
	d.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_field(v, "Detalles (opcional)", d)
	var acts = HBoxContainer.new()
	v.add_child(acts)
	acts.add_child(_btn("Enviar petición", func():
		if t.text.strip_edges() == "":
			t.grab_focus()
			return
		var body = (d.text.strip_edges() if d.text.strip_edges() != "" else t.text) + "\n\n---\nTipo: " + kind.get_item_text(kind.selected) + "\nDesde: app de escritorio " + main.content_version()
		OS.shell_open("https://github.com/klo55jhn-prog/Fjordheim/issues/new?labels=mejora&title=" + t.text.uri_encode() + "&body=" + body.uri_encode())
		close_modal()
		toast("Abierta en GitHub: pulsa «Create» para enviarla."), true))
	acts.add_child(_btn("Ver mis peticiones", func(): OS.shell_open("https://github.com/klo55jhn-prog/Fjordheim/issues")))
	acts.add_child(_btn("Cancelar", close_modal))
	t.grab_focus.call_deferred()

# ---------- pantalla de inicio ----------
func show_intro(on_enter: Callable) -> void:
	intro = Control.new()
	intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(intro)
	var grad = TextureRect.new()
	var g = Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0.02, 0.02, 0.04, 0.85))
	var gt = GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.3)
	gt.fill_to = Vector2(0.5, 1.0)
	grad.texture = gt
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro.add_child(grad)
	var v = VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_bottom = -90
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	intro.add_child(v)
	var t = _label(str(store.setting("village", "FarToTheWest")), 82, GOLD, F_HEAD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	v.add_child(t)
	var s = _label("Tu pueblo vikingo para organizar la vida", 20, INK)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var c = CenterContainer.new()
	v.add_child(c)
	var b = _btn("   Entrar en el pueblo   ", func():
		var tw = create_tween()
		tw.tween_property(intro, "modulate:a", 0.0, 0.8)
		tw.tween_callback(intro.queue_free)
		on_enter.call(), true)
	b.add_theme_font_size_override("font_size", 22)
	c.add_child(b)
	for n in [org, leif_panel]:
		n.visible = false

func _unhandled_key_input(e: InputEvent) -> void:
	var k = e as InputEventKey
	if k == null or k.echo:
		return
	if k.keycode == KEY_ESCAPE and k.pressed:
		close_modal()
	elif k.keycode == KEY_N and k.pressed and modal == null:
		quick.grab_focus.call_deferred()
	elif k.keycode == KEY_V:
		if k.pressed:
			leif_panel.visible = true
			main.mic.start()
		else:
			main.mic.stop()

func _mic_icon() -> ImageTexture:
	var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#f2ccb0" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="2" width="6" height="12" rx="3"/><path d="M5 11a7 7 0 0 0 14 0"/><path d="M12 18v4"/></svg>'
	var img = Image.new()
	img.load_svg_from_string(svg, 1.0)
	return ImageTexture.create_from_image(img)
