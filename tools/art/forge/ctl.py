import cairocffi as C, subprocess
from PIL import Image, ImageDraw, ImageFont
import glob,math
F=[p for p in glob.glob('/home/claude/realm/game/assets/**/*.ttf',recursive=True)]
ch=[p for p in F if 'honburi' in p][0]; tr=[p for p in F if 'rirong' in p][0]
P=[('cut_4','1 นิ้ว = ฟัน','ลากทางไหน ดาบฟันไปทางนั้น',(300,-150),1),('left_5','2 นิ้ว = พุ่งหลบ','ลากซ้าย ตัวละครพุ่งซ้าย',(-260,0),2),('right_5','2 นิ้ว = พุ่งหลบ','ลากขวา ตัวละครพุ่งขวา',(260,0),2)]
out=Image.new('RGB',(1280,3*720+24),(12,13,20))
for n,(f,a,b,v,k) in enumerate(P):
    s=C.ImageSurface.create_from_png('/tmp/tw_%s.png'%f); c=C.Context(s); L=math.hypot(*v)
    for (x,y) in [(640,330),(780,300)][:k]:
        ex,ey=x+v[0],y+v[1]; nx,ny=-v[1]/L*24,v[0]/L*24
        g=C.LinearGradient(x,y,ex,ey); g.add_color_stop_rgba(0,.45,.85,1,0); g.add_color_stop_rgba(1,.45,.85,1,.75)
        c.move_to(x,y); c.line_to(ex+nx,ey+ny); c.line_to(ex-nx,ey-ny); c.close_path(); c.set_source(g); c.fill()
        c.arc(ex,ey,30,0,7); c.set_source_rgba(1,1,1,.92); c.fill_preserve(); c.set_source_rgba(.1,.45,.8,1); c.set_line_width(6); c.stroke()
    s.write_to_png('/tmp/c.png'); im=Image.open('/tmp/c.png').convert('RGB'); d=ImageDraw.Draw(im,'RGBA')
    d.rectangle((0,112,470,258),fill=(12,13,20,215))
    d.text((30,118),a,font=ImageFont.truetype(ch,56),fill=(245,214,140)); d.text((32,200),b,font=ImageFont.truetype(tr,34),fill=(240,238,230))
    out.paste(im,(0,n*732))
out.save('/home/claude/out/MeBlade-ควบคุมด้วยนิ้ว.png'); out.resize((800,1365)).save('/tmp/kk.jpg')
