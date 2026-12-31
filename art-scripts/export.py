# Turns the art into the pictures of the game: 2 columns for the eyes 50 and 100. For what's in the hands
# there are 2 rows, behind and in front of what's around the neck.
from paths import *
import io,contextlib,os,sys
with contextlib.redirect_stdout(io.StringIO()):
    from accn import *
    from kit import empty_store,GRAYS
    import skinny
OUT=GAME+'images/'
X0,Y0,WW,HH=-12,-16,40,50
FIXED={'#':'0c0f1a','k':'252a3d','X':'ecedf0','x':'bec1ca','S':'a3abc5','e':'a8794f','f':'6a4c32','A':GRAYS['A']}
STENCIL={**FIXED,'w':'ffffff','t':'c0c0c0',**dict.fromkeys('135pv','ff0000'),**dict.fromkeys('246uV','800000')}
GREETER={**FIXED,'W':'ecedf0','s':'bec1ca','R':'e82630','r':'a4142c'}
def px(p):return {(i+p.x0,j+p.y0):c for j,r in enumerate(p.g) for i,c in enumerate(r) if c and c!='.'}
def own_(d):return {k:{'W':'w','s':'t','D':'t'}.get(c,c) for k,c in d.items()}
def shift(d,x,y=0):return {(a+x,b+y):c for (a,b),c in d.items()}
def shadow(d):
    f=[x for (x,y),c in d.items() if y==31 and c=='#'];l,q=min(f),max(f);s={}
    for y,a,b in((31,l-1,q+1),(32,l-2,q+2),(33,l,q)):
        for x in range(a,b+1):s[x,y]='A'
    return {**s,**d}
def put(im,d,col,row,colors):
    for (x,y),c in d.items():
        X,Y=x-X0,y-Y0;assert 0<=X<WW and 0<=Y<HH,(x,y,c)
        h=colors[c];im.putpixel((col*WW+X,row*HH+Y),tuple(int(h[i:i+2],16) for i in(0,2,4))+(255,))
def save(name,frames,colors=STENCIL):   # frames[row][column]
    im=Image.new('RGBA',(WW*2,HH*len(frames)))
    for r,row in enumerate(frames):
        for c,d in enumerate(row):put(im,d,c,r,colors)
    os.makedirs(os.path.dirname(OUT+name),exist_ok=True);im.save(OUT+name+'.png')
SCRAPPED=['bandage','suspenders','roller_skates','tattoo']
HEAD=['headband','tiara','earrings','earmuffs'];MOUTH=['gum','cigarillo'];NECK=['neckerchief']
OLDROW={'head':'bowler top_hat tirol_hat hard_hat party_hat chef_hat sun_hat straw_hat beanie baseball_cap beret crown hair_bow flower headphones bike_helmet fur_hat flat_cap cowboy_hat headscarf'.split(),
 'eyes':'monocle eye_patch round_glasses sunglasses'.split(),'mouth':['pipe'],'neck':'tie bow_tie scarf apron necklace'.split(),
 'hand':'handbag backpack briefcase umbrella cane balloon shopping_bag gloves yogurt'.split()}
ROW={'head':OLDROW['head']+HEAD,'eyes':OLDROW['eyes'],'mouth':OLDROW['mouth']+MOUTH,'neck':OLDROW['neck']+NECK,
 'hand':OLDROW['hand']+[k for k in NEW if k not in SCRAPPED+HEAD+MOUTH+NECK]}
def base_(u):return own_(px(base(E1 if u else E5,bool(u))))
def skull_(u):
    d={k:c for k,c in base_(u).items() if k[1]<=13}
    return d if u else skinny.skull(d)
TORSO={k:c for k,c in base_(1).items() if k[1]>=14}
def creases(arm):return {(11+i,arm+j):'k' for j,r in enumerate(ARM.strip('\n').split('\n')) for i,c in enumerate(r) if c=='k'}
def worn(k,u):   # on the head, the eyes, the mouth or the neck
    p=S(x0=-16,y0=-20,w=52,h=58);(NEW[k][5] if k in NEW else CASES[k][6])(p,u)
    assert not any(c is None for r in p.g for c in r),k
    d={a:c for a,c in px(p).items() if c not in 'Ws'}
    if k=='apron':
        for x in range(12,17):
            for y in range(21,25):d[x,y]='4' if y==21 else '3'
        for x in range(11,15):
            for y in(25,26):d[x,y]='3'
    return d
