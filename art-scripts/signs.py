# The cafeteria with the sign as before, in yellow, and in the color of die Suppe.
from paths import *
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    from natural import *
def caf(frame='D',board='A',letters='L'):
    g=cafeteria();g.box(33,5,62,15,frame).box(34,6,61,14,board);text(g,'SUPPE',38,8,letters)
    fig(g,person_front('bowler',True),18,21,bone=BONES[2],shadow=False,upto=0);return g
if __name__=='__main__':
    C_=[('Sign as before',caf()),('Yellow sign',caf('b89a3e','e0c860','0c0f1a')),('Sign in the color of die Suppe',caf('4','3','X'))]
    z,gap,cap=14,36,80;w,h=96*z,64*z;o=Image.new('RGB',(2*w+3*gap,2*(h+cap)+gap),'#0c0f1a');d=ImageDraw.Draw(o);f=ImageFont.truetype(pr.FONT,44)
    for i,(t,g) in enumerate(C_):
        x=(gap,w+2*gap,(o.width-w)//2)[i];y=gap+(i//2)*(h+cap);o.paste(render(g,z),(x,y));d.text((x+w//2,y+h+36),t,font=f,fill='#ecedf0',anchor='mm')
    o.save(OUT+'cafeteria-signs.png');o.resize((o.width//2,o.height//2)).save(CHECK+'n.png');print(o.size)
