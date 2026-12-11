extends Node
## Base de datos SQLite del pueblo y reglas del organizador.
## Tablas: items (proyectos, tareas, ideas, hábitos, recompensas), ajustes, recuerdos y conversación de Leif.

signal changed

const DB_PATH := "user://fartothewest.db"
var db: Object  # SQLite (godot-sqlite)
var items = {}  # id -> Dictionary
var settings = {}

func _ready() -> void:
	db = ClassDB.instantiate("SQLite")
	db.path = DB_PATH
	db.verbosity_level = 0
	db.foreign_keys = true
	db.open_db()
	_q("CREATE TABLE IF NOT EXISTS items (id TEXT PRIMARY KEY, type TEXT NOT NULL, title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0, due TEXT, project_id TEXT, updated_at INTEGER, data TEXT NOT NULL)")
	_q("CREATE INDEX IF NOT EXISTS items_type ON items(type, done)")
	_q("CREATE TABLE IF NOT EXISTS ajustes (k TEXT PRIMARY KEY, v TEXT NOT NULL)")
	_q("CREATE TABLE IF NOT EXISTS recuerdos (id INTEGER PRIMARY KEY AUTOINCREMENT, texto TEXT NOT NULL, t INTEGER NOT NULL)")
	_q("CREATE TABLE IF NOT EXISTS charla (id INTEGER PRIMARY KEY AUTOINCREMENT, rol TEXT NOT NULL, texto TEXT NOT NULL, t INTEGER NOT NULL)")
	_q("CREATE TABLE IF NOT EXISTS diario (id INTEGER PRIMARY KEY AUTOINCREMENT, que TEXT NOT NULL, item_id TEXT, t INTEGER NOT NULL)")
	_load()

func _q(sql: String, args: Array = []) -> Array:
	if args.is_empty():
		db.query(sql)
	else:
		db.query_with_bindings(sql, args)
	return db.query_result.duplicate(true)

func _load() -> void:
	items.clear()
	for r in _q("SELECT data FROM items"):
		var d = JSON.parse_string(r["data"])
		if d is Dictionary and d.has("id"):
			items[d["id"]] = d
	settings.clear()
	for r in _q("SELECT k, v FROM ajustes"):
		var v = JSON.parse_string(r["v"])
		settings[r["k"]] = v

# ---------- elementos ----------
func now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)

func uid() -> String:
	return "%x%04x" % [now_ms(), randi() % 65536]

func put(it: Dictionary, quiet := false) -> void:
	it["updatedAt"] = now_ms()
	items[it["id"]] = it
	_q("INSERT OR REPLACE INTO items (id,type,title,done,due,project_id,updated_at,data) VALUES (?,?,?,?,?,?,?,?)",
		[it["id"], it.get("type", "task"), it.get("title", ""), 1 if it.get("done", false) else 0, str(it.get("due", "")), str(it.get("projectId", "")), it["updatedAt"], JSON.stringify(it)])
	if not quiet:
		changed.emit()

func remove(id: String) -> void:
	items.erase(id)
	_q("DELETE FROM items WHERE id = ?", [id])
	changed.emit()

func new_item(type: String, f: Dictionary = {}) -> Dictionary:
	var it = {"id": uid(), "type": type, "title": str(f.get("title", "")).strip_edges().left(140), "notes": str(f.get("notes", "")).left(2000),
		"done": false, "createdAt": now_ms()}
	if type == "task":
		it["projectId"] = str(f.get("projectId", ""))
		it["priority"] = f.get("priority", "media") if f.get("priority", "media") in ["baja", "media", "alta"] else "media"
		it["due"] = str(f.get("due", ""))
		it["hours"] = clampf(float(f.get("hours", 1.0)), 0.25, 200.0)
		it["repeat"] = str(f.get("repeat", ""))
		it["tags"] = f.get("tags", [])
		it["subtasks"] = []
	elif type == "project":
		it["color"] = int(f.get("color", randi() % 6))
		it["due"] = str(f.get("due", ""))
	elif type == "habit":
		it["log"] = {}
	elif type == "reward":
		it["cost"] = int(f.get("cost", 30))
	return it

func of_type(type: String, include_done := false) -> Array:
	var out = []
	for it in items.values():
		if it.get("type") == type and (include_done or not it.get("done", false)):
			out.append(it)
	out.sort_custom(func(a, b): return int(a.get("createdAt", 0)) < int(b.get("createdAt", 0)))
	return out

func find_by_title(text: String, type := "") -> Variant:
	var q = norm(text)
	if q == "":
		return null
	var best = null
	var best_len = 9999
	for it in items.values():
		if type != "" and it.get("type") != type:
			continue
		var t = norm(it.get("title", ""))
		if t == q:
			return it
		if (t.contains(q) or q.contains(t)) and t.length() < best_len and t.length() > 2:
			best = it
			best_len = t.length()
	return best

