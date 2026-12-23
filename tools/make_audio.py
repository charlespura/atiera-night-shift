"""Lahat ng tunog ng laro ay ginagawa dito mula sa wala (synth), kaya walang isyu sa copyright.
Patakbuhin:  python3 tools/make_audio.py   (kailangan: numpy, scipy, ffmpeg)"""
import os, subprocess, tempfile, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio"); SR = 44100
rng = np.random.default_rng(106)
t_ = lambda s: np.arange(int(s * SR)) / SR
wn = lambda s: rng.normal(0, 1, int(s * SR))
def filt(x, lo=None, hi=None, o=2):
    if lo and hi: return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
    return sosfilt(butter(o, lo or hi, "high" if lo else "low", fs=SR, output="sos"), x)
def env(n, a, d): t = np.arange(n) / SR; return np.minimum(t / max(a, 1e-4), 1) * np.exp(-np.maximum(t - a, 0) / d)
def verb(x, s=1.2, wet=.3, hi=4500):
    ir = filt(wn(s), hi=hi) * np.exp(-t_(s) * 6 / s); ir /= np.sqrt((ir ** 2).sum()); y = np.r_[x, np.zeros(len(ir))]
    return y + wet * fftconvolve(y, ir)[:len(y)]
def loop(x, f=1.0):
    n = int(f * SR); k = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k); return y
def save(name, x, peak=.8):
    x = x / (np.abs(x).max() + 1e-9) * peak
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        wavfile.write(f.name, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], check=True)

# yapak: marmol, karpet
for i in range(4):
    n = int(.22 * SR); k = np.zeros(n)
    for d, g in ((0, 1), (.055 + .01 * i, .5)):
        s = int(d * SR); m = n - s; k[s:] += g * (filt(wn(m / SR + .001)[:m], 900, 3800) * env(m, .001, .012) + .9 * np.sin(2 * np.pi * (150 + 12 * i) * np.arange(m) / SR) * env(m, .001, .025))
    save(f"step_marble{i + 1}", verb(k, .7, .22), .5)
    n = int(.25 * SR); save(f"step_carpet{i + 1}", filt(wn(.25), 90, 520) * env(n, .012, .045) + .12 * filt(wn(.25), 1500, 4000) * env(n, .02, .05), .42)
    s = filt(wn(.3), 400, 2600) * env(int(.3 * SR), .015, .05) * (1 + .8 * np.sin(2 * np.pi * (38 + 7 * i) * t_(.3))); save(f"step_wet{i + 1}", verb(s, .9, .35), .6)
# telepono
r = np.zeros(int(4 * SR)); 
for s in (0, .55):
    n = int(.42 * SR); t = np.arange(n) / SR; b = (np.sin(2 * np.pi * 1170 * t) + np.sin(2 * np.pi * 1480 * t) + .4 * np.sin(2 * np.pi * 2960 * t)) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 21 * t))); r[int(s * SR):int(s * SR) + n] += b * np.minimum(1, (n - np.arange(n)) / 900)
save("phone_ring", verb(r, .5, .12)[:len(r)], .55)
save("phone_pickup", np.r_[filt(wn(.05), 800, 5000) * env(int(.05 * SR), .001, .01), np.zeros(int(.05 * SR)), .6 * filt(wn(.08), 500, 3000) * env(int(.08 * SR), .001, .015)], .5)
# kabilang linya: static + hininga + patak
n = 9; l = filt(wn(n), 300, 3200) * .1
for s in np.arange(.8, n - 2, 2.6): e = np.sin(np.pi * np.clip((t_(n) - s) / 1.7, 0, 1)) ** 2; l += filt(wn(n), 700, 2100) * e * .45
def drip(f=1150):
    t = t_(.16); return np.sin(2 * np.pi * (f * t + 2600 * t ** 2)) * env(len(t), .001, .03)
