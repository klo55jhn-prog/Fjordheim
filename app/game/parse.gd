extends RefCounted
## Añadido rápido en lenguaje natural:
## "Pagar el alquiler el viernes alta 30min #mudanza", "idea: podcast", "proyecto: web",
## "hábito: leer 20 minutos", "Gimnasio cada lunes 1h", "@casa", "mañana", "en 3 días", "15/01".

const DAYS := {"domingo": 0, "lunes": 1, "martes": 2, "miercoles": 3, "jueves": 4, "viernes": 5, "sabado": 6}

static func parse(text: String, store: Node) -> Dictionary:
	var raw = text.strip_edges()
	var low: String = store.norm(raw)
	var out = {"type": "task", "title": raw, "priority": "media", "due": "", "hours": 1.0, "repeat": "", "projectId": "", "tags": []}
	var prefixes = {"idea:": "idea", "proyecto:": "project", "habito:": "habit", "hábito:": "habit", "recompensa:": "reward", "tarea:": "task"}
	for p in prefixes:
		if low.begins_with(store.norm(p)):
			out["type"] = prefixes[p]
			raw = raw.substr(p.length()).strip_edges()
			low = store.norm(raw)
			break
	var words = raw.split(" ", false)
	var keep = []
	var t: String = store.today()
	var i = 0
	while i < words.size():
		var w: String = words[i]
		var n: String = store.norm(w).trim_suffix(",").trim_suffix(".")
		var nxt: String = store.norm(words[i + 1]) if i + 1 < words.size() else ""
		var used = true
		if n in ["alta", "urgente", "!"] or n == "!!":
			out["priority"] = "alta"
		elif n == "baja":
			out["priority"] = "baja"
		elif n == "media":
			out["priority"] = "media"
		elif n == "hoy":
			out["due"] = t
		elif n == "manana":
			out["due"] = store.add_days(t, 1)
		elif n == "pasado" and nxt == "manana":
			out["due"] = store.add_days(t, 2); i += 1
		elif n in ["el", "este", "para"] and DAYS.has(nxt):
			out["due"] = _next_weekday(store, DAYS[nxt]); i += 1
		elif DAYS.has(n):
			out["due"] = _next_weekday(store, DAYS[n])
		elif n == "cada" and (DAYS.has(nxt) or nxt in ["dia", "semana", "mes"]):
			if nxt == "dia": out["repeat"] = "diaria"
			elif nxt == "mes": out["repeat"] = "mensual"
			else:
				out["repeat"] = "semanal"
				if DAYS.has(nxt): out["due"] = _next_weekday(store, DAYS[nxt], true)
			i += 1
		elif n in ["diaria", "diariamente", "a diario"]:
			out["repeat"] = "diaria"
		elif n == "laborables":
			out["repeat"] = "laborables"
		elif n == "en" and nxt.is_valid_int() and i + 2 < words.size() and store.norm(words[i + 2]).begins_with("dia"):
			out["due"] = store.add_days(t, int(nxt)); i += 2
		elif n == "proxima" and nxt == "semana":
			out["due"] = store.add_days(t, 7); i += 1
		elif _is_date(n):
			out["due"] = _date(n, store)
		elif _hours(n) > 0.0:
			out["hours"] = _hours(n)
		elif n.begins_with("#") and n.length() > 1:
			var p = store.find_by_title(n.substr(1).replace("-", " "), "project")
			if p:
				out["projectId"] = p["id"]
			else:
				used = false
		elif n.begins_with("@") and n.length() > 1:
			out["tags"].append(n.substr(1).left(24))
		elif out["type"] == "reward" and n.is_valid_int():
			out["cost"] = int(n)
		else:
			used = false
		if not used:
			keep.append(w)
		i += 1
	var title = " ".join(keep).strip_edges()
	for junk in [" el", " para", " de", " a"]:
		if title.ends_with(junk):
			title = title.left(title.length() - junk.length())
	out["title"] = title.left(140) if title != "" else raw.left(140)
	if out["type"] == "habit":
		out["title"] = raw.left(140)
	return out

static func _next_weekday(store: Node, wd: int, allow_today := false) -> String:
	var d: String = store.today()
	for k in 8:
		var c: String = store.add_days(d, k)
		if (k > 0 or allow_today) and store.weekday(c) == wd:
			return c
	return d

static func _is_date(n: String) -> bool:
	var r = RegEx.create_from_string("^(\\d{1,2})/(\\d{1,2})(/(\\d{2,4}))?$")
	return r.search(n) != null or RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}$").search(n) != null

static func _date(n: String, store: Node) -> String:
	if n.length() == 10 and n[4] == "-":
		return n
	var p = n.split("/")
	var now = Time.get_date_dict_from_system()
	var y = int(p[2]) if p.size() > 2 else int(now["year"])
	if y < 100:
		y += 2000
	var s = "%04d-%02d-%02d" % [y, int(p[1]), int(p[0])]
	if p.size() <= 2 and s < store.today():
		s = "%04d-%02d-%02d" % [y + 1, int(p[1]), int(p[0])]
	return s

static func _hours(n: String) -> float:
	var r = RegEx.create_from_string("^(\\d+(?:[.,]\\d+)?)(h|hora|horas|min|m|minutos)$")
	var m = r.search(n)
	if m == null:
		return 0.0
	var v = float(m.get_string(1).replace(",", "."))
	return v / 60.0 if m.get_string(2).begins_with("m") else v
