from paths import *
from greens import *
P=[('cochineal','960018','5f0a1c'),('deep vermilion','b32d1a','741c14'),('orange red','c4401c','822a14')]
S_=[('66023c','3d0226'),('e3a857','a4743a')]
if __name__=='__main__':
    ims=[]
    for a,b in S_:ims.append(side([swap(s2(),{'b5343a':r,'7d2029':q,'5aa566':a,'33704a':b}).crop((40*Z,14*Z,96*Z,64*Z)) for _,r,q in P],Z,'5e6686'))
    t=stack(ims,Z,'5e6686');H=Z*8;o=Image.new('RGB',(t.width,t.height+H),'#0c0f1a');o.paste(t,(0,H));d=ImageDraw.Draw(o)
    for k,(n,_,_) in enumerate(P):d.text((t.width*(k+.5)/3,H//2),n,font=ImageFont.truetype(pr.FONT,int(Z*3.6)),fill='#ecedf0',anchor='mm')
    o.save(O+'accessories-different-red.png');o.save(CHECK+'turns.png')
