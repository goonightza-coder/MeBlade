f = '/home/claude/meblade/tools/mock.gd'
s = open(f).read()


def r(a, b):
    global s
    assert a in s, a[:80]
    s = s.replace(a, b)


r('for q in [["มังกรหยก", "tank", 40], ["จิ้งจอกเพลิง", "swift", 890], ["ราตรีดารา", "mage", 1745], ["อัสนีบาต", "great", 2440]]:', 'for q in [["มังกรหยก", "tank"], ["จิ้งจอกเพลิง", "swift"], ["ราตรีดารา", "mage"], ["อัสนีบาต", "great"]]:')
r('sub("/tmp/bg_sets.png", r, Rect2(q[2], 96, 960, 960 * r.size.y / r.size.x))', 'sub("/tmp/set%d.png" % i, r, Rect2(0, 0, 1000, 1000 * r.size.y / r.size.x))')
r('draw_polygon(PackedVector2Array([r.position, r.position + Vector2(132, 0), r.position + Vector2(132, 140), r.position + Vector2(0, 140)]), PackedColorArray([Color(c, 0.05), Color(c, 0.0), Color(c, 0.12), Color(c, 0.34)]))', 'draw_polygon(PackedVector2Array([r.position, r.position + Vector2(W, 0), r.end, r.position + Vector2(0, 140)]), PackedColorArray([Color(c, 0.03), Color(c, 0.03), Color(c, 0.30), Color(c, 0.30)]))')
r('Rect2(r.position + Vector2(W / 2 - 52, 0), Vector2(104, 104))', 'Rect2(r.position + Vector2(W / 2 - 57, -5), Vector2(114, 114))')
r('r.position.y + 109), q[1], 18', 'r.position.y + 114), q[1], 18')
r('r.position.y + 130), q[2], 15', 'r.position.y + 133), q[2], 15')
r('สกิลทั้งหมด 56 แบบ', 'สกิลทั้งหมด 55 แบบ')
r('"ใส่ได้เมื่อ", 14', '"ใส่โล่ได้", 14')
r('"ถือดาบเดี่ยว"', '"เมื่อถือดาบ"')
r('["แหวน 2", "/tmp/ic_ring4.png", "r", 6]]', '["แหวน 2", "/tmp/ic_ring4.png", "r", 6, false]]')
r('b[i][0], b[i][1], b[i][2], b[i][3])', 'b[i][0], b[i][1], b[i][2], b[i][3], b[i].size() < 5)')
r('"ดาวหมุนรอบตัว กันกระสุน 1 ครั้ง", "กำไลดาราล้อม"]]', '"ดาวหมุนรอบตัว กันกระสุน 1 ครั้ง", "กำไลดาราล้อม"], ["/tmp/ic_ear1.png", "ลมหายใจหยก", "ฟื้นเลือด 1% ทุก 3 วินาที", "ต่างหูหยก"]]')
r('var r := Rect2(x, y + 30 + i * 50, W, 46)', 'var r := Rect2(x, y + 28 + i * 46, W, 43)')
r('Vector2(4, 0), Vector2(46, 46)', 'Vector2(4, 0), Vector2(43, 43)')
r('txt(r.position + Vector2(168, 29), q[2], 18)', 'txt(r.position + Vector2(190, 29), q[2], 18)')
r('z * 1.22', 'z * 1.62')
open(f, 'w').write(s)
