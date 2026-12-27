from paths import *
from rolled import *
import copy,sys
def prof(eye,fx=10,top=3):   # Heimatlos from the side; fx is the front edge of the eye before turning them to face left
    p=copy.deepcopy(SIDE);p.box(7,5,10,8,'W')
    for j,r in enumerate(eye):          # eyes are written facing left: front on the left
        for i,c in enumerate(r):
            if c=='#':p.box(fx-i,top+j,fx-i,top+j,'#')
    return flip(p)
def strip(figs,labels,z=15,st=27,L=5,extra={}):
    BGc={k:mix(STORES['m45'][k],BLUE[k],.5) for k in 'ABCD'};w=L*2+st*(len(figs)-1)+22
    rows_=['C']*19+['B']*3+['A']+['B']*23
    im=Image.new('RGB',(w*z,(46+8)*z),'#0c0f1a');d=ImageDraw.Draw(im)
    for y,k in enumerate(rows_):d.rectangle((0,y*z,w*z,(y+1)*z-1),fill='#'+BGc[k])
    m={'#':'0c0f1a','k':'252a3d','W':'ecedf0','s':'bec1ca','D':'bec1ca','R':'e82630','r':'a4142c',**WORD,**extra};Y=8
    for n,f in enumerate(figs):
        X=L+n*st-1;xs=[i+f.x0 for i,c in enumerate(f.g[31-f.y0]) if c=='#'];l,q=X+min(xs),X+max(xs)
        for yy,lo,hi in((31,l-1,q+1),(32,l-2,q+2),(33,l,q)):d.rectangle((lo*z,(Y+yy)*z,(hi+1)*z-1,(Y+yy+1)*z-1),fill='#'+BGc['A'])
        for j,r in enumerate(f.g):
            for i,c in enumerate(r):
                if c and c!='.':x=X+i+f.x0;y=Y+j+f.y0;d.rectangle((x*z,y*z,(x+1)*z-1,(y+1)*z-1),fill='#'+m[c])
        if labels:d.text(((X+15.5)*z,50*z),labels[n],font=ImageFont.truetype(FONT,int(z*3.4)),fill='#ecedf0',anchor='mm')
    return im
E5=[['.##.','####','####','####','####','.##.'],['###.','####','####','####','####','###.'],['##.','###','###','###','###','##.'],['#..','##.','###','###','##.','#..'],['#.','##','##','##','##','#.']]
if __name__=='__main__':
    r=strip([prof(e) for e in E5[:3]+E5[4:]],list('1234'),z=18);r.save(MOCKUPS+'heimatlos-profile-semicircle-eyes.png');r.save(CHECK+'turns.png');print(r.size)
