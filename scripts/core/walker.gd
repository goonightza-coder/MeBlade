extends Node3D
## Somebody on foot. A plain test figure for now; the people of MeBlade come in step 2.
signal burnt
const Place = preload("res://scripts/core/place.gd")
const RUN := 6.0
const WALK := 2.4
const FALL := 22.0
const WIDE := 0.35
var vel := Vector3.ZERO
var yaw := 0.0 # 0 looks along -z
var on_floor := true
var body := Node3D.new()

func _ready() -> void:
	add_child(body)
	var skin := _paint(Color(0.86, 0.88, 0.98))
	var dark := _paint(Color(0.10, 0.10, 0.20))
	var glow := _paint(Color(0.45, 0.42, 1.0))
	glow.emission_enabled = true
	glow.emission = Color(0.45, 0.42, 1.0)
	_part(CapsuleMesh.new(), {"radius": 0.27, "height": 1.25}, Vector3(0, 0.66, 0), dark)
	_part(SphereMesh.new(), {"radius": 0.19, "height": 0.38}, Vector3(0, 1.50, 0), skin)
	_part(BoxMesh.new(), {"size": Vector3(0.26, 0.07, 0.10)}, Vector3(0, 1.53, -0.15), glow) # shows which way it looks

func _paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m

func _part(m: PrimitiveMesh, set_: Dictionary, at: Vector3, mat: Material) -> void:
	for k in set_:
		m.set(k, set_[k])
	m.material = mat
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	n.layers = 3 # everyone who walks is lit by the light for figures as well
	body.add_child(n)

func put(at: Vector3, turn: float) -> void:
	position = at
	yaw = turn
	vel = Vector3.ZERO
	body.rotation.y = yaw

## stick: right and down on the screen; cam: where the camera looks
func move(stick: Vector2, cam: float, dt: float, world: Node3D) -> void:
	var want := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, cam)
	var k := want.length()
	want = want.normalized() * (lerpf(WALK, RUN, smoothstep(0.5, 0.95, k)) if k > 0.0 else 0.0)
	var flat := Vector3(vel.x, 0, vel.z).lerp(want, 1.0 - exp(-dt * 12.0))
	vel = Vector3(flat.x, vel.y - FALL * dt, flat.z)
	var p: Vector3 = world.push(position + vel * dt, WIDE)
	var y: float = world.floor_at(p.x, p.y + 0.5, p.z)
	on_floor = p.y <= y + 0.02 or (on_floor and p.y - y < 0.35)
	if on_floor:
		p.y = y
		vel.y = 0.0
	position = p
	if on_floor and world.hurts(p): # lava: start again at the beginning of this floor
		var t: Transform3D = Place.as_place(world.spawn_at(world.floor_of(p.y)))
		world.focus(t.origin, Vector3.ZERO)
		put(t.origin, t.basis.get_euler().y)
		burnt.emit()
		return
	if k > 0.0:
		yaw = lerp_angle(yaw, atan2(-want.x, -want.z), 1.0 - exp(-dt * 12.0))
	body.rotation.y = yaw
