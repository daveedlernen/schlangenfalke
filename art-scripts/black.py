from paths import *
from warm import *
from kit import stack
dk=lambda c,f:''.join('%02x'%round(int(c[i:i+2],16)*f) for i in(0,2,4))
steps=[('Healthy',0),('Sick',20),('Dying',60),('75%',75),('88%',88),('Dead',100)]
def grid(eyes,z=12):
    rs=[]
    for k,(g,c,q) in enumerate([(person(),'edd9a6','bda87a'),(F,'ecedf0','bec1ca'),(person(),'bcd0ff','8ea1d0')]):
        r=row([(g,dk(c,1-p/100),dk(q,1-p/100),eyes.get(p)) for _,p in steps],z,step=25,left=6)
        r=r.crop((0,z*(6 if k==0 else 12),r.width,r.height))
        if k==0:
            d=ImageDraw.Draw(r)
            for i,(n,_) in enumerate(steps):d.text(((6+i*25+9)*z,z*4),n,font=ImageFont.truetype(t.FONT,36),fill='#ecedf0',anchor='mm')
        rs.append(r)
    return stack(rs,gap=0)
if __name__=='__main__':
    o=grid({88:'85868a',100:'ffffff'});o.save(MOCKUPS+'bone-to-dead.png');o.save(CHECK+'turns.png')
