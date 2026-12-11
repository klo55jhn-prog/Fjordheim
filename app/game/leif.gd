extends Node
## Leif, el consejero: conversación sin conexión con muchas respuestas y, si hay clave de Claude, IA con herramientas.

signal answered(text: String, actions: Array)
signal thinking(on: bool)

const P := preload("res://game/parse.gd")
const MODEL := "claude-opus-5-5"
var store: Node
var main: Node
var _last = {}
var _http: HTTPRequest
var busy = false

func setup(m: Node) -> void:
	main = m
	store = m.store
	_http = HTTPRequest.new()
	_http.timeout = 90.0
	add_child(_http)

# ---------- utilidades de estilo ----------
func you() -> String:
	return str(store.setting("callme", "mi jarl"))

func tone() -> String:
	return str(store.setting("tone", "cercano"))

func village() -> String:
	return str(store.setting("village", "FarToTheWest"))

func pick(key: String, arr: Array) -> String:
	if arr.size() == 1:
		return arr[0]
	var i = randi() % arr.size()
	if _last.get(key, -1) == i:
		i = (i + 1) % arr.size()
	_last[key] = i
	return arr[i]

func fmt_task(it: Dictionary) -> String:
	var s = "«%s»" % it.get("title", "")
	var due = str(it.get("due", ""))
	if due != "":
		s += " (" + nice_date(due) + ")"
	return s

func nice_date(d: String) -> String:
	var t: String = store.today()
	if d == t: return "hoy"
	if d == store.add_days(t, 1): return "mañana"
	if d == store.add_days(t, -1): return "ayer"
	if d < t: return "vencida el " + d.substr(8, 2) + "/" + d.substr(5, 2)
	var names = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
	if d <= store.add_days(t, 6): return "el " + names[store.weekday(d)]
	return "el " + d.substr(8, 2) + "/" + d.substr(5, 2)

func greeting_word() -> String:
	var h: int = Time.get_time_dict_from_system()["hour"]
	if h < 6: return "Aún es de noche"
	if h < 13: return "Buenos días"
	if h < 20: return "Buenas tardes"
	return "Buenas noches"

# ---------- entrada ----------
func ask(text: String) -> void:
	text = text.strip_edges()
	if text == "":
		return
	store.chat_add("user", text)
	var key = str(store.setting("apikey", ""))
	if key != "" and not busy:
		_ask_ai(text, key)
		return
	var r = reply(text)
	store.chat_add("assistant", r["text"])
	answered.emit(r["text"], r.get("actions", []))

func greet() -> Dictionary:
	var t: Array = store.view("hoy")
	var od: Array = store.overdue()
	var g = greeting_word() + ", " + you() + "."
	if store.items.is_empty():
		return {"text": g + " Soy Leif. %s está esperando a sus primeros vecinos: cada proyecto será una casa larga, cada tarea una piedra rúnica, cada idea un barco en el fiordo y cada hábito un brasero. ¿Levantamos la primera casa?" % village(),
			"actions": [["Poblar con ejemplos", func(): main.seed_examples(); store.changed.emit()]]}
	var s = g + " "
	if od.size() > 0:
		s += pick("g_od", ["Hay %d runas vencidas que piden atención. " % od.size(), "Veo %d tareas que se nos pasaron de fecha. " % od.size()])
	if t.size() > 0:
		s += pick("g_t", ["Para hoy tienes %d tareas. La primera: %s." % [t.size(), fmt_task(t[0])], "Hoy te esperan %d runas; yo empezaría por %s." % [t.size(), fmt_task(t[0])]])
	else:
		s += pick("g_free", ["Hoy no hay nada urgente. Buen día para avanzar un proyecto o descansar.", "El día está despejado de urgencias. ¿Quieres que planifiquemos algo?"])
	return {"text": s}

