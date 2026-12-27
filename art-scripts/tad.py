from greens import *
if __name__=='__main__':
    L=lambda h:lab(lin(h))
    for h in('285e19','306b20','327022','960018'):print(h,'L %.1f'%L(h)[0])
    trio([{'5aa566':'285e19','33704a':'173b10'},{'5aa566':'327022','33704a':'1d4714'}],'accessories-green-lighter.png',['#285E19','a tad lighter'])
