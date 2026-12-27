from paths import *
import math
from PIL import Image,ImageDraw,ImageFont
O=MOCKUPS
phi=lambda z:math.exp(-z*z/2)/math.sqrt(2*math.pi)
Phi=lambda z:.5*(1+math.erf(z/math.sqrt(2)))
Z95=1.644854
class N:   # normal, spread from the 5th and 95th percentile
    def __init__(s,m,a,b):s.m=m;s.s=(b-a)/2/Z95
    z=lambda s,x:(x-s.m)/s.s
    pdf=lambda s,x:phi(s.z(x))/s.s
class L:   # normal on a stretched scale, goes exactly through the 5th, 50th and 95th percentile
    def __init__(s,a,m,b):s.c=(a*b-m*m)/(a+b-2*m);s.m=math.log(m-s.c);s.s=(math.log(b-s.c)-math.log(a-s.c))/2/Z95
    z=lambda s,x:(math.log(x-s.c)-s.m)/s.s if x>s.c else -99
    pdf=lambda s,x:phi(s.z(x))/s.s/(x-s.c) if x>s.c else 0
    q=lambda s,z:s.c+math.exp(s.m+z*s.s)
HM,HW=N(175.3,162.8,187.4),N(161.3,149.8,172.5)
WM,WW=L(61.7,87.4,130.3),L(49.8,73.1,119.6)
def cross(m,w,a,b):
    for _ in range(60):
        c=(a+b)/2
        if m.pdf(c)<w.pdf(c):a=c
        else:b=c
    return c
def lean(m,w,a,b):
    c=cross(m,w,a,b);return c,1-Phi(m.z(c)),Phi(w.z(c))
if __name__=='__main__':
    print('sd',HM.s,HW.s);print('height',lean(HM,HW,161.3,175.3));print('weight',lean(WM,WW,73,87.4))
    print('quartile check',WM.q(-.6745),WM.q(.6745),'cdc 75.3 101.9 |',WW.q(-.6745),WW.q(.6745),'cdc 62.2 88.6')
    k=2;W,H=1500*k,620*k;BG='#191919';INK='#f2f2f0';MUT='#a9a8a3';GRID='#383835';MEN=(0x33,0x8c,0xed);WOM=(0xe7,0x66,0x24)
    import sys;f=sys.argv[1];ft=lambda n:ImageFont.truetype(f,n*k)
    im=Image.new('RGB',(W,H),BG);d=ImageDraw.Draw(im)
    def chart(x0,title,m,w,a,b,ticks,labs):
        x1=x0+660*k;y1=500*k;y0=120*k;top=max(max(m.pdf(a+(b-a)*i/400),w.pdf(a+(b-a)*i/400)) for i in range(401))
        X=lambda v:x0+(v-a)/(b-a)*(x1-x0);Y=lambda p:y1-p/top*(y1-y0)
        d.text((x0,36*k),title,font=ft(26),fill=INK)
        for v,t1,t2 in ticks:
            d.line([(X(v),y0-20*k),(X(v),y1)],fill=GRID,width=k)
            d.text((X(v),y1+12*k),t1,font=ft(18),fill=INK,anchor='ma');d.text((X(v),y1+38*k),t2,font=ft(15),fill=MUT,anchor='ma')
        for s,c in((w,WOM),(m,MEN)):
            pts=[(X(a+(b-a)*i/600),Y(s.pdf(a+(b-a)*i/600))) for i in range(601)]
            lay=Image.new('L',(W,H),0);ImageDraw.Draw(lay).polygon(pts+[(x1,y1),(x0,y1)],fill=36);im.paste(Image.new('RGB',(W,H),c),(0,0),lay)
        for s,c in((w,WOM),(m,MEN)):
            pts=[(X(a+(b-a)*i/600),Y(s.pdf(a+(b-a)*i/600))) for i in range(601)];d.line(pts,fill=c,width=3*k,joint='curve')
        d.line([(x0,y1),(x1,y1)],fill=MUT,width=k)
        for t,(v,p),c,an in labs:
            x,y=X(v),Y(p);r=6*k;w_=d.textlength(t,font=ft(20))
            if an=='l':x-=w_
            d.text((x,y),t,font=ft(20),fill=INK,anchor='lm');d.ellipse([x-20*k-r+4*k,y-r,x-20*k+r+4*k,y+r],fill=c)
    inch=lambda n:f"{n//12}'{n%12}\""
    chart(50*k,'Height',HM,HW,138,199,[(n*2.54,inch(n),f'{n*2.54:.0f} cm') for n in(56,60,64,68,72,76)],
      [('women',(151,HW.pdf(161.3)*.85),WOM,'l'),('men',(186,HM.pdf(175.3)*.85),MEN,'r')])
    chart(790*k,'Weight',WM,WW,30,165,[(n*.45359237,f'{n} lb',f'{n*.45359237:.0f} kg') for n in(100,150,200,250,300,350)],
      [('women',(54,WW.pdf(68)*.9),WOM,'l'),('men',(107,WM.pdf(84)*.9),MEN,'r')])
    d.text((50*k,585*k),'US adults 20 and older, 2015 to 2018. Smooth curves drawn from the CDC averages and percentiles.',font=ft(15),fill=MUT)
    im=im.resize((1500,620),Image.LANCZOS);im.save(O+'height-weight-curves.png');im.save(CHECK+'curves.png')
