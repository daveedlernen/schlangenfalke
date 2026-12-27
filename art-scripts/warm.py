from paths import *
import turns as t
from kit import load
from PIL import Image,ImageDraw,ImageFont
BG={k:t.mix(t.STORES['m45'][k],t.BLUE[k],.5) for k in 'ABCD'}
LAST=12
F=load('sprite - greeter front.png')
def person():   # same front view, arms down, no vest
    g=[]
    for y,r in enumerate(F):
        l=['#' if c in'Rr' else c for c in r[:9]]
        n=l+l[::-1]
        if y>=17:n=[('#' if c=='W' and 4<i<13 else c) for i,c in enumerate(n)]
        g.append(n)
    return g
def row(people,z,step=21,left=6):
    w=left*2+step*(len(people)-1)+18;base=load('store - shift.png')
    im=Image.new('RGB',(w,54));p=im.load();rgb=lambda h:tuple(int(h[i:i+2],16) for i in(0,2,4))
    for y in range(54):
        for x in range(w):p[x,y]=rgb(BG[{**{k:'C' for k in range(54)}, **{k:'B' for k in(27,28,29)},30:'A',**{k:'B' for k in range(31,54)}}[y]])
    for i,(g,bone,sh,*more) in enumerate(people):
        hole=more[0] if more else None
        X=left+i*step
        for yy,lo,hi in((47,2,15),(48,1,16),(49,3,14)):
            for x in range(lo,hi+1):p[X+x,yy]=rgb(BG['A'])
        for y,r in enumerate(g):
            for x,c in enumerate(r):
                if c!='.':p[X+x,16+y]=rgb({'#':'0c0f1a' if hole is None or y>LAST or x>15 else hole,'R':'e82630','r':'a4142c','W':'ecedf0' if y>=14 and 4<=x<=13 else bone,'s':sh}[c])
    im=im.resize((w*z,54*z),0);o=Image.new('RGB',(im.width,im.height+z*8),'#0c0f1a');o.paste(im,(0,0));d=ImageDraw.Draw(o);f=ImageFont.truetype(t.FONT,int(z*2.6))
    for i,(g,bone,sh,*m) in enumerate(people):d.text(((left+i*step+9)*z,im.height+z*4),'#'+(m[1] if len(m)>1 else bone),font=f,fill='#ecedf0',anchor='mm')
    return o
if __name__=='__main__':
    H=('ecedf0','bec1ca')
    W=[('efeadc','c3bcab'),('f0e7d0','c3b8a0'),('f0e3c3','c2b394'),('efdfb5','c0ae87'),('edd9a6','bda87a')]
    o=row([(F,*H)]+[(person(),*w) for w in W],14,step=24)
    o.save(MOCKUPS+'bone-warm-range.png');print(o.size);o.save(CHECK+'turns.png')
