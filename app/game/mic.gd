extends Node
## Micrófono: graba tu voz y la transcribe en tu propio equipo con Whisper (whisper.cpp), sin internet.
## La primera vez descarga el programa de transcripción (~5 MB) y el modelo de idioma (~140 MB).

signal status(text: String)
signal heard(text: String)
signal level(v: float)

const TOOLS_URL := "https://github.com/klo55jhn-prog/Fjordheim/releases/download/herramientas/"
const MODEL_URL := "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.bin"
const DIR := "user://whisper/"

var _bus = -1
var _rec: AudioEffectRecord
var _cap: AudioEffectCapture
var _player: AudioStreamPlayer
var recording = false
var _thread: Thread
var _http: HTTPRequest
var ready_ = false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_bus = AudioServer.bus_count
	AudioServer.add_bus(_bus)
	AudioServer.set_bus_name(_bus, "Micro")
	AudioServer.set_bus_mute(_bus, true)
	_rec = AudioEffectRecord.new()
	_cap = AudioEffectCapture.new()
	AudioServer.add_bus_effect(_bus, _cap, 0)
	AudioServer.add_bus_effect(_bus, _rec, 1)
	_http = HTTPRequest.new()
	_http.max_redirects = 10
	_http.use_threads = true
	add_child(_http)
	ready_ = _installed()

func _platform() -> String:
	if OS.has_feature("macos"): return "macos"
	if OS.has_feature("windows"): return "windows"
	return "linux"

func _bin() -> String:
	var dir = ProjectSettings.globalize_path(DIR)
	return dir + ("whisper-cli.exe" if _platform() == "windows" else "whisper-cli")

func _model() -> String:
	return ProjectSettings.globalize_path(DIR + "ggml-base.bin")

func _installed() -> bool:
	return FileAccess.file_exists(_bin()) and FileAccess.file_exists(_model()) and FileAccess.get_size(_model()) > 100_000_000

func install() -> bool:
	if _installed():
		return true
	if not FileAccess.file_exists(_bin()):
		status.emit("Descargando el oído de Leif (1/2)…")
		var zip = DIR + "whisper.zip"
		if not await _download(TOOLS_URL + "whisper-" + _platform() + ".zip", zip):
			status.emit("No pude descargar el programa de transcripción.")
			return false
		var zr = ZIPReader.new()
		if zr.open(zip) != OK:
			return false
		for f in zr.get_files():
			if f.ends_with("/"):
				continue
			var out = FileAccess.open(DIR + f.get_file(), FileAccess.WRITE)
			out.store_buffer(zr.read_file(f))
			out.close()
		zr.close()
		DirAccess.remove_absolute(zip)
		if _platform() != "windows":
			OS.execute("chmod", ["+x", _bin()])
	if not FileAccess.file_exists(_model()) or FileAccess.get_size(_model()) < 100_000_000:
		status.emit("Descargando el oído de Leif (2/2, unos 140 MB, solo esta vez)…")
		if not await _download(MODEL_URL, DIR + "ggml-base.bin"):
			status.emit("No pude descargar el modelo de voz.")
			return false
	ready_ = _installed()
	return ready_

func _download(url: String, path: String) -> bool:
	_http.download_file = path
	_http.timeout = 0
	if _http.request(url) != OK:
		return false
	var res: Array = await _http.request_completed
	return res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200

func progress() -> float:
	var total = _http.get_body_size()
	return float(_http.get_downloaded_bytes()) / total if total > 0 else 0.0

func start() -> void:
	if recording:
		return
	if not _installed():
		if not await install():
			return
	if _player == null:
		_player = AudioStreamPlayer.new()
		_player.stream = AudioStreamMicrophone.new()
		_player.bus = "Micro"
		add_child(_player)
	_player.play()
	_rec.set_recording_active(true)
	recording = true
	status.emit("Te escucho… (suelta para terminar)")

func stop() -> void:
	if not recording:
		return
	recording = false
	_rec.set_recording_active(false)
	var wav = _rec.get_recording()
	if _player:
		_player.stop()
	if wav == null or wav.get_length() < 0.4:
		status.emit("")
		return
	var path = ProjectSettings.globalize_path(DIR + "voz.wav")
	wav.save_to_wav(path)
	status.emit("Leif está escuchando lo que dijiste…")
	_thread = Thread.new()
	_thread.start(_transcribe.bind(path))

func _process(_d: float) -> void:
	if recording and _cap.get_frames_available() > 0:
		var buf = _cap.get_buffer(_cap.get_frames_available())
		var m = 0.0
		for f in buf:
			m = maxf(m, absf(f.x))
		level.emit(m)

func _transcribe(path: String) -> void:
	var out = []
	var threads = str(clampi(OS.get_processor_count() - 1, 1, 8))
	OS.execute(_bin(), ["-m", _model(), "-f", path, "-l", "es", "-nt", "-np", "-t", threads], out, true)
	var text = ""
	for o in out:
		text += str(o)
	var lines = []
	for l in text.split("\n"):
		var s = l.strip_edges()
		if s == "" or s.begins_with("whisper_") or s.begins_with("ggml_") or s.begins_with("main:") or s.begins_with("system_info") or s.begins_with("["):
			continue
		lines.append(s)
	call_deferred("_done", " ".join(lines).strip_edges())

func _done(text: String) -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	status.emit("")
	if text != "" and not text.begins_with("("):
		heard.emit(text)
	else:
		status.emit("No te he entendido bien. Prueba otra vez, más cerca del micro.")
