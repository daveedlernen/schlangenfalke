# One wall color in two versions: all shades moved the same way, and the darker shades turned further toward green.
from paths import *
import io,contextlib,sys
with contextlib.redirect_stdout(io.StringIO()):
    import hues
    from picked import *
def greener(wall,a=178,b=216):   # the hue (OKLCH) of the shadows and of the floor; as light and as strong as before
    r=ramp(wall)
    for k,h in(('A',a),('B',b)):L,C,_=lch(r[k]);r[k]=hexa(L,C,h)
    return r
if __name__=='__main__':
    w='7c8fa3';R={'blue now':ramp(CO['C']),'same method':ramp(w),'greener shadows':greener(w)}
    for k,v in R.items():print(k,v,[round(lch(v[x])[2]) for x in 'ABCDL'])
    hues.HUE=R;hues.shades=lambda n:R[n]
    for names,f,t in((['morning','cooking','reading','evening','petting','end'],'scenes-home-','h'),(['cafeteria','store','interview','prison','office'],'scenes-other-places-','o')):
        a=hues.hue_sheet(names,f+'7c8fa3.png');a.resize((a.width//2,a.height//2)).save(CHECK+'%s.png'%t)