func reply(text: String) -> Dictionary:
	var q: String = store.norm(text)
	var has = func(words: Array) -> bool:
		for w in words:
			if q.contains(w):
				return true
		return false
	# órdenes
	var m = RegEx.create_from_string("^(?:crea|crear|anade|añade|apunta|anota|pon|agrega|nueva|nuevo)\\s+(?:una?\\s+)?(tarea|idea|proyecto|habito|recompensa)?\\s*:?\\s*(.+)$").search(q)
	if m:
		var kind = m.get_string(1)
		var rest = text.substr(text.length() - m.get_string(2).length())
		var pref = {"idea": "idea: ", "proyecto": "proyecto: ", "habito": "hábito: ", "recompensa": "recompensa: "}.get(kind, "")
		var it: Dictionary = main.quick_add(pref + rest)
		return {"text": pick("created", ["Hecho, " + you() + ": %s ya está en el pueblo.", "Tallado. %s tiene su sitio.", "Listo, he añadido %s."]) % ("«" + it["title"] + "»")}
	m = RegEx.create_from_string("^(?:recuerda que|recuerda|acuerdate de que|apunta que)\\s+(.+)$").search(q)
	if m:
		store.remember(text.substr(text.length() - m.get_string(1).length()))
		return {"text": pick("mem", ["Lo guardo en mi memoria, " + you() + ".", "Tallado en mi memoria. No lo olvidaré.", "Entendido, lo recordaré."])}
	m = RegEx.create_from_string("^(?:completa|completar|termina|he terminado|termine|ya hice|hecho|marca como hecha|tache|tacha)\\s+(?:la tarea\\s+)?(.+)$").search(q)
	if m:
		var it = store.find_by_title(m.get_string(1), "task")
		if it:
			store.complete(it)
			return {"text": pick("done", ["¡Bien hecho! %s queda grabada en tu saga.", "Una runa menos. %s, completada.", "¡Skål! %s está hecha."]) % fmt_task(it)}
		return {"text": "No encuentro esa tarea. Dime el nombre tal como aparece en el organizador."}
	m = RegEx.create_from_string("^(?:pospon|aplaza|mueve|pasa)\\s+(.+?)(?:\\s+a\\s+manana)?$").search(q)
	if m:
		var it = store.find_by_title(m.get_string(1), "task")
		if it:
			store.postpone(it)
			return {"text": "He movido %s a mañana. Descansar también es estrategia." % fmt_task(it)}
	if q.begins_with("tengo que ") or q.begins_with("necesito ") or q.begins_with("debo ") or q.begins_with("me toca "):
		var rest = text.split(" ", false, 2)
		var title = text.substr(text.find(" ") + 1)
		if q.begins_with("tengo que "):
			title = text.substr(10)
		return {"text": "¿Lo apunto como tarea? «%s»" % title.strip_edges(), "actions": [["Sí, apúntalo", func(): main.quick_add(title); main.leif_say("Apuntado.")], ["No", func(): pass]]}
	# temas
	if has.call(["hola", "buenas", "hey", "saludos", "buenos dias", "que tal"]) and q.length() < 30:
		return greet()
	if has.call(["como estas", "que tal estas", "como te va", "como andas"]):
		return {"text": pick("howru", ["Con el fuego vivo y la barba en orden, " + you() + ". ¿Y tú, cómo llevas el día?", "Bien, mirando el fiordo. Los cuervos dicen que hoy es buen día para avanzar.", "Como un roble en invierno: quieto, pero vivo. ¿En qué te ayudo?"])}
	if has.call(["quien eres", "que eres", "como te llamas", "presentate"]):
		return {"text": "Soy Leif, consejero de " + village() + ". Guardo tus proyectos, tareas, ideas y hábitos, te digo por dónde empezar, vigilo tu carga de trabajo y te cuento alguna historia de los dioses cuando hace falta. Puedes hablarme con el micro o escribirme."}
	if has.call(["que puedes hacer", "ayuda", "que sabes hacer", "comandos"]):
		return {"text": "Puedo:\n· Decirte por dónde empezar («¿qué hago ahora?»).\n· Planificar tu día o tu semana («planifica mi día»).\n· Crear cosas («añade tarea llamar al banco mañana alta», «idea: …», «proyecto: …»).\n· Completar o posponer («he terminado llamar al banco», «pospón gimnasio»).\n· Recordar cosas de ti («recuerda que trabajo mejor por las mañanas»).\n· Contarte mitos, refranes o un chiste, darte ánimo y pensar ideas contigo («lluvia de ideas sobre mi web»)."}
	if has.call(["que hago", "por donde empiezo", "que sigue", "siguiente", "que toca", "ahora que"]):
		return _next()
	if has.call(["planifica", "plan del dia", "organiza mi dia", "mi dia", "plan de hoy", "agenda"]):
		return _plan_day()
	if has.call(["semana", "plan semanal"]):
		return _plan_week()
	if has.call(["agobiad", "estresad", "mucho trabajo", "carga", "saturad", "no llego", "abrumad", "demasiado"]):
		return _load()
	if has.call(["animo", "motiva", "no tengo ganas", "pereza", "cansad", "desanimad", "no puedo", "triste"]):
		return {"text": _motivation()}
	if has.call(["lluvia de ideas", "ideas sobre", "ideas para", "brainstorm", "se me ocurre", "ayudame a pensar"]):
		return _brainstorm(text)
	if has.call(["historia", "leyenda", "mito", "cuentame algo", "cuento"]):
		return {"text": pick("myth", MYTHS)}
	if has.call(["refran", "proverbio", "consejo", "sabiduria", "frase"]):
		return {"text": "Dicen los viejos: «" + pick("prov", PROVERBS) + "»"}
	if has.call(["chiste", "algo gracioso", "hazme reir"]):
		return {"text": pick("joke", JOKES)}
	if has.call(["odin", "thor", "loki", "freya", "frigg", "baldr", "tyr", "heimdall", "valhalla", "yggdrasil", "ragnarok", "valquiria"]):
		return {"text": _god(q)}
	if has.call(["tiempo", "clima", "llueve", "lluvia", "frio", "calor", "nieva", "temperatura"]):
		return {"text": main.weather_text()}
	if has.call(["que hora", "que dia", "fecha"]):
		var d = Time.get_datetime_dict_from_system()
		return {"text": "Son las %02d:%02d del %s, %d de %s." % [d["hour"], d["minute"], ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"][d["weekday"]], d["day"], ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"][d["month"] - 1]]}
	if has.call(["habito", "racha"]):
		return _habits()
	if has.call(["nivel", "renombre", "oro", "puntos", "saga"]):
		var r: Dictionary = store.renown()
		return {"text": "Eres %s, nivel %d, con %d de renombre y %d monedas de oro. Te faltan %d para el siguiente nivel. Hoy llevas %d tareas hechas." % [r["title"], r["lv"], r["pts"], store.gold(), r["need"] - r["into"], store.done_today()]}
	if has.call(["que sabes de mi", "que recuerdas", "mi memoria", "que te he contado"]):
		var mem: Array = store.memories()
		if mem.is_empty():
			return {"text": "Aún no sé mucho de ti. Cuéntame cosas: «recuerda que los lunes voy al gimnasio»."}
		var lines = []
		for x in mem.slice(-12):
			lines.append("· " + str(x["texto"]))
		return {"text": "Esto es lo que tengo tallado sobre ti:\n" + "\n".join(lines)}
	if has.call(["gracias", "genial", "perfecto", "eres el mejor"]):
		return {"text": pick("thanks", ["A tu servicio, " + you() + ".", "Para eso estoy junto al fuego.", "¡Skål! Seguimos.", "Un placer. Los dioses aprueban el trabajo bien hecho."])}
	if has.call(["adios", "hasta luego", "me voy", "buenas noches", "hasta manana"]):
		return {"text": pick("bye", ["Que los vientos te sean favorables, " + you() + ".", "Mantendré el fuego encendido.", "Descansa. Mañana el fiordo seguirá aquí."])}
	if has.call(["idea"]):
		return {"text": "Si tienes una idea, escríbela así y la anclo en el fiordo: «idea: lo que se te ocurra»."}
	return {"text": pick("fallback", [
		"No estoy seguro de entenderte, " + you() + ". Puedes preguntarme por dónde empezar, pedirme un plan del día o contarme algo para que lo recuerde.",
		"Hmm. Las runas no me dicen nada claro. ¿Quieres que lo apunte como tarea?",
		"Eso escapa a mi sabiduría de consejero. Prueba con «¿qué hago ahora?» o «cuéntame un mito».",
	]), "actions": [["Apuntarlo como tarea", func(): main.quick_add(text); main.leif_say("Apuntado en el pueblo.")]]}

