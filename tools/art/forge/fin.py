from PIL import Image,ImageDraw,ImageFont
D='/home/claude/meblade/assets/fonts/';A=lambda s:ImageFont.truetype(D+'chonburi_Chonburi-Regular.ttf',s);B=lambda s:ImageFont.truetype(D+'trirong_Trirong-SemiBold.ttf',s)
TC={'c':(205,210,220),'r':(120,175,255),'l':(255,190,90)};TN={'c':'ธรรมดา','r':'หายาก','l':'ตำนาน'};INK=(9,9,14)
def t(d,xy,s,f,c,an='ma'):d.text(xy,s,font=f,fill=c,anchor=an,stroke_width=3,stroke_fill=INK)
def tile(n,w,h,keep=None):
    """the whole item inside w x h, the dark backdrop carried on to the edges"""
    import numpy as np
    i=Image.open('/tmp/i_%s.png'%n).convert('RGB');k=keep/i.height;i=i.resize((round(i.width*k),keep),Image.LANCZOS)
    if i.width>=w:x=(i.width-w)//2;i=i.crop((x,0,x+w,keep));a=np.array(i)
    else:
        a=np.array(i);p=w-i.width;from scipy.ndimage import median_filter;L=np.repeat(median_filter(a[:,:1],size=(141,1,1)),p//2,1);R=np.repeat(median_filter(a[:,-1:],size=(141,1,1)),p-p//2,1);a=np.concatenate([L,a,R],1)
    a=np.concatenate([a,np.full((h-a.shape[0],a.shape[1],3),INK,np.uint8)]);return Image.fromarray(a)
def card(im,x,y,w,h,n,tier,name,pw,lab=118):
    im.paste(tile(n,w,h,h-(lab-26 if not n.startswith(('ring','neck')) else (62 if lab<130 else 92))),(x,y));d=ImageDraw.Draw(im,'RGBA')
    for q in range(1,lab+30):d.line((x,y+h-q,x+w,y+h-q),fill=(*INK,int(205*min(1,(lab+30-q)/60))))
    d.rounded_rectangle((x+3,y+3,x+w-4,y+h-4),14,outline=(*TC[tier],150),width=3);t(d,(x+w//2,y+h-lab+2),name,A(34),TC[tier]);t(d,(x+w//2,y+h-lab+54),pw,B(27),(235,230,222));t(d,(x+w//2,y+16) if n.startswith('neck') else (x+22,y+16),TN[tier],B(25),TC[tier],'ma' if n.startswith('neck') else 'la')
O='/home/claude/out/MeBlade-ไอเทม-'
W=1680
S={'tank':('1-แทงค์','แทงค์',['ทหารยาม','อัศวินอรุณ','ผู้พิทักษ์ตะวัน'],[('sword',['ดาบทหารยาม','ดาบอรุณ','ดาบปีกตะวัน'],['พลังโจมตี +4%','พลังโจมตี +7%','พลังโจมตี +10% · ปัดป้องแล้วฟันมีแสง']),('shield',['โล่ไม้ขอบเหล็ก','โล่อรุณ','โล่ปีกตะวัน'],['ป้องกัน +4%','ป้องกัน +7%','ป้องกัน +10% · กันครบสะท้อนกลับ'])]),
'swift':('2-โจมตีเร็ว','โจมตีเร็ว',['นักสอดแนม','เงาราตรี','จันทราไร้เสียง'],[('dagger',['มีดสอดแนม','เขี้ยวราตรี','มีดจันทรา'],['คริติคอล +4%','คริติคอล +7%','คริติคอล +10% · พุ่งแล้วทิ้งเงา'])]),
'mage':('3-นักเวท','นักเวท',['ผู้ฝึกเวท','จอมเวทฟ้า','ผู้ครองเมฆา'],[('staff',['ไม้เท้ากิ่งโอ๊ก','ไม้เท้ากรงทอง','ไม้เท้าวงโคจร'],['ลดคูลดาวน์ 4%','ลดคูลดาวน์ 7%','ลดคูลดาวน์ 10% · เศษคริสตัลยิงเอง'])]),
'great':('4-ดาบใหญ่','ดาบใหญ่',['นักรบเร่ร่อน','หัวหน้าเผ่า','ราชันลาวา'],[('great',['ดาบเหล็กบิ่น','ดาบอักขระ','ดาบธารลาวา'],['พลังโจมตี +4%','พลังโจมตี +7%','พลังโจมตี +10% · ฟันหนักติดไฟ'])])}
for k,(fn,cl,sets,rows) in S.items():
    a=Image.open('/tmp/s_%s.png'%k).convert('RGB').resize((1680,1050),Image.LANCZOS)
    H=1050+16+len(rows)*(860 if len(rows)==1 else 820)+(len(rows)-1)*12;im=Image.new('RGB',(W,H),INK);im.paste(a,(0,0));d=ImageDraw.Draw(im,'RGBA');t(d,(36,24),'สาย'+cl,A(54),(245,214,140),'la')
    for i,b in enumerate('crl'):
        x={'tank':[363,840,1317],'swift':[363,840,1317],'mage':[363,840,1317],'great':[405,840,1275]}[k][i];t(d,(x,948),sets[i],A(38),TC[b]);t(d,(x,1002),TN[b],B(26),(225,222,218))
    y=1066
    for g,nm,pw in rows:
        h=860 if len(rows)==1 else 820
        for i,b in enumerate('crl'):card(im,i*564,y,552,h,g+'_'+b,b,nm[i],pw[i].split(' · ')[0] if ' · ' not in pw[i] else pw[i].split(' · ')[0],118 if ' · ' not in pw[i] else 158)
        for i,b in enumerate('crl'):
            if ' · ' in pw[i]:t(ImageDraw.Draw(im),(i*564+276,y+h-62),pw[i].split(' · ')[1],B(27),(255,214,140))
        y+=h+12
    im.save(O+fn+'.png')
def gridimg(fn,title,L,cols,w,h):
    r=(len(L)+cols-1)//cols;im=Image.new('RGB',(cols*(w+12)-12,110+r*(h+12)-12),INK);d=ImageDraw.Draw(im);t(d,(24,20),title,A(54),(245,214,140),'la')
    for i,(n,b,nm,pw) in enumerate(L):
        x,y=(i%cols)*(w+12),110+(i//cols)*(h+12);p=pw.split(' · ');card(im,x,y,w,h,n,b,nm,p[0],118 if len(p)==1 else 158)
        if len(p)>1:t(ImageDraw.Draw(im),(x+w//2,y+h-62),p[1],B(27),(255,214,140))
    im.save(O+fn+'.png')
gridimg('5-แหวน','แหวน ใส่ได้ 2 วง',[('ring1','c','ตราทหาร','พลังโจมตี +2%'),('ring2','c','เถาวัลย์เงิน','เลือด +2%'),('ring3','r','ทับทิมเพลิง','พลังโจมตี +3%'),('ring4','r','ไพลินเหมันต์','ลดคูลดาวน์ 3%'),('ring5','r','อสรพิษทอง','คริติคอล +3%'),('ring6','r','เสี้ยวจันทร์','ความเร็วเดิน +3%'),('ring7','l','ปีกพิทักษ์','ป้องกัน +4% · โดนตีแรง มีโล่แสง'),('ring8','l','เจ้าแห่งเมฆา','ลดคูลดาวน์ 4% · ไม้ตายเติมเร็วขึ้น')],2,834,700)
gridimg('6-สร้อย','สร้อยคอ ใส่ได้ 1 เส้น',[('neck1','c','เหรียญป้อมปราการ','ป้องกัน +2%'),('neck2','c','เขี้ยวหมาป่า','พลังโจมตี +2%'),('neck3','r','หยดน้ำไพลิน','เลือด +4%'),('neck4','r','สุริยัน','พลังโจมตี +4%'),('neck5','r','จันทร์เสี้ยว','คริติคอล +4%'),('neck6','l','หัวใจเมฆา','เลือด +5% · ล้มแล้วลุกทันที 1 ครั้ง')],2,834,1000)
import glob
f=sorted(glob.glob(O+'*'));ims=[Image.open(x).convert('RGB') for x in f];h=1500;ims=[i.resize((round(i.width*h/i.height),h)) for i in ims];o=Image.new('RGB',(sum(i.width for i in ims[:3])+20,2*h));x=0
for i in ims[:3]:o.paste(i,(x,0));x+=i.width
x=0
for i in ims[3:]:o.paste(i,(x,h));x+=i.width
o.save('/tmp/kk.jpg');print([ (Image.open(x).size) for x in f])
L=[('tank_r_hd_r_1','ดาบแทงค์'),('tank_r_hd_l_2','จับโล่ด้านหลัง'),('swift_l_hd_r_3','มีดโจมตีเร็ว'),('mage_r_hd_r_2','ไม้เท้านักเวท'),('great_l_hd_r_0','ดาบใหญ่จับสองมือ'),('great_l_hd_r_2','ดาบใหญ่ มุมข้าง')]
im=Image.new('RGB',(1680,3*834+24),INK)
for i,(n,s) in enumerate(L):
    q=Image.open('/tmp/hh_%s.png'%n).convert('RGB').resize((834,834),Image.LANCZOS);x,y=(i%2)*846,(i//2)*846;im.paste(q,(x,y));t(ImageDraw.Draw(im),(x+24,y+764),s,A(38),(245,214,140),'la')
im.save('/home/claude/out/MeBlade-มือจับอาวุธ.png')
