import numpy as np,itertools
D=np.array([[.367322,.860646,-.227968],[.280085,.672501,.047413],[-.011820,.042940,.968881]])
P=np.array([[.152286,1.052583,-.204868],[.114503,.786281,.099216],[-.003882,-.048116,1.051998]])
def lin(h):
    c=np.array([int(h[i:i+2],16)/255 for i in(0,2,4)]);return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def lab(l):
    l=np.clip(l,0,1);m=np.cbrt(np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]])@l)
    return 100*np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.7827717662,-.8086757660]])@m
def rep(n,t):
    print(n)
    for v,M in(('regular',np.eye(3)),('deutan',D),('protan',P)):
        L=[lab(M@lin(h)) for h in t];print('  ',v,' '.join(f'{a}-{b} {np.linalg.norm(L[i]-L[j]):.0f}' for (i,a),(j,b) in itertools.combinations(enumerate('blau rot gruen'.split()),2)))
rep('now',['003153','b5343a','5aa566']);rep('now second',['2c5f88','b5343a','5aa566'])
rep('tol high contrast',['004488','bb5566','ddaa33'])
rep('okabe blue verm yellow',['0072b2','d55e00','f0e442']);rep('okabe blue verm green',['0072b2','d55e00','009e73']);rep('okabe blue orange',['0072b2','d55e00','e69f00'])
rep('ours, das yellow',['003153','b5343a','ddaa33'])
