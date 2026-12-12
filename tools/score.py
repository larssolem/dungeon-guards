"""Render the original Dungeon Guards score and cues. Requires NumPy and ffmpeg."""
from pathlib import Path
import subprocess
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "art/audio"
OUT.mkdir(exist_ok=True)
RATE = 32000
rng = np.random.default_rng(81723)
TAU = 2 * np.pi


def time(length):
    return np.arange(round(length * RATE)) / RATE


def air(t, width=5):
    return np.convolve(rng.normal(size=len(t)), np.ones(width) / np.sqrt(width), mode="same")


def voice(kind, pitch, length):
    t = time(length)
    a = TAU * pitch * t
    tail = np.minimum(1., (length - t) / min(length * .35, .35))
    if kind == "drum":
        return (np.sin(a - 10*np.exp(-t*32)) + .25*air(t, 18)*np.exp(-28*t)) * np.exp(-7*t) * tail
    if kind == "pluck":
        return (np.sin(a) + .48*np.sin(a*2.001)*np.exp(-1.8*t) + .17*np.sin(a*3.003)
                + .13*np.sin(a*5.01)*np.exp(-9*t))*np.exp(-2.1*t)*tail
    if kind == "bell":
        return sum(np.sin(a*s)*v*np.exp(-d*t) for s,v,d in
                   [(1,1,1.25),(2.009,.32,1.65),(3.98,.15,2.5),(5.37,.15,5.6)])*tail
    if kind == "flute":
        phase = a + .21*np.sin(TAU*4.55*t) + .48*np.exp(-t*17)
        return (np.sin(phase) + .19*np.sin(2*phase) + .07*np.sin(phase*3)
                + .028*air(t, 15))*np.minimum(1, t*7)*tail*(.84+.09*np.sin(t*19))
    # Slowly beating pairs of strings
    return sum((np.sin(a*h + np.sin(t*3)*.16*h) + np.sin(a*(h*1.003)+.25))
               / (h**1.7) for h in range(1,6)) * .5*np.sin(np.pi*t/length)**.82


def score(theme, tempo, tonic, roots, motifs):
    beat = 60 / tempo
    count = round(128*beat*RATE)
    mix = np.zeros((count, 2))
    def play(at, key, kind, beats, volume, pan=0):
        hz = 440*2**((tonic+key-69)/12)
        samples = voice(kind, hz, beats*beat)
        samples *= np.minimum(1, time(len(samples)/RATE)*240)
        stereo = samples[:, None]*volume*np.sqrt([1-pan,1+pan])
        start = round(at*beat*RATE) % count
        n = min(len(samples), count-start)
        mix[start:start+n] += stereo[:n]
        mix[:len(samples)-n] += stereo[n:]
    for bar in range(32):
        section, step = divmod(bar,8)
        root = roots[(step + [0,2,0,0][section])%8]
        at = 4*bar
        third = 3 if root in [0,5,7] else 4
        play(at-1, root-12, "strings", 6, .4, -.1)
        play(at-.7, root+7, "strings", 5.5, .22, .38)
        play(at, root+third, "strings", 4.3, .14, -.44)
        if theme == "deep":
            if bar%2 == 0:
                play(at, -12, "drum", 1.9, .35)
            play(at + 1.5, root+12, "pluck", 2.8, .17, -.45)
            if section == 2:
                play(at + 3, root+7, "bell", 3, .12, .43)
        if theme == "hearth":
            for j,key in enumerate([0,7,12+third,7,12,7,third,7,12,7,12+third,7]):
                play(at+j/3,root+key,"pluck",1.8,.21 if j%3==0 else .105, .36*(-1)**j)
            if step%2==0:
                play(at+2,root+19,"bell",2,.09,.51)
        if theme == "mist":
            play(at+.5,root+14,"strings",4,.115,.4)
            if step%2==1:
                for j in range(3):
                    play(at+j*.75,root+[7,19,14][j],"bell",2.2,.10,.48*(-1)**j)
        if theme in ["forge","siege"]:
            crisis = theme=="siege"
            for pos in ([0,.75,1.5,2,2.5,3.25,3.5] if crisis else [0,1,2.5]):
                play(at+pos,-12 if pos in [0,2] else -7,"drum",1.4,.65 if pos==0 else .32)
            if crisis:
                for j,key in enumerate([0,0,7,0,12,7,0,7]):
                    play(at+j*.5,root+key,"strings",.58,.31,.26*(-1)**j)
            else:
                play(at+1.5,root+19,"bell",3,.15,.4)
                play(at+3,root+12,"bell",3,.12,-.55)
        if theme == "keep":
            for pos in [0, 2, 2.75, 3.5] if section in [1,2] else [0, 2.5]:
                play(at+pos, -12 if pos==0 else -5, "drum", 1.3, .54 if pos==0 else .27)
            for j,key in enumerate([0,7,12,7,third,7,12,7]):
                play(at+j*.5, root+key, "pluck", 1.05, .22 if j%2==0 else .105, -.31)
        if theme == "wild":
            for j,key in enumerate([0,7,12,12+third,7,12,19]):
                play(at+j*.5, root+key, "pluck", 2.1, .20 if j%2==0 else .12, .44*(-1)**j)
        if section == 3 and step in [1,3,6,7]:
            continue
        melody = motifs[(step + (2 if section==2 else 0))%len(motifs)]
        for pos,key,duration in melody:
            if section == 0 and step<2 and pos>1:
                continue
            instrument = "bell" if theme=="deep" or section==3 else "flute"
            instrument = {"mist":"bell","forge":"strings","siege":"strings","hearth":"flute"}.get(theme,instrument)
            play(at+pos, key+12, instrument, duration, .19 if instrument=="bell" else .29, -.21)
            if section==2 and pos==0:
                play(at+pos+.5,key, "bell", 3,.19,.56)
    # Wrap stereo reflections as well as notes across the loop seam.
    decay = {"deep": .54, "keep": .34, "wild": .21, "hearth": .15, "mist": .51, "forge": .33, "siege": .23}[theme]
    for delay, level in [(.087,.14), (.158,.10), (beat*.75,decay), (beat*1.5,decay*.35)]:
        mix += np.roll(mix[:,::-1], round(RATE*delay), axis=0)*level
    mix *= .119/np.sqrt(np.mean(mix**2))
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(RATE),"-ac","2",
                    "-i","-","-c:a","libvorbis","-q:a","4",str(OUT/(theme+".ogg"))],
                   input=np.tanh(mix).astype("<f4").tobytes(),check=True)


