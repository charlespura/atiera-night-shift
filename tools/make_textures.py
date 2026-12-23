"""Gumagawa ng lahat ng texture ng laro (walang downloaded na larawan).
Patakbuhin:  python3 tools/make_textures.py   (kailangan: numpy, opencv-python)"""
import os, numpy as np, cv2
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
N = 1024
rng = np.random.default_rng(106)

def noise(beta=2.0, n=N, stretch=(1, 1), lo=1, hi=None):
    """Tileable na 1/f noise, 0..1."""
    fy = np.fft.fftfreq(n)[:, None] * n * stretch[0]
    fx = np.fft.rfftfreq(n)[None, :] * n * stretch[1]
    f = np.hypot(fy, fx); f[0, 0] = 1
    amp = f ** (-beta / 2.0)
    amp[f < lo] = 0
    if hi: amp *= np.exp(-(f / hi) ** 2)
    amp[0, 0] = 0
    ph = rng.uniform(0, 2 * np.pi, amp.shape)
    x = np.fft.irfft2(amp * np.exp(1j * ph), s=(n, n))
    x = (x - x.mean()) / (x.std() + 1e-9)
    return np.clip(x / 6 + .5, 0, 1).astype(np.float32)

def col(c): return np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
def mix(a, b, t): return a * (1 - t[..., None]) + b * t[..., None]
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def blur(x, s): 
    p = int(s * 4) + 1
    return cv2.GaussianBlur(np.pad(x, p, mode="wrap"), (0, 0), s)[p:-p, p:-p]

def save(name, rgb=None, height=None, rough=None, strength=4.0):
    if rgb is not None:
        cv2.imwrite(f"{OUT}/{name}_albedo.jpg", (np.clip(rgb, 0, 1) * 255).astype(np.uint8)[..., ::-1], [1, 92])
    if height is not None:
        gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
        gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
        nrm = np.dstack([-gx, gy, np.ones_like(gx)]); nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
        cv2.imwrite(f"{OUT}/{name}_normal.png", ((nrm * .5 + .5) * 255).astype(np.uint8)[..., ::-1])
    if rough is not None:
        cv2.imwrite(f"{OUT}/{name}_rough.jpg", (np.clip(rough, 0, 1) * 255).astype(np.uint8), [1, 92])

yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N

# ---------- karpet ng hallway: navy at ginto ----------
def ogee(u, v):
    """Distansya sa sala-salang ogee pattern."""
    a = np.abs(((u + .5 * np.sin(2 * np.pi * v) * .32) % 1) - .5)
    b = np.abs(((u + .5 - .5 * np.sin(2 * np.pi * v) * .32) % 1) - .5)
    return np.minimum(a, b)
fib = noise(.4); big = noise(2.4, hi=40)
d = ogee(xx * 4, yy * 2)
line = 1 - smooth(.035, .055, d + (fib - .5) * .02)
def motif(cx, cy, r):
    dx = ((xx - cx + .5) % 1 - .5) * 4; dy = ((yy - cy + .5) % 1 - .5) * 4
    rr = np.hypot(dx, dy); th = np.arctan2(dy, dx)
    petal = r * (.62 + .38 * np.cos(4 * th)); 
    return (1 - smooth(-.012, .012, rr - petal)) * smooth(.03, .045, rr)
m = np.zeros((N, N), np.float32)
for i in range(4):
    for j in range(4):
        m = np.maximum(m, motif((i + .5) / 4 , j / 4 + (.125 if i % 2 else 0), .17))
navy, navy2, gold = col("#141d33"), col("#1d2a47"), col("#8a6a33")
c = mix(navy, navy2, smooth(.35, .65, big))
pat = np.clip(np.maximum(line * .9, m * .8), 0, 1)
c = mix(c, gold, pat * .85) * (.62 + .76 * fib[..., None])
c *= (1 - .25 * smooth(.55, .75, noise(2.2, hi=12)))[..., None]
save("carpet", c, fib * .6 + pat * .25, .93 + .07 * fib, 3)
CARPET = (fib, big, pat)

# ---------- wallpaper: kupas na cream na may guhit ----------
st = .5 + .5 * np.sin(2 * np.pi * xx * 8); st = smooth(.35, .65, st)
dm = np.zeros((N, N), np.float32)
for i in range(8):
    for j in range(5):
        cx, cy = (i + .25) / 8, (j + (.5 if i % 2 else 0)) / 5
        dx = ((xx - cx + .5) % 1 - .5) * 8; dy = ((yy - cy + .5) % 1 - .5) * 5
        rr = np.hypot(dx * 1.25, dy); th = np.arctan2(dy, dx)
        dm = np.maximum(dm, (1 - smooth(-.02, .02, rr - .26 * (.55 + .45 * np.abs(np.cos(3 * th)))))) 
