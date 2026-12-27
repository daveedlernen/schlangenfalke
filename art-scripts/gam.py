from paths import *
from objects import *
r=side([swap(h1(),N),swap(h1(),{'5aa566':'e49b0f','33704a':'a0680c'})],Z,'5e6686')
H=Z*8;o=Image.new('RGB',(r.width,r.height+H),'#0c0f1a');o.paste(r,(0,H));d=ImageDraw.Draw(o)
for k,t in enumerate(('deep gamboge','gamboge')):d.text((r.width*(k+.5)/2,H//2),t,font=ImageFont.truetype(pr.FONT,int(Z*4)),fill='#ecedf0',anchor='mm')
s=386;b=Image.new('RGB',(r.width,s));q=ImageDraw.Draw(b)
for i,h in enumerate(['003153','960018','00663a','620654','e49b0f']):q.rectangle([i*s,0,i*s+s-1,s],fill='#'+h)
o=stack([o,b],Z,'0c0f1a');o.save(O+'plural-gamboge.png');o.save(CHECK+'turns.png')
