# Makes the game's pictures of home, the store, the cafeteria, the restaurant, the interview, the prison and the release office.
# Rooms are 320x200 and go on to all sides, with 0,0 of the scene at 112,68. Sheets of Heimatlos have a column for the eyes 50 and one for 100.
from paths import *
import io,contextlib,os,sys
with contextlib.redirect_stdout(io.StringIO()):
    import scenes
    from env import *
    from kit import GRAYS
    import export
    import skinny
IMG=GAME+'images/'
X0,Y0,WW,HH=-112,-68,320,200;X1,Y1=X0+WW-1,Y0+HH-1
GREEN,OG,PURPLE=(ramp(WALLS[k]) for k in('greener','OG','purpler'))   # only for mockups, the game's pictures are in GRAYS
def big():return S(x0=X0,y0=Y0,w=WW,h=HH)
def walls(top=2,floor=41):   # the last row of the ceiling, and the first one of the floor
    g=big();g.box(X0,Y0,X1,top,'B').box(X0,top+1,X1,floor-5,'C').box(X0,floor-4,X1,floor-2,'B').box(X0,floor-1,X1,floor-1,'A').box(X0,floor,X1,Y1,'B')
    for x in range(X0+1,X1+1,2):g.box(x,top,x,top,'C')
    return g
def rgba(h):return tuple(int(h[i:i+2],16) for i in(0,2,4))+(255,)
def picture(g,ramp_,x0,y0,x1,y1):
    c={**CO,**ramp_};im=Image.new('RGBA',(x1-x0+1,y1-y0+1))
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            k=g.g[y-g.y0][x-g.x0]
            if k and k!='.':im.putpixel((x-x0,y-y0),rgba(c.get(k,k)))
    return im
def save(im,name):
    p=IMG+name+'.png';os.makedirs(os.path.dirname(p),exist_ok=True);im.save(p)
def room_(g,ramp_,name):save(picture(g,ramp_,X0,Y0,X1,Y1).convert('RGB'),name)
def sheet(frames,ramp_,box,name):   # frames[row](tall) gives a blank scene with Heimatlos in it
    x0,y0,x1,y1=box;w,h=x1-x0+1,y1-y0+1;im=Image.new('RGBA',(2*w,h*len(frames)))
    for r,f in enumerate(frames):
        for t in(0,1):
            g=f(t);out=[(x,y) for y,l in enumerate(g.g) for x,c in enumerate(l) if c and c!='.' and not(x0<=x+g.x0<=x1 and y0<=y+g.y0<=y1)];assert not out,(name,r,t,out[:4])
            im.paste(picture(g,ramp_,*box),(t*w,r*h))
    save(im,name)
def draw(g,d,X,Y,upto=99):
    for (x,y),c in d.items():
        if y<=upto:g.box(X+x,Y+y,X+x,Y+y,c)
def shadow(g,d,X,Y):
    f=[x for (x,y),c in d.items() if y==31]
    for y,a,b in((31,min(f)-1,max(f)+1),(32,min(f)-2,max(f)+2),(33,min(f),max(f))):g.box(X+a,Y+y,X+b,Y+y,'A')
# --- Heimatlos -------------------------------------------------------------------------------------------
def side__(t,vest=False,stripes=False,arm=17,thin=True):
    p=base(E1 if t else E5,bool(t))
    if vest:
        for (x,y),c in cells(M()).items():
            if y>=14 and x>=11 and c in 'RrW#':p.box(x-2,y,x-2,y,c)
        p.box(8,14,8,18,'#')
    if arm is not None:p.put(ARM,11,arm)
    if stripes:stripe(p)
    if t:return cells(p)
    d=skinny.side(cells(p)) if thin else skinny.skull(cells(p))
    if arm==17:d.update({k:c for k,c in cells(p).items() if 12<=k[0]<=14 and 24<=k[1]<=26})   # the hand stays as wide as it is
    return d
def head_(t):return {k:c for k,c in cells(fr(PLAIN,'tall') if t else front(E5[1],E5[1],E5[0])).items() if k[1]<=12 and k[0]<=15}
def head_s(t):
    d={k:c for k,c in cells(base(E1 if t else E5,bool(t))).items() if k[1]<=13}
    return d if t else skinny.skull(d)
