# Greener, OG, and the OG turned 7 and 14 degrees toward purple.
from paths import *
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()):
    import hues
    from picked import *
def turned(deg):h,s,v=hsv(CO['C']);return ''.join('%02x'%round(255*t) for t in colorsys.hsv_to_rgb((h+deg/360)%1,s,v))
W={'greener':'7c8fa3','OG':CO['C'],'7° to purple':turned(7),'14° to purple':turned(14)}
R={k:ramp(w) for k,w in W.items()}
for k,v in R.items():print(k,v,[round(t*q) for t,q in zip(hsv(v['C']),(360,100,100))])
hues.HUE=R;hues.shades=lambda n:R[n]
for names,f,t in((['morning','cooking','reading','evening','petting','end'],'scenes-home-','h'),(['cafeteria','store','interview','prison','office'],'scenes-other-places-','o')):
    a=hues.hue_sheet(names,f+'four-walls.png',z=7);a.resize((a.width//2,a.height//2)).save(CHECK+'%s.png'%t)
