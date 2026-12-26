ห้องปั้นชุดสำนักและอาวุธลอย (Blender แบบ `pip install bpy cairocffi`) เส้นทางในไฟล์ชี้ไปที่ `/home/claude/art` และ `/home/claude/pet` แก้ก่อนใช้ที่เครื่องอื่น

- `gcc -O3 -march=native -shared -fPIC cloth.c -o cloth.so -lm` ตัวจำลองผ้า
- `python3 robes.py 1 sword,demon,lotus,phoenix,shadow,wander m,f` ชุด 6 สำนัก ชายและหญิง
- `python3 gamearms.py 1` อาวุธ 14 แบบ ทั้งเล่มที่ถือและเล่มเบาที่ลอย
- ออกที่ `/tmp/meblade_art/robes` แล้วรัน `godot --headless --script res://tools/art/wuxia/bake_robes.gd -- /tmp/meblade_art/robes`
