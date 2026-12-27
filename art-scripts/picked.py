# The scenes with picked wall colors. The other shades keep their distance to the wall in hue, saturation and value.
from paths import *
import io,contextlib,colorsys,sys
with contextlib.redirect_stdout(io.StringIO()):
    import hues
    from hues import *
hsv=lambda h:colorsys.rgb_to_hsv(*(int(h[i:i+2],16)/255 for i in(0,2,4)))
def ramp(wall):
    H,S_,V=hsv(CO['C']);h,s,v=hsv(wall);o={}
    for k in 'ABCDL':
        a,b,c=hsv(CO[k]);o[k]=''.join('%02x'%round(255*t) for t in colorsys.hsv_to_rgb((a-H+h)%1,min(1,b*s/S_),min(1,c*v/V)))
    o['C']=wall;return o
if __name__=='__main__':
    walls=sys.argv[2:];R={('#'+w+(' (OG)' if w==CO['C'] else '')):ramp(w) for w in walls}
    for k,v in R.items():print(k,v)
    hues.HUE=R;hues.shades=lambda n:R[n]
    for names,f,t in((['morning','cooking','reading','evening','petting','end'],'scenes-home-','h'),(['cafeteria','store','interview','prison','office'],'scenes-other-places-','o')):
        a=hues.hue_sheet(names,f+sys.argv[1]+'.png');a.resize((a.width//2,a.height//2)).save(CHECK+'%s.png'%t)
