# 23 new objects: 9 green, 7 yellow and 7 purple ones, from the front and from the side.
from paths import *
from accf import *
import accf
NEW={}
EXTRA.update({'X':'ecedf0','x':'bec1ca','S':'a3abc5'})
def grow(p):
    q=S(x0=-16,y0=-20,w=52,h=58)
    for j,r in enumerate(p.g):
        for i,c in enumerate(r):
            if c and c!='.':q.box(i+p.x0,j+p.y0,i+p.x0,j+p.y0,c)
    return q
def obj(k,noun,english,col,arm=17,tall=None):
    def add(c):NEW[k]=(noun,english,col,tall,arm,c.side,c.front);return c
    return add
def clear(p,left=True,right=True):   # takes the hands off the arms that hang down
    if left:p.box(2,23,3,25,'_')
    if right:p.box(14,23,15,25,'_')
def ahead(p):p.put(FORWARD,5,17);p.box(-1,20,2,22,'W');p.box(0,22,1,22,'s');p.box(3,21,6,22,'#')
def ring(p,t,col,x,y):p.put(art(t,col),x,y)
@obj('headband','das Stirnband','headband',DAS)
class _:
    def side(p,u):
        for y,a,b,c in((1,8,18,'5'),(2,7,19,'6'),(3,7,19,'5')):p.box(a,y+1-u,b,y+1-u,c)
    def front(p,u):
        for y,a,b,c in((0,4,13,'5'),(1,3,14,'6'),(2,2,15,'5')):p.box(a,y+1-u,b,y+1-u,c)
@obj('tiara','das Diadem','tiara',DAS,tall=False)
class _:
    def side(p,u):ring(p,'''
.oo......
.ooo.....
ooqo.o...
ooqooo.o.
ooooooooo
.oqqqqqqqq
''',DAS,7,-3-u)
    def front(p,u):ring(p,'''
.....oo.....
....oooo....
.o..oqqo..o.
.oo.oqqo.oo.
oooooooooooo
oqqqqqqqqqqo
''',DAS,3,-4-u)
@obj('bandage','das Pflaster','band-aid',DAS)
class _:
    def side(p,u):ring(p,'.oqqqo.\nooqqqoo\n.oqqqo.',DAS,12,2-u)
    def front(p,u):ring(p,'.oqqqo.\nooqqqoo\n.oqqqo.',DAS,7,1-u)
@obj('neckerchief','das Halstuch','neckerchief',DAS)
class _:
    def side(p,u):ring(p,'''
.ooooooooo...
oooooooooooq.
ooqooqoooo.qq
oooooooo...q.
.oqooo.......
..oo.........
''',DAS,6,13)
    def front(p,u):ring(p,'''
.oooooooooooo.
oooooooooooooo
.oqoooqoooqoo.
..oooooooooo..
...ooqooqoo...
.....oooo.....
......oo......
''',DAS,2,13)
@obj('bracelet','das Armband','bracelet',DAS)
class _:
    def side(p,u):ring(p,'ooooo\nqoqoq\nooooo',DAS,11,21)
    def front(p,u):ring(p,'oooo\nqoqo\noooo',DAS,13,20)
