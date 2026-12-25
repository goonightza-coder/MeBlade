# MeWorld

เกม open world แนวแอ็กชันอนิเมะบน Android ทำด้วย Godot 4.4.1 (renderer mobile, แนวนอน)

## ใครดูแลส่วนไหน
| ส่วน | ผู้ดูแล |
|---|---|
| `scripts/world`, `shaders/world`, `assets/world` | แชท B (ฉาก) แชท A ไม่แก้ |
| ที่เหลือทั้งหมด รวม `project.godot`, `export_presets.cfg`, `.github` | แชท A (ตัวละคร ต่อสู้ หน้าจอ ระบบ) |

ถ้าฉากต้องการค่าใน `project.godot` หรือไฟล์ชนิดอื่นใน APK ให้เขียนบอกไว้ในคำอธิบายของ commit หรือ PR แล้วแชท A จะใส่ให้

## ฉากเข้าเกมอย่างไร
`scripts/core/place.gd` เป็นประตูเดียวระหว่างเกมกับฉาก ถ้าในโปรเจกต์มี `class_name World` จะใช้ฉากจริงทันที
ถ้ายังไม่มีจะใช้พื้นเรียบ `scripts/flat/flat.gd` ที่ตอบคำสั่งชุดเดียวกัน (รายการคำสั่งอยู่ใน WORLD.md ซึ่งมากับฉากของแชท B)

## โครง
- `scripts/main.gd` ต่อทุกส่วนเข้าด้วยกัน
- `scripts/core` ฉาก (place) นิ้ว (touch) คนเดิน (walker) กล้อง (eye)
- `scripts/body` คน 10 คน ชุด 4 สาย คู่ซ้อม และท่าทาง (`people.make`, `people.foe`)
- `scripts/play` กติกาต่อสู้ (battle) ตารางสกิล ศัตรู บอส ดันเจี้ยน (skills) เนื้อเรื่องและประตูมิติ (story) เลเวล ของ และเซฟ (profile) และสิ่งที่ตาเห็นกับเสียง (show)
- `scripts/body/beast.gd`, `stray.gd` สัตว์ 4 ถึง 8 ขาและตัวลอย ขยับด้วยกติกา ไม่ใช่คลิป
- `scripts/fx`, `shaders/fx`, `shaders/people` เอฟเฟกต์และการลงสีตัวละคร
- `scripts/ui` หน้าจอตอนเล่น (hud) หน้าเมนู (pages) และเครื่องมือวาด (pen)
- `tools/art` เครื่องมือทำไฟล์ใน `assets/people`, `assets/arms`, `assets/anim` ส่วน `monsters.py` ปั้นศัตรูและบอสทั้งหมดใน `assets/foes`
- `tools` ตัวทดสอบ ไม่ถูกใส่ใน APK

## กติกา
- ตัวละครและศัตรูทุกตัวตั้ง `layers = 3`
- ทั้งจอไม่เกิน 400,000 สามเหลี่ยมต่อเฟรม ฉากพร้อมตัวละคร 1 ตัวไม่เกินราว 190,000
- ตัวละครและบอสออกแบบเอง ของที่นำมาใช้ต้องมีสิทธิ์ใช้ชัดเจน

## ทดสอบ
```
godot --headless --import
godot --headless --fixed-fps 30 res://tools/walk.tscn
godot --headless --fixed-fps 30 res://tools/play.tscn
```
ทดสอบเดิน หมุนกล้อง ชนกำแพง ผ่านประตู และตรวจว่าฉากมีคำสั่งครบตาม WORLD.md

`play.tscn` เล่นทั้งเกมผ่านการแตะ: หน้าเมนู ของ ต่อสู้ 4 สาย ขี่ดาบ มอนสเตอร์บุกเมือง บอส 12 ตัว ดันเจี้ยนครบรอบ และเซฟ
เลือกบางส่วนด้วย `-- --only=raid` (look bag fight fly raid lords story keep) ถ้ามีจอใส่ `--only=count` เพื่อนับสามเหลี่ยมทุกแผนที่ หรือ `--shots=/tmp/x` เพื่อเก็บภาพ

## APK
ทุกครั้งที่ push เข้า `main` GitHub Actions จะทดสอบแล้วสร้าง APK (arm64) เก็บใน Artifacts
ถ้าข้อความ commit ขึ้นต้นด้วย `release` จะออกเป็น Release ตามเลขรุ่นใน `export_presets.cfg` ด้วย
ถ้ายังไม่ตั้ง `KEYSTORE_BASE64` ใน Secrets จะใช้กุญแจชั่วคราว ต้องลบรุ่นเก่าก่อนลงรุ่นใหม่

ฟอนต์ Kanit ใช้สิทธิ์ SIL OFL (`assets/fonts/Kanit_OFL.txt`)

ที่มาของชิ้นส่วน: หัวและผมดัดแปลงจากโมเดลตัวอย่าง VRoid (CC0) ท่าเคลื่อนไหวแปลงจาก Universal Animation Library 1 และ 2 โดย Quaternius (CC0) ชุด อาวุธ และเอฟเฟกต์ทำเอง
