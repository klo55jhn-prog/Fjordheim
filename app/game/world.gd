extends Node3D
## El mundo 3D: fiordo, montañas, cielo de Madrid, pueblo y los elementos del organizador.

signal picked(id: String)
signal picked_place(name: String)

const M := preload("res://game/meshes.gd")
const WATER_Y := 0.0
const PROJ_COLORS := [Color(0.72, 0.18, 0.14), Color(0.18, 0.36, 0.62), Color(0.86, 0.66, 0.2), Color(0.25, 0.5, 0.3), Color(0.5, 0.25, 0.55), Color(0.85, 0.85, 0.8)]
const PRIO_COLORS := {"alta": Color(1.0, 0.35, 0.15), "media": Color(1.0, 0.75, 0.3), "baja": Color(0.4, 0.8, 1.0)}

var store: Node
var hn = FastNoiseLite.new()
var mn = FastNoiseLite.new()
var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var cam: Camera3D
var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var foliage_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var fire_light: OmniLight3D
var leif_node: Node3D
var dyn: Node3D  # elementos del organizador
var objs = {}   # id -> Node3D
var pickables = []  # [Node3D, id]
var weather = {"kind": "claro", "temp": 10, "wind": 10, "cloud": 20}
var snow_amt = 0.0
var precip: GPUParticles3D
var precip_mat: ParticleProcessMaterial
var quality = "alta"

# cámara orbital
var target = Vector3(0, 1.5, 0)
var target_goal = Vector3(0, 1.5, 0)
var yaw = 0.6
var pitch = -0.42
var dist = 34.0
var dist_goal = 34.0
var yaw_goal = 0.6
var pitch_goal = -0.42
var dragging = false
var intro_t = -1.0

func setup(s: Node) -> void:
	store = s
	hn.seed = 11
	hn.frequency = 0.012
	hn.fractal_octaves = 5
	mn.seed = 5
	mn.noise_type = FastNoiseLite.TYPE_SIMPLEX
	mn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	mn.frequency = 0.008
	mn.fractal_octaves = 5
	_environment()
	_terrain()
	_water()
	_vegetation()
	_village()
	dyn = Node3D.new()
	add_child(dyn)
	_camera()
	_precip()
	rebuild()
	store.changed.connect(rebuild)

# ---------- relieve ----------
## Pueblo en una meseta en el centro, fiordo al norte (z negativo), montañas alrededor.
func height(x: float, z: float) -> float:
	var r = Vector2(x, z).length()
	var h = 1.6 + hn.get_noise_2d(x, z) * 1.2
	# fiordo: canal que baja hacia el norte
	var fx = x - 8.0 * sin(z * 0.02)
	var fj = smoothstep(-12.0, -30.0, z) * smoothstep(40.0, 14.0, absf(fx))
	h = lerpf(h, -7.0, fj)
	# laderas y montañas
	var mount = smoothstep(55.0, 140.0, r) * (mn.get_noise_2d(x, z) * 0.5 + 0.6) * 70.0
	mount *= 1.0 - fj * 0.85
	# paredes del fiordo
	var walls = smoothstep(-20.0, -60.0, z) * smoothstep(26.0, 60.0, absf(fx)) * (24.0 + 18.0 * mn.get_noise_2d(x * 2.0, z))
	h += mount + walls
	# plaza aplanada
	h = lerpf(h, 1.5, smoothstep(30.0, 18.0, r) * (1.0 - fj))
	return h

func _terrain() -> void:
	var size = 420.0
	var n = 260
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step = size / n
	var verts = PackedVector3Array()
	verts.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			# más densidad cerca del centro
			var u = (float(i) / n) * 2.0 - 1.0
			var v = (float(j) / n) * 2.0 - 1.0
			var x = signf(u) * pow(absf(u), 1.6) * size * 0.5
			var z = signf(v) * pow(absf(v), 1.6) * size * 0.5
			verts[j * (n + 1) + i] = Vector3(x, height(x, z), z)
	for j in n:
		for i in n:
			var a = j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_vertex(verts[k])
	st.generate_normals()
	var mesh = st.commit()
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://game/shaders/terrain.gdshader")
	terrain_mat.set_shader_parameter("detail", M.noise_tex(0.03, false, 21, 512))
	terrain_mat.set_shader_parameter("detail_n", M.noise_tex(0.05, true, 22, 512, 3.0))
	var t = MeshInstance3D.new()
	t.mesh = mesh
	t.material_override = terrain_mat
	add_child(t)

