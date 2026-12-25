extends RefCounted
## Collects shapes per material and commits them as one mesh. Front is -Z, sizes are metres.
var st := {}
var grp := 0

func _s(mat: Material) -> SurfaceTool:
	if not st.has(mat):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_material(mat)
		st[mat] = s
	return st[mat]

func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua := Vector2.ZERO, ub := Vector2(1, 0), uc := Vector2(1, 1), ud := Vector2(0, 1)) -> void:
	for q in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
		s.set_smooth_group(grp)
		s.set_uv(q[1])
		s.add_vertex(q[0])

## Profile of Vector2(radius, y) turned round Y. o: ez depth scale, sx width scale, keel front ridge,
## a0/a1 arc in degrees (0 = front), rim = [material, radius] on the first and last row, sides = rim on the arc ends too.
func lathe(mat: Material, xf: Transform3D, prof: Array, seg := 20, o := {}) -> void:
	var s := _s(mat)
	var a0 := deg_to_rad(o.get("a0", -180.0))
	var a1 := deg_to_rad(o.get("a1", 180.0))
	var full: bool = absf(a1 - a0 - TAU) < 0.01
	var ez: float = o.get("ez", 1.0)
	var sx: float = o.get("sx", 1.0)
	var keel: float = o.get("keel", 0.0)
	var flute: float = o.get("flute", 0.0)
	var fn: float = o.get("fn", 16.0)
	var rows := []
	var vlen := 0.0
	var vs := []
	for i in prof.size():
		var row := []
		for j in seg + 1:
			var a := a0 + (a1 - a0) * j / seg
			var w := wrapf(a, -PI, PI)
			var r: float = prof[i].x * (1.0 + keel * exp(-w * w * 9.0))
			if flute > 0.0:
				r *= 1.0 - flute * absf(sin(a * fn * 0.5))
			row.append(xf * Vector3(sin(a) * r * sx, prof[i].y, -cos(a) * r * ez))
		if full:
			row[seg] = row[0]
		rows.append(row)
		if i > 0:
			vlen += prof[i].distance_to(prof[i - 1])
		vs.append(vlen)
	grp += 1
	for i in prof.size() - 1:
		if i > 0:
			var d1: Vector2 = (prof[i] - prof[i - 1]).normalized()
			var d2: Vector2 = (prof[i + 1] - prof[i]).normalized()
			if d1.dot(d2) < 0.75:
				grp += 1
		var rr: float = maxf(prof[i].x, prof[i + 1].x)
		for j in seg:
			var u0 := (a0 + (a1 - a0) * j / seg) * rr
			var u1 := (a0 + (a1 - a0) * (j + 1) / seg) * rr
			_quad(s, rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j], Vector2(u0, vs[i]), Vector2(u1, vs[i]), Vector2(u1, vs[i + 1]), Vector2(u0, vs[i + 1]))
	if o.has("rim"):
		var rm: Array = o.rim
		for row in [rows[0], rows[-1]]:
			if row[0].distance_to(row[seg / 2]) > 0.02:
				tube(rm[0], row, [rm[1]], 6)
		if o.get("sides", false):
			for j in [0, seg]:
				var line := []
				for row in rows:
					line.append(row[j])
				tube(rm[0], line, [rm[1]], 6)

func tube(mat: Material, pts: Array, rad: Array, sides := 8) -> void:
	var s := _s(mat)
	grp += 1
	var rings := []
	var up := Vector3(0.13, 0.95, 0.27).normalized()
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if t.length() < 0.5:
			t = Vector3.UP
		var x := up.cross(t)
		if x.length() < 0.1:
			x = Vector3.RIGHT.cross(t)
		x = x.normalized()
		var y := t.cross(x)
		up = y
		var r: float = rad[mini(i, rad.size() - 1)]
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(pts[i] + (x * cos(a) + y * sin(a)) * r)
		ring.append(ring[0])
		rings.append(ring)
	for i in pts.size() - 1:
		for k in sides:
			_quad(s, rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k], Vector2(k * 0.02, i * 0.05), Vector2(k * 0.02 + 0.02, i * 0.05), Vector2(k * 0.02 + 0.02, i * 0.05 + 0.05), Vector2(k * 0.02, i * 0.05 + 0.05))

