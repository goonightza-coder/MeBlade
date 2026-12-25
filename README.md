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
- `scripts/ui` หน้าจอ
- `tools` ตัวทดสอบ ไม่ถูกใส่ใน APK

## กติกา
- ตัวละครและศัตรูทุกตัวตั้ง `layers = 3`
- ทั้งจอไม่เกิน 400,000 สามเหลี่ยมต่อเฟรม ฉากพร้อมตัวละคร 1 ตัวไม่เกินราว 190,000
- ตัวละครและบอสออกแบบเอง ของที่นำมาใช้ต้องมีสิทธิ์ใช้ชัดเจน

## ทดสอบ
```
godot --headless --import
godot --headless --fixed-fps 30 res://tools/walk.tscn
```
ทดสอบเดิน หมุนกล้อง ชนกำแพง ผ่านประตู และตรวจว่าฉากมีคำสั่งครบตาม WORLD.md

## APK
ทุกครั้งที่ push เข้า `main` GitHub Actions จะทดสอบแล้วสร้าง APK (arm64) เก็บใน Artifacts
ถ้าข้อความ commit ขึ้นต้นด้วย `release` จะออกเป็น Release ตามเลขรุ่นใน `export_presets.cfg` ด้วย
ถ้ายังไม่ตั้ง `KEYSTORE_BASE64` ใน Secrets จะใช้กุญแจชั่วคราว ต้องลบรุ่นเก่าก่อนลงรุ่นใหม่

ฟอนต์ Kanit ใช้สิทธิ์ SIL OFL (`assets/fonts/Kanit_OFL.txt`)
