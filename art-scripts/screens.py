from paths import *
from tall import *
from cyclist import cyclist,shot2,scene,flip,color
O=MOCKUPS
V=[(FULL['circle'],False),(FULL['50'],False),(SKIN['100'],True)]
z=20;solo=pr.strip([front(FULL['circle'][1],FULL['circle'][1],5),front(FULL['50'][1],FULL['50'][1],4),fr(PLAIN,'tall')],None,z=z,st=28,L=5);d=ImageDraw.Draw(solo)
for i in range(3):d.text(((4+28*i+9)*z,50*z),str(i+1),font=ImageFont.truetype(pr.FONT,int(z*3.6)),fill='#ecedf0',anchor='mm')
solo.save(O+'heimatlos-solo-1-2-3.png');ims=[]
for i,(e,tall) in enumerate(V,1):
    h=side_tall() if tall else pr.prof(e[1],top=e[0])
    im=shot2(scene([(h,35,26),(flip(cyclist(0,e,tall)),5,26)]),color(2,1),'A customer comes in and looks at you.',14)
    im.save(O+f'game-screen-{i}.png');ims.append(im)
print(solo.size,ims[0].size)
stack([solo.resize((solo.width//2,solo.height//2)),side([i.resize((i.width//2,i.height//2),0) for i in ims])]).save(CHECK+'turns.png')
