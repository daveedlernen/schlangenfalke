from paths import *
import random
from bones import *
H0=rgb('ecedf0');S0=rgb('bec1ca')
WC=A['warm-range'][::-1]+H+A['cool-range'];DL=A['darker-mirror'][::-1]+H+A['white-range']
hx=lambda c:''.join('%02x'%max(0,min(255,v)) for v in c)
def color(a,b):   # warm/cool step and dark/light step, both -5..5, added together
    return tuple(hx([x+y-z for x,y,z in zip(rgb(WC[a+5][k]),rgb(DL[b+5][k]),(H0,S0)[k])]) for k in(0,1))
R=random.Random(202612272);SD=1.75
def one():
    while True:
        v=round(R.gauss(0,SD))
        if -5<=v<=5:return v
got=[];again=0
while len(got)<20:
    p=(one(),one())
    if p in got:again+=1
    else:got.append(p)
print('repeats rolled again:',again);print([(p,color(*p)[0]) for p in got])
RH=26;o=Image.new('RGB',(W*z-st*z,(RH*2+2)*z),'#7a6252');d=ImageDraw.Draw(o)
for n,p in enumerate(got):
    b,s=color(*p);X=L+n%10*st;Y=4+n//10*RH
    for y,r in enumerate(G[:13]):
        for x,c in enumerate(r):
            if c!='.':d.rectangle(((X+x)*z,(Y+y)*z,(X+x+1)*z-1,(Y+y+1)*z-1),fill='#'+{'W':b,'s':s,'#':'0c0f1a'}[c])
    d.text(((X+9)*z,(Y+18)*z),'#'+b,font=f,fill='#ecedf0',anchor='mm')
o.save(M+'bone-rolls-20-warm.png');o.save(CHECK+'turns.png');print(o.size)
