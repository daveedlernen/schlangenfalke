from paths import *
import warm;from warm import *
rgb=lambda h:tuple(int(h[i:i+2],16) for i in(0,2,4));hx=lambda c:''.join('%02x'%round(v) for v in c)
H,HS=rgb('ecedf0'),rgb('bec1ca');LS=rgb('d3d5da')
lo=(255-19*4)/236*1.0   # even brightness steps: white is 19 above Heimatlos, so the dark end is 57 below
P=[]
for i in range(9):
    if i<=6:k=lo+(1-lo)*i/6;P.append((hx([v*k for v in H]),hx([v*k for v in HS])))
    else:k=(i-6)/2;P.append((hx([a+(255-a)*k for a in H]),hx([a+(b-a)*k for a,b in zip(HS,LS)])))
print(P)
G=person()[:13];z=10;st=22;L=7;W=L*2+st*8+18
o=Image.new('RGB',(W*z,36*z),'#'+BG['B']);d=ImageDraw.Draw(o);y0=11
f=ImageFont.truetype(t.FONT,int(z*2.7));g=ImageFont.truetype(t.FONT,int(z*3.6))
for i,(b,s) in enumerate(P):
    X=L+i*st
    for y,r in enumerate(G):
        for x,c in enumerate(r):
            if c!='.':d.rectangle(((X+x)*z,(y0+y)*z,(X+x+1)*z-1,(y0+y+1)*z-1),fill='#'+{'W':b,'s':s,'#':'0c0f1a'}[c])
    d.text(((X+9)*z,(y0+17.5)*z),'#'+b,font=f,fill='#ecedf0',anchor='mm')
for i,n in((0,'Dark'),(6,'Heimatlos'),(8,'Light')):d.text(((L+i*st+9)*z,(y0-5)*z),n,font=g,fill='#ecedf0',anchor='mm')
o.save(MOCKUPS+'bone-dark-light-75.png');o.save(CHECK+'turns.png');print(o.size)
