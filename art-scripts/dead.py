from paths import *
import warm
from warm import *
from kit import stack
warm.LAST=10   # the teeth stay dark
z=14;rs=[]
for e in('ffffff','b5b7bc','75777d'):
    r=row([(F,b,dk,e) for b,dk in(('000000','000000'),('1c1c1d','121213'),('333438','25262a'),('4d4f55','3a3c41'))],z,step=27,left=6)
    r=r.crop((0,z*7,r.width,r.height));ImageDraw.Draw(r).text((z*2,z*1),'Eyes #'+e,font=ImageFont.truetype(t.FONT,40),fill='#ecedf0');rs.append(r)
o=stack(rs,gap=0);o.save(MOCKUPS+'dead-heimatlos-shades.png');o.save(CHECK+'turns.png');print(o.size)
