from paths import *
import sys
import prof as pr
from kit import S,stack
from eyes import eyes
from PIL import ImageDraw,ImageFont
e50=['.##.','####','####','####','.##.'];rest=['####']*4+['.##.']
def front(l,r,y):return S(x0=0,y0=0,w=24,h=32).put(eyes(4,y,l,10,y,r),0,0)
def pic(l,r,s,z=18):
    im=pr.strip([front(e50,e50,4),front([l]+rest,[r]+rest,3),pr.prof(e50,top=4),pr.prof([s]+rest)],None,z=z,st=28,L=4);d=ImageDraw.Draw(im)
    for i,(n,c) in enumerate((('50',9),('100',9),('50',15),('100',15))):d.text(((3+28*i+c)*z,50*z),n,font=ImageFont.truetype(pr.FONT,int(z*3.4)),fill='#ecedf0',anchor='mm')
    return im
if __name__=='__main__':
    stack([pic('..#.','.#..','.#..',10),pic('.#..','..#.','..#.',10)]).save(CHECK+'turns.png')
