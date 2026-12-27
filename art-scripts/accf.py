# Every accessory from the front, and the 16 that were there first from the front and the side.
from paths import *
from acc import *
import acc
FR={}
def fbase(tall,arms=True):   # a customer from the front, with both arms down
    p=S(x0=-6,y0=-14,w=36,h=48);q=fr(PLAIN,'tall') if tall else front(E5[1],E5[1],E5[0])
    for j,r in enumerate(q.g):
        for i,c in enumerate(r):
            if j+q.y0<=12 and i+q.x0<=15 and c not in(None,'.'):p.box(i+q.x0,j+q.y0,i+q.x0,j+q.y0,c)
    p.box(6,13,11,13,'#');p.box(4,14,13,14,'#');p.box(3,15,14,15,'#');p.box(2,16,15,22,'#');p.box(4,23,13,26,'#')
    p.box(4,27,7,29,'#');p.box(10,27,13,29,'#');p.box(3,30,7,31,'#');p.box(10,30,14,31,'#')
    if arms:
        p.box(4,17,4,23,'k');p.box(13,17,13,23,'k');p.box(2,23,3,25,'W');p.box(14,23,15,25,'W');p.box(15,24,15,25,'s')
    return p
def fhat(k,bottom,t,x=None):
    L=t.strip('\n').split('\n');w=max(map(len,L));X=9-w//2 if x is None else x
    FR[k]=lambda p,u:p.put(art(t,CASES[k][2]),X,bottom-len(L)+1+(1-u))
def f(k):
    def add(g):FR[k]=g;return g
    return add
fhat('bowler',1,'''
......oooooo......
....oooooooooo....
...oooooooooooo...
...oooooooooooo...
...oooooooooooo...
...qqqqqqqqqqqq...
oooooooooooooooooo
.oooooooooooooooo.
''')
fhat('top_hat',1,'''
..oooooooooooooo..
...oooooooooooo...
...ooooooooooqo...
...ooooooooooqo...
...ooooooooooqo...
...ooooooooooqo...
...oooooooooooo...
...qqqqqqqqqqqq...
...qqqqqqqqqqqq...
oooooooooooooooooo
.oooooooooooooooo.
''')
fhat('tirol_hat',1,'''
.qq...............
.qqq..............
.qqq..............
..qq.ooo..ooo.....
..qqoooooooooo....
...qooooooooooo...
...qooooooooooo...
...oqoqoqqoqoqo...
oooooooooooooooooo
.oooooooooooooooo.
''')
fhat('hard_hat',1,'''
.......qqqq.......
.....oooqqooo.....
....ooooqqoooo....
...oooooqqooooo...
...oooooqqooooo...
...oooooqqooooo...
..oooooooooooooo..
.qqqqqqqqqqqqqqqq.
''')
fhat('party_hat',0,'''
....qqqq....
....qqqq....
.....oo.....
.....oo.....
....ooqo....
....oooo....
...oqoooo...
...oooooo...
..ooooooqo..
..ooqooooo..
.oooooooooo.
.qqqqqqqqqq.
''')
fhat('chef_hat',1,'''
....oooo..oooo....
..oooooooooooooo..
.oooooooooooooooo.
.oooooooooooooooo.
.oooooooooooooooo.
..ooqooqooqooqoo..
...oqooqooqooqo...
...oqooqooqooqo...
...qqqqqqqqqqqq...
...oooooooooooo...
...oooooooooooo...
''')
fhat('sun_hat',2,'''
.......oooooooooo.......
......oooooooooooo......
......oooooooooooo......
......qqqqqqqqqqqq......
......qqqqqqqqqqqq......
..oooooooooooooooooooo..
oooooooooooooooooooooooo
oooo................oooo
''')
fhat('straw_hat',1,'''
....oqoqoqoqoqoo....
....qoqoqoqoqoqo....
....oqoqoqoqoqoo....
....oooooooooooo....
....oooooooooooo....
oooqoqoqoqoqoqoqoooo
.oqoqoqoqoqoqoqoqoo.
''')
fhat('beanie',2,'''
......qqqq......
.....qqqqqq.....
......qqqq......
.....oooooo.....
...oooooooooo...
..oooooooooooo..
..oooooooooooo..
.oqooqooooqooqo.
.oqooqooooqooqo.
.oqooqooooqooqo.
''')
fhat('baseball_cap',2,'''
........qq........
.....oooooooo.....
...ooqooooooqoo...
..oooqooooooqooo..
..oooqooooooqooo..
..oooqooooooqooo..
..oooooooooooooo..
.qqqqqqqqqqqqqqqq.
qqqqqqqqqqqqqqqqqq
''')
fhat('beret',1,'''
.........q..........
......ooooooooooo...
..ooooooooooooooooo.
.ooooooooooooooooooo
.ooooooooooooooooooo
..ooooooooooooooooqq
..qqqqqqqqqqqqqq....
''',0)
fhat('crown',1,'''
o.....oo.....o
oo...oooo...oo
ooo.oooooo.ooo
oooooooooooooo
ooqoooqqoooqoo
oooooooooooooo
qqqqqqqqqqqqqq
''')
fhat('hair_bow',0,'''
oo.....oo
oooo.oooo
oooqqqooo
oooqqqooo
oooo.oooo
oo.....oo
''',9)
fhat('flower',1,'''
...ooo...
...ooo...
ooooqoooo
oooqqqooo
.ooqqqoo.
.oooqooo.
.ooo.ooo.
''',10)
fhat('headphones',9,'''
.....oooooooooo.....
...oooooooooooooo...
..ooo..........ooo..
..oo............oo..
..oo............oo..
..oo............oo..
..oo............oo..
oooo............oooo
qqoo............ooqq
qqoo............ooqq
qqoo............ooqq
oooo............oooo
.ooo............ooo.
''')
@f('monocle')
def _(p,u):
    p.put(art('.oooo.\n'+'o....o\n'*(5+u)+'.oooo.',DAS),9,3-u)
    for x,y in((15,10),(15,11),(14,12),(14,13),(13,14),(12,15),(11,16)):p.box(x,y,x,y,'5')
