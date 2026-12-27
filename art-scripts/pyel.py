from paths import *
from greens import *
def g(a,b):return {'5aa566':a,'33704a':b}
if __name__=='__main__':
    def grid(rows,name):
        ims=[]
        for r in rows:
            t=side([swap(s2(),{**R,**m}).crop((40*Z,14*Z,96*Z,64*Z)) for _,m in r],Z,'5e6686')
            H=Z*8;o=Image.new('RGB',(t.width,t.height+H),'#0c0f1a');o.paste(t,(0,H));d=ImageDraw.Draw(o)
            for k,(n,_) in enumerate(r):d.text((t.width*(k+.5)/len(r),H//2),n,font=ImageFont.truetype(pr.FONT,int(Z*3.6)),fill='#ecedf0',anchor='mm')
            ims.append(o)
        im=stack(ims,Z,'0c0f1a');im.save(O+name);im.save(CHECK+'turns.png')
    grid([[('Tyrian purple',g('66023c','3d0226')),('mauveine',g('8d029b','570461')),('deep violet',g('5b1f6e','391247'))],
          [('gamboge',g('e49b0f','a0680c')),('Indian yellow',g('e3a857','a4743a')),('deep gamboge',g('c8860a','8a5a0a'))]],'accessories-purple-yellow.png')
