extends Node3D
## Shows figures in the real arena or in a studio. --f=tank/r/r/r:x:z:yaw:Clip:time,... --cam=x,y,z,tx,ty,tz,fov --out=/tmp/a.png
const Rig = preload("res://scripts/rig.gd")
const Actor = preload("res://scripts/actor.gd")
const Arena = preload("res://scripts/arena.gd")
const Figs = preload("res://scripts/figs.gd")
var last
func _ready() -> void:
	var a := {}
	get_viewport().mesh_lod_threshold = 1.0
	for s in OS.get_cmdline_user_args():
		var q := s.trim_prefix("--").split("=")
		a[q[0]] = q[1] if q.size() > 1 else "1"
	var ar = Node3D.new() if a.has("studio") else Arena.new()
	if a.has("studio"):
		studio(a.studio)
		var c0 := Camera3D.new(); add_child(c0); c0.position = Vector3(0, 1, 7)
		for i in 6: await get_tree().process_frame
		c0.queue_free()
	else: add_child(ar)
	for s in a.f.split(","):
		var q: PackedStringArray = s.split(":")
		var r: Rig
		var lk := q[0].split("/")
		r = Figs.make(lk[0], {"outfit": lk[1], "weapon": lk[2] if lk.size() > 2 else lk[1], "shield": lk[3] if lk.size() > 3 else lk[1]} if lk.size() > 1 else {})
		add_child(r); last = r
		r.position = Vector3(float(q[1]), 0, float(q[2])); r.rotation.y = deg_to_rad(float(q[3]))
		r.pin = true
		if a.has("studio") or lk[0] == "mage": r.hold = Figs.POSE.get(lk[0], [[], []])
		r.play_clip(q[4], true)
		if q.size() > 6: r.overlay(q[6], Actor.ARM_L, true); r.up_w = 1.0
		r.melt = 100.0
		r.advance(0.001); r.ct = float(q[5]); r.up_t = float(q[5])
		for i in 40: r.advance(0.0001)
		print("fig ok ", Time.get_ticks_msec())
	var c := Camera3D.new(); add_child(c); c.current = true; c.near = 0.05
	if a.has("key"):
		var k: PackedStringArray = a.key.split(","); var o := OmniLight3D.new(); o.position = Vector3(float(k[0]), float(k[1]), float(k[2])); o.light_energy = float(k[3]); o.omni_range = 9.0; o.light_color = Color(1, 0.94, 0.87); add_child(o)
	if a.has("hand"):
		var rg: Rig = last; var hp: Vector3 = rg.global_transform * rg.b[a.hand].transform.origin
		var k := 0
		for d in [Vector3(0.1, 0.15, 1), Vector3(-1, 0.1, 0.25), Vector3(-0.75, 0.22, 0.75), Vector3(0.55, 0.30, 0.85)]:
			c.look_at_from_position(hp + d.normalized() * 1.6, hp); c.fov = 24.0
			for j in 5: await get_tree().process_frame; print("fr ", Time.get_ticks_msec())
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.out % k); k += 1
		get_tree().quit(); return
	var v: PackedStringArray = a.cam.split("/")
	for i in v.size():
		var p := v[i].split(","); c.look_at_from_position(Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(p[3]), float(p[4]), float(p[5]))); c.fov = float(p[6])
		if ar.is_inside_tree() and ar.has_method("clear_view"): ar.clear_view(c.position, Vector3(float(p[3]), float(p[4]), float(p[5])))
		for j in 5: await get_tree().process_frame; print("fr ", Time.get_ticks_msec())
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a.out % i if "%" in a.out else a.out)
	print("DRAWS ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " TRIS ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

func studio(t: String) -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://tools/studio.gdshader"); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.75; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 6.0; e.tonemap_exposure = 0.92; e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.03; e.glow_hdr_threshold = 1.3; e.adjustment_enabled = true; e.adjustment_contrast = 1.05; e.adjustment_saturation = 1.05
	we.environment = e; add_child(we)
	var l := DirectionalLight3D.new(); add_child(l); l.look_at_from_position(Vector3(-2.2, 3.2, 3.4), Vector3.ZERO); l.light_energy = 2.3; l.light_color = Color(1.0, 0.95, 0.88); l.shadow_enabled = true; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 14.0; l.shadow_bias = 0.02; l.shadow_normal_bias = 0.6
	for q in [[Vector3(4.0, 2.4, 3.0), 3.0, Color(0.75, 0.85, 1.0)], [Vector3(0.5, 3.4, -3.2), 7.0, Color(0.9, 0.9, 1.0)]]:
		var o := OmniLight3D.new(); add_child(o); o.position = q[0]; o.light_energy = q[1]; o.light_color = q[2]; o.omni_range = 9.0
	var f := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); f.mesh = pm; var fm := ShaderMaterial.new(); fm.shader = load("res://tools/floor.gdshader"); f.material_override = fm; add_child(f)
	var b := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(26, 12); b.mesh = qm; b.position = Vector3(0, 4, -5); var bm := ShaderMaterial.new(); bm.shader = load("res://tools/wall.gdshader"); b.material_override = bm; add_child(b)
