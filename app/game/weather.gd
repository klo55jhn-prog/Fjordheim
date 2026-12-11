extends Node
## Tiempo real de Madrid desde Open-Meteo.

signal updated(w: Dictionary)

const URL := "https://api.open-meteo.com/v1/forecast?latitude=40.4168&longitude=-3.7038&current=temperature_2m,weather_code,cloud_cover,wind_speed_10m&timezone=Europe%2FMadrid"
var current = {}
var _http: HTTPRequest

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 15
	add_child(_http)
	_http.request_completed.connect(_on_done)
	var t = Timer.new()
	t.wait_time = 1800
	t.autostart = true
	t.timeout.connect(refresh)
	add_child(t)
	refresh()

func refresh() -> void:
	if _http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_http.request(URL)

func _on_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var j = JSON.parse_string(body.get_string_from_utf8())
	if not (j is Dictionary) or not (j.get("current") is Dictionary):
		return
	var c: Dictionary = j["current"]
	current = {"kind": kind(int(c.get("weather_code", 0)), float(c.get("wind_speed_10m", 0))), "temp": roundi(float(c.get("temperature_2m", 10))),
		"wind": roundi(float(c.get("wind_speed_10m", 0))), "cloud": float(c.get("cloud_cover", 0)), "code": int(c.get("weather_code", 0))}
	updated.emit(current)

static func kind(code: int, wind: float) -> String:
	if code in [71, 73, 75, 77, 85, 86]:
		return "ventisca" if wind > 35 else "nieve"
	if code in [95, 96, 99]:
		return "tormenta"
	if code in [45, 48]:
		return "niebla"
	if code >= 51 and code <= 82:
		return "lluvia"
	if code >= 2:
		return "nubes"
	return "claro"

const NAMES := {"claro": "Despejado", "nubes": "Nubes", "niebla": "Niebla", "lluvia": "Lluvia", "nieve": "Nieve", "tormenta": "Tormenta", "ventisca": "Ventisca"}
