extends Control
## Arranque: descarga el paquete de contenido más reciente de GitHub y lo carga.
## Así la app se actualiza sola sin reinstalar nada. Este archivo no se actualiza
## con los paquetes: debe seguir siendo pequeño y estable.

const SHELL_VERSION := 1  # sube solo si cambia lo que el paquete necesita del ejecutable
const BASE := "https://github.com/klo55jhn-prog/Fjordheim/releases/download/contenido/"
const INFO_URL := BASE + "contenido.json"
const PACK_URL := BASE + "fartothewest.pck"
const DIR := "user://contenido/"
const MAIN := "res://game/main.tscn"

var _label: Label
var _bar: ProgressBar
var _http: HTTPRequest

func _ready() -> void:
	_build_ui()
	DirAccess.make_dir_recursive_absolute(DIR)
	if OS.get_environment("FTW_OFFLINE") == "1" or OS.has_feature("editor"):
		_start()
		return
	_check()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size = Vector2(420, 0)
	box.position = -Vector2(210, 60)
	add_child(box)
	var t := Label.new()
	t.text = "FarToTheWest"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 44)
	t.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
	box.add_child(t)
	_label = Label.new()
	_label.text = "Preparando el drakkar…"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.78))
	box.add_child(_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(420, 6)
	_bar.visible = false
	box.add_child(_bar)

func _local_info() -> Dictionary:
	var f := FileAccess.open(DIR + "contenido.json", FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

func _check() -> void:
	_label.text = "Buscando novedades…"
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	_http.max_redirects = 10
	add_child(_http)
	_http.request_completed.connect(_on_info, CONNECT_ONE_SHOT)
	if _http.request(INFO_URL + "?t=" + str(Time.get_unix_time_from_system())) != OK:
		_start()

func _on_info(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_start()
		return
	var remote = JSON.parse_string(body.get_string_from_utf8())
	if not (remote is Dictionary) or not remote.has("build"):
		_start()
		return
	if int(remote.get("shell", 1)) > SHELL_VERSION:
		_label.text = "Hay una versión nueva de la app: descárgala de GitHub."
		await get_tree().create_timer(2.0).timeout
		_start()
		return
	var local := _local_info()
	if int(local.get("build", -1)) == int(remote["build"]) and FileAccess.file_exists(DIR + "fartothewest.pck"):
		_start()
		return
	_label.text = "Descargando la versión nueva de tu pueblo…"
	_bar.visible = true
	_http.timeout = 120.0
	_http.download_file = DIR + "nuevo.pck"
	_http.request_completed.connect(_on_pack.bind(remote), CONNECT_ONE_SHOT)
	if _http.request(PACK_URL + "?b=" + str(remote["build"])) != OK:
		_start()

func _process(_d: float) -> void:
	if _http and _bar.visible and _http.get_body_size() > 0:
		_bar.value = 100.0 * _http.get_downloaded_bytes() / _http.get_body_size()

func _on_pack(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray, remote: Dictionary) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and FileAccess.get_size(DIR + "nuevo.pck") > 1024:
		var want := str(remote.get("sha256", ""))
		if want == "" or FileAccess.get_sha256(DIR + "nuevo.pck") == want:
			DirAccess.rename_absolute(DIR + "nuevo.pck", DIR + "fartothewest.pck")
			var f := FileAccess.open(DIR + "contenido.json", FileAccess.WRITE)
			f.store_string(JSON.stringify(remote))
			f.close()
	_start()

func _start() -> void:
	set_process(false)
	var pck := DIR + "fartothewest.pck"
	if not OS.has_feature("editor") and FileAccess.file_exists(pck):
		if not ProjectSettings.load_resource_pack(pck, true):
			push_warning("No se pudo cargar el paquete descargado; uso el incluido.")
	_label.text = "Zarpando…"
	await get_tree().process_frame
	get_tree().change_scene_to_file(MAIN)
