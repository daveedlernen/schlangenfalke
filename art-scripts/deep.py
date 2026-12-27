from paths import *
from greens import *
G={**R,'5aa566':'285e19','33704a':'173b10'}
if __name__=='__main__':
    im=side([swap(f,G) for f in(s1(),a1(),s2())],Z,'5e6686');im.save(O+'accessories-three-pigments.png');im.save(CHECK+'turns.png')
    L=lambda h:lab(lin(h))
    for h in('003153','960018','285e19','173b10','0c0f1a','414968','5e6686'):print(h,'L %.0f'%L(h)[0],'to black %.0f'%np.linalg.norm(L(h)-L('0c0f1a')))
    print('green-blue %.0f green-red %.0f blue-red %.0f'%tuple(np.linalg.norm(L(a)-L(b)) for a,b in(('285e19','003153'),('285e19','960018'),('003153','960018'))))