# ---------- respuestas con contexto ----------
func _next() -> Dictionary:
	var it = store.next_task()
	if it == null:
		return {"text": pick("nothing", ["No hay tareas pendientes. Buen momento para una idea nueva o para descansar junto al fuego.", "Todo hecho. Hasta Odín descansa a veces."])}
	var why = ""
	if str(it.get("due", "")) != "" and str(it["due"]) < store.today():
		why = "porque se nos pasó la fecha"
	elif it.get("priority") == "alta":
		why = "porque es de prioridad alta"
	else:
		why = "porque es lo más cercano en el calendario"
	var h = float(it.get("hours", 1))
	var tip = " Pon el modo enfoque 25 minutos y avanza solo el primer paso." if h >= 2.0 else " Es corta: quítatela de encima."
	return {"text": "Yo empezaría por %s, %s.%s" % [fmt_task(it), why, tip], "actions": [["Marcar como hecha", func(): store.complete(it); main.leif_say("¡Bien hecho!")], ["Pasar a mañana", func(): store.postpone(it)]]}

func _plan_day() -> Dictionary:
	var od: Array = store.overdue()
	var today: Array = store.view("hoy")
	var cap: float = store.capacity() / 5.0
	var lines = []
	var used = 0.0
	var later = []
	for it in today:
		var h = float(it.get("hours", 1))
		if used + h <= cap + 0.5 or lines.is_empty():
			lines.append("· %s — %s h" % [fmt_task(it), str(snappedf(h, 0.25))])
			used += h
		else:
			later.append(it)
	if lines.is_empty():
		var nx: Array = store.view("semana")
		if nx.is_empty():
			return {"text": "Hoy no hay nada en el calendario. Te propongo elegir una tarea de un proyecto y dedicarle una hora."}
		return {"text": "Hoy está libre. Si quieres adelantar: %s." % fmt_task(nx[0])}
	var s = "Plan para hoy (unas %s h de las %s que sueles tener):\n%s" % [str(snappedf(used, 0.5)), str(snappedf(cap, 0.5)), "\n".join(lines)]
	var acts = []
	if not later.is_empty():
		s += "\n\nNo cabe todo: dejaría %d para mañana." % later.size()
		acts.append(["Mover lo que no cabe a mañana", func():
			for it in later:
				store.postpone(it)
			main.leif_say("Hecho: el plan de hoy ya es realista.")])
	if od.size() > 0:
		s += "\nOjo: %d de ellas están vencidas." % od.size()
	return {"text": s, "actions": acts}

