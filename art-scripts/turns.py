from paths import *
from kit import *
import people as pe
from three import FRONT,SIDE
from PIL import ImageFont,ImageDraw
import sys
FONT=FONTS+'Lora.woff2'
# 1 2 der, 3 4 die, 5 6 das: light and dark
WORD={'1':'003153','2':'2c5f88','3':'b5343a','4':'7d2029','5':'5aa566','6':'33704a'}
FIG={'#':'121114','k':'2b2a30','s':'c3bcab','W':'efeadc','R':'e82630','r':'a01a21','e':'a8794f','f':'6a4c32','h':'d8cdb6','i':'a3967f','j':'857a70','l':'5c5450'}
def mix(a,b,t):return ''.join('%02x'%round(int(a[i:i+2],16)*(1-t)+int(b[i:i+2],16)*t) for i in(0,2,4))
GRAY={'A':'413e39','B':'615d54','C':'868174','D':'b0ab99'};BLUE={k:P[k] for k in 'ABCD'}
STORES={**{f'm{n}':{k:mix(GRAY[k],BLUE[k],n/100) for k in GRAY} for n in(30,45,60)},'taupe':{'A':'413e39','B':'615d54','C':'868174','D':'b0ab99'},
        'graygreen':{'A':'3c403a','B':'5c6156','C':'83877a','D':'aeb0a0'}}
def tone(t,m):return t.translate(str.maketrans(m))
DER,DIE,DAS={'o':'1','q':'2'},{'o':'3','q':'4'},{'o':'5','q':'6'}
def retone(p,m):
    for r in p.g:
        for i,c in enumerate(r):
            if c in m:r[i]=m[c]
    return p
def old_man():   # flat cap, beard, umbrella; looks left here
    p=S();pe.skull(p,6,1)
    p.box(8,14,13,14,'#');p.box(8,15,17,24,'#');pe.legs(p,8)
    p.box(17,17,18,26,'#');p.box(16,24,18,26,'#')
    p.put('''
.........kk
........##k
......####k
...######k.
########k..
######kk...
''',5,18)
    p.put(tone('''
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
..oqo.
...o..
...o..
''',DER),-3,17)
    p.box(-1,20,2,22,'W');p.box(0,22,0,22,'s');p.box(3,21,6,22,'#')
    p.put(tone('''
......ooooooo....
...oooooooooooo..
..oooooooooooooo.
oooooooooooooooo.
qqqqqqqooooooooo.
.......qqqqqqqq..
''',DIE),4,-1)
    return p
def old_woman():   # headscarf, sunglasses, full bag
    p=S();q=pe.carrier();f=pe.scarf()
    for j in range(len(p.g)):
        for i in range(len(p.g[0])):
            y=j+p.y0;x=i+p.x0
            c=f.g[j][i]
            if y>=17 and x>=12:c=q.g[j][i]   # no handbag
            p.g[j][i]=c
    retone(p,DAS)
    p.put(tone('''
.ooooo..
oo#W#oooo
oo###o...
oo###o...
.ooooo...
''',DIE),6,5)
    return p
def flip(p,w=24):
    o=S(x0=w-1-(p.x0+len(p.g[0])-1),y0=p.y0,w=len(p.g[0]),h=len(p.g));o.g=[r[::-1] for r in p.g];return o
def scene(figs):
    g=empty_store()
    for f,x,y in figs:
        xs=[i+f.x0 for i,c in enumerate(f.g[31-f.y0]) if c=='#'];l,q=x+min(xs),x+max(xs)
        for yy,lo,hi in((31,l-1,q+1),(32,l-2,q+2),(33,l,q)):
            for X in range(lo,hi+1):
                if 0<=X<96:g[y+yy][X]='A'
    for f,x,y in figs:
        for j,r in enumerate(f.g):
            for i,c in enumerate(r):
                X,Y=x+i+f.x0,y+j+f.y0
                if c and c!='.' and 0<=X<96 and 0<=Y<64:g[Y][X]={'D':'s'}.get(c,c)
    return g
T1=lambda:scene([(flip(SIDE),35,26),(flip(old_man()),5,26)])
T2=lambda:scene([(SIDE,43,26),(old_woman(),69,26)])
def shot(g,store,text,z=12):
    m={**FIG,**WORD,**STORES[store]};im=Image.new('RGB',(96,64));p=im.load()
    for y,r in enumerate(g):
        for x,c in enumerate(r):h=m[c];p[x,y]=tuple(int(h[i:i+2],16) for i in(0,2,4))
    im=im.resize((96*z,64*z),0);o=Image.new('RGB',(im.width,im.height+z*17),'#'+FIG['#']);o.paste(im,(0,0))
    ImageDraw.Draw(o).text((o.width//2,im.height+z*8.5),text,font=ImageFont.truetype(FONT,z*3),fill='#'+FIG['W'],anchor='mm');return o
TEXTS=('An old man comes in out of the rain.','An old woman is on her way out.')
if __name__=='__main__':
    O=MOCKUPS
    t=[shot(f(),'m45',x,12) for f,x in zip((T1,T2),TEXTS)]
    for n,i in zip(('turn-1-second-pass','turn-2-second-pass'),t):i.save(O+n+'.png')
    side(t).save(CHECK+'turns.png')
