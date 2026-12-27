# The cafeteria's sign with a light yellow tint: as light and dark as before, only the hue changes.
from paths import *
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from signs import *
    from hues import lch,hexa
def lit(m):   # yellow light on the sign: more red and green, less blue
    return caf(*(''.join('%02x'%min(255,round(int(CO[k][i:i+2],16)*m[i//2])) for i in(0,2,4)) for k in 'DAL'))
if __name__=='__main__':
    C_=[('Original',caf()),('Light tint',lit((1.1,1.04,.86))),('A bit more',lit((1.13,1.05,.74))),('The most',lit((1.16,1.06,.6)))]
    z,gap,cap=14,36,80;w,h=96*z,64*z;o=Image.new('RGB',(2*w+3*gap,2*(h+cap)+gap),'#0c0f1a');d=ImageDraw.Draw(o);f=ImageFont.truetype(pr.FONT,44)
    for i,(t,g) in enumerate(C_):
        x=(gap,w+2*gap)[i%2];y=gap+(i//2)*(h+cap);o.paste(render(g,z),(x,y));d.text((x+w//2,y+h+36),t,font=f,fill='#ecedf0',anchor='mm')
        print(t,g.g[5][40],g.g[6][36],g.g[8][38])
    o.save(OUT+'cafeteria-sign-tint.png');o.resize((o.width//2,o.height//2)).save(CHECK+'n.png')
