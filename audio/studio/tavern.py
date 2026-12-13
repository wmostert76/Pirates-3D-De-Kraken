"""Original dances for De Kraken. Python 3 + NumPy, TiMidity++ with
FreePats (20060219), FFmpeg. Set FREEPATS to the directory containing
freepats.cfg. MIDI scores are kept here next to the generator for editing.
All time expressions in the scores are eighth notes, from the first downbeat.
"""
from pathlib import Path
import math, os, random, struct, subprocess, tempfile, wave
import numpy as np

HERE = Path(__file__).resolve().parent
AUDIO = HERE.parent
RATE = 44100
U = 240
# program, volume, pan, send
BAND = dict(box=(21,86,52,24), fiddle=(40,79,80,31), whistle=(74,70,69,34),
            squeezebox=(23,73,30,26), bass=(32,112,64,5), strings=(45,101,88,18),
            lute=(25,99,34,25), horn=(60,88,48,29), cello=(42,83,73,20),
            kit=(0,95,64,12), pluck=(15,75,92,16), choir=(53,66,65,41),
            drum=(47,104,61,24), tuba=(58,85,65,19), pipes=(71,81,51,29))
# First number is the low bass, next three a midrange chord.
CHORDS = {
    'd': (38,53,57,62), 'b': (34,53,58,62), 'f': (41,53,57,60),
    'c': (36,52,55,60), 'g': (31,50,55,58), 'a': (33,52,55,61),
    'G': (31,50,55,59), 'D': (38,54,57,62), 'e': (40,52,55,59),
    'A': (33,52,57,61), 'F': (30,52,57,62), 'B': (35,51,54,59),
    'E': (40,52,56,59), 'm': (33,52,57,60)
}

def vlq(ticks):
    data=[ticks&127]
    while ticks>127:
        ticks >>= 7
        data.insert(0,(ticks&127)|128)
    return bytes(data)

class Tune:
    def __init__(self,slug,bpm,beats):
        self.slug=slug
        self.rng=random.Random(2431)
        self.beats=beats
        self.tempo=round(60_000_000/bpm)
        self.events=[]
        self.push(0,bytes([255,81,3])+self.tempo.to_bytes(3,'big'))
        self.push(0,bytes([255,88,4,6 if beats==6 else 4,3 if beats==6 else 2,36 if beats==6 else 24,8]))
        for ch,(voice,(program,vol,pan,send)) in enumerate(BAND.items()):
            if voice!='kit':self.push(0,bytes((192+ch,program)))
            for key,v in ((7,vol),(10,pan),(91,send),(93,9)):
                self.push(0,bytes((176+ch,key,v)))

    def push(self,t,event):
        self.events.append((max(0,round(t*U)),event))

    def note(self,voice,t,key,duration,velocity):
        if not key:return
        ch=list(BAND).index(voice)
        t=max(0,t+self.rng.uniform(-.026,.03))
        vel=round(velocity+self.rng.uniform(-4,4))
        self.push(t,bytes((144+ch,key,min(124,max(4,vel)))))
        self.push(t+duration,bytes((128+ch,key,0)))

    def chord(self,voice,t,notes,span,vol):
        for j,key in enumerate(notes):
            self.note(voice,t+j*.038,key,span,vol-j*3)

    def kit(self,t,k,v):
        self.note('kit',t,k,.46,v)

    def melody(self,voice,t,line,vol,shift=0.,legato=.91):
        start=t
        for key,d in line:
            if key:
                a=1 if round((t-start)*4)%12==0 else .92
                self.note(voice,t,int(key+shift),legato*d,round(vol*a))
            t+=d
        assert t==start+self.beats,(line,t-start)

    def build(self,bars):
        limit=bars*self.beats
        data=bytearray()
        prev=0
        for when,event in sorted(self.events,key=lambda x:x[0]):
            data+=vlq(when-prev)+event
            prev=when
        data+=vlq(max(0,limit*U-prev))+b'\xff\x2f\x00'
        midi=b'MThd'+struct.pack('>IHHH',6,0,1,U*2)+b'MTrk'+struct.pack('>I',len(data))+data
        path=HERE/(self.slug+'.mid')
        path.write_bytes(midi)
        # Render dry enough to preserve transients. The lifted tail wraps to
        # the start, preserving strums and drum releases across the loop.
        with tempfile.TemporaryDirectory() as work:
            rendered=Path(work)/'band.wav'
            cfg=Path(work)/'score.cfg'
            pats=Path(os.environ['FREEPATS']).resolve()
            cfg.write_text(f'dir {pats}\nsource {pats}/freepats.cfg\n')
            subprocess.run(['timidity','-c',str(cfg),'-OwS','-s',str(RATE),
                            '-A','62,96','-EFreverb=f,29','-EFchorus=n,14',
                            '-o',str(rendered),str(path)],check=True)
            with wave.open(str(rendered),'rb') as f:
                assert f.getframerate()==RATE and f.getsampwidth()==2 and f.getnchannels()==2
                a=np.frombuffer(f.readframes(f.getnframes()),dtype='<i2').reshape((-1,2)).astype(float)/32768.
        length=round(self.tempo/2_000_000*limit*RATE)
        assert len(a)>=length
        tail=a[length:]
        mix=a[:length]
        mix[:len(tail)]+=tail
        # A few early reflections; slight interaural difference for the room.
        for delay,vol in ((.034,.112),(.061,.098),(.084,.072),(.167,.041)):
            mix+=np.roll(mix[:,::-1],round(delay*RATE),axis=0)*vol
        # Gentle analogue-style peak control, then a linked limiter to leave
        # room for the onscreen cues. No time-varying normalization of the loop.
        rms=float(np.std(mix))
        print(self.slug,len(a)/RATE,length/RATE,'peak',np.max(abs(a)),'rms',rms,flush=True)
        wave_out=np.tanh(.205*mix/rms)
        wave_out=wave_out*.878/np.max(abs(wave_out))
        encoded=(wave_out*32767).astype('<i2').tobytes()
        subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(RATE),'-ac','2','-i','-',
            '-map_metadata','-1','-c:a','libvorbis','-q:a','6',str(AUDIO/(self.slug+'.ogg'))],input=encoded,check=True)