func _plan_week() -> Dictionary:
	var wk: Array = store.view("semana")
	if wk.is_empty():
		return {"text": "Esta semana no hay nada con fecha. Buen momento para decidir qué quieres conseguir."}
	var by = {}
	for it in wk:
		var d = nice_date(str(it.get("due", "")))
		if not by.has(d):
			by[d] = []
		by[d].append(it["title"])
	var lines = []
	for d in by:
		lines.append("· %s: %s" % [d.capitalize(), ", ".join(by[d])])
	return {"text": "Tu semana:\n" + "\n".join(lines) + "\n\nCarga: %d %% de tu tiempo disponible." % int(store.load_ratio() * 100)}

func _load() -> Dictionary:
	var r: float = store.load_ratio()
	var pct = int(r * 100)
	if r < 0.7:
		return {"text": "Tu carga real esta semana es del %d %%. Vas holgado, %s. Respira: lo que sientes puede ser ruido, no exceso de trabajo. ¿Elegimos una sola cosa para hoy?" % [pct, you()]}
	var low = store.of_type("task").filter(func(it): return it.get("priority") == "baja" and str(it.get("due", "")) != "")
	var s = "Tu carga está al %d %%. Es mucho. Propongo tres cosas: mover lo de prioridad baja a la semana que viene, partir la tarea más grande en pasos y decir que no a lo nuevo hasta el lunes." % pct
	var acts = []
	if not low.is_empty():
		acts.append(["Aplazar %d tareas de prioridad baja" % low.size(), func():
			for it in low:
				it["due"] = store.add_days(store.today(), 7)
				store.put(it)
			main.leif_say("Hecho. Una semana más de margen para lo menos importante.")])
	return {"text": s, "actions": acts}

func _habits() -> Dictionary:
	var hs: Array = store.of_type("habit")
	if hs.is_empty():
		return {"text": "Aún no tienes hábitos. Crea uno con «hábito: leer 20 minutos» y encenderé un brasero en la plaza."}
	var lines = []
	for h in hs:
		var st: int = store.habit_streak(h)
		lines.append("· %s: racha de %d días%s" % [h["title"], st, " (hoy hecho)" if h.get("log", {}).has(store.today()) else ""])
	return {"text": "Tus braseros:\n" + "\n".join(lines)}

