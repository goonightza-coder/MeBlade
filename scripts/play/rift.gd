extends Node3D
## Two kinds of gates the game puts up itself, until the world has its own (see TODO.md, what chat B was asked for):
## one that has burst in a street, and the quiet one in the hall of the guild. The picture is the gate of the world, only borrowed.
const Gate = preload("res://scripts/world/gate.gd")
var gate := Gate.new()
var out := Vector3(0, 0, 1) # the way one comes out
var wide := 0.0

func _ready() -> void:
	add_child(gate)
## at: its foot. size: a part of the great gate that once stood in the square
func put(at: Vector3, way: Vector3, size: float) -> void:
	position = at
	out = way
	rotation.y = atan2(way.x, way.z)
	gate.place(Vector3.ZERO, size, true)
	wide = Gate.W * size * 0.5
func show_to(where: String) -> void: gate.set_open(true, where)
func shut() -> void: gate.set_open(false, gate.to)
func gone() -> bool: return not gate.open and gate.k <= 0.0
func ready_() -> bool: return gate.open and gate.k >= 1.0
## How far in front of it a point lies, and how far to the side.
func before(p: Vector3) -> float: return (p - global_position).dot(out)
func beside(p: Vector3) -> float: return absf((p - global_position).dot(Vector3(out.z, 0, -out.x)))
func tick(dt: float, eye: Vector3, who: Vector3) -> void:
	gate.tick(dt)
	# it never stands between the camera and the one who is played
	var hide := before(eye) * before(who) < 0.0 and absf(before(eye)) < 9.0 and absf(before(who)) < 9.0 and beside(eye) < wide * 1.6
	gate.hole.visible = not hide
	gate.embers.visible = not hide
