extends Camera3D
## The camera over the shoulder. It keeps one distance, comes closer only when a wall is in the way, and steps back for a lord.
const FAR := 5.4
const HIGH := 1.55
const TURN := 0.0042 # radians for one unit of finger travel
var yaw := 0.0
var tilt := -0.24
var shake := 0.0
var feel := 1.0 # how fast a swipe turns it
var tremble := 1.0 # how much of the shaking is wanted
var close := 0.0 # 0..1, how much the figure should thin out because the camera is almost in it
var want := FAR # farther back while something huge is near
var lift := 0.0 # one sits high on the back of a servant
var _lift := 0.0
var _far := FAR
var _at := Vector3.ZERO
var _room := 1.0

func _ready() -> void:
	fov = 60.0
	near = 0.08
	far = 1100.0 # the far city, the mountains and the northern lights stand that far away
	current = true

func behind(who: Node3D) -> void:
	yaw = who.yaw
	tilt = -0.24
	_room = 1.0
	_at = who.position

func turn(by: Vector2) -> void:
	yaw = wrapf(yaw - by.x * TURN * feel, -PI, PI)
	tilt = clampf(tilt - by.y * TURN * feel, -1.25, 0.60)

func follow(who: Node3D, dt: float, world: Node3D) -> void:
	_at = _at.lerp(who.position, 1.0 - exp(-dt * 16.0))
	_far = lerpf(_far, want, 1.0 - exp(-dt * 1.6))
	_lift = lerpf(_lift, lift, 1.0 - exp(-dt * 3.0))
	var from := _at + Vector3(0, HIGH + _lift + (_far - FAR) * 0.16, 0)
	var side := Basis(Vector3.UP, yaw).x * 0.35 # a little over the right shoulder, so the foe ahead stays in sight
	var back := Basis.from_euler(Vector3(tilt, yaw, 0)) * Vector3(0, 0, _far) + side
	var free: float = clampf(world.ray(from, from + back), 0.0, 1.0)
	# in at once, out again slowly
	_room = minf(free, lerpf(_room, free, 1.0 - exp(-dt * 5.0)))
	var p := from + back * maxf(_room * 0.94, 0.05)
	p.y = maxf(p.y, world.floor_at(p.x, p.y + 0.6, p.z) + 0.2)
	close = smoothstep(0.30, 0.16, _room)
	shake = maxf(0.0, shake - dt * 2.4)
	var s := shake * shake * tremble
	var n := Time.get_ticks_msec() * 0.001
	look_at_from_position(p, from + side + Vector3(sin(n * 61.0), sin(n * 73.0 + 1.0), 0) * 0.13 * s)
	rotate_object_local(Vector3(0, 0, 1), sin(n * 57.0) * 0.030 * s)