def sleeve_(x,w,y0,y1):return {(X,y):'k' if X in(x,x+w-1) else '#' for X in range(x,x+w) for y in range(max(17,y0),y1+1)}
def hand(k):   # (behind, in front), without the skull
    F=px((nside if k in NEW else sfigure)(k,True));arm=(NEW[k][4] if k in NEW else CASES[k][4])
    if k in('gloves','lasso'):
        g=shift(px(M()),-4);F=shift(F,-4);sleeve={a for a,c in g.items() if c=='#' and (16<=a[1]<=18 or a[0]<7)}
        keep=lambda a,c:c not in '#k' or a in sleeve
        F={a:c for a,c in F.items() if not(a[1]<=13 and a[0]>=6 and c in 'wt#')}
        back={a:'#' for a,c in F.items() if a[1]>=14 and a not in sleeve or a[0]>=7};back.update({a:'k' for a,c in F.items() if c=='k'});back={a:c for a,c in back.items() if a[1]>=14}
        return back,{**sleeve_(10,6,17,21),**{a:c for a,c in F.items() if keep(a,c)}}
    if k=='shopping_bag':
        F={a:c for a,c in F.items() if not(a[1]<=13 and a[0]>=6 and c in 'wt#')}
        front={a:c for a,c in F.items() if c!='#' or 22<=a[1]<=25 and a[0]<=15}
        return {a:'#' for a,c in F.items() if c in '#k'},front
    if k=='yogurt':F={a:('X' if c=='w' and 15<=a[1]<=17 else c) for a,c in F.items()}
    B=base_(1);cr=creases(arm) if arm!=NONE else {}
    front=sleeve_(11,5,arm,arm+6) if arm!=NONE else {}
    front={**front,**{a:c for a,c in F.items() if B.get(a)!=c and not(a in cr and c=='k') and a[1]>=(14 if B.get(a) in('w','t') else -99)}}
    if any(c in 'k' and a[0]<=9 or a==(3,21) for a,c in F.items()):   # the arm goes ahead over what's around the neck
        for j,r in enumerate(FORWARD.strip('\n').split('\n')):
            for i,c in enumerate(r):
                if c in '#k':front.setdefault((5+i,17+j),c)
    return {**TORSO,**cr},front
def everything():
    H={'empty':({**TORSO,**creases(17)},{**sleeve_(11,5,17,23),**{(x,y):'t' if (x,y)==(14,26) else 'w' for x in(12,13,14) for y in(24,25,26)}})}
    H.update({k:hand(k) for k in ROW['hand']})
    for k,(bk,fo) in H.items():save('people/'+k,[[shadow({**(bk if u else skinny.body(bk)),**skull_(u)}) for u in(0,1)],[skinny.held(k,fo),fo]])
    for row in('head','eyes','mouth','neck'):
        for k in ROW[row]:save('people/'+k,[[skinny.worn(k,worn(k,0)),worn(k,1)]])
    h=lambda d:shadow({k:c for k,c in d.items()})
    save('greeter_heimatlos',[[h(skinny.greeter(px(front(E5[1],E5[1],E5[0])))),h(px(fr(PLAIN,'tall')))],[h(skinny.greeter_side(px(W()))),h(px(M()))]],GREETER)