for s in (1.9, 4.1, 6.4, 7.6): k = int(s * SR); d = drip(900); l[k:k + len(d)] += d * .7
save("phone_line", filt(l, 300, 3000), .6)
for i in range(3): save(f"drip{i + 1}", verb(drip(950 + 210 * i), 1.1, .5), .5)
# pinto
t = t_(1.7); f = 210 + 150 * np.sin(2 * np.pi * .42 * t) + 30 * np.interp(t, np.linspace(0, 1.7, 40), rng.normal(0, 1, 40)); ph = np.cumsum(f) / SR
c = np.sign(np.sin(2 * np.pi * ph * .16)) * np.abs(np.sin(2 * np.pi * ph)) ** 6; c = filt(c, 350, 2600) * np.sin(np.pi * t / 1.7) ** .6 * (.5 + .5 * np.interp(t, np.linspace(0, 1.7, 30), rng.uniform(0, 1, 30)))
save("door_creak", verb(c, 1.2, .3), .45)
n = int(.6 * SR); sl = (np.sin(2 * np.pi * 62 * t_(.6)) * env(n, .001, .09) * 1.4 + filt(wn(.6), 100, 1400) * env(n, .001, .05)); save("door_slam", verb(sl, 1.8, .45), .95)
n = int(.12 * SR); lk = filt(wn(.12), 1200, 6000) * env(n, .001, .012); save("door_latch", np.r_[lk, np.zeros(1500), lk * .7], .4)
save("door_locked", np.r_[lk, np.zeros(2500), lk, np.zeros(3500), lk * .8], .5)
for nm, fs in (("card_ok", (1760, 2350)), ("card_bad", (420, 420))): save(nm, np.concatenate([np.r_[np.sin(2 * np.pi * f * t_(.09)) * np.minimum(1, (int(.09 * SR) - np.arange(int(.09 * SR))) / 300), np.zeros(int(.04 * SR))] for f in fs]), .3)
kn = np.zeros(int(1.6 * SR))
for s in (0, .34, .68): k = int(s * SR); m = int(.2 * SR); kn[k:k + m] += np.sin(2 * np.pi * 118 * t_(.2)[:m]) * env(m, .001, .035) + .4 * filt(wn(.2), 300, 1500)[:m] * env(m, .001, .02)
save("knock", verb(kn, 1.3, .4), .8)
# UI at switch
n = int(.05 * SR); save("click", filt(wn(.05), 1500, 6000) * env(n, .0005, .006), .3)
kb = np.zeros(int(1.1 * SR))
for s in np.sort(rng.uniform(0, 1, 9)): k = int(s * SR); m = min(n, len(kb) - k); kb[k:k + m] += (filt(wn(.05), 1000, 5000) * env(n, .0005, .008))[:m] * rng.uniform(.5, 1)
save("typing", kb, .35); save("flashlight", np.r_[lk * .7, lk * .4], .35)
n = int(.7 * SR); save("breaker", verb(filt(wn(.7), 80, 2500) * env(n, .001, .03) + 1.3 * np.sin(2 * np.pi * 75 * t_(.7)) * env(n, .001, .08), 1.5, .4), .9)
t = t_(2.2); pd = np.sin(2 * np.pi * np.cumsum(120 * np.exp(-t * 1.6) + 18) / SR) * np.exp(-t * 1.1) + .3 * filt(wn(2.2), 60, 500) * np.exp(-t * 3); save("power_down", verb(pd, 2, .3), .85)
# ambience
s = 13; t = t_(s); hum = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in ((60, .5, 0), (120, .35, 1), (180, .1, 2), (240, .06, 0))) * (1 + .1 * np.sin(2 * np.pi * t / 6.5)); save("amb_hotel", loop(hum * .35 + filt(wn(s), 60, 420) * .5, 1), .35)
rain = filt(wn(s), 500, 7000) * .5 + filt(wn(s), 80, 400) * .8
for _ in range(700): k = rng.integers(0, len(rain) - 900); rain[k:k + 800] += filt(wn(.02), 1500, 6000)[:800] * env(800, .0005, .003) * rng.uniform(.3, 2)
save("amb_rain", loop(rain, 1), .4)
dr = sum(np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * r * t)) / (k + 1) for k, (f, r) in enumerate(((41.2, .07), (43.6, .11), (61.7, .05), (87.3, .13), (92.5, .09)))); save("amb_dread", loop(dr + filt(wn(s), 120, 700) * .25 * (1 + np.sin(2 * np.pi * t / 4)), 1), .55)
save("tv_static", loop(filt(wn(5), 400, 8000) * (1 + .2 * np.sin(2 * np.pi * 60 * t_(5))), .5), .3)
bz = filt(np.sign(np.sin(2 * np.pi * 120 * t_(4))) + .3 * wn(4), 900, 6000) * (np.interp(t_(4), np.linspace(0, 4, 90), rng.uniform(0, 1, 90)) > .45); save("light_buzz", bz, .25)
hb = np.zeros(int(.95 * SR))
for s, g in ((0, 1), (.27, .7)): k = int(s * SR); m = int(.25 * SR); hb[k:k + m] += g * np.sin(2 * np.pi * (55 * t_(.25)[:m] - 40 * t_(.25)[:m] ** 2)) * env(m, .008, .06)
save("heartbeat", hb, .9)
# panggulat
t = t_(3.2); st = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + .012 * np.sin(2 * np.pi * (5 + k) * t) + .05 * np.exp(-t * 5))) / SR) * (1 + .3 * np.sign(np.sin(2 * np.pi * f * t))) for k, f in enumerate((311, 329, 466, 494, 698, 740, 1109, 1175))) * np.minimum(t / .015, 1) * np.exp(-t * 1.3)
st += 6 * np.sin(2 * np.pi * np.cumsum(46 + 60 * np.exp(-t * 9)) / SR) * np.exp(-t * 2.2) + 2.5 * filt(wn(3.2), 1500, 7000) * np.exp(-t * 7); save("stinger", verb(st, 2.2, .35), .95)
wh = np.zeros(int(3 * SR)); e = np.sin(np.pi * np.clip(t_(3) / 2.6, 0, 1)) ** 1.5 * (.55 + .45 * np.sin(2 * np.pi * 3.1 * t_(3)) ** 2); wh = (filt(wn(3), 900, 1500) + .7 * filt(wn(3), 2300, 3300)) * e; save("whisper", verb(wh, 2, .5), .5)
s = 9; t = t_(s); mo = filt(wn(s), 200, 1200) * .06
for _ in range(16):
    k = rng.uniform(.3, s - 1.2); f0 = rng.uniform(2600, 4200)
    for j in range(rng.integers(2, 6)): a = int((k + j * .13) * SR); m = int(.09 * SR); q = np.arange(m) / SR; mo[a:a + m] += np.sin(2 * np.pi * (f0 * q + rng.uniform(-6000, 6000) * q ** 2)) * np.sin(np.pi * q / .09) ** 2 * rng.uniform(.2, .6)
