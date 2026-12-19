"""Four original seamless stage themes. Render with NumPy, SciPy and SoundFile.

All events use sixteenth-note positions. Drums, stereo pads, bass and two
lead voices are synthesized here. Each return (room, delay, filters and
sidechain) wraps by an exact bar count, including before the first downbeat.
"""
from functools import lru_cache
from pathlib import Path
import sys

import numpy as np
from scipy import signal
import soundfile as sf

OUT = Path(__file__).resolve().parents[1] / "game" / "audio"
SR = 44100
TAU = np.pi * 2
BARS = 32
# Bass pitch, inner voices and color tone. Inversions keep the highest
# voice close even across a leap in the bass.
CHANGES = (
    ((43,54,57,59,62), (45,52,55,59,61), (42,52,57,61,64), (35,50,54,57,61),
     (40,50,54,55,59), (45,52,55,59,62), (38,49,54,57,64), (42,52,56,58,61)),
    ((35,51,54,58,61), (37,49,53,56,63), (39,49,54,58,65), (42,49,53,58,61),
     (35,51,54,58,61), (37,49,53,56,63), (39,49,54,58,65), (34,50,53,56,61)),
    ((41,51,55,56,60), (34,50,53,56,60), (39,50,55,58,62), (44,51,55,58,60),
     (38,48,53,56,60), (43,50,53,56,59), (36,51,55,58,62), (36,50,52,55,58)),
    ((33,48,52,55,59), (41,48,52,55,57), (36,48,52,55,62), (43,50,55,59,64),
     (33,48,52,55,60), (41,48,52,57,60), (38,50,53,57,60), (40,50,52,56,59)),
)
# Eight bars of melody per theme. Values are onset, MIDI pitch, held duration.
HOOKS = (
    (
        ((0,74,2),(3,71,1.8),(6,69,3.7),(11,66,1.1),(13,69,1.4)),
        ((0,71,2.5),(4,73,2),(7,69,4.5),(14,64,1)),
        ((0,66,3),(5,69,2),(8,73,1.8),(11,76,2.2),(14,73,1.1)),
        ((1,74,4),(7,71,3.5),(13,69,2)),
        ((0,67,2.6),(4,66,1.8),(7,64,2.6),(11,71,2.1),(14,69,1)),
        ((0,67,2.8),(4,64,2.6),(9,69,4)),
        ((0,66,2),(3,69,2.5),(7,74,4),(13,76,2)),
        ((1,73,3.2),(6,70,2),(10,68,1.8),(13,66,2)),
    ),
    (
        ((0,78,4),(6,75,2),(9,73,1.7),(12,70,2.5)),
        ((0,68,3),(4,70,1.5),(6,73,4.6),(14,75,1.3)),
        ((0,77,2),(3,78,1.8),(6,82,5),(12,78,2)),
        ((0,77,5.5),(7,73,4),(14,70,1.2)),
        ((0,75,3),(5,73,1),(7,71,2),(11,70,1),(13,66,2)),
        ((0,68,3.4),(5,70,1.5),(7,73,3),(12,75,3)),
        ((0,70,4.5),(6,66,1.5),(9,70,1.5),(12,73,3)),
        ((1,74,4),(7,70,1.3),(10,68,2),(14,65,1.5)),
    ),
    (
        ((2,72,1.5),(5,75,1.2),(7,72,3),(12,68,1.6),(15,67,0.7)),
        ((2,65,2),(6,62,1.4),(9,60,1.5),(12,65,2.4)),
        ((0,67,1.2),(3,70,1.4),(6,74,1.8),(11,70,2),(14,67,1.2)),
        ((2,65,1),(4,67,2.2),(8,63,4)),
        ((2,65,1.3),(5,68,1.2),(7,72,2.3),(11,68,1.8),(14,65,1.3)),
        ((0,67,3),(5,71,1),(7,74,2),(10,75,1.4),(12,74,2.1)),
        ((2,70,2.3),(5,67,1.5),(8,63,1.4),(11,67,1),(13,72,1.9)),
        ((1,70,2.1),(5,67,1.3),(7,64,1.7),(11,62,2)),
    ),
    (
        ((0,76,2),(3,72,1.5),(6,76,3.2),(11,79,1.5),(14,76,1.4)),
        ((0,77,2),(3,76,1),(6,72,3),(10,69,3.7)),
        ((0,67,2.4),(4,72,1.8),(7,74,3.8),(13,76,1.3)),
        ((0,71,4),(6,67,2),(10,69,1.3),(13,71,1.9)),
        ((0,72,1.7),(3,71,1.3),(6,69,4),(12,76,2.3)),
        ((0,77,3),(4,76,1.5),(7,72,1.8),(10,69,3)),
        ((0,74,1.3),(3,72,1.4),(6,69,3),(11,65,1.6),(14,62,1.6)),
        ((0,64,3.6),(6,68,2),(9,71,2),(12,74,2)),
    ),
)
TRACKS = (("menu",112,.055), ("fight0",148,.025), ("fight1",118,.151), ("fight2",134,.04))


