import random,sys
R=random.Random(int(sys.argv[1]) if len(sys.argv)>1 else 20261227517)
M='men';WO='women';N='anybody'
HEAD={'bowler':M,'flat cap':M,'headscarf':WO,'sun hat':WO,'hair bow':WO,'flower':WO,'beanie':N,'baseball cap':N,'beret':N,'fur hat':N,'straw hat':N,'bike helmet':N,'headphones':N}
RARE={'top hat':M,'Tyrolean hat':M,'cowboy hat':N,'hard hat':N,'party hat':N,"chef's hat":N,'crown':N}
EYES={'monocle':M,'round glasses':N,'sunglasses':N,'eye patch':N}
MOUTH={'moustache':M,'pipe':M}
NECK={'tie':M,'bow tie':M,'necklace':WO,'scarf':N,'apron':N}
HAND={'briefcase':M,'purse':WO,'backpack':N,'umbrella':N,'cane':N,'balloon':N}
def step():
    while True:
        v=round(R.gauss(0,1.75))
        if -5<=v<=5:return v
for n in(1,2):
    who=R.choices(['man','woman','non-binary'],[49,49,2])[0];ok=lambda d:[k for k,v in d.items() if v==N or who=='non-binary' or (v==M)==(who=='man')]
    wear=[]
    for d,c in((HEAD,.65),(EYES,.35),(MOUTH,.3),(NECK,.35),(HAND,.4)):
        if d is HEAD and R.random()<.15:d=RARE
        o=ok(d)
        if o and R.random()<c:wear.append(R.choice(o))
    print(n,who,wear,'bone',(step(),step()))
