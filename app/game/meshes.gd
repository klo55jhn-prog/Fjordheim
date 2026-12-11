extends RefCounted
## Geometría procedural del pueblo: casas largas, drakkars, pinos, rocas, piedras rúnicas, braseros y Leif.

static var _mats := {}

static func noise_tex(freq: float, normal := false, seed_ := 1, size := 512, bump := 2.0) -> NoiseTexture2D:
	var n = FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.fractal_octaves = 5
	var t = NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = n
	if normal:
		t.as_normal_map = true
		t.bump_strength = bump
	return t

static func mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m = StandardMaterial3D.new()
	match key:
		"wood":
			m.albedo_color = Color(0.36, 0.24, 0.15)
			m.albedo_texture = _stripes(Color(0.42, 0.29, 0.18), Color(0.27, 0.17, 0.10), 18, 3)
			m.normal_enabled = true
			m.normal_texture = noise_tex(0.02, true, 3, 512, 6.0)
			m.roughness = 0.85
			m.uv1_scale = Vector3(1, 1, 1)
		"darkwood":
			m.albedo_color = Color(0.22, 0.14, 0.09)
			m.normal_enabled = true
			m.normal_texture = noise_tex(0.03, true, 4)
			m.roughness = 0.9
		"thatch":
			m.albedo_texture = _stripes(Color(0.60, 0.48, 0.28), Color(0.47, 0.36, 0.20), 90, 6, true)
			m.normal_enabled = true
			m.normal_texture = noise_tex(0.12, true, 5, 512, 2.0)
			m.uv1_scale = Vector3(3, 1, 1)
			m.roughness = 1.0
		"shingle":
			m.albedo_texture = _shingles()
			m.normal_enabled = true
			m.normal_texture = noise_tex(0.08, true, 6, 512, 1.5)
			m.uv1_scale = Vector3(2, 2, 1)
			m.roughness = 0.9
		"stone":
			m.albedo_color = Color(0.48, 0.48, 0.47)
			m.albedo_texture = noise_tex(0.02, false, 7, 256)
			m.normal_enabled = true
			m.normal_texture = noise_tex(0.04, true, 8, 512, 5.0)
			m.roughness = 0.95
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.6, 0.6, 0.6)
		"iron":
			m.albedo_color = Color(0.18, 0.17, 0.16)
			m.metallic = 0.8
			m.roughness = 0.45
		"gold":
			m.albedo_color = Color(0.85, 0.62, 0.22)
			m.metallic = 1.0
			m.roughness = 0.3
		"cloth":
			m.albedo_color = Color(0.85, 0.8, 0.7)
			m.roughness = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"skin":
			m.albedo_color = Color(0.86, 0.66, 0.54)
			m.roughness = 0.7
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 0.3
		"fur":
			m.albedo_color = Color(0.42, 0.33, 0.24)
			m.normal_enabled = true
			m.normal_texture = noise_tex(0.2, true, 9, 256, 10.0)
			m.roughness = 1.0
		"beard":
			m.albedo_color = Color(0.72, 0.36, 0.16)
			m.roughness = 0.9
		"cloak":
			m.albedo_color = Color(0.20, 0.27, 0.36)
			m.roughness = 0.95
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"ember":
			m.albedo_color = Color(1, 0.5, 0.2)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.45, 0.12)
			m.emission_energy_multiplier = 4.0
		"bark":
			m.albedo_color = Color(0.30, 0.22, 0.16)
			m.normal_enabled = true
			m.normal_texture = noise_tex(0.08, true, 10, 256, 6.0)
			m.roughness = 1.0
	_mats[key] = m
	return m

