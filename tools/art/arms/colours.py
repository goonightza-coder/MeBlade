"""The colours of the twelve sets. Each: colour, metal, rim colour, rim strength, light, how bright. Colours as on a screen."""
def h(x):x=x.lstrip('#');return [int(x[i:i+2],16)/255 for i in(0,2,4)]
def lin(c):return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]
def row(base,met=0.,edge='#ffffff',wear=.6,glow=None,e=0.):
    b=lin(h(base));return [round(x,4) for x in [*b,met,*lin(h(edge)),wear,*(lin(h(glow)) if glow else [0,0,0]),e,*[x*.22 for x in b],0.]]
def mix(a,b,k):return '#'+''.join('%02x'%round(255*(x+(y-x)*k)) for x,y in zip(h(a),h(b)))
def pal(main,main2,trim,steel,edge,dark,glow,glow_core,bone='#e8dcc0',wrap=None,trimedge='#fff0c0',mainm=.35):
    return {'main':row(main,mainm,trimedge,.55),'main2':row(main2,mainm,trimedge,.55),'trim':row(trim,1.,trimedge,.9),'steel':row(steel,1.,'#ffffff',.8),'edge':row(edge,1.,'#ffffff',1.),'dark':row(dark,.5,trim,.5),
        'glow':row(mix(glow,glow_core,.45),0.,glow_core,0,glow,1.15),'glow2':row(mix(glow,'#000000',.2),0.,glow,0,glow,.7),'bone':row(bone,.05,'#ffffff',.35),'wrap':row(wrap or dark,0.,trim,.25)}
SET={
 'lion':pal('#e6d9c2','#a81c28','#e09a22','#a8b0c8','#fff3d2','#4a1420','#ff9a1e','#ffe9a0'),
 'moth':pal('#3a1f78','#7a3fd6','#5fd3e8','#8f88cc','#e8d8ff','#150c30','#d44bff','#ffc8ff',trimedge='#e8ffff'),
 'lotus':pal('#e2ecfa','#7fb8ec','#a9bfe0','#a8d2f4','#ffffff','#2c5d96','#3fc4ff','#e2fbff',trimedge='#ffffff'),
 'magma':pal('#2c2424','#4a2a24','#8a4a2c','#4a4446','#ffb070','#120c0c','#ff5a10','#ffd070',trimedge='#ffb67a',mainm=.6),
 'tort':pal('#123c34','#1f6a54','#c8a24a','#6f8c88','#d8fff0','#0a1c1a','#28ffa0','#c8ffe0'),
 'bird':pal('#d02a1a','#ff7a1c','#ffc23a','#f0b070','#fff6d8','#5a0c10','#ff6a10','#ffef9a',mainm=.2),
 'drag':pal('#1246a8','#2f8ce0','#e2b95a','#8fb4e8','#f0f8ff','#0a1c4c','#3aa8ff','#d8f4ff'),
 'tiger':pal('#dfe3ee','#8a94ac','#2a2a36','#98a2bc','#ffffff','#14141c','#8a6cff','#ece4ff',trimedge='#c8c0ff'),
 'zeus':pal('#f6f0e2','#2a56b8','#f4b83a','#b4c2e0','#ffffff','#1a2c66','#ffd23a','#fff6c0'),
 'ra':pal('#1c2a7a','#12a0a0','#f2a81c','#e8c070','#fff0b8','#14122a','#28e6d8','#d8fffa'),
 'odin':pal('#3a4a66','#7c8fae','#b8c4d8','#aebcd2','#ffffff','#161e30','#48d8ff','#dcfaff',trimedge='#ffffff',mainm=.7),
 'death':pal('#241a30','#4a2a66','#8a8478','#b8b2a0','#f0ffe4','#0c0812','#3cff6a','#d8ffd0',bone='#ded2b0',trimedge='#ffffff')}