@obj('book','das Buch','book',DAS,NONE)
class _:
    def side(p,u):
        ahead(p);ring(p,'''
oooooooq
oooooooq
oqqqqqoq
oooooooq
ooqqqooq
oooooooq
oooooooq
XXXXXXXq
ooooooo.
''',DAS,-4,11)
    def front(p,u):
        clear(p);ring(p,'''
oooooqqooooo
oooooqqooooo
oooooqqoqqqo
oooooqqooooo
oooooqqooqoo
oooooqqooooo
oooooqqooooo
XXXXXqqXXXXX
ooooo..ooooo
''',DAS,3,14);p.box(2,20,4,22,'W');p.box(13,20,15,22,'W');p.box(13,22,15,22,'s')
@obj('phone','das Handy','phone',DAS,NONE)
class _:
    def side(p,u):ahead(p);ring(p,'''
ooooo
oqqqo
oqqqo
oqqqo
oqqqo
oqqqo
oqqqo
ooooo
''',DAS,-2,12);p.box(0,14,0,14,'X')
    def front(p,u):
        clear(p,False);ring(p,'''
ooooo
oqqoo
oqqoo
ooooo
ooooo
ooooo
ooooo
ooooo
''',DAS,7,14);p.box(7,21,10,23,'W');p.box(8,23,10,23,'s')
@obj('present','das Geschenk','present',DAS,NONE)
class _:
    BOX='''
..qq..qq..
.q..qq..q.
..qqqqqq..
oooooqqooooo
'''
    def side(p,u):
        ahead(p);ring(p,'''
..qqq.qqq..
..q..q..q..
...qqqqq...
ooooqqqoooo
ooooqqqoooo
ooooqqqoooo
qqqqqqqqqqq
ooooqqqoooo
ooooqqqoooo
ooooqqqoooo
''',DAS,-6,10)
    def front(p,u):
        clear(p);ring(p,'''
..qqq..qqq..
..q..qq..q..
....qqqq....
ooooooqqoooo
'''.replace('ooooooqqoooo','oooooqqooooo')+'oooooqqooooo\noooooqqooooo\nqqqqqqqqqqqq\noooooqqooooo\noooooqqooooo\noooooqqooooo',DAS,3,14);p.box(2,21,4,23,'W');p.box(13,21,15,23,'W');p.box(13,23,15,23,'s')
@obj('skateboard','das Skateboard','skateboard',DAS,14)
class _:
    def side(p,u):
        ring(p,'''
oo..................oo
.oooooooooooooooooooo.
...qqqqqqqqqqqqqqqq...
...qq............qq...
''',DAS,1,20);p.box(11,17,15,19,'#');p.box(12,20,14,23,'W');p.box(14,22,14,23,'s');p.box(12,23,14,23,'s')
    def front(p,u):
        p.box(14,25,15,25,'_');ring(p,'''
..oo..
.oooo.
.oooo.
.oooo.
qoooo.
qoooo.
.oqqo.
.oooo.
.oooo.
.oqqo.
.oooo.
.oooo.
.oooo.
qoooo.
qoooo.
.oooo.
..oo..
''',DAS,15,15);held(p,23,17)
@obj('earrings','die Ohrringe','earrings',PLU,tall=False)
class _:
    H='.oo.\no..o\nq..o\n.qo.'
    def side(p,u):ring(p,_E.H,PLU,14,10)
    def front(p,u):ring(p,_E.H,PLU,0,9);ring(p,_E.H,PLU,14,9)
_E=_
@obj('earmuffs','die Ohrenschützer','earmuffs',PLU)
class _:
    def side(p,u):ring(p,'''
..ooo..
..ooo..
...o...
...o...
...o...
..ooo..
.ooooo.
ooqoooo
ooooqoo
ooqoooo
.ooooo.
..ooo..
''',PLU,13,-u)
    def front(p,u):ring(p,'''
......oooooooooo......
....ooo........ooo....
...oo............oo...
...o..............o...
...o..............o...
..ooo............ooo..
.ooooo..........ooooo.
oooqoo..........ooqooo
oqoooo..........ooooqo
oooqoo..........ooqooo
.ooooo..........ooooo.
..ooo............ooo..
''',PLU,-2,-1-u)
@obj('suspenders','die Hosenträger','suspenders',PLU)
class _:
    def side(p,u):
        p.box(9,14,10,22,'p');p.box(16,15,17,22,'p');p.box(9,23,10,24,'u');p.box(16,23,17,24,'u')
    def front(p,u):
        for x in(5,11):p.box(x,14,x+1,22,'p');p.box(x,23,x+1,24,'u')
CR='''
oooo
o..o
o..o
o..o
o..o
o..o
oqqo
o..o
o..o
o..o
.oo.
.oo.
.oo.
.oo.
.oo.
.qq.
'''
@obj('crutches','die Krücken','crutches',PLU,NONE)
class _:
    def side(p,u):
        ring(p,CR,PLU,3,16);p.box(8,17,8,23,'#');p.box(7,20,8,21,'#');p.box(4,21,6,23,'W');p.box(4,23,6,23,'s')
        ring(p,CR,PLU,11,16);p.box(11,21,14,23,'W');p.box(12,23,14,23,'s')
        for x in(10,15):p.box(x,17,x,22,'k')
    def front(p,u):
        clear(p)
        for x in(-3,17):ring(p,CR,PLU,x,16)
        p.box(0,19,2,20,'#');p.box(15,19,17,20,'#');p.box(-2,21,1,23,'W');p.box(16,21,19,23,'W');p.box(17,23,19,23,'s')