def effect(name, samples):
    samples *= np.minimum(1., time(len(samples)/RATE)*300)
    samples[-320:] *= np.linspace(1., 0., 320)
    with wave.open(str(OUT/(name+".wav")), "wb") as f:
        f.setparams((1,2,RATE,0,"NONE",""))
        f.writeframes((samples/np.max(abs(samples))*24000).astype("<i2").tobytes())


def sounds():
    t = time(.7)
    effect("swing", air(t, 12)*np.exp(-((t-.125)/.073)**2))
    effect("arrow", (air(t, 5)+np.sin(TAU*(925*t-500*t*t)))*np.exp(-14*t))
    effect("strike", voice("drum", 95, .7)+.76*air(t, 4)*np.exp(-31*t)+.18*np.sin(TAU*836*t)*np.exp(-12*t))
    effect("guard", voice("bell", 682, .7)+voice("drum", 162, .7)+air(t, 2)*np.exp(-32*t))
    effect("bolt", air(t, 2)*np.exp(-t*6)*(.5+.48*np.sin(t*148))+voice("drum", 65,.7)*1.5)
    effect("fire", air(t, 22)*np.sin(np.pi*t/.7)**2+.3*np.sin(TAU*(185*t-108*t*t))*np.exp(-t*4))
    effect("frost", sum(voice("bell", pitch,.7) for pitch in [930,1395,1870])+air(t, 3)*np.exp(-13*t))
    effect("cast", (np.sin(TAU*(215*t+390*t*t))+.4*np.sin(TAU*(430*t+780*t*t)))*np.sin(np.pi*t/.7)**2)
    for name, notes in {"heal":[523,659,784,1046],"ward":[330,494,659],"loot":[989,1318],
                        "combo":[293,440,587,880],"victory":[392,494,587,784,988],"rest":[392,330,262]}.items():
        buf = np.zeros(RATE*2)
        for i, pitch in enumerate(notes):
            start = round(i*RATE*(.18 if name in ["victory","rest"] else .091))
            buf[start:start+RATE] += voice("bell" if name!="rest" else "pluck", pitch, 1)
        effect(name, buf[:start+RATE])


