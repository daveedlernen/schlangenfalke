from paths import *
from PIL import Image
D=START
P={'#':'0c0f1a','k':'252a3d','K':'383d51','A':'414d79','B':'5c6998','C':'7987b7','D':'9eabd6','s':'bbc3dd','W':'eaeefb','R':'e82630','r':'a4142c','Y':'ffc414','y':'d68a08','m':'966a7c'}
INV={v:k for k,v in P.items()}
# The rooms in the game's pictures, from dark to light, with the wall as C, and l for the light from the fridge in the dark.
# The game shows them in the shades of a place's wall color. These are the same as in palette.gd, and nothing else may have them.
GRAYS={'A':'303030','B':'585858','C':'808080','D':'a8a8a8','L':'d0d0d0','l':'6c6c6c'}
ACC={'yellow':('c99b4a','8f6a32'),'pink':('c98099','8f5470'),'purple':('8f5c8c','623d66'),'teal':('74b09f','4a8079'),'orange':('c0714a','874a36'),'green':('8ba35c','5d7440')}
def load(f):
    im=Image.open(D+f).convert('RGBA');p=im.load()
    return [[INV['%02x%02x%02x'%p[x,y][:3]] if p[x,y][3] else '.' for x in range(im.width)] for y in range(im.height)]
def rows(t):return [list(r) for r in t.strip('\n').split('\n')]
class S:
    """A sheet of letters. Rows and columns can start below zero, for tall hats."""
    def __init__(s,x0=-6,y0=-12,w=36,h=46):s.x0,s.y0=x0,y0;s.g=[['.']*w for _ in range(h)]
    def put(s,t,x,y,flip=False):
        for j,r in enumerate(rows(t) if isinstance(t,str) else t):
            for i,c in enumerate(r[::-1] if flip else r):
                X,Y=x+i-s.x0,y+j-s.y0
                if c not in'. ' and 0<=Y<len(s.g) and 0<=X<len(s.g[0]):s.g[Y][X]=None if c=='_' else c
        return s
    def box(s,x0,y0,x1,y1,c):return s.put([[c]*(x1-x0+1) for _ in range(y1-y0+1)],x0,y0)
def paint(scene,fig,x,y,col=None,shadow=True):
    """fig is a sheet; x,y is where its 0,0 goes; o and q are the person's own color, light and dark"""
    a,b=ACC[col] if col else ('ffffff','ffffff');h,w=len(scene),len(scene[0])
    if shadow:
        r=fig.g[31-fig.y0];xs=[i+fig.x0 for i,c in enumerate(r) if c in('#',)]
        if xs:
            l,q=x+min(xs),x+max(xs)
            for yy,lo,hi in((31,l-1,q+1),(32,l-2,q+2),(33,l,q)):
                for X in range(lo,hi+1):
                    if 0<=X<w and 0<=y+yy<h:scene[y+yy][X]='A'
    for j,r in enumerate(fig.g):
        for i,c in enumerate(r):
            X,Y=x+i+fig.x0,y+j+fig.y0
            if c and c!='.' and 0<=X<w and 0<=Y<h:scene[Y][X]=a if c=='o' else b if c=='q' else c
def image(scene,z,extra={}):
    im=Image.new('RGB',(len(scene[0]),len(scene)));p=im.load();Q={**P,**extra}
    for y,r in enumerate(scene):
        for x,c in enumerate(r):
            c=Q.get(c,c);p[x,y]=tuple(int(c[i:i+2],16) for i in(0,2,4))
    return im.resize((im.width*z,im.height*z),0)
def side(images,gap=16,bg='0c0f1a'):
    w=sum(i.width for i in images)+gap*(len(images)-1);o=Image.new('RGB',(w,max(i.height for i in images)),'#'+bg);x=0
    for i in images:o.paste(i,(x,0));x+=i.width+gap
    return o
def stack(images,gap=16,bg='0c0f1a'):
    o=Image.new('RGB',(max(i.width for i in images),sum(i.height for i in images)+gap*(len(images)-1)),'#'+bg);y=0
    for i in images:o.paste(i,(0,y));y+=i.height+gap
    return o
def empty_store():
    g=load('store - shift.png')
    for y in range(20,64):
        for x in range(31,62):
            g[y][x]=g[y][34] if y<26 else {**{k:'C' for k in range(26,37)},37:'B',38:'B',39:'B',40:'A'}.get(y,'B')
    for y in range(57,60):
        for x in range(62,96):g[y][x]='B'
    return g
# groceries: e/f bread light and dark, h/i bag front and side, j print on the bag, l inside of the bag
BAG=[r[:10] for r in load('sprite - customer.png')]
def groceries():
    o=[]
    for y,r in enumerate(BAG):
        n=[]
        for x,c in enumerate(r):
            if y<=15 and x<=5 and c in'DB':c={'D':'e','B':'f'}[c]
            elif y<=15 and x>=4 and c in'DC' and y>=14:c='l'
            elif y in(23,24,25) and x<3:c=c
            elif y>=16 and c in'sABD':c={'s':'h','A':'j','B':'j','D':'i'}[c]
            elif y<14 and x>5:c='.'
            n.append(c)
        o.append(n)
    return o