@obj('roller_skates','die Rollschuhe','roller skates',PLU)
class _:
    B='.oooo\n.oooo\n.oqqo\nooooo\nqqqqq\noo.oo'
    def side(p,u):p.box(6,26,18,31,'_');p.box(9,26,17,26,'#');p.box(8,24,17,25,'#');p.put(ARM,11,17);p.box(13,27,13,27,'_');ring(p,_R.B,PLU,7,27);ring(p,_R.B,PLU,13,27)
    def front(p,u):
        p.box(2,27,15,33,'_');p.box(4,27,7,27,'#');p.box(10,27,13,27,'#')
        ring(p,_R.B,PLU,3,27);ring(p,'oooo.\noooo.\noqqo.\nooooo\nqqqqq\noo.oo',PLU,10,27)
_R=_
BAL='''
..ooooo..
.ooooooo.
ooqqooooo
oqqoooooo
oqooooooo
ooooooooo
ooooooooo
.ooooooo.
.ooooooo.
..ooooo..
...ooo...
....q....
'''.strip('\n').split('\n')
def bunch(p,at,hand):   # the first one is at the back; where one covers another, there's a darker edge
    import math
    for x,y in at:
        a,b=x+4,y+12;n=hand[1]-b
        for k in range(n+1):p.box(round(a+(hand[0]-a)*k/n),b+k,round(a+(hand[0]-a)*k/n),b+k,'s')
    for x,y in at:
        for j,r in enumerate(BAL):
            for i,c in enumerate(r):
                if c=='.':continue
                for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
                    X,Y=x+i+dx,y+j+dy
                    if p.g[Y-p.y0][X-p.x0] in('p','u'):p.box(X,Y,X,Y,'u')
        ring(p,'\n'.join(BAL),PLU,x,y)
@obj('balloons','die Luftballons','balloons',PLU,NONE)
class _:
    def side(p,u):bunch(p,[(-1,-15),(-10,-11),(-5,-8)],(0,20));ahead(p)
    def front(p,u):p.box(14,25,15,25,'_');bunch(p,[(11,-17),(21,-13),(16,-9)],(16,23));held(p,23,16)
