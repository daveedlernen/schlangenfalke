from paths import *
import warm;from warm import *
warm.LAST=10
# name, skull, its shadow, eyes when they are not dark
ST=[('Healthy','ecedf0','bec1ca',None),('Sick','b2c4aa','8ca184',None),('Dying','5e5f60','4c4d51',None),('Dead','000000','000000','25262b')]
def line(st,z=15,step=26):
    r=row([(F,*x[1:]) for x in st],z,step=step,left=6);r=r.crop((0,z*6,r.width,r.height));d=ImageDraw.Draw(r)
    for i,x in enumerate(st):d.text(((6+i*step+9)*z,z*4),x[0],font=ImageFont.truetype(t.FONT,z*3),fill='#ecedf0',anchor='mm')
    return r
if __name__=='__main__':
    r=line(ST);r.save(MOCKUPS+'heimatlos-health-3.png');r.save(CHECK+'turns.png')
