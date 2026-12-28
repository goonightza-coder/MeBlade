extends RefCounted
## What bare hands look like when they land: light at the knuckles for every blow, and for the six books great hands of light. Draws with the pieces of fx.gd.
const S = preload("res://scripts/play/skills.gd")
const AMBER := [Color(1.0, 0.80, 0.42), Color(0.95, 0.34, 0.03)]
const JADE := [Color(0.72, 1.0, 0.86), Color(0.02, 0.55, 0.42)]
var fx # the effects node
var _made := {}

## A closed fist (about one across, knuckles towards -z) and an open palm that faces -z, put together from rounded pieces. Each about a thousand triangles.
func _hand(open: bool) -> Mesh:
	if _made.has(open): return _made[open]
	var L := [] # [centre, half sizes, turned round z]
	if open:
		L.append([Vector3(0, 0, 0), Vector3(0.42, 0.46, 0.15), 0.0])
		for i in 4:
			var x := -0.33 + 0.22 * i
			L.append([Vector3(x * 1.05, 0.66 - 0.35 * x * x, 0.02), Vector3(0.105, 0.36, 0.105), -x * 0.25])
		L.append([Vector3(-0.50, 0.12, -0.03), Vector3(0.11, 0.34, 0.11), 0.75])
	else:
		L.append([Vector3(0, 0, 0.12), Vector3(0.46, 0.40, 0.40), 0.0])
		for i in 4:
			var x := -0.33 + 0.22 * i
			var k := 1.0 - 0.25 * absf(x + 0.08)
			L.append([Vector3(x, 0.22 * k, -0.20), Vector3(0.125, 0.15, 0.27), 0.0])
			L.append([Vector3(x, 0.02, -0.40 * k), Vector3(0.122, 0.25, 0.15), 0.0])
		L.append([Vector3(-0.10, -0.22, -0.42), Vector3(0.32, 0.12, 0.14), -0.25])
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in L.size():
		s.append_from(fx._ball(2 if i == 0 else 1, false), 0, Transform3D(Basis(Vector3.BACK, L[i][2]) * Basis.from_scale(L[i][1]), L[i][0]))
	_made[open] = s.commit()
	return _made[open]

## A hand of light at a place, looking along yaw, flying with v.
func hand(open: bool, at: Vector3, yaw: float, size: float, c: Array, dur: float, v := Vector3.ZERO, tilt := Vector3.ZERO, wait := 0.0, k := 1.1) -> Dictionary:
	var m := MeshInstance3D.new()
	m.mesh = _hand(open)
	m.layers = 3
	var e: Dictionary = fx._add(m, "palm", fx.T(at, yaw, size, tilt), c, dur, Vector4(k, 0, 0, 0), wait)
	e.v = v
	return e

## A ring that stands up and looks along yaw.
func _ring(at: Vector3, yaw: float, r: float, c: Array, dur := 0.3, wait := 0.0) -> void:
	fx.put("floor", "shock", fx.T(at, yaw, r, Vector3(PI / 2, 0, 0)), c, dur, Vector4(0.2, 1, 0, 0), wait)

static func ahead(yaw: float) -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))

## Every ordinary blow: at the very hand, elbow, knee or foot that lands.
func punch(r: Node3D, yaw: float, name_: String, big: bool) -> void:
	var f := ahead(yaw)
	var p: Vector3 = r.b[S.ATK[name_].by].global_position + f * 0.10
	if name_ == "f_kick":
		fx.arc(Vector3(r.global_position.x, p.y, r.global_position.z), yaw, 1.45, AMBER, 0.28, 2.6, Vector3(0, 0, 0.16), 0.30, 0.0, true)
	else: fx.streak(p - f * 0.75, p + f * 0.35, 0.30 if not big else 0.5, AMBER, 0.20)
	fx.flash(p, 0.50 if not big else 1.0, AMBER, 0.20, 6.0)
	_ring(p + f * 0.12, yaw, 0.45 if not big else 0.95, AMBER, 0.24)
	if big: fx.sparks(p, "cone", 10, 1.8, AMBER, 0.4, 0.35, yaw)

## When the key is pressed. True when it is one of ours.
func cast(id: String, r: Node3D, yaw: float, _at: Vector3) -> bool:
	if not id.begins_with("f_"): return false
	var o: Vector3 = r.global_position
	var f := ahead(yaw)
	match id:
		"f_hundred":
			fx.dim(0.5, 1.1)
			fx.sigil(o, 1.5, AMBER, 1.2, 8.0)
			fx.sparks(o + Vector3(0, 1.1, 0), "star", 10, 1.3, AMBER, 0.4, 0.3)
		"f_sky":
			fx.dim(0.4, 0.5)
			fx.smoke(o, "ring", 8, 1.3, 0.7)
			fx.sigil(o + f * 0.8, 1.3, AMBER, 0.7, 4.0)
		"f_wind":
			fx.dim(0.45, 0.7)
			fx.sigil(o, 1.9, JADE, 0.9, 8.0)
			for i in 2: fx.more.whirl(o + Vector3(0, 0.5 + 0.6 * i, 0), 0.7, 1.15, JADE, 0.45, 9.0 - 18.0 * i, 3.6)
		"f_moon":
			fx.dim(0.35, 0.8)
			fx.shock(o, 2.0, AMBER, 0.4)
		"f_quake":
			fx.dim(0.5, 0.8)
			fx.sparks(o, "up", 12, 2.4, AMBER, 0.5, 0.4)
			hand(false, o + Vector3(0, 3.6, 0) + f * 0.5, yaw, 1.5, AMBER, 0.42, Vector3(0, -8.5, 0), Vector3(-PI / 2, 0, 0), 0.02)
		"f_soar":
			fx.shock(o, 1.6, AMBER, 0.35)
			fx.smoke(o, "ring", 8, 1.3, 0.8)
			for i in 3: fx.later(0.04 + i * 0.08, func(): if is_instance_valid(r): fx.ghost(r, AMBER, 0.34, 0.8))
	return true