def front__(t,vest=False,stripes=False,arms=True):
    p=fbase(bool(t),arms=arms)
    if vest:
        for (x,y),c in cells(fr(PLAIN,'tall')).items():
            if 14<=y<=23 and 4<=x<=13 and c in 'RrW':p.box(x,y,x,y,c)
    if stripes:stripe(p)
    return p if t else _sheet(skinny.pocket(skinny.front(cells(p))) if vest else skinny.front(cells(p)))
# --- the kitchen -----------------------------------------------------------------------------------------
def kitchen_(day):
    g=walls()
    g.box(41,32,X1,34,'D').box(41,35,X1,35,'A').box(41,36,X1,48,'C').box(41,49,X1,50,'A')
    for x in(56,107,122,137,152,167,182,197):g.box(x,36,x,48,'A')
    for x in(53,59,104,110,134,140,164,170,194,200):g.box(x,39,x,42,'A')
    g.box(50,7,69,27,'D')
    for a,b in((52,59),(61,67)):g.box(a,9,b,25,'L' if day else 'A')
    g.box(48,28,71,29,'D').box(48,30,71,30,'A')
    if day:
        g.put('.XX..\nXXXXX',53,12);g.box(52,20,55,25,'C').box(56,17,59,25,'C').box(61,19,64,25,'C').box(65,16,67,25,'C')
        for x,y in((57,19),(57,22),(53,22),(62,21),(66,18),(66,21)):g.box(x,y,x,y,'D')
    else:g.put('.CC\nCC.\nCC.\n.CC',62,11);g.box(54,12,54,12,'C').box(57,18,57,18,'C').box(65,21,65,21,'C')
    # the stove
    g.box(72,31,92,31,'A').box(72,32,92,48,'D').box(72,35,92,35,'B').box(75,38,89,45,'A').box(77,40,79,40,'B').box(77,41,78,41,'B').box(92,32,92,48,'B')
    for x in(75,79,85,89):g.box(x,33,x,33,'A')
    g.box(8,49,38,50,'A')
    return g
FRIDGE=(2,5,39,49)
def fridge(open_):   # two shelves of 16 pixels, with the food's feet on the rows 29 and 46
    g=G();g.box(8,5,37,48,'D').box(38,5,39,48,'B').box(8,11,39,11,'A').box(8,49,39,49,'A').box(33,7,34,9,'A')
    if open_:
        g.box(10,13,36,47,'C').box(11,14,35,46,'L').box(11,30,35,30,'C')
        g.box(2,12,6,49,'D').box(7,12,7,48,'B')
        for y in(18,31,44):g.box(3,y,5,y,'C')
    else:g.box(33,15,34,25,'A').box(8,48,39,48,'B')
    return g
def standing(t):
    g=G();d=side__(t);shadow(g,d,36,26);draw(g,d,36,26);return g
def cooking_(t):
    g=G()
    n=0 if t else skinny.SIDE
    for y,a,b in((57,52,67),(58,52,67),(59,54,65)):g.box(a+n,y,b,y,'A')
    d={(x+4,y):ZK[y][x] for y in range(31,58) for x in range(48,74) if ZK[y][x] in '#k' and (y>=39 and x<=66 or 33<=y<=44 and 59<=x<=70)}
    draw(g,d if t else skinny.moved(skinny.body,d,71,-25,True),0,0)
    g.put('.WWW\nWWWW\nWWWs\n.WW.',72,28);draw(g,turn(head_s(t)),47,25);return g
def pan():
    g=G();g.box(80,28,92,30,'#').box(79,28,93,28,'#').box(81,29,84,29,'k').box(74,29,79,29,'#');return g
def steam():
    g=G()
    for x,y in((1,6),(2,5),(2,4),(1,3),(1,2),(2,1),(7,6),(6,5),(6,4),(7,3),(7,2),(6,1),(6,0)):g.box(x,y,x,y,'L')
    return g
# --- the living room -------------------------------------------------------------------------------------
def living_(day):
    old=scenes.stand;scenes.stand=lambda *a:None
    try:m=living(day=day,book=False,apple=False)
    finally:scenes.stand=old
    for y in range(8,22):
        for x in range(71,86):m.box(x,y,x,y,'C')   # the vest is its own picture
    m.box(79,24,95,36,'C')
    g=walls();g.put([['B' if False else c for c in r] for r in m.g],0,0);return g
def vest():
    g=G()
    for y in range(8,22):
        for x in range(71,86):
            c=ZP[y][x]
            if c!='C':g.box(x,y,x,y,c)
    return g