func _water() -> void:
	var pm = PlaneMesh.new()
	pm.size = Vector2(700, 700)
	pm.subdivide_width = 160
	pm.subdivide_depth = 160
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://game/shaders/water.gdshader")
	water_mat.set_shader_parameter("wave_a", M.noise_tex(0.02, true, 31, 512, 1.6))
	water_mat.set_shader_parameter("wave_b", M.noise_tex(0.04, true, 32, 512, 1.2))
	var w = MeshInstance3D.new()
	w.mesh = pm
	w.material_override = water_mat
	w.position = Vector3(0, WATER_Y, -120)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)

# ---------- vegetación ----------
func _vegetation() -> void:
	foliage_mat = ShaderMaterial.new()
	foliage_mat.shader = load("res://game/shaders/foliage.gdshader")
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for variant in 3:
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = M.pine_mesh(100 + variant)
		var xf = []
		var tries = 0
		while xf.size() < 420 and tries < 9000:
			tries += 1
			var x = rng.randf_range(-170, 170)
			var z = rng.randf_range(-170, 170)
			var r = Vector2(x, z).length()
			if r < 34.0:
				continue
			var h = height(x, z)
			if h < 0.8 or h > 38.0:
				continue
			var slope = (absf(height(x + 1, z) - h) + absf(height(x, z + 1) - h))
			if slope > 1.4:
				continue
			# claros cerca del pueblo
			if r < 40.0 and rng.randf() < 0.5:
				continue
			var s = rng.randf_range(5.0, 11.0) * (1.0 - smoothstep(20.0, 40.0, h) * 0.4)
			var b = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.8, 1.1), s, s * rng.randf_range(0.8, 1.1)))
			xf.append(Transform3D(b, Vector3(x, h - 0.2, z)))
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
		var mmi = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = foliage_mat
		add_child(mmi)
	# rocas
	for k in 4:
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = M.rock_mesh(40 + k)
		var xf = []
		for i in 60:
			var x = rng.randf_range(-120, 120)
			var z = rng.randf_range(-120, 120)
			if Vector2(x, z).length() < 20:
				continue
			var s = rng.randf_range(0.6, 3.5)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.2), s)), Vector3(x, height(x, z) - 0.2 * s, z)))
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
		var mmi = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = M.mat("stone")
		add_child(mmi)
	# hierba
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = load("res://game/shaders/grass.gdshader")
	var blade = _grass_tuft()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	var gx = []
	while gx.size() < 14000:
		var a = rng.randf() * TAU
		var r = sqrt(rng.randf()) * 60.0
		var x = cos(a) * r
		var z = sin(a) * r
		var h = height(x, z)
		if h < 1.0 or r < 6.5 or absf(r - 15.0) < 1.2:
			continue
		var s = rng.randf_range(0.5, 1.1)
		gx.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.4), s)), Vector3(x, h - 0.05, z)), Color(1, 1, 1).darkened(rng.randf() * 0.3)])
	mm.instance_count = gx.size()
	for i in gx.size():
		mm.set_instance_transform(i, gx[i][0])
		mm.set_instance_color(i, gx[i][1])
	var gmi = MultiMeshInstance3D.new()
	gmi.multimesh = mm
	gmi.material_override = grass_mat
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gmi)

func _grass_tuft() -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng = RandomNumberGenerator.new()
	rng.seed = 3
	for b in 7:
		var a = rng.randf() * TAU
		var dir = Vector3(cos(a), 0, sin(a))
		var side = dir.cross(Vector3.UP) * 0.035
		var lean = dir * rng.randf_range(0.05, 0.2)
		var h = rng.randf_range(0.35, 0.6)
		var o = dir * rng.randf_range(0.0, 0.12)
		var p0 = o - side
		var p1 = o + side
		var p2 = o + lean + Vector3(0, h, 0)
		st.set_uv(Vector2(0, 1)); st.add_vertex(p0)
		st.set_uv(Vector2(1, 1)); st.add_vertex(p1)
		st.set_uv(Vector2(0.5, 0)); st.add_vertex(p2)
	st.generate_normals()
	return st.commit()

