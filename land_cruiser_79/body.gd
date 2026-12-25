extends RefCounted
## Dimensions in metres. The truck faces +Z, with the tyre contact plane at Y=0.
## Keep the moving tailgate and wheels separate from the body.

const SIZE := 1.12
const HINGE := Vector3(0, 0.81, -2.50)
const FRONT_AXLE := 1.885
const REAR_AXLE := -1.295
const LAMP_AT := Vector3(0.57, 1.015, 2.50)
## Mouth of the exhaust stack.
const STACK := Vector3(-0.56, 2.16, -0.42)
## Collision boxes: floor, nose, cab and the two bed walls.
const HULL: Array[AABB] = [
	AABB(Vector3(-0.88, 0.46, -2.60), Vector3(1.76, 0.36, 5.20)),
	AABB(Vector3(-0.80, 0.82, 1.13), Vector3(1.60, 0.40, 1.32)),
	AABB(Vector3(-0.80, 0.82, -0.24), Vector3(1.60, 1.10, 1.37)),
	AABB(Vector3(-0.88, 0.82, -2.52), Vector3(0.09, 0.40, 2.28)),
	AABB(Vector3(0.79, 0.82, -2.52), Vector3(0.09, 0.40, 2.28)),
]
## Free space in the bed, behind the spare wheel.
const BED := AABB(Vector3(-0.77, 0.87, -2.46), Vector3(1.54, 0.75, 1.98))

const PAINT := Color("c2af8c")
const SHADE := Color("a89673")
const SEAM := Color("7d6f55")
const BLACK := Color("15181c")
const TRIM := Color("2f3235")
const MESH := Color("4b4f53")
const GLASS := Color("23323e")
const STEEL := Color("b4b8ba")
const LAMP := Color("f4fbff")
const AMBER := Color("ee8a1d")
const RED := Color("c4201f")
const STRIPE := Color("7c2320")
const RUBBER := Color("1b1c1d")
const PALETTE := [PAINT, SHADE, SEAM, BLACK, TRIM, MESH, GLASS, STEEL, LAMP, AMBER,
	RED, STRIPE, RUBBER]

const TYRE := 0.39
## Wheel arch, as (distance from the axle, height): the opening and the flare round it.
const ARCH := [Vector2(-0.50, 0.50), Vector2(-0.42, 0.78), Vector2(-0.28, 0.92),
	Vector2(0.28, 0.92), Vector2(0.42, 0.78), Vector2(0.50, 0.50)]
const FLARE := [Vector2(-0.60, 0.50), Vector2(-0.51, 0.83), Vector2(-0.32, 1.02),
	Vector2(0.32, 1.02), Vector2(0.51, 0.83), Vector2(0.60, 0.50)]
## Five rows of three bits per letter.
const FONT := {"T": [7, 2, 2, 2, 2], "O": [7, 5, 5, 5, 7], "Y": [5, 5, 2, 2, 2],
	"A": [7, 5, 7, 5, 5], "L": [4, 4, 4, 4, 7], "N": [7, 5, 5, 5, 5], "D": [6, 5, 5, 5, 6],
	"C": [7, 4, 4, 4, 7], "R": [7, 5, 6, 5, 5], "U": [5, 5, 5, 5, 7], "I": [2, 2, 2, 2, 2],
	"S": [7, 4, 7, 1, 7], "E": [7, 4, 7, 4, 7], " ": [0, 0, 0, 0, 0]}

var surface := SurfaceTool.new()
var _paint := StandardMaterial3D.new()


func build() -> Node3D:
	var root := Node3D.new()
	root.name = "LandCruiserBody"
	# The dent shader samples albedo but ignores vertex colors.
	var strip := Image.create(PALETTE.size(), 1, false, Image.FORMAT_RGB8)
	for i in PALETTE.size():
		strip.set_pixel(i, 0, PALETTE[i])
	_paint.albedo_texture = ImageTexture.create_from_image(strip)
	_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.roughness = 0.62

	_begin()
	_chassis()
	_nose()
	_bumper()
	_cab()
	_bed()
	_headboard()
	_stack()
	_rear()
	_snorkel()
	for s: int in [-1, 1]:
		_side(s)
	_finish(root, "Panels", Vector3.ZERO)

	_begin()
	_tailgate()
	_finish(root, "Tailgate", HINGE)

	for s: int in [-1, 1]:
		for front: bool in [true, false]:
			_begin()
			_wheel(s)
			_finish(root, "Wheel_" + ("F" if front else "R") + ("L" if s > 0 else "R"),
				Vector3(s * 0.77, TYRE, FRONT_AXLE if front else REAR_AXLE))
	return root


