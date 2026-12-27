from paths import *
from objects import *
Q=[('deep gamboge','c8860a','8a5a0a'),('in between','d6910d','95610b'),('gamboge','e49b0f','a0680c')]
r=side([swap(h1(),{'5aa566':a,'33704a':b}).crop((0,0,62*Z,64*Z)) for _,a,b in Q],Z,'5e6686')
H=Z*8;o=Image.new('RGB',(r.width,r.height+H),'#0c0f1a');o.paste(r,(0,H));d=ImageDraw.Draw(o)
for k,(t,_,_) in enumerate(Q):d.text((r.width*(k+.5)/3,H//2),t,font=ImageFont.truetype(pr.FONT,int(Z*4)),fill='#ecedf0',anchor='mm')
s=r.width//5;b=Image.new('RGB',(r.width,s));q=ImageDraw.Draw(b)
for i,h in enumerate(['003153','960018','00663a','620654','d6910d']):q.rectangle([i*s,0,r.width if i==4 else i*s+s-1,s],fill='#'+h)
o=stack([o,b],Z*2,'0c0f1a');o.save(O+'plural-gamboge-between.png');o.save(CHECK+'turns.png')