@f('eye_patch')
def _(p,u):
    for x,y in((8,2),(7,2),(6,1),(5,1),(4,0),(15,4)):p.box(x,y+1-u,x,y+1-u,'4')
    p.put(art('oooooo\n'*(5+u)+'.oooo.\n..oo..',DIE),9,4-u)
@f('pipe')
def _(p,u):p.put(art('''
....qqqq
....oooo
....oooo
ooo.oooo
.oooooo.
''',DIE),11,9)
@f('tie')
def _(p,u):p.put(art('''
oooo
.qq.
.oo.
oooo
oooo
oooo
oooo
oooo
oooo
.oo.
''',DIE),7,14)
@f('bow_tie')
def _(p,u):p.put(art('''
ooo....ooo
ooooqqoooo
ooooqqoooo
ooo....ooo
''',DIE),4,14)
@f('scarf')
def _(p,u):p.put(art('''
..oooooooooooo..
.oooooooooooooo.
..oooooooooooo..
.........qqqq...
.........oooo...
.........qqqq...
.........oooo...
.........qqqq...
.........oooo...
.........o..o...
''',DER),1,13)
@f('apron')
def _(p,u):p.put(art('''
..o....o..
..o....o..
.oooooooo.
.oooooooo.
.oooooooo.
.oooooooo.
.oooooooo.
qqqqqqqqqq
oooooooooo
ooqqqqqqoo
ooqooooqoo
ooqqqqqqoo
oooooooooo
oooooooooo
qqqqqqqqqq
''',DIE),4,14)
def held(p,y0=23,x1=15):p.box(14,y0,x1,y0+1,'W');p.box(x1,y0+1,x1,y0+1,'s')
def carried(p,x,t):   # a bag in the hand on the right, with the hand over the middle of its handle
    p.box(14,22,15,25,'_');p.put(art(t,DIE),x,24);p.box(14,22,15,24,'W');p.box(15,23,15,24,'s')