# The Crooked Barrel. A lilting polka in G major, played first by a single
# accordion, then an answering fiddle, a penny whistle and a heel-stomping band.
PUB=[
 ('G',[(71,1),(69,1),(67,2),(62,1),(67,1),(71,1),(74,1)]),
 ('D',[(69,2),(69,1),(71,1),(69,1.5),(66,.5),(62,2)]),
 ('c',[(64,1),(67,1),(72,2),(76,1.5),(74,.5),(72,1),(69,1)]),
 ('G',[(71,3),(69,1),(67,2),(62,1),(64,1)]),
 ('e',[(67,1),(71,1),(76,2),(74,1),(71,1),(67,1),(64,1)]),
 ('m',[(69,2),(72,1),(71,1),(69,1),(64,1),(60,1),(64,1)]),
 ('D',[(66,1),(69,1),(74,2),(72,1),(69,1),(66,1),(69,1)]),
 ('G',[(67,2),(71,2),(67,2),(0,1),(74,1)]),
 ('c',[(76,2),(76,1),(74,1),(72,2),(67,1),(72,1)]),
 ('G',[(71,1.5),(69,.5),(67,1),(69,1),(71,1),(74,1),(79,2)]),
 ('D',[(78,1),(76,1),(74,1),(72,1),(69,2),(66,1),(69,1)]),
 ('e',[(71,2),(67,1),(71,1),(76,3),(74,1)]),
 ('c',[(72,2),(67,1),(64,1),(60,1),(64,1),(67,1),(72,1)]),
 ('G',[(71,1),(74,1),(79,2),(74,1.5),(71,.5),(67,2)]),
 ('D',[(69,1),(72,1),(74,1),(78,1),(76,1),(74,1),(72,1),(69,1)]),
 ('G',[(67,1),(71,1),(74,2),(67,3),(0,1)])]

def tavern():
    song=Tune('scheve_ton',148,8)
    for bar in range(48):
        part=bar//16
        t=bar*8
        chord,line=PUB[bar%16]
        root,a,b,c=CHORDS[chord]
        high=bar%16>=8
        soft=(part==1 and not high)
        lead='fiddle' if soft else 'box' if not high or part==2 else 'pipes'
        song.melody(lead,t,line,110 if lead=='fiddle' else 103,legato=.84)
        if part==2 or high:
            song.melody('whistle' if high else 'fiddle',t,line,72 if high else 80,legato=.79)
        for j in range(4):
            beat=t+2*j
            if j%2==0:
                note=root if j==0 else root+7
                song.note('bass',beat,note,1.62,119)
                if part==2:song.note('tuba',beat,note,1.18,68)
                song.kit(beat,36,95 if soft else 109)
            else:
                song.chord('squeezebox',beat+.012,[a,b,c],.89,80)
                song.kit(beat,39 if high or part==2 else 37,86)
                if part==2:song.kit(beat+.06,38,61)
            song.chord('lute',beat+.03,[a,b,c],.87,74 if j%2==0 else 96)
            if not soft:
                song.note('pluck',beat+1.1,[a,b,c,b][j]+12,.62,69)
                song.kit(beat+1.11,54,58+(j%2)*12)
        if bar%4==3:
            for j in range(3):song.kit(t+6.5+j*.5,47-j*2,56+15*j)
        if bar%8==0:song.kit(t,55,76)
    song.build(48)