func _motivation() -> String:
	var it = store.next_task()
	var base = pick("mot", [
		"Ningún drakkar cruzó el mar de un solo golpe de remo. Uno, y luego otro.",
		"Las ganas llegan después de empezar, no antes. Cinco minutos y decides si sigues.",
		"Hasta Thor tuvo días en que el martillo pesaba. Hoy basta con hacer una cosa pequeña.",
		"Tu saga no se escribe con días perfectos, sino con días en los que no abandonas.",
		"El fuego no se mantiene con un tronco enorme, sino con ramitas a tiempo.",
	])
	if it:
		base += " ¿Qué tal empezar solo el primer paso de " + fmt_task(it) + "?"
	return base

func _brainstorm(text: String) -> Dictionary:
	var topic = text
	for k in ["lluvia de ideas sobre", "lluvia de ideas para", "ideas sobre", "ideas para", "ayudame a pensar", "ayúdame a pensar"]:
		var i = text.to_lower().find(k)
		if i >= 0:
			topic = text.substr(i + k.length()).strip_edges()
	if topic == "" or topic == text:
		topic = "tu idea"
	var qs = [
		"¿Cómo sería %s si tuviera que estar listo en una semana?",
		"¿Qué parte de %s podrías quitar sin que pierda su esencia?",
		"¿Quién más ha hecho algo parecido a %s y qué harías distinto?",
		"¿Cómo lo explicarías a un niño de diez años?",
		"¿Qué pasaría si %s fuera el doble de ambicioso? ¿Y la mitad?",
		"¿Qué recurso tienes ya (personas, cosas, saberes) que encaje con %s?",
		"¿Cuál es el primer paso que podrías hacer hoy en 15 minutos?",
	]
	qs.shuffle()
	var lines = []
	for x in qs.slice(0, 4):
		lines.append("· " + (x % topic if x.contains("%s") else x))
	return {"text": "Pensemos %s desde varios ángulos:\n%s\n\nCuando te salga algo, dime «idea: …» y lo anclo en el fiordo." % [topic, "\n".join(lines)]}

func _god(q: String) -> String:
	var d = {
		"odin": "Odín, el Padre de Todos, dio un ojo en el pozo de Mímir a cambio de sabiduría y se colgó nueve noches del Yggdrasil para aprender las runas. Sus cuervos, Hugin y Munin (pensamiento y memoria), le traen noticias del mundo cada día.",
		"thor": "Thor protege a los hombres con Mjölnir, su martillo, que siempre vuelve a su mano. Viaja en un carro tirado por dos machos cabríos y su trueno se oye cuando lucha contra los gigantes.",
		"loki": "Loki, el embaucador, es astuto y cambiante: tan pronto ayuda a los dioses como los mete en apuros. Dicen que el Ragnarök empezará cuando rompa sus cadenas.",
		"freya": "Freya, señora del amor y de la guerra, recibe en su salón Fólkvangr a la mitad de los caídos en batalla. Viaja en un carro tirado por gatos y llora lágrimas de oro rojo.",
		"frigg": "Frigg, esposa de Odín, conoce el destino de todos aunque nunca lo cuenta. Hila las nubes en su rueca.",
		"baldr": "Baldr era el más luminoso de los dioses. Frigg hizo jurar a todo lo que existe que no le haría daño, salvo al muérdago, que parecía demasiado joven. Loki lo descubrió.",
		"tyr": "Týr puso su mano en la boca del lobo Fenrir como prenda de buena fe mientras los dioses lo ataban. Fenrir quedó atado y Týr perdió la mano. Es el dios de la palabra dada.",
		"heimdall": "Heimdall vigila el puente del arcoíris, Bifröst. Oye crecer la hierba y la lana de las ovejas, y tocará el cuerno Gjallarhorn cuando llegue el fin.",
		"valhalla": "El Valhalla es el salón de Odín, con techo de escudos y vigas de lanzas. Allí los guerreros comen, beben y se entrenan esperando el Ragnarök.",
		"yggdrasil": "Yggdrasil es el fresno del mundo: sus raíces y ramas unen los nueve mundos. Una ardilla, Ratatösk, corre por su tronco llevando chismes entre el águila de la copa y el dragón de las raíces.",
		"ragnarok": "El Ragnarök es el final y el principio: el lobo devora el sol, los dioses caen… y después la tierra renace verde del mar, y unos pocos vuelven a empezar.",
		"valquiria": "Las valquirias eligen a los caídos dignos y los llevan al Valhalla. Su nombre significa «las que eligen a los muertos».",
	}
	for k in d:
		if q.contains(k):
			return d[k]
	return pick("myth", MYTHS)

