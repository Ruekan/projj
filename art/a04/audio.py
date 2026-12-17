"""Original procedural LOWBORN score and sound cues. Requires numpy, scipy and libsndfile."""
import os, ctypes as ct, json
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt, chirp

ROOT=Path(__file__).resolve().parents[2]
RATE=24000
OUT=ROOT/'lowborn/audio'
TEMP=ROOT/'local-backup/a04'
TAU=np.pi*2

class Info(ct.Structure):
    _fields_=[('frames',ct.c_int64)]+[(s,ct.c_int) for s in ('rate','channels','format','sections','seekable')]


def encode(dest,samples):
    path=os.getenv('SNDFILE_DLL') or TEMP/'vorbis/_soundfile_data/libsndfile_x64.dll'
    lib=ct.CDLL(str(path))
    lib.sf_wchar_open.restype=ct.c_void_p
    lib.sf_writef_float.restype=ct.c_int64
    lib.sf_readf_float.restype=ct.c_int64
    sample=np.ascontiguousarray(samples,dtype=np.float32)
    info=Info(0,RATE,1,0x200060,0,0)
    handle=ct.c_void_p(lib.sf_wchar_open(str(dest),0x20,ct.byref(info)))
    if not handle:raise RuntimeError('Ogg encoder')
    try:
        count=lib.sf_writef_float(handle,ct.c_void_p(sample.ctypes.data),ct.c_int64(len(sample)))
        if count!=len(sample):raise ValueError(dest)
    finally:
        lib.sf_close(handle)
    info=Info()
    handle=ct.c_void_p(lib.sf_wchar_open(str(dest),0x10,ct.byref(info)))
    if not handle:raise RuntimeError('Vorbis decoder')
    try:
        decoded=np.zeros_like(sample)
        n=lib.sf_readf_float(handle,ct.c_void_p(decoded.ctypes.data),ct.c_int64(len(sample)))
        if info.channels!=1 or info.rate!=RATE or n!=len(sample) or not np.isfinite(decoded).all():raise ValueError(dest)
        peak=np.abs(decoded).max()
        if not (0.04<peak<.99 and np.std(decoded)>.002):raise ValueError((dest,peak))
        print(dest.name,round(n/RATE,2),round(peak,3),round(float(np.std(decoded)),4))
    finally:
        lib.sf_close(handle)