## Box with bevelled edges; taper scales the top (+Y) face.
func box(mat: Material, xf: Transform3D, size: Vector3, bev := 0.01, taper := Vector2.ONE) -> void:
	var s := _s(mat)
	var h := size * 0.5
	bev = minf(bev, minf(h.x, minf(h.y, h.z)) * 0.9)
	var layers := [[-h.y, bev], [-h.y + bev, 0.0], [h.y - bev, 0.0], [h.y, bev]]
	var rows := []
	for l in layers:
		var k: float = (l[0] + h.y) / size.y
		var hx: float = h.x * lerpf(1.0, taper.x, k) - l[1]
		var hz: float = h.z * lerpf(1.0, taper.y, k) - l[1]
		var b := bev * 0.8
		var ring := []
		for p in [Vector2(-hx + b, -hz), Vector2(hx - b, -hz), Vector2(hx, -hz + b), Vector2(hx, hz - b), Vector2(hx - b, hz), Vector2(-hx + b, hz), Vector2(-hx, hz - b), Vector2(-hx, -hz + b)]:
			ring.append(Vector3(p.x, l[0], p.y))
		rows.append(ring)
	for i in 3:
		for k in 8:
			grp += 1
			var a: Vector3 = rows[i][k]
			var b2: Vector3 = rows[i][(k + 1) % 8]
			var c: Vector3 = rows[i + 1][(k + 1) % 8]
			var d: Vector3 = rows[i + 1][k]
			var side := absf(a.z - b2.z) > absf(a.x - b2.x)
			var f := func(v: Vector3) -> Vector2: return Vector2(v.z if side else v.x, -v.y)
			_quad(s, xf * a, xf * b2, xf * c, xf * d, f.call(a), f.call(b2), f.call(c), f.call(d))
	for q in [[rows[0], true], [rows[3], false]]:
		grp += 1
		var r: Array = q[0]
		for k in range(1, 7):
			var tri := [r[0], r[k + 1], r[k]] if q[1] else [r[0], r[k], r[k + 1]]
			for v in tri:
				s.set_smooth_group(grp)
				s.set_uv(Vector2(v.x, v.z))
				s.add_vertex(xf * v)

## Double-edged blade up +Y. The edge runs along X.
func blade(mat: Material, y0: float, length: float, w: float, th: float, tip := 0.16, glow: Material = null) -> void:
	var s := _s(mat)
	var ys := [[y0, 1.0], [y0 + length * 0.45, 0.88], [y0 + length - tip, 0.78], [y0 + length, 0.02]]
	for i in 3:
		var r := []
		for q in [ys[i], ys[i + 1]]:
			var ww: float = w * 0.5 * q[1]
			var tt: float = th * 0.5 * q[1]
			r.append([Vector3(-ww, q[0], 0), Vector3(-ww * 0.55, q[0], -tt), Vector3(-ww * 0.16, q[0], -tt * 0.45), Vector3(ww * 0.16, q[0], -tt * 0.45), Vector3(ww * 0.55, q[0], -tt), Vector3(ww, q[0], 0),
				Vector3(ww * 0.55, q[0], tt), Vector3(ww * 0.16, q[0], tt * 0.45), Vector3(-ww * 0.16, q[0], tt * 0.45), Vector3(-ww * 0.55, q[0], tt)])
		for k in 10:
			grp += 1
			var a: Vector3 = r[0][k]
			var b: Vector3 = r[0][(k + 1) % 10]
			var c: Vector3 = r[1][(k + 1) % 10]
			var d: Vector3 = r[1][k]
			var tool := _s(glow) if glow and (k == 2 or k == 7) else s
			_quad(tool, a, b, c, d, Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y), Vector2(d.x, d.y))

func commit(parent: Node, shadow := true) -> MeshInstance3D:
	var m := ArrayMesh.new()
	for k in st:
		var s: SurfaceTool = st[k]
		s.generate_normals()
		s.generate_tangents()
		s.index()
		s.commit(m)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	st.clear()
	return mi

static func T(x := 0.0, y := 0.0, z := 0.0, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(rx), deg_to_rad(ry), deg_to_rad(rz))), Vector3(x, y, z))