func _begin() -> void:
	surface.clear()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_paint)


func _finish(root: Node3D, label: String, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.position = at * SIZE
	part.mesh = surface.commit()
	root.add_child(part)


# --- Shapes ---------------------------------------------------------------

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	surface.set_uv(Vector2((PALETTE.find(tint) + 0.5) / PALETTE.size(), 0.5))
	surface.set_normal((c - a).cross(b - a).normalized())
	for v in [a, b, c, a, c, d]:
		surface.add_vertex(v * SIZE)


## A box spanning x0..x1, y0..y1, z0..z1.
func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, tint: Color) -> void:
	_prism([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)], y0, y1, tint)


## The same box on both sides of the truck.
func _pair(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, tint: Color) -> void:
	_box(x0, x1, y0, y1, z0, z1, tint)
	_box(-x1, -x0, y0, y1, z0, z1, tint)


## A four-cornered plan (x, z) extruded from y0 to y1.
func _prism(plan: Array, y0: float, y1: float, tint: Color) -> void:
	var lo := plan.map(func(p: Vector2) -> Vector3: return Vector3(p.x, y0, p.y))
	var hi := plan.map(func(p: Vector2) -> Vector3: return Vector3(p.x, y1, p.y))
	_quad(lo[0], lo[1], lo[2], lo[3], tint)
	_quad(hi[3], hi[2], hi[1], hi[0], tint)
	for i in 4:
		var j := (i + 1) % 4
		_quad(lo[i], hi[i], hi[j], lo[j], tint)


## A square bar from a to b, [param half] thick each way.
func _bar(a: Vector3, b: Vector3, half: float, tint: Color) -> void:
	var along := (b - a).normalized()
	var u := along.cross(Vector3.BACK if absf(along.z) < 0.9 else Vector3.UP).normalized() * half
	var v := along.cross(u).normalized() * half
	var ring := [u + v, u - v, -u - v, -u + v]
	for i in 4:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 4]
		_quad(a + p, b + p, b + q, a + q, tint)
	_quad(a + ring[0], a + ring[1], a + ring[2], a + ring[3], tint)
	_quad(b + ring[3], b + ring[2], b + ring[1], b + ring[0], tint)


## A flat ring facing [param out], from radius r0 to r1.
func _ring(at: Vector3, out: Vector3, r0: float, r1: float, tint: Color, steps := 16) -> void:
	var u := out.cross(Vector3.UP).normalized()
	for i in steps:
		var a := u * cos(i * TAU / steps) + Vector3.UP * sin(i * TAU / steps)
		var b := u * cos((i + 1) * TAU / steps) + Vector3.UP * sin((i + 1) * TAU / steps)
		_quad(at + a * r0, at + a * r1, at + b * r1, at + b * r0, tint)


## Block letters centred on [param at], reading along [param right].
func _text(line: String, at: Vector3, right: Vector3, unit: float, tint: Color) -> void:
	for i in line.length():
		for row in 5:
			for col in 3:
				if int(FONT[line[i]][row]) & (4 >> col):
					var p := at + right * ((i * 4 + col - line.length() * 2 + 1.0) * unit) \
						+ Vector3.UP * ((2 - row) * unit)
					var u := right * unit * 0.5
					var v := Vector3.UP * unit * 0.5
					_quad(p - u - v, p - u + v, p + u + v, p + u - v, tint)


