# มอนสเตอร์และบอสชุดใหม่สำหรับฉาก ice, desert, sea

โมเดลอยู่ใน `assets/world/foes` ใช้โครงกระดูก สี และท่าของเกมเดิม (`People`, `Rig`, `Beast` แบบ wolf) ไม่ต้องเพิ่มท่าใหม่

| ชื่อในโค้ด | ชื่อ | แทนตัวเดิม |
|---|---|---|
| `b_ice` | จ้าวธารน้ำแข็ง (ยักษ์ยืนสองขา สูงราว 6 เมตร) | ราชันธารน้ำแข็ง |
| `b_desert` | เทวรูปราชาผู้ล่มสลาย | ฟาโรห์สุริยคราส |
| `b_sea` | ราชันหอยสังข์ | จ้าวนครจมน้ำ |
| `icebear` | หมีเกราะธารน้ำแข็ง | ใหม่ ใช้แทน `frost` ใน ice |
| `catstone` | แมวหินเฝ้าเมือง | ใหม่ ใช้แทน `mummy` หนึ่งช่องใน desert |
| `seaguard` | องครักษ์ม้าน้ำ | ใหม่ |

ต่อเข้าเกม: `git apply scripts/world/foes_src/foes.patch` แก้ `people.gd` 2 บรรทัด กับ `FOE` และ `DUN` ใน `skills.gd`
ถ้าไม่ใช้ patch เกมจะยังใช้ตัวเดิมทั้งหมด
ชื่อ `b_ice`, `b_desert`, `b_sea` เหมือนเดิม ของดรอปและเซฟจึงไม่กระทบ ค่าพลังและท่าปรับได้ตามใจ

ปั้นใหม่: `python3 scripts/world/foes_src/foes_world.py /tmp/fw` แล้ว `godot --headless --script res://scripts/world/foes_src/bake_world.gd -- /tmp/fw`
