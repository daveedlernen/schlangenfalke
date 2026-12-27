import io,contextlib,numpy as np,itertools
with contextlib.redirect_stdout(io.StringIO()):
    from far import D,P,lin
def LAB(l):
    l=np.clip(l,0,1);m=np.cbrt(l@np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]]).T)
    return 100*m@np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.7827717662,-.8086757660]]).T
V=[np.eye(3),D,P]
def e(hs):x=np.array([lin(h) for h in hs]);return [LAB(x@M.T) for M in V]
three=['4d33ff','ff3333','33ffeb'];bg=['0c0f1a','7c86a4','5e6686','ecedf0']
g=np.linspace(0,255,18).round().astype(int);G=np.array(list(itertools.product(g,g,g)));H=['%02x%02x%02x'%tuple(c) for c in G]
c=G/255;l=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4);C=[LAB(l@M.T) for M in V]
def mind(refs):
    R=e(refs);return np.min([np.min(np.linalg.norm(C[k][:,None]-R[k][None],axis=2),axis=1) for k in range(3)],axis=0)
if __name__=='__main__':
    a=mind(three);b=mind(bg);
    print('gaps among three',[int(min(np.linalg.norm(x[i]-x[j]) for i,j in((0,1),(0,2),(1,2)))) for x in e(three)])
    for need in(8,12):
        s=np.where(b>=need,a,0);o=np.argsort(-s)[:8];print('one more, bg gap',need,[(H[i],int(s[i])) for i in o])
    for h in('ffee33','ffff66','620654','cc33ff','c8860a','ff99ff','ffcc00'):
        x=e([h]+three+bg);print(h,[[int(round(np.linalg.norm(m[0]-m[j]))) for j in range(1,8)] for m in x[1:]])
