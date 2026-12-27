from paths import *
import warm;from warm import *
rgb=lambda h:tuple(int(h[i:i+2],16) for i in(0,2,4));hx=lambda c:''.join('%02x'%max(0,min(255,round(v))) for v in c)
R=[('Warm','edd9a6','bda87a'),('Dark','d9dbe1','aeafb4'),('Heimatlos','ecedf0','bec1ca'),('Cool','bcd0ff','8ea1d0'),('Light','ffffff','d3d5da')]
dk=lambda h,f,o=(0,0,0):hx([v*f+a for v,a in zip(rgb(h),o)])
# the green in sick: the same push for everyone, measured on Heimatlos's own sick color
gb=[a-b*.8 for a,b in zip(rgb('b2c4aa'),rgb('ecedf0'))];gs=[a-b*.8 for a,b in zip(rgb('8ca184'),rgb('bec1ca'))]
G=person()[:13];z=8;RH=22;C=[27,57,87];DX=123;W=150;T=10
o=Image.new('RGB',(W*z,(T+RH*5+2)*z),'#'+BG['B']);d=ImageDraw.Draw(o)
f=ImageFont.truetype(t.FONT,int(z*2.7));g=ImageFont.truetype(t.FONT,int(z*3.6))
px=lambda x,y,c:d.rectangle((x*z,y*z,(x+1)*z-1,(y+1)*z-1),fill='#'+c)
def skull(X,Y,b,s,e=None):
    for y,r in enumerate(G):
        for x,c in enumerate(r):
            if c!='.':px(X+x,Y+y,{'W':b,'s':s,'#':e if e and y<=10 else '0c0f1a'}[c])
    d.text(((X+9)*z,(Y+16)*z),'#'+b,font=f,fill='#ecedf0',anchor='mm')
mid=T+RH*2+6
for j in range(5):      # five paths that meet at the last skull
    y0=T+RH*j+6;x0,x1=C[2]+18,DX-1
    for x in range(x0,x1+1):
        k=min(1,(x-x0)/(x1-x0));y=round(y0+(mid-y0)*k)
        y2=round(y0+(mid-y0)*min(1,(x+1-x0)/(x1-x0)))
        for yy in range(min(y,y2),max(y,y2)+1):px(x,yy,BG['A'])
for j,(n,b,s) in enumerate(R):
    Y=T+RH*j;d.text((13*z,(Y+6.5)*z),n,font=g,fill='#ecedf0',anchor='mm')
    st=[(b,s),(dk(b,.8,gb),dk(s,.8,gs)),(dk(b,.4),dk(s,.4))]
    print(n,st)
    for X,(bb,ss) in zip(C,st):skull(X,Y,bb,ss)
skull(DX,T+RH*2,'000000','000000','25262b')
for X,n in zip(C+[DX],('Healthy','Sick','Dying','Dead')):d.text(((X+9)*z,(5 if n!='Dead' else T+RH*2-4)*z),n,font=g,fill='#ecedf0',anchor='mm')
o.save(MOCKUPS+'bone-extremes-to-death.png');o.save(CHECK+'turns.png');print(o.size)