@f('handbag')
def _(p,u):
    carried(p,10,'''
..qqqqqq..
..q....q..
.oooooooo.
oooooooooo
qqqqooqqqq
oooooooooo
oooooooooo
.oooooooo.
''')
# ---- the 16 that were there first: side and front
def new(name,noun,english,col,side_,tall=None,arm=17):CASES[name]=(noun,english,col,tall,arm,False,side_)
PLU,TWO={'o':'p','q':'u'},{'o':'v','q':'V'}
def grab(fig,letters,keep=lambda x,y:True):return [(i+fig.x0,j+fig.y0,c) for j,r in enumerate(fig.g) for i,c in enumerate(r) if c and c in letters and keep(i+fig.x0,j+fig.y0)]
def stamp(p,px,dy=0):
    for x,y,c in px:p.box(x,y+dy,x,y+dy,c)
HELM=grab(helmet(),'12',lambda x,y:y<14)
def s_helmet(p,u):stamp(p,HELM,-u);(p.box(13,13,13,13,'1') if u else None)
FUR=art('''
.....qqqqqqqq....
...qqqqqqqqqqqq..
..qqqqqqqqqqqqqq.
..qqqqqqqqqqqqqq.
.ooqoooqoooqoooq.
oooooooooooooooo.
oooooooooooooooo.
ooqooooqooooqoooo
oqooooqooooqooooo
.oooooooooooooooo
............ooooo
............ooooo
...........oooqoo
...........ooqooo
...........oooooo
............ooooo
............qooo.
.............oo..
''',DIE)
CAP=art('''
......ooooooo....
...oooooooooooo..
..oooooooooooooo.
oooooooooooooooo.
qqqqqqqooooooooo.
.......qqqqqqqq..
''',DIE)
COW=art('''
......ooo..ooo......
.....oooooooooo.....
.....oooooooooo.....
.....oooooooooo.....
.....qqqqqqqqqq.....
o...oooooooooooo...o
oooooooooooooooooooo
.oooooooooooooooooo.
''',DER)
SCARF='''
......ooooooo.....
....ooooooooooo...
...ooooooooooooo..
..oooooooooooooooo
..qqqqqooooooooooo
.......qqooooooooo
.........qoooooooo
.........qoooooooo
.........qoooooooo
.........qoooooooo
.........qooooooo.
.........qooooooo.
.........qoooooo..
........qooooooo..
...qqqqooooooooo..
...ooqoooooooo....
..ooo.qooo........
..oo..............
'''.strip('\n').split('\n')
def s_scarf(p,u):p.put(art('\n'.join(SCARF[:7]+SCARF[7:8]*u+SCARF[7:]),DAS),5,-u)
def s_glasses(p,u):p.put(art('.oooo.\no....o\no....ooo\n'+'o....o\n'*(3+u)+'.oooo.',DIE),8,4-u)
def s_sun(p,u):p.put(art('.ooooo..\noo####oooo\n'+'oo####o\n'*(2+u)+'.ooooo.',DIE),6,5-u);p.box(7,5-u,7,5-u,'3')
def s_necklace(p,u):p.put(art('''
o....o
.o..o.
..oo..
..q...
''',DIE),8,14)
def s_backpack(p,u):
    stamp(p,grab(cyclist(0,E5,False),'12',lambda x,y:y>=14));p.box(9,17,16,21,'#');stamp(p,grab(cyclist(0,E5,False),'12kwt',lambda x,y:y>=14 and x<17))
def s_case(p,u):
    q=cowboy();stamp(p,grab(q,'34',lambda x,y:y>=20));p.box(11,21,13,23,'W');p.box(13,23,13,23,'s')
def s_balloon(p,u):
    q=balloon();stamp(p,[(x,y,'s' if c=='t' and x<0 else c) for x,y,c in grab(q,'12wtk#',lambda x,y:x<=7 and (y<13 and x<3 or y>=13))]+grab(q,'k',lambda x,y:y>=14))
def fwd(p,y=17):p.put(FORWARD,5,y)
def s_umbrella(p,u):
    fwd(p);p.put(art('''
.qq...
q..q..
...q..
......
......
......
..ooo.
.ooqoo
.ooqoo
.ooqoo
.ooqoo
..oqo.
..oqo.
...o..
...o..
''',DER),-3,17);p.box(-1,20,2,22,'W');p.box(0,22,0,22,'s');p.box(3,21,6,22,'#')
def s_cane(p,u):
    fwd(p);p.put(art('.oooo.\noqqqoo\noo..oo\n'+'....oo\n'*11+'....qq',DER),-4,17);p.box(-1,20,2,22,'W');p.box(0,22,1,22,'s');p.box(3,21,6,22,'#')