# ---------- pueblo fijo ----------
func _village() -> void:
	# empalizada
	var logs = MultiMesh.new()
	logs.transform_format = MultiMesh.TRANSFORM_3D
	logs.mesh = M.cyl(0.18, 0.2, 3.2, 7)
	var lx = []
	var R := 29.0
	var n = 150
	for i in n:
		var a = TAU * i / n
		if absf(wrapf(a - PI * 1.5, -PI, PI)) < 0.12 or absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.1:
			continue  # puertas norte (muelle) y sur
		var x = cos(a) * R
		var z = sin(a) * R
		var hh = randf_range(2.6, 3.4)
		lx.append(Transform3D(Basis().scaled(Vector3(1, hh / 3.2, 1)), Vector3(x, height(x, z) + hh * 0.5 - 0.3, z)))
	logs.instance_count = lx.size()
	for i in lx.size():
		logs.set_instance_transform(i, lx[i])
	var lmi = MultiMeshInstance3D.new()
	lmi.multimesh = logs
	lmi.material_override = M.mat("bark")
	add_child(lmi)
	# hoguera central
	var pit = Node3D.new()
	add_child(pit)
	pit.position = Vector3(0, height(0, 0), 0)
	for i in 12:
		var a = TAU * i / 12.0
		var st = M.mi(M.rock_mesh(60 + i), M.mat("stone"))
		st.scale = Vector3.ONE * 0.45
		st.position = Vector3(cos(a) * 1.3, 0.1, sin(a) * 1.3)
		pit.add_child(st)
	for i in 5:
		var lg = M.mi(M.cyl(0.12, 0.12, 1.6, 7), M.mat("bark"))
		lg.rotation = Vector3(PI / 2 - 0.5, TAU * i / 5.0, 0)
		lg.position = Vector3(0, 0.45, 0)
		pit.add_child(lg)
	pit.add_child(_fire(1.0))
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.6, 0.28)
	fire_light.light_energy = 4.0
	fire_light.omni_range = 16.0
	fire_light.shadow_enabled = true
	fire_light.position = Vector3(0, 1.6, 0)
	pit.add_child(fire_light)
	# Leif junto a la hoguera
	leif_node = M.leif()
	leif_node.position = Vector3(-2.6, height(-2.6, 1.4), 1.4)
	leif_node.rotation.y = -0.9
	add_child(leif_node)
	pickables.append([leif_node, "@leif"])
	var lab = Label3D.new()
	lab.text = "Leif"
	lab.font = load("res://fonts/AlegreyaSans-Bold.ttf")
	lab.font_size = 64
	lab.pixel_size = 0.006
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.position.y = 2.55
	lab.outline_size = 12
	lab.modulate = Color(1, 0.9, 0.7)
	leif_node.add_child(lab)
	# antorchas en el anillo
	for i in 8:
		var a = TAU * (i + 0.5) / 8.0
		var p = Vector3(cos(a) * 17.0, 0, sin(a) * 17.0)
		p.y = height(p.x, p.z)
		var t = _torch()
		t.position = p
		add_child(t)
	# muelle y drakkar grande
	var dock = Node3D.new()
	add_child(dock)
	dock.position = Vector3(2, 0, -30)
	for i in 14:
		var plank = M.mi(M.box(3.2, 0.12, 0.55), M.mat("wood"))
		plank.position = Vector3(0, 0.9, -i * 0.6)
		dock.add_child(plank)
	for i in 5:
		for s in [-1.4, 1.4]:
			var post = M.mi(M.cyl(0.12, 0.14, 3.5, 7), M.mat("bark"))
			post.position = Vector3(s, -0.6, -i * 2.0)
			dock.add_child(post)
	var ship = M.drakkar(12.0, Color(0.72, 0.16, 0.12), Color(0.93, 0.87, 0.74))
	ship.position = Vector3(7.5, 0.05, -36)
	ship.rotation.y = PI / 2 + 0.05
	ship.name = "Drakkar"
	add_child(ship)
	pickables.append([ship, "@viajar"])

func _torch() -> Node3D:
	var t = Node3D.new()
	var pole = M.mi(M.cyl(0.05, 0.07, 2.2, 6), M.mat("darkwood"))
	pole.position.y = 1.1
	t.add_child(pole)
	var f = _fire(0.25)
	f.position.y = 2.25
	t.add_child(f)
	var l = OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = 1.6
	l.omni_range = 7.0
	l.position.y = 2.4
	l.name = "L"
	t.add_child(l)
	return t

