from blind2 import *
T={'003153':'4d33ff','2c5f88':'8f80ff','b5343a':'ff3333','7d2029':'b02430','5aa566':'33ffeb','33704a':'1faa9e'}
if __name__=='__main__':
    sheet([swap(s1(),T),swap(s2(),T)],'color-blind-three-bright.png')
    print({k:hexsim(k) for k in('4d33ff','ff3333','33ffeb','e82630')})
