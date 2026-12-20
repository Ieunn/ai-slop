"""Original UI and combat sound effects for 猛男寨 开打！
Run with Python 3.10+, numpy, scipy, soundfile (libsndfile with Vorbis).
All instruments and notes are synthesized locally. No soundfonts or sample packs.
"""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf

OUT = Path(__file__).resolve().parents[1] / "game" / "audio"
OUT.mkdir(exist_ok=True)
SR = 44100
TAU = np.pi * 2
RNG = np.random.default_rng(361433)

def time(length):
    return np.arange(round(SR * length)) / SR

def midi(n):
    return 440 * 2**((n - 69)/12)

def env(t, drop=0.1, onset=0.0008, fade=0.015):
    return np.minimum(t/onset, 1) * np.exp(-t/drop) * np.minimum((t[-1]-t)/fade, 1)

def wave(t, start, end=None, fall=0.03):
    if end is None:
        return np.sin(TAU*start*t)
    return np.sin(TAU*(end*t + (start-end)*fall*(1-np.exp(-t/fall))))

def hiss(t, low=60, high=10000):
    sos = signal.butter(3, [low, high], fs=SR, btype="bandpass", output="sos")
    noise = signal.sosfilt(sos, RNG.normal(size=len(t)))
    return noise/np.std(noise)

def drum(t, a=165,b=48,drop=.108):
    return (wave(t, a,b,.027) + .21*wave(t, 2*a,2*b,.02))*env(t,drop) + .15*hiss(t,3300,8200)*env(t,.005)

def snap(t):
    return (wave(t,340,169,.008)*env(t,.057)*.76 + hiss(t,450,6800)*env(t,.059)*.42 +
            .22*hiss(t,5500,10500)*env(t,.026) + hiss(t,1800,8900)*env(t,.004)*.26)

def lead(t, note, flavor):
    f = midi(note)
    phase = TAU*f*t
    if flavor == "bell":
        return (np.sin(phase + 2.0*np.exp(-24*t)*np.sin(phase*2.01))+.16*np.sin(phase*3.014))*env(t,.26,.001,.065)
    if flavor=="wood":
        return (np.sin(phase+1.1*np.sin(2*phase)*np.exp(-28*t))+.31*np.sin(phase*2)+.07*np.sin(4.1*phase))*env(t,.118,.002,.055)
    if flavor=="pluck":
        return (np.sin(phase)+.42*np.sin(phase*2)+.33*np.sin(phase*3)+.14*np.sin(phase*5))*env(t,.107,.0018,.034)
    if flavor=="key":
        return (.60*np.sin(phase)+.26*np.sin(phase*.997)+.42*np.sin(phase+1.65*np.sin(phase*2)*np.exp(-9*t)))*env(t,.42,.004,.053)
    if flavor=="reed":
        v = phase+.22*np.sin(34*t)*np.minimum(t/.16,1.0)
        return (np.sin(v)+.28*np.sin(v*2.001)+.31*np.sin(3*v)+.16*np.sin(4.003*v)+.09*np.sin(v*5))*env(t,.52,.015,.035)
    if flavor=="lead":
        v = phase+.18*np.sin(36*t)*np.minimum(t/.16,1.0)-TAU*f*.0015*(1-np.exp(-t/.008))
        return (.78*np.sin(v)+.35*np.sin(v*1.005)+.34*np.sin(3*v)+.15*np.sin(5*v)+.06*np.sin(7*v))*env(t,.53,.004,.03)
    if flavor=="brass":
        v = phase-.49*(1-np.exp(-t/.01))
        return (.78*np.sin(v)+.29*np.sin(v*.995)+.52*np.sin(2*v)+.22*np.sin(3.01*v)+.21*np.sin(v*4)+.18*np.sin(v*5))*env(t,.21,.013,.041)
    if flavor=="bass":
        pop = np.exp(-14*t)
        return np.tanh(.95*np.sin(phase)+(.43+.31*pop)*np.sin(2*phase)+(.20+.28*pop)*np.sin(3*phase)+.23*pop*np.sin(phase*5))*env(t,.50,.002,.034)
    if flavor=="pad":
        return (np.sin(phase)+.37*np.sin(phase*1.006)+.24*np.sin(phase*1.99))*env(t,2,.08,.18)
    raise ValueError(flavor)

