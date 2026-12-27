from paths import *
from blind import *
def swap(im,m):
    a=np.asarray(im.convert('RGB')).copy();h=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],'uint8')
    for k,v in m.items():
        q=(a==h(k)).all(-1);print(k,int(q.sum()));a[q]=h(v)
    return Image.fromarray(a)
Y={'5aa566':'ddaa33','33704a':'9a7020'}
def sheet(rows,name):
    r=stack([side([a,sim(a)],Z,'5e6686') for a in rows],Z,'5e6686')
    H=Z*8;o=Image.new('RGB',(r.width,r.height+H),'#0c0f1a');o.paste(r,(0,H));d=ImageDraw.Draw(o)
    for x,t in((.25,'regular'),(.75,'red-green color blind')):d.text((r.width*x,H//2),t,font=ImageFont.truetype(pr.FONT,int(Z*4)),fill='#ecedf0',anchor='mm')
    o.save(O+name);o.save(CHECK+'turns.png')
if __name__=='__main__':
    sheet([s1(),swap(s2(),Y)],'color-blind-das-yellow.png')
    print({k:hexsim(k) for k in('ddaa33','9a7020','b5343a')})
