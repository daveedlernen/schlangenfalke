from paths import *
from sets import *
from turns import tone
def fr(eye,head=None):
    p=S(x0=-2,y0=-4,w=28,h=36).put(front(FULL['100'][1],FULL['100'][1],3).g,0,0)
    if head=='tall':p.put('''
......WWWWWW......
....WWWWWWWWWW....
...WWWWWWWWWWWW...
..WWWWWWWWWWWWWW..
''',0,-1)
    if head=='big':p.put('''
.....WWWWWWWW.....
...WWWWWWWWWWWW...
..WWWWWWWWWWWWWW..
.WWWWWWWWWWWWWWWW.
.WWWWWWWWWWWWWWWW.
.WWWWWWWWWWWWWWWs.
.WWWWWWWWWWWWWWWs.
..WWWWWWWWWWWWWs..
''',0,-1)
    for x in(4,10):p.put(eye,x,3)
    return p
PLAIN=['.##.','####','####','####','####','.##.']
GLINT=['.##.','#W##','#W##','####','####','.##.']
SOFT =['.##.','####','###g','###g','##gg','.gg.']
BOTH =['.##.','#W##','####','###g','##gg','.gg.']
C=[('100 now',PLAIN,None),('taller head',PLAIN,'tall'),('taller and wider',PLAIN,'big'),('glint',GLINT,None),('lighter edge',SOFT,None)]
def show(C,z=13,st=27,L=5,g='414968'):
    im=pr.strip([fr(e,h) for _,e,h in C],None,z=z,st=st,L=L,extra={'g':g});d=ImageDraw.Draw(im)
    for i,(n,_,_) in enumerate(C):d.text(((L-1+st*i+9)*z,50*z),n,font=ImageFont.truetype(pr.FONT,int(z*2.8)),fill='#ecedf0',anchor='mm')
    return im
if __name__=='__main__':r=show(C,z=15);r.save(MOCKUPS+'heimatlos-100-more-white.png');r.save(CHECK+'turns.png');print(r.size)