## When it lands; i from 10 on is a later part.
func hit(id: String, r: Node3D, yaw: float, at: Vector3, rad: float, d: Dictionary) -> bool:
	if not id.begins_with("f_"): return false
	var o: Vector3 = r.global_position
	var f := ahead(yaw)
	var side := f.cross(Vector3.UP)
	var up := Vector3(0, 1.2, 0)
	match id:
		"f_hundred":
			if d.i < 10:
				for q in 1 if fx.lite else 2: # they come from beside him and all go to the front
					var a: float = d.i * 2.4 + q * 2.9
					var p: Vector3 = o + up + side * sin(a) * 0.85 + Vector3(0, cos(a * 1.3) * 0.5, 0) + f * 0.4
					hand(false, p, yaw, randf_range(0.40, 0.58), AMBER, 0.20, f * 11.0)
				_ring(o + up + f * 2.3 + side * sin(d.i * 2.4) * 0.5, yaw, 0.7, AMBER, 0.22)
			else:
				hand(false, o + up + f * 0.6, yaw, 1.5, AMBER, 0.34, f * 9.0)
				fx.flash(o + up + f * 2.6, 2.6, AMBER, 0.32, 9.0)
				_ring(o + up + f * 2.4, yaw, 2.2, AMBER, 0.40)
				fx.sparks(o + up + f * 2.2, "cone", 20, 3.4, AMBER, 0.5, 0.5, yaw)
				fx.light(o + up + f * 2.0, AMBER[0], 9.0)
		"f_sky":
			var p: Vector3 = o + f * 1.1
			hand(false, p + Vector3(0, 0.5, 0), yaw, 1.15, AMBER, 0.50, Vector3(0, 7.5, 0), Vector3(PI / 2, 0, 0))
			fx.beam(p, 0.7, 5.5, AMBER, 0.55)
			fx.crack(p, 1.6, AMBER, 1.5)
			fx.shock(p, 2.6, AMBER, 0.45)
			fx.rocks(p, 10, 5.0, 0.12, AMBER[0])
			fx.light(p + up, AMBER[0], 9.0)
		"f_wind":
			var far: float = (d.to - d.from).length() if d.has("to") else 9.0
			hand(true, o + Vector3(0, 1.0, 0) + f * 0.9, yaw, 1.45, JADE, 0.62, f * far / 0.62)
			for i in 3: _ring(o + up + f * far * (0.2 + 0.3 * i), yaw, 1.2 + 0.4 * i, JADE, 0.4, 0.06 + 0.14 * i)
			for i in 3: fx.streak(o + Vector3(0, 0.5 + 0.55 * i, 0) + side * (0.8 - 0.8 * i), o + Vector3(0, 0.5 + 0.55 * i, 0) + side * (0.8 - 0.8 * i) + f * far, 0.28, JADE, 0.5, 0.03 * i)
			fx.smoke(o + f * 2.0, "ring", 10, 2.2, 0.9, Color(0.62, 0.70, 0.66), 0.9)
			fx.light(o + up + f * 2.0, JADE[0], 9.0)
		"f_moon":
			var h: float = 0.9 + 0.25 * d.i
			fx.arc(o + Vector3(0, h, 0), yaw + d.i * 2.1, rad * 0.86, AMBER, 0.40, 5.4, Vector3(0.10, 0, 0.12 - 0.12 * d.i), 0.30, 0.0, true)
			fx.shock(o, rad, AMBER, 0.4, 0.16)
			fx.sparks(o + Vector3(0, h, 0), "ring", 10, 2.6, AMBER, 0.4, 0.3)
		"f_quake":
			if d.i < 10:
				fx.crack(at + f * 0.5, rad * 0.8, AMBER, 2.2)
				fx.shock(at, rad, AMBER, 0.5, 0.25)
				fx.rocks(at + f * 0.5, 18, 5.2, 0.16, AMBER[0], 1.2)
				fx.flash(at + f * 0.5 + Vector3(0, 0.4, 0), 2.0, AMBER, 0.3, 8.0)
				fx.light(at + up, AMBER[0], 10.0)
			else:
				fx.shock(at, rad, AMBER, 0.7, 0.18)
				fx.many("rock", "rock", "ring", 14, fx.T(at), [AMBER[0], fx.STONE], 0.9, Vector4(6.0, 0.14, 0.9, 1.0))
				fx.smoke(at, "ring", 12, rad * 0.8, 1.2, Color(0.42, 0.34, 0.28), 1.0)
		"f_soar":
			var p: Vector3 = at + up
			fx.flash(p, 2.2, AMBER, 0.32, 8.0)
			_ring(p, yaw, 1.7, AMBER, 0.36)
			fx.sparks(p, "cone", 18, 3.0, AMBER, 0.5, 0.5, yaw)
			fx.shock(at, 2.8, AMBER, 0.45)
			fx.light(p, AMBER[0], 8.0)
	return true
