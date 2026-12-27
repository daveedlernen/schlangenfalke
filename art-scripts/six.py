import sys,random,io,contextlib
sys.argv=['x','7']
with contextlib.redirect_stdout(io.StringIO()):
    import customers as c
R=random.Random(612);c.R=R
MOUTH={'pipe':c.M}
def person(fixed=None):   # fixed: slots the text on the screen already decides
    who=R.choices(['man','woman','non-binary'],[49,49,2])[0]
    if fixed and 'who' in fixed:who=fixed['who']
    ok=lambda d:[k for k,v in d.items() if v==c.N or who=='non-binary' or (v==c.M)==(who=='man')]
    h=R.gauss(175.3,7.48) if who=='man' else R.gauss(161.3,6.9) if who=='woman' else R.choice([160,176])
    wear=[]
    for n,d,p in(('head',c.HEAD,.65),('eyes',c.EYES,.35),('mouth',MOUTH,.3),('neck',c.NECK,.35),('hand',c.HAND,.4)):
        if d is c.HEAD and R.random()<.15:d=c.RARE
        o=ok(d);hit=o and R.random()<p;pick=R.choice(o) if o else None
        if fixed and n in fixed:
            if fixed[n]:wear.append(fixed[n])
        elif hit:wear.append(pick)
    return who,100 if h>=168.3 else 50,wear,(c.step(),c.step())
if __name__=='__main__':
    for i,f in enumerate([None,None,None,{'who':'woman','head':'headscarf','hand':'shopping bag'},{'hand':'gloves'},{'hand':'Joghurt'}],1):print(i,*person(f))
