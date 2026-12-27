from paths import *
import warm;from warm import *
M=MOCKUPS
rgb=lambda h:tuple(int(h[i:i+2],16) for i in(0,2,4))
G=person()
# The bone and its shadow, five steps in each direction, away from Heimatlos.
A={'warm-range':[('efeadc', 'c3bcab'), ('f0e7d0', 'c3b8a0'), ('f0e3c3', 'c2b394'), ('efdfb5', 'c0ae87'), ('edd9a6', 'bda87a')],
   'cool-range':[('eaeefb', 'bbc3dd'), ('e0e8fd', 'b2bddb'), ('d5e1fe', 'a7b4d8'), ('c9d9ff', '9babd5'), ('bcd0ff', '8ea1d0')],
   'white-range':[('f0f1f3', 'c2c5ce'), ('f4f4f6', 'c6c9d1'), ('f7f8f9', 'cacdd4'), ('fbfbfc', 'ced1d7'), ('ffffff', 'd3d5da')],
   'darker-mirror':[('e8e9ed', 'bababe'), ('e4e6ea', 'b6b8bb'), ('e1e2e7', 'b4b5b9'), ('dddfe4', 'b1b2b6'), ('d9dbe1', 'aeafb4')]}
for k,v in A.items():print(k,v)
H=[('ecedf0','bec1ca')]
rows=[('Warm','Cool',A['warm-range'][::-1]+H+A['cool-range']),('Dark','Light',A['darker-mirror'][::-1]+H+A['white-range'])]
z=8;st=22;L=7;hh=16;W=L*2+st*10+18;RH=34
o=Image.new('RGB',(W*z,(RH*2+2)*z),'#'+BG['B']);d=ImageDraw.Draw(o)
f=ImageFont.truetype(t.FONT,int(z*2.7));g=ImageFont.truetype(t.FONT,int(z*3.6))
for j,(a,b,P) in enumerate(rows):
    y0=j*RH+11
    for i,(bone,sh) in enumerate(P):
        X=L+i*st
        for y,r in enumerate(G[:13]):
            for x,c in enumerate(r):
                if c=='.':continue
                d.rectangle(((X+x)*z,(y0+y)*z,(X+x+1)*z-1,(y0+y+1)*z-1),fill='#'+{'W':bone,'s':sh,'#':'0c0f1a'}.get(c,'ff00ff'))
        d.text(((X+9)*z,(y0+18)*z),'#'+bone,font=f,fill='#ecedf0',anchor='mm')
    for tx,i in((a,0),('Heimatlos',5),(b,10)):d.text(((L+i*st+9)*z,(y0-5)*z),tx,font=g,fill='#ecedf0',anchor='mm')
o.save(M+'bone-colors.png');o.save(CHECK+'turns.png');print(o.size)
