# The rooms stay as they are; only the items (gender colors, vest, food, tags) go toward Grimbo.
from paths import *
import io,contextlib,math
with contextlib.redirect_stdout(io.StringIO()):
    from grimbo import *
    from env import entrance
def unlab(L,a,b):
    l=(L+.3963377774*a+.2158037573*b)**3;m=(L-.1055613458*a-.0638541728*b)**3;s=(L-.0894841775*a-1.291485548*b)**3
    v=(4.0767416621*l-3.3077115913*m+.2309699292*s,-1.2684380046*l+2.6097574011*m-.3413193965*s,-.0041960863*l-.7034186147*m+1.707614701*s)
    return ''.join('%02x'%round(255*min(1,max(0,12.92*c if c<=.0031308 else 1.055*max(c,0)**(1/2.4)-.055))) for c in v)
def mix_(p,q,t=.5):return unlab(*(x*(1-t)+y*t for x,y in zip(lab(p),lab(q))))
PUR,PURD='6a4a68','45304a'    # Grimbo has no purple
IT={'1':B1,'2':B2,'3':R_,'4':K_,'5':G2,'6':G1,'p':Y_,'u':O_,'v':PUR,'V':PURD,'R':O_,'r':R_}
def food_near(h):
    L,a,b=lab(h);C=math.hypot(a,b);H=math.degrees(math.atan2(b,a))%360
    fam=[W_,B3,B2,B1,N_] if C<.022 else [W_,O_,R_,K_] if H<58 or H>330 else [W_,Y_,O_,R_,K_] if H<107 else [Y_,G3,G2,G1] if H<175 else [W_,B3,B2,B1]
    return min(fam,key=lambda g:abs(lab(g)[0]-L)+.25*math.dist(lab(g)[1:],(a,b)))
BLUE=None   # how far the blue for der goes, if it differs from the rest
def amount(k,t):return BLUE if BLUE is not None and k in('1','2') else t
KEEP=set()
for w,d in BONES:KEEP|={w,d}
BACK={v:k for k,v in CO.items() if k in IT}
def grimmer(g,t,rooms):
    keep=KEEP|set(rooms.values());memo={}
    for r in g.g:
        for i,k in enumerate(r):
            if k is None or k=='.':continue
            if k in memo:r[i]=memo[k];continue
            if k in IT:n=mix_(CO[k],IT[k],amount(k,t))
            elif len(k)==6 and k not in keep:n=mix_(k,IT[BACK[k]],amount(BACK[k],t)) if k in BACK else mix_(k,food_near(k),t)
            else:n=k
            memo[k]=n;r[i]=n
    return g
PRICE=dict(lemon=2,butter=3,croissant=2,cucumber=2,jam=3,coffee=2,noodles=3,water=2)
def shot2(f,ramp_,t,z):
    g=f(False)
    if t:grimmer(g,t,ramp_)
    im=picture(g,ramp_,-2,1,97,62).convert('RGB');im=im.resize((im.width*z,im.height*z),0)
    if f is store_g:
        d=ImageDraw.Draw(im);ft=tag_font(round(z*2.1));nn=nouns()
        for r,(fl,row) in enumerate(zip(SHELVES,(('lemon','butter','croissant'),('cucumber','jam','coffee'),('noodles','water')))):
            for i,n in enumerate(row):
                mid=(40,62,84)[i] if r<2 else (45,79)[i];tx,g_=nn[n];tx+='  $%d'%PRICE[n];w=d.textlength(tx,font=ft);cx=(mid+2)*z;cy=(fl+2.5)*z;h=z*1.55
                k=GENDER[g_][0];col=mix_(CO[k],IT[k],amount(k,t)) if t else CO[k];b=max(2,z//4)
                d.rectangle([cx-w/2-z*.8-b,cy-h-b,cx+w/2+z*.8+b,cy+h+b],fill='#0c0f1a');d.rectangle([cx-w/2-z*.8,cy-h,cx+w/2+z*.8,cy+h],fill='#'+col)
                d.text((cx,cy),tx,font=ft,fill='#0c0f1a' if g_=='plural' else '#fbf0d2',anchor='mm')
    return im
def people_g(_):
    g=walls()
    for i,(k,t,b) in enumerate((('scarf',0,0),('handbag',1,2),('book',0,3),('flowers',1,4),('gum',0,0))):
        o=G();fig(o,person_front(k,t),1+i*19,24,bone=BONES[b]);over(g,o)
    return g
SC=[('Customers',people_g,OG),('Store',store_g,OG),('Kitchen',kitchen_g,GREEN),('Cafeteria',cafeteria_g,PURPLE)]
HEAD=(('Now',0),('Halfway to Grimbo',.5),("Grimbo's own colors",1))
def sheet2(out,z=8,gap=24,head=64,cap=46):
    w,h=100*z,62*z;q=len(HEAD);o=Image.new('RGB',(q*w+(q+1)*gap,head+len(SC)*(h+cap)+gap//2),'#0c0f1a');d=ImageDraw.Draw(o);f1=tag_font(round(z*3.6));f2=tag_font(round(z*3))
    for i,(t,m) in enumerate(HEAD):
        x=gap+i*(w+gap);d.text((x+w//2,head//2),t,font=f1,fill='#ecedf0',anchor='mm')
        for j,(n,f,r) in enumerate(SC):y=head+j*(h+cap);o.paste(shot2(f,r,m,z),(x,y));d.text((x+w//2,y+h+cap//2),n,font=f2,fill='#bec1ca',anchor='mm')
    o.save(out)
if __name__=='__main__':
    sheet2(CHECK+'items.png');print({k:mix_(CO[k],IT[k]) for k in IT})
