# MeBlade: ดาบเหนือเมฆ

เกม open world แนวแอ็กชันอนิเมะบน Android ทำด้วย Godot 4.4.1 (renderer mobile, แนวนอน) เล่นออฟไลน์
ตั้งแต่รุ่น 0.7 repo นี้คือที่ทำงานหลักที่เดียว รวมทุกอย่างจาก repo MeWorld พร้อมประวัติทั้งหมด

**เกมดวลดาบเดิม (0.1 ถึง 0.6)** เก็บครบใน branch `duel` และ tag `0.1` ถึง `0.6` ของที่ยังไม่ได้ย้ายมาอยู่ใน `TODO.md`

## วิธีเล่น
- จอยซ้ายเดิน ลากกลางจอช้าๆ หมุนกล้อง ตวัดนิ้วเร็วๆ เพื่อฟัน ลากสองนิ้วเพื่อหลบ (ปิดได้ในตั้งค่า มีโหมดถนัดซ้าย)
- ปุ่ม: โจมตี หลบ สกิล 4 ช่อง ปุ่มประจำสาย (ยกโล่ ท่าสวน ชาร์จเวท ง้างดาบ) ไม้ตาย ร่างเทพ ขี่ดาบบิน
- ทีมสูงสุด 4 คน พาไปด้วยได้ 3 คน แตะรูปเพื่อสลับไปเล่นตัวนั้น สร้างตัวละครเองได้
- สกิล 47 แบบ สกิลติดตัว 8 แบบ ของเทพ 12 ชิ้น สกิลเทพ 18 แบบ ของสวมใส่ 7 ช่อง 5 เกรด ตีบวกถึง +15
- สกิลมาจากอาวุธ: เกรดธรรมดาให้ 1 ช่อง หายาก 2 ตำนานขึ้นไป 3 ช่อง ช่องที่เหลือเลือกจากสมุดสกิล (ช่องที่ 4 เลือกเองเสมอ) อาวุธของเซ็ตมีท่าเฉพาะที่เล่มอื่นไม่มี (52 ท่า)
- ออปชัน 1 ถึง 5 อย่างตามเกรด (14 ชนิด มีออปชันทองแรงขึ้นครึ่งเท่า) พลังพิเศษ 14 แบบ สุ่มออปชันใหม่ได้
- 18 เซ็ต ครบ 2 / 4 / 6 ชิ้นได้โบนัส ครบ 6 ท่าเฉพาะของอาวุธเปลี่ยนรูป และมีของลอยหลังตัว
- ผู้รับใช้ 9 ตัว เรียกหรือเก็บได้ตลอด ตามไปช่วยสู้เองด้วยสกิลตัวละ 2 ท่า ขี่ได้ทุกตัวทั้งวิ่งบนพื้นและบินขึ้นฟ้า ยิงและใช้สกิลจากบนหลังได้ มีสายใย 10 ขั้น หมาป่าได้ตั้งแต่แรก ตัวอื่นได้จากบอสประจำที่หรือทำสัญญาด้วยทอง
- ร่างเทพ: ใส่ของเทพแล้วกดเปลี่ยนร่างไปกลับได้ตลอด แม้ตอนบิน เพื่อนร่วมทีมใช้ร่างปกติ
- บิน: ใช้อาวุธหรือโล่เกรดหายากขึ้นไป หรือของเทพที่มีปีก
- ผู้พิทักษ์ 10 ตัวยืนเฝ้าระหว่างทางในดันเจี้ยน ล้มแล้วได้ของ แต่ไม่ล้มก็ผ่านได้
- ประตูมิติเปิดกลางเมือง ปราบมอนสเตอร์ 3 ระลอก แล้วเข้าดันเจี้ยน ทำลายผนึก ล้มบอส จบที่จอมมาร

## ไฟล์สำหรับ Play Store
push เข้า branch `store` แล้ว `.github/workflows/store.yml` จะสร้าง AAB ด้วย Godot รุ่นล่าสุด (Play บังคับ target API 36 และหน่วยความจำหน้า 16 KB ซึ่ง 4.4.1 ทำไม่ได้)
ต้องใส่กุญแจถาวรใน Secrets ก่อน ไฟล์ที่เซ็นด้วยกุญแจชั่วคราวห้ามส่งขึ้นร้าน ข้อความและภาพอยู่ใน `store/`

## สองรุ่น
| รุ่น | ไฟล์ | ต่างกันตรงไหน |
|---|---|---|
| ทดลอง | `MeBlade-x.y.apk` | เริ่มด้วยทอง 500,000 หิน 300 และมีหน้าแอดมิน |
| แจกจริง | `MeBlade-store-x.y.apk` | เริ่มด้วยทอง 3,000 หิน 20 ไม่มีหน้าแอดมิน (preset `Store`, feature `store`) |

