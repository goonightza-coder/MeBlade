extends Camera3D
## The camera over the shoulder. It keeps one distance and only comes closer when a wall is in the way.
const FAR := 5.2
const HIGH := 1.55
const TURN := 0.0042 # radians for one unit of finger travel
var yaw := 0.0
var tilt := -0.24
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
	yaw = wrapf(yaw - by.x * TURN, -PI, PI)
	tilt = clampf(tilt - by.y * TURN, -1.25, 0.55)

func follow(who: Node3D, dt: float, world: Node3D) -> void:
	_at = _at.lerp(who.position, 1.0 - exp(-dt * 16.0))
	var from := _at + Vector3(0, HIGH, 0)
	var back := Basis.from_euler(Vector3(tilt, yaw, 0)) * Vector3(0, 0, FAR)
	var free: float = clampf(world.ray(from, from + back), 0.0, 1.0)
	# in at once, out again slowly
	_room = minf(free, lerpf(_room, free, 1.0 - exp(-dt * 5.0)))
	var p := from + back * maxf(_room * 0.94, 0.05)
	who.visible = _room > 0.16 # pressed against a wall one looks past the figure, not through its head
	p.y = maxf(p.y, world.floor_at(p.x, p.y + 0.6, p.z) + 0.2)
	look_at_from_position(p, from)