const MYTHS := [
	"Cuentan que al principio solo había un gran vacío, Ginnungagap, entre el fuego de Muspelheim y el hielo de Niflheim. Donde el calor tocó la escarcha nació el gigante Ymir, y de su cuerpo los dioses hicieron el mundo: la tierra de su carne, el mar de su sangre y el cielo de su cráneo.",
	"Thor fue una vez a pescar con el gigante Hymir. Usó como cebo la cabeza de un buey y picó la Serpiente del Mundo, Jörmungandr. Tiró tan fuerte que atravesó el bote con los pies, pero el gigante, asustado, cortó el sedal. Desde entonces se esperan el uno al otro.",
	"Un gigante ofreció construir la muralla de Asgard en un solo invierno a cambio del sol, la luna y Freya. Loki convenció a los dioses de aceptar, seguro de que fallaría, pero su caballo trabajaba como diez. Al final Loki se transformó en yegua y distrajo al caballo… y así nació Sleipnir, el corcel de ocho patas de Odín.",
	"Odín quería la sabiduría del pozo de Mímir. El precio era un ojo, y lo pagó sin dudar. Por eso los sabios dicen que quien quiere ver lejos debe estar dispuesto a renunciar a algo.",
	"El hidromiel de la poesía se hizo con la sangre del sabio Kvasir. Odín lo recuperó de los gigantes transformado en serpiente y luego en águila. Algunas gotas cayeron por el camino: esa es la poesía de los malos poetas.",
	"Los dioses intentaron atar al lobo Fenrir con dos cadenas enormes y las rompió. La tercera, Gleipnir, la hicieron los enanos con cosas que no existen: el ruido de los pasos de un gato, la barba de una mujer y las raíces de una montaña. Era fina como la seda y no la pudo romper.",
	"Thor despertó un día sin su martillo: lo había robado el gigante Thrym, que pedía casarse con Freya. Thor se vistió de novia, con velo y todo, y Loki de doncella. En el banquete Thor se comió un buey entero. Cuando trajeron el martillo para bendecir la boda, Thor lo agarró y acabó la fiesta a su manera.",
	"Idunn guarda las manzanas que mantienen jóvenes a los dioses. Cuando un gigante la raptó, los dioses envejecieron en días. Loki la rescató convertido en halcón, llevándola transformada en nuez entre sus garras.",
	"Leif Erikson, de quien llevo el nombre, navegó hacia el oeste mucho antes que nadie y encontró una tierra con uvas y bosques: Vinland. Dicen que fue paciente y nunca zarpó sin escuchar antes al viento.",
	"En la corte del gigante Útgarda-Loki, Thor perdió a la lucha contra una anciana y no pudo vaciar un cuerno de beber. Luego supo la verdad: la anciana era la Vejez, que vence a todos, y el cuerno estaba unido al mar. Con sus tragos había creado las mareas.",
]

const PROVERBS := [
	"El que madruga y trabaja mucho tiene medio camino hecho.",
	"Mejor carga no lleva nadie en el camino que mucho buen sentido.",
	"El ganado muere, los parientes mueren, uno mismo muere; pero la buena fama nunca muere.",
	"No alabes el día hasta que haya caído la noche.",
	"El invitado sabio llega a tiempo y se va a tiempo.",
	"Con un amigo, el camino largo se hace corto.",
	"Quien poco habla y mucho escucha, aprende cosas que otros no.",
	"Un hogar propio, aunque sea pequeño, es lo mejor: allí cada uno es señor.",
	"No dejes para el atardecer lo que el amanecer te pide.",
	"Más vale una vela pequeña encendida que una antorcha apagada.",
	"El remero que mira atrás no ve venir la ola.",
	"La comida a su tiempo, el descanso a su hora y la tarea antes de la fiesta.",
	"El hacha mejor afilada es la que se afiló antes de ir al bosque.",
	"Hasta el roble más grande empezó siendo una bellota testaruda.",
	"El mar no se cruza de un salto, sino remada a remada.",
]

