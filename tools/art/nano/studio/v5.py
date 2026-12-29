"""back to the sharp style: v2 body (original legs and arms) + sword, calmer wings, low camera. usage: v5.py <Q> full,head,back"""
import sys
import shard as H
from shard import *
import v2
def pose5(arm):
    pose_hero(arm)
    for s,g in S_:axis_turn(arm,'J_Bip_%s_UpperLeg'%s,(0,1,0),-g*3);axis_turn(arm,'J_Bip_%s_Foot'%s,(0,1,0),g*3)
    axis_turn(arm,'J_Bip_R_UpperArm',(0,1,0),6);axis_turn(arm,'J_Bip_L_UpperArm',(0,1,0),-12)
if __name__=='__main__':
    Q=float(sys.argv[1])
    for v in sys.argv[2].split(','):
        begin(Q);st,F=make('azure',pose5 if v!='back' else pose_plain,sword_=False)
        if v!='back':
            with part('sword'):
                c,a,f,p=grip(F,'R');d=unit(V3(-.55,-.38,-.74));crystal_sword(c,d,V3(.35,-1,.1),1.06)
                tube([c+d*.12+V3(0,-.03,0),c+d*.60+V3(0,-.035,0),c+d*1.08+V3(0,-.02,0)],[.010,.008,.001],'W')
        dim=MT['X'].copy();dim.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=.50
        for o in GR['wing']:
            try:
                for i,m in enumerate(o.data.materials):
                    if m==MT['X'] and v!='back':o.data.materials[i]=dim
            except (ReferenceError,AttributeError):pass
        wi,he=(1000,1300) if v!='head' else (1000,900)
        if v=='back':backdrop(st);lights(st);camera((0,0,1.08),(1.6,6,1.35),27.)
        else:
            place2(st)
            if v=='full':camera((0,0,1.06),(-.80,-5.6,.25),29.0)
            else:camera(tuple(F.hc+V3(0,0,-.07)),tuple(F.hc+V3(-.66,-2.1,-.18)),25.)
        out('v5',v,wi,he,Q)
