# Four scenes closer to Grimbo (lospec.com/palette-list/grimbo, by Acid Burritos): rooms of several quiet hues.
from paths import *
import io,contextlib,math
with contextlib.redirect_stdout(io.StringIO()):
    from rooms import *
    from foods import NEWF,GENDER,grid,nouns
    from hues import lch
W_,Y_,O_,R_,K_,G3,G2,G1,B3,B2,B1,N_='dfe6e0 d9c277 c17b5c 85444a 4a363c 9ba15f 596e47 38453a a9bbcc 7687ab 444a65 222228'.split()
GRIMBO=[W_,Y_,O_,R_,K_,G3,G2,G1,B3,B2,B1,N_]
M=lambda a,b,c,d,l=W_:dict(A=a,B=b,C=c,D=d,L=l)
WALL=M(N_,B1,B2,B3);WALLG=M(N_,G1,G2,G3);FLOOR=M(N_,K_,R_,O_)
def mat(g,x0,y0,x1,y1,m):
    for y in range(max(y0,g.y0),min(y1,g.y0+len(g.g)-1)+1):
        for x in range(max(x0,g.x0),min(x1,g.x0+len(g.g[0])-1)+1):
            k=g.g[y-g.y0][x-g.x0]
            if k in m:g.g[y-g.y0][x-g.x0]=m[k]
def over(g,o):
    for (x,y),c in cells(o).items():g.box(x,y,x,y,c)
def food_(g,n,mid,floor):a=grid(n);g.put(a,round(mid-len(a[0])/2),floor-len(a)+1)
# each scene gets grim=True for the new materials
def kitchen_g(grim):
    g=kitchen_(True);f=fridge(True)
    if grim:
        mat(g,48,7,71,30,M(B1,B2,B2,O_,B3))                      # window
        mat(g,72,31,92,48,M(N_,B1,B2,B3))                        # stove
        mat(g,41,32,X1,34,dict(D=Y_));mat(g,41,35,X1,50,M(K_,R_,O_,O_))   # counter
        mat(f,2,5,39,49,dict(A=G1,B=G2,C=G3,D=G3,L=B3));mat(g,8,49,38,50,dict(A=N_))
        mat(g,X0,41,X1,Y1,FLOOR);mat(g,X0,Y0,X1,40,WALL)
    over(g,f)
    if grim:
        for y in range(13,48):
            for x in(10,36):g.box(x,y,x,y,G2)
        for x in range(10,37):
            for y in(13,30,47):g.box(x,y,x,y,G2)
    for n,x,y in(('apple',18,29),('eggs',29,29),('milk',17,46),('cheese',28,46)):food_(g,n,x,y)
    p=standing(1)
    if grim:mat(p,-2,1,98,63,dict(A=N_))
    over(g,p);return g
