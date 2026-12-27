# The other 23 accessories in the new style, drawn from the side and facing left.
from paths import *
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from test6 import *
from turns import mix,STORES,BLUE,WORD
CASES={}
def acc(name,noun,english,col,tall=None,arm=17,head=False):
    def add(f):CASES[name]=(noun,english,col,tall,arm,head,f);return f
    return add
def art(t,col):return tone(t,col)
def hat(name,noun,english,col,x,bottom,t,tall=None):   # bottom is the hat's last row on a taller head
    n=len(t.strip('\n').split('\n'))
    CASES[name]=(noun,english,col,tall,17,True,lambda p,u:p.put(art(t,col),x,bottom-n+1+(1-u)))
hat('bowler','die Melone','bowler',DIE,5,2,'''
.....ooooooo.....
...ooooooooooo...
..ooooooooooooo..
..ooooooooooooo..
..ooooooooooooo..
..qqqqqqqqqqqqq..
ooooooooooooooooo
.ooooooooooooooo.
''',True)
hat('top_hat','der Zylinder','top hat',DER,5,2,'''
..ooooooooooooo..
...ooooooooooo...
...oqooooooooo...
...oqooooooooo...
...oqooooooooo...
...oqooooooooo...
...ooooooooooo...
...qqqqqqqqqqq...
...qqqqqqqqqqq...
ooooooooooooooooo
.ooooooooooooooo.
''',True)
hat('tirol_hat','der Tirolerhut','Tyrolean hat',DER,5,2,'''
..............qq.
.............qqq.
.............qqq.
....oooo.....qq..
...ooooooooo.qq..
..ooooooooooooq..
..ooooooooooooq..
..qoqoqoqoqoqoq..
oooooooooooooooo.
.oooooooooooooooo
''',True)
hat('sun_hat','der Sonnenhut','sun hat',DER,2,3,'''
.......ooooooooo.......
......ooooooooooo......
......ooooooooooo......
......qqqqqqqqqqq......
......qqqqqqqqqqq......
..ooooooooooooooooooo..
ooooooooooooooooooooooo
oooo...............oooo
''',False)
hat('straw_hat','der Strohhut','straw hat',DER,4,2,'''
....oqoqoqoqoqo....
....qoqoqoqoqoq....
....oqoqoqoqoqo....
....ooooooooooo....
....ooooooooooo....
oooqoqoqoqoqoqoqooo
.oqoqoqoqoqoqoqoqo.
''')
hat('beanie','die Mütze','beanie',DIE,6,3,'''
......qqq......
.....qqqqq.....
......qqq......
....ooooooo....
..ooooooooooo..
.ooooooooooooo.
.ooooooooooooo.
ooqoqoqoqoqoqoo
ooqoqoqoqoqoqoo
ooqoqoqoqoqoqoo
''')
hat('baseball_cap','die Baseballkappe','baseball cap',DIE,1,3,'''
...........qq......
........oooooooo...
.......oooooooqooo.
......oooooooooqooo
......oooooooooqooo
......oooooooooqooo
.ooooooooooooooqooo
qqqqqqqqqqqooooooo.
''')
hat('beret','die Baskenmütze','beret',DIE,6,2,'''
.........q........
......oooooooo....
..oooooooooooooo..
.ooooooooooooooooo
oooooooooooooooooo
.oooooooooooooooqq
..qqqqqqqqqqqqq...
''')
hat('hard_hat','der Schutzhelm','hard hat',DER,3,2,'''
........qqqq.......
......oooqqooo.....
.....ooooqqoooo....
....oooooqqooooo...
....oooooqqooooo...
....oooooqqooooo...
...oooooooooooooo..
.qqqqqqqqqqqqqqqqq.
''')
hat('party_hat','der Partyhut','party hat',DER,8,1,'''
....qqq....
....qqq....
.....o.....
....ooo....
....oqo....
...ooooo...
...ooooo...
..oqoooqo..
..ooooooo..
.ooooqoooo.
.ooooooooo.
.qqqqqqqqq.
''')
hat('chef_hat','die Kochmütze',"chef's hat",DIE,5,2,'''
....oooo.oooo....
..ooooooooooooo..
.ooooooooooooooo.
.ooooooooooooooo.
.ooooooooooooooo.
..oooqoooqoooqo..
...ooqoooqoooq...
...ooqoooqoooq...
...qqqqqqqqqqq...
...ooooooooooo...
...ooooooooooo...
''')
hat('crown','die Krone','crown',DIE,7,2,'''
o.....o.....o
oo...ooo...oo
ooo.ooooo.ooo
ooooooooooooo
ooqoooqoooqoo
ooooooooooooo
qqqqqqqqqqqqq
''')
hat('hair_bow','die Haarschleife','hair bow',DIE,12,1,'''
oo.....oo
oooo.oooo
oooqqqooo
oooqqqooo
oooo.oooo
oo.....oo
''',False)
hat('flower','die Blume','flower',DIE,12,3,'''
...ooo...
...ooo...
ooooqoooo
oooqqqooo
.ooqqqoo.
.oooqooo.
.ooo.ooo.
''',False)
hat('headphones','der Kopfhörer','headphones',DER,13,10,'''
.ooo.
.ooo.
.ooo.
.ooo.
.ooo.
.ooo.
ooooo
oqqqo
oqqqo
oqqqo
ooooo
.ooo.
''')
@acc('monocle','das Monokel','monocle',DAS,True)
def _(p,u):
    n=5+u;p.put(art('.oooo.\n'+'o....o\n'*n+'.oooo.',DAS),8,4-u)
    for x,y in((13,11),(13,12),(13,13),(12,14),(12,15),(11,16)):p.box(x,y,x,y,'5')
