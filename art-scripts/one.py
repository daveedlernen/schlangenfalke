import sys,grimbo_items as gi
title,t,blue,out=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]),sys.argv[4]
gi.BLUE=blue;gi.HEAD=((title,t),);gi.sheet2(out)
print({k:gi.mix_(gi.CO[k],gi.IT[k],gi.amount(k,t)) for k in gi.IT})
