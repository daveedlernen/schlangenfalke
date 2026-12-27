from paths import *
from tip import *
s=['.#.','###','###','###','###','.#.']
def pic2(lx,rx,fx,z=18):
    a=S(x0=0,y0=0,w=24,h=32).put(eyes(lx,3,s,rx,3,s),0,0)
    im=pr.strip([front(e50,e50,4),a,pr.prof(e50,top=4),pr.prof(s,fx=fx)],None,z=z,st=28,L=4);d=ImageDraw.Draw(im)
    for i,(n,c) in enumerate((('50',9),('100',9),('50',15),('100',15))):d.text(((3+28*i+c)*z,50*z),n,font=ImageFont.truetype(pr.FONT,int(z*3.4)),fill='#ecedf0',anchor='mm')
    return im
if __name__=='__main__':stack([pic2(4,11,10,10),pic2(5,10,9,10)]).save(CHECK+'turns.png')