def background(g):   # the wall and floor cells that aren't part of a thing
    w=walls();H=len(g.g);W=len(g.g[0]);same=lambda x,y:g.g[y][x]==w.g[y][x];seen=set();st=[(x,y) for x in range(W) for y in range(H) if (x in(0,W-1) or y in(0,H-1)) and same(x,y)]
    while st:
        x,y=st.pop()
        if (x,y) in seen:continue
        seen.add((x,y))
        for X,Y in((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if 0<=X<W and 0<=Y<H and (X,Y) not in seen and same(X,Y):st.append((X,Y))
    return seen
def thing(g,bg,x0,y0,x1,y1,m):
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            c=(x-g.x0,y-g.y0)
            if c not in bg and g.g[c[1]][c[0]] in m:g.g[c[1]][c[0]]=m[g.g[c[1]][c[0]]]
def living_g(grim):
    g=living_(False)
    if grim:
        bg=background(g)
        for y in range(7,31):
            for x in range(8,27):
                c=(x-X0,y-Y0);k=g.g[c[1]][c[0]]
                g.g[c[1]][c[0]]={'A':B1,'C':W_}.get(k) or (Y_ if 9<=y<=13 and 19<=x<=25 and k=='D' else O_)
        thing(g,bg,4,5,30,35,dict(D=O_,A=K_))                     # window and sill
        thing(g,bg,34,32,64,55,dict(D=G3,C=G2,B=G1,A=G1));thing(g,bg,34,56,64,59,dict(A=N_,B=G1,C=G2,D=G3))   # armchair
        thing(g,bg,66,40,96,42,dict(D=O_,C=R_));thing(g,bg,66,43,96,57,dict(C=R_,A=N_))                        # table
        for y in range(42,53):
            for x in range(9,37):
                if g.g[y-Y0][x-X0]=='C':g.g[y-Y0][x-X0]=B1        # moonlight
        thing(g,bg,9,52,19,57,dict(A=N_,D=B3,C=B2))               # the cat's bowl
        mat(g,X0,41,X1,Y1,FLOOR);mat(g,X0,Y0,X1,40,WALL)
    over(g,vest());b=G();b.put('5555555555\n6XXXXXXXXX\n5555555555',80,37);over(g,b);over(g,sill_cat());over(g,sitting(1));return g
TAGS=[]
def store_g(grim):
    g=store_()
    if grim:
        mat(g,27,2,X1,57,dict(A=K_,B=R_,C=R_,D=O_));mat(g,X0,41,X1,Y1,M(N_,B1,B2,B3));mat(g,X0,Y0,X1,40,WALL)
    for r,(f,row) in enumerate(zip(SHELVES,(('lemon','butter','croissant'),('cucumber','jam','coffee'),('noodles','water')))):
        for i,n in enumerate(row):
            mid=(40,62,84)[i] if r<2 else (45,79)[i];a=grid(n);w=len(a[0])
            if 2*w+1<22:food_(g,n,mid-(w+1)/2,f);food_(g,n,mid+(w+1)/2,f)
            else:food_(g,n,mid,f)
    p=shopper(True)(1)
    if grim:mat(p,-2,1,98,63,dict(A=N_))
    over(g,p)
    for part,y in(('handle',46),('milk',47),('front',52)):
        o=G()
        if part=='milk':o.put([r[:] for r in grid('milk')][:5],18,y);o.put([r[:] for r in grid('orange')][:5],22,y)
        else:o.put([r for r in basket_(part).g],16,y)
        over(g,o)
    over(g,carrying_arm());return g
def cafeteria_g(grim):
    g=cafeteria_()
    if grim:
        mat(g,33,5,62,15,dict(A=K_,D=O_,L=Y_))
        for x in(15,80):mat(g,x-4,3,x+4,11,dict(A=N_,L=Y_))
        mat(g,X0,44,X1,52,dict(D=O_,C=R_,A=K_));mat(g,X0,53,X1,58,dict(C=R_,A=N_,B=K_));mat(g,X0,53,X1,Y1,FLOOR);mat(g,X0,Y0,X1,43,M(N_,K_,G1,G2))
    for x,k,t,b in((-2,'headscarf',0,0),(18,'bowler',1,2),(58,'earrings',1,3),(78,'headphones',0,4)):
        w,d=BONES[b];a={kk:{'w':w,'t':d,'W':w,'s':d}.get(c,c) for kk,c in person_front(k,t).items() if kk[1]<=22}
        draw(g,a,x,21)
        g.box(x+1,42,x+3,45,w).box(x+1,45,x+1,45,d).box(x+15,42,x+17,45,w).box(x+17,45,x+17,45,d);bowl(g,x+4,43)
    over(g,at_table(True)(1));bowl(g,42,43);return g
# --- only the 12 colors
HAND={'003153':B1,'2c5f88':B2,'960018':R_,'5f0a1c':K_,'00663a':G2,'003d23':G1,'d6910d':Y_,'95610b':O_,'620654':R_,'3a0333':K_,'e82630':R_,'a4142c':K_,
      '0c0f1a':N_,'252a3d':B1,'ecedf0':W_,'bec1ca':B3,'ffffff':W_}
def near(h):
    if h in GRIMBO:return h
    if h in HAND:return HAND[h]
    a=lab(h);return min(GRIMBO,key=lambda g:math.dist(a,lab(g)))
def lab(h):
    r,g,b=[(lambda c:c/12.92 if c<=.04045 else((c+.055)/1.055)**2.4)(int(h[i:i+2],16)/255) for i in(0,2,4)]
    l=(.4122214708*r+.5363325363*g+.0514459929*b)**(1/3);m=(.2119034982*r+.6806995451*g+.1073969566*b)**(1/3);s=(.0883024619*r+.2817188376*g+.6299787005*b)**(1/3)
    return(.2104542553*l+.793617785*m-.0040720468*s,1.9779984951*l-2.428592205*m+.4505937099*s,.0259040371*l+.7827717662*m-.8086757660*s)
def shot(f,ramp_,kind,z):   # kind: 0 now, 1 Grimbo rooms, 2 only Grimbo
    im=picture(f(kind>0),ramp_,-2,1,97,62).convert('RGB')
    if kind==2:
        c={};px=im.load()
        for y in range(im.height):
            for x in range(im.width):
                h='%02x%02x%02x'%px[x,y];h=c.setdefault(h,near(h));px[x,y]=rgba(h)[:3]
    im=im.resize((im.width*z,im.height*z),0)
    if f is store_g:
        d=ImageDraw.Draw(im);ft=tag_font(round(z*2.1));nn=nouns()
        price=dict(lemon=2,butter=3,croissant=2,cucumber=2,jam=3,coffee=2,noodles=3,water=2)
        for r,(fl,row) in enumerate(zip(SHELVES,(('lemon','butter','croissant'),('cucumber','jam','coffee'),('noodles','water')))):
            for i,n in enumerate(row):
                mid=(40,62,84)[i] if r<2 else (45,79)[i];t,g=nn[n];t+='  $%d'%price[n];w=d.textlength(t,font=ft);cx=(mid+2)*z;cy=(fl+3.5-1)*z;h=z*1.55;col=CO[GENDER[g][0]];ink='0c0f1a'
                if kind==2:col=near(col);ink=N_
                b=max(2,z//4);d.rectangle([cx-w/2-z*.8-b,cy-h-b,cx+w/2+z*.8+b,cy+h+b],fill='#'+ink);d.rectangle([cx-w/2-z*.8,cy-h,cx+w/2+z*.8,cy+h],fill='#'+col)
                d.text((cx,cy),t,font=ft,fill='#'+(ink if g=='plural' else ('fbf0d2' if kind<2 else W_)),anchor='mm')
    return im
SC=[('Kitchen',kitchen_g,GREEN),('Living room',living_g,GREEN),('Store',store_g,OG),('Cafeteria',cafeteria_g,PURPLE)]
HEAD=('Now',"Grimbo's colors for the rooms, your gender colors stay","Only Grimbo's 12 colors")
def sheet_(out,z=8,gap=24,head=64,cap=46):
    w,h=100*z,62*z;o=Image.new('RGB',(3*w+4*gap,head+len(SC)*(h+cap)+gap//2),'#0c0f1a');d=ImageDraw.Draw(o);f1=tag_font(round(z*3.6));f2=tag_font(round(z*3))
    for i,t in enumerate(HEAD):
        x=gap+i*(w+gap);d.text((x+w//2,head//2),t,font=f1,fill='#ecedf0',anchor='mm')
        for j,(n,f,r) in enumerate(SC):y=head+j*(h+cap);o.paste(shot(f,r,i,z),(x,y));d.text((x+w//2,y+h+cap//2),n,font=f2,fill='#bec1ca',anchor='mm')
    o.save(out);return o
if __name__=='__main__':sheet_(CHECK+'grimbo.png')