pap = noise(1.0); stain = smooth(.56, .74, noise(2.8, hi=14))
c = mix(col("#a8987a"), col("#95866a"), st); c = mix(c, col("#7d6c4c"), dm * .55)
c = mix(c, col("#5f4a2c"), stain * .3) * (.9 + .2 * pap[..., None])
WALL = (st, dm, pap, stain)
save("wallpaper", c, pap * .12 + dm * .12, .78 - dm * .16 + .08 * stain, 1.6)

# ---------- walnut na kahoy: hilatsa ay patayo (V) ----------
g1 = noise(1.7, stretch=(9, 1)); g2 = noise(.9, stretch=(26, 1)); w = noise(2.6, stretch=(3, 1), hi=9)
ring = .5 + .5 * np.sin((xx * 9 + (w - .5) * 9) * 2 * np.pi)
c = mix(col("#2a170d"), col("#5b3620"), np.clip(.5 * g1 + .5 * ring * .8, 0, 1))
pore = smooth(.62, .78, g2); c = mix(c, col("#170b05"), pore * .55)
save("walnut", c, .5 * g1 - .4 * pore, .34 + .2 * g2 + .15 * pore, .7)

# ---------- marmol na tiles (2x2 kada texture) ----------
def vein(s, k): 
    q = noise(s, hi=60); return np.exp(-np.abs(q - .5) * k)
v = .75 * vein(2.7, 75) + .5 * vein(2.2, 110)
cl = noise(2.6, hi=20)
c = mix(col("#cfc8bb"), col("#bdb4a4"), smooth(.3, .75, cl)); c = mix(c, col("#6e6355"), np.clip(v, 0, 1) * .75)
t = np.zeros((N, N), np.float32)
for i in range(2):
    for j in range(2): t[i * 512:(i + 1) * 512, j * 512:(j + 1) * 512] = rng.uniform(-.05, .05)
c = c + t[..., None]
g = np.minimum(np.minimum(xx * 2 % 1, 1 - xx * 2 % 1), np.minimum(yy * 2 % 1, 1 - yy * 2 % 1))
gr = 1 - smooth(.003, .006, g); c = mix(c, col("#4b443a"), gr)
smudge = noise(1.9, hi=80)
save("marble", c, -gr * .8, .1 + .16 * smooth(.4, .75, smudge) + .6 * gr, 3)

# ---------- itim na marmol para sa counter ----------
v = .9 * vein(2.8, 95) + .35 * vein(2.2, 160)
c = mix(col("#0c0f12"), col("#1a2024"), cl); c = mix(c, col("#b89c62"), np.clip(v, 0, 1) * .6)
save("blackmarble", c, None, .2 + .12 * smudge)

# ---------- plaster, vinyl, linen, tanso ----------
p1 = noise(1.3); p2 = noise(2.4, hi=16)
save("plaster", mix(col("#b9b3a5"), col("#a39b8a"), p2) * (.94 + .12 * p1[..., None]), p1, .9 + 0 * p1, .45)
sp = noise(.2); c = mix(col("#6f736e"), col("#5a5f5b"), p2); c = mix(c, col("#94988f"), smooth(.66, .74, sp) * .5); c = mix(c, col("#2c2e2c"), gr)
save("vinyl", c, -gr, .42 + .3 * p1, 2)
wv = .5 + .25 * np.sin(2 * np.pi * xx * 128) + .25 * np.sin(2 * np.pi * yy * 128); wv = wv * .7 + noise(.6) * .3
save("linen", (np.ones(3, np.float32) * .78)[None, None] * (.82 + .3 * wv[..., None]), wv, .92 + 0 * wv, 2.4)
br = noise(.8, stretch=(1, 30))
save("brushed", None, br, .28 + .3 * br, .7)

# ---------- tubig, bakas ng paa, mantsa (may alpha) ----------
def rgba(name, rgb, a):
    im = np.dstack([np.broadcast_to(rgb, (*a.shape, 3)), np.clip(a, 0, 1)])
    cv2.imwrite(f"{OUT}/{name}.png", (np.clip(im, 0, 1) * 255).astype(np.uint8)[..., [2, 1, 0, 3]])
r = np.hypot(xx - .5, yy - .5) * 2; th = np.arctan2(yy - .5, xx - .5)
edge = .62 + .11 * np.sin(3 * th + 1) + .07 * np.sin(5 * th) + (noise(2.4, hi=20) - .5) * .5
a = 1 - smooth(-.05, .02, r - edge)
rgba("puddle", col("#1b1c1a"), a * .62)
cv2.imwrite(f"{OUT}/puddle_orm.png", np.dstack([np.zeros_like(a), 1 - .97 * a, np.ones_like(a)]).__mul__(255).astype(np.uint8))
def foot(flip):
    n = 256; y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n; x = 1 - x if flip else x
    f = np.zeros((n, n), np.float32)
    def e(cx, cy, rx, ry): return 1 - smooth(.75, 1.05, np.hypot((x - cx) / rx, (y - cy) / ry))
    f = np.maximum(f, e(.48, .80, .13, .13)); f = np.maximum(f, e(.55, .60, .08, .20)); f = np.maximum(f, e(.50, .38, .19, .15))
    for cx, cy, q in ((.36, .17, .065), (.48, .14, .048), (.57, .16, .043), (.65, .20, .038), (.71, .25, .033)): f = np.maximum(f, e(cx, cy, q, q * 1.15))
    return f * (.55 + .5 * cv2.resize(noise(2), (n, n)))