NONE='none'
new('bike_helmet','der Fahrradhelm','bike helmet',DER,s_helmet)
new('fur_hat','die Pelzmütze','fur hat',DIE,lambda p,u:p.put(FUR,4,-7-u))
new('flat_cap','die Schiebermütze','flat cap',DIE,lambda p,u:p.put(CAP,4,-2-u),True)
new('cowboy_hat','der Cowboyhut','cowboy hat',DER,lambda p,u:p.put(COW,3,-5-u))
new('headscarf','das Kopftuch','headscarf',DAS,s_scarf,False)
new('round_glasses','die Brille','glasses',DIE,s_glasses)
new('sunglasses','die Sonnenbrille','sunglasses',DIE,s_sun)
new('necklace','die Halskette','necklace',DIE,s_necklace,False)
new('backpack','der Rucksack','backpack',DER,s_backpack,None,NONE)
new('briefcase','die Aktentasche','briefcase',DIE,s_case,True,14)
new('balloon','der Luftballon','balloon',DER,s_balloon,None,NONE)
new('umbrella','der Regenschirm','umbrella',DER,s_umbrella,None,NONE)
new('cane','der Stock','cane',DER,s_cane,None,NONE)
def s_bag(p,u):
    q=pe.carrier();look(q,E1 if u else E5,bool(u));tu.retone(q,{'h':'3','i':'4','j':'4','l':'4'});p.g=q.g
new('shopping_bag','die Einkaufstasche','shopping bag',DIE,s_bag,None,NONE)
def s_gloves(p,u):
    q=gloves();p.g=q.g;p.x0,p.y0=q.x0,q.y0;tu.retone(p,{'5':'p','6':'u'})
new('gloves','die Handschuhe','gloves',PLU,s_gloves,True,NONE)
def s_yogurt(p,u):p.g=yogurt().g;tu.retone(p,{'1':'v','5':'v','2':'V','6':'V'})
new('yogurt','der/das Joghurt','yogurt',TWO,s_yogurt,False,NONE)
@f('bike_helmet')
def _(p,u):
    d=1-u
    for x,y0,y1 in((3,2,8),(4,9,10),(5,11,12)):
        for X in(x,17-x):p.box(X,y0+(d if y0==2 else 0),X,y1,'1')
    p.box(6,13,11,13,'1');p.put(art('''
.....oooooo.....
...oooooooooo...
..ooqqooooqqoo..
.oooqqooooqqooo.
.oooqqooooqqooo.
.oooqqooooqqooo.
oooooooooooooooo
.qqqqqqqqqqqqqq.
''',DER),1,-6+d)
fhat('fur_hat',11,'''
....qqqqqqqqqq....
..qqqqqqqqqqqqqq..
..qqqqqqqqqqqqqq..
.qqqqqqqqqqqqqqqq.
.oooooooooooooooo.
oooqooooqooooqoooo
ooooooqooooqoooooo
ooqooooooooooooqoo
.oooooooooooooooo.
oooo..........oooo
oqoo..........ooqo
oooo..........oooo
ooqo..........oqoo
oooo..........oooo
oqoo..........ooqo
oooo..........oooo
.ooo..........ooo.
.oo............oo.
''')
fhat('flat_cap',2,'''
.....oooooooo.....
...oooooooooooo...
.oooooooooooooooo.
oooooooooooooooooo
.oooooooooooooooo.
..qqqqqqqqqqqqqq..
...qqqqqqqqqqqq...
''')
fhat('cowboy_hat',1,'''
.......ooo....ooo.......
......oooooooooooo......
......oooooooooooo......
......oooooooooooo......
......oooooooooooo......
oo....qqqqqqqqqqqq....oo
oooo.oooooooooooooo.oooo
.oooooooooooooooooooooo.
...oooooooooooooooooo...
''')
@f('headscarf')
def _(p,u):p.put(art('''
.....oooooooo.....
...oooooooooooo...
..oooooooooooooo..
.ooooqqqqqqqqoooo.
.oooq........qooo.
'''+'oooq..........qooo\n'*(6+u)+'''oooo..........oooo
.oooo........oooo.
.ooooo......ooooo.
..oooooqqqqooooo..
.....ooqqqqoo.....
.....ooo..ooo.....
....ooo....ooo....
''',DAS),0,-1-u)
@f('round_glasses')
def _(p,u):
    p.put(art('.oooo..oooo.\n'+'o....oo....o\n'*(5+u)+'.oooo..oooo.',DIE),3,3-u)
    for x in(2,15):p.box(x,5,x,5,'3')
