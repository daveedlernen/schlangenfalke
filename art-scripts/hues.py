# Every scene with green, red and blue rooms: the same lightness and the same strength of color (OKLCH), only another hue.
from paths import *
import io,contextlib,math,sys
with contextlib.redirect_stdout(io.StringIO()):
    from scenes import *
def lin(v):v/=255;return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
def gam(v):v=min(1,max(0,v));return round(255*(12.92*v if v<=.0031308 else 1.055*v**(1/2.4)-.055))
def lch(h):
    r,g,b=(lin(int(h[i:i+2],16)) for i in(0,2,4))
    l,m,s=(x**(1/3) for x in(.4122214708*r+.5363325363*g+.0514459929*b,.2119034982*r+.6806995451*g+.1073969566*b,.0883024619*r+.2817188376*g+.6299787005*b))
    L,a,b=.2104542553*l+.793617785*m-.0040720468*s,1.9779984951*l-2.428592205*m+.4505937099*s,.0259040371*l+.7827717662*m-.808675766*s
    return L,math.hypot(a,b),math.degrees(math.atan2(b,a))%360
def hexa(L,C,H):
    a,b=C*math.cos(math.radians(H)),C*math.sin(math.radians(H))
    l,m,s=(x**3 for x in(L+.3963377774*a+.2158037573*b,L-.1055613458*a-.0638541728*b,L-.0894841775*a-1.291485548*b))
    return ''.join('%02x'%gam(v) for v in(4.0767416621*l-3.3077115913*m+.2309699292*s,-1.2684380046*l+2.6097574011*m-.3413193965*s,-.0041960863*l-.7034186147*m+1.707614701*s))
HUE={'green':155,'red':20,'blue':None}
def tint(h,hue):L,C,H=lch(h);return h if hue is None else hexa(L,C,hue)
def shades(name):return {k:tint(CO[k],HUE[name]) for k in 'ABCDL'}
def colors(name,scene):
    r=shades(name);return {**r,**{k:dark(r[k]) for k in 'ABCD'},'l':dark(r['C'],.25)} if scene=='end' else r
def hue_sheet(names,f,z=8,gap=28,cap=60):
    w,h=96*z,64*z;N=len(HUE);o=Image.new('RGB',(N*w+(N+1)*gap,len(names)*(h+cap)+cap+gap),'#0c0f1a');d=ImageDraw.Draw(o);font=ImageFont.truetype(pr.FONT,36 if z>7 else 30)
    for j,n in enumerate(names):
        g=next(g for m,g,_ in SHOTS if m==n)()
        for i,c in enumerate(HUE):
            x=gap+i*(w+gap);y=cap+j*(h+cap);o.paste(render(g,z,colors(c,n)),(x,y));d.text((x+w//2,y+h+28),NAMES[n]+', '+c,font=font,fill='#ecedf0',anchor='mm')
    o=o.crop((0,cap-gap,o.width,o.height));o.save(OUT+f);print(f,o.size);return o
if __name__=='__main__':
    for c in HUE:print(c,shades(c),[tuple(round(v,3) for v in lch(shades(c)[k])) for k in 'AD'])
    for names,f,t in((['morning','cooking','reading','evening','petting','end'],'scenes-home-three-hues.png','h'),(['cafeteria','store','interview','prison','office'],'scenes-other-places-three-hues.png','o')):
        a=hue_sheet(names,f);a.resize((a.width//2,a.height//2)).save(CHECK+'%s.png'%t)
