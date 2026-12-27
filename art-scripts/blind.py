from paths import *
from pairs import *
from PIL import Image,ImageDraw,ImageFont
import people as pe,turns as tu,numpy as np
from cyclist import look
from rolled import own
def leaver(eye,red_bag=True):   # das Kopftuch, die Einkaufstasche
    p=S();q=pe.carrier();f=pe.scarf()
    for j in range(len(p.g)):
        for i in range(len(p.g[0])):
            y=j+p.y0;x=i+p.x0;p.g[j][i]=q.g[j][i] if y>=17 and x>=12 else f.g[j][i]
    tu.retone(p,tu.DAS);look(p,eye,False)
    if red_bag:tu.retone(p,{'h':'3','i':'4','j':'4','l':'4'})
    return own(p)
M_=np.array([[.367322,.860646,-.227968],[.280085,.672501,.047413],[-.011820,.042940,.968881]])   # Machado 2009, no green cones
def sim(im):
    pal={}
    im=im.convert('RGB');a=np.asarray(im);u,inv=np.unique(a.reshape(-1,3),axis=0,return_inverse=True)
    c=u/255;l=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)@M_.T;l=l.clip(0,1)
    s=np.where(l<=.0031308,l*12.92,1.055*l**(1/2.4)-.055);return Image.fromarray((s*255).round().astype('uint8')[inv.reshape(-1)].reshape(a.shape))
def hexsim(h):return '%02x%02x%02x'%sim(Image.new('RGB',(1,1),'#'+h)).getpixel((0,0))
Z=10
def s1():
    e=FULL['100'];return shot2(scene([(side_tall(e[1],e[0]),35,26),(flip(cyclist(0,e,True)),5,26)]),color(2,1),'A customer comes in and looks at you.',Z)
def s2(bone=(-2,0),**k):
    e=FULL['100'];h=side_tall(e[1],e[0]);return shot2(scene([(flip(h),43,26),(leaver(FULL['50'],**k),69,26)]),color(*bone),'A customer leaves with a full bag.',Z)
if __name__=='__main__':
    for n in('003153','2c5f88','b5343a','7d2029','5aa566','33704a','e82630','a4142c','5e6686','7c86a4'):print(n,hexsim(n))
    r=stack([side([s1(),sim(s1())],Z,'5e6686'),side([s2(),sim(s2())],Z,'5e6686')],Z,'5e6686')
    H=Z*8;o=Image.new('RGB',(r.width,r.height+H),'#0c0f1a');o.paste(r,(0,H));d=ImageDraw.Draw(o)
    for x,t in((.25,'regular'),(.75,'red-green color blind')):d.text((r.width*x,H//2),t,font=ImageFont.truetype(pr.FONT,int(Z*4)),fill='#ecedf0',anchor='mm')
    o.save(O+'color-blind-two-customers.png');o.save(CHECK+'turns.png');print(o.size)
