"""coats for the phone: bin/o_?_coat_* -> mid, with their own rows in the material table"""
import sys,json,opt,opt2
pal=json.load(open('/tmp/bk/pal.json'));opt.ROW[:]=pal['stuff'];opt.SMALL[:]=pal['small'];opt.HAIR[:]=pal['hair']
def cl(c,sc=9.,**k):return ['cloth',c,0.,.85,sc,{'nk':.25,'grime':.25,'wear':0.,'pit':.10,'sheen':0.,'deep':[x*.45 for x in c],**k}]
def le(c,**k):return ['leather',c,0.,.55,9.,{'nk':.35,'grime':.3,'wear':.0,'pit':.12,'deep':[x*.4 for x in c],**k}]
def me(c,**k):return ['steel',c,1.,.32,1.4,{'nk':.3,'grime':.25,'wear':.75,'pit':.1,'edge':[min(1,x*1.5+.15) for x in c],'deep':[x*.3 for x in c],**k}]
def gl(c,e):return ['steel',c,0.,.5,1.,{'nk':0.,'grime':0.,'wear':0.,'pit':0.,'glow':c,'glow_e':e,'deep':c}]
def look(coat,coat2,lining,trim,plate,shirt=(.17,.17,.20),pants=(.085,.085,.11),line=None):
    L=lambda c:list(c);return {'coat':cl(L(coat)),'coat2':cl(L(coat2)),'lining':cl(L(lining)),'white':cl([.80,.81,.88]),'shirt':cl(L(shirt),14.),'pants':cl(L(pants),14.),'glove':le([.075,.070,.085]),'boot':le([.085,.080,.10]),'sole':le([.030,.028,.035]),'strap':le([.115,.100,.110]),'leather2':le([.115,.100,.110]),'metal':me([.72,.74,.82]),'steel':me([.72,.74,.82]),'trim':me(L(trim)),'plate':me(L(plate)),'line':gl(L(line or trim),2.2)}
opt.PAL.update({'coat_tank':look((.062,.070,.115),(.110,.125,.215),(.09,.20,.60),(.62,.68,.86),(.20,.24,.38),shirt=(.60,.62,.70),pants=(.050,.050,.070)),
 'coat_swift':look((.070,.060,.100),(.120,.100,.165),(.40,.12,.62),(.62,.32,.94),(.24,.20,.34),shirt=(.24,.23,.30),pants=(.045,.042,.060)),
 'coat_mage':look((.060,.075,.180),(.110,.130,.290),(.70,.72,.84),(.36,.70,1.0),(.40,.46,.66),shirt=(.10,.11,.19),pants=(.050,.052,.080),line=(.30,.62,1.0)),
 'coat_great':look((.085,.058,.068),(.150,.100,.112),(.58,.050,.080),(.84,.26,.18),(.30,.22,.24),shirt=(.115,.090,.10),pants=(.055,.045,.050))})
if __name__=='__main__':
    for s in 'mf':
        for k in('tank','swift','mage','great'):opt2.rigged('o_%s_coat_%s'%(s,k),'coat_'+k,(19000,9000,4200,1800),strip=False)
    print('rows',len(opt.ROW));json.dump({'stuff':opt.ROW,'small':opt.SMALL,'hair':opt.HAIR},open('mid/pal.json','w'))
