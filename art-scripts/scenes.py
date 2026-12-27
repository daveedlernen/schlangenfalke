# Mockups of the other scenes of the game in the new art, 96x64 each.
from paths import *
import io,contextlib,sys
with contextlib.redirect_stdout(io.StringIO()):
    from accn import *
    import accf
    from kit import *
    from accf import *
from PIL import Image,ImageDraw,ImageFont
CO={**P,**BGc,'W':'ecedf0','s':'bec1ca','X':'ecedf0','x':'bec1ca','L':'c9cede','#':'0c0f1a','k':'252a3d','K':'383d51','R':'e82630','r':'a4142c',
    '1':'003153','2':'2c5f88','3':'960018','4':'5f0a1c','5':'00663a','6':'003d23','p':'d6910d','u':'95610b','v':'620654','V':'3a0333','w':'f0e7d0','t':'c3b8a0'}
def G():return S(x0=0,y0=0,w=96,h=64)
def room(g=None):
    g=g or G();g.box(0,0,95,2,'B').box(0,3,95,36,'C').box(0,37,95,39,'B').box(0,40,95,40,'A').box(0,41,95,63,'B')
    for x in range(1,96,2):g.box(x,2,x,2,'C')
    return g
def render(g,z=10,colors=None):
    c={**CO,**(colors or {})};im=Image.new('RGB',(96,64))
    for y,r in enumerate(g.g):
        for x,k in enumerate(r):h=c.get(k,k);im.putpixel((x,y),tuple(int(h[i:i+2],16) for i in(0,2,4)))
    return im.resize((96*z,64*z),0)
def cells(p):return {(i+p.x0,j+p.y0):c for j,r in enumerate(p.g) for i,c in enumerate(r) if c and c!='.'}
def fig(g,d,X,Y,bone=None,shadow=True,upto=99):
    d=cells(d) if isinstance(d,S) else d
    if shadow:
        f=[x for (x,y),c in d.items() if y==31]
        for y,a,b in((31,min(f)-1,max(f)+1),(32,min(f)-2,max(f)+2),(33,min(f),max(f))):g.box(X+a,Y+y,X+b,Y+y,'A')
    for (x,y),c in d.items():
        if 0<=X+x<96 and 0<=Y+y<64 and y<=upto:
            if bone and c in 'WwDst':c=bone[c in 'st']
            g.g[Y+y][X+x]=c
def turn(d,w=24):return {(w-1-x,y):c for (x,y),c in d.items()}
def food(t,col):return tone(t.strip('\n'),col)
FOOD={'apple':food('''
.....qq..
....#....
.ooo#ooo.
ooooooooo
oXXooooqo
oXoooooqo
ooooooqqo
.oooooqo.
..ooooo..
''',DER),'mushroom':food('''
...ooooo...
.oooXXoooo.
.oooooooXo.
oXXooooooXo
ooooooXoooo
.qqqqqqqqq.
...XXXXx...
...XXXXx...
....XXx....
''',DER),'banana':food('''
.........##.
.........oo.
.........oo.
........ooo.
#......oooq.
oo...ooooqq.
oooooooooq..
.ooooooqqq..
..oqqqqqq...
''',DIE),'croissant':food('''
.....oooo.....
...qooooooq...
..ooqooooqoo..
.ooooqooqoooo.
ooqoo.qq.ooqoo
oooq......qooo
.oo........oo.
''',DAS),'milk':food('''
..oooo..
..oooo..
.oooooq.
oooooqqq
XXXXXxxx
XXXXXxxx
XoooXxxx
XoooXxxx
XXXXXxxx
oooooqqq
oooooqqq
''',DIE),'bread':food('''
..ooooooooo..
.ooqooqooqoo.
ooqooqooqoooo
ooooooooooooq
ooooooooooqqq
.oooooqqqqqq.
''',DAS),'eggs':food('''
.oo..oo..oo.
oXoooXoooXoo
oooooooooooo
qqqqqqqqqqqq
qqqqqqqqqqqq
.qqqqqqqqqq.
''',PLU),'pizza':food('''
.qqqqqqqqqqq.
qqqqqqqqqqqqq
.oooooooooooo
.ooXXooooqqo.
..oXXooooqqo.
..ooooqqooo..
...oooqqooo..
...oXoooo....
....ooooo....
....oooo.....
.....oo......
''',DIE),'egg':food('''
..oo..
.oXoo.
.oXoo.
oooooo
oooooq
.oooq.
''',DAS),'cheese':food('''
.......qqq..
....qqqqqqq.
.qqqqqqqqqqq
oooooooooooo
ooqqooooqooo
ooqqoooooooo
oooooooqqooo
''',DER),'sausage':food('''
.oooooooooo.
ooXXXXoooooo
ooooooooooqq
.qqqqqqqqqq.
''',DIE)}
def size(n):r=FOOD[n].split('\n');return max(map(len,r)),len(r)
def stand(g,n,x,floor):g.put(FOOD[n],x,floor-size(n)[1]+1)
# --- Heimatlos -------------------------------------------------------------------------------------------
def side_(vest=False,stripes=False,arm=17):   # faces left; without vest in black
    p=base(E1,True)
    if vest:
        for (x,y),c in cells(M()).items():
            if y>=14 and x>=11 and c in 'RrW#':p.box(x-2,y,x-2,y,c)
        p.box(8,14,8,18,'#')
    if arm is not None:p.put(ARM,11,arm)
    if stripes:stripe(p)
    return p
