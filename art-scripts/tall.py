from paths import *
from relief import *
def side_tall(eye=SKIN['100'][1],top=3,fx=10):   # one more row of bone on top, facing left
    p=S(x0=-2,y0=-4,w=30,h=36);q=pr.prof(eye,fx=fx,top=top);p.put([[c or '.' for c in r] for r in q.g],q.x0,q.y0)
    for y,l,r in((-1,3,9),(0,1,11),(1,0,12),(2,0,12),(3,0,12)):
        for x in range(l,r+1):
            X=23-x
            if p.g[y+4][X+2]!='#':p.box(X,y,X,y,'W')
    return p
if __name__=='__main__':
    z=24;r=pr.strip([fr(PLAIN,'tall'),side_tall()],None,z=z,st=28,L=5);r=r.crop((0,0,r.width,46*z))
    r.save(MOCKUPS+'heimatlos-taller-head-front-side.png');r.save(CHECK+'turns.png');print(r.size)
