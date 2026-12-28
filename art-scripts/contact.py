from paths import *
from PIL import Image
from export import *
RED={**{k:('960018','5f0a1c') for k in CASES}}
ART={'der':('003153','2c5f88'),'die':('960018','5f0a1c'),'das':('00663a','003d23')}
def cols(k):
    c=(NEW[k][2] if k in NEW else CASES[k][2]);o=c['o']
    return {'1':ART['der'],'3':ART['die'],'5':ART['das'],'p':('d6910d','95610b'),'v':('620654','3a0333')}[o]
def layer(k,row,u,bone=('f0e7d0','c3b8a0')):
    im=Image.open(OUT+'people/%s.png'%k).crop((u*WW,row*HH,u*WW+WW,row*HH+HH));a,b=cols(k) if k!='empty' else ('ff0000','800000')
    m={(255,255,255):bone[0],(192,192,192):bone[1],(255,0,0):a,(128,0,0):b,(48,48,48):BGc['A']};p=im.load()
    for y in range(HH):
        for x in range(WW):
            if p[x,y][3] and p[x,y][:3] in m:h=m[p[x,y][:3]];p[x,y]=tuple(int(h[i:i+2],16) for i in(0,2,4))+(255,)
    return im
def person(wears,u):
    h=next((k for k in wears if k in ROW['hand']),'empty');im=Image.new('RGBA',(WW,HH),'#'+BGc['C'])
    def on(k,row,dx=0):l=layer(k,row,u);im.paste(l,(dx,0),l)
    on(h,0)
    for k in wears:
        if k in ROW['neck']:on(k,0,NECK_AT.get(h,0))
    on(h,1)
    for r in('eyes','mouth','head'):
        for k in wears:
            if k in ROW[r]:on(k,0)
    return im.transpose(0)
NECK_AT={'shopping_bag':3}
def sheet_(rows,z,f):
    w=max(map(len,rows));o=Image.new('RGB',(w*WW,len(rows)*HH))
    for j,r in enumerate(rows):
        for i,ws in enumerate(r):o.paste(person(ws,(i+j)%2),(i*WW,j*HH))
    o.resize((o.width*z,o.height*z),0).save(f)
if __name__=='__main__':
    A=['empty']+ROW['hand'];all_=[[k] for k in ROW['hand']+ROW['head']+ROW['eyes']+ROW['mouth']+ROW['neck']]
    sheet_([all_[i:i+12] for i in range(0,60,12)],4,CHECK+'c1.png')
    sheet_([[[n]+([h] if h!='empty' else []) for h in A[:12]] for n in ROW['neck']],4,CHECK+'c2.png')
    sheet_([[[n]+([h] if h!='empty' else []) for h in A[12:]] for n in ROW['neck']],4,CHECK+'c3.png')