def front_(vest=False,stripes=False):
    p=fbase(True)
    if vest:
        for (x,y),c in cells(fr(PLAIN,'tall')).items():
            if 14<=y<=23 and 4<=x<=13 and c in 'RrW':p.box(x,y,x,y,c)
    if stripes:stripe(p)
    return p
def stripe(p):
    for j,r in enumerate(p.g):
        y=j+p.y0
        if 15<=y<=29:
            for i,c in enumerate(r):
                if c and c in '#k' and y//2%2==1:r[i]='X' if c=='#' else 'x'
HEAD_F={k:c for k,c in cells(fr(PLAIN,'tall')).items() if k[1]<=12 and k[0]<=15}
def head_side(face='left'):
    d={k:c for k,c in cells(base(E1,True)).items() if k[1]<=13};return d if face=='left' else turn(d)
# --- home ------------------------------------------------------------------------------------------------
ZS=load('home - cat on sill.png');ZP=load('home - petting the cat.png');ZK=load('home - cat in sink.png')
def window(g,x,y,day,w=22):   # 22 wide, 27 high, and a sill
    g.box(x,y,x+21,y+27,'D')
    for a,b in((x+2,x+10),(x+12,x+20)):
        for c,d in((y+2,y+12),(y+15,y+25)):g.box(a,c,b,d,'L' if day else 'A')
    g.box(x-2,y+28,x+23,y+29,'D').box(x-2,y+30,x+23,y+30,'A')
def living(day=False,book=True,apple=True,moonlight=True):
    g=G();g.g=[list(r) for r in ZP]
    for y in range(18,63):
        for x in range(33,66):
            c=g.g[y][x]
            if y<32:g.g[y][x]='C'
            elif c in '#kKWsmYy' or (39<=x<=60 and y<=54):g.g[y][x]='D'
    # the armchair, empty
    g.box(39,33,60,48,'D');g.box(41,48,58,48,'C');g.box(41,49,58,51,'D');g.box(41,52,58,55,'C')
    for y in range(41,49):g.box(41,y,41,y,'C');g.box(58,y,58,y,'C')
    for y in range(56,60):
        for x in range(34,65):g.g[y][x]=ZP[y][x] if ZP[y][x] in 'ABC' else 'A'
    if day:
        for y in range(7,31):
            for x in range(8,27):
                if g.g[y][x] in 'AC' or (x in range(20,24) and 9<=y<=13):g.g[y][x]='L'
        g.box(17,7,17,30,'D');g.box(8,18,26,19,'D')
        g.put('.XX...\nXXXXX.\nXXXXXX',10,10);g.put('..XX.\nXXXXX',21,14)
        for x0,x1,t in((8,11,25),(12,16,22),(18,21,24),(22,26,21)):g.box(x0,t,x1,30,'C')
        for x,y in((13,24),(15,24),(13,27),(15,27),(9,27),(23,23),(25,23),(23,26),(25,26),(20,27)):g.box(x,y,x,y,'D')
    for y in range(31,40):
        for x in range(80,91):
            if g.g[y][x] in 'DWAs' and y<39:g.g[y][x]='C'
    g.box(66,37,95,39,'B')
    if apple:stand(g,'apple',83,39)
    if book:g.put('5555555555\n6XXXXXXXXX\n5555555555',70,37)
    return g