# All Hands. A rolling jig with a minor-key verse and a broad answering chorus.
JIG=[
 ('d',[(62,1),(65,1),(69,1),(74,2),(69,1)]),
 ('d',[(77,1.5),(76,.5),(74,1),(69,2),(65,1)]),
 ('c',[(67,1),(69,1),(72,1),(76,2),(72,1)]),
 ('a',[(73,2),(69,1),(64,1),(67,1),(69,1)]),
 ('d',[(74,2),(77,1),(81,1),(77,1),(74,1)]),
 ('b',[(70,1),(74,1),(77,1),(74,2),(70,1)]),
 ('g',[(67,2),(70,1),(74,1),(70,1),(67,1)]),
 ('a',[(69,3),(0,1),(67,1),(64,1)]),
 ('d',[(62,1),(65,1),(69,1),(74,2),(76,1)]),
 ('f',[(77,2),(76,1),(72,2),(69,1)]),
 ('b',[(70,1),(72,1),(74,1),(77,2),(74,1)]),
 ('c',[(76,2),(72,1),(67,1),(69,1),(72,1)]),
 ('g',[(70,1),(74,1),(79,1),(82,2),(79,1)]),
 ('d',[(77,1),(76,1),(74,1),(69,2),(65,1)]),
 ('a',[(64,2),(69,1),(73,2),(76,1)]),
 ('d',[(74,1),(69,1),(65,1),(62,2),(0,1)])]
CHORUS=[
 ('f',[(72,3),(69,2),(72,1)]), ('c',[(76,2),(74,1),(72,1),(67,1),(64,1)]),
 ('d',[(65,2),(69,1),(74,2),(77,1)]), ('b',[(77,1),(74,1),(70,1),(65,3)]),
 ('f',[(69,1),(72,1),(77,1),(81,3)]), ('g',[(79,2),(77,1),(74,2),(70,1)]),
 ('c',[(72,1),(74,1),(76,1),(79,2),(76,1)]), ('a',[(76,2),(73,1),(69,2),(0,1)])]

def jig():
    song=Tune('alle_hens',168,6)
    for bar in range(80):
        part=bar//16
        t=bar*6
        chorus=part in (1,3)
        still=part==2 and bar%16<8
        chord,line=CHORUS[bar%8] if chorus else JIG[bar%16]
        root,a,b,c=CHORDS[chord]
        song.melody(['fiddle','box','whistle','pipes','fiddle'][part],t,line,108,legato=.94)
        if not still:
            song.melody(['box','fiddle','box','fiddle','whistle'][part],t,line,76 if part!=4 else 88,legato=.79)
            if part>=3:song.melody('cello',t,line,72,-12,.72)
        for j in (0,3):
            off=t+j
            bass=root if j==0 else root+7
            song.note('bass',off,bass,2.38,118)
            song.kit(off,36 if j==0 else 43,112)
            song.chord('lute',off,[a,b,c],1.28,89)
            song.chord('squeezebox',off+2,[a,b,c],.68,70)
            song.note('strings',off+1,b,.8,96)
            song.note('strings',off+2,c,.81,97)
            if not still:
                song.kit(off+2,54,75)
                song.kit(off+1,70,63)
                song.kit(off+2,45 if j==0 else 41,73)
                song.note('drum',off,root,1.4,79)
            if chorus or part==4:
                song.note('horn',off,a if j==0 else b,2.46,89)
                song.note('choir',off,c,2.6,72)
                song.kit(off+1.52,37,56)
        song.kit(t+3,39,88)
        if bar%4==3:
            for i,k in enumerate([38,48,47,45]):song.kit(t+4+i*.5,k,62+10*i)
        if bar%8==0:song.kit(t,49,82)
    song.build(80)

# A short descending dance for the Kraken. Emphatic rests, lurching bass,
# low brass, and an answering figure in the high strings.
def depths():
    song=Tune('acht_armen',154,6)
    for bar in range(24):
        t=bar*6
        root,a,b,c=CHORDS[['d','b','g','a','d','c','b','a'][bar%8]]
        song.chord('choir',t,[a,b,c],5.91,87)
        song.note('horn',t,root+12,2.6,114)
        song.note('horn',t+3,b,2.74,97)
        song.note('tuba',t,root,4.22,105)
        song.note('drum',t,root,2.89,116)
        tune=[c+12,b+12,a+12,b+12,c+12,b+12]
        if bar%2==1:tune.reverse()
        for j,key in enumerate(tune):
            v=104 if j%3==0 else 84
            song.note('cello',t+j,key-24,.72,v)
            song.note('fiddle',t+j,key,.81,v)
            if bar>=8:song.note('box',t+j,key-12,.68,73)
            if j%3==0:song.kit(t+j,36,122)
            if j in [2,3,5]:song.kit(t+j,41 if j==3 else 45,98)
        if bar%2==1:
            for j in range(5):song.kit(t+3.5+j*.5,38,48+12*j)
        if bar%4==0:song.kit(t,49,100)
    song.build(24)

if __name__=='__main__':
    tavern()
    jig()
    depths()
