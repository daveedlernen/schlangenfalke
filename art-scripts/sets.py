from paths import *
from slim import *
from kit import side
a,b='.##.','####';c,d_='.#.','###'
FULL={'circle':(5,[a,b,b,a]),'50':(4,[a,b,b,b,a]),'100':(3,[a,b,b,b,b,a])}
SKIN={'circle':(5,[c,d_,d_,c]),'50':(4,[c,d_,d_,d_,c]),'100':(3,[c,d_,d_,d_,d_,c])}
def line(side,title,z=13,st=27,L=5):
    figs=[]
    for k in FULL:figs+=[front(FULL[k][1],FULL[k][1],FULL[k][0]),pr.prof(side[k][1],top=side[k][0])]
    im=pr.strip(figs,None,z=z,st=st,L=L);d=ImageDraw.Draw(im);f=lambda s:ImageFont.truetype(pr.FONT,int(z*s))
    for i,k in enumerate(FULL):d.text(((L-1+54*i+25.5)*z,50*z),k,font=f(3.6),fill='#ecedf0',anchor='mm')
    d.text((im.width//2,4*z),title,font=f(3.6),fill='#ecedf0',anchor='mm')
    return im
if __name__=='__main__':
    r=stack([line(FULL,'full front, full side'),line(SKIN,'full front, skinny side')],0)
    r.save(MOCKUPS+'heimatlos-eyes-full-and-skinny-side.png');r.save(CHECK+'turns.png');print(r.size)