def add(target, start, tone, gain=1):
    start = round(SR*start)
    n = min(len(tone),len(target)-start)
    if n>0:
        target[start:start+n] += gain*tone[:n]

def melody(t, notes, typ="bell",step=.064,nlen=.38):
    x = t*0
    for i,n in enumerate(notes):
        if n: add(x,i*step,lead(time(nlen),n,typ))
    return x

def save(name, signal_in, target=.19):
    x=np.asarray(signal_in)
    x=signal.sosfilt(signal.butter(2,32,"highpass",fs=SR,output="sos"),x,axis=0)
    gain=target/np.sqrt(np.mean(x*x))
    x=.94*np.tanh(x*gain/.86)
    k=min(384,len(x)//8)
    ramp=np.linspace(1,0,k)
    x[-k:]*=ramp
    sf.write(OUT/(name+".wav"),x,SR,subtype="PCM_16")
    print("%-9s %6.2fs   rms %.3f   peak %.3f"%(name,len(x)/SR,np.mean(x*x)**.5,np.max(abs(x))),flush=True)

def fx():
    for name,notes,speed,typ,amp in [
        ("tick",[79,86],.025,"wood",.096),("ok",[67,74,79],.045,"pluck",.13),
        ("back",[74,69],.055,"wood",.114),("lock",[62,74,81,86],.041,"brass",.145),
        ("round",[50,62,69],.076,"brass",.145),("ready",[69,76,81,88],.048,"bell",.107),
        ("go",[62,66,69,74,81],.035,"brass",.18),
        ("win",[62,69,74,76,78,0,76,78,81,83,81,86],.098,"brass",.15)]:
        end=.12 if name=="tick" else .25 if name in ("ok","back") else .66
        t=time(end+speed*len(notes))
        x=melody(t,notes,typ,speed,end)
        if name in ("lock","go","win","round"):
            x+=1.27*drum(t)+.42*snap(t)
            if name in ("go","win"): x+=.22*hiss(t,2900,15000)*env(t,.21)
        if name=="win":
            for j,ch in enumerate([[50,57,62,66],[55,62,67,71],[50,57,66,69]]):
                for n in ch:
                    add(x,j*.392,lead(time(.72),n,"key"),.39)
            add(x,1.06,drum(time(.5)),1.27)
        save(name,x,amp)
    for name,mul,tail in [("hit",1,.40),("punch",1.45,.225),("slam",.77,.50),("land",1.6,.18)]:
        t=time(tail)
        body = wave(t,218*mul,47*mul,.037)*env(t,.10/mul)
        wood = hiss(t,140*mul,610*mul)*env(t,.055/mul)
        clap = hiss(t,1100,8830)*env(t,.026/mul)
        x=1.34*body+.83*wood+.45*clap
        if name in ("hit","punch"):
            x+=wave(t,1550*mul,77,.007)*env(t,.031)+.57*hiss(t,2500,14900)*env(t,.007)
            add(x,.016,drum(t,178,69,.089),.78)
            add(x,.035,hiss(t,360,3400)*env(t,.038),.26)
        else: x+=hiss(t,100,1400)*env(t,.091/mul)*.42
        save(name,x,.242 if name=="hit" else .205)
    t=time(.23)
    save("guard",.84*snap(t)+.41*hiss(t,280,1200)*env(t,.06)+.74*wave(t,558,309,.014)*env(t,.041)+.29*wave(t,1126,710,.004)*env(t,.072),.177)
    t=time(.67)
    x=hiss(t,1700,10050)*env(t,.031)*.52 + .4*snap(t)
    for fr in [696,1046,1395,2093,3083,4571]:
        x+=.29*wave(t,fr*1.035,fr,.012)*env(t,.163)
    x+=.37*melody(t,[79,86,91],"bell",.023)
    save("parry",x,.142)
    for name,tail,fr,end in [("dash",.248,162,69),("jump",.253,126,467),("swing",.19,397,86),("shot",.31,963,163)]:
        t=time(tail)
        x=1.14*hiss(t,280,1700)*env(t,tail*.23,tail*.21)+.37*hiss(t,2100,8900)*env(t,tail*.20,tail*.245)
        x+=wave(t,fr,end,tail/4)*env(t,tail*.32,.019)*(.52 if name in ("jump","shot") else .24)
        if name=="shot": x+=.39*wave(t,1420,160,.053)*env(t,.052)
        save(name,x,.14)
    t=time(.93)
    x=hiss(t,350,3200)*env(t,.157)*.56+drum(t,320,57,.197)
    for f in (110,220,329,440):
        x+=.27*wave(t,f,f*4,.195)*env(t,.21,.075)
    add(x,.30,hiss(t,3300,11500)*env(t,.174),.21)
    add(x,.29,melody(t,[74,78,81,86],"bell",.013,.63),.4)
    save("super",x,.176)
    t=time(1.27)
    x=1.26*drum(t,184,44,.32)+hiss(t,115,1760)*env(t,.22)*.72+.41*snap(t)
    for f in [62,93,124,147,186]:
        x+=.38*wave(t,f*2,f,.052)*env(t,.37,.016)
    add(x,.119,hiss(t,3300,15100)*env(t,.33),.25)
    add(x,.124,drum(t,197,49,.25),.69)
    save("ko",x,.177)
    t=time(.70)
    x=hiss(t,430,4000)*env(t,.09,.032)*.42
    for j,n in enumerate([81,81,88]):
        add(x,.12+j*.088,lead(time(.091),n,"wood"),.67)
    add(x,.39,hiss(t,430,4000)*env(t,.079),.26)
    save("radio",x,.114)


def combat_fx():
    # Attacks have a different spectral shape from guarding and armour.
    # Short bright cues precede the actual strike, leaving the bass for contact.
    global RNG
    RNG = np.random.default_rng(361434)
    t=time(.316)
    x=hiss(t,800,10300)*env(t,.037)*.34+wave(t,940,125,.011)*env(t,.061)*.85
    add(x,.012,drum(t,221,80,.09),.94)
    add(x,.029,hiss(t,290,1700)*env(t,.041),.33)
    save("kick",x,.207)
    t=time(.47)
    x=snap(t)*.79+hiss(t,840,11800)*env(t,.015)*.58+drum(t,248,51,.133)
    add(x,.027,drum(t,153,48,.17),.85)
    for j,f in enumerate([1344,1770,2666,3310]):
        add(x,.013+.006*j,wave(t,f,f*.7,.057)*env(t,.063),.12)
    save("counter",x,.186)
    t=time(.66)
    x=wave(t,885,83,.007)*env(t,.062)+1.26*drum(t,209,49,.144)
    add(x,.025,hiss(t,240,2470)*env(t,.117),.54)
    add(x,.042,drum(t,150,52,.135),.82)
    for i in range(10):
        j=RNG.uniform(.004,.189)
        add(x,j,hiss(t,3100,12900)*env(t,.009),.31*(.25-j)/.25)
    add(x,.091,melody(t,[69,74,81],"wood",.016,.29),.19)
    save("punish",x,.203)
    t=time(.545)
    x=wave(t,114,570,.106)*env(t,.128,.011)+hiss(t,1200,6900)*env(t,.157,.133)*.34
    x+=.43*wave(t,227,855,.133)*env(t,.138,.015)
    x+=.32*melody(t,[54,61,66,73],"brass",.057,.288)
    x+=snap(t)*.41
    save("impact",x,.143)
    t=time(.687)
    x=drum(t,533,100,.089)*.8+wave(t,386,1174,.049)*env(t,.057)+hiss(t,1400,8600)*env(t,.097,.082)*.46
    x+=.31*melody(t,[62,74,81,86],"bell",.025,.5)
    save("return",x,.129)
    t=time(.256)
    x=wave(t,261,172,.018)*env(t,.058)+.53*hiss(t,460,6200)*env(t,.044)
    for f in [331, 673, 880, 1224]:
        x+=.23*wave(t,f*1.03,f,.011)*env(t,.082)
    save("armor",x,.153)
    t=time(.426)
    x=hiss(t,480,5800)*env(t,.104,.04)*.74+wave(t,71,540,.034)*env(t,.093)*.53
    x+=.52*wave(t,720,156,.072)*env(t,.12,.035)
    add(x,.087,hiss(t,1700,10800)*env(t,.108),.26)
    save("rush",x,.172)
    t=time(.317)
    x=melody(t,[71,76,83],"bell",.019,.254)
    x+=.46*wave(t,1760,220,.029)*env(t,.033)+.2*hiss(t,7100,12300)*env(t,.066)
    save("boost",x,.122)
    t=time(.736)
    x=drum(t,165,52,.106)*.62+melody(t,[57,54,47,42],"brass",.064,.352)*.51
    x+=.57*wave(t,363,45,.132)*env(t,.221)+.26*hiss(t,210,903)*env(t,.139)
    save("burn",x,.135)
    t=time(.717)
    x=drum(t,151,42,.153)+hiss(t,260,1370)*env(t,.128)*.46
    for i in range(14):
        at=RNG.uniform(.028,.354)
        f=RNG.uniform(430,1920)
        add(x,at,(wave(t,f,f/2,.015)+.33*hiss(t,1500,8900))*env(t,.022),.31*(.41-at)/.41)
    save("wall",x,.18)
    t=time(.525)
    x=hiss(t,128,3000)*env(t,.098,.027)*.51
    for f in [890,1165,1780,3492]:
        x+=.31*wave(t,f*.82,f,.048)*env(t,.129)
    x+=.57*drum(t,408,96,.075)
    save("tech",x,.136)
    t=time(.197)
    save("grab",.33*hiss(t,370,6100)*env(t,.052)+wave(t,509,109,.029)*env(t,.083),.137)
    t=time(.372)
    x=hiss(t,146,996)*env(t,.092,.084)+.39*hiss(t,1300,7100)*env(t,.085,.052)
    x+=wave(t,221,63,.046)*env(t,.138,.072)*.54
    save("swipe",x,.132)
    # The cast signatures are props, never speech samples or imitated voices.
    for i in range(8):
        t=time(.497)
        x=0*t
        if i==0:
            x=drum(t,345,98,.108)+.64*wave(t,282,71,.036)*env(t,.097)+.45*hiss(t,540,3800)*env(t,.064)
        elif i==1:
            x=.64*drum(t,291,106,.052)+hiss(t,860,4200)*env(t,.063,.011)*.36
            add(x,.078,snap(t),.83)
        elif i==2:
            x=melody(t,[78,81,88,93],"bell",.029,.35)+.21*hiss(t,7800,12300)*env(t,.084,.07)
        elif i==3:
            x=drum(t,310,44,.132)+hiss(t,131,848)*env(t,.096)*.35
            add(x,.083,drum(t,189,65,.1),.65)
        elif i==4:
            for j in range(3):
                add(x,j*.068,lead(time(.129),84-j*4,"wood")+.43*snap(time(.129)))
        elif i==5:
            for j in range(6):
                add(x,j*.031,wave(t,888+(j%2)*265,164,.009)*env(t,.021)+.22*hiss(t,930,4330)*env(t,.044))
        elif i==6:
            for f in (981,1480,2130,3170):
                x+=wave(t,f*.62,f,.028)*env(t,.143)*.38
            x+=.5*hiss(t,4000,9900)*env(t,.046)
        else:
            x=wave(t,680,149,.044)*env(t,.158)*(.5+.2*np.sin(59*t))+.19*hiss(t,1580,3900)*env(t,.054,.011)
        save("cast"+str(i),x,.109)


def props():
    t=time(.47)
    x=drum(t,396,122,.048)*.7+wave(t,245,154,.007)*env(t,.041)
    add(x,.154,drum(t,333,128,.032),.77)
    add(x,.271,drum(t,324,133,.026),.44)
    save("bounce",x,.121)

    # One paired beat. Re-trigger on the third and fifth hit, not on every frame.
    x=drum(t,171,57,.068)*.83
    add(x,.122,drum(t,152,71,.049),.68)
    x+=wave(t,679,883,.008)*env(t,.043)*.15
    save("pulse",x,.122)

    for high,name in ((False,"diesel"),(True,"shift")):
        t=time(.59)
        pitch=np.interp(t,[0,.017,.185,.249,.40,.59],
                        [144,180,475,323,540,273] if high else [53,71,104,76,113,64])
        ph=TAU*np.cumsum(pitch)/SR
        x=sum(np.sin(k*ph+.04*np.sin(t*150)*(k+2))/(k**.82) for k in range(1,9))
        x=np.tanh(x*1.33)*(.59+.22*np.cos(ph/3))
        x+=.14*hiss(t,260,3300)
        x*=env(t,.34,.041,.093)
        save(name,x,.099)

    t=time(.55)
    # Comical upward brass slide from pure oscillators.
    phase=TAU*(434*t-6*(1-np.exp(-t/.027)))+.15*np.sin(t*46)
    x=(np.sin(phase)+.64*np.sin(phase*2)+.21*np.sin(phase*3))*env(t,.189,.052)
    save("tenor",x,.109)

    t=time(.351)
    x=hiss(t,1800,9600)*env(t,.052)*.24
    for n in range(3):
        add(x,n*.062,lead(time(.118),78+5*n,"wood")*.64+hiss(time(.118),2600,7900)*env(time(.118),.026)*.32)
    save("cards",x,.095)

    t=time(.37)
    x=melody(t,[67,74,83],"bell",.051,.23)*.83
    x+=wave(t,730,185,.029)*env(t,.047)*.53
    save("link",x,.092)

    t=time(.54)
    x=hiss(t,1600,8800)*env(t,.17,.029)*.21
    for i in range(13):
        add(x,RNG.uniform(.022,.28),hiss(t,520,6000)*env(t,.006),.68)
    for f in (840,1465,2301):
        add(x,.067,wave(t,f)*env(t,.084),.24)
    save("grill",x,.084)


def reactions():
    # Impacts are timed to the first audio block of the simulation event.
    # A low transient followed by sparse, inharmonic tails leaves the next
    # jab audible. The RNG is separate to preserve older FX renders.
    global RNG
    RNG = np.random.default_rng(361434)
    def room(x, delay=.057, wet=.21):
        y = x.copy()
        for pos, level in [(1.0,1), (1.72,-.66), (2.35,.4), (3.5,-.28)]:
            add(y,delay*pos,x,level*wet)
        return y

    def metal(t, freq, decay, ratio=1.0):
        s = sum(wave(t, freq*r*ratio)*env(t, decay/r**.56,.0006)/r**.87
                for r in (1,1.508,2.61,3.02,4.21,5.73))
        return s

    t=time(.87)
    x=.5*drum(t,390,89,.073)+.47*snap(t)
    x+=.58*wave(t,2421,1331,.019)*env(t,.064)
    for f,at in [(1241,0),(1865,.019),(2483,.041),(932,.05)]:
        add(x,at,metal(t,f,.28),.27)
    x+=.14*hiss(t,2800,11100)*env(t,.26,.029)
    save("perfect",room(x,.069),.153)

    t=time(.38)
    x=wave(t,330,72,.017)*env(t,.1)+.38*snap(t)
    for pos,f in [(0,1046),(.036,1894),(.091,626)]:
        add(x,pos,metal(t,f,.065),.47)
    x+=hiss(t,1200,4300)*env(t,.071,.018)*.37
    save("snapout",room(x),.156)

    t=time(.71)
    x=1.39*drum(t,251,45,.16)+.81*snap(t)
    x+=.58*hiss(t,120,496)*env(t,.15)+.29*hiss(t,3200,9300)*env(t,.076)
    for n in range(19):
        at=.038+RNG.uniform(0,.287)**1.23
        add(x,at,metal(t,RNG.uniform(524,2260),RNG.uniform(.017,.19)),.13)
    save("shatter",room(x,.061),.176)

    t=time(.82)
    x=.72*drum(t,317,41,.19)+.66*snap(t)
    x+=.44*wave(t,259,44,.055)*env(t,.134)
    x+=.4*hiss(t,84,610)*env(t,.184)
    x+=.16*hiss(t,1210,7200)*env(t,.16)
    add(x,.084,drum(t,190,51,.24),1.08)
    add(x,.102,metal(t,339,.16),.22)
    save("crusher",room(x,.073,.33),.222)

    t=time(.52)
    x=.96*drum(t,145,52,.142)+.42*hiss(t,90,540)*env(t,.17)
    x+=.29*hiss(t,1100,7620)*env(t,.046)
    for at,gain in [(.031,.79),(.065,.39),(.197,.29)]:
        add(x,at,snap(t),gain)
    save("mat",room(x,.046),.21)

    t=time(.32)
    x=wave(t,510,92,.055)*env(t,.13,.041)+.41*hiss(t,360,5400)*env(t,.094,.026)
    add(x,.054,metal(t,495,.07),.36)
    save("turn",x,.127)

    t=time(.39)
    x=.79*wave(t,1795,96,.006)*env(t,.048)+.57*drum(t,383,67,.063)
    x+=.87*hiss(t,424,4368)*env(t,.024)
    x+=.29*hiss(t,3250,8300)*env(t,.054)
    for at in (.046,.081):
        add(x,at,metal(t,1137,.044),.24)
    save("burst",room(x,.040),.149)

    t=time(.35)
    x=sum(hiss(t,1841,7844)*env(t,.036,.012)*.4 for _ in range(3))
    x+=.26*wave(t,360,580,.055)*env(t,.11)
    add(x,.084,snap(t),.31)
    save("page",room(x),.107)

    t=time(.61)
    x=.6*drum(t,319,110,.071)
    x+=.23*hiss(t,1210,7310)*env(t,.14,.042)
    x+=.38*wave(t,220,831,.071)*env(t,.16,.048)
    add(x,.045,metal(t,809,.134),.39)
    add(x,.091,metal(t,1654,.14),.32)
    save("od",room(x),.128)

    for j, name in enumerate(("one","two","critical","finish")):
        t=time([.43,.64,.97,.76][j])
        x=.27*hiss(t,320,1900)*env(t,.13,.037)
        x+=.12*hiss(t,3100,11000)*env(t,.21,.014)
        x+=.36*wave(t,44,411+j*150,.082)*env(t,.14,.068)
        for at, f in enumerate(([812,1220],[420,630,837],[260,390,520,657,784],[288,216,144])[j]):
            add(x,at*(.035+j*.011),metal(t,f,.082+j*.031),.21)
        add(x,0.0,drum(t,186+j*32,55-j*6,.141),.88)
        add(x,.101+j*.06,snap(t),.55)
        if j>=2:
            add(x,.193,drum(t,245,43,.27),1.4)
            add(x,.183,hiss(t,384,6210)*env(t,.112),.42)
        save(name,room(x,.061,.23),.16 if j<2 else .181)


def signatures():
    # One-shot accents for the blade edge, cannon nib, water and paper.
    # Keep the bass clear for the independent, hit-confirmed transient.
    global RNG
    RNG = np.random.default_rng(1122033)
    t = time(.39)
    x = .42*hiss(t, 880, 7100)*env(t, .039, .018)
    for freq, gain in [(831, .43), (1547, .28), (2573, .21), (4252, .10), (5614, .04)]:
        x += gain*wave(t, freq*1.27, freq, .009)*env(t, .108, .002)
    x += .35*hiss(t, 200, 1040)*env(t, .051, .006)
    save("steel", x, .113)

    t = time(.55)
    spray = (.54*hiss(t, 184, 1304) + .18*hiss(t, 2390, 8700))*env(t, .174, .034, .077)
    spray += .54*drum(t, 190, 71, .065)
    for at in (.029, .062, .106, .173, .232, .318):
        f = RNG.uniform(280, 680)
        add(spray, at, wave(t, f, f*1.81, .037)*env(t, .026, .006), .24)
    save("jet", spray, .132)

    t = time(.37)
    x = .93*drum(t, 318, 74, .084) + .45*snap(t)
    x += .18*hiss(t, 280, 1607)*env(t, .15, .041)
    add(x, .038, wave(t, 920, 352, .051)*env(t, .084), .39)
    add(x, .057, lead(t, 91, "bell"), .14)
    save("inkpop", x, .146)

    t = time(.29)
    x = .46*hiss(t, 822, 4802)*env(t, .014)
    x += .62*wave(t, 594, 227, .021)*env(t, .031)
    add(x, .025, lead(t, 85, "bell"), .23)
    save("switch", x, .095)

    t = time(.35)
    x = t*0
    for i in range(4):
        freq = 810+444*i
        paper = hiss(t, freq, 7390)*env(t, .032, .015)
        add(x, .027*i, paper, .37-.059*i)
    add(x, .111, wave(t, 386, 151, .04)*env(t, .063), .29)
    save("unfold", x, .094)

    t = time(.41)
    x = melody(t, [85, 81, 78, 73], "wood", .065, .18)
    x += .38*wave(t, 830, 195, .159)*env(t, .126, .015)
    save("tumble", x, .079)


if __name__=="__main__":
    fx()
    combat_fx()
    props()
    reactions()
    signatures()
