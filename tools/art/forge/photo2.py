import sys; from photo import shoot
L={'z':('tank_kaelg:0:0:192:Idle_Shield_Loop:0.4','0.0,1.45,8.4,0.0,1.32,0,20'),'a':('swift_lyrag:0:0:184:Sword_Idle:0.4','0.0,1.45,8.4,0.0,1.22,0,20'),'o':('great_dorng:0:0:172:Sword_Idle:0.4','-0.1,1.45,8.4,-0.1,1.28,0,20'),'n':('mage_ariag:0:0:178:Idle_Loop:0.4','-0.1,1.45,8.4,-0.1,1.28,0,20'),'x':('mage_ariax:0:0:178:Idle_Loop:0.4','-0.1,1.45,8.4,-0.1,1.28,0,20')}
for k in sys.argv[1:]:shoot('/tmp/god_%s.png'%k,*L[k],'1100x1000',('--studio=1','--exp=0.95'))