def sit(g,hands=True):   # in the armchair, from the front
    for y in range(32,58):
        for x in range(40,60):
            c=ZS[y][x]
            if c in '#kWs':g.g[y][x]=c
    fig(g,HEAD_F,40,19,shadow=False)
def reading():
    g=living(day=True,book=False);sit(g)
    g.box(43,46,57,47,'#');g.box(41,46,58,46,'#')
    for x in(42,43,44,55,56,57):g.box(x,38,x,45,'#')
    t='''
555555556555555555
555555556555555555
556666556555555555
555555556555555555
555555556555555555
555555556555555555
555555556555555555
555555556555555555
.55555556555555555
'''
    g.put('''
.xXXXXXXx.xXXXXXXx.
5555555556555555555
5555555556555555555
5555555556556666655
5555555556555555555
5555555556556666655
5555555556555555555
5555555556555555555
5555555556555555555
5555555556555555555
''',40,36)
    g.put('WW\nWW\nWs',39,42);g.put('WW\nWW\nsW',58,42)
    return g
def evening():
    g=living();sit(g)
    for y in range(18,41):
        for x in range(12,28):
            c=ZS[y][x]
            if c in '#KYm' :g.g[y][x]=c
    g.box(14,22,14,23,'Y').box(18,22,18,23,'Y');return g
def petting():
    g=living();sit(g)
    for y in range(37,58):
        for x in range(40,64):
            c=ZP[y][x]
            if c in '#kKWsmYyD' and ZP[y][x]!=ZS[y][x] or c in '#kKWsm':g.g[y][x]=c
    g.box(42,43,43,43,'a3abc5').box(47,43,48,43,'a3abc5');return g
def kitchen(open_=False,things=(),day=True,pan=False):
    g=room()
    # counter with cupboards
    g.box(32,32,95,34,'D').box(32,35,95,35,'A').box(32,36,95,48,'C').box(32,49,95,50,'A')
    for x in(48,63):g.box(x,36,x,48,'A')
    for x in(45,51):g.box(x,39,x,42,'A')
    # window over the counter, and the tap
    g.box(45,7,64,27,'D')
    for a,b in((47,54),(56,62)):g.box(a,9,b,25,'L' if day else 'A')
    g.box(43,28,66,29,'D').box(43,30,66,30,'A')
    if day:
        g.put('.XX..\nXXXXX',48,12);g.box(47,20,50,25,'C').box(51,17,54,25,'C').box(56,19,59,25,'C').box(60,16,62,25,'C')
        for x,y in((52,19),(52,22),(48,22),(57,21),(61,18),(61,21)):g.box(x,y,x,y,'D')
    else:g.put('.CC\nCC.\nCC.\n.CC',57,11);g.box(49,12,49,12,'C').box(52,18,52,18,'C').box(60,21,60,21,'C')
    # stove
    g.box(68,31,88,31,'A').box(68,32,88,48,'D').box(68,35,88,35,'B').box(71,38,85,45,'A').box(73,40,75,40,'B').box(73,41,74,41,'B').box(88,32,88,48,'B')
    for x in(71,75,81,85):g.box(x,33,x,33,'A')
    # fridge
    g.box(9,6,28,47,'D').box(29,6,30,47,'B').box(9,19,30,19,'A').box(9,48,30,48,'B').box(9,49,30,50,'A')
    g.box(24,12,25,16,'A')
    if open_:
        g.box(10,21,27,46,'L').box(10,21,27,21,'C').box(10,21,10,46,'C').box(11,33,27,33,'C').box(11,46,27,46,'C')
        g.box(3,20,7,48,'D').box(8,20,8,47,'B').box(4,24,6,24,'C').box(4,33,6,33,'C').box(4,44,6,44,'C')
        for n,x,f in things:stand(g,n,x,f)
    else:g.box(24,23,25,31,'A')
    return g
