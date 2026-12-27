from paths import *
from cyclist import *
import prof as pr
def cust(eye):
    p=cyclist(0);p.box(9,6,12,9,'w')
    for j,r in enumerate(eye):
        for i,c in enumerate(r):
            if c=='#':p.box(9+i,4+j,9+i,4+j,'#')
    return p
z=12;ims=[]
for n,e in enumerate(pr.E5[:3],1):
    i=shot2(scene([(pr.prof(e),35,26),(flip(cust(e)),5,26)]),color(2,1),'A customer comes in and looks at you.',z)
    ImageDraw.Draw(i).text((z*8,64*z+z*8.5),str(n),font=ImageFont.truetype(FONT,z*5),fill='#a3abc5',anchor='mm');ims.append(i)
r=stack(ims,z*2,'5e6686');r.save(MOCKUPS+'customer-cyclist-profile-eyes-1-2-3.png');print(r.size)
side([i.crop((0,z*14,z*62,z*62)) for i in ims]).save(CHECK+'turns.png');r.resize((576,1482),0).save(CHECK+'full.png')