def bouquet(p,x,y):   # three tulips with leaves, and their stems come together in the hand
    for k in range(6):p.box(x+2+k*5//6,y+8+k,x+2+k*5//6,y+8+k,'u');p.box(x+12-k*5//6,y+8+k,x+12-k*5//6,y+8+k,'u')
    p.box(x+7,y+5,x+7,y+14,'u')
    for a,b in((0,3),(10,3),(5,0)):ring(p,'.ooo.\nooooo\nooqoo\nooooo\n.ooo.',PLU,x+a,y+b)
    p.box(x+5,y+8,x+5,y+10,'u');p.box(x+9,y+8,x+9,y+10,'u')
@obj('flowers','die Blumen','flowers',PLU,NONE)
class _:
    def side(p,u):ahead(p);bouquet(p,-8,7);p.box(-1,20,2,22,'W');p.box(0,22,1,22,'s')
    def front(p,u):clear(p);bouquet(p,1,12);p.box(5,24,7,25,'W');p.box(9,24,11,25,'W');p.box(10,25,11,25,'s');p.box(6,24,10,24,'W')
@obj('gum','der/das Kaugummi','chewing gum',TWO)
class _:
    def side(p,u):ring(p,'''
..oooo..
.oooooo.
ooXooooo
oXoooooo
oooooooo
oooooooq
.oooooq.
..oqqq..
''',TWO,-2,8)
    def front(p,u):ring(p,'''
..oooo..
.oooooo.
ooXooooo
oXoooooo
oooooooo
oooooooq
.oooooq.
..oqqq..
''',TWO,5,10)
@obj('cigarillo','der/die/das Zigarillo','cigarillo',TWO)
class _:
    def side(p,u):
        ring(p,'xqooooo\nXqooooo',TWO,0,12)
        for x,y in((-1,10),(-1,9),(0,8),(0,7),(-1,6),(-1,5)):p.box(x,y,x,y,'S')
    def front(p,u):
        ring(p,'oo.....\noooo...\n..oooqX\n....oqx',TWO,10,12)
        for x,y in((17,12),(17,11),(18,10),(18,9),(17,8),(17,7)):p.box(x,y,x,y,'S')
SC='''
...oo...
..oooo..
...oo...
..oooo..
.ooqqoo.
ooqqqqoo
ooqqqqoo
.ooqqoo.
..oooo..
...qq...
..oooo..
...oo...
...oo...
...oo...
...oo...
...oo...
...oo...
...oo...
...oo...
...oo...
...oo...
..qooq..
...qq...
'''
@obj('scepter','das/der Zepter','scepter',TWO,NONE)
class _:
    def side(p,u):p.put(FORWARD,5,17);ring(p,SC,TWO,-4,6);p.box(-2,20,2,22,'W');p.box(-1,22,1,22,'s');p.box(3,21,6,22,'#')
    def front(p,u):p.box(14,25,15,25,'_');ring(p,SC,TWO,14,9);held(p,23,18)
def up(side,u):   # a customer with one arm up, like the one with the gloves, without them
    q=(sfigure if side else ffigure)('gloves',bool(u));return recolor(grow(q),{'p':'W','u':'s','w':'W','t':'s'})
def rope(p,x,top,hand):   # the loop turns over the head, and the rope goes down to the hand
    pts=[(i,0) for i in range(7,17)]+[(i,1) for i in(4,5,6,17,18,19)]+[(i,2) for i in(2,3,20,21)]+[(1,3),(22,3)]+[(i,4) for i in(2,3,20,21)]+[(i,5) for i in(4,5,6,17,18,19)]+[(i,6) for i in range(7,17)]
    for i,j in pts:p.box(x+i,top+j,x+i,top+j,'v' if (i+j)%4 else 'V')
    for k in range(top+7,hand[1]+1):p.box(hand[0],k,hand[0],k,'v' if k%3 else 'V')
@obj('lasso','das/der Lasso','lasso',TWO,NONE)
class _:
    def side(p,u):p.g=up(True,u).g;rope(p,-7,-12,(3,3))
    def front(p,u):p.g=up(False,u).g;rope(p,2,-12,(19,3))
HE='oo.oo\nooooo\nooooo\n.ooo.\n..o..'
@obj('tattoo','das/der Tattoo','tattoo',TWO)
class _:
    def side(p,u):ring(p,HE,TWO,13,3-u)
    def front(p,u):ring(p,'oo.oo\nooooo\n.ooo.\n..o..',TWO,6,-u)
CO='''
..qq..
..oo..
..oo..
..oo..
.oooo.
oooooo
oooooo
XXXXXX
XqXqqX
XXXXXX
oooooo
oooooo
qqqqqq
'''
@obj('cola','das/die Cola','cola',TWO,NONE)
class _:
    def side(p,u):ahead(p);ring(p,CO,TWO,-3,8);p.box(-1,20,2,22,'W');p.box(0,22,1,22,'s')
    def front(p,u):clear(p,False);ring(p,CO,TWO,7,13);p.box(5,23,9,25,'W');p.box(6,25,9,25,'s')
KE='''
..ooooo..
.oqooooo.
ooooooqoo
oooqoooo.
ooooooo..
oqoooqoo.
ooooooooo
.ooqoooo.
..ooooo..
'''
@obj('cookie','der/das Keks','cookie',TWO,NONE)
class _:
    def side(p,u):ahead(p);ring(p,KE,TWO,-4,11);p.box(-1,19,2,22,'W');p.box(0,22,1,22,'s')
    def front(p,u):clear(p,False);ring(p,KE,TWO,5,13);p.box(7,20,10,22,'W');p.box(8,22,10,22,'s')
def recolor(p,names,z=0):
    for r in p.g:
        for i,c in enumerate(r):r[i]=names.get(c,c)
    return p
def nfront(k,tall):
    noun,en,col,t,arm,s_,f_=NEW[k];tall=t if t is not None else tall
    p=grow(fbase(tall));f_(p,int(tall));return recolor(p,{'W':'w','s':'t'})
def nside(k,tall):
    noun,en,col,t,arm,s_,f_=NEW[k];tall=t if t is not None else tall
    p=base(E1 if tall else E5,tall)
    if arm!=NONE:p.put(ARM,11,arm)
    p=grow(p);s_(p,int(tall));return own(p)
def boardn(names,cols,cw,ch,z,seed,at):
    for k in names:CASES[k]=NEW[k][:2]
    return board(names,lambda k,t:[nfront(k,t),flip(nside(k,t))],cols,cw,ch,z,seed,at)
if __name__=='__main__':
    N=list(NEW);assert len(N)==23,len(N)
    im=boardn(N,5,72,69,7,11,[9,36]);im.save(MOCKUPS+'new23.png');print(im.size)