rgba("footprints", col("#a9b7ba"), np.hstack([foot(True), foot(False)]) * .8)

# ---------- mga painting: Mayon, dagat, hagdang-palayan ----------
def painting(k):
    h, w_ = 512, 768; y, x = np.mgrid[0:h, 0:w_].astype(np.float32); y /= h; x /= w_
    n1 = cv2.resize(noise(2.2), (w_, h)); n2 = cv2.resize(noise(1.0, stretch=(6, 1)).T, (w_, h))
    if k == 0:
        c = mix(col("#2b3a52"), col("#c98f5a"), smooth(0, .7, y)); cone = .2 + .86 * np.abs(x - .52) ** .8
        c = mix(c, col("#d9b48a"), smooth(.5, .7, n1) * smooth(.5, .1, y)); c = mix(c, col("#1f2733"), smooth(-.004, .004, y - cone))
        c = mix(c, col("#26301f"), smooth(-.01, .01, y - .72 - (n1 - .5) * .12))
    elif k == 1:
        c = mix(col("#3d4660"), col("#d8a066"), smooth(0, .52, y)); sea = mix(col("#7b6350"), col("#141c28"), smooth(.52, 1, y))
        c = np.where((y > .52)[..., None], sea, c); gl = np.exp(-((x - .4) / (.03 + .16 * np.clip(y - .5, 0, 1))) ** 2) * (n2 > .52)
        c = mix(c, col("#f0c489"), np.where(y > .52, gl * .7, np.exp(-(((x - .4) ** 2 * 2.2 + (y - .46) ** 2) / .0022)))) 
    else:
        t_ = (y * 11 + np.sin(x * 5 + 1) * .9 + (n1 - .5) * 3); s = t_ % 1
        c = mix(col("#2c3d22"), col("#7c8a45"), s) * (.45 + .75 * y[..., None]); c = mix(c, col("#aeb7b0"), smooth(.4, .05, y))
        c = mix(c, col("#1a2214"), smooth(.9, 1, s) * .8)
    c = c * (.82 + .36 * n2[..., None]) * .85
    cv2.imwrite(f"{OUT}/painting{k + 1}.jpg", (np.clip(c, 0, 1) * 255).astype(np.uint8)[..., ::-1], [1, 90])
for k in range(3): painting(k)

# ================= ikalawang palapag (Gabi 2) =================
fib, big, pat = CARPET
c = mix(col("#3a1216"), col("#4d1a1c"), smooth(.35, .65, big)); c = mix(c, col("#a07a45"), pat * .7) * (.62 + .76 * fib[..., None])
worn = smooth(.5, .72, noise(2.4, hi=9)); c = mix(c, col("#2a1f1c"), worn * .45)
save("carpet2", c, fib * .6 + pat * .25, .93 + .07 * fib, 3)
st, dm, pap, stain = WALL
c = mix(col("#6f8478"), col("#5f7469"), st); c = mix(c, col("#48594f"), dm * .55); peel = smooth(.6, .78, noise(2.9, hi=11))
c = mix(c, col("#3f3a28"), np.clip(stain * .4 + peel * .35, 0, 1)) * (.9 + .2 * pap[..., None])
save("wallpaper2", c, pap * .12 + dm * .12 - peel * .1, .78 - dm * .16 + .08 * stain, 1.6)
# mukha ng lumang punch clock
S = 512; im = np.full((S, S, 3), (196, 214, 226), np.uint8); cc = (S // 2, S // 2)
im = np.clip(im * (.86 + .22 * cv2.resize(noise(2.0), (S, S))[..., None]), 0, 255).astype(np.uint8)
cv2.circle(im, cc, 246, (30, 34, 40), 12, cv2.LINE_AA)
for k in range(60):
    a = k * np.pi / 30; r1 = 228 if k % 5 else 206
    p = lambda r: (int(cc[0] + r * np.sin(a)), int(cc[1] - r * np.cos(a)))
    cv2.line(im, p(r1), p(234), (30, 34, 40), 3 if k % 5 else 7, cv2.LINE_AA)
for h in range(1, 13):
    a = h * np.pi / 6; t = str(h); (w_, h_), _ = cv2.getTextSize(t, cv2.FONT_HERSHEY_COMPLEX, 1.5, 3)
    cv2.putText(im, t, (int(cc[0] + 170 * np.sin(a) - w_ / 2), int(cc[1] - 170 * np.cos(a) + h_ / 2)), cv2.FONT_HERSHEY_COMPLEX, 1.5, (30, 34, 40), 3, cv2.LINE_AA)
cv2.imwrite(f"{OUT}/dial.png", im)
print("tapos:", len(os.listdir(OUT)), "files")
