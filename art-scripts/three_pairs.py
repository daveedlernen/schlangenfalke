from paths import *
from tall import *
z=15;st=27;L=5;figs=[]
for k in('circle','50'):figs+=[front(FULL[k][1],FULL[k][1],FULL[k][0]),pr.prof(FULL[k][1],top=FULL[k][0])]
figs+=[fr(PLAIN,'tall'),side_tall()]
r=pr.strip(figs,None,z=z,st=st,L=L);d=ImageDraw.Draw(r)
for i,n in enumerate(('original circle','full 50','100, taller head, skinny side')):d.text(((L-1+54*i+25.5)*z,50*z),n,font=ImageFont.truetype(pr.FONT,int(z*3.1)),fill='#ecedf0',anchor='mm')
r.save(MOCKUPS+'heimatlos-circle-50-and-tall-100.png');r.save(CHECK+'turns.png');print(r.size)