save("morning", verb(mo, 1.5, .3), .4)

# ================= GABI 2 =================
for i in range(4):   # matigas na sapatos sa kahoy
    n = int(.3 * SR); k = np.zeros(n)
    for d, g in ((0, 1), (.075 + .008 * i, .45)):
        s = int(d * SR); m = n - s; k[s:] += g * (filt(wn(m / SR + .001)[:m], 600, 2600) * env(m, .001, .011) + 1.3 * np.sin(2 * np.pi * (96 + 7 * i) * np.arange(m) / SR) * env(m, .002, .04))
    save(f"step_shoe{i + 1}", verb(k, 1.1, .3), .7)
t = t_(1.6); save("elev_ding", verb(np.sin(2 * np.pi * 1318 * t) * np.exp(-t * 3.2) + .4 * np.sin(2 * np.pi * 2637 * t) * np.exp(-t * 5), 1.2, .25), .45)
t = t_(1.3); sl = filt(wn(1.3), 120, 1500) * np.sin(np.pi * t / 1.3) ** .5 * .5; n = int(.25 * SR); sl[-n:] += (np.sin(2 * np.pi * 85 * t_(.25)) * env(n, .001, .05))[:n]; save("elev_door", verb(sl, .8, .2), .6)
s = 7; t = t_(s); save("elev_hum", loop((np.sin(2 * np.pi * 49 * t) + .5 * np.sin(2 * np.pi * 98 * t + .4) + .2 * np.sin(2 * np.pi * 147 * t)) * (1 + .15 * np.sin(2 * np.pi * 2 * t / 6)) * .5 + filt(wn(s), 80, 600) * .25, 1), .5)
def tick(f, d=.012): n = int(.05 * SR); return filt(wn(.05), f, f * 2.4) * env(n, .0004, d)
w = np.zeros(int(1.0 * SR))
for s in np.arange(0, .96, .12): k = int(s * SR); q = tick(1500 + 500 * (int(s * 100) % 2)); w[k:k + len(q)] += q[:len(w) - k]
save("wind", verb(w, .5, .18), .7)
n = int(.5 * SR); st = 1.4 * np.sin(2 * np.pi * 92 * t_(.5)) * env(n, .001, .06) + filt(wn(.5), 500, 4500) * env(n, .001, .018); st[int(.09 * SR):] += .5 * filt(wn(.41), 1800, 6000)[:n - int(.09 * SR)] * env(n - int(.09 * SR), .001, .012)
save("punch", verb(st, 1.4, .35), .95)
# kahong-musika: "Stille Nacht" (Franz Gruber, 1818, public domain), bahagyang wala sa tono
song = [(67, 1.5), (69, .5), (67, 1), (64, 3), (67, 1.5), (69, .5), (67, 1), (64, 3), (74, 2), (74, 1), (71, 3), (72, 2), (72, 1), (67, 3), (69, 2), (69, 1), (72, 1.5), (71, .5), (69, 1), (67, 1.5), (69, .5), (67, 1), (64, 3)]
beat = .62; T = sum(b for _, b in song) * beat + 2; mb = np.zeros(int(T * SR)); at_ = 0.
for m, b in song:
    f = 440 * 2 ** ((m + 12 - 69) / 12) * (1 + rng.normal(0, .0035)); t = t_(2.2); nt = (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 6) + .12 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 14)) * np.exp(-t * 2.4)
    k = int((at_ + rng.uniform(0, .03)) * SR); m_ = min(len(nt), len(mb) - k); mb[k:k + m_] += nt[:m_]; at_ += b * beat