@acc('eye_patch','die Augenklappe','eye patch',DIE)
def _(p,u):
    for x,y in((6,5),(7,4),(14,4),(15,4),(16,3),(17,3),(18,3),(19,2)):p.box(x,y+1-u,x,y+1-u,'4')
    p.put(art('oooooo\n'*(5+u)+'.oooo.\n..oo..',DIE),8,5-u)
@acc('pipe','die Pfeife','pipe',DIE,True)
def _(p,u):p.put(art('''
qqqq....
oooo....
oooo..oo
ooooooo.
.oooo...
''',DIE),-1,9)
@acc('tie','die Krawatte','tie',DIE,True)
def _(p,u):p.put(art('''
.oo
.qq
.oo
ooo
ooo
ooo
ooo
ooo
ooo
.o.
''',DIE),7,14)
@acc('bow_tie','die Fliege','bow tie',DIE,True)
def _(p,u):p.put(art('''
oo..oo
oooqoo
oooqoo
oo..oo
''',DIE),6,14)
@acc('scarf','der Schal','scarf',DER)
def _(p,u):p.put(art('''
..ooooooooo.
.ooooooooooo
ooooooooooo.
.qqqooooo...
.ooo........
.qqq........
.ooo........
.qqq........
.ooo........
.o.o........
''',DER),6,13)
@acc('apron','die Schürze','apron',DIE)
def _(p,u):
    p.put(art('''
....o.....
...o......
.oooo.....
.oooo.....
.oooo.....
.oooo.....
qqqqq....q
ooooo...oo
ooooo...oo
ooooo....o
oooooooooo
oooooooooo
oooooooooo
.qqqqqqqqq
''',DIE),7,15);p.box(12,14,12,14,'3')
    p.box(11,24,14,26,'W');p.box(14,26,14,26,'s');p.box(11,24,11,26,'3')
    p.put(art('.oo\nqo.\n.oo\n..o',DIE),18,20)
@acc('handbag','die Handtasche','purse',DIE,False,14)
def _(p,u):p.put(art('''
...qqqqq...
..q.....q..
..q.....q..
.ooooooooo.
ooooooooooo
ooooooooooo
qqqqqoqqqqq
ooooooooooo
.ooooooooo.
''',DIE),7,22);p.box(11,21,13,23,'W');p.box(13,23,13,23,'s')
def figure(name,tall):
    noun,en,col,t,arm,head,f=CASES[name];tall=t if t is not None else tall
    p=base(E1 if tall else E5,tall);p.put(ARM,11,arm);f(p,int(tall));return own(p)
def sheet(names,cols=6,z=9,cw=40,ch=62,seed=5,other=False):
    import random;R=random.Random(seed);BGc={k:mix(STORES['m45'][k],BLUE[k],.5) for k in 'ABCD'}
    rows_=-(-len(names)//cols);im=Image.new('RGB',(cols*cw*z,rows_*ch*z),'#'+BGc['C']);d=ImageDraw.Draw(im)
    f1=ImageFont.truetype(pr.FONT,int(z*3.6));f2=ImageFont.truetype(pr.FONT,int(z*2.8))
    for n in range(rows_*cols):
        cx,cy=n%cols*cw,n//cols*ch;k=names[min(n,len(names)-1)];tall=(R.random()<.5)!=other;p=flip(figure(k,tall));st=[max(-5,min(5,round(R.gauss(0,1.75)))) for _ in 'ab'];b,s=color(*st)
        d.rectangle((cx*z,(cy+ch-13)*z,(cx+cw)*z-1,(cy+ch)*z-1),fill='#0c0f1a');d.rectangle((cx*z,(cy+ch-20)*z,(cx+cw)*z-1,(cy+ch-13)*z-1),fill='#'+BGc['B'])
        if n>=len(names):continue
        m={'#':'0c0f1a','k':'252a3d','W':'ecedf0','s':'bec1ca','w':b,'t':s,**{a:PAL.get(v,v) for a,v in WORD.items()}}
        X,Y=cx+8,cy+ch-13-35;xs=[i+p.x0 for i,c in enumerate(p.g[31-p.y0]) if c=='#'];l,q=X+min(xs),X+max(xs)
        for yy,lo,hi in((31,l-1,q+1),(32,l-2,q+2),(33,l,q)):d.rectangle((lo*z,(Y+yy)*z,(hi+1)*z-1,(Y+yy+1)*z-1),fill='#'+BGc['A'])
        for j,r in enumerate(p.g):
            for i,c in enumerate(r):
                if c and c!='.':x=X+i+p.x0;y=Y+j+p.y0;d.rectangle((x*z,y*z,(x+1)*z-1,(y+1)*z-1),fill='#'+m[c])
        d.text(((cx+cw/2)*z,(cy+ch-8.5)*z),CASES[k][0],font=f1,fill='#ecedf0',anchor='mm');d.text(((cx+cw/2)*z,(cy+ch-4)*z),CASES[k][1],font=f2,fill='#a3abc5',anchor='mm')
    return im
ORDER=['bowler','top_hat','tirol_hat','hard_hat','party_hat','chef_hat','sun_hat','straw_hat','beanie','baseball_cap','beret','crown','hair_bow','flower','headphones','monocle','eye_patch','pipe','tie','bow_tie','scarf','apron','handbag']
if __name__=='__main__':
    assert len(ORDER)==23==len(CASES);im=sheet(ORDER);im.save(MOCKUPS+'sheet23.png');print(im.size)
    CASES={k:(*v[:3],None,*v[4:]) for k,v in CASES.items()};sheet(ORDER,8,5,34,62,other=True).save(MOCKUPS+'sheet23-other-heads.png')