func _fire(scale_: float) -> Node3D:
	var root = Node3D.new()
	var p = GPUParticles3D.new()
	p.amount = int(90 * maxf(scale_, 0.3))
	p.lifetime = 0.9
	var pm = ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 1.2 * scale_
	pm.initial_velocity_max = 2.4 * scale_
	pm.gravity = Vector3(0, 1.5 * scale_, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.45 * scale_
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var curve = Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.0))
	var ct = CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad = Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.4, 1))
	grad.set_color(1, Color(0.9, 0.15, 0.02, 0))
	grad.add_point(0.4, Color(1.0, 0.45, 0.1, 0.9))
	var gt = GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q = QuadMesh.new()
	q.size = Vector2(0.5, 0.7) * maxf(scale_, 0.35)
	var fm = ShaderMaterial.new()
	fm.shader = load("res://game/shaders/particle_add.gdshader")
	fm.set_shader_parameter("intensity", 2.4)
	q.material = fm
	p.draw_pass_1 = q
	root.add_child(p)
	# chispas
	var e = GPUParticles3D.new()
	e.amount = int(24 * maxf(scale_, 0.3))
	e.lifetime = 2.4
	var em = ParticleProcessMaterial.new()
	em.direction = Vector3(0, 1, 0)
	em.spread = 25.0
	em.initial_velocity_min = 1.5 * scale_
	em.initial_velocity_max = 3.5 * scale_
	em.gravity = Vector3(0.3, 0.4, 0)
	em.turbulence_enabled = true
	em.turbulence_noise_strength = 2.0
	em.scale_min = 0.03
	em.scale_max = 0.06
	e.process_material = em
	var sq = QuadMesh.new()
	sq.size = Vector2(1, 1)
	var sm = ShaderMaterial.new()
	sm.shader = load("res://game/shaders/particle_add.gdshader")
	sm.set_shader_parameter("intensity", 4.0)
	sm.set_shader_parameter("softness", 0.6)
	var eg = Gradient.new()
	eg.set_color(0, Color(1.0, 0.6, 0.2, 1))
	eg.set_color(1, Color(1.0, 0.3, 0.05, 0))
	var egt = GradientTexture1D.new()
	egt.gradient = eg
	em.color_ramp = egt
	sq.material = sm
	e.draw_pass_1 = sq
	root.add_child(e)
	# humo
	if scale_ >= 0.8:
		var sp = GPUParticles3D.new()
		sp.amount = 40
		sp.lifetime = 6.0
		var smm = ParticleProcessMaterial.new()
		smm.direction = Vector3(0, 1, 0)
		smm.spread = 10.0
		smm.initial_velocity_min = 0.8
		smm.initial_velocity_max = 1.4
		smm.gravity = Vector3(0.25, 0.1, 0)
		smm.scale_min = 1.5
		smm.scale_max = 3.0
		var g2 = Gradient.new()
		g2.set_color(0, Color(0.3, 0.3, 0.3, 0.0))
		g2.add_point(0.15, Color(0.22, 0.22, 0.24, 0.16))
		g2.set_color(g2.get_point_count() - 1, Color(0.5, 0.5, 0.5, 0.0))
		var g2t = GradientTexture1D.new()
		g2t.gradient = g2
		smm.color_ramp = g2t
		sp.process_material = smm
		sp.position.y = 1.6
		var sq2 = QuadMesh.new()
		var smat = ShaderMaterial.new()
		smat.shader = load("res://game/shaders/particle_mix.gdshader")
		smat.set_shader_parameter("intensity", 1.0)
		sq2.material = smat
		sp.draw_pass_1 = sq2
		root.add_child(sp)
	return root

var _dot: ImageTexture
func _soft_dot() -> ImageTexture:
	if _dot:
		return _dot
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d = Vector2(x - 31.5, y - 31.5).length() / 32.0
			var a = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_dot = ImageTexture.create_from_image(img)
	return _dot

# ---------- entorno, cielo y luz ----------
func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://game/shaders/sky.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.2
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssil_enabled = true
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 60.0
	env.fog_depth_end = 380.0
	env.fog_aerial_perspective = 0.6
	env.fog_sky_affect = 0.25
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_length = 120.0
	env.volumetric_fog_anisotropy = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.05
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	sun.light_angular_distance = 0.6
	sun.shadow_blur = 1.2
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 0.95)
	moon.shadow_enabled = true
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(moon)

