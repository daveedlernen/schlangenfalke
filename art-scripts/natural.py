# The store with food in natural colors. Gender colors stay on what can have any color: the milk carton, the egg box, the basket.
from paths import *
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    import scenes
    from scenes import *
N={'a':'c4482f','b':'93301f','c':'e08a6c',          # red, leans toward orange
   'g':'7f9440','h':'5d6f30',                       # leaf green
   'j':'e0c860','l':'b89a3e','n':'f1e2a0',          # pale yellow
   'o':'b07c50','q':'855838','i':'d3a878',          # baked
   'd':'8f6b52','f':'6b4d3c','z':'b08e70',          # mushroom
   'e':'ead9c0','y':'c8b496','X':'ecedf0','S':'4c3a30'}
def nat(t,keep=''):return [[N.get(c,c) if c not in keep else c for c in r] for r in t.strip('\n').split('\n')]
NAT={'apple':nat('''
.....gg..
....Sgh..
.aaaSaaa.
aaaaaaaaa
acXaaaaba
acaaaaaba
aaaaaabba
.aaaaaba.
..aabbb..
'''),'banana':nat('''
.........SS.
.........jj.
.........jj.
........jjj.
S......njjl.
jj...nnjjll.
jjnnnnjjjl..
.jjjjjjlll..
..llllll....
'''),'croissant':nat('''
.....iioo.....
...qoiioooq...
..ooqoiooqoo..
.oiooqooqooio.
ooqoo.qq.ooqoo
ooqq......qqoo
.oq........qo.
'''),'bread':nat('''
..ooiiooooo..
.oiqooiqooiq.
oiqooiqooiqoo
ooooooooooooq
ooooooooooqqq
.oooooqqqqqq.
'''),'mushroom':nat('''
...ddddd...
.dddXXdddd.
.dddddddXd.
dXXddddddXd
ddddddXdddd
.fffffffff.
...eeeey...
...eeeey...
....eey....
'''),'eggs':nat('''
.ee..ee..ee.
eXeyeXeyeXey
eeeyeeeyeeey
pppppppppppp
puupuupuupuu
.uuuuuuuuuu.
''','pu'),'pizza':nat('''
.qooooooooqq.
qooiiooooooqq
.jjjjjjjjjjll
.jaajjjgjaaj.
..aabjjjjabj.
..jbbjjjjjjj.
...jjjaajjj..
...jgjabjj...
....jjjjj....
....jjjl.....
.....jl......
'''),'egg':nat('''
..ee..
.eXee.
.eXee.
eeeeey
eeeeyy
.eeyy.
''')}
GEN={'apple':'1','banana':'3','milk':'3','croissant':'5','mushroom':'1','bread':'5','eggs':'p','pizza':'3'}
def shop(tags):
    old=dict(FOOD);w=lambda t:'\n'.join(''.join('o' if c!='.' else '.' for c in r) for r in t)
    keep=scenes.stand,scenes.size
    scenes.size=lambda n:(max(map(len,NAT[n])),len(NAT[n])) if n in NAT else keep[1](n)
    def stand_(g,n,x,floor):g.put(NAT.get(n,FOOD[n]),x,floor-scenes.size(n)[1]+1)
    scenes.stand=stand_;FOOD['egg']=NAT['egg']
    g=store();scenes.stand,scenes.size=keep;FOOD.update(old)
    if tags:
        for f,row in zip((17,34,51),STOCK):
            W=95-27-2;q=W/len(row)
            for i,k in enumerate(row):
                c=30+round(i*q)+round(q/2)-4;g.box(c,f+2,c+7,f+4,GEN[k]).box(c+2,f+3,c+5,f+3,'X')
    return g
if __name__=='__main__':
    render(shop(True),20).save(OUT+'store-price-tags.png');render(shop(True),10).save(CHECK+'n.png')
    C_=[('Before',store()),('Natural colors',shop(False)),('Natural colors, and the gender on the price tags',shop(True))]
    z,gap,cap=14,36,80;w,h=96*z,64*z;o=Image.new('RGB',(2*w+3*gap,2*(h+cap)+gap),'#0c0f1a');d=ImageDraw.Draw(o);f=ImageFont.truetype(pr.FONT,44)
    for i,(t,g) in enumerate(C_):
        x=(gap,w+2*gap,(o.width-w)//2)[i];y=gap+(i//2)*(h+cap);o.paste(render(g,z),(x,y));d.text((x+w//2,y+h+36),t,font=f,fill='#ecedf0',anchor='mm')
    o.save(OUT+'store-natural-food.png')
