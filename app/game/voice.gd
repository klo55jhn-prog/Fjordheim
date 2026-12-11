extends Node
## Voz de Leif con las voces del sistema (macOS, Windows, Linux). Prefiere una voz masculina en español.

signal speaking(on: bool)

const MALE := ["jorge", "diego", "juan", "carlos", "pablo", "raul", "alvaro", "álvaro", "jorge (", "enrique", "eddy", "reed", "rocko", "grandpa", "male", "hombre"]
var store: Node
var enabled = true

func setup(s: Node) -> void:
	store = s
	enabled = bool(store.setting("voiceOn", true))
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_STARTED, func(_id): speaking.emit(true))
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, func(_id): speaking.emit(false))
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, func(_id): speaking.emit(false))

func available() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and not voices().is_empty()

func voices() -> Array:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return []
	var out = []
	for v in DisplayServer.tts_get_voices():
		if str(v.get("language", "")).to_lower().begins_with("es"):
			out.append(v)
	out.sort_custom(func(a, b): return _score(a) > _score(b))
	return out

func _score(v: Dictionary) -> int:
	var n = str(v.get("name", "")).to_lower()
	var s = 0
	for m in MALE:
		if n.contains(m):
			s += 10
	if str(v.get("language", "")).to_lower() in ["es-es", "es_es"]:
		s += 3
	if n.contains("premium") or n.contains("enhanced") or n.contains("mejorada") or n.contains("natural"):
		s += 5
	return s

func is_male(v: Dictionary) -> bool:
	var n = str(v.get("name", "")).to_lower()
	for m in MALE:
		if n.contains(m):
			return true
	return false

func current_voice() -> String:
	var saved = str(store.setting("voice", ""))
	var vs = voices()
	for v in vs:
		if v["id"] == saved:
			return saved
	return vs[0]["id"] if not vs.is_empty() else ""

func speak(text: String, force := false) -> void:
	if (not enabled and not force) or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	var t = _plain(text)
	if t == "":
		return
	var vid = current_voice()
	if vid == "":
		return
	var male = false
	for v in voices():
		if v["id"] == vid:
			male = is_male(v)
	DisplayServer.tts_speak(t, vid, 80, 1.0 if male else 0.75, float(store.setting("voiceRate", 1.0)), 0, true)

func stop() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()

func _plain(t: String) -> String:
	var r = t.replace("·", ",").replace("«", "").replace("»", "").replace("*", "").replace("#", "")
	return r.strip_edges().left(1200)
