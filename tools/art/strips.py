"""Texture sheets for the phone: stacked layers, read as texture arrays."""
from PIL import Image
D='/home/claude/meblade/assets/tex/'
def strip(o,L,size,mode):
    im=Image.new(mode,(size[0],size[1]*len(L)))
    for i,n in enumerate(L):im.paste(Image.open('tex/%s.png'%n).convert(mode).resize(size,Image.LANCZOS) if mode=='RGB' else Image.merge('RGBA',[c.resize(size,Image.LANCZOS) for c in Image.open('tex/%s.png'%n).convert('RGBA').split()]),(0,i*size[1]))
    im.save(D+o+'.png')
    open(D+o+'.png.import','w').write('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="res://assets/tex/%s.png"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=%d\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=1\nslices/vertical=%d\n'%(o,0 if o=='head_a' else 1,len(L)))
strip('sheets',['steel','leather','cloth','mail','wood','vine','skin'],(512,512),'RGBA')
strip('strands',['hair','fur'],(512,512),'RGBA')
strip('head_a',['head_'+c for c in('tank','swift','mage','great')],(512,1024),'RGB')
strip('head_n',['head_%s_n'%c for c in('tank','swift','mage','great')],(512,1024),'RGB')
