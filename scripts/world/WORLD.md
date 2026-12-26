# World: วิธีเรียกใช้จากฝั่งตัวละครและการต่อสู้ (แชท A)

สร้างครั้งเดียว `var w := World.new(); add_child(w)` แล้ว `w.load_map("metro")` รอ `map_ready`
ตัวละครและศัตรูทุกตัวตั้ง `layers = 3` เพื่อรับไฟส่องตัวละคร
กล้องต้องมองไกล `far = 1100` ไม่อย่างนั้นเมืองไกล ภูเขา และแสงเหนือจะหาย

## ทุกเฟรม
- `focus(pos, vel)` ตำแหน่งผู้เล่น (คน รถ และละอองในอากาศตามจุดนี้)
- `push(pos, r)` ดันออกจากกำแพงและรถ, `floor_at(x, y, z)` พื้นใต้เท้า, `ceiling()` เพดานบิน (ถ้าย้ายตัวเองไปที่ไกล ให้เรียก `focus` ก่อนหนึ่งครั้ง)
- `ray(from, to)` 0..1 สำหรับกล้องและกระสุน, `blocked(x, y, z, r)`, `hurts(pos)` ลาวา
- `exit_at(pos)` ชื่อแผนที่ที่ประตูตรงนี้พาไป หรือ "" แล้วเรียก `load_map(ชื่อ)` และวางตัวที่ `arrival()`

## แผนที่
metro (เมืองหลัก) | ดันเจี้ยน `World.DUNGEONS`: station, tale, forest, ice, desert, sea, castle | throne
ภายในอาคาร: guild, forge, dojo | vault (ห้องลับ มีในทุกดันเจี้ยน แยกหีบตามดันเจี้ยน) | ชื่อไทยอยู่ใน `World.NAMES`

## ประตูและเมือง
- ประตูกลับในดันเจี้ยนเปิดเองเมื่อโหลดเสร็จ ไม่ต้องเรียก `set_gate`
- `set_gate(true, "forest")` เปิด/ปิด, `gate_pos()` จุดที่มอนสเตอร์ออก, `targets()` จุดที่มอนสเตอร์บุก
- คนหนีและรถหายเองเมื่อประตูเปิด กลับมาเองเมื่อปิด
- `strike(pos, size)` ตอนมอนสเตอร์ทุบเมือง, `damage()` จุดที่ยังพัง, `mend()` หรือ `mend(i)` ซ่อม
- `hour`, `set_time(0..24)`, `clock_speed` (0 = หยุด), `time_text()`

## ดันเจี้ยน
- `camps(ชั้น)` กลุ่มศัตรู, `boss_pos(ชั้น)` จุดบอส
- station, tale, forest, ice, desert, sea: `roots()`, `root_alive(i)`, `break_root(i)`, signal `roots_cleared` แล้วม่านหน้าบอสเปิด
- castle: `open_floor(n)` หลังล้มบอสชั้นล่าง (n = 1-5), `spawn_at(n)`, `floor_of(y)`, `floor_count()`, `isles()`

## ของที่ค้นพบ
- `near_chest(pos)` -> i หรือ -1, `open_chest(i)` -> 0 ไม้ 1 เงิน 2 ทอง (-1 = เปิดแล้ว), signal `chest_opened(map_name, i, kind)`
- `near_warp(pos)`, `light_warp(i)`, `warps()[i].on`, `warp_to(i)` -> Transform3D
- บันทึกเกม: `found()` เก็บลงเซฟ, `load_found(d)` ก่อน `load_map`
- `spots()` ในอาคาร: [{pos, name}] เช่น "ตีบวกอาวุธ", "รับภารกิจ", "เรียนท่าดาบ"

## แผนที่ย่อ
`var m := WorldMinimap.new(); m.world = w` เรียก `m.show_at(pos, yaw ตัวละคร, yaw กล้อง)` ทุกเฟรม
`m.big = true` = แผนที่ใหญ่, จุดทั้งหมดจาก `marks()`

## เสียง
เพลงและเสียงบรรยากาศเปลี่ยนเอง ปรับที่ `w.sound.music_level`, `w.sound.noise_level` (0..1)
เล่นเพลงบอสที่ไหนก็ได้ด้วย `w.sound.scene("throne")` กลับด้วย `w.sound.scene(w.map_name)`

## แนวภาพ
แสงนุ่มของฉากอยู่ใน `shaders/world/soft.gdshaderinc` ใช้กับ shader ของตัวละครและศัตรูได้ด้วยบรรทัดเดียว
`#include "res://shaders/world/soft.gdshaderinc"` (ของเดิมที่ขอบเงาคมคือ `toon.gdshaderinc` ยังใช้ได้)
ทรงโค้งทั้งหมดสร้างด้วย `form.gd` + `form.gdshader`, ใบไม้ `foliage.gdshader`, ของที่ดันเจี้ยนกลางแจ้งใช้ร่วมกันอยู่ใน `map_fair.gd`

## แสงสี
ตารางทั้งหมดอยู่ต้นไฟล์ `world.gd`: `LIGHT` แดดและเงา, `SKY` ท้องฟ้า, `SUNS` ทิศแดด (ส่องเฉียงจากด้านหน้า), `TONE` โทนสีของแต่ละโลก, `DAY` เวลาในเมือง
เงาเมฆและขอบเรืองแสงเมื่อมองย้อนแดดอยู่ใน `soft.gdshaderinc`

## ระดับภาพและความเบา
`set_quality(0..2)` เบา กลาง สวย ตั้งความละเอียดของฉากให้เอง (`scaling_3d_scale` 0.70 / 0.80 / 1.0 จอที่เกิน 1080 เส้นนับเป็น 1080) ปุ่มและตัวหนังสือคมเท่าเดิม ฝั่งเกมไม่ต้องตั้ง `scaling_3d_scale` เอง
บนมือถือ ถ้าเฟรมตกต่อเนื่อง `world.gd` ลดความละเอียดฉากทีละ 0.08 (ไม่เกิน 0.16) และคืนให้เมื่อลื่นพอ ยึดตาม `Engine.max_fps` ปิดได้ด้วย `w.adapt = false`
ที่ลองแล้วไม่ใช้: เงา 1024 หรือกรองต่ำ (ขอบเป็นเม็ด), FSR (renderer mobile ไม่รองรับ), ปิด glow (ภาพเปลี่ยน)

`git apply scripts/world/lighter.patch` เพิ่มฝั่งเกม: หยุดวาดฉากเมื่อหน้าเมนูบังเต็มจอ และตัวเลือก 30/60 เฟรมในหน้าตั้งค่า

ทดสอบ: `godot --headless res://scripts/world/test/bot.tscn -- forest`