static func norm(s: String) -> String:
	var r = s.to_lower().strip_edges()
	for p in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ü", "u"], ["ñ", "n"]]:
		r = r.replace(p[0], p[1])
	return r

# ---------- fechas ----------
static func date_str(unix: float) -> String:
	return Time.get_date_string_from_unix_time(int(unix))

func today() -> String:
	return Time.get_date_string_from_system()

func add_days(d: String, n: int) -> String:
	var u = Time.get_unix_time_from_datetime_string(d + "T12:00:00")
	return date_str(u + n * 86400)

func weekday(d: String) -> int:  # 0 = domingo
	return Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime_string(d + "T12:00:00"))["weekday"]

# ---------- acciones ----------
func complete(it: Dictionary) -> void:
	if it.get("type") == "habit":
		var log: Dictionary = it.get("log", {})
		if log.has(today()):
			log.erase(today())
		else:
			log[today()] = true
		it["log"] = log
		put(it)
		journal("habito", it["id"])
		return
	if it.get("done", false):
		it["done"] = false
		it.erase("doneAt")
		put(it)
		return
	var rep = str(it.get("repeat", ""))
	if rep != "" and it.get("type") == "task":
		var copy = it.duplicate(true)
		copy["id"] = uid()
		copy["done"] = true
		copy["doneAt"] = now_ms()
		copy["repeat"] = ""
		put(copy, true)
		var base = str(it.get("due", "")) if str(it.get("due", "")) != "" else today()
		var nd = base
		match rep:
			"diaria": nd = add_days(base, 1)
			"semanal": nd = add_days(base, 7)
			"mensual": nd = add_days(base, 30)
			"laborables":
				nd = add_days(base, 1)
				while weekday(nd) in [0, 6]:
					nd = add_days(nd, 1)
		if nd < today():
			nd = today()
		it["due"] = nd
		for s in it.get("subtasks", []):
			s["done"] = false
		put(it)
	else:
		it["done"] = true
		it["doneAt"] = now_ms()
		put(it)
	journal("hecha", it["id"])

func postpone(it: Dictionary) -> void:
	it["due"] = add_days(today(), 1)
	put(it)

func habit_streak(it: Dictionary) -> int:
	var log: Dictionary = it.get("log", {})
	var d = today()
	if not log.has(d):
		d = add_days(d, -1)
	var n = 0
	while log.has(d):
		n += 1
		d = add_days(d, -1)
	return n

# ---------- vistas ----------
func view(name: String) -> Array:
	var t = today()
	var out = []
	match name:
		"hoy":
			for it in of_type("task"):
				var due = str(it.get("due", ""))
				if (due != "" and due <= t) or (due == "" and it.get("priority") == "alta"):
					out.append(it)
		"semana":
			var lim = add_days(t, 7)
			for it in of_type("task"):
				var due = str(it.get("due", ""))
				if due != "" and due <= lim:
					out.append(it)
		"todas":
			out = of_type("task")
		"proyectos":
			out = of_type("project")
		"ideas":
			out = of_type("idea")
		"habitos":
			out = of_type("habit")
		"hechas":
			for it in items.values():
				if it.get("type") == "task" and it.get("done", false):
					out.append(it)
			out.sort_custom(func(a, b): return int(a.get("doneAt", 0)) > int(b.get("doneAt", 0)))
			return out.slice(0, 60)
	if name in ["hoy", "semana", "todas"]:
		out.sort_custom(_task_order)
	return out

func _task_order(a: Dictionary, b: Dictionary) -> bool:
	var da = str(a.get("due", "")) if str(a.get("due", "")) != "" else "9999"
	var db_ = str(b.get("due", "")) if str(b.get("due", "")) != "" else "9999"
	if da != db_:
		return da < db_
	var pr = {"alta": 0, "media": 1, "baja": 2}
	return pr.get(a.get("priority", "media"), 1) < pr.get(b.get("priority", "media"), 1)

func overdue() -> Array:
	return of_type("task").filter(func(it): return str(it.get("due", "")) != "" and str(it["due"]) < today())

func next_task() -> Variant:
	var v = view("hoy")
	if v.is_empty():
		v = view("todas")
	return v[0] if not v.is_empty() else null

func project_progress(p: Dictionary) -> Vector2i:
	var done = 0
	var total = 0
	for it in items.values():
		if it.get("type") == "task" and it.get("projectId") == p["id"]:
			total += 1
			if it.get("done", false):
				done += 1
	return Vector2i(done, total)

# ---------- carga y renombre ----------
func capacity() -> float:
	return float(settings.get("capacity", 25))

