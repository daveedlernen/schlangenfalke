from paths import *
from fivemode import *
def yogurt():   # der/das Joghurt, left half letters 1 2, right half letters 5 6
    p=S();pe.skull(p,6,1);look(p,E5,False);body(p)
    p.put('''
.........kk
........##k
......####k
...######k.
########k..
######kk...
''',5,17)
    cup='''
qqqqqqqq
qooooooq
oooooooo
oWWooWWo
.WWWWWW.
.ooWWoo.
.oooooo.
.oooooo.
..qqqq..
'''.strip().split('\n')
    p.put([[('56' if i<4 else '12')['oq'.index(c)] if c in 'oq' else c for i,c in enumerate(r)] for r in cup],-3,12)
    p.box(-2,21,3,22,'W');p.box(-3,19,-3,21,'W');p.box(0,22,3,22,'s')
    return own(p)
def y1():return shot2(scene([(heim(),40,26),(flip(yogurt()),5,26)]),color(1,0),'der/das Joghurt',Z)
def h1():return shot2(scene([(heim(),43,26),(flip(gloves()),5,26)]),color(-1,1),'die Handschuhe',Z)
N={'5aa566':'c8860a','33704a':'8a5a0a'};NY={'003153':'620654','2c5f88':'3a0333','5aa566':'620654','33704a':'3a0333'}
C={'5aa566':'ffee33','33704a':'c4a51c'};CY={'003153':'4d33ff','2c5f88':'8f80ff','5aa566':'33ffeb','33704a':'1faa9e'}
if __name__=='__main__':
    n=side([swap(h1(),N),swap(y1(),NY)],Z,'5e6686');n.save(O+'plural-and-two-genders-normal.png')
    a,b=swap(h1(),C),swap(y1(),CY)
    r=stack([side([a,sim(a)],Z,'5e6686'),side([b,sim(b)],Z,'5e6686')],Z,'5e6686')
    H=Z*8;o=Image.new('RGB',(r.width,r.height+H),'#0c0f1a');o.paste(r,(0,H));d=ImageDraw.Draw(o)
    for k,t in enumerate(('color blind mode','how a color blind player sees it')):d.text((r.width*(k+.5)/2,H//2),t,font=ImageFont.truetype(pr.FONT,int(Z*4)),fill='#ecedf0',anchor='mm')
    o.save(O+'plural-and-two-genders-color-blind.png')
    stack([n,o],Z,'0c0f1a').save(CHECK+'turns.png')
