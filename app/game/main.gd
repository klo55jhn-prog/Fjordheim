extends Node
## Escena principal: base de datos, mundo, interfaz, Leif, voz, micro y tiempo de Madrid.

var store: Node
var world: Node3D
var ui: CanvasLayer

var leif: Node
var voice: Node
var mic: Node
var weather: Node
const PARSE := preload("res://game/parse.gd")

func _ready() -> void:
	randomize()
	store = preload("res://game/store.gd").new()
	store.name = "Store"
	add_child(store)
	if OS.get_environment("FTW_SEED") == "1" and store.items.is_empty():
		seed_examples()
	world = preload("res://game/world.gd").new()
	world.name = "World"
	add_child(world)
	world.setup(store)
	voice = preload("res://game/voice.gd").new()
	add_child(voice)
	voice.setup(store)
	mic = preload("res://game/mic.gd").new()
	add_child(mic)
	weather = preload("res://game/weather.gd").new()
	add_child(weather)
	leif = preload("res://game/leif.gd").new()
	add_child(leif)
	leif.setup(self)
	ui = preload("res://game/ui.gd").new()
	add_child(ui)
	ui.setup(self)
	# conexiones
	weather.updated.connect(func(w): world.set_weather(w); ui.set_weather(w))
	leif.answered.connect(func(t, acts): leif_say(t, acts))
	leif.thinking.connect(func(on): ui.set_mic_status("Leif está pensando…" if on else ""))
	voice.speaking.connect(func(on): world.speaking(on))
	mic.status.connect(ui.set_mic_status)
	mic.heard.connect(func(t): ui.add_msg("yo", t); ask_leif(t))
	world.picked.connect(_on_pick)
	world.picked_place.connect(_on_place)
	apply_settings()
	var tick = Timer.new()
	tick.wait_time = 30
	tick.autostart = true
	tick.timeout.connect(func(): world.update_sky(Time.get_unix_time_from_system()); ui.set_weather(weather.current))
	add_child(tick)
	if OS.get_environment("FTW_SHOT") == "":
		world.start_intro()
		ui.show_intro(_enter)
	_shot_mode()

func _enter() -> void:
	ui.leif_panel.visible = true
	var hist: Array = store.chat_recent(6)
	for m in hist:
		ui.add_msg("yo" if m["rol"] == "user" else "leif", str(m["texto"]))
	var g: Dictionary = leif.greet()
	leif_say(g["text"], g.get("actions", []))

func apply_settings() -> void:
	world.light_override = str(store.setting("light", ""))
	world.update_sky(Time.get_unix_time_from_system())
	ui.set_ai_state("Piensa con Claude (tu clave)" if str(store.setting("apikey", "")) != "" else "Tu consejero junto a la hoguera")
	ui.refresh()

func ask_leif(t: String) -> void:
	voice.stop()
	leif.ask(t)

func leif_say(t: String, acts: Array = []) -> void:
	ui.add_msg("leif", t, acts)
	voice.speak(t)

func quick_add(text: String) -> Dictionary:
	var f: Dictionary = PARSE.parse(text, store)
	var it: Dictionary = store.new_item(f["type"], f)
	store.put(it)
	return it

func on_completed(it: Dictionary) -> void:
	if it.get("type") == "task" and it.get("done", false) or (it.get("type") == "task" and str(it.get("repeat", "")) != ""):
		ui.toast("¡Hazaña! " + str(it.get("title", "")))

func _on_pick(id: String) -> void:
	var it = store.items.get(id)
	if it:
		ui.open_editor(str(it["type"]), it)

func _on_place(p: String) -> void:
	if p == "@leif":
		ui.leif_panel.visible = true
		var g: Dictionary = leif.greet()
		leif_say(g["text"], g.get("actions", []))
	elif p == "@viajar":
		ui.toast("El drakkar está listo. Los viajes a otras tierras llegan en la próxima actualización.")

func weather_text() -> String:
	var w: Dictionary = weather.current
	if w.is_empty():
		return "Aún no me han llegado noticias del tiempo de Madrid."
	var names = {"claro": "despejado", "nubes": "con nubes", "niebla": "con niebla", "lluvia": "lloviendo", "nieve": "nevando", "tormenta": "con tormenta", "ventisca": "con ventisca"}
	var tip = "Abrígate bien." if int(w["temp"]) < 8 else ("Buen tiempo para un paseo entre tareas." if w["kind"] == "claro" else "Buen día para trabajar junto al fuego.")
	return "En Madrid hace %d °C, %s, con viento de %d km/h. %s" % [w["temp"], names.get(w["kind"], ""), w["wind"], tip]

func content_version() -> String:
	var f = FileAccess.open("user://contenido/contenido.json", FileAccess.READ)
	if f:
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary:
			return "v2 · paquete " + str(j.get("build", "?"))
	return "v2 · incluida"

