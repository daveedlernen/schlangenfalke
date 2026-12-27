from paths import *
from kit import *
SK=[r[:14] for r in load('sprite - greeter side.png')[:13]]
for r in SK[13:]:pass
def skull(p,x,y):   # looks left
    t=[list(r) for r in SK];t[12]=t[12][:14]
    return p.put(t,x,y,True)
CB=[r[:] for r in load('sprite - customer.png')]
def carrier():   # the hunched customer with the bag, without beret and monocle
    p=S();b=[r[:] for r in CB]
    for y in range(14):b[y]=['.']*24
    b[14]=list('..........#######.......');b[15]=list('..........#########.....')
    for y in range(16,32):b[y]=[c if (x>9 or c in'#') else '.' for x,c in enumerate(b[y])]
    p.put(b,0,0);p.put(groceries(),0,0);p.box(8,14,13,14,'#');skull(p,6,1)
    p.put(['WWWW','WWWW','WDW'],0,23);p.put(['.'*4+'#'*6]*2,0,23)
    return p
def beret():
    p=S().put([[{'Y':'o','y':'q'}.get(c,c) for c in r] for r in CB],0,0)
    return p.put(groceries(),0,0)
def scarf():   # headscarf and handbag
    p=carrier()
    p.put('''
......ooooooo.....
....ooooooooooo...
...ooooooooooooo..
..oooooooooooooooo
..qqqqqooooooooooo
.......qqooooooooo
.........qoooooooo
.........qoooooooo
.........qoooooooo
.........qoooooooo
.........qooooooo.
.........qooooooo.
.........qoooooo..
........qooooooo..
...qqqqooooooooo..
...ooqoooooooo....
..ooo.qooo........
..oo..............
''',5,0)
    p.put('''
...o...
..o.o..
.o...o.
ooooooo
qqqqqqq
ooosooo
ooooooo
.qqqqq.
''',15,18)
    return p
def cowboy():   # hat and moustache
    p=carrier()
    p.put('''
......ooo..ooo......
.....oooooooooo.....
.....oooooooooo.....
.....oooooooooo.....
.....oooooooooo.....
.....qqqqqqqqqq.....
o...oooooooooooo...o
oooooooooooooooooooo
.oooooooooooooooooo.
...qqqqqqqqqqqqqq...
''',3,-5)
    p.put('''
..ooooo..
.oooooooo
ooooqqooo
oo.....qq
''',4,10)
    return p
def legs(p,x,y=24):
    p.put('''
##########
##########
##########
.####.####
.####.####
.####.####
#####.####
#####.####
''',x,y);return p
def gentleman():   # top hat and cane, in a tailcoat
    p=S();skull(p,6,1)
    p.box(8,14,13,14,'#');p.box(8,15,17,24,'#');p.put('WW\nW.',8,14)
    p.box(18,20,18,28,'#');p.box(17,24,19,27,'#');p.box(19,27,19,29,'#')
    legs(p,8)
    p.put('''
.........kk
........##k
......####k
...######k.
########k..
######kk...
''',5,16)
    p.box(2,18,3,31,'o');p.box(3,24,3,31,'q');p.box(0,17,2,17,'o');p.box(-1,18,0,19,'o')
    p.box(2,19,5,21,'W');p.box(3,21,3,21,'D')
    p.put('''
..oooooooooo..
..oooooooooo..
..oooooooooo..
..oooooooooo..
..oooooooooo..
..oooooooooo..
..oooooooooo..
..qqqqqqqqqq..
..oooooooooo..
oooooooooooooo
.qqqqqqqqqqqq.
''',6,-7)
    return p
def party():   # party hat and balloon
    p=S();
    p.box(20,1,20,12,'D');p.put('D',19,13)
    p.put('''
..ooooo..
.ooooooo.
ooWoooooo
oWooooooo
oooooooqo
oooooooqo
oooooooqo
.ooooqqo.
..ooqoo..
...ooo...
....q....
''',16,-10)
    skull(p,5,1)
    p.box(8,14,12,14,'#');p.box(7,15,16,24,'#');legs(p,7)
    p.put('''
......##
.....###
....###.
.#####..
#####...
###.....
''',13,13);p.put('.WWW\nWWWW\nWWW.',18,11)
    p.put('''
....WW....
....oo....
....oo....
...qqqq...
...oooo...
..oooooo..
..qqqqqq..
.oooooooo.
.oooooooo.
qqqqqqqqqq
''',8,-8)
    p.box(7,17,8,23,'k');p.box(6,24,8,25,'W')
    return p
def student():   # headphones and backpack
    p=S()
    p.put('''
..ooooo.
.ooooooo
oooooooo
oooooooo
oqqqqqqo
oooooooo
oooooooo
oooooooo
oooooooo
.qqqqqq.
''',15,15)
    skull(p,5,2)
    p.box(8,15,12,15,'#');p.box(7,16,15,25,'#');legs(p,7)
    p.put('ooo.\n.ooo\n...o\n...o\n...o\n...o\n..oo\n.oo.',10,15)
    p.put('kk\nkk\nkk\nkk\nkk',8,18);p.put('.kk\nkkk',9,23)
    p.box(12,1,15,1,'o');p.box(13,2,16,2,'o');p.box(14,3,16,3,'o');p.box(14,4,15,6,'q')
    p.put('.ooo.\nooooo\nooqoo\nooqoo\nooooo\n.ooo.',12,6)
    return p
ALL=[('yellow',beret),('pink',scarf),('green',cowboy),('purple',gentleman),('teal',party),('orange',student)]
GOODS={'e':'dc9444','f':'9a5422','h':'d9a566','i':'a87440','j':'8a5530','l':'7a4a2c'}
HALF={'e':'c9987a','f':'8d6460','h':'c6ab98','i':'9b8480','j':'83696a','l':'715a66'}
def lineup():
    w=172;base=empty_store();g=[[base[y][33] if y>2 else 'B' for _ in range(w)] for y in range(64)]
    g[2]=['BC'[x%2] for x in range(w)]
    for i,(c,f) in enumerate(ALL):paint(g,f(),5+i*28,26,c)
    return g
def store(c,f,x=59):
    g=empty_store();h=S().put(load('sprite - greeter side.png'),0,0)
    paint(g,h,32,26);paint(g,f(),x,26,c);return g
if __name__=='__main__':
    image(lineup(),10,GOODS).save(CHECK+'m3.png')
    o=load('store - customer leaves.png')
    print('same as the original:',sum(a!=b for r,q in zip(o,store('yellow',beret)) for a,b in zip([P.get(c,c) for c in r],[P.get(c,c) for c in q])))
    side([image(store('yellow',beret),8,HALF),image(store('yellow',beret),8,GOODS)]).save(CHECK+'m2.png')
    t=[image(store(c,f),7,GOODS) for c,f in ALL];stack([side(t[:3]),side(t[3:])]).save(CHECK+'m4.png')