## ใครดูแลส่วนไหน
| ส่วน | ผู้ดูแล |
|---|---|
| `scripts/world`, `shaders/world`, `assets/world` | แชท B (ฉาก) ส่งเป็น PR เข้า repo นี้ แชท A ไม่แก้ |
| ที่เหลือทั้งหมด รวม `project.godot`, `export_presets.cfg`, `.github` | แชท A (ตัวละคร ต่อสู้ หน้าจอ ระบบ) |

ถ้าฉากต้องการค่าใน `project.godot` หรือไฟล์ชนิดอื่นใน APK ให้เขียนบอกไว้ในคำอธิบายของ commit หรือ PR แล้วแชท A จะใส่ให้

## ฉากเข้าเกมอย่างไร
`scripts/core/place.gd` เป็นประตูเดียวระหว่างเกมกับฉาก ถ้าในโปรเจกต์มี `class_name World` จะใช้ฉากจริงทันที
ถ้ายังไม่มีจะใช้พื้นเรียบ `scripts/flat/flat.gd` ที่ตอบคำสั่งชุดเดียวกัน (รายการคำสั่งอยู่ใน WORLD.md ซึ่งมากับฉากของแชท B)

## โครง
- `scripts/main.gd` ต่อทุกส่วนเข้าด้วยกัน
- `scripts/core` ฉาก (place) นิ้ว (touch) คนเดิน (walker) กล้อง (eye)
- `scripts/body` คน 10 คน ชุด 4 สาย คู่ซ้อม และท่าทาง (`people.make`, `people.foe`)
- `scripts/play` กติกาต่อสู้ (battle) ตารางสกิล ศัตรู บอส ดันเจี้ยน (skills) เนื้อเรื่องและประตูมิติ (story) เลเวล ของ และเซฟ (profile) เพื่อนร่วมทีม (mate) บทสอน (lesson) และสิ่งที่ตาเห็นกับเสียง (show)
- `scripts/body/beast.gd`, `stray.gd` สัตว์ 4 ถึง 8 ขาและตัวลอย ขยับด้วยกติกา ไม่ใช่คลิป
- `scripts/fx`, `shaders/fx`, `shaders/people` เอฟเฟกต์และการลงสีตัวละคร
- `scripts/ui` หน้าจอตอนเล่น (hud) หน้าเมนู (pages) สีและกระดาษของหน้าเมนู (paper) หน้าทีม สร้างตัวละคร สมุดสกิล ตั้งค่า แอดมิน (folk) เวทีเล็กโชว์ตัว (booth) และเครื่องมือวาด (pen)
- `tools/art` ต้นฉบับและเครื่องมือทำไฟล์ใน `assets/people`, `assets/arms`, `assets/anim` ส่วน `monsters.py` ปั้นศัตรูและบอสทั้งหมดใน `assets/foes`
- `tools` ตัวทดสอบ ไม่ถูกใส่ใน APK

## อยากเพิ่มอะไร แก้ตรงไหน
| อยากเพิ่ม | แก้ที่ |
|---|---|
| ค่าสกิล ศัตรู ท่าบอส เลเวลดันเจี้ยน | `scripts/play/skills.gd` (เป็นตาราง) |
| ของสวมใส่ ราคา โอกาสตีบวก ค่าเริ่มต้น | `scripts/play/profile.gd` |
| ออปชัน พลังพิเศษ สกิลที่ติดมากับอาวุธ เซ็ตและโบนัส | `scripts/play/sets.gd` (เป็นตาราง) |
| หน้าตาของท่าเฉพาะอาวุธ | `scripts/fx/arms.gd` |
| อาวุธลอยได้ 14 แบบ: ลอยอยู่รอบตัวอย่างไร / ท่าพุ่งเป็นฝูงกับการลงเป้า | `scripts/fx/flock.gd` / `scripts/fx/swarm.gd` (แสงรอบคมคือ `shaders/fx/halo.gdshader`) |
| ชุดสำนัก 6 ชุดและอาวุธลอย: ปั้นใหม่ | `tools/art/wuxia/studio` (Blender แบบ `pip install bpy`: `robes.py` ชุด, `gamearms.py` อาวุธ) แล้วแปลงด้วย `bake_robes.gd` ลง `assets/robes` ผ้าลงสีใน `shaders/people/silk.gdshader` ไอคอนถ่ายด้วย `icons.tscn` เครื่องประดับ `jewels.py` ดูชุดด้วย `tools/view_robes.tscn` |
| ผู้รับใช้: ความเร็ว พร ราคา ที่มา (ตาราง) | `scripts/play/pets.gd` สกิล `sv_*` อยู่ใน `skills.gd` สมองและขาอยู่ใน `scripts/play/servant.gd` |
| ท่าเดิน วิ่ง บิน กัดของผู้รับใช้ / หน้าตาสกิล / หน้าเมนู | `scripts/body/pet.gd` / `scripts/fx/pets.gd` / `scripts/ui/beasts.gd` |
| โมเดลผู้รับใช้ | `tools/art/beasts` (`wolf_game.py` `tiger_game.py` `soul_game.py` `qilin_game.py` `pega_game.py` `lion_game.py` `bird_game.py` `drag_game.py` `lava_game.py` ใช้ Blender แบบ `pip install bpy` แก้โฟลเดอร์ปลายทางใน `herd.py` ก่อน) แล้ว `bake_beast.gd -- ไฟล์.bin ชื่อ` สีของแสงอยู่ใน `LIGHT` ของ `scripts/body/pet.gd` รูปหน้าและไอคอนจาก `tools/art/icons_pets.tscn` |
| โมเดลอาวุธ โล่ เกราะ ของลอยหลัง สัตว์แสงของเซ็ต | `tools/art/arms/make.py` สีอยู่ใน `colours.py` แล้วแปลงด้วย `bake.gd -- /tmp/meblade_art/sets sets` ไอคอนถ่ายด้วย `tools/art/icons_sets.tscn` |
| ลำดับเหตุการณ์ ของรางวัล | `scripts/play/story.gd` |
| ของเทพและร่างที่ได้ | `RELIC` ใน `scripts/play/skills.gd` ชิ้นส่วนอยู่ใน `assets/gods` ทำจาก `tools/art/gods.py` |
| ภาพตัวอย่างสกิล | รัน `res://tools/clips.tscn` ใหม่ ได้ `assets/clips` |
| หน้าตาคน สีผม สีตา | `WHO` ใน `scripts/body/people.gd` |
| ปั้นศัตรูหรือบอสใหม่ | `tools/art/monsters.py` แล้วแปลงด้วย `bake.gd` ตัวที่ปั้นมากับฉากและผู้พิทักษ์อยู่ใน `scripts/world/FOES.md` |