save("music_box", verb(mb, 1.6, .3)[:len(mb)], .5)
n = 5; t = t_(n); br_ = sum(filt(wn(n), f, f * 1.5) * a for f, a in ((260, 1), (520, .7), (1100, .25))) * np.maximum(0, np.sin(2 * np.pi * t / 2.5)) ** 1.6; save("breath", loop(br_, .4), .5)
mu = np.zeros(int(2.4 * SR)); t = t_(2.4); f = 96 + 9 * np.sin(2 * np.pi * 1.3 * t) + 5 * np.interp(t, np.linspace(0, 2.4, 26), rng.normal(0, 1, 26)); saw = 2 * ((np.cumsum(f) / SR) % 1) - 1
am = np.interp(t, np.linspace(0, 2.4, 22), np.r_[0, rng.uniform(.1, 1, 20), 0]); save("murmur", verb((filt(saw, 260, 900) + .5 * filt(saw, 1100, 2200)) * am, 1.6, .5), .55)

# ================= GABI 3 =================
s = 8; t = t_(s); wv = sum(filt(wn(s), f, f * 1.7) * g * (.6 + .4 * np.sin(2 * np.pi * r * t / s + ph)) for f, g, r, ph in ((180, .9, 3, 0), (420, .6, 5, 1), (900, .3, 7, 2), (2200, .12, 11, 3)))
for _ in range(46):
    k = rng.integers(0, len(wv) - 4000); f = rng.uniform(500, 1500); n = 3000; b = np.sin(2 * np.pi * (f + np.linspace(0, 260, n)) * np.arange(n) / SR) * env(n, .003, .018) * rng.uniform(.1, .45); wv[k:k + n] += b
save("amb_water", loop(wv, 1), .5)
n = int(5.2 * SR); dl = np.zeros(n); k = int(.35 * SR); q = np.sin(2 * np.pi * 941 * t_(.16)) + np.sin(2 * np.pi * 1336 * t_(.16)); dl[k:k + len(q)] += .8 * q   # pindot ng 0
for s in (1.0, 3.1): q = (np.sin(2 * np.pi * 440 * t_(1.1)) + np.sin(2 * np.pi * 480 * t_(1.1))) * .5; q[:400] *= np.linspace(0, 1, 400); q[-400:] *= np.linspace(1, 0, 400); k = int(s * SR); dl[k:k + len(q)] += q
save("dial", filt(dl, 300, 3200), .4)
n = int(.9 * SR); z = filt(wn(.9), 1800, 9000) * (rng.random(n) > .9965).astype(float); z = np.convolve(z, np.exp(-np.arange(900) / 160.), "full")[:n] * filt(wn(.9), 900, 7000); save("spark", z / (np.abs(z).max() + 1e-9), .6)
print(len(os.listdir(OUT)), "tunog")