def sit_(g,t):
    d={}
    for y in range(32,58):
        for x in range(40,60):
            c=ZS[y][x]
            if c in '#kWs':d[x,y]=c
    draw(g,d if t else sit_thin(d),0,0);draw(g,head_(t),40,19)
def sit_thin(d):   # on the rows with the hands, the lap between them gets narrower
    lap=lambda k:k[1] in(46,47) and any(c=='W' for a,c in d.items() if a[1]==46)
    return {**skinny.moved(skinny.front,{k:c for k,c in d.items() if not lap(k)},-40,-19),
     **skinny.moved(lambda e:skinny.front(e,[(8,9),(7,10)]),{k:c for k,c in d.items() if lap(k)},-40,-19)}
def sitting(t):g=G();sit_(g,t);return g
def reading_(t):
    m=G();real=scenes.living,scenes.sit
    scenes.living=lambda **k:m;scenes.sit=lambda g,hands=True:sit_(g,t)
    try:g=reading()
    finally:scenes.living,scenes.sit=real
    if not t:
        for y in(46,47):   # the lap under the book
            row=g.g[y];xs=[x for x,c in enumerate(row) if c=='#']
            for x in xs[:skinny.FRONT]+xs[len(xs)-skinny.FRONT:]:row[x]='.'
    return g
def petting_(t):
    m=G();real=scenes.living,scenes.sit
    scenes.living=lambda **k:m;scenes.sit=lambda g,hands=True:sit_(g,t)
    try:g=petting()
    finally:scenes.living,scenes.sit=real
    for r in g.g:
        for i,c in enumerate(r):
            if c=='D':r[i]='.'
    if not t:   # the cat stays where it is, and next to it only the arm on the right moves in
        old={(x,y):g.g[y][x] for y in range(33,58) for x in range(40,57) if g.g[y][x] and g.g[y][x]!='.' and (y<=37 or y>=50 or y<=41 and x>=51)}
        for x,y in old:g.g[y][x]='.'
        draw(g,skinny.moved(skinny.front,old,-40,-19),0,0)
    return g
def sill_cat():
    g=G()
    for y in range(18,41):
        for x in range(12,28):
            c=ZS[y][x]
            if c in '#KYm':g.box(x,y,x,y,c)
    return g.box(14,22,14,23,'Y').box(18,22,18,23,'Y')
# --- the foyer -------------------------------------------------------------------------------------------
def foyer_():   # the vest and the shopping bag are their own pictures, and hang on the first and the last hook
    g=walls()
    for y in range(47,55):   # light on the floor
        for x in range(91-y,104-y):
            if (x+y)%2:g.box(x,y,x,y,'C')
    g.box(47,4,69,40,'D').box(47,4,47,40,'C').box(50,7,66,40,'A').box(51,8,65,40,'B').box(46,41,70,41,'A')
    for y,h in((10,10),(25,12)):g.box(53,y,63,y+h,'A').box(54,y+1,63,y+h,'C').box(54,y+1,62,y+h-1,'B')
    g.box(52,22,53,22,'L').box(52,23,52,23,'D')
    g.box(48,43,68,45,'A')   # the mat
    for x in range(49,68,2):g.box(x,44,x,44,'C')
    for x in(3,9):g.box(x,42,x+1,43,'A').box(x,44,x+4,45,'A').box(x+2,43,x+2,43,'A')   # shoes
    g.box(4,7,44,8,'D').box(4,9,44,9,'A')
    for x in(10,27,40):g.box(x,10,x,11,'L').box(x+1,11,x+1,11,'L')
    return g
def shopping_bag():   # purple isn't the color of a gender here, so it stays the same in every version of the colors
    g=G()
    for y,r in enumerate(['...2222...']+['..2....2..']*3+['2112112112']+['2111111111']*9+['2222222222']):
        for x,c in enumerate(r):
            if c!='.':g.box(x,y,x,y,{'1':'7d4590','2':'532c66'}[c])
    return g
# --- the restaurant --------------------------------------------------------------------------------------
# It's seen from further away than the other rooms, so that three tables and the kitchen fit on a phone. The game shows the people
# here bigger than they're drawn, see PEOPLE in places/waiter.gd. The light in the kitchen and the tablecloths have their own
# colors, and the rest is in GRAYS.
RESTAURANT={**GRAYS,'o':'a48d98','v':'b39ea5','y':'917b8c','q':'97818f','u':'8c7686','p':'806a80','g':'d3bd86','T':'e4ddec','t':'c3b8d2','h':'614f78',
 'e':'9bb866','E':'5f8a42','i':'cc4a33'}
