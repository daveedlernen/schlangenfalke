from paths import *
from kit import *
import people as pe
# every letter is a material; each version says which color it gets
BASE={'#':'0c0f1a','k':'252a3d','A':'414d79','B':'5c6998','C':'7987b7','D':'9eabd6','s':'bbc3dd','W':'eaeefb','R':'e82630','r':'a01a21',
 'e':'a8794f','f':'6a4c32','h':'d3c8b8','i':'9f978b','j':'857a70','l':'5c5450'}
PLAIN={'yellow':('c99b4a','8a6b33'),'pink':('c98099','8a586a'),'green':('8ba35c','5e6e3e'),'purple':('8f5c8c','613e5f'),'teal':('74b09f','4d756a'),'orange':('c0714a','824d32')}
# hue shifting: the light side leans to yellow, the dark side leans to blue and purple
SHIFT={'#':'100d20','k':'2c2c50','A':'443f7c','B':'5a669c','C':'7592b9','D':'a4c7d4','s':'b7aed6','W':'f5efe0','R':'ee352a','r':'93184f',
 'e':'bd8a4e','f':'6d3f50','h':'ddd2b8','i':'9484a0','j':'7f6a80','l':'544663'}
SHIFTED={'yellow':('d3a849','8a5350'),'pink':('d58a8f','7d5290'),'green':('9cab58','43706a'),'purple':('9d5f86','514684'),'teal':('82bd9c','41688f'),'orange':('cc8047','85405c')}
EDGE={'W':'2f3563','s':'2f3563','D':'2f3563','R':'4d0d1c','r':'4d0d1c','#':'1b2142','k':'1b2142','e':'402a19','f':'402a19','h':'4a423c','i':'4a423c','j':'4a423c','l':'4a423c'}
EDGES={'yellow':'47331a','pink':'4c2838','green':'2d3a1d','purple':'331c35','teal':'1f3f3c','orange':'4a2415'}
def scene(figs,outline=False,base=None):
    g=[list(r) for r in (base or empty_store())]
    h,w=len(g),len(g[0])
    for f,x,y,col in figs:
        row=f.g[31-f.y0];xs=[i+f.x0 for i,c in enumerate(row) if c=='#'];l,q=x+min(xs),x+max(xs)
        for yy,lo,hi in((31,l-1,q+1),(32,l-2,q+2),(33,l,q)):
            for X in range(lo,hi+1):
                if 0<=X<w:g[y+yy][X]='A'
    for f,x,y,col in figs:
        on={(x+i+f.x0,y+j+f.y0):('s' if c=='D' else c) for j,r in enumerate(f.g) for i,c in enumerate(r) if c and c!='.'}
        if outline:
            for (X,Y),c in on.items():
                for a,b in((0,-1),(-1,0),(1,0),(0,1)):
                    n=(X+a,Y+b)
                    if n not in on and 0<=n[0]<w and 0<=n[1]<h:
                        old=g[n[1]][n[0]]
                        new=('edge',c if c in'oq' else c,col)
                        # where two colors meet, the colored one wins over black
                        if not(isinstance(old,tuple) and old[0]=='edge' and old[1] not in'#k'):g[n[1]][n[0]]=new
        for (X,Y),c in on.items():
            if 0<=X<w and 0<=Y<h:g[Y][X]=('own',c,col) if c in'oq' else c
    return g
def color(g,z,base,own):
    im=Image.new('RGB',(len(g[0]),len(g)));p=im.load()
    for y,r in enumerate(g):
        for x,c in enumerate(r):
            if isinstance(c,tuple):
                if c[0]=='own':h=own[c[2]]['oq'.index(c[1])]
                else:h=EDGES[c[2]] if c[1] in'oq' else EDGE[c[1]]
            else:h=base[c]
            p[x,y]=tuple(int(h[i:i+2],16) for i in(0,2,4))
    return im.resize((im.width*z,im.height*z),0)
def sp(n):return S().put(load(n),0,0)
FRONT,SIDE=sp('sprite - greeter front.png'),sp('sprite - greeter side.png')
OPEN=[(FRONT,39,26,None)]
def leave(c):return [(SIDE,32,26,None),(dict(pe.ALL)[c](),59,26,c)]
VERS={'no-outline':(False,BASE,PLAIN),'dark-color-outline':(True,BASE,PLAIN),'hue-shifting':(False,SHIFT,SHIFTED)}
def strip(v,z=7):
    o,b,a=VERS[v];return side([color(scene(f,o),z,b,a) for f in(OPEN,leave('yellow'),leave('pink'))])
if __name__=='__main__':
    import sys
    t=[strip(v) for v in VERS]
    for v,i in zip(VERS,t):i.save(CHECK+f't-{v}.png')
    stack(t).save(CHECK+'three.png')
