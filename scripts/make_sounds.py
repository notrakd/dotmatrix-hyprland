# Short "digital" sounds for the shell: clean sine tones with a soft attack. Usage: make_sounds.py <out dir>
import numpy as np, wave, sys, os
SR = 48000
out = sys.argv[1]
def tone(f, dur, vol=0.5, decay=18.0):
    t = np.arange(int(SR * dur)) / SR
    env = np.minimum(1, t / 0.004) * np.exp(-t * decay)
    return vol * env * (np.sin(2*np.pi*f*t) + 0.25*np.sin(2*np.pi*2*f*t))
def gap(d): return np.zeros(int(SR*d))
def save(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(out, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
save("notify.wav", np.concatenate([tone(1568, .09, .45, 30), gap(.04), tone(2093, .16, .4, 22)]))
save("lock.wav",   np.concatenate([tone(1319, .08, .4, 30), gap(.02), tone(880, .09, .4, 30), gap(.02), tone(587, .22, .4, 16)]))
save("unlock.wav", np.concatenate([tone(587, .07, .4, 30), gap(.02), tone(880, .07, .4, 30), gap(.02), tone(1319, .18, .4, 18)]))
save("tick.wav",   tone(2637, .025, .25, 120))