## A body side at x, from z0 to z1, with the wheel arch cut out and a flare
## round it and a dark lining in to [param well]. The top edge runs from top0
## (at z0) to top1 (at z1).
func _arched(s: int, x: float, z0: float, z1: float, bottom: float, top0: float, top1: float,
		axle: float, well: float) -> void:
	var top := func(z: float) -> float: return remap(z, z0, z1, top0, top1)
	var panel := func(za: float, ya: float, zb: float, yb: float) -> void:
		if za >= z1:
			return
		# The front flare reaches past the fender, round the corner.
		if zb > z1:
			yb = remap(z1, za, zb, ya, yb)
			zb = z1
		_quad(Vector3(s * x, ya, za), Vector3(s * x, top.call(za), za),
			Vector3(s * x, top.call(zb), zb), Vector3(s * x, yb, zb), PAINT)
	panel.call(z0, bottom, axle + FLARE[0].x, bottom)
	panel.call(axle + FLARE[-1].x, bottom, z1, bottom)
	var lip := s * 0.91
	well *= s
	for i in FLARE.size() - 1:
		var p: Vector2 = FLARE[i] + Vector2(axle, 0)
		var q: Vector2 = FLARE[i + 1] + Vector2(axle, 0)
		var a: Vector2 = ARCH[i] + Vector2(axle, 0)
		var b: Vector2 = ARCH[i + 1] + Vector2(axle, 0)
		panel.call(p.x, maxf(p.y, bottom), q.x, maxf(q.y, bottom))
		_quad(Vector3(lip, a.y, a.x), Vector3(lip, p.y, p.x),
			Vector3(lip, q.y, q.x), Vector3(lip, b.y, b.x), TRIM)
		_quad(Vector3(lip, p.y, p.x), Vector3(s * x, p.y, p.x),
			Vector3(s * x, q.y, q.x), Vector3(lip, q.y, q.x), TRIM)
		_quad(Vector3(lip, a.y, a.x), Vector3(well, a.y, a.x),
			Vector3(well, b.y, b.x), Vector3(lip, b.y, b.x), BLACK)


# --- Truck ----------------------------------------------------------------

func _chassis() -> void:
	_pair(0.36, 0.48, 0.48, 0.62, -2.45, 2.30, BLACK)
	_box(-0.50, 0.50, 0.55, 1.05, 1.13, 2.38, BLACK)
	_box(-0.50, 0.50, 0.62, 0.81, -2.42, -0.17, BLACK)
	for z: float in [FRONT_AXLE, REAR_AXLE]:
		_bar(Vector3(-0.66, TYRE, z), Vector3(0.66, TYRE, z), 0.05, BLACK)
		_bar(Vector3(0.12, TYRE, z - 0.12), Vector3(0.12, TYRE, z + 0.12), 0.11, BLACK)
	_pair(0.62, 0.86, 0.20, 0.52, REAR_AXLE - 0.56, REAR_AXLE - 0.54, RUBBER)


## Bonnet, front corners and the black face with its round lamps.
func _nose() -> void:
	for s: int in [-1, 1]:
		var m := Vector3(s, 1, 1)
		# Shoulder, then the bonnet's flat top, then the drop to the grille.
		var cowl := [Vector3(0.80, 1.22, 1.135), Vector3(0.70, 1.30, 1.135), Vector3(0, 1.31, 1.135)]
		var edge := [Vector3(0.80, 1.15, 2.24), Vector3(0.67, 1.225, 2.26), Vector3(0, 1.24, 2.26)]
		var nose := [Vector3(0.70, 1.11, 2.42), Vector3(0.64, 1.13, 2.42), Vector3(0, 1.135, 2.42)]
		for i in 2:
			_quad(cowl[i] * m, edge[i] * m, edge[i + 1] * m, cowl[i + 1] * m, PAINT)
			_quad(edge[i] * m, nose[i] * m, nose[i + 1] * m, edge[i + 1] * m, PAINT)
		# Bonnet shut line and the angled corner that carries the indicator.
		_bar(Vector3(0.695, 1.302, 1.15) * m, Vector3(0.665, 1.228, 2.25) * m, 0.006, SEAM)
		_quad(Vector3(0.80, 0.74, 2.24) * m, edge[0] * m, nose[0] * m, Vector3(0.70, 0.74, 2.42) * m, PAINT)
		_prism([Vector2(s * 0.718, 2.41), Vector2(s * 0.812, 2.24), Vector2(s * 0.78, 2.23),
			Vector2(s * 0.69, 2.40)], 0.93, 1.10, BLACK)
		_prism([Vector2(s * 0.733, 2.405), Vector2(s * 0.819, 2.25), Vector2(s * 0.78, 2.24),
			Vector2(s * 0.70, 2.395)], 0.95, 1.08, AMBER)
		# Round LED lamp: white halo, dark bowl, bright centre.
		var at := Vector3(s * 0.57, 1.015, 2.462)
		_ring(at, Vector3.BACK, 0.068, 0.092, LAMP)
		_ring(at - Vector3(0, 0, 0.004), Vector3.BACK, 0.0, 0.07, TRIM)
		_ring(at, Vector3.BACK, 0.0, 0.032, STEEL, 8)
	_box(-0.70, 0.70, 0.74, 1.115, 2.30, 2.42, PAINT)
	_box(-0.69, 0.69, 0.91, 1.115, 2.40, 2.445, BLACK)
	_box(-0.46, 0.46, 0.895, 0.925, 2.42, 2.462, TRIM)
	_box(-0.40, 0.40, 1.105, 1.135, 2.40, 2.462, TRIM)
	_pair(0.445, 0.47, 0.92, 1.115, 2.42, 2.462, TRIM)
	# Diamond mesh.
	for i in range(-6, 6):
		var x := i * 0.073
		_quad(Vector3(x, 0.93, 2.449), Vector3(x + 0.012, 0.93, 2.449),
			Vector3(x + 0.085, 1.105, 2.449), Vector3(x + 0.073, 1.105, 2.449), MESH)
		_quad(Vector3(x + 0.073, 0.93, 2.45), Vector3(x + 0.085, 0.93, 2.45),
			Vector3(x + 0.012, 1.105, 2.45), Vector3(x, 1.105, 2.45), MESH)
	_text("TOYOTA", Vector3(0, 1.02, 2.466), Vector3.RIGHT, 0.0145, LAMP)
	for x: float in [-0.30, 0.0, 0.30]:
		_box(x - 0.13, x + 0.13, 0.835, 0.865, 2.41, 2.424, BLACK)