@f('sunglasses')
def _(p,u):p.put(art('.oooooooooooo.\noo####oo####oo\n'+'.o####oo####o.\n'*(2+u)+'..oooo..oooo..',DIE),2,4-u)
@f('necklace')
def _(p,u):p.put(art('''
o........o
.o......o.
..o....o..
...oooo...
....qq....
....qq....
''',DIE),4,14)
@f('backpack')
def _(p,u):
    for x in(0,16):p.box(x,15,x+1,25,'1')
    p.box(0,18,1,18,'2');p.box(16,18,17,18,'2')
    for x in(5,11):p.box(x,14,x+1,20,'2')
    p.box(4,21,5,21,'2');p.box(12,21,13,21,'2')
@f('briefcase')
def _(p,u):
    carried(p,9,'''
...qqqqqq...
...q....q...
oooooooooooo
oooooooooooo
ooooqqqqoooo
oooooooooooo
oooooooooooo
.oooooooooo.
''')
@f('balloon')
def _(p,u):
    for y in range(-1,23):p.box(19-(y>4)-(y>10)-(y>16),y,19-(y>4)-(y>10)-(y>16),y,'s')
    p.put(art('''
..ooooo..
.ooooooo.
ooooooqqo
ooooooqqo
oooooooqo
ooooooooo
ooooooooo
.ooooooo.
.ooooooo.
..ooooo..
...ooo...
....q....
''',DER),15,-13);held(p,23,16)
@f('umbrella')
def _(p,u):
    p.box(14,25,15,25,'_');p.put(art('''
...qq.
..q..q
..q...
..q...
..q...
.ooo..
ooqoo.
ooqoo.
ooqoo.
.oqo..
.oqo..
..o...
''',DER),14,20);held(p,23,16)
@f('cane')
def _(p,u):
    p.box(14,25,15,25,'_');p.put(art('.oooo.\nooqqqo\noo..oo\n'+'oo....\n'*8+'qq....',DER),15,20);held(p,23,16)
@f('shopping_bag')
def _(p,u):
    p.box(2,23,3,25,'_');p.box(14,23,15,25,'_');p.put('''
.ee.
eefe
efee
eefe
efee
''',9,13);p.put(art('''
qqqqqqqqqq
oooooooooq
oooqqqoooq
ooqqqqqooq
ooqqqqqooq
oooqqqoooq
oooooooooq
oooooooooq
oooooooooq
qqqqqqqqqq
''',DIE),4,18);p.box(2,22,4,24,'W');p.box(13,22,15,24,'W');p.box(13,24,15,24,'s')
@f('gloves')
def _(p,u):
    q=fr(PLAIN,'tall') if u else front(E5[1],E5[1],E5[0]);p.box(-6,13,29,33,'_');p.box(15,16,29,26,'_')
    for j,r in enumerate(q.g):
        for i,c in enumerate(r):
            x,y=i+q.x0,j+q.y0
            if c in(None,'.') or y<13 and x<=15:continue
            hand=y<=9 and x>15 or y>=23 and x<=3
            p.box(x,y,x,y,{'W':'p','s':'u'}.get(c,c) if hand else '#')
    p.box(18,10,20,10,'u');p.box(2,22,3,22,'u');p.box(4,17,4,23,'k')