## Posición del sol en Madrid para la hora actual (ecuación solar aproximada).
static func madrid_sun(unix: float) -> Vector2:
	var lat = deg_to_rad(40.4168)
	var lon = -3.7038
	var d = unix / 86400.0 + 2440587.5 - 2451545.0
	var g = deg_to_rad(fmod(357.529 + 0.98560028 * d, 360.0))
	var q = fmod(280.459 + 0.98564736 * d, 360.0)
	var L := deg_to_rad(q + 1.915 * sin(g) + 0.020 * sin(2 * g))
	var e = deg_to_rad(23.439 - 0.00000036 * d)
	var ra = atan2(cos(e) * sin(L), cos(L))
	var dec = asin(sin(e) * sin(L))
	var gmst = fmod(18.697374558 + 24.06570982441908 * d, 24.0)
	var ha = deg_to_rad(gmst * 15.0 + lon) - ra
	var alt = asin(sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(ha))
	var az = atan2(-sin(ha), tan(dec) * cos(lat) - sin(lat) * cos(ha))
	return Vector2(alt, az)

var light_override = ""
func update_sky(unix: float) -> void:
	var s = madrid_sun(unix)
	var alt = s.x
	match light_override:
		"dia": alt = deg_to_rad(40)
		"tarde": alt = deg_to_rad(4)
		"noche": alt = deg_to_rad(-25)
	var az = s.y
	var dir = Vector3(sin(az) * cos(alt), sin(alt), cos(az) * cos(alt))
	sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
	var day = smoothstep(-0.12, 0.25, sin(alt))
	var dusk = smoothstep(0.35, 0.05, absf(sin(alt) - 0.02)) * smoothstep(-0.2, 0.0, sin(alt))
	var cl = clampf(weather["cloud"] / 100.0, 0.0, 1.0)
	sun.light_energy = clampf(sin(alt) * 3.0, 0.0, 1.6) * (1.0 - cl * 0.55)
	sun.light_color = Color(1.0, 0.95, 0.88).lerp(Color(1.0, 0.55, 0.28), dusk)
	sun.visible = sun.light_energy > 0.01
	moon.light_energy = (1.0 - day) * 0.35 * (1.0 - cl * 0.6)
	moon.visible = moon.light_energy > 0.01
	moon.look_at_from_position(Vector3.ZERO, Vector3(-dir.x, -absf(dir.y) * 0.6 - 0.4, -dir.z), Vector3.UP)
	sky_mat.set_shader_parameter("day", day)
	sky_mat.set_shader_parameter("dusk", dusk)
	sky_mat.set_shader_parameter("clouds", lerpf(0.15, 0.95, cl))
	sky_mat.set_shader_parameter("aurora", 1.0 if (day < 0.2 and cl < 0.6) else 0.0)
	env.ambient_light_energy = lerpf(0.45, 1.0, day)
	env.fog_light_color = Color(0.55, 0.62, 0.72).lerp(Color(0.06, 0.07, 0.11), 1.0 - day).lerp(Color(0.9, 0.55, 0.35), dusk * 0.5)
	env.volumetric_fog_albedo = env.fog_light_color
	var night = 1.0 - day
	fire_light.light_energy = 3.0 + night * 5.0
	for t in get_children():
		if t.has_node("L"):
			(t.get_node("L") as OmniLight3D).light_energy = 0.6 + night * 2.4

