from paths import *
from eyes import *
a,b='.##.','####'
E=[(0,5,[a,b,b,a]),(25,4,[a,a,b,b,a]),(50,4,[a,b,b,b,a]),(75,3,[a,a,b,b,b,a]),(100,3,[a,b,b,b,b,a])]   # two more pixels per eye each time
z=15;st=26
r=row([(eyes(4,y,t,10,y,t),'ecedf0','bec1ca') for _,y,t in E],z,step=st,left=6);r=r.crop((0,z*8,r.width,r.height))
d=ImageDraw.Draw(r);d.rectangle((0,46*z,r.width,r.height),fill='#0c0f1a')
for i,(n,_,_) in enumerate(E):d.text(((6+i*st+9)*z,50*z),str(n),font=ImageFont.truetype(warm.t.FONT,int(z*3.4)),fill='#ecedf0',anchor='mm')
assert eyes(4,5,E[0][2],10,5,E[0][2])==F
r.save(MOCKUPS+'heimatlos-eyes-0-to-100.png');r.save(CHECK+'turns.png');print(r.size)
