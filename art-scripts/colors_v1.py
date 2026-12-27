from paths import *
from kit import *
# apple: a base, b shade, c shine, d stalk/leaf
def home(cols):
    g=load('home - cat on sill.png')
    for y in range(32,40):
        for x in range(82,90):
            c=g[y][x]
            if y<34 or (y==34 and c in'A'): 
                if c in'AB':g[y][x]={'A':cols[3],'B':cols[4]}[c]
            elif c=='D':g[y][x]=cols[0]
            elif (x,y) in((88,37),(87,38),(84,39),(85,39),(86,39)):g[y][x]=cols[1]
            elif c=='W':g[y][x]=cols[2]
    return g
old=load('home - cat on sill.png')
half=home(('b9788f','8f5f8a','eaeefb','414d79','5f8a7a'))
full=home(('d8324a','94204a','eaeefb','3b2b2c','4fa045'))
if __name__=='__main__':
    side([image(x,8) for x in(half,full)]).save(CHECK+'m1.png')
    side([image([r[60:96] for r in x[24:46]],16) for x in(old,half,full)]).save(CHECK+'m1z.png')
