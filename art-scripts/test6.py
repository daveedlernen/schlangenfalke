from paths import *
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from objects import *
    from relief import fr
    import cyclist as cy
    from pairs import front
DIE,DAS,DER=tu.DIE,tu.DAS,tu.DER
PAL={'b5343a':'960018','7d2029':'5f0a1c','5aa566':'00663a','33704a':'003d23'}
PLUR={**PAL,'5aa566':'d6910d','33704a':'95610b'};BOTH={**PAL,**NY}
M=lambda:side_tall(E1[1],E1[0])                       # male Heimatlos, from the side
def W():                                              # female Heimatlos, from the side
    p=S(x0=-2,y0=-4,w=30,h=36);q=pr.prof(E5[1],fx=10,top=E5[0]);p.put([[c or '.' for c in r] for r in q.g],q.x0,q.y0);return p
def base(eye,tall):
    p=S();pe.skull(p,6,1);look(p,eye,tall);body(p);return p
ARM='''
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
'''
FORWARD='''
.........kk
........##k
......####k
...######k.
########k..
######kk...
'''
def cowboy():   # der Cowboyhut, die Aktentasche
    p=base(E1,True);p.put(ARM,11,14)
    p.put(tone('''
.....qqqqq.....
.....q...q.....
.ooooooooooooo.
ooooooooooooooo
ooooooooooooooo
oooooqqqqqooooo
ooooooooooooooo
.ooooooooooooo.
''',DIE),6,23)
    p.box(11,21,13,23,'W');p.box(13,23,13,23,'s')
    p.put(tone('''
......ooo..ooo......
.....oooooooooo.....
.....oooooooooo.....
.....oooooooooo.....
.....qqqqqqqqqq.....
o...oooooooooooo...o
oooooooooooooooooooo
.oooooooooooooooooo.
''',DER),3,-6)
    return own(p)
def balloon():   # der Luftballon
    p=base(E1,True);p.put(FORWARD,5,17)
    p.put(tone('''
..ooooo..
.ooooooo.
ooqqooooo
oqqoooooo
oqooooooo
ooooooooo
ooooooooo
.ooooooo.
.ooooooo.
..ooooo..
...ooo...
....q....
''',DER),-6,-12)
    for y in range(0,21):p.box(-2+(y in(5,6,7,13,14,15)),y,-2+(y in(5,6,7,13,14,15)),y,'s')
    p.box(-3,20,0,22,'W');p.box(0,22,0,22,'s');p.box(1,21,6,22,'#')
    return own(p)
def helmet():   # der Fahrradhelm
    p=base(E5,False);p.put(ARM,11,17);q=cy.cyclist(0,E5,False)
    for j,r in enumerate(q.g):
        for i,c in enumerate(r):
            if c in '12' and j+q.y0<14:p.g[j][i]=c
    return own(p)
def old():   # das Kopftuch, die Sonnenbrille, die Einkaufstasche
    p=leaver(E5);p.put(tone('''
.ooooo..
oo####oooo
oo####o..
oo####o..
.ooooo...
''',DIE),6,5);p.box(6,5,6,5,'6');return own(p)
def waves():   # die Halskette, die Handschuhe
    p=W()
    for j,r in enumerate(p.g):
        for i,c in enumerate(r):
            y,x=j+p.y0,i+p.x0
            if x<8 and y<10 and c in 'Ws':r[i]={'W':'5','s':'6'}[c]
            elif c in 'Rr' or c in 'Ws' and y>=14:r[i]='#'
    p.put(tone('''
qqqq
.ooo
.ooo
.ooq
''',DAS),15,22);p.box(14,16,14,20,'k');p.box(19,16,19,21,'k')
    p.put(tone('''
o....o
.o..o.
..oo..
..q...
''',DIE),12,14)
    return own(p)
def cap():   # die Schiebermütze, der/das Joghurt
    p=base(E1,True);q=yogurt()
    for j,r in enumerate(q.g):
        for i,c in enumerate(r):
            if j+q.y0>=12 and i+q.x0<=15 and c!='.' and (i+q.x0<8 or j+q.y0>=15):p.g[j][i]=c
    p.put(tone('''
......ooooooo....
...oooooooooooo..
..oooooooooooooo.
oooooooooooooooo.
qqqqqqqooooooooo.
.......qqqqqqqq..
''',DIE),4,-3)
    return own(p)
comes=lambda f,b,h,t,m,x=41:swap(shot2(scene([(h(),x,26),(flip(f()),5,26)]),color(*b),t,Z),m)
goes=lambda f,b,h,t,m,x=70:swap(shot2(scene([(flip(h()),41,26),(f(),x,26)]),color(*b),t,Z),m)
def opener(fig,z=12):
    g=scene([(fig,38,26)]);im=shot2(g,color(0,0),'',z).crop((0,0,96*z,64*z))
    o=Image.new('RGB',(im.width,im.height+z*40),'#0c0f1a');o.paste(im,(0,0));d=ImageDraw.Draw(o);f=lambda n:ImageFont.truetype(pr.FONT,int(z*n));c=o.width//2;y=im.height
    d.text((c,y+z*7),'Your shift as a greeter',font=f(4.6),fill='#ecedf0',anchor='mm')
    for k,t in enumerate(('You put on the red vest and stand at the door of the supermarket.','Say hello to everyone who comes in, and goodbye to everyone who leaves.')):d.text((c,y+z*(15.5+4.5*k)),t,font=f(2.7),fill='#a3abc5',anchor='mm')
    d.rectangle([c-z*10,y+z*26,c+z*10,y+z*34],outline='#ecedf0',width=z//3);d.text((c,y+z*30),'Start',font=f(3.6),fill='#ecedf0',anchor='mm');return o
if __name__=='__main__':
    with contextlib.redirect_stdout(io.StringIO()):
        a=side([opener(fr(PLAIN,'tall')),opener(front(E5[1],E5[1],E5[0]))],12,'5e6686');a.save(O+'test-opener-male-female.png')
        s=[comes(cowboy,(-1,1),M,'A man with a briefcase comes in.',PAL),comes(balloon,(-2,-1),M,'A woman comes in with a balloon.',PAL,45),comes(helmet,(2,-1),M,'A customer comes in and looks at you.',PAL,37),
           goes(old,(-3,0),W,'An old woman is on her way out.',PAL),comes(waves,(-1,3),W,'A woman comes in and waves at you.',PLUR,43),goes(cap,(0,2),W,'A man leaves with a Joghurt.',BOTH,72)]
        for i,x in enumerate(s,1):x.save(O+f'test-customer-{i}.png')
        b=stack([side(s[:3],Z,'5e6686'),side(s[3:],Z,'5e6686')],Z,'5e6686');b.save(O+'test-six-customers.png')
    a.resize((a.width//2,a.height//2)).save(CHECK+'a.png');b.save(CHECK+'turns.png');print(a.size,b.size)
