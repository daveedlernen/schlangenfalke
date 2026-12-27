from paths import *
import warm;from warm import *
def eyes(lx,ly,L,rx,ry,Rr):
    g=[r[:] for r in F]
    for y in range(5,9):
        for x in range(2,14):
            if g[y][x]=='#':g[y][x]='W'
    for X,Y,t in((lx,ly,L),(rx,ry,Rr)):
        for j,r in enumerate(t):
            for i,c in enumerate(r):
                if c=='#':g[Y+j][X+i]='#'
    return g
D6=['##.','###','###','###','###','##.'];D5=D6[1:-1];D5=['##.','###','###','###','##.']
if __name__=='__main__':
    C=[eyes(4,3,D6,11,3,D6),eyes(4,4,D5,11,3,D6),eyes(4,3,D6,10,3,D6)]
    row([(g,'ecedf0','bec1ca') for g in C],20,step=26).save(CHECK+'turns.png')
