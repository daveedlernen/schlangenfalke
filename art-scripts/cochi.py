from paths import *
from blind2 import *
from rolled import fur
from far import lab,lin
def furman():   # the glasses go around the taller oval, under the hat
    p=fur();q=[r[:] for r in p.g]
    p.box(8,3,15,10,'W');look(p,FULL['50'],False)
    p.put(tone('''
.oooo.
o....o
o....oo.
o....o..
o....o..
o....o..
.oooo.
''',tu.DIE),8,4)
    for j,r in enumerate(q):
        for i,c in enumerate(r):
            if c in '34' and (j+p.y0<3 or i+p.x0>14):p.g[j][i]=c
    return own(p)
def a1():
    e=FULL['100'];return shot2(scene([(side_tall(e[1],e[0]),35,26),(flip(furman()),5,26)]),color(1,2),'A customer comes in and looks at you.',Z)
def pair(cols,name,labels):
    r=stack([side([swap(f,m) for m in cols],Z,'5e6686') for f in(a1(),s2())],Z,'5e6686')
    H=Z*8;o=Image.new('RGB',(r.width,r.height+H),'#0c0f1a');o.paste(r,(0,H));d=ImageDraw.Draw(o)
    for k,t in enumerate(labels):d.text((r.width*(k+.5)/len(labels),H//2),t,font=ImageFont.truetype(pr.FONT,int(Z*4)),fill='#ecedf0',anchor='mm')
    o.save(O+name);o.save(CHECK+'turns.png')
if __name__=='__main__':
    pair([{},{'b5343a':'960018','7d2029':'5f0a1c'}],'accessories-cochineal.png',['red now','cochineal'])
    for a,b in(('b5343a','e82630'),('960018','e82630'),('960018','0c0f1a'),('5f0a1c','0c0f1a'),('960018','a4142c'),('960018','003153')):print(a,b,round(float(np.linalg.norm(lab(lin(a))-lab(lin(b))))))