def book_on_fridge(g):g.put('5555555555\n6XXXXXXXXX\n5555555555',12,3)
def morning():
    g=kitchen(True)
    for n,x,f in(('apple',11,32),('egg',21,32),('milk',14,45)):stand(g,n,x,f)
    fig(g,side_(),34,26);return g
def cooking():
    g=kitchen();X=43
    # the pan on the stove, held by its handle
    g.box(76,28,88,30,'#').box(75,28,89,28,'#').box(77,29,80,29,'k').box(70,29,75,29,'#')
    g.put(FOOD['sausage'],76,24)
    for x,y in((78,21),(79,20),(79,19),(78,18),(78,17),(79,16),(84,21),(83,20),(83,19),(84,18),(84,17),(83,16),(83,15)):g.box(x,y,x,y,'L')
    for y,a,b in((57,48,63),(58,48,63),(59,50,61)):g.box(a,y,b,y,'A')
    for y in range(31,58):
        for x in range(48,74):
            c=ZK[y][x]
            if (c in '#k' and (y>=39 and x<=66 or 33<=y<=44 and 59<=x<=70)):g.g[y][x]=c
    g.put('.WWW\nWWWW\nWWWs\n.WW.',68,28)
    g.box(70,29,71,29,'#') if 0 else None
    fig(g,head_side('right'),43,25,shadow=False)
    return g
