from paths import *
from cochi import *
R={'b5343a':'960018','7d2029':'5f0a1c'}
def trio(cols,name,labels):
    r=side([swap(s2(),{**R,**m}) for m in cols],Z,'5e6686')
    H=Z*8;o=Image.new('RGB',(r.width,r.height+H),'#0c0f1a');o.paste(r,(0,H));d=ImageDraw.Draw(o)
    for k,t in enumerate(labels):d.text((r.width*(k+.5)/len(labels),H//2),t,font=ImageFont.truetype(pr.FONT,int(Z*4)),fill='#ecedf0',anchor='mm')
    o.save(O+name);o.save(CHECK+'turns.png')
if __name__=='__main__':
    trio([{},{'5aa566':'61a34f','33704a':'386a2f'},{'5aa566':'50c878','33704a':'2b7d4c'}],'accessories-greens.png',['green now','your green','emerald'])
    L=lambda h:lab(lin(h))
    for h in('5aa566','61a34f','50c878','960018','003153','e82630'):print(h,'L %.0f'%L(h)[0],'chroma %.0f'%np.hypot(*L(h)[1:]),'to sick %.0f'%np.linalg.norm(L(h)-L('b2c4aa')),'to old green %.0f'%np.linalg.norm(L(h)-L('5aa566')))
