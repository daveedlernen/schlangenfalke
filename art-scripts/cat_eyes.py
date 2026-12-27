# The cat with tall eyes in different sizes, at the window and on the lap.
from paths import *
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from scenes import *
ZL=load('home - cat on lap.png')
def lap():
    g=living();sit(g)
    for y in range(37,58):
        for x in range(40,64):
            c=ZL[y][x]
            if c in '#kKWsmY':g.g[y][x]=c
    for y in(42,43):
        for x in(42,43,47,48):g.g[y][x]='K'
    return g
def sill():
    g=evening()
    for x in(14,18):g.g[23][x]='#'
    return g
# (name, at the window: shape, left edge, right edge, top), and the same on the lap. The right eye is mirrored.
V=[('now',(['Y'],14,18,23),(['YY','YY'],42,47,42)),
   ('1 × 2',(['Y','Y'],14,18,22),(['Y','Y'],43,47,42)),
   ('1 × 3',(['Y','Y','Y'],14,18,22),(['Y']*3,43,47,41)),
   ('1 × 3, darker ends',(['z','Y','z'],14,18,22),(['z','Y','z'],43,47,41)),
   ('2 × 3',(['YY']*3,14,17,21),(['YY']*3,42,47,41))]
CO['z']='b8780c'
def eyes(g,e):
    t,l,r,y=e
    g.put(t,l,y).put([k[::-1] for k in t],r,y);return g
if __name__=='__main__':
    z,W_,H_,gap=13,30,40,26;f=ImageFont.truetype(pr.FONT,40)
    o=Image.new('RGB',(len(V)*(W_*z+gap)+gap,2*(H_*z+gap)+gap+60),'#0c0f1a');d=ImageDraw.Draw(o)
    for i,(n,a,b) in enumerate(V):
        x=gap+i*(W_*z+gap);d.text((x+W_*z//2,34),n,font=f,fill='#ecedf0',anchor='mm')
        for j,(g,(cx,cy)) in enumerate(((eyes(sill(),a),(4,2)),(eyes(lap(),b),(36,18)))):
            o.paste(render(g,z).crop((cx*z,cy*z,(cx+W_)*z,(cy+H_)*z)),(x,60+j*(H_*z+gap)))
    o.save(MOCKUPS+'cat-eyes.png');o.resize((o.width*3//4,o.height*3//4)).save(CHECK+'c.png');print(o.size)
