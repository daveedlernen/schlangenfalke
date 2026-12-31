# The body and the head that go with the eyes 50. They're the ones for the eyes 100 with a few pixels less.
# These three numbers say how many, and rooms.py and export.py draw every picture with them. After a change,
# look at the hands, and at what they hold.
SIDE=2    # off the back of the body, from the side
FRONT=1   # off each side of the body, from the front
HEAD=1    # off the back of the head, from the side
# Which columns go, the first ones first, for someone who looks to the left and has the body on the columns 8 to 17.
BODY,LEGS,SKULL=[17,13,16],[17,11,16],[14,15,16]
EDGES=[(5,12),(6,11)]   # from the front, with the body on the columns 2 to 15
def without(d,cols,first=-99,last=99):   # these columns go, and everything to the right of them moves up
    return {(x-sum(c<x for c in cols) if first<=y<=last else x,y):v for (x,y),v in d.items() if not(first<=y<=last and x in cols)}
def skull(d,x=0,y=0):   # x and y are for pictures that have everyone in another place
    return without(d,[c+x for c in SKULL[:HEAD]],last=10+y)
def body(d,x=0):
    return without(without(d,[c+x for c in BODY[:SIDE]],14,26),[c+x for c in LEGS[:SIDE]],27)
def side(d):return {**{k:c for k,c in skull(d).items() if k[1]<=13},**{k:c for k,c in body(d).items() if k[1]>=14}}
def front(d,edges=EDGES):
    l,r=zip(*edges[:FRONT]) if FRONT else ((),())
    return {(x if y<14 else x+sum(x<c for c in l)-sum(c<x for c in r),y):v for (x,y),v in d.items() if y<14 or x not in l+r}
def held(k,d):   # what's in front of the body. The arm gets narrower, and the hand and most things stay as they are
    if k=='backpack':return without(d,[16,14,15][:SIDE],14)
    arm=lambda a,c:c in '#k' or k=='bracelet' and a[1]<=23 and c not in 'wt'
    return {**body({a:c for a,c in d.items() if arm(a,c)}),**{a:c for a,c in d.items() if not arm(a,c)}}
# What's on the head: the column that goes first, and the last row that gets shorter. What isn't here stays
# where it is.
HATS={'beanie':18,'baseball_cap':14,'beret':14,'fur_hat':19,'bike_helmet':14,'bowler':14,'flat_cap':14,'headscarf':16,'sun_hat':14,
 'headband':14,'cowboy_hat':12,'hard_hat':16,'chef_hat':16,'crown':15,'top_hat':14,'tirol_hat':17,'eye_patch':17}
LAST={'bike_helmet':2,'headscarf':99}
ENDS={'straw_hat':range(-3,4),'tirol_hat':[1]}   # rows with a pattern, which get shorter at the end
FORWARD={'hair_bow':1,'flower':2}   # these keep their shape and move away from the back of the head
NECKS={'scarf':([14,15,16],13),'neckerchief':([14,15,16],13),'apron':([13,16,15],14)}   # and the first row
def worn(k,d):
    if k in NECKS:return without(d,NECKS[k][0][:SIDE],NECKS[k][1])
    if k in FORWARD and HEAD:return {(x-FORWARD[k],y):c for (x,y),c in d.items()}
    for i in range(HEAD):
        ends={(max(x for x,b in d if b==y),y) for y in ENDS.get(k,()) if any(b==y for a,b in d)}
        rest={a:c for a,c in d.items() if a[1] not in ENDS.get(k,())}
        d={**{a:c for a,c in d.items() if a[1] in ENDS.get(k,()) and a not in ends},**(without(rest,[HATS[k]],last=LAST.get(k,10)) if k in HATS else rest)}
    return d
def moved(f,d,x,y,turned=False):   # f for someone who's elsewhere in the picture, or looks to the right
    s=-1 if turned else 1
    return {(s*(a-x),b-y):c for (a,b),c in f({(s*a+x,b+y):c for (a,b),c in d.items()}).items()}
def pocket(d):   # of the vest, from the front
    if not FRONT:return d
    for x in range(9,14-FRONT):d[x,19]='R'
    d[10,19]=d[11,19]='W';return d
def greeter(d):   # Heimatlos in the vest, with one arm up. The hand stays where it is, so the arm gets longer
    for k in range(FRONT):
        l,r=5+k,13-k;o={}
        for (x,y),c in d.items():
            if y<14 or l<x<r or x>r and y<=17:o[x,y]=c
            elif x not in(l,r):o[x+1 if x<l else x-1,y]=c
        for y in(15,16,17):o[r,y]='#'
        w=[x for (x,y),c in o.items() if y==22 and c=='R']
        for x in(min(w),max(w)):o[x,23]='#'
        d=o
    return pocket(d)
def greeter_side(d):return {**{k:c for k,c in skull(d,4,-1).items() if k[1]<=13},**{k:c for k,c in body(d,2).items() if k[1]>=14}}
def seated(d):   # on a chair, looks to the right
    cols=[7,10,13][:SIDE]
    return {(x+sum(x<c for c in cols) if y>=14 else x,y):v for (x,y),v in d.items() if y<14 or x not in cols}
