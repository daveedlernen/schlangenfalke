# Every environment in the three wall colors, with the food rule everywhere.
from paths import *
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    import scenes,hues
    from natural import *
    from picked import ramp
    from kit import empty_store
N.update({'M':'a35a41','B':'6f3828','H':'cf8f72'})
NAT['sausage']=nat('''
.MMMMMMMMMM.
MMHHHHMMMMMM
MMMMMMMMMMBB
.BBBBBBBBBB.
''')
scenes.FOOD.update(NAT)
scenes.size=lambda n:(max(map(len,r)),len(r)) if (r:=[*(scenes.FOOD[n].split('\n') if isinstance(scenes.FOOD[n],str) else scenes.FOOD[n])]) else None
def tagged():
    g=store()
    for f,row in zip((17,34,51),STOCK):
        W=95-27-2;q=W/len(row)
        for i,k in enumerate(row):c=30+round(i*q)+round(q/2)-4;g.box(c,f+2,c+7,f+4,GEN[k]).box(c+2,f+3,c+5,f+3,'X')
    return g
def entrance():   # the greeter
    g=G();g.g=[list(r) for r in empty_store()]
    fig(g,turn(cells(sfigure('bowler',True))),5,26,bone=BONES[0]);fig(g,fr(PLAIN,'tall'),41,26);return g
WALLS={'greener':'7c8fa3','OG':'7c86a4','purpler':'7c7da4'};R={k:ramp(w) for k,w in WALLS.items()}
ENV={'kitchen':('Kitchen',morning),'cooking':('Kitchen, cooking',cooking),'day':('Living room, by day',reading),'night':('Living room, in the evening',evening),
     'entrance':('Store entrance, where you greet',entrance),'store':('Store, shopping',tagged),'interview':('Interview',interview),'cafeteria':('Cafeteria',cafeteria),
     'prison':('Prison',prison),'office':('Release form',office),'end':('The end of the life',end)}
def sheet3(names,f,z=8,gap=28,cap=60,head=70):
    w,h=96*z,64*z;o=Image.new('RGB',(3*w+4*gap,head+len(names)*(h+cap)+10),'#0c0f1a');d=ImageDraw.Draw(o)
    f1=ImageFont.truetype(pr.FONT,42);f2=ImageFont.truetype(pr.FONT,34)
    for i,(c,r) in enumerate(R.items()):
        x=gap+i*(w+gap);d.text((x+w//2,head//2),c+'  #'+WALLS[c],font=f1,fill='#ecedf0',anchor='mm')
        for j,n in enumerate(names):
            t,g=ENV[n];y=head+j*(h+cap);p={**r,**{k:dark(r[k]) for k in 'ABCD'},'l':dark(r['C'],.25)} if n=='end' else r
            o.paste(render(g(),z,p),(x,y));d.text((x+w//2,y+h+27),t,font=f2,fill='#ecedf0',anchor='mm')
    o.save(OUT+f);print(f,o.size);return o
if __name__=='__main__':
    for names,f,t in((['kitchen','cooking','day','night'],'walls-home.png','1'),(['entrance','store','interview','cafeteria'],'walls-store-cafeteria.png','2'),(['prison','office','end'],'walls-prison-end.png','3')):
        a=sheet3(names,f);a.resize((a.width//2,a.height//2)).save(CHECK+'w%s.png'%t)