static func _stripes(a: Color, b: Color, n: int, noise_amt: int, vertical := false) -> ImageTexture:
	var img = Image.create(256, 256, true, Image.FORMAT_RGB8)
	var rng = RandomNumberGenerator.new()
	rng.seed = n * 31 + noise_amt
	var offs = []
	for i in n:
		offs.append(rng.randf_range(-0.08, 0.08))
	for y in 256:
		for x in 256:
			var u = (x if vertical else y) / 256.0
			var band = int(u * n)
			var f = fmod(u * n, 1.0)
			var edge = smoothstep(0.0, 0.08, f) * smoothstep(1.0, 0.92, f)
			var c = a.lerp(b, 0.5 + offs[band] * 4.0).darkened(0.35 * (1.0 - edge))
			var g = rng.randf_range(-0.04, 0.04) * noise_amt / 3.0
			img.set_pixel(x, y, Color(c.r + g, c.g + g, c.b + g))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _shingles() -> ImageTexture:
	var img = Image.create(256, 256, true, Image.FORMAT_RGB8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 77
	for row in 16:
		var shift = 8 if row % 2 == 1 else 0
		for col in 17:
			var tone = rng.randf_range(0.75, 1.15)
			var base = Color(0.33, 0.22, 0.15) * tone
			for y in 16:
				for x in 16:
					var px = col * 16 + x - shift
					if px < 0 or px >= 256:
						continue
					var shade = 1.0 - 0.45 * (y / 16.0) - (0.35 if x == 0 else 0.0)
					img.set_pixel(px, row * 16 + y, Color(base.r * shade, base.g * shade, base.b * shade))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# ---------- utilidades ----------
static func mi(mesh: Mesh, m: Material = null) -> MeshInstance3D:
	var x = MeshInstance3D.new()
	x.mesh = mesh
	if m:
		x.material_override = m
	return x

static func cyl(top: float, bottom: float, h: float, seg := 12) -> CylinderMesh:
	var c = CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

static func box(sx: float, sy: float, sz: float) -> BoxMesh:
	var b = BoxMesh.new()
	b.size = Vector3(sx, sy, sz)
	return b

## Superficie paramétrica: f(u, v) -> Vector3 con u, v en [0,1].
static func surface(f: Callable, nu: int, nv: int, uv_scale := Vector2.ONE, double := false) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts = []
	for j in nv + 1:
		for i in nu + 1:
			pts.append(f.call(float(i) / nu, float(j) / nv))
	for j in nv:
		for i in nu:
			var a = j * (nu + 1) + i
			var quad = [a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1]
			for k in quad:
				var ii = k % (nu + 1)
				var jj = k / (nu + 1)
				st.set_uv(Vector2(float(ii) / nu * uv_scale.x, float(jj) / nv * uv_scale.y))
				st.add_vertex(pts[k])
			if double:
				for k in [a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2]:
					st.set_uv(Vector2(float(k % (nu + 1)) / nu * uv_scale.x, float(k / (nu + 1)) / nv * uv_scale.y))
					st.add_vertex(pts[k])
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

## Tubo a lo largo de una curva con radio variable.
static func tube(pts: Array, r0: float, r1: float, seg: int) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings = []
	for i in pts.size():
		var t = float(i) / (pts.size() - 1)
		var fwd = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side = fwd.cross(Vector3.BACK).normalized()
		if side.length() < 0.1:
			side = Vector3.RIGHT
		var up = side.cross(fwd).normalized()
		var r = lerpf(r0, r1, t)
		var ring = []
		for k in seg:
			var a = TAU * k / seg
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	for i in rings.size() - 1:
		for k in seg:
			var k2 = (k + 1) % seg
			for p in [rings[i][k], rings[i + 1][k], rings[i][k2], rings[i][k2], rings[i + 1][k], rings[i + 1][k2]]:
				st.add_vertex(p)
	st.generate_normals()
	return st.commit()

# ---------- casa larga ----------
## Casa larga con muros curvos de tablas, tejado arqueado, mascarones en los hastiales y escudos.
static func longhouse(length: float, width: float, color: Color, roof_kind := "thatch") -> Node3D:
	var root = Node3D.new()
	var L := length
	var W := width
	var wall_h = 2.2
	var hw = func(s: float) -> float: return W * 0.5 * (1.0 - 0.22 * s * s)  # s en [-1,1]
	# muros (dos lados) como superficies curvas
	for side in [-1.0, 1.0]:
		var wall = surface(func(u, v):
			var s = u * 2.0 - 1.0
			return Vector3(s * L * 0.5, v * wall_h, side * hw.call(s) * (1.0 - 0.05 * v)), 24, 4, Vector2(L / 3.0, 1.0), true)
		root.add_child(mi(wall, mat("wood")))
	# frontales
	for end in [-1.0, 1.0]:
		var e = surface(func(u, v):
			var z = (u * 2.0 - 1.0) * hw.call(end)
			var top = wall_h + (W * 0.55) * (1.0 - absf(u * 2.0 - 1.0))
			return Vector3(end * L * 0.5, v * top, z), 8, 6, Vector2(2, 2), true)
		root.add_child(mi(e, mat("wood")))
		# puerta
		var door = mi(box(0.12, 1.7, 1.0), mat("darkwood"))
		door.position = Vector3(end * (L * 0.5 + 0.04), 0.85, 0)
		root.add_child(door)
		var frame = mi(box(0.16, 0.18, 1.3), mat("darkwood"))
		frame.position = Vector3(end * (L * 0.5 + 0.06), 1.78, 0)
		root.add_child(frame)
		# mascarones cruzados
		for k in [-1.0, 1.0]:
			var beam = mi(box(0.14, 2.4, 0.16), mat("darkwood"))
			beam.position = Vector3(end * (L * 0.5 + 0.35), wall_h + W * 0.55 + 0.4, 0)
			beam.rotation = Vector3(k * 0.62, 0, 0)
			beam.position.z += k * 0.35
			root.add_child(beam)
			var head = mi(SphereMesh.new(), mat("darkwood"))
			head.scale = Vector3(0.22, 0.18, 0.32)
			head.position = beam.position + Vector3(0, 1.0, k * 0.72)
			root.add_child(head)
	# tejado arqueado: cumbrera curva (más alta en el centro)
	var ov = 0.55
	var roof = surface(func(u, v):
		var s = u * 2.0 - 1.0
		var a = (v * 2.0 - 1.0)  # -1 izquierda, 1 derecha
		var half = hw.call(s) + ov
		var ridge = wall_h + W * 0.55 + 0.35 * (1.0 - s * s)
		var y = lerpf(ridge, wall_h - 0.25, pow(absf(a), 1.25))
		return Vector3(s * (L * 0.5 + ov), y, a * half), 28, 16, Vector2(1.0, 1.0), true)
	var rmat = ShaderMaterial.new()
	rmat.shader = load("res://game/shaders/roof.gdshader")
	rmat.set_shader_parameter("kind", 0 if roof_kind == "thatch" else 1)
	var rm = mi(roof, rmat)
	rm.name = "Roof"
	root.add_child(rm)
	# escudos en los muros
	var sm = StandardMaterial3D.new()
	sm.albedo_color = color
	sm.roughness = 0.7
	var boss = mat("iron")
	var n = int(L / 1.4)
	for side in [-1.0, 1.0]:
		for i in n:
			var s = lerpf(-0.75, 0.75, (i + 0.5) / n)
			var sh = mi(cyl(0.38, 0.38, 0.06, 18), sm)
			sh.rotation = Vector3(PI / 2, 0, 0)
			sh.position = Vector3(s * L * 0.5, 1.25, side * (hw.call(s) + 0.06))
			root.add_child(sh)
			var b = mi(SphereMesh.new(), boss)
			b.scale = Vector3.ONE * 0.12
			b.position = sh.position + Vector3(0, 0, side * 0.05)
			root.add_child(b)
	# zócalo de piedra
	var base = mi(box(L + 0.4, 0.35, W + 0.4), mat("stone"))
	base.position.y = 0.05
	root.add_child(base)
	return root

# ---------- drakkar ----------
static func drakkar(len_: float, sail_a: Color, sail_b: Color, shields := true) -> Node3D:
	var root = Node3D.new()
	var L := len_
	var B := L * 0.18
	var hull = surface(func(u, v):
		var s = u * 2.0 - 1.0
		var a = v * 2.0 - 1.0
		var half = B * (1.0 - pow(absf(s), 1.8))
		var depth = 0.9 * L / 10.0 * (1.0 - pow(absf(s), 3.0))
		var sheer = 0.25 * L / 10.0 * pow(absf(s), 2.5) * 3.0
		var y = sheer - depth * (1.0 - a * a)
		return Vector3(s * L * 0.5, y + 0.6 * L / 10.0, a * half), 30, 12, Vector2(L / 2.0, 4.0), true)
	root.add_child(mi(hull, mat("wood")))
	# proa y popa: cuello curvo que se enrosca, con cabeza de dragón en la proa
	for end in [-1.0, 1.0]:
		var pts = []
		for k in 14:
			var t = k / 13.0
			var ang = t * PI * (1.15 if end > 0 else 1.45)
			var rad = L * 0.07 * (1.0 - 0.35 * t)
			pts.append(Vector3(end * (L * 0.47 + rad * sin(ang) * 1.4 + t * L * 0.03), L * 0.085 + L * 0.06 * t * 2.2 + rad * (1.0 - cos(ang)) * 0.9, 0))
		root.add_child(mi(tube(pts, L * 0.022, L * 0.012, 8), mat("darkwood")))
		if end > 0:
			var hd = mi(SphereMesh.new(), mat("darkwood"))
			hd.scale = Vector3(L * 0.05, L * 0.026, L * 0.024)
			hd.position = pts[-1] + Vector3(L * 0.02, 0.0, 0)
			root.add_child(hd)
			for side in [-1.0, 1.0]:
				var eye = mi(SphereMesh.new(), mat("ember"))
				eye.scale = Vector3.ONE * L * 0.006
				eye.position = hd.position + Vector3(L * 0.012, L * 0.008, side * L * 0.012)
				root.add_child(eye)
	# mástil y vela a rayas
	var mast = mi(cyl(0.06, 0.09, L * 0.55, 8), mat("darkwood"))
	mast.position = Vector3(0, L * 0.3, 0)
	root.add_child(mast)
	var sw = L * 0.42
	var shh = L * 0.3
	var sail = surface(func(u, v):
		return Vector3(0.05 + 0.18 * sin(u * PI) * L / 10.0, L * 0.25 + v * shh, (u - 0.5) * sw), 10, 6, Vector2.ONE, true)
	var smat = ShaderMaterial.new()
	smat.shader = load("res://game/shaders/sail.gdshader")
	smat.set_shader_parameter("color_a", sail_a)
	smat.set_shader_parameter("color_b", sail_b)
	var s = mi(sail, smat)
	s.name = "Sail"
	root.add_child(s)
	var yard = mi(cyl(0.05, 0.05, sw * 1.05, 6), mat("darkwood"))
	yard.rotation = Vector3(PI / 2, 0, 0)
	yard.position = Vector3(0.05, L * 0.25 + shh, 0)
	root.add_child(yard)
	if shields:
		var cols = [Color(0.75, 0.2, 0.15), Color(0.9, 0.8, 0.5), Color(0.2, 0.35, 0.55), Color(0.85, 0.65, 0.2)]
		var n = int(L * 0.7)
		for side in [-1.0, 1.0]:
			for i in n:
				var sx = lerpf(-0.55, 0.55, (i + 0.5) / n)
				var m = StandardMaterial3D.new()
				m.albedo_color = cols[(i + (1 if side > 0 else 0)) % cols.size()]
				var sh = mi(cyl(L * 0.027, L * 0.027, 0.04, 16), m)
				sh.rotation = Vector3(PI / 2, 0, 0)
				var half = B * (1.0 - pow(absf(sx), 1.8))
				sh.position = Vector3(sx * L * 0.5, 0.6 * L / 10.0 + 0.25 * L / 10.0 * pow(absf(sx), 2.5) * 3.0 - 0.05, side * (half + 0.03))
				root.add_child(sh)
	return root

# ---------- pino ----------
static func pine_mesh(seed_: int) -> ArrayMesh:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers = 10 + rng.randi() % 4
	# tronco
	_cone(st, Vector3.ZERO, 0.05, 0.02, 0.75, 6, Color(0.22, 0.15, 0.10), rng, 0.0)
	for i in tiers:
		var t = float(i) / tiers
		var y = 0.1 + t * 0.82
		var r = lerpf(0.36, 0.05, pow(t, 0.9)) * rng.randf_range(0.85, 1.12)
		var col = Color(0.06, 0.15, 0.09).lerp(Color(0.13, 0.24, 0.13), t * 0.8 + rng.randf_range(-0.15, 0.15))
		_skirt(st, Vector3(0, y, 0), r, 0.13 * (1.0 - t * 0.5), 14, col, rng)
	st.generate_normals()
	return st.commit()

## Falda de ramas: anillo dentado que cae hacia fuera.
static func _skirt(st: SurfaceTool, top: Vector3, r: float, h: float, seg: int, col: Color, rng: RandomNumberGenerator) -> void:
	var apex = top + Vector3(0, h, 0)
	var ring = []
	for i in seg * 2:
		var a = TAU * i / (seg * 2) + rng.randf_range(-0.05, 0.05)
		var rr = r * (1.0 if i % 2 == 0 else 0.72) * rng.randf_range(0.85, 1.1)
		var droop = -h * (0.9 if i % 2 == 0 else 0.4) * rng.randf_range(0.8, 1.2)
		ring.append(top + Vector3(cos(a) * rr, droop, sin(a) * rr))
	var n = ring.size()
	for i in n:
		var j = (i + 1) % n
		st.set_color(col.lightened(0.08)); st.add_vertex(apex)
		st.set_color(col.darkened(0.2 if i % 2 == 0 else 0.05)); st.add_vertex(ring[j])
		st.set_color(col.darkened(0.2 if j % 2 == 0 else 0.05)); st.add_vertex(ring[i])
	# cara inferior oscura
	var under = top + Vector3(0, -h * 0.2, 0)
	for i in n:
		var j = (i + 1) % n
		st.set_color(col.darkened(0.55)); st.add_vertex(under)
		st.set_color(col.darkened(0.45)); st.add_vertex(ring[i])
		st.set_color(col.darkened(0.45)); st.add_vertex(ring[j])

static func _cone(st: SurfaceTool, base: Vector3, r0: float, r1: float, h: float, seg: int, col: Color, rng: RandomNumberGenerator, jag: float) -> void:
	var ring0 = []
	var ring1 = []
	for i in seg:
		var a = TAU * i / seg
		var rr = r0 * (1.0 + rng.randf_range(-jag, jag))
		ring0.append(base + Vector3(cos(a) * rr, 0, sin(a) * rr))
		ring1.append(base + Vector3(cos(a) * r1, h, sin(a) * r1))
	for i in seg:
		var j = (i + 1) % seg
		for p in [ring0[i], ring1[i], ring0[j], ring0[j], ring1[i], ring1[j]]:
			st.set_color(col)
			st.add_vertex(p)

# ---------- roca ----------
static func rock_mesh(seed_: int) -> ArrayMesh:
	var sp = SphereMesh.new()
	sp.radial_segments = 14
	sp.rings = 8
	var arr = sp.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n = FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 1.6
	for i in v.size():
		var p = v[i]
		var d = 1.0 + 0.35 * n.get_noise_3dv(p * 1.0)
		p *= d
		p.y = p.y * 0.6 if p.y > 0 else p.y * 0.3
		v[i] = p
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx:
		st.add_vertex(v[i])
	st.generate_normals()
	return st.commit()

# ---------- piedra rúnica ----------
static func runestone(color: Color, seed_: int) -> Node3D:
	var root = Node3D.new()
	var b = BoxMesh.new()
	b.size = Vector3(0.75, 1.9, 0.32)
	b.subdivide_height = 10
	b.subdivide_width = 4
	var arr = b.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n = FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 1.2
	for i in v.size():
		var p = v[i]
		var t = (p.y + 0.95) / 1.9
		p.x *= 1.0 - 0.35 * t * t
		if t > 0.85:
			p.x *= 0.85
		p += Vector3(n.get_noise_3dv(p * 3.0), 0, n.get_noise_3dv(p * 3.0 + Vector3(9, 9, 9))) * 0.06
		v[i] = p
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in arr[Mesh.ARRAY_INDEX]:
		st.set_uv(uvs[i])
		st.add_vertex(v[i])
	st.generate_normals()
	st.generate_tangents()
	var sm = ShaderMaterial.new()
	sm.shader = load("res://game/shaders/runestone.gdshader")
	sm.set_shader_parameter("rune_color", color)
	sm.set_shader_parameter("seed", float(seed_ % 97))
	var stone = mi(st.commit(), sm)
	stone.name = "Stone"
	stone.position.y = 0.9
	root.add_child(stone)
	return root

# ---------- brasero ----------
static func brazier() -> Node3D:
	var root = Node3D.new()
	for i in 3:
		var a = TAU * i / 3.0
		var leg = mi(cyl(0.03, 0.03, 1.1, 6), mat("iron"))
		leg.position = Vector3(cos(a) * 0.22, 0.5, sin(a) * 0.22)
		leg.rotation = Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25)
		root.add_child(leg)
	var bowl = mi(cyl(0.38, 0.18, 0.28, 16), mat("iron"))
	bowl.position.y = 1.05
	root.add_child(bowl)
	var coal = mi(cyl(0.33, 0.33, 0.04, 16), mat("ember"))
	coal.position.y = 1.17
	root.add_child(coal)
	return root

