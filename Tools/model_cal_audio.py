"""Synthesize the original ambience/foley sources as mono PCM for the editor."""
from pathlib import Path
import wave
import numpy as np

DEST = Path(__file__).resolve().parents[1] / "Art/Beco/Audio"
DEST.mkdir(exist_ok=True)
RATE = 24000
rng = np.random.default_rng(318)

def clock(seconds):
    return np.arange(int(seconds*RATE))/RATE

def noise(t, low, high):
    raw = rng.normal(0,1,len(t))
    frequency = np.fft.rfftfreq(len(t),1/RATE)
    band = np.exp(-((frequency/high)**4)) * (1-np.exp(-((frequency/low)**4)))
    signal = np.fft.irfft(np.fft.rfft(raw)*band, n=len(t))
    return signal/max(1e-8,np.std(signal))

def write(name, samples, gain=.64):
    signal = np.tanh(samples * .76)
    pcm = np.clip(signal*gain,-1,1)
    with wave.open(str(DEST/(name+".wav")),"wb") as handle:
        handle.setparams((1,2,RATE,0,"NONE","not compressed"))
        handle.writeframes((pcm*32767).astype("<i2").tobytes())

t=clock(24)
wave_crest=((np.sin(2*np.pi*t/6-.83)+1)*.5)**2
wave_wash=((np.sin(2*np.pi*t/8+2.1)+1)*.5)**1.7
write("Surf", noise(t,34,460)*(.13+.23*wave_crest)+noise(t,420,4700)*(.048+.11*wave_wash))
write("Wind", noise(t,54,680)*(.074+.098*np.sin(2*np.pi*t/12)**2))
gulls=np.zeros_like(t)
for start,pitch in ((2.9,602),(3.58,585),(9.8,692),(16.6,565),(17.3,606),(21.08,730)):
    tt=clock(.48)
    u=tt/.48
    phase=2*np.pi*(pitch*tt+247*tt*tt-565*tt**3)
    envelope=np.sin(np.pi*u)**1.74
    a=int(start*RATE)
    gulls[a:a+len(tt)] += envelope*(np.sin(phase)*.34+np.sin(phase*1.98)*.17+noise(tt,1600,2900)*.075)
write("Gulls",gulls,.67)

murmur=np.zeros_like(t)
for i in range(47):
    a=rng.integers(0,len(t))
    tt=clock(rng.uniform(.15,.62))
    syllable=np.sin(np.pi*tt/(len(tt)/RATE))**2
    f=rng.uniform(94,235)
    phase=2*np.pi*(f*tt+rng.uniform(-28,35)*tt*tt)
    sample=(np.sin(phase)+.15*np.sin(3*phase))*syllable*.065
    murmur[(a+np.arange(len(tt)))%len(t)] += sample
write("Market",murmur+noise(t,110,520)*.033)
fire=noise(t,88,780)*.092
for i in range(57):
    a=rng.integers(0,len(t))
    tt=clock(.037)
    sample=noise(tt,500,7200)*np.exp(-tt*120)*rng.uniform(.14,.54)
    fire[(a+np.arange(len(tt)))%len(t)] += sample
write("Hearth",fire)
for name, wood in (("StepStone",False),("StepWood",True)):
    tt=clock(.30)
    percussive=noise(tt,85,520 if wood else 3400)*np.exp(-tt*(23 if wood else 31))
    thump=np.sin(2*np.pi*(95 if wood else 158)*tt)*np.exp(-tt*38)
    write(name,.69*percussive + .44*thump)
creak=np.zeros_like(t)
for start,f in ((3.4,177),(8.7,131),(18.2,193)):
    tt=clock(.73)
    chirp=np.sin(2*np.pi*(f*tt-30*tt*tt))*np.sin(np.pi*tt/.73)**2*.24
    a=int(start*RATE)
    creak[a:a+len(tt)] += chirp
write("Timber",creak+noise(t,70,500)*.017)
print("CAL_AUDIO_READY 8 original sources")
