"""Little comic voices and props for Pirates 3D. No recorded speech or samples.
The singer uses a glottal pulse train, moving formants and aspirated consonants.
"""
from compose import np, s, span, write, samples, env, noise, smooth, delay, R
from math import pi

rng = np.random.default_rng(907)
VOWELS = {'a':(755,1180,2630),'o':(500,870,2310),'u':(343,708,2125),
          'i':(323,2056,2923),'e':(515,1769,2507),'r':(499,1232,1591)}

def syllable(d, f0, f1, v1, v2, size, breath=.04, rasp=.02, chirp=.26):
    t=span(d)
    m=smooth((t-breath)/(.43*d))
    u=np.clip((t-breath)/(d-breath),0,1)
    fq=(f0+(f1-f0)*u)*(1+chirp*np.sin(pi*u**.49)+.017*s(6*t)+.014*noise(t,2,63))
    ph=np.cumsum(fq)/R
    pulse=sum(s(k*ph+.08*np.sin(ph)*k*.01)/k**.6 for k in range(1,21) if k*f0<R*.44)
    hush=noise(t,250,4500)
    pulse=pulse*(smooth(t/(breath+.015))*(.9+rasp*s(ph*.5)))+hush*(.5*(1.-smooth(t/(breath+.027)))+rasp*.65)
    a=np.zeros_like(t)
    for k,(lo,hi) in enumerate(zip(VOWELS[v1],VOWELS[v2])):
        center=(lo+m*(hi-lo))*size
        radius=np.exp(-pi*[104,133,203][k]/R)
        c=2*radius*np.cos(2*pi*center/R)
        z=np.zeros_like(t)
        for j in range(2,len(t)):z[j]=pulse[j]+c[j]*z[j-1]-radius**2*z[j-2]
        a+=z/np.std(z)*[1,.76,.35][k]
    return a*env(t,.023,.34*d)*(.82+.16*s(.65*t/d))

def put(track,at,b,amp=1):
    start=samples(at)
    track[start:start+len(b)]+=b*amp

def room(a):
    for t,g in ((.034,.23),(.079,.12),(.133,.114),(.218,.07)):delay(a,t,g)
    return a*env(np.arange(len(a))/R,.001,.12)

for name,v,form in [('bram',119,1.),('zora',215,1.165)]:
    laugh=span(1.34)*0
    for j,(at,d,f) in enumerate([(0,.24,1.32),(.242,.185,1.19),(.438,.204,1.08),(.677,.32,.94)]):
        put(laugh,at,syllable(d,v*f*1.07,v*f*.74,'a','o' if j==3 else 'a',form,.048,.095,.35),1-j*.085)
    write(name+'_lach',room(laugh),.73)
    shout=span(.97)*0
    put(shout,.0,syllable(.281,v*1.03,v*1.14,'i','o',form,.011,.033))
    put(shout,.321,syllable(.42,v*1.46,v*.78,'o','u',form,.082,.09))
    write(name+'_ahoi',room(shout),.7)
    hic=span(.64)*0
    put(hic,.0,syllable(.16,v*.96,v*2.35,'u','i',form,.027,.145,.05))
    put(hic,.212,syllable(.112,v*1.75,v*1.04,'e','u',form,.018,.05))
    write(name+'_hik',room(hic),.62)

duck=span(.91)*0
for point,freq,pitch in [(0,396,233),(.31,459,275)]:
    t=span(.257)
    ph=np.cumsum((freq+(pitch-freq)*t/t[-1])*(1+.138*s(t*3.86)+.012*s(t*31)))/R
    v=np.tanh(2.84*(s(ph)+.53*s(2*ph)+.23*s(4*ph)))+.26*s(3*ph)
    put(duck,point,v*env(t,.025,.11))
write('kwak',room(duck),.65)

bird=span(.96)*0
for point,start,end,d in [(0,780,1947,.146),(.18,953,730,.173),(.4,1492,534,.346)]:
    t=span(d)
    ph=np.cumsum((start+(end-start)*t/d)*(1+.094*s(t*17)+.029*noise(t,8,105)))/R
    wave=(s(ph)+.54*s(ph*1.945)+.14*s(3*ph)+.049*noise(t,400,3560))*env(t,.043,d*.36)
    put(bird,point,wave*(.76+.18*s(t*23)))
write('koko',room(bird),.56)

cork=span(1.35)*0
for j,(at,k) in enumerate([(0,918),(.183,369),(.252,499),(.354,347),(.51,516),(.658,468)]):
    t=span(.23)
    ph=t*k*(.53+(1.46 if j else .78)*t/.23)
    a=(s(ph)+.26*s(ph*2.04)+noise(t,350,2400)*(.36 if j==0 else .094))*np.exp(-t*(32 if j==0 else 17))
    put(cork,at,a*env(t,.002,.095),1.2 if j==0 else .48)
write('plop',room(cork),.74)

coins=span(1.57)*0
for i,k in enumerate([76,79,83,86,88,91]):
    t=span(.8)
    f=440*2**((k-69)/12)
    put(coins,i*.081,(s(f*t)+.32*s(t*f*2.41)+.29*s(t*f*1.024))*env(t,.004,.22)*np.exp(-t*8))
write('buit',room(coins),.6)
