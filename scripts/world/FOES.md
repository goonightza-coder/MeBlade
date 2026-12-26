# มอนสเตอร์และบอสชุดใหม่ทุกโลก

โมเดลอยู่ใน `assets/world/foes` ใช้โครงกระดูก สี และท่าของเกมเดิม (`People`, `Rig`, `Beast` แบบ wolf) ไม่ต้องเพิ่มท่าใหม่

| โลก | ปั้นใหม่ |
|---|---|
| station | `b_station` รถไฟเที่ยวสุดท้าย |
| tale | `b_tale` ราชินีกุหลาบดำ |
| forest | `wolf` หมาป่าเห็ดมอส, `b_forest` เจ้าป่าเขากวาง |
| ice | `icewolf` หมาป่าหนามน้ำแข็ง, `icebear` หมีเกราะธารน้ำแข็ง (ใหม่ แทน `frost`), `b_ice` จ้าวธารน้ำแข็ง |
| desert | `catstone` แมวหินเฝ้าเมือง (ใหม่), `b_desert` เทวรูปราชาผู้ล่มสลาย |
| sea | `seaguard` องครักษ์ม้าน้ำ (ใหม่), `b_sea` ราชันหอยสังข์ |
| castle | `stalker` เงาโลหิต, `witch` วิญญาณจอมเวท, `b_gate` ผู้เฝ้าประตูเหล็กไหม้, `b_lava` อสูรลาวา |

`b_grave`, `b_storm`, `b_raven`, `b_demon` ใช้โมเดลเดิมของเกม แต่ขยายให้ใหญ่ขึ้น (`TALLER` ใน `foes.gd`)

ต่อเข้าเกม: `git apply scripts/world/foes_src/foes.patch` แก้ `people.gd` 2 บรรทัด กับ `FOE` และ `DUN` ใน `skills.gd` (ชื่อ ความสูง รัศมี ระยะตี และท่าของบอส ice, desert, sea)
ถ้าไม่ใช้ patch เกมจะยังใช้ตัวเดิมทั้งหมด
รหัสของบอสเหมือนเดิม ของดรอปและเซฟจึงไม่กระทบ ค่าพลังและท่าปรับได้ตามใจ

ปั้นใหม่: `python3 scripts/world/foes_src/foes_world.py /tmp/fw` (ทำครบทุกตัวก่อนแปลงเสมอ) แล้ว `godot --headless --script res://scripts/world/foes_src/bake_world.gd -- /tmp/fw`