func _bumper() -> void:
	_box(-0.60, 0.60, 0.50, 0.79, 2.30, 2.60, TRIM)
	_box(-0.44, 0.44, 0.655, 0.725, 2.59, 2.605, BLACK)
	_box(-0.17, 0.17, 0.55, 0.69, 2.59, 2.615, BLACK)
	_box(-0.12, 0.12, 0.585, 0.655, 2.61, 2.628, STEEL)
	_box(-0.45, 0.45, 0.42, 0.50, 2.20, 2.50, BLACK)
	for s: int in [-1, 1]:
		_prism([Vector2(s * 0.60, 2.60), Vector2(s * 0.88, 2.49), Vector2(s * 0.88, 2.27),
			Vector2(s * 0.60, 2.27)], 0.52, 0.79, TRIM)
		var out := Vector3(s * 0.11, 0, 0.28).normalized()
		var along := Vector3(0.28 * s, 0, -0.11).normalized()
		var at := Vector3(s * 0.74, 0.67, 2.545) + out * 0.004
		var u := along * 0.075
		var v := Vector3.UP * 0.06
		_quad(at - u - v, at - u + v, at + u + v, at + u - v, BLACK)
		_ring(at + out * 0.006, out, 0.0, 0.034, LAMP, 10)


func _cab() -> void:
	_box(-0.80, 0.80, 0.54, 1.28, -0.17, 1.135, PAINT)
	# Greenhouse corners: windscreen base and top, rear top and base.
	var a := Vector3(0.79, 1.28, 1.135)
	var b := Vector3(0.67, 1.86, 0.745)
	var c := Vector3(0.67, 1.86, -0.13)
	var d := Vector3(0.79, 1.28, -0.17)
	var m := Vector3(-1, 1, 1)
	_quad(a, b, b * m, a * m, PAINT)
	_quad(d * m, c * m, c, d, PAINT)
	# Roof: a shallow crown over the drip rails.
	var crown := [Vector3(0.58, 1.94, 0.62), Vector3(0.58, 1.94, -0.08)]
	_quad(crown[0], crown[1], crown[1] * m, crown[0] * m, PAINT)
	_quad(b, crown[0], crown[0] * m, b * m, PAINT)
	_quad(c * m, crown[1] * m, crown[1], c, PAINT)
	# Windscreen and rear window, just proud of the paint.
	var lift := Vector3(0, 0.006, 0.009)
	var ga := a.lerp(b, 0.07) + lift
	var gb := a.lerp(b, 0.93) + lift
	ga.x -= 0.055
	gb.x -= 0.055
	_quad(ga, gb, gb * m, ga * m, GLASS)
	_quad(Vector3(-0.56, 1.37, -0.172), Vector3(-0.52, 1.74, -0.148),
		Vector3(0.52, 1.74, -0.148), Vector3(0.56, 1.37, -0.172), GLASS)
	_bar(Vector3(-0.42, 1.312, 1.12), Vector3(-0.02, 1.345, 1.098), 0.007, BLACK)
	_bar(Vector3(0.06, 1.312, 1.12), Vector3(0.46, 1.345, 1.098), 0.007, BLACK)
	for s: int in [-1, 1]:
		var side := Vector3(s, 1, 1)
		_quad(a * side, b * side, c * side, d * side, PAINT)
		_quad(b * side, crown[0] * side, crown[1] * side, c * side, PAINT)
		_bar(b * side, c * side, 0.014, SHADE)
		_bar(a * side, b * side, 0.012, SHADE)
		# Door glass follows the lean of the cab side.
		var at := func(y: float, z: float) -> Vector3:
			return Vector3(s * (remap(y, 1.28, 1.86, 0.79, 0.67) + 0.006), y, z)
		_quad(at.call(1.30, 1.02), at.call(1.79, 0.70), at.call(1.79, 0.18), at.call(1.30, 0.17), GLASS)
		_bar(at.call(1.30, 0.86), at.call(1.67, 0.77), 0.008, BLACK)
		_bar(at.call(1.29, 0.105), at.call(1.83, 0.12), 0.005, SEAM)