func set_weather(w: Dictionary) -> void:
	weather = w
	var k = str(w.get("kind", "claro"))
	var fogd = {"claro": 0.004, "nubes": 0.008, "niebla": 0.05, "lluvia": 0.02, "nieve": 0.025, "tormenta": 0.03, "ventisca": 0.05}.get(k, 0.008) as float
	env.volumetric_fog_density = fogd
	env.fog_depth_end = 380.0 if fogd < 0.02 else 160.0
	var target_snow = 1.0 if k in ["nieve", "ventisca"] else (0.35 if float(w.get("temp", 10)) < 1.0 else 0.0)
	snow_amt = target_snow
	terrain_mat.set_shader_parameter("snow", snow_amt)
	foliage_mat.set_shader_parameter("snow", snow_amt)
	grass_mat.set_shader_parameter("snow", snow_amt)
	var wind = clampf(float(w.get("wind", 10)) / 25.0, 0.3, 2.5)
	foliage_mat.set_shader_parameter("wind", wind)
	grass_mat.set_shader_parameter("wind", wind)
	water_mat.set_shader_parameter("wave_h", 0.08 + 0.12 * wind)
	water_mat.set_shader_parameter("ice", 0.0)
	precip.emitting = k in ["lluvia", "nieve", "tormenta", "ventisca"]
	var is_snow = k in ["nieve", "ventisca"]
	precip.amount = 6000 if k in ["ventisca", "tormenta"] else 3000
	precip_mat.gravity = Vector3(wind * 2.0, -2.0 if is_snow else -22.0, 0)
	precip_mat.initial_velocity_min = 0.0
	precip_mat.scale_min = 1.0
	(precip.draw_pass_1 as QuadMesh).size = Vector2(0.06, 0.06) if is_snow else Vector2(0.015, 0.5)

func _precip() -> void:
	precip = GPUParticles3D.new()
	precip.amount = 3000
	precip.lifetime = 4.0
	precip.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	precip_mat = ParticleProcessMaterial.new()
	precip_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	precip_mat.emission_box_extents = Vector3(30, 1, 30)
	precip_mat.gravity = Vector3(0, -2, 0)
	precip_mat.turbulence_enabled = true
	precip_mat.turbulence_noise_strength = 0.6
	precip.process_material = precip_mat
	var q = QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m = ShaderMaterial.new()
	m.shader = load("res://game/shaders/particle_mix.gdshader")
	m.set_shader_parameter("intensity", 1.0)
	m.set_shader_parameter("softness", 0.8)
	q.material = m
	precip.draw_pass_1 = q
	precip.emitting = false
	add_child(precip)

# ---------- elementos del organizador ----------
func rebuild() -> void:
	for c in dyn.get_children():
		c.queue_free()
	objs.clear()
	pickables = pickables.filter(func(p): return str(p[1]).begins_with("@"))
	var projects: Array = store.of_type("project")
	var slots = _house_slots(projects.size())
	var by_proj = {}
	for i in projects.size():
		var p: Dictionary = projects[i]
		var prog: Vector2i = store.project_progress(p)
		var L := 9.0 + clampf(prog.y * 0.4, 0.0, 5.0)
		var h = M.longhouse(L, 5.0, PROJ_COLORS[int(p.get("color", 0)) % PROJ_COLORS.size()], "thatch" if i % 2 == 0 else "shingle")
		var pos: Vector3 = slots[i]
		pos.y = height(pos.x, pos.z) - 0.1
		h.position = pos
		h.rotation.y = atan2(pos.x, pos.z) + PI / 2
		dyn.add_child(h)
		objs[p["id"]] = h
		pickables.append([h, p["id"]])
		var lab = _label(p.get("title", ""), "%d de %d runas hechas" % [prog.x, prog.y])
		lab.position = Vector3(0, 6.2, 0)
		h.add_child(lab)
		by_proj[p["id"]] = h
	# piedras rúnicas: tareas pendientes
	var loose = 0
	var per = {}
	var t: String = store.today()
	for it in store.of_type("task"):
		var stone = M.runestone(PRIO_COLORS.get(it.get("priority", "media"), Color.ORANGE), absi(hash(it["id"])) % 1000)
		var pid = str(it.get("projectId", ""))
		var pos = Vector3.ZERO
		if by_proj.has(pid):
			var house: Node3D = by_proj[pid]
			var k: int = per.get(pid, 0)
			per[pid] = k + 1
			var out = house.position.normalized()
			var side = out.cross(Vector3.UP)
			pos = house.position - out * (4.2 + (k / 5) * 1.3) + side * ((k % 5) - 2) * 1.25
		else:
			var a = 0.35 + loose * 0.42
			pos = Vector3(cos(a) * (9.0 + (loose / 14) * 1.6), 0, sin(a) * (9.0 + (loose / 14) * 1.6))
			loose += 1
		pos.y = height(pos.x, pos.z) - 0.15
		stone.position = pos
		stone.rotation.y = atan2(pos.x, pos.z)
		var overdue = str(it.get("due", "")) != "" and str(it["due"]) < t
		var smat: ShaderMaterial = (stone.get_node("Stone") as MeshInstance3D).material_override
		smat.set_shader_parameter("pulse", 1.0 if overdue else 0.0)
		smat.set_shader_parameter("glow", 1.6 if overdue else 1.0)
		dyn.add_child(stone)
		objs[it["id"]] = stone
		pickables.append([stone, it["id"]])
	# ideas: barcos en el fiordo
	var ideas: Array = store.of_type("idea")
	for i in ideas.size():
		var sail_cols = [[Color(0.2, 0.35, 0.6), Color(0.9, 0.88, 0.8)], [Color(0.85, 0.65, 0.2), Color(0.35, 0.2, 0.12)], [Color(0.3, 0.5, 0.3), Color(0.9, 0.9, 0.85)]]
		var sc: Array = sail_cols[i % sail_cols.size()]
		var b = M.drakkar(5.0, sc[0], sc[1], false)
		b.position = Vector3(-14 + (i % 6) * 5.5, 0.0, -44 - (i / 6) * 7.0)
		b.rotation.y = 0.3 * sin(i * 1.7)
		dyn.add_child(b)
		objs[ideas[i]["id"]] = b
		pickables.append([b, ideas[i]["id"]])
		var lab = _label(ideas[i].get("title", ""), "idea")
		lab.position = Vector3(0, 4.2, 0)
		b.add_child(lab)
	# hábitos: braseros en la plaza
	var habits: Array = store.of_type("habit")
	for i in habits.size():
		var br = M.brazier()
		var a = PI * 0.62 + i * 0.42
		var pos = Vector3(cos(a) * 6.5, 0, sin(a) * 6.5)
		pos.y = height(pos.x, pos.z)
		br.position = pos
		var streak: int = store.habit_streak(habits[i])
		var lit: bool = habits[i].get("log", {}).has(t)
		if lit or streak > 0:
			var f = _fire(0.35 + minf(streak, 14) * 0.04)
			f.position.y = 1.2
			br.add_child(f)
		var lab = _label(habits[i].get("title", ""), "racha: %d días" % streak)
		lab.position.y = 2.4
		br.add_child(lab)
		dyn.add_child(br)
		objs[habits[i]["id"]] = br
		pickables.append([br, habits[i]["id"]])