func _test_mode() -> void:
	for q in ["hola", "¿qué hago ahora?", "planifica mi día", "estoy agobiado", "cuéntame un mito", "háblame de Odín", "un refrán", "cuéntame un chiste", "añade tarea llamar al banco mañana alta", "recuerda que trabajo mejor por las mañanas", "qué sabes de mí", "he terminado llamar al banco", "lluvia de ideas sobre mi web", "tengo que comprar pan", "qué hora es", "mis hábitos", "mi nivel", "asdfgh"]:
		var r: Dictionary = leif.reply(q)
		print("> ", q, "\n  ", r["text"].replace("\n", " | ").left(220), "  [acciones: %d]" % r.get("actions", []).size())
	for q in ["Pagar el alquiler el viernes alta 30min #mudanza", "idea: podcast nórdico", "proyecto: Reformar la cocina", "hábito: leer 20 minutos", "Gimnasio cada lunes 1h", "Cita médico 15/01 @salud", "recompensa: cine 60"]:
		var f: Dictionary = PARSE.parse(q, store)
		print("+ ", q, " -> ", {"type": f["type"], "title": f["title"], "due": f["due"], "prio": f["priority"], "h": f["hours"], "rep": f["repeat"], "proj": f["projectId"] != "", "tags": f["tags"]})
	get_tree().quit()

func _shot_mode() -> void:
	if OS.get_environment("FTW_TEST") == "1":
		_test_mode()
		return
	var shot = OS.get_environment("FTW_SHOT")
	if shot == "":
		return
	var hour = OS.get_environment("FTW_HOUR")
	if hour != "":
		var d = Time.get_date_string_from_system()
		world.update_sky(Time.get_unix_time_from_datetime_string(d + "T" + hour + ":00") - 3600)
	var wk = OS.get_environment("FTW_WEATHER")
	if OS.get_environment("FTW_UI") != "":
		for k in OS.get_environment("FTW_UI").split(","):
			match k:
				"org": ui.org.visible = true
				"leif": _enter()
				"edit": ui.open_editor("task")
				"set": ui.open_settings()
	if wk != "":
		world.set_weather({"kind": wk, "temp": -2 if wk == "nieve" else 12, "wind": 20, "cloud": 70 if wk != "claro" else 10})
	var view = OS.get_environment("FTW_VIEW")
	if view != "":
		var p = view.split(",")
		world.yaw_goal = float(p[0]); world.pitch_goal = float(p[1]); world.dist_goal = float(p[2])
		world.target_goal = Vector3(float(p[3]), float(p[4]), float(p[5]))
		world.yaw = world.yaw_goal; world.pitch = world.pitch_goal; world.dist = world.dist_goal; world.target = world.target_goal
	if OS.get_environment("FTW_NOUI") == "1":
		ui.visible = false
	if OS.get_environment("FTW_ICON") == "1":
		world.water_mat.set_shader_parameter("foam_amt", 0.0)
		for c in world.get_children():
			if c is Node3D and c.name != "Drakkar" and not (c is DirectionalLight3D) and not (c is Camera3D) and not (c is WorldEnvironment) and not (c is MeshInstance3D and (c as MeshInstance3D).material_override == world.water_mat):
				c.visible = false
	await get_tree().create_timer(float(OS.get_environment("FTW_WAIT")) if OS.get_environment("FTW_WAIT") != "" else 3.0).timeout
	get_viewport().get_texture().get_image().save_png(shot)
	print("SHOT ", shot)
	get_tree().quit()

func seed_examples() -> void:
	var t: String = store.today()
	var p1: Dictionary = store.new_item("project", {"title": "Mudanza", "color": 0})
	var p2: Dictionary = store.new_item("project", {"title": "Lanzar mi web", "color": 1})
	var p3: Dictionary = store.new_item("project", {"title": "Ponerme en forma", "color": 3})
	for p in [p1, p2, p3]:
		store.put(p, true)
	var tasks = [["Pedir presupuestos", p1, "alta", 0], ["Empaquetar libros", p1, "media", 3], ["Dar de baja la luz", p1, "baja", 6],
		["Diseñar la portada", p2, "media", 2], ["Escribir textos", p2, "alta", 1], ["Comprar dominio", p2, "alta", -1],
		["Rutina de fuerza", p3, "media", 0], ["Renovar el DNI", null, "alta", -2], ["Llamar a mamá", null, "media", 0]]
	for x in tasks:
		var it: Dictionary = store.new_item("task", {"title": x[0], "projectId": x[1]["id"] if x[1] else "", "priority": x[2], "due": store.add_days(t, x[3])})
		store.put(it, true)
	for idea in ["Podcast nórdico", "Viaje a Noruega", "Aprender a tallar madera"]:
		store.put(store.new_item("idea", {"title": idea}), true)
	for hb in ["Leer 20 minutos", "Meditar"]:
		var h: Dictionary = store.new_item("habit", {"title": hb})
		h["log"] = {store.add_days(t, -1): true, store.add_days(t, -2): true}
		store.put(h, true)
