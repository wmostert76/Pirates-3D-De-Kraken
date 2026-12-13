"""Small animated props for the game."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from atelier import *
for team in range(2):
    reset()
    b=Mesh("Orb")
    b.oval((0,0,0),(.392,.392,.392),'282039','Iron',24,16)
    tint='ec3221' if team==0 else '279bff'
    b.loop((0,0,0),.384,.045,tint,'Enamel',Z,24,7)
    for s in [-1,1]:
        b.loop((0,0,.074*s),.384,.019,'ffb231','Brass',Z,24,6)
    b.rod((0,0,.365),(0,0,.47),.127,'ffab35','Brass',12,.106)
    b.tube([(0,0,.46),(0,0,.56),(.06,0,.651),(.145,0,.679)],.037,'bc9054','Hemp',7)
    b.oval((.143,0,.681),[.073]*3,'ffb131','Glass',9,5)
    b.finish()
    save('orb'+str(team))
reset()
m=Mesh("Timber")
m.box((0,0,0),(.15,.83,.112),'b66735','Oak')
m.box((0,.091,.0),(.164,.065,.132),'44261b','Iron')
m.finish()
save('timber')
