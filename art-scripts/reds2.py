from paths import *
from reds import *
A,B='620654','3a0333'
t=side([swap(s2(),{'b5343a':r,'7d2029':q,'5aa566':A,'33704a':B}).crop((40*Z,14*Z,96*Z,64*Z)) for _,r,q in P],Z,'5e6686')
H=Z*8;o=Image.new('RGB',(t.width,t.height+H),'#0c0f1a');o.paste(t,(0,H));d=ImageDraw.Draw(o)
for k,(n,_,_) in enumerate(P):d.text((t.width*(k+.5)/3,H//2),n,font=ImageFont.truetype(pr.FONT,int(Z*3.6)),fill='#ecedf0',anchor='mm')
o.save(O+'accessories-tyrian-more-purple.png');o.save(CHECK+'turns.png')
L=lambda h:lab(lin(h))
for p in('66023c',A,'5b1f6e'):print(p,[(n,int(round(np.linalg.norm(L(p)-L(r))))) for n,r,_ in P],'blue',int(round(np.linalg.norm(L(p)-L('003153')))))