const JOKES := [
	"¿Por qué los vikingos nunca se pierden? Porque siempre siguen al norte… y si no, al de enfrente.",
	"Un vikingo entra en una taberna con un martillo. El tabernero pregunta: «¿Thor?». Y él contesta: «No, Thorpedo, pero casi».",
	"¿Qué le dijo un drakkar a otro? «Remamos juntos, ¿o qué?».",
	"Mi casco tiene cuernos para que se me vea venir. Lo malo es en las puertas.",
	"Le pregunté a un cuervo de Odín qué hora era. Me dijo: «Hora de terminar esa tarea».",
	"¿Cuál es el plato favorito de un vikingo? El que no se comió Thor primero.",
	"Los vikingos inventaron el trabajo en remoto: remaban lejos de casa.",
	"Loki me prometió ayudarme con las tareas. Ahora tengo el doble y una cabra en el tejado.",
]

# ---------- IA con Claude (clave propia) ----------
const TOOLS := [
	{"name": "crear_elemento", "description": "Crea una tarea, proyecto, idea o hábito en el pueblo.", "input_schema": {"type": "object", "properties": {
		"tipo": {"type": "string", "enum": ["tarea", "proyecto", "idea", "habito"]}, "titulo": {"type": "string"}, "prioridad": {"type": "string", "enum": ["baja", "media", "alta"]},
		"fecha": {"type": "string", "description": "AAAA-MM-DD"}, "horas": {"type": "number"}, "proyecto_id": {"type": "string"}, "repetir": {"type": "string", "enum": ["", "diaria", "laborables", "semanal", "mensual"]}}, "required": ["tipo", "titulo"]}},
	{"name": "completar", "description": "Marca como hecha una tarea por su id.", "input_schema": {"type": "object", "properties": {"id": {"type": "string"}}, "required": ["id"]}},
	{"name": "cambiar", "description": "Cambia la fecha, prioridad o título de una tarea por su id.", "input_schema": {"type": "object", "properties": {"id": {"type": "string"}, "fecha": {"type": "string"}, "prioridad": {"type": "string", "enum": ["baja", "media", "alta"]}, "titulo": {"type": "string"}}, "required": ["id"]}},
	{"name": "recordar", "description": "Guarda un dato duradero sobre la persona (metas, gustos, horarios).", "input_schema": {"type": "object", "properties": {"dato": {"type": "string"}}, "required": ["dato"]}},
]

func context_text() -> String:
	var lines = ["Hoy es %s. Pueblo: %s. La persona quiere que la llames «%s». Tono: %s." % [store.today(), village(), you(), tone()]]
	lines.append("Carga semanal: %d %% de %s h disponibles." % [int(store.load_ratio() * 100), str(store.capacity())])
	lines.append("Tiempo en Madrid: " + main.weather_text())
	var mem: Array = store.memories()
	if not mem.is_empty():
		lines.append("Lo que recuerdas de la persona: " + "; ".join(mem.map(func(x): return str(x["texto"]))))
	for p in store.of_type("project"):
		var pr: Vector2i = store.project_progress(p)
		lines.append("Proyecto [%s] %s (%d/%d hechas)" % [p["id"], p["title"], pr.x, pr.y])
	for it in store.view("todas").slice(0, 40):
		lines.append("Tarea [%s] %s · prioridad %s · fecha %s · %s h%s" % [it["id"], it["title"], it.get("priority", "media"), it.get("due", "sin fecha"), str(it.get("hours", 1)), " · proyecto " + str(it["projectId"]) if str(it.get("projectId", "")) != "" else ""])
	for it in store.of_type("idea").slice(0, 15):
		lines.append("Idea: " + it["title"])
	for it in store.of_type("habit"):
		lines.append("Hábito: %s (racha %d)" % [it["title"], store.habit_streak(it)])
	return "\n".join(lines)