def rooms():
    g=empty_store();door={}
    for y in range(64):
        for x in range(96):
            if 5<=x<=30 and 5<=y<=52:
                door[x,y]=g[y][x];g[y][x]=g[y][33]
    OPEN='''
AAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAA
'''
    o={k:c for k,c in door.items()}
    for y in range(7,40):
        for x in range(7,29):o[x,y]='D' if y<31 else 'C'
    for x,y in((7,31),):pass
    for y in range(41,53):      # more light comes in than through the window
        for x in range(5,31):
            if not 43<=y<=46:o[x,y]='B'
        if not 43<=y<=46:
            for x in range(7+(y-41)//2,min(31,29+(y-41)//2)):o[x,y]='C' if (x+y)%2 or y<43 else 'B'
    # houses across the street, and the door leaf that's open to the inside
    for x0,x1,top in((12,17,22),(18,23,18),(24,28,24)):
        for y in range(top,31):
            for x in range(x0,x1+1):o[x,y]='C'
    for x,y in((14,25),(14,28),(20,21),(20,24),(20,27),(22,21),(22,24),(22,27),(26,27)):o[x,y]='D'
    for x in range(7,29):o[x,30]='B'
    for y in range(7,40):
        for x in range(7,12):o[x,y]='C' if x<11 else 'A'
    for y in range(11,29):
        for x in(8,9):o[x,y]='D' if y not in(16,17,22) else 'C'
    for y in range(30,36):o[8,y]=o[9,y]='B'
    for n,d in(('door_shut',door),('door_open',o)):
        im=Image.new('RGB',(26,48))
        for (x,y),c in d.items():h=GRAYS[c];im.putpixel((x-5,y-5),tuple(int(h[i:i+2],16) for i in(0,2,4)))
        im.save(OUT+n+'.png')
    # the store goes on to all sides, for screens of any shape
    RX,RY,RW,RH=-112,-68,320,200;im=Image.new('RGB',(RW,RH))
    CAN='.DDDDDDD.\nCCCCCCCCC\nDDDDDDDDC\nDDBBDBBDC\nDDBBDBBDC\nDDDDDDDDC\nCCCCCCCCB\n.BBBBBBB.'.split('\n')
    PER=64
    def shelf(x,y):   # one more piece of the shelves after another, 64 wide
        k=(x-96)%PER;a=lambda c:c if c else 'A'
        if y<=12:   # milk, bread, bread, milk
            for s0,s1,at in((84,91,7),(66,79,19),(66,79,37),(84,91,55)):
                if at<=k<=at+s1-s0:return g[y][s0+k-at]
            return 'A'
        if 13<=y<=15 or 26<=y<=28 and False:return g[y][80]
        if 16<=y<=25:
            if k<=3 and 18<=y:c=CAN[y-18][k+5];return c if c!='.' else 'A'
            for s0,s1,at in((80,89,8),(67,74,24),(67,74,34),(80,89,46)):
                if at<=k<=at+s1-s0:return g[y][s0+k-at]
            if 59<=k<=63 and 18<=y:c=CAN[y-18][k-59];return c if c!='.' else 'A'
            return 'A'
        if y in(26,27):return g[y][70]
        if 28<=y<=37:
            for s0,s1,at in((77,85,2),(77,85,12),(67,74,28),(77,85,42),(77,85,52)):
                if at<=k<=at+s1-s0:return g[y][s0+k-at]
            return g[y][65]
        return g[y][80]
    for Y in range(RH):
        for X in range(RW):
            x,y=X+RX,Y+RY
            if y<0:c='B' if y<-2 or x<62 else 'C'
            elif y>=64:c='B'
            elif x<0:c=g[y][2] if y!=2 else 'BC'[x%2]
            elif x<96:c=g[y][x]
            else:c=shelf(x,y)
            h=GRAYS[c];im.putpixel((X,Y),tuple(int(h[i:i+2],16) for i in(0,2,4)))
    im.save(OUT+'entrance.png');return im
if __name__=='__main__':
    everything();im=rooms();n=sum(map(len,ROW.values()));print(n,'things',{k:len(v) for k,v in ROW.items()});assert n==58
    a=im.crop((92,60,320,136)).resize((228*7,76*7),0);d=[Image.open(OUT+x+'.png').resize((26*7,48*7),0) for x in('door_shut','door_open')]
    for i,x in enumerate(d):a.paste(x,((5+20+i*34)*7,(5+8)*7))
    a.save(CHECK+'room.png')
    r=Image.open(OUT+'entrance.png').convert('RGBA');r.paste(Image.open(OUT+'door_shut.png'),(117,73))
    h=Image.open(OUT+'greeter_heimatlos.png').crop((WW,0,2*WW,HH));r.paste(h,(112+38+X0,68+26+Y0),h)
    r.crop((112+8,68-5,112+86,68+73)).save(OUT+'small_greeter.png')