func _house_slots(n: int) -> Array:
	var out = []
	var angles = [0.05, PI - 0.05, -PI * 0.27, -PI * 0.73, PI * 0.27, PI * 0.73, -PI * 0.12, -PI * 0.88, PI * 0.12, PI * 0.88, PI * 0.4, PI * 0.6]
	for i in n:
		var ring = 21.5 if i < angles.size() else 25.0
		var a: float = angles[i % angles.size()] + (0.1 if i >= angles.size() else 0.0)
		out.append(Vector3(cos(a) * ring, 0, sin(a) * ring))
	return out

func _label(title: String, sub: String) -> Label3D:
	var l = Label3D.new()
	l.text = title.left(40) + ("\n" + sub if sub != "" else "")
	l.font = load("res://fonts/AlegreyaSans-Bold.ttf")
	l.font_size = 56
	l.pixel_size = 0.0055
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 14
	l.outline_modulate = Color(0, 0, 0, 0.75)
	l.modulate = Color(1, 0.93, 0.8)
	l.fixed_size = false
	l.no_depth_test = false
	return l

# ---------- cámara ----------
func _camera() -> void:
	cam = Camera3D.new()
	cam.fov = 55
	cam.far = 900
	var attr = CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = 160.0
	attr.dof_blur_far_transition = 120.0
	attr.dof_blur_amount = 0.05
	cam.attributes = attr
	add_child(cam)
	cam.current = true

func start_intro() -> void:
	intro_t = 0.0
	yaw = 2.6
	pitch = -0.15
	dist = 110.0
	target = Vector3(0, 6, -40)