def restaurant_():
    g=walls(-21,59)
    # the menu on the wall
    g.box(-10,-1,38,32,'B').box(-10,33,38,33,'A').box(-8,1,36,30,'A').box(5,5,23,6,'D')
    for y,x in((12,10),(18,6),(24,12)):g.box(-4,y,x,y+1,'C').box(27,y,32,y+1,'C')
    # the window to the kitchen, with pans on a rail and a pot on the shelf
    g.box(71,-4,119,44,'A').box(74,-1,116,35,'o').box(74,3,116,3,'p').box(74,36,116,36,'v').box(74,37,116,44,'q')
    for x,y in((82,8),(95,8),(106,13)):g.box(x,4,x,y,'p')
    g.put('''
...ppppp
..ppppppp
.ppppppppp
pppyypppppp
pppyypppppp
ppppppppppp
ppppppppppp
ppppppppppp
.ppppppppp
..ppppppp
...ppppp
''',77,9)
    g.put('''
...ppp
.ppppppp
.pyypppp
ppyyppppp
ppppppppp
ppppppppp
.ppppppp
.ppppppp
...ppp
''',91,9)
    g.put('ppppp\nppppp\nppppp\n.ppp',104,14)
    g.put('''
....uu
.uuuuuuuu
.vvvvvvvv
.uuuuuuuu
uuuuuuuuuu
.uuuuuuuu
.uuuuuuuu
.uuuuuuuu
.uuuuuuuu
''',93,27)
    # where the food comes out, with the bell
    g.box(69,45,121,48,'D').box(69,49,121,49,'A').put('..A\n.ggg\nggggg\nggggg\nAAAAA',111,41)
    return g
def chair():
    return G().put('''
.AAAAAAAAAAAAAA
AAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAA
AAA..........AAA
AAA..........AAA
AAA..........AAA
''',0,0)
def round_table():   # with a tablecloth
    g=G()
    for y,x in((21,3),(22,2),(23,2),(24,3),(25,6)):g.box(x,y,35-x,y,'h')
    g.box(8,17,9,23,'A').box(26,17,27,23,'A')
    for y,x in enumerate((13,6,3,1,0,0,0)):g.box(x,y,35-x,y,'T')
    for y in range(7,18):   # the folds
        x=(0,0,0,0,0,0,0,0,2,6,9)[y-7]
        g.box(x,y,35-x,y,'t')
    for x,y0,y1 in((0,6,14),(4,8,15),(11,9,16)):g.box(x,y0,x+(x>0),y1,'D').box(35-x-(x>0),y0,35-x,y1,'D')
    g.box(3,7,32,7,'T').box(6,8,29,8,'T').box(13,9,22,9,'T')
    for x in(11,23):
        for X in(x,x+1):
            if g.g[17-g.y0][X-g.x0]=='t':g.g[17-g.y0][X-g.x0]='.'
    return g
APRON,APRON_LIGHT,APRON_DARK='a0704a','c49a6a','6e4a32'   # brown, so it isn't the color of a gender
def in_apron(d):   # for someone who looks to the right
    body=[x for x,y in d if y==20];l,r=min(body),max(body);d=dict(d)
    for x in range(l-1,r+1):d[x,20]=APRON_LIGHT
    d[l-1,21],d[l-1,22]=APRON_LIGHT,APRON_DARK   # the knot
    for y in range(21,30):
        for x in range(l+2,r+2):d[x,y]=APRON_DARK if x==l+2 or y==29 else APRON
    return d
def waiter(t,arm=True):
    d=turn(side__(t,arm=None));body=d;d=in_apron(d)
    if arm:   # the sleeve is as black as the body, so it has to cover the apron
        with_arm=turn(side__(t))
        for y in range(17,27):
            xs=[x for x,Y in with_arm if Y==y and with_arm[x,y]!=body.get((x,y))]
            for x in range(min(xs),max(xs)+1):d[x,y]=with_arm[x,y]
    g=G();shadow(g,d,0,0);draw(g,d,0,0);return g
def with_plate(t):   # the plate is its own picture, and stands on the hand. The arm is the one that carries the basket in the store
    g=waiter(t,False)
    for (x,y),c in turn({(5+i,17+j):c for j,r in enumerate(FORWARD.strip('\n').split('\n')) for i,c in enumerate(r) if c!='.'}).items():g.box(x,y,x,y,c)
    return g.put('.WWW\nWWWW\nWWWs',18,19)
