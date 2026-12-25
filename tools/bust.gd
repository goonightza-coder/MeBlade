extends Node3D
## Portraits of every outfit on a clear ground, for the icons.
const Figs = preload("res://scripts/figs.gd")
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 0)); get_viewport().transparent_bg = true
	var we := WorldEnvironment.new(); var e := Environment.new(); var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://tools/studio.gdshader"); sky.sky_material = sm
	e.background_mode = Environment.BG_CLEAR_COLOR; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.9; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 6.0
	we.environment = e; add_child(we)
	var l := DirectionalLight3D.new(); add_child(l); l.look_at_from_position(Vector3(-2.2, 3.2, 3.4), Vector3.ZERO); l.light_energy = 2.3; l.light_color = Color(1.0, 0.95, 0.88); l.shadow_enabled = true; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 10.0
	for q in [[Vector3(3.0, 2.4, 2.4), 3.0, Color(0.75, 0.85, 1.0)], [Vector3(0.5, 3.4, -2.6), 7.0, Color(0.9, 0.9, 1.0)]]:
		var o := OmniLight3D.new(); add_child(o); o.position = q[0]; o.light_energy = q[1]; o.light_color = q[2]; o.omni_range = 9.0
	var c := Camera3D.new(); add_child(c); c.current = true; c.fov = 20.0
	for k in ["tank", "swift", "mage", "great", "guard", "frost"]:
		for t in (["c", "r", "l"] if Figs.HELD.has(k) else [""]):
			var r = Figs.make(k, {"outfit": t}); add_child(r); r.rotation.y = PI - 0.25
			for m in r.get_meta("held", []) + r.get_meta("guard", []): m.visible = false
			r.play_clip("Idle_Loop", true); r.melt = 100.0
			for i in 40: r.advance(0.0001)
			var y: float = 1.44 * r.scale.x
			c.look_at_from_position(Vector3(0, y + 0.05, 3.1 * r.scale.x), Vector3(0, y, 0))
			for i in 6: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/tmp/ic_o_%s%s.png" % [k, "_" + t if t != "" else ""]); r.queue_free(); await get_tree().process_frame
	get_tree().quit()
