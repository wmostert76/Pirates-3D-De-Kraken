"""Original 6/8 score and procedural SFX. No samples or network needed.
Run using Python, numpy and ffmpeg from any directory. All cues are in concert pitch.
"""
from pathlib import Path
import numpy as np
from math import *
import subprocess, wave, sys
root=Path(__file__).resolve().parents[1]
rng=np.random.default_rng(6259)
R=32000
def samples(d):return int(round(d*R))
def span(d):return np.arange(samples(d))/R
def smooth(x):
    x=np.clip(x,0,1)
    return x*x*(3-2*x)
def env(t,atk,release,end=None):
    if end is None:end=t[-1]
    return smooth(t/atk)*smooth((end-t)/release)
def s(phase):return np.sin(2*pi*phase)
def noise(t,low=60,hi=3000,order=2):
    a=rng.standard_normal(len(t))
    f=np.fft.rfftfreq(len(t),1/R)
    g=1/(1+(f/hi)**(2*order))**.5/(1+(low/(f+.1))**(2*order))**.5
    b=np.fft.irfft(np.fft.rfft(a)*g,n=len(t))
    return b/np.std(b)
def delay(w,dt,level):
    n=samples(dt)
    w[n:]+=w[:-n]*level
def write(name,w,peak=.9,loop=False):
    w=np.tanh(w/(np.std(w)*5.8))
    w*=peak/np.max(np.abs(w))
    w=np.clip(w,-1,1)
    ch=1 if w.ndim==1 else w.shape[1]
    data=(w*32766).astype('<i2').tobytes()
    if loop:
        subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(R),'-ac',str(ch),'-i','-','-c:a','libvorbis','-q:a','6',str(root/(name+'.ogg'))],input=data,check=True)
    else:
        with wave.open(str(root/(name+'.wav')),'wb') as f:
            f.setframerate(R);f.setsampwidth(2);f.setnchannels(ch);f.writeframes(data)
    print(name,round(len(w)/R,2),flush=True)

def effects():
    # surf, open water and wind, seamless at the loop point
    d=26.6;t=span(d)
    w=[]
    breeze=noise(t,118,944)
    for off in (0.,.61):
        swell=.5+.4*s(t*4/d+off*.14)+.1*s(t*9/d+off)
        hiss=noise(t,740,5700)*(.18+.05*noise(t,1.3,5.1))
        sea=(.074*breeze+.16*noise(t,89,480)+hiss)*(.57+swell)
        sea+=noise(t,306,2117)*.12*(1+noise(t,1.47,6.45)*.26)
        w.append(sea)
    write('ocean',np.array(w).T,.62,True)
    for name,d,pitch,powr in [('shot',1.45,88.,11.),('impact',2.45,63.,6.6),('wreck',4.4,48.,3.12)]:
        t=span(d)
        bass=s(pitch*t*.58+1.6*(1.-np.exp(-46*t)))*np.exp(-powr*t)
        b=noise(t,34,144)*.83*np.exp(-powr*.63*t)+bass
        b+=noise(t,550,8500)*.71*np.exp(-t*47)
        b+=noise(t,135,1880)*.51*np.exp(-t*powr*.73)
        if name!='shot':
            for j in range(24 if name=='impact' else 78):
                at=rng.random()**2*d*.74
                ix=samples(at);tt=span(.126)
                pulse=(noise(tt,343,2497)+s(tt*rng.uniform(128,810)))*np.exp(-tt*49)*rng.uniform(.074,.36)
                b[ix:ix+len(tt)]+=pulse
        for tm,amp in [(.071,.23),(.123,.14),(.226,.131),(.448,.074)]:delay(b,tm,amp)
        write(name,b*env(t,.001,.38))
    for name,d in [('splash',1.48),('surge',3.13)]:
        t=span(d)
        water=noise(t,40,255)*np.exp(-t*5.6)
        water+=noise(t,385,3852)*(.54+noise(t,1,39)*.071)*np.exp(-t*4.8/d)
        water+=noise(t,105,446)*.69*np.exp(-2.87*t/d)
        for j in range(160):
            ix=samples(rng.uniform(.041,d*.87))
            a=span(.091);f=rng.uniform(493,1680)
            water[ix:ix+len(a)]+=s(f*a+8354*a*a)*np.exp(-a*76)*.31
        write(name,water*env(t,.028,.28),.77)
    for name,d,f in [('growl',3.67,51.4),('screech',1.1,147.)]:
        t=span(d)
        freq=f*(.95+.42*s(t*.91/d-.109)+.066*s(4.14*t)+.029*noise(t,8,36))
        ph=np.cumsum(freq)/R
        roar=sum(s(ph*k+.04*s(t*8+k*.135))*(.26+exp(-.073*(k-6)**2))/k**.537 for k in range(1,19))
        roar=(roar+noise(t,105,864)*.27)*(.72+.18*s(t*12)+.056*noise(t,2,47))
        roar+=.24*s(ph*.5)
        roar*=env(t,d*.177,d*.48)
        for dt,a in [(.108,.29),(.178,.26),(.326,.25)]:delay(roar,dt,a)
        write(name,roar*env(t,.01,.23))
    t=span(1.7)
    freq=127.+74*t+4*s(6*t)+8*s(13*t)+noise(t,2,67)*3
    ph=np.cumsum(freq)/R
    creak=sum(s(ph*k)/k**.88 for k in range(1,13))*(.5+.25*s(t*13.4)+.43*s(1.68*t))
    creak+=noise(t,145,775)*.32
    write('strain',creak*env(t,.12,.87),.64)
    t=span(1.57)
    v=env(t,.006,.56)*np.exp(-2.67*t)*sum(s(t*614*k)*a for k,a in [(1,.7),(1.003,.39),(2.041,.41),(2.75,.189),(4.13,.094)])
    delay(v,.31,.54)
    write('bell',v,.53)
    for name,keys in [('escape',[62,69,74,78,81]),('victory',[50,57,62,66,69,74,81]),('select',[62,69]),('tap',[74])]:
        length=2.8 if name in ['escape','victory'] else .34
        t=span(length)
        cue=np.zeros_like(t)
        for i,k in enumerate(keys):
            f=440*2**((k-69)/12)
            u=np.maximum(0,t-i*(.126 if length>1 else .043))
            cue+=(s(f*u)+.27*s(f*2.013*u)+.13*s(f*3.1*u))*smooth(u/.007)*np.exp(-u*(2.64 if length>1 else 26.))
        write(name,cue*env(t,.004,.17),.68 if length>1 else .39)

