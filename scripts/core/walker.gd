extends Node3D
## The body of the player in the world: on foot, thrown forward by a dash or a leap, or riding a sword through the air.
## The figure itself is hung into "lean", so it can lie into the curves.
signal burnt
signal rode(on: bool)
signal touched_down
const Place = preload("res://scripts/core/place.gd")
const RUN := 6.2
const WALK := 2.2
const FALL := 24.0
const WIDE := 0.35
const DASH := 15.0
var fly := {"speed": 17.0, "turn": 3.2, "climb": 9.0} # what carries one, see flyer.gd
const HOVER := 0.35 # the feet stay this far over the ground while riding
var vel := Vector3.ZERO
var yaw := 0.0 # 0 looks along -z
var on_floor := true
var held := 1.0 # how much of the walking speed is left while something else goes on
var riding := false
var beast := {} # the servant one sits on, as pets.gd tells it; empty when a blade or wings carry one
var gallop := false # it runs on the ground
var climb := 0.0 # -1 .. 1, from the keys
var landing := false
var curve := 0.0 # how hard one turns in the air, right is positive
var lean := Node3D.new()
var _dash := Vector3.ZERO
var _dash_t := 0.0
var _way := [] # [from, to, seconds, height, time gone]

func _ready() -> void:
	add_child(lean)

func put(at: Vector3, turn: float) -> void:
	position = at
	yaw = turn
	vel = Vector3.ZERO
	on_floor = true
	_dash_t = 0.0
	_way = []
	lean.rotation = Vector3.ZERO

func dash(dir: Vector3, secs := 0.24) -> void:
	_dash = dir.normalized() * DASH * (1.7 if riding else 1.0)
	_dash_t = secs
	if not riding:
		yaw = atan2(-dir.x, -dir.z)

func dashing() -> bool:
	return _dash_t > 0.0

## Goes to a place in a straight line or in a bow, as far as the walls let it.
func leap(to: Vector3, secs: float, high := 0.0) -> void:
	_way = [position, to, secs, high, 0.0]
	var d := to - position
	if Vector2(d.x, d.z).length() > 0.1:
		yaw = atan2(-d.x, -d.z)

func leaping() -> bool:
	return not _way.is_empty()

## With a servant one also rides on the ground, and only climbs when there is a sky.
func mount(world: Node3D, on := {}) -> bool:
	if not on.is_empty():
		var high: bool = riding and not gallop
		beast = on
		fly = on
		riding = true
		landing = false
		gallop = not high
		_way = []
		lean.rotation = Vector3.ZERO
		if not high and world.ceiling() - position.y < 3.2:
			riding = false
			gallop = false
			beast = {}
			return false
		rode.emit(true)
		return true
	if riding or world.ceiling() - position.y < 7.0:
		return false
	riding = true
	landing = false
	_way = []
	vel = Vector3(vel.x, 7.0, vel.z)
	rode.emit(true)
	return true

func dismount() -> void:
	if riding:
		riding = false
		landing = false
		gallop = false
		beast = {}
		rode.emit(false)

## stick: right and down on the screen; cam: where the camera looks (yaw, tilt)
func move(stick: Vector2, cam: Vector2, dt: float, world: Node3D) -> void:
	var want := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, cam.x)
	if riding:
		if gallop: _gallop(want, dt, world)
		else: _fly(stick, cam, dt, world)
		return
	var k := want.length()
	want = want.normalized() * (lerpf(WALK, RUN, smoothstep(0.5, 0.95, k)) if k > 0.0 else 0.0) * held
	var p := position
	if not _way.is_empty():
		_way[4] += dt
		var u := minf(_way[4] / _way[2], 1.0)
		var q: Vector3 = _way[0].lerp(_way[1], u)
		var o := world.push(Vector3(q.x, p.y, q.z), WIDE) as Vector3
		vel = Vector3(o.x - p.x, 0, o.z - p.z) / maxf(dt, 0.001)
		p = Vector3(o.x, p.y, o.z)
		p.y = world.floor_at(p.x, p.y + 0.6, p.z)
		on_floor = true
		if u >= 1.0:
			_way = []
			vel = Vector3.ZERO
		position = p
		return
	var flat := Vector3(vel.x, 0, vel.z)
	if _dash_t > 0.0:
		_dash_t -= dt
		flat = _dash * (0.55 + 0.45 * clampf(_dash_t / 0.12, 0.0, 1.0))
	else:
		flat = flat.lerp(want, 1.0 - exp(-dt * 12.0))
	vel = Vector3(flat.x, vel.y - FALL * dt, flat.z)
	p = world.push(position + vel * dt, WIDE)
	var y: float = world.floor_at(p.x, p.y + 0.5, p.z)
	var was := on_floor
	on_floor = p.y <= y + 0.02 or (on_floor and p.y - y < 0.35)
	if on_floor:
		if not was:
			touched_down.emit()
		p.y = y
		vel.y = 0.0
	position = p
	if on_floor and world.hurts(p): # lava: start again at the beginning of this floor
		var t: Transform3D = Place.as_place(world.spawn_at(world.floor_of(p.y)))
		world.focus(t.origin, Vector3.ZERO)
		put(t.origin, t.basis.get_euler().y)
		burnt.emit()
		return
	if want.length() > 0.1 and _dash_t <= 0.0:
		yaw = lerp_angle(yaw, atan2(-want.x, -want.z), 1.0 - exp(-dt * 12.0))
	lean.rotation = lean.rotation.lerp(Vector3.ZERO, 1.0 - exp(-dt * 10.0))