def pitch(note):
    return 440 * 2 ** ((note-69)/12)


def seconds(length):
    return np.arange(round(SR*length)) / SR


def shape(t, attack, hold, release):
    return (1-np.exp(-t/attack))*np.exp(-np.maximum(0,t-hold)/release) * np.clip((t[-1]-t)/.009,0,1)


def filt(samples, cutoff, kind="lowpass"):
    return signal.sosfilt(signal.butter(2,cutoff,kind,output="sos",fs=SR),samples,axis=0)


def circular_filter(x, cutoff, kind="lowpass"):
    lead = min(len(x),SR//2)
    return filt(np.concatenate([x[-lead:],x]),cutoff,kind)[lead:]


def level(x):
    return np.sqrt(np.mean(x*x)) + 1e-11


def balance(x, target):
    return x*(target/level(x))


def pan(mono, amount):
    angle = (amount+1)*np.pi/4
    return mono[:,None]*np.array([np.cos(angle),np.sin(angle)])


def noise(t, rng, low, high):
    return balance(filt(rng.standard_normal(len(t)),(low,high),"bandpass"),1.0)


def drumkit(seed):
    r = np.random.default_rng(seed)
    t=seconds(.49)
    # Short pitch sweep, soft sub tail, a felt click rather than a sample.
    kick=np.sin(TAU*((46+seed)*t+2.8*(1-np.exp(-t/.019))))*np.exp(-t*10.2)
    kick+=np.exp(-t/.003)*noise(t,r,700,6500)*.21
    kick=np.tanh(kick*1.9)*shape(t,.00029,.205,.041)
    t=seconds(.42)
    body=np.sin(TAU*(173*t+.71*(1-np.exp(-t/.015))))*np.exp(-t*29)
    snap=noise(t,r,700,12400)
    clap=np.zeros_like(t)
    for ms in [0, .007,.013,.022]:
        mask=np.maximum(0,t-ms)
        clap+=snap*(1-np.exp(-mask/.00048))*np.exp(-mask/(.056 if ms>.02 else .006))
    snare=(body*.8+clap*.34+noise(t,r,142,3350)*.24*np.exp(-t/.04))*shape(t,.0004,.18,.065)
    t=seconds(.33)
    hat=noise(t,r,7050,16000)+.34*noise(t,r,3800,7800)
    stick=np.sin(782*TAU*t+1.1*np.sin(1321*TAU*t))
    return {"kick":kick, "snare":snare, "clap":clap*.42*shape(t=seconds(.42),attack=.0002,hold=.19,release=.051),
            "hat":hat*shape(t,.00049,.001,.016), "open":hat*shape(t,.0007,.014,.067),
            "rim":(stick*.8+noise(t,r,2450,11000)*.32)*shape(t,.0008,.001,.013)}


@lru_cache(maxsize=320)
def tone(name, note, length):
    fundamental = pitch(note)
    t = seconds(length + (.26 if name=="sub" else .58))
    ph=TAU*fundamental*t
    if name=="sub":
        q=ph+1.15*(1-np.exp(-t/.011))
        x=np.sin(q)+.24*np.sin(2*q+.24)+.14*np.sin(3*q+2.4*np.exp(-t/.064))
        x=np.tanh(1.35*x)*shape(t,.0032,length*.87,.035)
    elif name=="bass":
        x=np.sin(ph+.56*np.sin(ph)+1.1*np.exp(-t/.04)*np.sin(2*ph))
        x+=.33*np.sin(2*ph)+.12*np.sin(3*ph)*np.exp(-t/.18)
        x=filt(x,1250)*shape(t,.0016,length*.81,.029)*(.38+np.exp(-t/.17))
    elif name=="keys":
        x=np.sin(ph+(.15+1.6*np.exp(-t/.095))*np.sin(ph*2.003))
        x+=.23*np.sin(ph*1.002)+.115*np.sin(ph*3.98)*np.exp(-t/.088)
        x*=shape(t,.004,length,.092)*np.exp(-t/.63)
    elif name=="glass":
        x=np.sin(ph+.54*np.sin(2.01*ph)*np.exp(-t/.069))
        x+=.33*np.sin(ph*2.007)*np.exp(-t/.21)+.086*np.sin(ph*4.71)*np.exp(-t/.071)
        x*=shape(t,.002,length,.105)*np.exp(-t/.38)
    elif name=="reed":
        # A breathy, sliding lead. Vowel-like partials fall away after the attack.
        q=ph+.12*np.sin(t*32)*np.minimum(1,t/.23)-TAU*fundamental*.0016*(1-np.exp(-t/.033))
        x=.68*np.sin(q)+.28*np.sin(2*q+.21)+.17*np.sin(3*q+.24)+.11*np.sin(4*q)*np.exp(-5*t)
        x+=.21*np.sin(q*1.005+.08)
        x*=shape(t,.012,length*.88,.074)*np.exp(-t*1.63)
    else:
        q=ph+.06*np.sin(29*t)+.44*(1-np.exp(-t/.012))
        x=np.sin(q+.53*np.sin(q*2)*np.exp(-t/.056))+.26*np.sin(2*q+.2)
        x+=.15*np.sin(3*q+.17)*np.exp(-t/.11)
        x*=shape(t,.0018,length*.92,.055)*np.exp(-t*4.3)
    return x.astype("float32")


@lru_cache(maxsize=128)
def cloud(note,length):
    # Phase-spread saw unison with a slow pitch scoop, stereo drift and a
    # two-band filter envelope. Keep the sub and the snare pocket clear.
    t=seconds(length+.40)
    f=pitch(note)
    layers=np.zeros((len(t),2))
    for n,cents in enumerate((-15, -6, 0, 7, 14)):
        offset=(note*.119+n*.774)%1
        phase=f*2**(cents/1200)*(t-.00053*(1-np.exp(-t/.024)))+offset+.033*np.sin(t*12+n)
        osc=2*(phase%1)-1
        osc=.75*osc+.25*np.sin(TAU*phase)
        layers+=pan(osc,(.74,-.48,0,.48,-.74)[n])
    layers=filt(layers,157,"highpass")
    bright=filt(layers,4700)
    warm=filt(layers,920)
    vowel=.18+.74*np.exp(-np.maximum(t-.053,0)/.16)
    env=shape(t,min(.043,length*.097),length*.84,.067)
    return ((warm+(bright-warm)*vowel[:,None])*env[:,None]).astype("float32")

class Theme:
    def __init__(self,index):
        self.i=index
        self.name, self.bpm, self.swing=TRACKS[index]
        self.grid=SR*15/self.bpm
        self.length=round(self.grid*16*BARS)
        self.random=np.random.default_rng(361433+index*57)
        self.kit=drumkit(index)
        self.bus={k:np.zeros((self.length,2),np.float32)
                  for k in ("drums","bass","pads","keys","lead","air")}
        self.pump=np.zeros(self.length,np.float32)

    def slot(self,step):
        return round(self.grid*(step+(self.swing if int(step)%2 else 0)))%self.length

    def put(self,key,step,clip,amp,space=None):
        j=self.slot(step)
        if space is not None:
            clip=pan(clip,space)
        else:
            clip=clip.copy()
        n=min(self.length-j,len(clip))
        out=self.bus[key]
        out[j:j+n]+=clip[:n]*amp
        if n<len(clip): out[:len(clip)-n]+=clip[n:]*amp

    def duck(self,step,depth):
        t=seconds(.43)
        control=np.exp(-np.maximum(t-.025,0)/.076)*(1-np.exp(-t/.003))
        j=self.slot(step)
        index=np.arange(len(t))+j
        index%=self.length
        self.pump[index]=np.maximum(self.pump[index],depth*control)

    def play(self,channel,inst,note,step,duration,gain,spread=0):
        clip=tone(inst,note,round(duration*self.grid/SR,4))
        self.put(channel,step,clip,gain,spread)

    def beat(self,bar,mode):
        base=bar*16
        accent=bar%8
        groove=self.i
        fill=accent==7
        sparse=mode==2
        kicks=((0,6,10.0,14),(0,6,11),(0,3,7,10),(0,4,8,12))[groove]
        if bar%2:
            kicks=((0,6,8,11),(0,3,7,12.0),(0,6,9,14),(0,4,8,12,15))[groove]
        snares=(8,) if groove==1 else (4,12)
        if sparse and accent<4:
            kicks=(0,10) if accent%2==0 else (0,)
            snares=(8,)
        for k in kicks:
            if fill and k>=10: continue
            self.put("drums",base+k,self.kit["kick"],.90 if k%4==0 else .73,0)
            self.duck(base+k,.89 if k%4==0 else .73)
        if groove==1:
            for step in (4,8,12): self.duck(base+step,.55 if mode!=2 else .23)
        for k in snares:
            if fill and k>8: continue
            self.put("drums",base+k,self.kit["snare"],1.07 if groove==1 else .92,0)
            self.put("air",base+k+.11,self.kit["clap"],.35,-.46)
            self.put("air",base+k+.19,self.kit["clap"],.25,.35)
        for k in range(0,16,1 if groove==2 and not sparse else 2):
            if fill and k>11 or (sparse and accent<4 and k%4==0): continue
            opened=k in ((6,14) if groove!=3 else (2,6,10,14)) and not sparse
            amp=.106 if k%4==2 else (.044 if k%2 else .064)
            self.put("drums",base+k+self.random.uniform(0,.029),self.kit["open" if opened else "hat"],
                     amp*self.random.uniform(.75,1.04),.38 if k%4 else -.44)
        for step in ((3,7,11,13) if groove==2 else (3,11)):
            if not sparse:
                self.put("drums",base+step,self.kit["rim"],.14 if groove==2 else .08,-.36)
        if fill or accent==3:
            for n,step in enumerate((10,12,13,14,14.5,15) if fill else (14,15)):
                sample=self.kit["snare"] if fill and step in (10,12,14) else self.kit["rim"]
                self.put("drums",base+step,sample,.23+n*.048,.34 if n%2 else -.33)
        if fill:
            t=seconds(self.grid*10/SR)
            sweep=noise(t,self.random,2750,11500)*(t/t[-1])**2*shape(t,.04,t[-1],.02)
            self.put("air",base+6,sweep,.16,-.36)
        if accent==0:
            t=seconds(.98)
            wash=noise(t,self.random,4200,12600)*shape(t,.004,.013,.19)
            self.put("air",base,wash,.127,.52)

    def harmony(self,bar,mode):
        base=bar*16
        groove=self.i
        root,*notes=CHANGES[groove][bar%8]
        chords=(
            ((0,5),(6,2.5),(10,4.9)),
            ((0,3),(3.5,2),(6,4.0),(11,1.6),(13,3.0)),
            ((0,2.3),(3,2.2),(7,1.9),(10,3.1),(15,1.0)),
            ((0,3.7),(6,2.5),(10,2.6),(13,2.3))
        )[groove]
        if bar%2 and groove==1: chords=((0,5.4),(6,2.9),(10,4.4))
        if mode==2: chords=((0,10),(12,2.9)) if bar%8<4 else ((0,6),(7,3.6),(12,4))
        if mode==0 and groove==0 and bar%2: chords=((0,4.2),(6,4.5),(12,3.4))
        for j,note in enumerate(notes):
            if mode==2 or groove==2:
                # A quieter eight-bar bridge between two drops.
                duration=14 if bar%8!=7 else 9
                self.put("pads",base,cloud(note,round(duration*self.grid/SR,3)),.163 if mode==2 else .119)
            for step,duration in chords:
                if bar%8==7 and step>=10: continue
                swell=1.14 if step==0 else .95
                length=duration*self.grid/SR
                if mode!=2 and groove!=2:
                    gain=(.38,.64,.26,.51)[groove]
                    self.put("pads",base+step,cloud(note,round(length,3)),gain*swell)
                self.play("keys","keys",note,base+step+.043*j,duration*.8,(.29 if mode!=2 else .49)*swell,(j-1.5)*.28)
        bass=(
            ((0,4,0),(6,1.4,12),(8,3.0,0),(11,1.3,7),(14,1.7,12)),
            ((0,5.7,0),(6,3.9,0),(11,1.8,12),(13,2.9,0)),
            ((0,2.3,0),(3,1.1,12),(6,1.1,0),(7,1,7),(9,2.5,12),(12,1.4,0),(14,1.1,7)),
            ((0,2,0),(2,2.3,0),(6,1.7,12),(8,3.1,0),(11,1.4,7),(14,2.0,12))
        )[groove]
        if groove==2 and bar%2: bass=((0,3,0),(4,1,7),(6,1.6,12),(9,1.1,7),(10,2.3,0),(13,2,12))
        if mode==2: bass=((0,5.9,0),(8,4.4,0),(14,1.6,7))
        for step,duration,interval in bass:
            if bar%8==7 and step>10: continue
            self.play("bass","bass" if groove==2 else "sub",root+interval,base+step,duration,.78 if interval==12 else 1)
        if groove==2 and not bar%8==7:
            upcoming=CHANGES[groove][(bar+1)%8][0]
            self.play("bass","bass",upcoming+1,base+15,.94,.68)
        # Call and response between a bright mallet and a rounded lead.
        line=HOOKS[groove][bar%8]
        for j,(step,note,length) in enumerate(line):
            if mode==2 and j%2: continue
            if mode==0 and bar in (3,7) and j>=2: continue
            if mode==3 and bar%8==7 and step>8: continue
            voice=("pluck","reed","keys","pluck")[groove]
            if mode==2 or (mode==0 and groove==1): voice="glass"
            if mode==3 and groove in (0,3): voice="reed"
            velocity=.75 if length>=2.4 else .62
            if mode==2: velocity*=.71
            self.play("lead",voice,note,base+step,length,velocity,.085*np.sin(j*3.9))
            if mode in (1,3) and length>2.1:
                self.play("lead","glass",note-12,base+step+.09,length*.81,.21,-.29)
        if mode in (1,3) or (mode==2 and bar%8>=4):
            for j in range(8):
                if bar%8==7 and j>=5 or (groove==2 and j%2==1): continue
                index=(0,2,3,1,0,1,3,2)[j]
                self.play("air","glass",notes[index]+12,base+j*2+.15,1.35,.132 if j%2 else .092,.67*(-1)**j)
        if bar%8 in (1,5) and mode!=2:
            self.put("air",base+12,self.kit["rim"],.17,-.66)

    def ambience(self, dry):
        send=circular_filter(dry,420,"highpass")
        wet=np.zeros_like(dry)
        for i in range(1,4):
            wet+=np.roll(send[:,::-1] if i%2 else send,round(self.grid*3*i),axis=0)*(.31**i)
        # Different stereo wall responses, convolved into a circular buffer.
        for i in range(2):
            t=seconds(1.09)
            impulse=filt(self.random.standard_normal(len(t)),6100)
            impulse*=np.exp(-t*5.32)*np.minimum(t/.08,1)*(t>.022)
            impulse*=.29/np.sqrt(np.sum(impulse**2))
            convolved=signal.oaconvolve(send[:,i],impulse)
            wet[:,i]+=convolved[:self.length]
            wet[:len(impulse)-1,i]+=convolved[self.length:]
        return wet

    def render(self):
        for bar in range(BARS):
            self.beat(bar,bar//8)
            self.harmony(bar,bar//8)
        depth=(.55,.88,.38,.78)[self.i]
        control=self.pump[:,None]
        drum=balance(self.bus["drums"],.091)
        bass=balance(self.bus["bass"],.098)*(1-.94*control)
        pads=balance(self.bus["pads"],(.068,.089,.042,.08)[self.i])
        keys=balance(self.bus["keys"],(.056,.031,.072,.042)[self.i])
        lead=balance(self.bus["lead"],(.051,.054,.056,.051)[self.i])
        air=balance(self.bus["air"],.022)
        layers=(keys+pads)*(1-depth*control)
        room=self.ambience(lead+keys*.32+pads*.24+air)
        mix=drum+bass+layers+(lead+room+air)*(1-.31*control)
        mix=circular_filter(mix,27,"highpass")
        mix=circular_filter(mix,15700)
        mix=.89*np.tanh(balance(mix,.159)/.89)
        dest=OUT/(self.name+".ogg")
        # Ogg granule position preserves the exact integer sample count.
        with sf.SoundFile(dest,"w",SR,2,format="OGG",subtype="VORBIS") as f:
            for start in range(0,len(mix),8192): f.write(mix[start:start+8192])
        decoded,rate=sf.read(dest,always_2d=True)
        assert rate==SR and len(decoded)==self.length and decoded.shape[1]==2
        peak=np.abs(decoded).max()
        jump=np.max(np.abs(decoded[-1]-decoded[0]))
        slopes=np.abs(np.diff(decoded,axis=0))
        percentile=100*np.mean(slopes<jump)
        print(f"{self.name} {self.bpm} bpm, {len(decoded)/rate:.2f}s, "
              f"peak {peak:.3f}, RMS {level(decoded):.3f}, "
              f"join {jump:.5f} ({percentile:.1f} percentile of slopes)",flush=True)
        assert peak<.999 and .12<level(decoded)<.195
        assert jump<max(.024,np.quantile(slopes,.997)), "check loop"
        cloud.cache_clear()
        tone.cache_clear()


if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    for num,(key,_,_) in enumerate(TRACKS):
        if len(sys.argv)==1 or key in sys.argv[1:]:
            Theme(num).render()
