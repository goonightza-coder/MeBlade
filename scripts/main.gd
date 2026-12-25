extends Node3D
## Puts the parts together: the world, whoever walks in it, the camera and the screen.
const Place = preload("res://scripts/core/place.gd")
const Touch = preload("res://scripts/core/touch.gd")
const Walker = preload("res://scripts/core/walker.gd")
const Eye = preload("res://scripts/core/eye.gd")
const Hud = preload("res://scripts/ui/hud.gd")

var place := Place.new()
var touch := Touch.new()
var me := Walker.new()
var eye := Eye.new()
var hud := Hud.new()
var ready_to_walk := false
var _gate_wait := 0.0 # after arriving, a gate does not take one straight back

func _ready() -> void:
	add_child(place)
	add_child(me)
	add_child(eye)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud.main = self
	ui.add_child(hud)
	place.arrived.connect(_arrived)
	me.burnt.connect(func(): eye.behind(me))
	place.go("metro")

func _arrived(at: Transform3D) -> void:
	me.put(at.origin, at.basis.get_euler().y)
	eye.behind(me)
	_gate_wait = 1.5
	ready_to_walk = true

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if ready_to_walk:
		_gate_wait = maxf(_gate_wait - dt, 0.0)
		me.move(touch.stick, eye.yaw, dt, place.world)
		place.world.focus(me.position, me.vel)
		eye.turn(touch.take_look())
		eye.follow(me, dt, place.world)
		if _gate_wait <= 0.0:
			var to: String = place.world.exit_at(me.position)
			if to != "":
				ready_to_walk = false
				touch.clear()
				place.go(to)
	hud.queue_redraw()

func _input(e: InputEvent) -> void:
	touch.feed(e, hud.size, hud.stick_home())

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		touch.clear()