# ---------- Leif ----------
static func leif() -> Node3D:
	var root = Node3D.new()
	var body = Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var torso = mi(cyl(0.26, 0.38, 1.0, 14), mat("fur"))
	torso.position.y = 1.0
	body.add_child(torso)
	var cloak = mi(cyl(0.34, 0.56, 1.35, 16), mat("cloak"))
	cloak.position = Vector3(0, 0.9, 0.05)
	body.add_child(cloak)
	var belt = mi(cyl(0.3, 0.3, 0.08, 14), mat("darkwood"))
	belt.position.y = 0.8
	body.add_child(belt)
	var head = mi(SphereMesh.new(), mat("skin"))
	head.scale = Vector3.ONE * 0.34
	head.position.y = 1.72
	head.name = "Head"
	body.add_child(head)
	var beard = mi(cyl(0.16, 0.05, 0.42, 10), mat("beard"))
	beard.position = Vector3(0, 1.52, -0.12)
	beard.rotation = Vector3(0.25, 0, 0)
	body.add_child(beard)
	var helm = mi(SphereMesh.new(), mat("iron"))
	helm.scale = Vector3(0.37, 0.25, 0.37)
	helm.position.y = 1.82
	body.add_child(helm)
	var nose = mi(box(0.04, 0.16, 0.04), mat("iron"))
	nose.position = Vector3(0, 1.74, -0.18)
	body.add_child(nose)
	for side in [-1.0, 1.0]:
		var arm = mi(cyl(0.07, 0.09, 0.75, 8), mat("fur"))
		arm.position = Vector3(side * 0.36, 1.15, 0)
		arm.rotation = Vector3(0, 0, side * 0.18)
		body.add_child(arm)
	var staff = mi(cyl(0.03, 0.04, 2.2, 6), mat("darkwood"))
	staff.position = Vector3(0.5, 1.05, -0.1)
	body.add_child(staff)
	var gem = mi(SphereMesh.new(), mat("ember"))
	gem.scale = Vector3.ONE * 0.09
	gem.position = Vector3(0.5, 2.18, -0.1)
	body.add_child(gem)
	return root