def camp_sounds():
    noise = np.random.default_rng(729)
    t = time(.65)
    effect("critical", voice("drum", 135, .65) + np.sin(TAU*1230*t)*np.exp(-8*t))
    effect("block", sum(np.sin(TAU*f*t) for f in [440, 910, 1540])*np.exp(-13*t))
    effect("immune", np.sin(TAU*(680*t+340*t*t))*np.exp(-6*t))
    effect("fall", np.sin(TAU*(195*t-125*t*t))*np.exp(-4*t) + voice("drum", 68, .65))
    effect("revive", np.sin(TAU*(330*t+260*t*t))*np.sin(np.pi*t/.65)**2)
    effect("click", voice("pluck", 615, .26)*np.exp(-52*time(.26)))
    effect("level", sum(np.roll(voice("pluck", f, .9)*np.exp(-5*time(.9)), i*3900)
                        for i,f in enumerate([440,554,659,880])))
    t = time(8)
    wind = np.convolve(noise.normal(size=len(t)), np.hanning(260)/10, mode="same")
    effect("wind", wind*(.6+.2*np.sin(TAU*t/4)+.2*np.cos(TAU*t/8)))
    effect("embers", wind*.45 + noise.normal(size=len(t))*noise.random(len(t))**320)


if __name__ == "__main__":
    camp_sounds()
    # Keep the original effects and score independent of the new percussion.
    rng = np.random.default_rng(81723)
    sounds()
    score("deep", 64, 38, [0,0,-2,-2,-5,-5,-2,0], [
        [(0,12,4)],[(1.5,7,3),(3,10,2)],[(0,5,4)],[(2,3,2),(3,5,3)],
        [(0,7,4),(3,12,3)],[(1,10,3)],[(0,5,3),(2.5,3,2)],[(0,0,4)]])
    score("wild", 88, 43, [0,-2,3,5,0,-5,-2,0], [
        [(0,7,1.6),(1.5,10,.7),(2,12,2)],[(0,14,1.5),(1.5,12,.7),(2,10,2)],
        [(.5,7,.5),(1,10,1.2),(2.5,15,1.6)],[(0,14,1),(1,12,2.5)],
        [(0,7,1),(1,5,1),(2,3,1.8)],[(.5,5,1),(1.5,7,2.3)],
        [(0,10,1.3),(1.5,7,.7),(2,5,2)],[(0,3,1.1),(1,0,2.8)]])
    score("keep", 96, 38, [0,-2,-5,0,3,-5,-2,0], [
        [(0,0,1.5),(1.5,7,.55),(2,12,1.9)],[(0,10,1.6),(2,5,1.8)],
        [(0,3,1.5),(1.5,5,.55),(2,7,1.8)],[(0,12,3)],
        [(0,15,1.4),(1.5,14,.55),(2,12,1.8)],[(0,7,1),(1,5,1),(2,3,1.8)],
        [(0,5,1.5),(1.5,7,.55),(2,10,1.9)],[(0,7,1.5),(1.5,0,2.4)]])
    score("hearth", 80, 43, [0,5,3,-2,0,5,7,0], [
        [(0,3,1.3),(1.33,5,.66),(2,7,2)],[(0,12,1),(1,8,1),(2,5,2)],
        [(0,3,1.3),(1.33,7,.66),(2,10,2)],[(0,5,1),(1,3,1),(2,2,2)],
        [(0,0,2),(2,3,1),(3,7,1)],[(0,8,2),(2,5,2)],
        [(0,7,1.33),(1.33,5,.67),(2,2,2)],[(0,3,1.33),(1.33,0,2.4)]])
    score("mist", 60, 40, [0,-5,3,-2,0,5,-5,0], [
        [(1,14,4)],[(2,10,3)],[(0,7,3),(3,5,2)],[(2,2,4)],
        [(0,3,3)],[(1.5,5,4)],[(.5,7,4),(3,2,2)],[(1,0,5)]])
    score("forge", 76, 36, [0,0,3,-2,5,3,-2,0], [
        [(0,7,4)],[(1,3,2),(3,0,1.5)],[(0,10,4)],[(1,5,3)],
        [(0,8,2),(2,12,2)],[(0,10,4)],[(0,5,2),(2,2,2)],[(0,0,4)]])
    score("siege", 96, 40, [0,0,-2,-5,3,5,-2,0], [
        [(0,12,1),(1,7,1),(2,12,2)],[(0,15,1),(1,14,1),(2,12,2)],
        [(0,10,2),(2,5,1),(3,7,1)],[(0,8,3)],
        [(0,15,1),(1,19,2),(3,17,1)],[(0,12,2),(2,17,2)],
        [(0,14,1),(1,10,1),(2,5,1),(3,2,1)],[(0,0,3.75)]])
