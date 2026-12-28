extends RefCounted
## Poses baked from the CC0 Universal Animation Library by Quaternius (tools/bake_anim.py).
const PATH := "res://assets/anim/moves.bin"
static var fps := 30.0
static var order: Array = []
static var stride := 0
static var data: PackedFloat32Array
static var info := {} # name -> [first float, frames]

static func ready() -> void:
	if not info.is_empty():
		return
	var b := FileAccess.get_file_as_bytes(PATH)
	var n := b.decode_u32(0)
	var h: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	fps = h.fps
	order = h.order
	stride = int(h.stride)
	data = b.slice(4 + n).to_float32_array()
	var at := 0
	for c in h.clips:
		info[c[0]] = [at, int(c[1])]
		at += int(c[1]) * stride
	load("res://scripts/body/fist.gd").bake(load("res://scripts/body/clips.gd")) # our own moves for bare hands

static func length(name: String) -> float:
	return (info[name][1] - 1) / fps

## Returns {"v": [pelvis, shoulder right, shoulder left], "q": [quaternion per bone in "order"]}
static func sample(name: String, t: float, loop: bool) -> Dictionary:
	var f: Array = info[name]
	var len: float = (f[1] - 1) / fps
	t = fposmod(t, len) if loop else clampf(t, 0.0, len)
	var x := t * fps
	var i := mini(int(x), f[1] - 2)
	var u := x - i
	var a: int = f[0] + i * stride
	var b := a + stride
	var d := data
	var v := []
	for k in 3:
		v.append(Vector3(d[a], d[a + 1], d[a + 2]).lerp(Vector3(d[b], d[b + 1], d[b + 2]), u))
		a += 3
		b += 3
	var q := []
	for k in order.size(): # neighbours are 1/30 s apart: a straight blend is as good as a slerp
		var x0 := d[a]
		var y0 := d[a + 1]
		var z0 := d[a + 2]
		var w0 := d[a + 3]
		var x1 := d[b]
		var y1 := d[b + 1]
		var z1 := d[b + 2]
		var w1 := d[b + 3]
		var s := u if x0 * x1 + y0 * y1 + z0 * z1 + w0 * w1 >= 0.0 else -u
		q.append(Quaternion(x0 * (1.0 - u) + x1 * s, y0 * (1.0 - u) + y1 * s, z0 * (1.0 - u) + z1 * s, w0 * (1.0 - u) + w1 * s).normalized())
		a += 4
		b += 4
	return {"v": v, "q": q}