func _ask_ai(text: String, key: String) -> void:
	busy = true
	thinking.emit(true)
	var sys = "Eres Leif, el consejero vikingo de %s, el pueblo-organizador personal de la persona (proyectos = casas largas, tareas = piedras rúnicas, ideas = barcos en el fiordo, hábitos = braseros). Hablas siempre en español, con calidez y personalidad de viejo navegante nórdico, sin exagerar. Respuestas breves (2 a 6 frases) salvo que te pidan un plan o una historia. Conversa de cualquier tema con naturalidad: también puedes contar mitos nórdicos, bromear o pensar ideas. Usa las herramientas para crear, completar o cambiar cosas cuando te lo pidan, y para recordar datos duraderos de la persona. Tus respuestas se leen en voz alta: no uses markdown ni listas con asteriscos.\n\nContexto actual:\n%s" % [village(), context_text()]
	var conv = []
	for m in store.chat_recent(14):
		var role = "user" if m["rol"] == "user" else "assistant"
		if conv.is_empty() and role != "user":
			continue
		if not conv.is_empty() and conv[-1]["role"] == role:
			conv[-1]["content"] += "\n" + str(m["texto"])
		else:
			conv.append({"role": role, "content": str(m["texto"])})
	if conv.is_empty() or conv[-1]["role"] != "user":
		conv.append({"role": "user", "content": text})
	var out = ""
	for turn in 6:
		var body = {"model": MODEL, "max_tokens": 1500, "system": sys, "tools": TOOLS, "fallbacks": "default", "messages": conv}
		var headers = PackedStringArray(["content-type: application/json", "x-api-key: " + key, "anthropic-version: 2023-06-01", "anthropic-beta: server-side-fallback-2026-07-01"])
		var err = _http.request("https://api.anthropic.com/v1/messages", headers, HTTPClient.METHOD_POST, JSON.stringify(body))
		if err != OK:
			break
		var res: Array = await _http.request_completed
		var code: int = res[1]
		var j = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
		if code != 200 or not (j is Dictionary):
			var msg = ""
			if j is Dictionary and j.get("error") is Dictionary:
				msg = str(j["error"].get("message", ""))
			out = ("Tu clave de Claude no es válida; revísala en «Mi pueblo». " if code == 401 else "No pude hablar con Claude ahora (%s). " % (msg if msg != "" else str(code))) + reply(text)["text"]
			break
		if j.get("stop_reason") == "refusal":
			out = "De eso prefiero no hablar, " + you() + "."
			break
		var said = ""
		var uses = []
		for b in j.get("content", []):
			if b.get("type") == "text":
				said += str(b.get("text", ""))
			elif b.get("type") == "tool_use":
				uses.append(b)
		if said != "":
			out += ("\n\n" if out != "" else "") + said
		if j.get("stop_reason") != "tool_use" or uses.is_empty():
			break
		conv.append({"role": "assistant", "content": j["content"]})
		var results = []
		for u in uses:
			results.append({"type": "tool_result", "tool_use_id": u["id"], "content": JSON.stringify(_run_tool(str(u["name"]), u.get("input", {})))})
		conv.append({"role": "user", "content": results})
	busy = false
	thinking.emit(false)
	if out == "":
		out = "…"
	store.chat_add("assistant", out)
	answered.emit(out, [])

func _run_tool(name: String, a: Dictionary) -> Dictionary:
	match name:
		"crear_elemento":
			var type = {"tarea": "task", "proyecto": "project", "idea": "idea", "habito": "habit"}.get(str(a.get("tipo", "")), "task") as String
			var it: Dictionary = store.new_item(type, {"title": a.get("titulo", ""), "priority": a.get("prioridad", "media"), "due": a.get("fecha", ""), "hours": a.get("horas", 1.0), "projectId": a.get("proyecto_id", ""), "repeat": a.get("repetir", "")})
			store.put(it)
			return {"ok": true, "id": it["id"]}
		"completar":
			var it = store.items.get(str(a.get("id", "")))
			if it == null:
				return {"error": "no existe"}
			store.complete(it)
			return {"ok": true}
		"cambiar":
			var it = store.items.get(str(a.get("id", "")))
			if it == null:
				return {"error": "no existe"}
			if a.has("fecha"): it["due"] = str(a["fecha"])
			if a.has("prioridad"): it["priority"] = str(a["prioridad"])
			if a.has("titulo"): it["title"] = str(a["titulo"]).left(140)
			store.put(it)
			return {"ok": true}
		"recordar":
			store.remember(str(a.get("dato", "")))
			return {"ok": true}
	return {"error": "herramienta desconocida"}
