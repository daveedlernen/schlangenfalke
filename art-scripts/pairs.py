from paths import *
from screens import *
def solo1(fig,name,z=21):
    r=pr.strip([fig],None,z=z,L=5);ImageDraw.Draw(r).text((r.width//2,50*z),name,font=ImageFont.truetype(pr.FONT,int(z*3)),fill='#ecedf0',anchor='mm');return r
def screen(e,tall):
    h=side_tall(e[1],e[0]) if tall else pr.prof(e[1],top=e[0])
    return shot2(scene([(h,35,26),(flip(cyclist(0,e,tall)),5,26)]),color(2,1),'A customer comes in and looks at you.',14)
if __name__=='__main__':
    a=side([solo1(front(FULL['50'][1],FULL['50'][1],4),'50'),screen(FULL['50'],False)],14,'5e6686')
    b=side([solo1(fr(PLAIN,'tall'),'100'),screen(FULL['100'],True)],14,'5e6686')
    r=stack([a,b],14,'5e6686');r.save(O+'pairs-50-and-100.png');r.resize((r.width//2,r.height//2)).save(CHECK+'turns.png');print(r.size)
