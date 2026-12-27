from paths import *
from cochi import *
from rolled import body
E1,E5=FULL['100'],FULL['50']
def tag(im,text,cols,ink='#ecedf0'):   # a colored label in the text panel, one or two colors
    d=ImageDraw.Draw(im);f=ImageFont.truetype(pr.FONT,int(Z*4));w=int(d.textlength(text,font=f))+Z*6;w-=w%(2*Z);h=Z*8
    x=(im.width-w)//2;y=64*Z+(im.height-64*Z-h)//2;n=len(cols)
    for k,c in enumerate(cols):d.rectangle([x,y+h*k//n,x+w-1,y+h*(k+1)//n-1],fill='#'+c)
    d.text((im.width//2,y+h//2),text,font=f,fill=ink,anchor='mm');return im
def gloves():   # die Handschuhe, on a waving customer
    p=side_tall(E1[1],E1[0])
    for j,r in enumerate(p.g):
        for i,c in enumerate(r):
            y,x=j+p.y0,i+p.x0
            if x<8 and y<10 and c in 'Ws':r[i]={'W':'5','s':'6'}[c]
            elif c in 'Rr':r[i]='#'
            elif c in 'Ws' and y>=14:r[i]='#'
    p.put(tone('''
qqqq
.ooo
.ooo
.ooq
''',{'o':'5','q':'6'}),15,22)
    p.put('''
k
k
k
k
k
''',14,16)
    p.put('''
k
k
k
k
k
''',19,16)
    return own(p)
def plain():
    p=S();pe.skull(p,6,1);look(p,E5,False);body(p)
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
    return own(p)
heim=lambda:side_tall(E1[1],E1[0])
def g1():return shot2(scene([(heim(),43,26),(flip(gloves()),5,26)]),color(-1,1),'',Z)
def g2():return shot2(scene([(heim(),35,26),(flip(plain()),5,26)]),color(1,0),'',Z)
if __name__=='__main__':
    WHITE='#ecedf0';BLK='#0c0f1a'
    a=tag(swap(g1(),{'5aa566':'c8860a','33704a':'8a5a0a'}),'die Handschuhe',['c8860a'],BLK)
    b=tag(swap(g1(),{'5aa566':'ffee33','33704a':'c4a51c'}),'die Handschuhe',['ffee33'],BLK)
    c=tag(g2(),'der/die Fremde',['620654'],WHITE)
    e=tag(g2(),'der/die Fremde',['4d33ff','ff3333'],WHITE)
    r=stack([side([a,b,sim(b)],Z,'5e6686'),side([c,e,sim(e)],Z,'5e6686')],Z,'5e6686')
    H=Z*8;o=Image.new('RGB',(r.width,r.height+H),'#0c0f1a');o.paste(r,(0,H));d=ImageDraw.Draw(o)
    for k,t in enumerate(('regular game','color blind mode','how a color blind player sees it')):d.text((r.width*(k+.5)/3,H//2),t,font=ImageFont.truetype(pr.FONT,int(Z*4)),fill=WHITE,anchor='mm')
    o.save(O+'color-blind-plural-and-both.png');o.save(CHECK+'turns.png')