func _side(s: int) -> void:
	_arched(s, 0.80, 1.135, 2.24, 0.60, 1.22, 1.15, FRONT_AXLE, 0.50)
	_arched(s, 0.86, -2.49, -0.20, 0.72, 1.20, 1.20, REAR_AXLE, 0.80)
	var strip := func(x: float, y0: float, y1: float, z0: float, z1: float, tint: Color) -> void:
		_box(minf(s * x, s * (x - 0.01)), maxf(s * x, s * (x - 0.01)), y0, y1, z0, z1, tint)
	# Shut lines, handle, vent and the side step.
	strip.call(0.804, 0.56, 1.28, 1.145, 1.155, SEAM)
	strip.call(0.804, 0.56, 1.28, 0.10, 0.11, SEAM)
	strip.call(0.804, 0.56, 0.57, 0.10, 1.155, SEAM)
	strip.call(0.815, 1.13, 1.165, 0.15, 0.29, STEEL)
	strip.call(0.812, 1.10, 1.205, -0.14, 0.07, BLACK)
	for z: float in [0.02, 0.66, 1.02]:
		_box(minf(s * 0.70, s * 0.80), maxf(s * 0.70, s * 0.80), 0.46, 0.54, z, z + 0.04, BLACK)
	_box(minf(s * 0.76, s * 0.90), maxf(s * 0.76, s * 0.90), 0.45, 0.49, -0.02, 1.14, STEEL)
	# Coach stripe, level with the top of the flares.
	for z in [[-2.44, -0.26, 0.864], [-0.14, 0.095, 0.804], [0.115, 1.14, 0.804], [1.16, 2.20, 0.804]]:
		strip.call(z[2], 1.048, 1.075, z[0], z[1], STRIPE)
	_text("LAND CRUISER", Vector3(s * 0.806, 1.12, 1.82), Vector3(0, 0, -s), 0.0085, BLACK)
	if s < 0:
		_ring(Vector3(-0.806, 0.90, -0.03), Vector3.LEFT, 0.0, 0.055, SHADE, 12)
	# Mirror.
	_bar(Vector3(s * 0.79, 1.33, 0.93), Vector3(s * 0.90, 1.36, 0.95), 0.018, BLACK)
	_box(minf(s * 0.88, s * 1.03), maxf(s * 0.88, s * 1.03), 1.33, 1.57, 0.93, 1.0, BLACK)
	_box(minf(s * 0.895, s * 1.015), maxf(s * 0.895, s * 1.015), 1.35, 1.55, 0.924, 0.931, STEEL)