def waiter_front(t,back=False):   # looks at you, or at the kitchen
    d=cells(front__(t));l,r=[x for x in range(2,16) if d.get((x,17))=='k'];l,r=l+1,r-1   # between the arms
    for y in range(21,30):   # the apron. From behind it's only what you see of it on the sides
        for x in range(l-(y>23),r+1+(y>23)):
            if not back or y>23 and x in(l-1,r+1):d[x,y]=APRON_DARK if y==29 or back else APRON
    for x in range(l,r+1):d[x,20]=APRON_LIGHT
    if back:
        for (x,y),c in d.items():   # no face
            if y<=12:d[x,y]='s' if y==12 or c=='s' else 'W'
        for x,y in((8,19),(9,19),(7,21),(8,21),(9,21),(10,21)):d[x,y]=APRON_LIGHT   # the knot
        for y in range(22,26):d[7,y]=d[10,y]=APRON_DARK
    g=G();shadow(g,d,3,0);draw(g,d,3,0);return g
def plate():
    return G().put('xXXXXXXXXXXXXXXXx\n..xxxxxxxxxxxxx',0,0)
def salad():   # in the same bowl as the soup
    return G().put('''
....EeeE.Ee....
..EeEiieEeEeE..
.AeEeiiEeeieEA.
AXEeeEeEEeiiEXA
AXXEeeEieeEeXXA
AxXXXXXXXXXXXxA
AxXXXXXXXXXXXxA
.AxxXXXXXXXxxA.
..AxxxxxxxxxA..
...AAAAAAAAA...
''',0,0)
# --- the store -------------------------------------------------------------------------------------------
SHELVES=(15,33,52)   # the rows with the food's feet
def store_():
    g=walls();a=27
    g.box(a,2,X1,57,'B').box(a,2,X1,3,'D').box(a,2,a+1,57,'D').box(a+2,4,X1,55,'A').box(a,57,X1,57,'A')
    for f in SHELVES:
        g.box(a+2,f+1,X1,f+1,'D').box(a+2,f+2,X1,f+4,'C')
        if f<50:g.box(a+2,f+5,X1,f+5,'B')
    return g
def shopper(vest):
    def f(t):
        g=G();d=turn(side__(t,vest=vest,arm=None));shadow(g,d,1,26);draw(g,d,1,26);return g
    return f
def carrying_arm():
    g=G()
    for (x,y),c in turn({(5+i,17+j):c for j,r in enumerate(FORWARD.strip('\n').split('\n')) for i,c in enumerate(r) if c!='.'}).items():g.box(x+1,y+26,x+1,y+26,c)
    return g.put('.WWW\nWWWW\nWWWs',19,45)