def cue(i):
    rng=np.random.default_rng(7633+i)
    seconds=[24,12,12,12,12,12,12,1.9,6,.47,.47,.52,1.3,.57,1.15,1.45,5,5,.9,1.2,.53,.2,.65,.52,1.2,.74,.98,3.8,4,2.2][i-1]
    audio=np.zeros(round(RATE*seconds))
    def add(at,D,a,signal):
        start=int(at*RATE)
        j=audio[start:start+round(D*RATE)]
        t=np.arange(len(j))/RATE
        if not len(j):return
        j+=a*signal(t)*np.minimum(1,t*500)*np.clip((len(t)/RATE-t)*45,0,1)
    def note(at,f,D,a=.3,style='plucked'):
        parts={'plucked':[(1,1),(2,.4),(3,.22),(4,.13),(5,.04)],
            'bell':[(1,1),(2.01,.57),(2.74,.38),(4.13,.18),(5.43,.14)],
            'pipe':[(1,.8),(2,.17),(3,.12)],
            'wood':[(1,1),(1.54,.56),(2.8,.22),(3.75,.3)]}[style]
        def wave(t):
            vib=.035*np.sin(TAU*5*t) if style=='pipe' else 0
            attack=np.minimum(t*20,1) if style=='pipe' else 1
            env=attack*np.exp(-t*(1 if style=='pipe' else 5)/D)
            return env*sum(w*np.sin(TAU*mult*f*t+vib)*np.exp(-.32*(mult-1)*t/D) for mult,w in parts if f*mult<10000)
        add(at,D,a,wave)
    def pitch(at,key,D=.9,a=.23,style='plucked'):
        note(at,440*2**((key-69)/12),D,a,style)
    def noise(at,D,lo,hi,a=.2,decay=6,rate=0):
        filt=butter(2,[lo,hi],btype='bandpass',output='sos',fs=RATE)
        def band(t):
            s=sosfilt(filt,rng.normal(size=len(t)))
            return s/(np.std(s)+1e-8)*np.exp(-decay*t/D)*(.74+.26*np.sin(TAU*rate*t))
        add(at,D,a,band)
    def glide(at,D,f,g,a=.18):
        add(at,D,a,lambda t:chirp(t,f,D,g)*np.sin(np.pi*t/D)**2)
    def clack(at,f,a=.35):
        note(at,f,.24,a,'wood')
        noise(at,.12,650,5100,.23*a)
    def strike(at,f=760):
        clack(at,160)
        note(at,f,1.3,.22,'bell')
        note(at,f*1.013,.48,.11,'bell')
    def wind():
        noise(0,seconds,90,430,.049,0,.24)
        noise(0,seconds,400,1100,.014,0,.37)
    def birds(at):
        for j in range(3):
            f=rng.uniform(1800,2300)
            glide(at+j*.22,.16,f,f+820,.085)
            glide(at+j*.22+.09,.07,f+810,f+230,.067)
    if i==1:
        # D dorian, eight bars at 80 bpm.
        for bar,(root,third,melody) in enumerate([
            (50,53,[69,72,74,76]),(48,52,[79,76,74,72]),(43,47,[71,74,69,67]),(50,53,[65,64,62,69]),
            (53,57,[72,76,77,81]),(48,52,[79,76,72,74]),(43,47,[71,74,76,67]),(50,53,[69,65,64,62])]):
            start=bar*3
            pitch(start,root-12,2.7,.32)
            for k,offset in enumerate([root,root+7,third+12,root+7,root+12,third+12,root+7,root+12]):
                pitch(start+k*.375,offset,1.15,.18)
            for k,key in enumerate(melody):
                pitch(start+k*.75,key,.69,.14,'pipe')
                pitch(start+k*.75,key-12,1,.11)
    elif i in (2,3,4,7,8,9):
        wind()
        if i in (2,4,8):
            for at in ([0,1] if i==8 else [.43,3.7,6.45,10]):birds(at)
        if i==2:
            note(1,438,3,.12,'bell')
            for j in range(8):clack(4+j*.48,110+j%2*35,.12)
        if i==3:
            for k in range(15):
                for j in range(3):glide(.77*k+.09*j,.063,3150,3680,.035)
            for t in (3,3.5,8):glide(t,.42,630,395,.08)
        if i==4:noise(0,12,1250,5200,.023,0,.32)
        if i==7:
            for k in range(90):glide(rng.uniform(0,11.8),.18,rng.uniform(150,310),rng.uniform(120,390),.047)
            for t in [1,1.2,5,7,7.23,9]:clack(t,330,.18)
            for t in (3,8.5):note(t,1170,.5,.13,'bell')
    elif i==5:
        noise(0,12,170,690,.03,0,.4)
        for k in range(48):
            pitch(k*.25,[50,57,62,65,64,60,57,55,53,60,65,69,67,65,64,60][k%16],.6,.15)
            if k%4==0:clack(k*.25,139,.09)
        for t in (2,4.5,8.3,9):strike(t,1010)
    elif i in (6,17):
        noise(0,seconds,70,570,.075,0,.55)
        for j in range(int(seconds*10)):noise(rng.uniform(0,seconds-.08),.055,1200,7700,.16)
        if i==6:
            for j in [.6,1.22,2.15,4,4.72,7.8,8.6,10.28]:strike(j)
    elif i in (10,11,12):
        clack(0,[98,225,164][i-10],.29)
        noise(.02,.33,130,[1400,4900,1600][i-10],.21)
        clack(.104,123,.14)
        if i==12:note(.03,323,.36,.19,'wood')
    elif i in (13,14,15,30):
        clack(.015,370)
        if i==14:noise(.07,.22,720,6700,.33,1);strike(.29,1120)
        else:
            for k in range(14):note(.12+k*.042,{13:270,15:395,30:126}[i] + k*6,.075,.09,'wood')
            if i==30:
                for k in range(12):clack(.18+k*.112,104+k%2*40)
            clack(seconds-.38,80 if i==30 else 148,.65);noise(seconds-.36,.36,80,540,.21)
    elif i==16:strike(.015)
    elif i==18:
        noise(0,5,540,4700,.08,0,.35)
        for j in range(68):glide(rng.uniform(0,4.9),.09,rng.uniform(400,910),rng.uniform(950,2170),.067)
    elif i in (19,20):
        for j in range(2 if i==19 else 5):note(j*.117,1320+j*154,.54,.27,'bell')
    elif i==21:noise(.01,.38,420,3100,.17,3);clack(.19,214);clack(.27,382,.22)
    elif i in (22,23,24,25,28):
        notes={22:[79],23:[69,76],24:[65,60],25:[54,53,54],28:[74,69,65,62]}[i]
        for j,k in enumerate(notes):pitch(j*seconds/len(notes)*.7,k,seconds*.74,.28)
    elif i==26:
        for j in range(3):noise(.21*j,.21,550,6400,.16);clack(.21*j,132,.12)
    elif i==27:
        for j in range(3):glide(j*.28,.23,490,178,.18);noise(.28*j,.2,190,1150,.072)
    elif i==29:note(.02,390,3.95,.36,'bell');note(.02,195,3.75,.13,'bell')
    # Short ramps protect the endpoints. Ambience and title wrap with a short crossfade.
    if i<=7 or i in (9,17,18):
        fade=int(RATE*.06)
        a=np.linspace(0,1,fade)
        audio[:fade]=audio[-fade:]*(1-a)+audio[:fade]*a
        audio=audio[:-fade]
    return audio*(.54/max(.25,np.max(np.abs(audio))))


def render():
    TEMP.mkdir(parents=True,exist_ok=True)
    OUT.mkdir(exist_ok=True)
    records={}
    for i in range(1,31):
        name=f'audio_{i:02d}'
        encode(OUT/(name+'.ogg'),cue(i))
        records[name]=dict(status='erstellt',export=f'res://audio/{name}.ogg',
            origin='LOWBORN Eigenproduktion, synthetisiert mit art/a04/audio.py ohne Fremdsamples')
    (TEMP/'audio.records').write_text(json.dumps(records,indent=2),encoding='utf8')

if __name__=='__main__':
    # Vorbis uses large automatic buffers on Windows.
    import threading, concurrent.futures
    threading.stack_size(16*1024*1024)
    with concurrent.futures.ThreadPoolExecutor(1) as pool:
        pool.submit(render).result()