## On the back of a servant over the ground. Up takes off, or leaps where the ceiling is low.
func _gallop(want: Vector3, dt: float, world: Node3D) -> void:
	var k := want.length()
	want = want.normalized() * lerpf(3.0, beast.run, smoothstep(0.35, 0.95, k)) if k > 0.0 else Vector3.ZERO
	var flat := Vector3(vel.x, 0, vel.z)
	if _dash_t > 0.0:
		_dash_t -= dt
		flat = _dash * (0.55 + 0.45 * clampf(_dash_t / 0.12, 0.0, 1.0))
	else: flat = flat.lerp(want, 1.0 - exp(-dt * 5.0))
	if climb > 0.0 and on_floor:
		if world.ceiling() - position.y >= 7.0:
			gallop = false
			on_floor = false
			landing = false
			vel = Vector3(flat.x, 8.0, flat.z)
			position.y += HOVER + 0.05
			return
		vel.y = 7.0
		on_floor = false
	vel = Vector3(flat.x, vel.y - FALL * dt, flat.z)
	var p: Vector3 = world.push(position + vel * dt, 0.55)
	var y: float = world.floor_at(p.x, p.y + 0.6, p.z)
	var was := on_floor
	on_floor = p.y <= y + 0.02 or (on_floor and p.y - y < 0.5)
	if on_floor:
		if not was: touched_down.emit()
		p.y = y
		vel.y = 0.0
	position = p
	if on_floor and world.hurts(p):
		var t: Transform3D = Place.as_place(world.spawn_at(world.floor_of(p.y)))
		world.focus(t.origin, Vector3.ZERO)
		put(t.origin, t.basis.get_euler().y)
		burnt.emit()
		return
	var before := yaw
	if want.length() > 0.1 and _dash_t <= 0.0: yaw = lerp_angle(yaw, atan2(-want.x, -want.z), 1.0 - exp(-dt * 7.0))
	curve = lerpf(curve, clampf(-angle_difference(before, yaw) / maxf(dt, 0.001) * 0.35, -1.0, 1.0), 1.0 - exp(-dt * 8.0))

## Forward goes where the camera looks, so looking up climbs.
func _fly(stick: Vector2, cam: Vector2, dt: float, world: Node3D) -> void:
	var tilt := cam.y + 0.24 # the camera rests a little above the figure
	tilt = signf(tilt) * maxf(absf(tilt) - 0.12, 0.0)
	var want: Vector3 = Basis.from_euler(Vector3(tilt, cam.x, 0)) * Vector3(stick.x, 0, stick.y) * fly.speed
	want.y += climb * fly.climb
	if landing:
		want.y = -15.0
	if _dash_t > 0.0:
		_dash_t -= dt
		want = _dash
		vel = vel.lerp(want, 1.0 - exp(-dt * 14.0))
	else:
		vel = vel.lerp(want, 1.0 - exp(-dt * fly.turn))
	var p: Vector3 = world.push(position + vel * dt, WIDE + 0.15)
	var y: float = world.floor_at(p.x, p.y + 0.5, p.z)
	var top: float = world.ceiling() - 0.2
	if p.y > top:
		p.y = maxf(top, y)
		vel.y = minf(vel.y, 0.0)
	if p.y < y + HOVER:
		p.y = y + HOVER
		vel.y = maxf(vel.y, 0.0)
		if (landing or climb < 0.0) and not world.hurts(p):
			position = Vector3(p.x, y, p.z)
			on_floor = true
			if not beast.is_empty(): # the paws take over from the wings
				vel = Vector3(vel.x, 0, vel.z)
				landing = false
				gallop = true
				touched_down.emit()
				return
			vel = Vector3(vel.x, 0, vel.z) * 0.4
			dismount()
			touched_down.emit()
			return
	position = p
	var flat := Vector2(vel.x, vel.z)
	var before := yaw
	if flat.length() > 0.8:
		yaw = lerp_angle(yaw, atan2(-vel.x, -vel.z), 1.0 - exp(-dt * 5.0))
	var turn := angle_difference(before, yaw) / maxf(dt, 0.001)
	var to := Vector3(clampf(vel.y * 0.022 - flat.length() / fly.speed * fly.get("tip", 0.05), -1.05, 0.45), 0, clampf(turn * 0.24, -0.6, 0.6))
	curve = clampf(-turn * 0.45, -1.0, 1.0)
	if not beast.is_empty(): return # the beast leans by itself
	lean.rotation = lean.rotation.lerp(to, 1.0 - exp(-dt * 6.0))