ปั้นโมเดลใหม่ (ต้นฉบับอยู่ใน `tools/art/src.tar.xz` ตัวปั้นชุดและอาวุธอยู่ใน `tools/art/forge` หัวและผมอยู่ใน `tools/art/heads`)
```
pip install numpy scipy scikit-image trimesh embreex meshoptimizer mapbox_earcut
python3 tools/art/monsters.py /tmp/foes          # ศัตรูและบอสทั้งหมด หรือใส่ชื่อต่อท้ายเพื่อทำบางตัว
godot --headless --script res://tools/art/bake.gd -- /tmp/foes
python3 tools/art/slim.py                        # คน ชุด อาวุธ ออกที่ /tmp/meblade_art/people
godot --headless --script res://tools/art/bake.gd -- /tmp/meblade_art/people
python3 tools/art/gods.py                        # ร่างเทพ ออกที่ /tmp/meblade_art/gods
godot --headless --script res://tools/art/bake.gd -- /tmp/meblade_art/gods gods
```
`bake.gd` เขียนรายชื่อทั้งชุดใหม่ทุกครั้ง จึงต้องให้โฟลเดอร์นั้นมีครบทุกตัวก่อนแปลง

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

`play.tscn` เล่นทั้งเกมผ่านการแตะ: หน้าเมนู ของ ต่อสู้ 4 สาย ขี่ดาบ มอนสเตอร์บุกเมือง บอส 12 ตัว ผู้พิทักษ์ 10 ตัว ดันเจี้ยนครบรอบ และเซฟ
เลือกบางส่วนด้วย `-- --only=raid` (look bag fight fly raid lords story book gods sets hold mates person lesson master keep) ถ้ามีจอใส่ `--only=count` เพื่อนับสามเหลี่ยมทุกแผนที่ หรือ `--shots=/tmp/x` เพื่อเก็บภาพ

## APK
ทุกครั้งที่ push เข้า `main` GitHub Actions จะทดสอบแล้วสร้าง APK (arm64) เก็บใน Artifacts
ถ้าข้อความ commit ขึ้นต้นด้วย `release` จะออกเป็น Release ตามเลขรุ่นใน `export_presets.cfg` ด้วย
ใช้กุญแจถาวรเมื่อตั้ง `KEYSTORE_BASE64` `KEY_ALIAS` `KEYSTORE_PASSWORD` ใน Secrets แล้ว ถ้ายังไม่ตั้งจะใช้กุญแจชั่วคราว ต้องลบรุ่นเก่าก่อนลงรุ่นใหม่

ฟอนต์ Kanit ใช้สิทธิ์ SIL OFL (`assets/fonts/Kanit_OFL.txt`)

ที่มาของชิ้นส่วน: หัวและผมดัดแปลงจากโมเดลตัวอย่าง VRoid (CC0) โครงร่างคนจาก MakeHuman (CC0) ท่าเคลื่อนไหวแปลงจาก Universal Animation Library 1 และ 2 โดย Quaternius (CC0) โครงร่างหมาป่า ม้า และกวางของผู้รับใช้ดัดแปลงจาก Ultimate Animated Animals โดย Quaternius (CC0) ชุด อาวุธ และเอฟเฟกต์ทำเอง