func focus(id: String) -> void:
	if objs.has(id):
		var n: Node3D = objs[id]
		target_goal = n.global_position + Vector3(0, 1.5, 0)
		dist_goal = 13.0
	elif id == "@leif":
		target_goal = leif_node.global_position + Vector3(0, 1.5, 0)
		dist_goal = 9.0
	elif id == "@home":
		target_goal = Vector3(0, 1.5, 0)
		dist_goal = 34.0
	elif id == "@fiordo":
		target_goal = Vector3(0, 2, -44)
		dist_goal = 32.0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb = e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist_goal = maxf(6.0, dist_goal * 0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist_goal = minf(120.0, dist_goal * 1.1)
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if mb.pressed:
				dragging = true
				_press_pos = mb.position
			else:
				dragging = false
				if mb.button_index == MOUSE_BUTTON_LEFT and mb.position.distance_to(_press_pos) < 6.0:
					_pick(mb.position)
	elif e is InputEventMouseMotion and dragging:
		var mm = e as InputEventMouseMotion
		yaw_goal -= mm.relative.x * 0.005
		pitch_goal = clampf(pitch_goal - mm.relative.y * 0.004, -1.35, -0.08)
	elif e is InputEventMagnifyGesture:
		dist_goal = clampf(dist_goal / (e as InputEventMagnifyGesture).factor, 6.0, 120.0)
	elif e is InputEventPanGesture:
		var pg = e as InputEventPanGesture
		yaw_goal -= pg.delta.x * 0.03
		pitch_goal = clampf(pitch_goal - pg.delta.y * 0.02, -1.35, -0.08)

var _press_pos = Vector2.ZERO

func _pick(pos: Vector2) -> void:
	var from = cam.project_ray_origin(pos)
	var dir = cam.project_ray_normal(pos)
	var best = ""
	var best_d = 1e9
	for p in pickables:
		var n: Node3D = p[0]
		if not is_instance_valid(n):
			continue
		var c = n.global_position + Vector3(0, 1.2, 0)
		var t = (c - from).dot(dir)
		if t < 0:
			continue
		var d = (from + dir * t).distance_to(c)
		var rad = 4.5 if objs.has(p[1]) and (objs[p[1]] as Node3D).get_child_count() > 30 else 1.6
		if d < rad and t < best_d:
			best_d = t
			best = p[1]
	if best == "":
		return
	if best.begins_with("@"):
		picked_place.emit(best)
		focus(best)
	else:
		picked.emit(best)
		focus(best)

func _process(dt: float) -> void:
	var move = Vector3.ZERO
	if not get_viewport().gui_get_focus_owner():
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.z -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.z += 1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1
	if move != Vector3.ZERO:
		target_goal += Basis(Vector3.UP, yaw_goal) * move.normalized() * dt * dist * 0.8
		target_goal.y = height(target_goal.x, target_goal.z) + 1.5
	if intro_t >= 0.0:
		intro_t += dt
		var k = smoothstep(0.0, 1.0, minf(intro_t / 7.0, 1.0))
		yaw = lerpf(2.6, yaw_goal, k)
		pitch = lerpf(-0.15, pitch_goal, k)
		dist = lerpf(110.0, dist_goal, k)
		target = Vector3(0, 6, -40).lerp(target_goal, k)
		if intro_t > 7.0:
			intro_t = -1.0
	else:
		var a = 1.0 - exp(-dt * 6.0)
		yaw = lerp_angle(yaw, yaw_goal, a)
		pitch = lerpf(pitch, pitch_goal, a)
		dist = lerpf(dist, dist_goal, a)
		target = target.lerp(target_goal, a)
	var off = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, dist)
	var cp = target + off
	cp.y = maxf(cp.y, height(cp.x, cp.z) + 1.2)
	cam.global_position = cp
	cam.look_at(target)
	if precip:
		precip.global_position = cam.global_position + Vector3(0, 12, 0)
	grass_mat.set_shader_parameter("cam_pos", cam.global_position)
	# fuego y Leif
	var t = Time.get_ticks_msec() / 1000.0
	fire_light.light_energy *= 0.92 + 0.16 * absf(sin(t * 13.0) * sin(t * 7.3))
	if leif_node:
		var body = leif_node.get_node("Body") as Node3D
		body.position.y = sin(t * 1.6) * 0.02
		body.rotation.z = sin(t * 0.8) * 0.02
	for id in objs:
		var n: Node3D = objs[id]
		if store.items.get(id, {}).get("type") == "idea":
			n.position.y = sin(t * 1.1 + n.position.x) * 0.12
			n.rotation.z = sin(t * 0.9 + n.position.x) * 0.04

func speaking(on: bool) -> void:
	if leif_node:
		var head = leif_node.get_node("Body/Head") as Node3D
		var tw = create_tween()
		tw.tween_property(head, "rotation:x", -0.12 if on else 0.0, 0.3)
