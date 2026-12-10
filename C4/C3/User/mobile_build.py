from driver2 import *
W,H=NODE_W,NODE_H; RP=H+80; GUT=240
PW=PERSON
def positions():
    Fx=PW+220; Hx=Fx+W+GUT
    r=lambda k:(k-1)*RP
    pos={'account':(Fx,r(1)),'planPrep':(Fx,r(2)),'profile':(Fx,r(3)),'browser':(Fx,r(4)),'tracking':(Fx,r(5)),
         'apiClient':(Hx,r(1)),'sync':(Hx,r(2)),'localData':(Hx,r(3))}
    # person's right-middle anchor (R2) lines up with the middle feature row
    r2y=c4_shapes.anchor_grid('person',0,0,PW,PW)['R2']['p'][1]
    pos['enduser']=(0, r(3)+H/2-r2y)
    bx=Hx+W+70+200
    pos['api']=(bx,r(1)); pos['localDb']=(bx,r(3))
    return pos,Fx,Hx
POS,Fx,Hx=positions()
def spec(N):
    R=[]; lane=Fx+W+GUT/2
    def add(s,sa,t,ta,**kw): R.append((s,sa,t,ta,kw))
    add('enduser','TL','account','L2',via=lambda ps,pt:[(ps[0]-17,ps[1]-17),(ps[0]-17,pt[1])]); add('enduser','TR','planPrep','L2',via=lambda ps,pt:[(ps[0]+17,ps[1]-17),(ps[0]+17,pt[1])]); add('enduser','R2','profile','L2')
    add('enduser','B3','browser','L2'); add('enduser','B1','tracking','L2')
    add('account','R2','apiClient','L2')
    add('planPrep','R1','apiClient','L3',xmid=lane); add('planPrep','R3','localData','L1',xmid=lane)
    add('profile','R2','localData','L2')
    add('browser','R2','localData','B1'); add('tracking','R2','localData','B3')
    add('sync','T2','apiClient','B2'); add('sync','B2','localData','T2')
    add('apiClient','R2','api','L2'); add('localData','R2','localDb','L2')
    return R
if __name__=='__main__':
    build('mobile/c4_model.json','out/mobile',POS,spec,margins=(70,100,70,70))