func _snorkel() -> void:
	var base := Vector3(-0.84, 1.20, 1.30)
	var bend := Vector3(-0.83, 1.33, 1.17)
	var top := Vector3(-0.735, 1.90, 0.79)
	_box(-0.86, -0.80, 1.10, 1.24, 1.22, 1.46, TRIM)
	_bar(base, bend, 0.04, TRIM)
	_bar(bend, top, 0.036, TRIM)
	_bar(top, top + Vector3(0, 0.07, 0), 0.036, TRIM)
	_box(-0.80, -0.67, 1.97, 2.04, 0.725, 0.855, BLACK)
	_box(-0.775, -0.695, 2.04, 2.07, 0.75, 0.83, BLACK)


func _bed() -> void:
	_box(-0.80, 0.80, 0.80, 0.85, -2.49, -0.20, SHADE)
	_box(-0.80, 0.80, 0.785, 0.80, -2.44, -0.23, BLACK)
	for i in range(-6, 7):
		_box(i * 0.12 - 0.03, i * 0.12 + 0.03, 0.85, 0.862, -2.47, -0.24, PAINT)
	_box(-0.86, 0.86, 0.72, 1.24, -0.23, -0.19, PAINT)
	_pair(0.79, 0.80, 0.85, 1.20, -2.49, -0.23, SHADE)
	_pair(0.80, 0.81, 0.80, 0.94, REAR_AXLE - 0.45, REAR_AXLE + 0.45, BLACK)
	_pair(0.785, 0.885, 1.195, 1.225, -2.49, -0.20, PAINT)
	_pair(0.79, 0.86, 0.72, 1.20, -2.49, -2.47, PAINT)
	for i in 6:
		_pair(0.862, 0.882, 1.14, 1.195, -2.30 + i * 0.38, -2.275 + i * 0.38, SHADE)
	# Tool step under the bed, behind the cab.
	_pair(0.60, 0.855, 0.54, 0.72, -0.56, -0.22, PAINT)
	_pair(0.85, 0.859, 0.60, 0.69, -0.51, -0.27, BLACK)


## Tube hoop behind the cab, with the covered spare standing against it.
func _headboard() -> void:
	var z := -0.25
	for s: int in [-1, 1]:
		_bar(Vector3(s * 0.77, 1.22, z), Vector3(s * 0.72, 1.82, z), 0.025, PAINT)
		_bar(Vector3(s * 0.72, 1.82, z), Vector3(s * 0.62, 1.93, z), 0.025, PAINT)
		_quad(Vector3(s * 0.785, 1.22, z), Vector3(s * 0.76, 1.44, z),
			Vector3(s * 0.785, 1.22, z - 0.22), Vector3(s * 0.785, 1.22, z), PAINT)
	_bar(Vector3(-0.63, 1.93, z), Vector3(0.63, 1.93, z), 0.025, PAINT)
	_bar(Vector3(-0.75, 1.38, z), Vector3(0.75, 1.38, z), 0.02, PAINT)
	for x: float in [-0.27, 0.0, 0.27]:
		_bar(Vector3(x, 1.22, z), Vector3(x, 1.92, z), 0.016, PAINT)
	var hub := Vector3(0.22, 1.25, -0.46)
	var steps := 20
	for i in steps:
		var a := Vector3(cos(i * TAU / steps), sin(i * TAU / steps), 0) * TYRE
		var b := Vector3(cos((i + 1) * TAU / steps), sin((i + 1) * TAU / steps), 0) * TYRE
		var deep := Vector3(0, 0, 0.17)
		var face := Vector3(0, 0, -0.02)
		_quad(hub + a, hub + a + deep, hub + b + deep, hub + b, SHADE)
		_quad(hub + a, hub + a * 0.88 + face, hub + b * 0.88 + face, hub + b, PAINT)
		_quad(hub + a * 0.88 + face, hub + face, hub + face, hub + b * 0.88 + face, PAINT)
	_text("LAND CRUISER", hub + Vector3(0, 0.04, -0.024), Vector3.LEFT, 0.0125, BLACK)