# --- the cafeteria ---------------------------------------------------------------------------------------
F35={'S':'111100111001111','U':'101101101101111','P':'111101111100100','E':'111100111100111','H':'101101111101101','T':'111010010010010','$':'111','0':'111101101101111'}
def text(g,t,x,y,c):
    for n,k in enumerate(t):
        for i,b in enumerate(F35[k]):
            if b=='1':g.box(x+n*4+i%3,y+i//3,x+n*4+i%3,y+i//3,c)
BONES=[('f0e7d0','c3b8a0'),('ecedf0','bec1ca'),('e9e4dc','bdb6aa'),('f3efe4','c8c2b2'),('e4dfd0','b7b09c')]
def person_front(k,tall):
    d={}
    for (x,y),c in cells((nfront if k in NEW else ffigure)(k,tall)).items():d[x,y]=c
    return d
def bowl(g,x,y,full=True):   # 11 wide; die Suppe is red, from a little above
    g.put('''
..XXXXXXX..
.XoooqqooX.
XoqqoooooXx
xXXXXXXXXxx
.xXXXXXXxx.
..xxxxxxx..
'''.replace('o','3' if full else 'x').replace('q','4' if full else 'x'),x,y)
def cafeteria():
    g=room()
    g.box(33,5,62,15,'D').box(34,6,61,14,'A');text(g,'SUPPE',38,8,'L')
    for x in(15,80):g.box(x,3,x,7,'A').box(x-2,8,x+2,8,'A').box(x-4,9,x+4,10,'A').box(x-3,11,x+3,11,'L')
    Y=21;SEAT=((-1,'headscarf',False,0),(18,'bowler',True,2),(38,None,True,1),(58,'earrings',True,3),(77,'headphones',False,4))
    for X,k,t,b in SEAT:fig(g,person_front(k,t) if k else front_(vest=True),X,Y,bone=BONES[b],shadow=False)
    g.box(0,44,95,49,'D').box(0,50,95,51,'C').box(0,52,95,52,'A').box(0,53,95,63,'B').box(0,59,95,59,'A')
    for x in(7,35,58,86):g.box(x,53,x+2,58,'C').box(x+3,53,x+3,58,'A')
    for X,k,t,b in SEAT:
        w,d=BONES[b]
        g.box(X+1,42,X+3,45,w).box(X+1,45,X+1,45,d).box(X+15,42,X+17,45,w).box(X+17,45,X+17,45,d)
        bowl(g,X+4,43)
    return g
# --- the supermarket -------------------------------------------------------------------------------------
STOCK=[('apple','banana','milk'),('croissant','mushroom','bread'),('eggs','pizza')]
def store():
    g=room();X0=27
    g.box(X0,4,95,57,'B').box(X0,4,X0+1,57,'D').box(X0+2,5,95,55,'A').box(X0,56,95,57,'A')
    for n,(f,row) in enumerate(zip((17,34,51),STOCK)):
        g.box(X0+2,f+1,95,f+1,'D').box(X0+2,f+2,95,f+4,'C').box(X0+2,f+5,95,f+5,'B') if n<2 else g.box(X0+2,f+1,95,f+1,'D').box(X0+2,f+2,95,f+5,'C')
        W=95-X0-2;w=W/len(row)
        for i,k in enumerate(row):
            a=size(k)[0];x=X0+3+round(i*w);m=2 if 2*a+1<=w-1 else 1
            pad=round((w-(m*a+m-1))/2)
            for j in range(m):stand(g,k,x+pad+j*(a+1),f)
            c=x+round(w/2)-4;g.box(c,f+2,c+7,f+4,'L').box(c+2,f+3,c+5,f+3,'A')
    fig(g,turn(cells(side_(vest=True,arm=None))),1,26)
    basket(g,16,46)
    for (x,y),c in turn({(5+i,17+j):c for j,r in enumerate(FORWARD.strip('\n').split('\n')) for i,c in enumerate(r) if c!='.'}).items():g.box(x+1,y+26,x+1,y+26,c)
    g.put('.WWW\nWWWW\nWWWs',19,45);return g
def basket(g,x,y):   # der Einkaufskorb, with what's in it already
    g.put(tone('''
...oooooooo...
..o........o..
.o..........o.
.o..........o.
.o..........o.
''',DER),x,y)
    g.put('\n'.join(FOOD['milk'].split('\n')[:6]),x+2,y+1).put(FOOD['egg'],x+8,y+2)
    g.put(tone('''
oooooooooooooo
qooqooqooqooqo
oqooqooqooqooq
oooooooooooooo
.qooqooqooqoo.
.oooooooooooo.
''',DER),x,y+6)
# --- two people at a desk --------------------------------------------------------------------------------
def certificate(g,x,y):
    g.box(x,y,x+13,y+15,'D').box(x+1,y+1,x+12,y+14,'L');g.box(x+3,y+3,x+10,y+4,'B')
    for i,w in enumerate((7,7,5)):g.box(x+3,y+6+i*2,x+3+w,y+6+i*2,'C')
    g.box(x+9,y+11,x+10,y+13,'B')
def clock(g,x,y):
    g.put('''
...DDDDDD...
.DDLLLLLLDD.
.DLLLLLLLLD.
DLLLLALLLLLD
DLLLLALLLLLD
DLLLLALLLLLD
DLLLLAAAALLD
DLLLLLLLLLLD
DLLLLLLLLLLD
.DLLLLLLLLD.
.DDLLLLLLDD.
...DDDDDD...
''',x,y)
STAMP=tone('''
..oo..
.oooo.
.oooo.
..oo..
..oo..
oooooo
qqqqqq
'''.strip('\n'),DER)
def desk(g,x0,x1,y):
    g.box(x0,y,x1,y+2,'D').box(x0,y+3,x1,y+3,'A').box(x0+2,y+4,x1-2,57,'C').box(x0+2,58,x1-2,59,'A')
    g.box(x0+5,y+7,x1-5,y+7,'B').box(x0+5,y+7,x0+5,54,'B').box(x0+5,54,x1-5,54,'D').box(x1-5,y+7,x1-5,54,'D')
def paper(g,x,y):g.put('..XXXXXXXXXXXX\n.XXDDDDXDDDXX.\nXXXXXXXXXXXX..',x,y)
def seated(vest):   # on a chair, faces right
    d=turn(cells(side_(vest=vest,arm=None)));out={k:c for k,c in d.items() if k[1]<=24}
    for y in range(20,25):
        for x in range(6,20):out[x,y]='#' if (x,y)!=(19,20) else '#'
    if vest:
        for x in range(6,15):
            for y in(20,21):out[x,y]=d.get((x,y),'#')
    for y in range(25,31):
        for x in range(15,20):out[x,y]='#'
    for x in range(15,23):out[x,30]=out[x,31]='#' if x<22 else '#'
    out={k:c for k,c in out.items() if k[1]<=31}
    for i,(a,b) in enumerate(((8,17),(8,18),(9,19),(10,20))):pass
    for y in range(17,21):out[9,y]=out[12,y]='k';out[10,y]=out[11,y]='#'
    for x in range(10,16):out[x,20]='#';out[x,19]='#' if x>9 else out.get((x,19))
    for x in(16,17,18):out[x,18]=out[x,19]='W'
    out[18,19]='s'
    return out
def interview():
    g=room();certificate(g,33,8);clock(g,52,8)
    # a chair, and Heimatlos on it
    g.box(7,38,8,50,'D').box(7,50,20,51,'D').box(8,52,8,57,'D').box(18,52,18,57,'D').box(7,52,19,52,'A')
    g.box(5,58,27,59,'A')
    fig(g,seated(True),3,26,shadow=False)
    # the manager, on an office chair: die Krawatte
    p=base(E1,True);CASES['tie'][6](p,1)
    d={k:c for k,c in cells(p).items() if k[1]<=24}
    g.box(80,35,83,49,'D').box(83,35,83,49,'B').box(66,49,83,51,'D').box(66,51,83,51,'B').box(75,52,76,56,'A').box(68,57,83,57,'A').box(66,58,85,59,'A')
    fig(g,d,64,25,bone=BONES[0],shadow=False)
    desk(g,35,74,43);paper(g,50,43);g.put(STAMP,40,37)
    for x,y in((62,38),(62,39),(61,40),(61,41),(60,42),(60,43)):g.box(x,y,x,y,'2' if y<42 else '1')   # der Stift
    for i,(x,y) in enumerate(((72,41),(71,41),(70,42),(69,42),(68,42),(67,42),(66,42),(65,42))):g.box(x,y-1,x,y+1,'#')
    g.put('www\nwww\nwwt',62,40)
    return g
# --- prison ----------------------------------------------------------------------------------------------
def cell():
    g=G();g.box(0,0,95,63,'C')
    for y in range(0,48,6):
        g.box(0,y+5,95,y+5,'B')
        for x in range((y//6%2)*7,96,14):g.box(x,y,x,y+4,'B')
    for x,y in((15,13),(16,13),(17,13),(71,31),(72,31),(73,31),(29,37),(30,37)):g.box(x,y,x,y,'D')
    g.box(0,46,95,47,'A').box(0,48,95,63,'B')
    g.box(11,8,28,20,'A').box(12,9,27,19,'L').put('.XX.\nXXXX',14,11)
    for x in(15,19,23):g.box(x,9,x+1,19,'A')
    g.box(66,39,95,41,'D').box(66,42,95,42,'A').box(84,37,95,38,'L').box(68,43,69,50,'A')   # the bed
    for i in range(4):g.box(78+3*i,17,78+3*i,23,'L')   # days on the wall
    for i in range(13):g.box(76+i,23-i//2,76+i,23-i//2,'L')
    p=fbase(True,arms=False);stripe(p)
    fig(g,p,39,24)
    for x0,x1 in((38,41),(54,57)):
        for y in range(39,45):
            for x in range(x0,x1+1):
                if y>=39+(x0==38)*(41-x)//2+(x0==54)*(x-54)//2:g.box(x,y,x,y,'X' if (y-24)//2%2==1 else '#')
    for x in(42,53):
        for y in range(41,49):g.box(x,y,x,y,'x' if (y-24)//2%2==1 else 'k')
    return g
def prison():
    g=cell()
    for x in(2,20,38,56,74,92):g.box(x,0,x+1,63,'#').box(x,0,x,63,'k')
    for y in(3,59):g.box(0,y,95,y+2,'#').box(0,y,95,y,'k')
    for x in(37,55):g.put('.WW.\nWWWW\nWWWW\nWWWW\nsWWs',x,41)
    return g
# --- the release office ----------------------------------------------------------------------------------
def office():
    g=room();clock(g,33,8)
    g.box(72,6,95,29,'D').box(74,8,95,28,'A')     # files on shelves
    for y in(17,28):g.box(74,y,95,y,'D')
    for i,x in enumerate(range(75,95,4)):
        for y,h in((16,8-(i%3==1)),(27,8-(i%2))):
            c='CB'[(i+y)%2];g.box(x,y-h,x+2,y,c).box(x+1,y-h+2,x+1,y-h+3,'L')
    fig(g,turn(cells(side_(stripes=True))),7,26)
    p=cells(fbase(True))
    fig(g,p,53,17,bone=BONES[0],shadow=False)
    g.put(tone('''
.....oooooooo.....
...oooooooooooo...
..ooooooXXoooooo..
..ooooooXXoooooo..
..qqqqqqqqqqqqqq..
.################.
...############...
''',DIE),53,11)
    desk(g,34,88,42)
    paper(g,43,42)
    g.put(STAMP,70,36)
    return g
def dark(h,t=.52):return mix(h,'0c0f1a',t)
def end():
    g=kitchen(True,day=False)
    # the light of the fridge on the floor
    for y in range(49,62):
        a=12+(y-49)//3;b=28+(y-49)*2
        for x in range(a,min(96,b)):
            if (x+y)%2 or y<52 and x<27:g.box(x,y,x,y,'l')
    g.box(9,48,30,48,'B')
    c=load('sprite - cat sitting.png')
    for y,r in enumerate(c):
        for x,k in enumerate(r):
            if k!='.' and y<13:g.box(40+x,44+y,40+x,44+y,k)
            if k=='Y':g.box(40+x,43+y,40+x,43+y,k)
    g.put('.........##\n........##.\n#########..\n########...',50,53)
    return g
DARK={**{k:dark(BGc[k]) for k in 'ABCD'},'l':dark('7c86a4',.25),'L':'c9cede'}
SHOTS=[('morning',lambda:morning(),0),('cooking',cooking,0),('reading',reading,0),('evening',evening,0),('petting',petting,0),('cafeteria',cafeteria,0),
       ('store',store,0),('interview',interview,0),('prison',prison,0),('office',office,0),('end',end,DARK)]
NAMES={'morning':'Home, looking in the fridge','cooking':'Home, cooking','reading':'Home, reading','evening':'Home, evening','petting':'Home, with the cat','end':'The end of the life',
       'cafeteria':'Cafeteria','store':'Store','interview':'Interview','prison':'Prison (new life)','office':'Release form'}
def sheet_of(names,f,z=12,gap=36,cap=74):
    w,h=96*z,64*z;R=-(-len(names)//2);o=Image.new('RGB',(2*w+3*gap,R*(h+cap)+2*gap),'#0c0f1a');d=ImageDraw.Draw(o);font=ImageFont.truetype(pr.FONT,40)
    for i,n in enumerate(names):
        g,c=next((g,c) for m,g,c in SHOTS if m==n);im=render(g(),z,c);im.save(OUT+'scene-%s.png'%n)
        x=gap+(i%2)*(w+gap);y=gap+(i//2)*(h+cap)
        if i==len(names)-1 and len(names)%2:x=(o.width-w)//2
        o.paste(im,(x,y));d.text((x+w//2,y+h+30),NAMES[n],font=font,fill='#ecedf0',anchor='mm')
    o.save(OUT+f);print(f,o.size);return o
OUT=MOCKUPS
if __name__=='__main__' and 'sheets' in sys.argv:
    a=sheet_of(['morning','cooking','reading','evening','petting','end'],'scenes-home.png');b=sheet_of(['cafeteria','store','interview','prison','office'],'scenes-other-places.png')
    a.resize((a.width//2,a.height//2)).save(CHECK+'h.png');b.resize((b.width//2,b.height//2)).save(CHECK+'o.png');sys.exit()
if __name__=='__main__':
    w=sys.argv[1:] or [n for n,_,_ in SHOTS];L=[(n,f,c) for n,f,c in SHOTS if n in w];z=8
    o=Image.new('RGB',(96*z*2+20,(64*z+20)*(-(-len(L)//2))),'#ff00ff')
    for i,(n,f,c) in enumerate(L):o.paste(render(f(),z,c),(i%2*(96*z+20),i//2*(64*z+20)))
    o.save(CHECK+'a.png')