func load_ratio() -> float:
	var t = today()
	var lim = add_days(t, 7)
	var h = 0.0
	for it in of_type("task"):
		var due = str(it.get("due", ""))
		var w = {"alta": 1.3, "media": 1.0, "baja": 0.7}.get(it.get("priority", "media"), 1.0) as float
		if due != "" and due <= lim:
			h += float(it.get("hours", 1)) * w * (1.25 if due < t else 1.0)
		elif due == "":
			h += float(it.get("hours", 1)) * w * 0.25
	return h / maxf(1.0, capacity())

func renown() -> Dictionary:
	var pts = 0
	for it in items.values():
		if it.get("type") == "task" and it.get("done", false):
			pts += {"alta": 60, "media": 40, "baja": 25}.get(it.get("priority", "media"), 40)
		elif it.get("type") == "habit":
			pts += 15 * it.get("log", {}).size()
	pts += int(settings.get("focusMin", 0))
	var lv = 1
	var need = 100
	var rest = pts
	while rest >= need:
		rest -= need
		lv += 1
		need = int(need * 1.25)
	var titles = ["Granjero", "Pescador", "Remero", "Guerrero", "Escudero", "Thane", "Hersir", "Jarl", "Señor del fiordo", "Rey del norte"]
	return {"pts": pts, "lv": lv, "into": rest, "need": need, "title": titles[mini(lv - 1, titles.size() - 1)]}

func gold() -> int:
	return int(renown()["pts"] / 2) - int(settings.get("spent", 0))

# ---------- ajustes ----------
func setting(k: String, def: Variant = null) -> Variant:
	return settings.get(k, def)

func set_setting(k: String, v: Variant) -> void:
	settings[k] = v
	_q("INSERT OR REPLACE INTO ajustes (k, v) VALUES (?, ?)", [k, JSON.stringify(v)])
	changed.emit()

# ---------- Leif ----------
func memories() -> Array:
	return _q("SELECT id, texto FROM recuerdos ORDER BY id")

func remember(text: String) -> void:
	text = text.strip_edges().left(200)
	if text == "":
		return
	for m in memories():
		if norm(m["texto"]) == norm(text):
			return
	_q("INSERT INTO recuerdos (texto, t) VALUES (?, ?)", [text, now_ms()])

func forget(id: int) -> void:
	_q("DELETE FROM recuerdos WHERE id = ?", [id])

func chat_add(role: String, text: String) -> void:
	_q("INSERT INTO charla (rol, texto, t) VALUES (?, ?, ?)", [role, text.left(3000), now_ms()])
	_q("DELETE FROM charla WHERE id NOT IN (SELECT id FROM charla ORDER BY id DESC LIMIT 200)")

func chat_recent(n: int) -> Array:
	var r = _q("SELECT rol, texto FROM charla ORDER BY id DESC LIMIT ?", [n])
	r.reverse()
	return r

func chat_clear() -> void:
	_q("DELETE FROM charla")

func journal(what: String, id: String) -> void:
	_q("INSERT INTO diario (que, item_id, t) VALUES (?, ?, ?)", [what, id, now_ms()])

func done_today() -> int:
	var start = int(Time.get_unix_time_from_datetime_string(today() + "T00:00:00") * 1000)
	var r = _q("SELECT COUNT(*) AS n FROM diario WHERE que = 'hecha' AND t >= ?", [start])
	return int(r[0]["n"]) if not r.is_empty() else 0

# ---------- copia de seguridad (compatible con la versión web) ----------
func export_json(path: String) -> bool:
	var mem = []
	for m in memories():
		mem.append({"t": m["texto"]})
	var data = {"app": "FarToTheWest", "v": 2, "at": Time.get_datetime_string_from_system(true), "items": items.values(), "settings": settings, "leif": {"mem": mem, "hist": []}}
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, " "))
	return true

func import_json(path: String) -> int:
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1
	var j = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or not (j.get("items") is Array):
		return -1
	var n = 0
	db.query("BEGIN")
	for it in j["items"]:
		if it is Dictionary and it.has("id") and it.has("type"):
			var cur = items.get(it["id"])
			if cur and int(cur.get("updatedAt", 0)) > int(it.get("updatedAt", 0)):
				continue
			put(it, true)
			n += 1
	db.query("COMMIT")
	if j.get("settings") is Dictionary:
		for k in j["settings"]:
			if not settings.has(k):
				set_setting(k, j["settings"][k])
	if j.get("leif") is Dictionary and j["leif"].get("mem") is Array:
		for m in j["leif"]["mem"]:
			if m is Dictionary and m.has("t"):
				remember(str(m["t"]))
	changed.emit()
	return n
