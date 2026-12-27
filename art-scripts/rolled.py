from paths import *
import turns as t
from turns import *
from roll import color
import roll
def own(p):   # give a customer their own bone letters
    for r in p.g:
        for i,c in enumerate(r):r[i]={'W':'w','s':'t','D':'t'}.get(c,c)
    return p
def body(p):p.box(8,14,13,14,'#');p.box(8,15,17,24,'#');pe.legs(p,8)
def cane():   # der Stock
    p=S();pe.skull(p,6,1);body(p)
    p.put('''
.........kk
........##k
......####k
...######k.
########k..
######kk...
''',5,17)
    p.put(tone('''
.oooo.
oqqqoo
oo..oo
....oo
....oo
....oo
....oo
....oo
....oo
....oo
....oo
....oo
....oo
....oo
....qq
''',{'o':'1','q':'2'}),-4,17)
    p.box(-1,20,2,22,'W');p.box(0,22,1,22,'s');p.box(3,21,6,22,'#')
    return own(p)
def fur():   # die Pelzmütze, die Brille
    p=S();pe.skull(p,6,1);body(p)
    p.put('''
k....
k...k
k...k
k...k
k...k
k...k
k...k
.WWW.
.WWW.
.WWs.
''',11,17)
    p.put(tone('''
.oooo.
o....o
o....oo.
o....o..
o....o..
.oooo.
''',DIE),8,5)
    p.put(tone('''
.....qqqqqqqq....
...qqqqqqqqqqqq..
..qqqqqqqqqqqqqq.
..qqqqqqqqqqqqqq.
.ooqoooqoooqoooq.
oooooooooooooooo.
oooooooooooooooo.
ooqooooqooooqoooo
oqooooqooooqooooo
.oooooooooooooooo
............ooooo
............ooooo
...........oooqoo
...........ooqooo
...........oooooo
............ooooo
............qooo.
.............oo..
''',DIE),4,-7)
    return own(p)
def shot2(g,bone,text,z=12):
    b,s=bone
    m={**FIG,**WORD,'#':'0c0f1a','k':'252a3d','W':'ecedf0','s':'bec1ca','r':'a4142c','w':b,'t':s,**{k:mix(STORES['m45'][k],BLUE[k],.5) for k in 'ABCD'}}
    im=Image.new('RGB',(96,64));p=im.load()
    for y,r in enumerate(g):
        for x,c in enumerate(r):h=m[c];p[x,y]=tuple(int(h[i:i+2],16) for i in(0,2,4))
    im=im.resize((96*z,64*z),0);o=Image.new('RGB',(im.width,im.height+z*17),'#0c0f1a');o.paste(im,(0,0))
    ImageDraw.Draw(o).text((o.width//2,im.height+z*8.5),text,font=ImageFont.truetype(FONT,z*3),fill='#ecedf0',anchor='mm');return o
if __name__=='__main__':
    O=MOCKUPS
    a=shot2(scene([(flip(SIDE),35,26),(flip(cane()),5,26)]),color(-4,-4),'A customer comes in.')
    b=shot2(scene([(flip(SIDE),35,26),(flip(fur()),5,26)]),color(1,2),'A customer comes in and looks at you.')
    a.save(O+'rolled-customer-1-cane.png');b.save(O+'rolled-customer-2-fur-hat.png');print(color(-4,-4),color(1,2))
    side([a,b]).save(CHECK+'turns.png')