def score():
    # Six quavers per bar. D minor, written for a small string section,
    # low horns, a wooden flute and two drums.
    Q=.18
    BAR=Q*6
    D=BAR*64
    score=np.zeros((samples(D+4),2),dtype=np.float64)
    def place(sig,at,level,pan):
        pos=samples(at)%samples(D)
        clip=score[pos:pos+len(sig)]
        clip[:,0]+=sig*level*sqrt(1-pan)
        clip[:,1]+=sig*level*sqrt(1+pan)
    def note(midi,at,ql,voice,amp,pan):
        if midi<1:return
        f=440*2**((midi-69)/12)*rng.uniform(.9987,1.0013)
        dur=ql*Q
        release=.093 if voice!='lute' else .5
        t=span(dur+release)
        vib=rng.uniform(4.6,6.7)
        if voice in ['violin','cello','viola']:
            atk=min(.088,dur*.316)
            count=3 if voice=='violin' else 2
            line=np.zeros_like(t)
            for i in range(count):
                phase=t*f*(1+(i-(count-1)*.5)*.0046)+.0065*f/vib*s(t*vib+i*.43)*smooth(t/.195)
                phase+=.007*s(t*10.57+i*.318)
                for k in range(1,16 if voice=='cello' else 12):
                    level=(.59+.66*exp(-((f*k-728)/507)**2)+.55*exp(-((f*k-1889)/491)**2))/k**1.13
                    line+=s(k*phase+.019*i*k)*level/count
            line+=.056*noise(t,490,3471)*np.exp(-t*14.)
            line*=env(t,atk,release+.046)*(.81+.19*s(t/(dur*2)))
        elif voice=='horn':
            phase=t*f+.019*s(5.*t)
            line=sum(s(k*phase)*level for k,level in enumerate([0,.66,.71,.43,.22,.115,.112,.049,.021,.029]))
            line*=env(t,.132,.14)*(.86+.14*s(t/dur))
        elif voice=='flute':
            phase=t*f+.054*s(5.47*t)*smooth(t/.16)
            line=s(phase)+.167*s(phase*2)+.102*s(phase*3)+.038*noise(t,756,3971)
            line*=env(t,.049,.13)*(.86+.14*s(t/dur))
        else:
            line=sum(s(k*f*(1+.000086*k*k)*t)*exp(-.24*(k-1))*np.exp(-t*(4.74+k*1.52)) for k in range(1,9))
            line*=env(t,.004,.2)
        place(line,at+rng.uniform(.002,.016),amp,pan)
    def drum(t,k,vol):
        u=span(.78)
        bass=s(u*k+1.24*(1-np.exp(-58*u)))*np.exp(-6.43*u)
        shell=(.35*s(u*k*1.58)+.48*noise(u,101,538))*np.exp(-11.72*u)
        snap=.33*noise(u,767,5612)*np.exp(-63*u)
        place((bass+shell+snap)*env(u,.002,.131),t,vol,.02 if k<89 else .24)
    def cym(t,vol,duration):
        u=span(duration)
        place(noise(u,3310,10320)*env(u,.007,.18*duration)*np.exp(-4.3*u/duration),t,vol,-.32)
    chords={'d':(38,53,57,62),'b':(34,53,58,62),'c':(36,52,55,60),'a':(33,52,57,61),'f':(41,53,57,60),'g':(31,50,55,58),'e':(40,52,55,58)}
    theme=[
        ('d',[(69,2),(65,1),(62,2),(64,1)]),('b',[(65,3),(69,2),(70,1)]),
        ('f',[(72,2),(69,1),(65,2),(67,1)]),('c',[(67,3),(64,2),(60,1)]),
        ('g',[(62,1),(67,1),(70,1),(74,2),(72,1)]),('b',[(70,2),(69,1),(65,2),(62,1)]),
        ('e',[(64,2),(67,1),(70,2),(67,1)]),('a',[(69,4),(67,1),(64,1)]),
        ('d',[(65,2),(69,1),(74,2),(76,1)]),('c',[(79,2),(76,1),(72,3)]),
        ('b',[(77,2),(74,1),(70,2),(69,1)]),('f',[(72,3),(69,2),(65,1)]),
        ('g',[(67,2),(70,1),(74,2),(77,1)]),('a',[(76,2),(73,1),(69,2),(67,1)]),
        ('d',[(65,1),(64,1),(62,1),(57,2),(60,1)]),('d',[(62,5),(0,1)])]
    bridge=[
        ('b',[(70,3),(77,2),(76,1)]),('c',[(76,2),(74,1),(72,2),(67,1)]),
        ('d',[(69,3),(65,2),(69,1)]),('d',[(74,3),(72,2),(69,1)]),
        ('b',[(70,2),(65,1),(62,3)]),('g',[(67,1),(69,1),(70,1),(74,2),(77,1)]),
        ('a',[(76,2),(74,1),(73,1),(69,1),(67,1)]),('a',[(69,5),(64,1)])]
    for bar in range(64):
        t=bar*BAR;section=bar//16
        (root_note,b,c,e),line=(lambda item:(chords[item[0]],item[1]))(bridge[bar%8] if section==2 else theme[bar%16])
        soft=section==2 and bar%16<8
        note(root_note,t,5.7,'cello',.26,.14)
        note(b,t,5.53,'viola',.122,.45)
        note(c,t+.026,5.54,'viola',.151,-.47)
        if section in [1,3]:
            note(e,t,5.67,'violin',.13,-.29)
            note(c-12,t,2.77,'horn',.27,.28)
            note(b-12,t+3*Q,2.84,'horn',.21,.11)
        if not soft:
            for j,k in enumerate([root_note,root_note+12,c-12,root_note+7,root_note+12,b]):
                note(k,t+j*Q,.87,'cello',.294 if j%3==0 else .18,.12)
            drum(t,62,.81)
            drum(t+3*Q,112,.54)
            if section in [1,3]:
                drum(t+2*Q,89,.27)
                drum(t+5*Q,85,.43)
                cym(t+3*Q,.118,.24)
                cym(t+Q,.046,.16)
            if bar%4==3:
                for j in range(3):drum(t+(4.5+j*.5)*Q,107+j*9,.28+j*.06)
            if bar%8==0:cym(t,.217,2.41)
        if section!=1:
            for j,k in enumerate([b,c,e,b,c,e]):
                note(k+(12 if j in [1,3] else 0),t+j*Q,1.43,'lute',.168 if j%3 else .214,.51)
        pos=t
        for k,n in line:
            if k:
                if section in [0,2]:
                    note(k,pos,n*.94,'flute',.28,-.09)
                    note(k-12,pos+.023,n*.92,'viola',.212,.14)
                else:
                    note(k,pos,n*.95,'violin',.46,-.19)
                    note(k-12,pos+.02,n*.89,'horn',.215,.13)
                    if section==3 and k<76:note(k+12,pos,n*.812,'flute',.11,.16)
            pos+=Q*n
    # Short cross-channel reflections and an open-air reverb tail.
    for dt,a in [(.029,.164),(.048,.159),(.061,.144),(.083,.138),(.115,.121),(.185,.147),(.264,.093),(.351,.074),(.531,.053)]:
        n=samples(dt)
        score[n:]+=score[:-n,::-1]*a
    extra=score[samples(D):]
    score[:len(extra)]+=extra
    write('tij',score[:samples(D)],.82,True)

if __name__=='__main__':
    if 'score' not in sys.argv:effects()
    if 'sfx' not in sys.argv:score()
