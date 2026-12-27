extends RefCounted
## The arms of a nano machine as long as it is not worn: a gun, a shield of light and four drones that float round their owner, each lagging a little behind.
## Worn, the gun and the shield are part of the body and only the drones stay outside.
const Suit = preload("res://scripts/body/suit.gd")
const Nano = preload("res://scripts/play/nano.gd")
var kind := ""
var n: Node3D # holds them
var P: Array = [] # gun, shield, drone x4
var at: Array = [] # where they are, in the world
var turn: Array = [] # how they stand
var k := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0] # how much of each is there
var kick := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var t := 0.0
var fresh := true
var _yaw := 0.0
func _init(kind_: String, on: Node) -> void:
	kind = kind_
	n = Node3D.new()
	n.top_level = true
	on.add_child(n)
	for i in 6:
		var m := Suit.arm(kind, ["g", "e", "d", "d", "d", "d"][i])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
		P.append(m)
		at.append(Vector3.ZERO)
		turn.append(Basis())
		m.visible = false
func shoot(i: int) -> void: kick[i + 2 if i >= 0 else 0] = 1.0
## to: where its owner stands, face: where he looks, prey: what they aim at (Vector3.INF: nothing), worn: only the drones are out
func tick(dt: float, to: Vector3, face: float, size: float, show: bool, worn: bool, prey := Vector3.INF) -> void:
	t += dt
	var far: bool = fresh or at[2].distance_to(to) > 9.0
	_yaw = face if far else lerp_angle(_yaw, face, 1.0 - exp(-dt * 9.0))
	var b := Basis(Vector3.UP, _yaw)
	for i in 6:
		var on: bool = show and not (worn and i < 2)
		k[i] = move_toward(k[i], 1.0 if on else 0.0, dt * (2.6 - 0.18 * i))
		kick[i] = maxf(0.0, kick[i] - dt * 7.0)
		P[i].visible = k[i] > 0.01
		var o: Vector3
		var s := 1.0
		match i:
			0: o = Nano.GUN + Vector3(0, 0.035 * sin(t * 1.7), 0)
			1: o = Nano.SHIELD + Vector3(0, 0.03 * sin(t * 1.3 + 2.0), 0)
			_:
				var j: int = i - 2
				o = (Nano.WORN_DRONE if worn else Nano.DRONE)[j] + Vector3(0.05 * sin(t * 1.1 + j * 2.0), 0.07 * sin(t * 1.9 + j * 1.6), 0.05 * cos(t * 1.4 + j))
				s = 1.15 if worn else 1.0
		var goal: Vector3 = to + b * (o * size)
		var from: Vector3 = to + Vector3(0, 1.15 * size, 0)
		if k[i] < 1.0: goal = from.lerp(goal, smoothstep(0.0, 1.0, k[i]))
		at[i] = goal if far or k[i] < 0.02 else (at[i] as Vector3).lerp(goal, 1.0 - exp(-dt * (13.0 if i < 2 else 9.0 - 0.7 * i)))
		var d := b * Vector3(0, 0, -1)
		if prey != Vector3.INF and i != 1: d = (prey - (at[i] as Vector3)).normalized()
		elif i > 1: d = b * Vector3(0.10 * sin(t * 0.8 + i), 0.05 * sin(t * 1.2 + i), -1).normalized()
		elif i == 1: d = b * Vector3(-0.42, 0.04, -1).normalized()
		var g := Basis.looking_at(d if absf(d.y) < 0.98 else Vector3(0.1, d.y, 0.1).normalized())
		if i > 1: g = g * Basis(Vector3.BACK, 0.18 * sin(t * 1.5 + i * 1.3))
		if kind == "nexus" and i > 1: g = g * Basis(Vector3.BACK, t * 2.2)
		turn[i] = g if far else (turn[i] as Basis).slerp(g, 1.0 - exp(-dt * 12.0)).orthonormalized()
		var z: float = maxf(0.001, smoothstep(0.0, 0.8, k[i])) * size * s
		P[i].global_transform = Transform3D((turn[i] as Basis) * Basis.from_scale(Vector3.ONE * z), at[i] + (turn[i] as Basis).z * (0.16 * kick[i]))
	fresh = false
func free_() -> void:
	if is_instance_valid(n): n.queue_free()