def big_basket(part):   # on a phone it stands in front of the shelves
    g=G()
    if part=='handle':
        g.box(4,0,19,1,'1').box(2,2,3,3,'1').box(20,2,21,3,'1').box(1,4,2,8,'1').box(21,4,22,8,'1')
    else:
        g.box(0,0,23,1,'1').box(1,2,22,7,'1')
        for y in range(3,7):
            for x in range(2,22):
                if (x+(y-3)//2*2)%4<2:g.box(x,y,x,y,'2')
    return g
def basket_(part):
    g=G()
    if part=='handle':g.put(tone('...oooooooo...\n..o........o..\n.o..........o.\n.o..........o.\n.o..........o.\n.o..........o.',DER),0,0)
    else:g.put(tone('oooooooooooooo\nqooqooqooqooqo\noqooqooqooqooq\noooooooooooooo\n.qooqooqooqoo.\n.oooooooooooo.',DER),0,0)
    return g
# --- the cafeteria ---------------------------------------------------------------------------------------
def cafeteria_():
    g=walls();g.box(33,5,62,15,'D').box(34,6,61,14,'A');text(g,'SUPPE',38,8,'L')
    for x in(-115+65,15,80,145,-115):
        if x-4>=X0:g.box(x,3,x,7,'A').box(x-2,8,x+2,8,'A').box(x-4,9,x+4,10,'A').box(x-3,11,x+3,11,'L')
    g.box(X0,44,X1,49,'D').box(X0,50,X1,51,'C').box(X0,52,X1,52,'A').box(X0,53,X1,Y1,'B').box(X0,59,X1,59,'A')
    for x in range(-94,X1,26):g.box(x,53,x+2,58,'C').box(x+3,53,x+3,58,'A')
    return g
def at_table(vest):
    def f(t):
        g=G();d=cells(front__(t,vest=vest));draw(g,d,38,21,upto=22);n=0 if t else skinny.FRONT;g.box(39+n,42,41+n,45,'W').box(39+n,45,39+n,45,'s').box(53-n,42,55-n,45,'W').box(55-n,45,55-n,45,'s');return g
    return f
def soup():   # an outline around the bowl, so that it stands out from the table, and bits of vegetables
    return G().put('''
...AAAAAAAAA...
..AXXXXXXXXXA..
.AXRRRpRRRRRXA.
AXRR5RRRRRpRRXA
AXRRRRRpRRRRRXA
AxXXRRRRRRRXXxA
AxXXXXXXXXXXXxA
.AxxXXXXXXXxxA.
..AxxxxxxxxxA..
...AAAAAAAAA...
'''.strip('\n'),0,0)
def people_front():   # the same colors as the people from the side, see export.py
    def out(name,f):
        im=Image.new('RGBA',(80,50))
        for u in(0,1):
            for (x,y),c in f(u).items():
                X,Y=x+12+u*40,y+16;assert u*40<=X<u*40+40 and 0<=Y<50,(name,x,y);im.putpixel((X,Y),rgba(export.STENCIL[c]))
        save(im,'people/front/'+name)
    def body(u):
        d={k:c for k,c in cells(front__(u)).items() if k[1]<=22};n=0 if u else skinny.FRONT
        for x in(1+n,2+n,3+n,15-n,16-n,17-n):
            for y in range(21,25):d[x,y]='s' if y==24 and x in(1+n,17-n) else 'W'
        return {k:{'W':'w','s':'t'}.get(c,c) for k,c in d.items()}
    out('empty',body)
    n=0
    for row in('head','eyes','neck'):
        for k in export.ROW[row]:
            def thing(u,k=k):
                p=S(x0=-16,y0=-20,w=52,h=58);(NEW[k][6] if k in NEW else FR[k])(p,u)
                b=cells(fbase(bool(u)))
                d={a:c for a,c in cells(p).items() if a[1]<=22 and not(c in 'WswtD' and b.get(a) in('W','s')) and c is not None}
                if u or k not in('apron','necklace'):return d
                if k=='apron':return skinny.front(d)   # between the hands
                return {**{a:c for a,c in d.items() if a[1]!=14},**skinny.front({a:c for a,c in d.items() if a[1]==14})}   # its ends, on the shoulders
            out(k,thing);n+=1
    print(n,'things from the front')
# --- the interview, the prison, the release office and the end ------------------------------------------
def interview_():
    g=walls();certificate(g,33,8);clock(g,52,8)
    p=base(E1,True);CASES['tie'][6](p,1);d={k:{'W':'w','s':'t'}.get(c,c) for k,c in cells(p).items() if k[1]<=24}
    g.box(80,35,83,49,'D').box(83,35,83,49,'B').box(66,49,83,51,'D').box(66,51,83,51,'B').box(75,52,76,56,'A').box(68,57,83,57,'A').box(66,58,85,59,'A')
    draw(g,d,64,25);desk(g,35,74,43);paper(g,50,43);g.put(STAMP,40,37)
    for x,y in((62,38),(62,39),(61,40),(61,41),(60,42),(60,43)):g.box(x,y,x,y,'2' if y<42 else '1')
    for x,y in((72,41),(71,41),(70,42),(69,42),(68,42),(67,42),(66,42),(65,42)):g.box(x,y-1,x,y+1,'#')
    g.put('www\nwww\nwwt',62,40);return g
def seated_(vest):
    def f(t):
        real=scenes.side_;scenes.side_=lambda vest=False,arm=None,**k:_sheet(side__(t,vest=vest,arm=arm,thin=False))
        try:d=seated(vest)
        finally:scenes.side_=real
        n=0 if t else skinny.SIDE   # the chair stands closer
        if n:d=skinny.seated(d)
        g=G();g.box(7+n,38,8+n,50,'D').box(7+n,50,20,51,'D').box(8+n,52,8+n,57,'D').box(18,52,18,57,'D').box(7+n,52,19,52,'A').box(5+n,58,27,59,'A');draw(g,d,3,26);return g
    return f
def _sheet(d):
    p=S()
    for (x,y),c in d.items():p.box(x,y,x,y,c)
    return p
def cell_(t):
    g=big();g.box(X0,Y0,X1,Y1,'C')
    for y in range(-66,48,6):
        g.box(X0,y+5,X1,y+5,'B')
        for x in range(-112+(y//6%2)*7,X1+1,14):g.box(x,y,x,y+4,'B')
    for x,y in((15,13),(16,13),(17,13),(71,31),(72,31),(73,31),(29,37),(30,37),(-20,19),(-19,19),(-18,19),(120,25),(121,25)):g.box(x,y,x,y,'D')
    g.box(X0,46,X1,47,'A').box(X0,48,X1,Y1,'B')
    g.box(11,8,28,20,'A').box(12,9,27,19,'L').put('.XX.\nXXXX',14,11)
    for x in(15,19,23):g.box(x,9,x+1,19,'A')
    g.box(66,39,112,41,'D').box(66,42,112,42,'A').box(84,37,110,38,'L').box(68,43,69,50,'A').box(109,43,110,50,'A')
    for i in range(4):g.box(78+3*i,17,78+3*i,23,'L')
    for i in range(13):g.box(76+i,23-i//2,76+i,23-i//2,'L')
    d=cells(front__(t,stripes=True,arms=False));shadow(g,d,39,24);draw(g,d,39,24)
    for x0,x1 in((38,41),(54,57)):
        for y in range(39,45):
            for x in range(x0,x1+1):
                if y>=39+(x0==38)*(41-x)//2+(x0==54)*(x-54)//2:g.box(x,y,x,y,'X' if (y-24)//2%2==1 else '#')
    n=0 if t else skinny.FRONT
    for x in(42+n,53-n):
        for y in range(41,49):g.box(x,y,x,y,'x' if (y-24)//2%2==1 else 'k')
    for x in range(-106,X1,18):g.box(x,Y0,x+1,Y1,'#').box(x,Y0,x,Y1,'k')
    for y in(3,59):g.box(X0,y,X1,y+2,'#').box(X0,y,X1,y,'k')
    for x in(37,55):g.put('.WW.\nWWWW\nWWWW\nWWWW\nsWWs',x,41)
    return g
def office_(t):
    g=walls();clock(g,33,8);g.box(72,6,118,29,'D').box(74,8,116,28,'A')
    for y in(17,28):g.box(74,y,116,y,'D')
    for i,x in enumerate(range(75,115,4)):
        for y,h in((16,8-(i%3==1)),(27,8-(i%2))):
            c='CB'[(i+y)%2];g.box(x,y-h,x+2,y,c).box(x+1,y-h+2,x+1,y-h+3,'L')
    d=turn(side__(t,stripes=True));shadow(g,d,7,26);draw(g,d,7,26)
    draw(g,{k:{'W':'w','s':'t'}.get(c,c) for k,c in cells(fbase(True)).items()},53,17)
    g.put(tone('''
.....oooooooo.....
...oooooooooooo...
..ooooooXXoooooo..
..ooooooXXoooooo..
..qqqqqqqqqqqqqq..
.################.
...############...
''',DIE),53,11)
    desk(g,34,88,42);paper(g,43,42);g.put(STAMP,70,36);return g
def end_():
    g=kitchen_(False);f=fridge(True)
    for (x,y),c in cells(f).items():g.box(x,y,x,y,c)
    for y in range(50,63):
        a=12+(y-50)//3;b=36+(y-50)*2
        for x in range(a,b):
            if (x+y)%2 or y<53 and x<34:g.box(x,y,x,y,'l')
    c=load('sprite - cat sitting.png')
    for y,r in enumerate(c):
        for x,k in enumerate(r):
            if k!='.' and y<13:g.box(46+x,44+y,46+x,44+y,k)
            if k=='Y':g.box(46+x,43+y,46+x,43+y,k)
    g.put('.........##\n........##.\n#########..\n########...',56,53);return g
HOME_BOX,LIVING_BOX,SHOP_BOX,TABLE_BOX,SEAT_BOX=(36,22,83,61),(36,16,67,61),(0,23,25,61),(37,18,56,45),(4,23,28,61)
WAITER_BOX=(3,0,21,33)
def everything():
    room_(kitchen_(True),GRAYS,'kitchen_day');room_(kitchen_(False),GRAYS,'kitchen_night')
    for n,o in(('fridge_open',True),('fridge_closed',False)):save(picture(fridge(o),GRAYS,*FRIDGE),n)
    sheet([standing,cooking_],GRAYS,HOME_BOX,'heimatlos_kitchen')
    save(picture(pan(),GRAYS,74,28,93,30),'pan');save(picture(steam(),GRAYS,1,0,7,6),'steam')
    room_(living_(True),GRAYS,'living_day');room_(living_(False),GRAYS,'living_night')
    sheet([sitting,reading_,petting_],GRAYS,LIVING_BOX,'heimatlos_living')
    save(picture(vest(),GRAYS,73,9,82,20),'vest');save(picture(sill_cat(),GRAYS,13,19,24,38),'cat')
    b=G();b.put('5555555555\n6XXXXXXXXX\n5555555555',0,0);save(picture(b,GRAYS,0,0,9,2),'book')
    room_(foyer_(),GRAYS,'foyer_day');room_(foyer_(),GRAYS,'foyer_night');save(picture(shopping_bag(),GRAYS,0,0,9,14),'shopping_bag')
    room_(store_(),GRAYS,'store');sheet([shopper(True),shopper(False)],GRAYS,SHOP_BOX,'heimatlos_store')
    save(picture(carrying_arm(),GRAYS,11,42,24,49),'basket_arm')
    save(picture(basket_('handle'),GRAYS,0,0,13,5),'basket_handle');save(picture(basket_('front'),GRAYS,0,0,13,5),'basket')
    save(picture(big_basket('handle'),GRAYS,1,0,22,8),'big_basket_handle');save(picture(big_basket('front'),GRAYS,0,0,23,7),'big_basket')
    room_(cafeteria_(),GRAYS,'cafeteria');sheet([at_table(True),at_table(False)],GRAYS,TABLE_BOX,'heimatlos_cafeteria')
    save(picture(soup(),GRAYS,0,0,14,9),'soup');people_front()
    room_(restaurant_(),RESTAURANT,'restaurant');sheet([waiter,with_plate,waiter_front,lambda t:waiter_front(t,True)],RESTAURANT,WAITER_BOX,'heimatlos_waiter')
    save(picture(plate(),RESTAURANT,0,0,16,1),'plate');save(picture(salad(),RESTAURANT,0,0,14,9),'salad')
    save(picture(chair(),RESTAURANT,0,0,15,11),'chair');save(picture(round_table(),RESTAURANT,0,0,35,25),'round_table')
    room_(interview_(),GRAYS,'interview');sheet([seated_(True),seated_(False)],GRAYS,SEAT_BOX,'heimatlos_interview')
    for n,f in(('cell',cell_),('office',office_)):
        im=Image.new('RGB',(2*WW,HH))
        for t in(0,1):im.paste(picture(f(t),GRAYS,X0,Y0,X1,Y1).convert('RGB'),(t*WW,0))
        save(im,n)
    room_(end_(),GRAYS,'end')
    for n in('apple','banana','mushroom','bread','eggs','pizza','egg','sausage','milk'):
        t=scenes.FOOD[n];t=t.split('\n') if isinstance(t,str) else t;w,h=max(map(len,t)),len(t);g=G();g.put(t,0,0);save(picture(g,GRAYS,0,0,w-1,h-1),'food/'+n)
def menus():   # the pictures on the buttons of the menu
    def cut(im,x,y,w,h):return im.crop((x-X0,y-Y0,x-X0+w,y-Y0+h))
    cell=picture(cell_(1),GRAYS,X0,Y0,X1,Y1).convert('RGB')
    cut(cell,9,-9,78,78).save(IMG+'small.png');cut(cell,-36,0,168,66).save(IMG+'wide.png')
    g=kitchen_(True)
    for d in(fridge(True),standing(1)):
        for (x,y),c in cells(d).items():g.box(x,y,x,y,c)
    for n,x,f in(('apple',19,29),('egg',14,46),('milk',24,46)):stand(g,n,x,f)
    cut(picture(g,GRAYS,X0,Y0,X1,Y1).convert('RGB'),0,-9,78,78).save(IMG+'small_home.png')
    g=restaurant_()
    im=picture(g,RESTAURANT,X0,Y0,X1,Y1);me=picture(waiter_front(1),RESTAURANT,3,0,21,33).resize((28,51),0);im.alpha_composite(me,(57-X0,12-Y0))
    cut(im.convert('RGB'),44,-8,78,78).save(IMG+'small_waiter.png')
if __name__=='__main__':everything();menus()
