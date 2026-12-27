from paths import *
from rolled import *
import copy
def side_eye(p,n,x,y):   # x,y is the top left corner of the original 4 by 4 side eye
    p=copy.deepcopy(p);up={0:0,50:1,100:2}[n];bone=lambda c:c
    p.put(['####']*(2+up),x,y+1-up)
    p.box(x,y-up,x+3,y-up,'W');p.box(x+1,y-up,x+2,y-up,'#')
    return p
def look(p,eye,tall):   # eye is (first row, shape); a taller head gets one more row of bone on top
    if tall:
        for y,l,r in((0,3,9),(1,1,11),(2,0,12),(3,0,12),(4,0,12)):p.box(19-r,y,19-l,y,'W')
    p.box(9,6,12,9,'W');top,t=eye
    for j,r in enumerate(t):
        for i,c in enumerate(r):
            if c=='#':p.box(9+i,top+1+j,9+i,top+1+j,'#')
    return p
def cyclist(n,eye=None,tall=False):   # der Fahrradhelm, der Rucksack
    p=S();pe.skull(p,6,1);p=side_eye(p,n,9,6) if eye is None else look(p,eye,tall);body(p)
    B={'o':'1','q':'2'}
    p.put(tone('''
.ooooo..
ooooooo.
oqqqqqo.
oooooooo
oooooooo
oooooooo
oqqqqqqo
oqooooqo
oqooooqo
oqqqqqqo
oooooooo
.oooooo.
''',B),17,14)
    p.put(tone('''
..qq
.qq.
qq..
qq..
qq..
qq..
qq..
.qq.
..qq
...q
''',B),11,15)
    p.put('''
......k.
......k.
WWWk.kk.
WWWWkk..
WWsk....
''',9,17)
    p.put(tone('''
.....ooooooooo....
...oooooooooooo...
..oooqqqqqqqqooo..
.oooooooooooooooo.
.oqqqqqooqqqqqqooo
oooooooooooooooooo
ooqqqqqqooqqqqqooo
qqqqqqqqqqqqqqqqq.
''',B),4,-6 if tall else -5)
    for x,y in((15,3),(15,4),(15,5),(15,6),(15,7),(14,8),(14,9),(14,10),(13,11),(13,12),(13,13)):p.box(x,y,x,y,'1')
    if tall:p.box(15,2,15,2,'1')
    return own(p)
def heim(n):return side_eye(SIDE,n,7,5)
if __name__=='__main__':
    O=MOCKUPS
    assert side_eye(SIDE,0,7,5).g==SIDE.g
    z=12;ims=[]
    for n in(0,50,100):
        i=shot2(scene([(flip(heim(n)),35,26),(flip(cyclist(n)),5,26)]),color(2,1),'A customer comes in and looks at you.',z)
        ImageDraw.Draw(i).text((z*8,64*z+z*8.5),str(n),font=ImageFont.truetype(FONT,z*5),fill='#a3abc5',anchor='mm');ims.append(i)
    print(color(2,1));r=stack(ims,z*2,'5e6686');r.save(O+'customer-cyclist-eyes-0-50-100.png');print(r.size)
    side([i.crop((0,z*14,z*62,z*62)) for i in ims]).save(CHECK+'turns.png')
