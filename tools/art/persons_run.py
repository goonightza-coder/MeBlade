import sys,json;sys.path.insert(0,'/home/claude/realm')
import opt,opt2
pal=json.load(open('mid/pal.json'));opt.ROW[:]=[r for r in pal['stuff'] if len(r)==28];opt.SMALL[:]=pal['small'];opt.HAIR[:]=pal['hair']
for p in (sys.argv[1:] or opt2.PEOPLE):opt2.person(p)
print(len(opt.ROW),len(opt.SMALL),len(opt.HAIR));json.dump({'stuff':opt.ROW,'small':opt.SMALL,'hair':opt.HAIR},open('mid/pal.json','w'))