## Chrome exhaust stack in the corner of the bed, cut back at the top.
func _stack() -> void:
	var foot := Vector3(-0.56, 0.85, -0.36)
	_bar(foot, foot + Vector3(0, 0.12, 0), 0.075, BLACK)
	_tube(foot + Vector3(0, 0.12, 0), Vector3(-0.56, 2.02, -0.36), 0.055, STEEL)
	_tube(Vector3(-0.56, 1.25, -0.36), Vector3(-0.56, 1.70, -0.36), 0.068, TRIM)
	_tube(Vector3(-0.56, 2.02, -0.36), STACK, 0.055, STEEL)
	_bar(Vector3(-0.56, 1.38, -0.36), Vector3(-0.56, 1.38, -0.25), 0.02, BLACK)


## An open pipe from a to b, eight sided, dark at the far mouth.
func _tube(a: Vector3, b: Vector3, radius: float, tint: Color) -> void:
	for i in 8:
		var p := Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * radius
		var q := Vector3(cos((i + 1) * TAU / 8), 0, sin((i + 1) * TAU / 8)) * radius
		_quad(a + p, b + p, b + q, a + q, tint)
		_quad(b + p * 0.99, b, b, b + q * 0.99, BLACK)


func _rear() -> void:
	_box(-0.86, 0.86, 0.60, 0.80, -2.50, -2.44, PAINT)
	_box(-0.20, 0.20, 0.58, 0.72, -2.505, -2.43, BLACK)
	for s: int in [-1, 1]:
		for lamp in [[0.72, 0.81, AMBER], [0.55, 0.72, RED], [0.47, 0.55, LAMP]]:
			_box(minf(s * lamp[0], s * lamp[1]), maxf(s * lamp[0], s * lamp[1]),
				0.655, 0.765, -2.525, -2.49, lamp[2])
		_bar(Vector3(s * 0.24, 0.545, -2.56), Vector3(s * 0.86, 0.545, -2.56), 0.045, STEEL)
	_box(0.28, 0.40, 0.665, 0.74, -2.52, -2.49, RED)
	_box(-0.05, 0.05, 0.50, 0.60, -2.60, -2.40, BLACK)
	_box(-0.62, -0.28, 0.38, 0.49, -2.585, -2.57, LAMP)


func _tailgate() -> void:
	_box(-0.785, 0.785, 0.0, 0.40, -0.022, 0.022, PAINT)
	_box(-0.80, 0.80, 0.385, 0.415, -0.045, 0.03, PAINT)
	_box(-0.74, 0.74, 0.045, 0.06, -0.03, -0.02, SHADE)
	_box(-0.74, 0.74, 0.305, 0.32, -0.03, -0.02, SHADE)
	_pair(0.66, 0.79, 0.345, 0.37, -0.05, -0.02, SHADE)
	_text("TOYOTA", Vector3(0, 0.18, -0.026), Vector3.LEFT, 0.037, LAMP)


func _wheel(s: int) -> void:
	var out := Vector3.RIGHT * s
	# (across, radius, tint of the band that starts here)
	var profile := [[-0.125, 0.21, RUBBER], [-0.13, 0.34, RUBBER], [-0.105, TYRE, RUBBER],
		[0.105, TYRE, RUBBER], [0.13, 0.34, RUBBER], [0.125, 0.225, STEEL],
		[0.118, 0.205, BLACK], [0.07, 0.19, BLACK], [0.07, 0.0, BLACK]]
	var steps := 24
	for i in steps:
		var a := Vector3(0, sin(i * TAU / steps), cos(i * TAU / steps))
		var b := Vector3(0, sin((i + 1) * TAU / steps), cos((i + 1) * TAU / steps))
		for j in profile.size() - 1:
			var p: Array = profile[j]
			var q: Array = profile[j + 1]
			_quad(out * p[0] + a * p[1], out * q[0] + a * q[1],
				out * q[0] + b * q[1], out * p[0] + b * p[1], p[2])
		# Six forked spokes: two silver blades with a dark slot between them.
		if i % 4 < 2:
			var face := out * 0.112
			var near := a.lerp(b, 0.18 if i % 4 == 1 else 0.0)
			var far := a.lerp(b, 1.0 if i % 4 == 1 else 0.82)
			_quad(face + near * 0.055, face + near * 0.207, face + far * 0.207, face + far * 0.055, STEEL)
		_quad(out * 0.125, out * 0.125 + a * 0.06, out * 0.125 + b * 0.06, out * 0.125, TRIM)
		_quad(out * -0.12, out * -0.12 + a * 0.215, out * -0.12 + b * 0.215, out * -0.12, BLACK)
