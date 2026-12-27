from paths import *
from eyes import *
a,b,h='.##.','####','h##h'
E=[(0,5,[a,b,b,a]),(25,4,[a,h,b,h,a]),(50,4,[a,b,b,b,a]),(75,3,[a,h,b,b,h,a]),(100,3,[a,b,b,b,b,a])]
z=15;st=26;L=6
r=row([(eyes(4,y,[s.replace('h','.') for s in t],10,y,[s.replace('h','.') for s in t]),'ecedf0','bec1ca') for _,y,t in E],z,step=st,left=L)
d=ImageDraw.Draw(r);half='#7c7e85'   # halfway between Heimatlos's bone and the black
for i,(n,y,t) in enumerate(E):
    for X in(4,10):
        for j,s in enumerate(t):
            for k,c in enumerate(s):
                if c=='h':x0=(L+i*st+X+k)*z;y0=(16+y+j)*z;d.rectangle((x0,y0,x0+z-1,y0+z-1),fill=half)
r=r.crop((0,z*8,r.width,r.height));d=ImageDraw.Draw(r);d.rectangle((0,46*z,r.width,r.height),fill='#0c0f1a')
for i,(n,_,_) in enumerate(E):d.text(((L+i*st+9)*z,50*z),str(n),font=ImageFont.truetype(warm.t.FONT,int(z*3.4)),fill='#ecedf0',anchor='mm')
r.save(MOCKUPS+'heimatlos-eyes-0-to-100-symmetrical.png');r.save(CHECK+'turns.png');print(r.size)