@f('yogurt')
def _(p,u):
    p.box(2,23,3,25,'_');p.box(14,23,15,25,'_');p.put(art('''
qqqqqqqq
qooooooq
oooooooo
oWWooWWo
.WWWWWW.
.ooWWoo.
.oooooo.
.oooooo.
..qqqq..
''',TWO),5,14);p.box(4,20,5,22,'W');p.box(12,20,13,22,'W');p.box(5,22,12,22,'W');p.box(6,22,12,22,'s')
def ffigure(name,tall):
    t=CASES[name][3];tall=t if t is not None else tall
    p=fbase(tall);FR[name](p,int(tall))
    for r in p.g:
        for i,c in enumerate(r):r[i]={'W':'w','s':'t'}.get(c,c)
    return p
def sfigure(name,tall):
    noun,en,col,t,arm,head,g=CASES[name];tall=t if t is not None else tall
    if arm!=NONE:return figure(name,tall)
    p=base(E1 if tall else E5,tall);g(p,int(tall));return own(p)
EXTRA={'p':'d6910d','u':'95610b','v':'620654','V':'3a0333','e':'a8794f','f':'6a4c32'}
BGc={k:mix(STORES['m45'][k],BLUE[k],.5) for k in 'ABCD'}
def board(names,figs,cols,cw,ch,z,seed,at,cell=lambda n:n):   # figs(name, tall) gives the figures of one cell, and at says where each one stands
    import random;R=random.Random(seed);n_=-(-len(names)//cols);im=Image.new('RGB',(cols*cw*z,n_*ch*z),'#'+BGc['C']);d=ImageDraw.Draw(im)
    f1=ImageFont.truetype(pr.FONT,int(z*3.6));f2=ImageFont.truetype(pr.FONT,int(z*2.8))
    for n in range(n_*cols):
        cx,cy=n%cols*cw,n//cols*ch;d.rectangle((cx*z,(cy+ch-20)*z,(cx+cw)*z-1,(cy+ch-13)*z-1),fill='#'+BGc['B']);d.rectangle((cx*z,(cy+ch-13)*z,(cx+cw)*z-1,(cy+ch)*z-1),fill='#0c0f1a')
        tall=R.random()<.5
        if n>=len(names):continue
        k=names[n];b,s=color(*[max(-5,min(5,round(R.gauss(0,1.75)))) for _ in 'ab'])
        m={'#':'0c0f1a','k':'252a3d','W':'ecedf0','s':'bec1ca','w':b,'t':s,**EXTRA,**{a:PAL.get(v,v) for a,v in WORD.items()}}
        for p,x0 in zip(figs(k,tall),at):
            X,Y=cx+x0,cy+ch-13-35;xs=[i+p.x0 for i,c in enumerate(p.g[31-p.y0]) if c=='#'] or [8,17] if x0!=at[0] else [3,14];l,q=X+min(xs),X+max(xs)
            for yy,lo,hi in((31,l-1,q+1),(32,l-2,q+2),(33,l,q)):d.rectangle((lo*z,(Y+yy)*z,(hi+1)*z-1,(Y+yy+1)*z-1),fill='#'+BGc['A'])
            for j,r in enumerate(p.g):
                for i,c in enumerate(r):
                    if c and c!='.':x=X+i+p.x0;y=Y+j+p.y0;d.rectangle((x*z,y*z,(x+1)*z-1,(y+1)*z-1),fill='#'+m[c])
        d.text(((cx+cw/2)*z,(cy+ch-8.5)*z),CASES[k][0],font=f1,fill='#ecedf0',anchor='mm');d.text(((cx+cw/2)*z,(cy+ch-4)*z),CASES[k][1],font=f2,fill='#a3abc5',anchor='mm')
    return im
FIRST=['bike_helmet','fur_hat','flat_cap','cowboy_hat','headscarf','round_glasses','sunglasses','necklace','backpack','briefcase','umbrella','cane','balloon','shopping_bag','gloves','yogurt']
if __name__=='__main__':
    U=MOCKUPS
    a=board(ORDER,lambda k,t:[ffigure(k,t)],6,40,62,9,5,[11]);a.save(U+'front23.png')
    b=board(FIRST,lambda k,t:[ffigure(k,t),flip(sfigure(k,t))],4,64,66,9,8,[8,34]);b.save(U+'both16.png');print(a.size,b.size)
