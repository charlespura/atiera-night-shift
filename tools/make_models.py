"""Gumagawa ng mga 3D model na wala sa libreng library: ang babae sa D106, kama, unan, kurtina, telepono.
Patakbuhin:  python3 tools/make_models.py   (kailangan: numpy, scikit-image, trimesh)"""
import os, numpy as np, trimesh
from skimage import measure
from trimesh.visual.material import PBRMaterial
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models")
rng = np.random.default_rng(106)

def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def capsule(p, a, b, r1, r2):
    a, b = np.array(a, float), np.array(b, float); ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (r1 + (r2 - r1) * t)
def ellipsoid(p, c, r):
    q = (p - np.array(c)) / np.array(r); k = np.linalg.norm(q, axis=-1); return (k - 1) * min(r)
def mesh_from(f, lo, hi, step):
    ax = [np.arange(l, h, step) for l, h in zip(lo, hi)]
    P = np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype(np.float32)
    v, fa, n, _ = measure.marching_cubes(f(P), 0, spacing=(step,) * 3)
    m = trimesh.Trimesh(v + np.array(lo), fa[:, ::-1], process=True)
    m.fix_normals(); trimesh.smoothing.filter_taubin(m, iterations=8)
    if m.volume < 0: m.invert()
    return m
def mat(m, c, rough, metal=0., double=False, vc=None):
    if vc is not None:
        m.visual = trimesh.visual.ColorVisuals(m, vertex_colors=(np.clip(np.c_[vc, np.ones(len(vc))], 0, 1) * 255).astype(np.uint8))
        return m
    m.visual = trimesh.visual.TextureVisuals(uv=np.zeros((len(m.vertices), 2)), material=PBRMaterial(baseColorFactor=[*c, 1.], roughnessFactor=rough, metallicFactor=metal, doubleSided=double))
    return m
def export(name, parts):
    s = trimesh.Scene()
    for k, m in parts.items(): s.add_geometry(m, node_name=k, geom_name=k)
    open(f"{OUT}/{name}.glb", "wb").write(trimesh.exchange.gltf.export_glb(s, include_normals=True)); print(name, {k: len(m.faces) for k, m in parts.items()})

# ================= ANG BABAE SA D106 (1.64 m, nakaharap sa +Z) =================
def gown(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    th = np.arctan2(z, x)
    # profile ng bestida: balikat -> baywang -> laylayan
    ys = [0.04, .3, .7, .95, 1.08, 1.22, 1.33, 1.40, 1.44]; rs = [.275, .235, .19, .155, .135, .15, .165, .13, .06]
    r = np.interp(y, ys, rs); drop = np.clip((1.0 - y) / .95, 0, 1)
    fold = (.028 * np.sin(9 * th + 2.2 * np.sin(3 * y)) + .014 * np.sin(17 * th + 5 * y)) * drop ** .8
    d = np.hypot(x, z * (1.32 - .22 * drop)) - r - fold
    d = np.maximum(d, y - 1.44); d = np.maximum(d, .035 + .03 * np.sin(5 * th) - y) * .8
    for s in (-1, 1):   # mahabang manggas
        d = smin(d, capsule(p, (s * .165, 1.345, -.01), (s * .225, 1.08, .0), .052, .05), .05)
        d = smin(d, capsule(p, (s * .225, 1.08, .0), (s * .235, .84, .045), .05, .068), .03)
    return d
def skin(p):
    d = smin(ellipsoid(p, (0, 1.545, .014), (.07, .103, .088)), capsule(p, (0, 1.36, -.01), (0, 1.49, .005), .046, .042), .03)
    for s in (-1, 1):
        d = np.minimum(d, smin(capsule(p, (s * .235, .86, .045), (s * .238, .775, .055), .024, .026), ellipsoid(p, (s * .238, .74, .06), (.018, .045, .034)), .02))
        for k in range(4):
            z = .032 + k * .019; ln = (.085, .1, .095, .075)[k]
            d = np.minimum(d, capsule(p, (s * .238, .72, z), (s * .228, .72 - ln, z + .012), .0088, .006))
        d = np.minimum(d, capsule(p, (s * .23, .755, .09), (s * .218, .70, .112), .0095, .007))
        d = np.minimum(d, smin(capsule(p, (s * .085, .035, -.03), (s * .095, .025, .12), .034, .03), capsule(p, (s * .08, .3, -.03), (s * .085, .05, -.035), .05, .032), .03))
    return d
g = mesh_from(gown, (-.42, -.02, -.4), (.42, 1.5, .4), .0085)
y = g.vertices[:, 1]; n = rng.normal(0, .03, len(y)); wet = np.clip((.5 - y) / .5 + n * 2, 0, 1)
ang = np.arctan2(g.vertices[:, 2], g.vertices[:, 0]); streak = np.clip(np.sin(ang * 23 + 3 * np.sin(y * 4)) * .5 + np.sin(ang * 57 + y * 6) * .4 - .25, 0, 1) * np.clip((1.35 - y) / 1.1, 0, 1)
wet = np.clip(wet + streak * .55, 0, 1)
base = np.array([.47, .455, .41]); dirt = np.array([.10, .09, .065])
g = mat(g, None, .9, vc=base * (1 - wet[:, None] * .85) + dirt * wet[:, None] * .85 + n[:, None] * .3)
sk = mesh_from(skin, (-.3, -.02, -.15), (.3, 1.68, .2), .0055)
sk = mat(sk, None, .6, vc=np.tile([.33, .345, .33], (len(sk.vertices), 1)) + rng.normal(0, .015, (len(sk.vertices), 1)))

def hair(count=3800, seg=13):
    V, F, C, NN = [], [], [], []
    for i in range(count):
        a = rng.uniform(0, 2 * np.pi); u = rng.uniform(0, 1) ** .7
        phi = u * 1.42                                    # galing sa tuktok pababa sa gilid ng ulo
        d0 = np.array([np.sin(phi) * np.cos(a), np.cos(phi), np.sin(phi) * np.sin(a)])
        c0 = np.array([0, 1.548, .012]); R = np.array([.086, .118, .104]) * rng.uniform(1., 1.07)
        p = c0 + d0 * R; front = np.clip(d0[2], 0, 1)
        end = rng.uniform(.62, 1.12) + .05 * (1 - front); wob = rng.uniform(0, 6.3, 2); amp = rng.uniform(.002, .012)
        out = np.array([d0[0], 0, d0[2]]); out /= np.linalg.norm(out) + 1e-6
        pts = [p]
        for ph in np.linspace(phi, 1.62, 5)[1:]:           # sumusunod sa bungo
            q = np.array([np.sin(ph) * np.cos(a), np.cos(ph), np.sin(ph) * np.sin(a)]); pts.append(c0 + q * R)
        q = pts[-1]
        for k in range(1, seg - 4):                        # tapos bagsak na
            t = k / (seg - 5); yk = q[1] + (end - q[1]) * t
            body = np.interp(yk, [.6, .9, 1.1, 1.25, 1.38, 1.5], [.165, .14, .13, .14, .12, .1])
            rad = max(np.hypot(q[0], q[2]) * (1 - t * .1), body * (.95 if abs(out[2]) > .4 else 1.05)) + .012
            pts.append(np.array([out[0] * rad * .95, yk, out[2] * rad * .92 + .01]) + amp * t * np.array([np.sin(wob[0] + 9 * t), 0, np.cos(wob[1] + 7 * t)]))
        pts = np.array(pts); side = np.cross(out, [0, 1, 0]); w = np.linspace(.0036, .0009, len(pts)) * rng.uniform(.7, 1.3)
        b = sum(map(len, V)); L = pts - side * w[:, None]; Rr = pts + side * w[:, None]
        V.append(np.vstack([L, Rr])); m = len(pts)
        nv = out + side * rng.uniform(-.42, .42) + np.array([0, .25, 0]); nv = np.tile(nv / np.linalg.norm(nv), (2 * m, 1)); NN.append(nv); sh = rng.uniform(.012, .035); C.append(np.full((2 * m, 3), sh) * [1, .92, .85])
        for k in range(m - 1): F += [[b + k, b + m + k, b + k + 1], [b + k + 1, b + m + k, b + m + k + 1]]
    m = trimesh.Trimesh(np.vstack(V), np.array(F), vertex_normals=np.vstack(NN), process=False)
    m.visual = trimesh.visual.ColorVisuals(m, vertex_colors=(np.clip(np.c_[np.vstack(C), np.ones(len(m.vertices))], 0, 1) * 255).astype(np.uint8)); return m
def scalp():
    """Maitim na anit para walang sumisilip na balat sa tuktok."""
    m = trimesh.creation.icosphere(subdivisions=4); v = m.vertices * [.083, .114, .1] + [0, 1.548, .012]
    m.vertices = v; keep = (v[:, 1] > 1.40)[m.faces].all(axis=1); m.update_faces(keep); m.remove_unreferenced_vertices(); return mat(m, None, .5, vc=np.tile([.016, .014, .013], (len(m.vertices), 1)))
export("babae", {"Bestida": g, "Balat": sk, "Buhok": hair(), "BuhokAnit": scalp()})

# ================= gamit sa kuwarto =================
def grid(nx, ny, f):
    u, v = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, ny)); P = f(u, v); V = np.stack(P, -1).reshape(-1, 3)
    i = np.arange((ny - 1) * nx).reshape(ny - 1, nx)[:, :-1].ravel(); F = np.r_[np.c_[i, i + nx, i + 1], np.c_[i + 1, i + nx, i + nx + 1]]
    m = trimesh.Trimesh(V, F, process=False); m.visual = trimesh.visual.TextureVisuals(uv=np.c_[u.ravel(), v.ravel()] * 2, material=PBRMaterial(baseColorFactor=[.8, .78, .74, 1.], roughnessFactor=.95, metallicFactor=0., doubleSided=True)); return m
def wr(u, v, s): 
    r = np.random.default_rng(s); o = 0
    for _ in range(26):
        a = r.uniform(0, np.pi); k = r.uniform(5, 30); o = o + np.sin((u * np.cos(a) + v * np.sin(a)) * k + r.uniform(0, 6.3) + 1.6 * np.sin(u * r.uniform(2, 7) + v * 4)) * 1.7 / k
    return o
def duvet(u, v):    # 1.75 x 1.55, bagsak sa magkabilang gilid
    W, L, drop = 1.72, 1.6, .34; s = (u - .5) * (W + 2 * drop); t = v * (L + drop)
    x = np.clip(s, -W / 2, W / 2); over = np.abs(s) - W / 2; z = np.minimum(t, L); overz = t - L
    y = np.zeros_like(u) + .055 * (1 - np.clip(np.abs(s) / (W / 2), 0, 1) ** 8) + .02 * wr(u, v, 3)
    fold = .02 * np.sin(t * 17) + .012 * np.sin(t * 31 + 1); y = np.where(over > 0, -over + .03, y); x = np.where(over > 0, np.sign(s) * (W / 2 + .03 + (.035 + fold) * np.clip(over * 9, 0, 1)), x)
    foldz = .02 * np.sin(s * 15) + .012 * np.sin(s * 29); y = np.where(overz > 0, np.minimum(y, .03) - overz, y); z = np.where(overz > 0, L + .03 + (.035 + foldz) * np.clip(overz * 9, 0, 1), z)
    y = y + .05 * np.exp(-((v - .05) / .04) ** 2); return x, y, z
export("kumot", {"Kumot": grid(150, 140, duvet)})
def pillow():
    m = trimesh.creation.icosphere(subdivisions=5); v = m.vertices.copy(); s = np.sign(v) * np.abs(v) ** np.array([.42, .9, .42])
    e = np.maximum(np.abs(s[:, 0]), np.abs(s[:, 2])); h = s[:, 1] * (1 - .75 * e ** 5) + .05 * wr(s[:, 0], s[:, 2], 8)
    m.vertices = np.c_[s[:, 0] * .34, h * .095, s[:, 2] * .22]; m.fix_normals()
    m.visual = trimesh.visual.TextureVisuals(uv=np.c_[s[:, 0], s[:, 2]] * .5, material=PBRMaterial(baseColorFactor=[.82, .8, .76, 1.], roughnessFactor=.95, metallicFactor=0.)); return m
export("unan", {"Unan": pillow()})
def curtain(u, v):
    x = u - .5 + .006 * np.sin(v * 9 + u * 20); a = .035 + .02 * v; z = a * np.sin(u * 2 * np.pi * 8 + .7 * np.sin(v * 3)) + .012 * np.sin(u * 47 + v * 2); return x, 1 - v, z
export("kurtina", {"Kurtina": grid(180, 30, curtain)})

# telepono ng front desk
def T(m, *t): m.apply_translation(t); return m
base = trimesh.creation.box((.19, .05, .2)); base.vertices[(base.vertices[:, 1] > 0) & (base.vertices[:, 2] > 0), 1] -= .03; base = T(base.subdivide().subdivide(), 0, .025, 0)
f = lambda p: np.minimum(np.minimum(smin(capsule(p, (0, .085, -.075), (0, .085, .075), .014, .014), ellipsoid(p, (0, .072, -.085), (.026, .024, .026)), .02), smin(capsule(p, (0, .085, -.075), (0, .085, .075), .014, .014), ellipsoid(p, (0, .072, .085), (.026, .024, .026)), .02)), 9.)
hs = mesh_from(f, (-.05, .03, -.13), (.05, .12, .13), .004); hs.apply_translation((-.062, -.002, 0))
keys = [T(trimesh.creation.box((.018, .008, .014)), .0 + i * .026, .047 - .0068 * j * .55, -.02 + j * .021) for i in range(3) for j in range(4)]
black, grey = (.025, .025, .028), (.35, .35, .36)
export("telepono", {"Katawan": mat(base, black, .45), "Handset": mat(hs, black, .35), "Keys": mat(trimesh.util.concatenate(keys), grey, .5)})

# ================= GABI 2 =================
def man(p):
    """Lalaking naka-uniporme, 1.75 m, nakaharap sa +Z."""
    q = p.copy(); q[..., 2] *= 1.22
    d = smin(capsule(q, (0, 1.02, 0), (0, 1.32, -.01), .15, .175), ellipsoid(p, (0, 1.40, -.012), (.205, .075, .1)), .09)
    d = smin(d, ellipsoid(p, (0, 1.12, .03), (.155, .15, .115)), .06)
    d = smin(d, capsule(p, (0, 1.42, -.005), (0, 1.47, .0), .066, .06), .025)          # kuwelyo
    for s in (-1, 1):
        a = capsule(p, (s * .205, 1.39, -.012), (s * .245, 1.12, -.03), .06, .05); a = smin(a, capsule(p, (s * .245, 1.12, -.03), (s * .25, .87, .035), .05, .041), .02)
        d = smin(d, a, .035)
        l = capsule(p, (s * .092, .98, 0), (s * .1, .52, .012), .096, .073); l = smin(l, capsule(p, (s * .1, .52, .012), (s * .1, .09, -.012), .073, .062), .02); d = smin(d, l, .03)
        sh = smin(ellipsoid(p, (s * .103, .045, .055), (.047, .045, .135)), capsule(p, (s * .1, .1, -.015), (s * .1, .045, -.02), .05, .046), .03); d = np.minimum(d, np.maximum(sh, -p[..., 1] + .003))
    return d
def socket(p, s): return ellipsoid(p, (s * .0325, 1.6475, .088), (.0215, .0175, .036))
def bibig(p): return ellipsoid(p, (0, 1.5735, .098), (.0215, .0085, .03))
def man_skin(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    d = smin(ellipsoid(p, (0, 1.645, -.005), (.075, .108, .095)), ellipsoid(p, (0, 1.578, .03), (.05, .066, .06)), .035)
    d = smin(d, capsule(p, (0, 1.4, -.01), (0, 1.55, -.005), .053, .047), .03)
    for s in (-1, 1): d = smin(d, capsule(p, (s * .016, 1.4, .035), (s * .03, 1.54, .03), .009, .009), .012)     # litid sa leeg
    d = smin(d, capsule(p, (0, 1.658, .082), (0, 1.612, .106), .0085, .0145), .012)                                # ilong
    d = smin(d, capsule(p, (-.038, 1.676, .078), (.038, 1.676, .078), .0125, .0125), .012)                         # noo
    d = smin(d, ellipsoid(p, (0, 1.586, .083), (.025, .009, .012)), .008); d = smin(d, ellipsoid(p, (0, 1.560, .079), (.022, .009, .012)), .008)
    d = smin(d, ellipsoid(p, (0, 1.533, .07), (.02, .015, .017)), .016)
    for s in (-1, 1):
        d = smin(d, capsule(p, (s * .043, 1.624, .072), (s * .069, 1.638, .028), .009, .009), .012)               # buto sa pisngi
        d = -smin(-d, ellipsoid(p, (s * .062, 1.592, .056), (.017, .031, .026)), .018)                             # hungkag na pisngi
        d = -smin(-d, socket(p, s), .005)
        d = -smin(-d, capsule(p, (s * .021, 1.606, .1), (s * .034, 1.572, .088), .0018, .0018), .006)             # guhit sa pisngi
        d = smin(d, ellipsoid(p, (s * .079, 1.632, -.008), (.011, .034, .022)), .008)
    d = -smin(-d, bibig(p), .004)
    d = d + .0006 * np.sin((y + .25 * x * x * 9) * 470) * np.clip((y - 1.684) / .008, 0, 1) * np.clip((z - .03) / .02, 0, 1)
    for s in (-1, 1):
        d = np.minimum(d, smin(capsule(p, (s * .25, .885, .035), (s * .252, .84, .045), .026, .026), ellipsoid(p, (s * .252, .795, .05), (.018, .046, .037)), .02))
        for k in range(4):
            zf = .022 + k * .02; d = np.minimum(d, capsule(p, (s * .252, .77, zf), (s * .238, .77 - (.082, .096, .09, .07)[k], zf + .014), .0092, .0062))
        d = np.minimum(d, capsule(p, (s * .243, .81, .083), (s * .228, .757, .104), .0104, .0075))
    return d
def man_hair(p):
    d = ellipsoid(p, (0, 1.6515, -.010), (.0785, .1085, .0985)); cut = p[..., 2] * .8 - (p[..., 1] - 1.70) * 1.0 - .045
    return np.maximum(np.maximum(d, cut), 1.60 - p[..., 1])
b = mesh_from(man, (-.36, -.03, -.24), (.36, 1.6, .26), .0085); v = b.vertices; x, y, z = v.T; n = rng.normal(0, .012, len(v))[:, None]
shirt, vest, pants, shoe, tie = np.array([.40, .39, .35]), np.array([.055, .06, .085]), np.array([.022, .023, .028]), np.array([.012, .011, .011]), np.array([.17, .03, .03])
c = np.tile(shirt, (len(v), 1)); arm = np.abs(x) > .178 + .05 * np.clip((1.3 - y) / .3, 0, 1)
opening = np.abs(x) < np.clip((y - 1.17) * .42, 0, .09); c[(y > .97) & (y < 1.43) & ~arm & ~((z > 0) & opening)] = vest
c[(z > .04) & (np.abs(x) < .021) & (y > 1.17) & (y < 1.44)] = tie; c[(y < 1.0) & ~arm] = pants; c[(np.abs(y - .99) < .016) & ~arm] = shoe; c[y < .085] = shoe
stain = np.clip(np.sin(x * 21 + y * 9) + np.sin(y * 17 + z * 13) - .7, 0, 1)[:, None]; c = c * (1 - .4 * stain) + n
body_ = mat(b, None, .85, vc=c); sk = mesh_from(man_skin, (-.3, .64, -.13), (.3, 1.77, .16), .0037); v = sk.vertices
hol = np.minimum(np.minimum(socket(v, 1), socket(v, -1)), bibig(v)); ang = lambda f, w: (np.sin(v[:, 0] * f + 1.1) * np.sin(v[:, 1] * f * .8) * np.sin(v[:, 2] * f * 1.1 + .6))[:, None] * w
c = np.array([.375, .372, .335]) + ang(95, .05) + ang(210, .035) + rng.normal(0, .009, (len(v), 1))
c = c * (1 - .62 * np.exp(-np.clip(hol, 0, None) / .0075))[:, None]; c[hol < .0012] = [.004, .004, .004]
c = c * (1 - .3 * np.clip((np.abs(v[:, 0]) - .03) / .04, 0, 1) * (v[:, 1] < 1.61) * (v[:, 1] > 1.5))[:, None]
hr = mesh_from(man_hair, (-.12, 1.56, -.14), (.12, 1.8, .12), .006); hv = hr.vertices; hr.vertices = hv + np.c_[np.zeros(len(hv)), .0022 * np.sin(hv[:, 0] * 520), np.zeros(len(hv))]
tag = trimesh.creation.box((.062, .02, .004)); tag.apply_translation((.085, 1.285, .118))
export("lalaki", {"Damit": body_, "Balat": mat(sk, None, .6, vc=c), "BuhokMaikli": mat(hr, None, .5, vc=np.tile([.03, .029, .028], (len(hr.vertices), 1)))})

# ang player: nakikita lang sa CCTV at sa salamin. Parehong katawan, malinis na uniporme, at may mga mata.
def me_skin(p):
    d = smin(ellipsoid(p, (0, 1.64, -.005), (.078, .108, .097)), ellipsoid(p, (0, 1.582, .03), (.056, .06, .062)), .04)
    d = smin(d, capsule(p, (0, 1.4, -.01), (0, 1.55, -.005), .056, .052), .03)
    d = smin(d, capsule(p, (0, 1.652, .086), (0, 1.612, .104), .009, .016), .016)
    d = smin(d, capsule(p, (-.04, 1.677, .078), (.04, 1.677, .078), .008, .008), .02)
    d = smin(d, ellipsoid(p, (0, 1.580, .086), (.025, .0085, .012)), .009); d = smin(d, ellipsoid(p, (0, 1.571, .084), (.021, .008, .012)), .008)
    d = np.maximum(d, -capsule(p, (-.021, 1.5755, .102), (.021, 1.5755, .102), .0022, .0022))
    for s in (-1, 1):
        d = -smin(-d, ellipsoid(p, (s * .031, 1.649, .098), (.0165, .0070, .015)), .005)
        d = smin(d, ellipsoid(p, (s * .080, 1.632, -.008), (.011, .032, .021)), .008)
        d = np.minimum(d, smin(capsule(p, (s * .25, .885, .035), (s * .252, .84, .045), .027, .028), ellipsoid(p, (s * .252, .795, .05), (.02, .046, .038)), .02))
        for k in range(4):
            zf = .022 + k * .02; d = np.minimum(d, capsule(p, (s * .252, .77, zf), (s * .24, .77 - (.075, .088, .083, .064)[k], zf + .014), .0098, .0072))
        d = np.minimum(d, capsule(p, (s * .243, .81, .083), (s * .228, .757, .104), .0108, .008))
    return d
def me_hair(p):
    d = smin(ellipsoid(p, (0, 1.672, -.014), (.087, .105, .104)), ellipsoid(p, (.012, 1.735, .045), (.066, .032, .052)), .03)
    cut = p[..., 2] * .9 - (p[..., 1] - 1.70) * 1.35 - .038
    return np.maximum(np.maximum(d, cut), 1.605 - p[..., 1])
v = b.vertices; x, y, z = v.T; shirt, vest, pants, tie = np.array([.80, .79, .76]), np.array([.10, .135, .26]), np.array([.05, .054, .07]), np.array([.55, .42, .2])
c = np.tile(shirt, (len(v), 1)); arm = np.abs(x) > .178 + .05 * np.clip((1.3 - y) / .3, 0, 1); opening = np.abs(x) < np.clip((y - 1.17) * .42, 0, .09)
c[(y > .97) & (y < 1.43) & ~arm & ~((z > 0) & opening)] = vest; c[(z > .04) & (np.abs(x) < .021) & (y > 1.17) & (y < 1.44)] = tie
c[(y < 1.0) & ~arm] = pants; c[(np.abs(y - .99) < .016) & ~arm] = shoe; c[y < .085] = shoe; ME = c + n * .5
mb = trimesh.Trimesh(b.vertices, b.faces, vertex_normals=b.vertex_normals, process=False)
sk2 = mesh_from(me_skin, (-.3, .64, -.13), (.3, 1.77, .16), .0042); v = sk2.vertices; c = np.tile([.60, .43, .32], (len(v), 1)) + rng.normal(0, .008, (len(v), 1))
lip = (np.abs(v[:, 1] - 1.5755) < .0125) & (np.abs(v[:, 0]) < .025) & (v[:, 2] > .078); c[lip] = [.52, .31, .26]
brow = (np.abs(v[:, 1] - 1.6755 - .0035 * (1 - ((np.abs(v[:, 0]) - .036) / .02) ** 2)) < .0029) & (np.abs(np.abs(v[:, 0]) - .036) < .02) & (v[:, 2] > .05); c[brow] = [.08, .06, .05]
hr2 = mesh_from(me_hair, (-.12, 1.56, -.14), (.12, 1.8, .13), .0055); hv = hr2.vertices; hr2.vertices = hv + np.c_[np.zeros(len(hv)), .0018 * np.sin(hv[:, 0] * 520 + hv[:, 2] * 60), np.zeros(len(hv))]
E_, C_ = [], []
for s in (-1, 1):
    e = trimesh.creation.uv_sphere(radius=.0155, count=[24, 32]); e.apply_translation((s * .031, 1.650, .0775)); q = e.vertices - [s * .031, 1.650, .0775]; r_ = np.hypot(q[:, 0], q[:, 1])
    k = np.tile([.44, .41, .38], (len(q), 1)); f = q[:, 2] > 0; k[f & (r_ < .0082)] = [.1, .06, .035]; k[f & (r_ < .0034)] = [.01, .01, .01]; E_.append(e); C_.append(k)
mata = trimesh.util.concatenate(E_); C_ = np.vstack(C_)
export("ako", {"Damit": mat(mb, None, .85, vc=ME), "Balat": mat(sk2, None, .6, vc=c), "BuhokMaikli": mat(hr2, None, .5, vc=np.tile([.035, .03, .028], (len(hr2.vertices), 1))), "Mata": mat(mata, None, .3, vc=C_)})

def parol():
    """Limang-tulis na parol na may dalawang buntot. Ang kulay ay nasa vertex color."""
    V, F, C = [], [], []; R, r, dp = .5, .21, .13; pal = [(1, .16, .1), (1, .72, .1), (.12, .85, .3), (.15, .5, 1), (1, .25, .65)]
    pt = [(R if k % 2 == 0 else r) * np.array([np.sin(k * np.pi / 5), np.cos(k * np.pi / 5)]) for k in range(10)]
    def tri(a, b, c, col_, n=5):
        base = len(V); a, b, c = map(np.array, (a, b, c)); idx = {}
        for i in range(n + 1):
            for j in range(n + 1 - i):
                u, w = i / n, j / n; idx[i, j] = len(V); V.append(a * (1 - u - w) + b * u + c * w); g = .55 + .45 * (1 - max(u, w)); C.append(np.array(col_) * g)
        for i in range(n):
            for j in range(n - i):
                F.append([idx[i, j], idx[i + 1, j], idx[i, j + 1]])
                if i + j < n - 1: F.append([idx[i + 1, j], idx[i + 1, j + 1], idx[i, j + 1]])
    for sgn in (1, -1):
        for k in range(10):
            p0, p1 = pt[k], pt[(k + 1) % 10]; tri((0, 0, sgn * dp), (*p0, 0), (*p1, 0), pal[(k // 2 + (k % 2)) % 5])
    for s in (-1, 1):
        tip = np.array([s * .294, -.405, 0])
        for k in range(26):
            a = k * 2 * np.pi / 26; o = np.array([np.cos(a), 0, np.sin(a)]); q = tip + o * .012; e = tip + o * .06 + [0, -.34, 0]; side = np.array([-np.sin(a), 0, np.cos(a)]) * .006
            tri(q - side, q + side, e, pal[1] if k % 2 else pal[0], 2)
    m = trimesh.Trimesh(np.array(V), np.array(F), process=False); return mat(m, None, .6, vc=np.array(C))
export("parol", {"Parol": parol()})

# ================= GABI 3 =================
# Parehong uniporme at buhok ng player, pero hindi natapos ang mukha: mababaw na lubog lang kung saan dapat may mata at bibig.
def blank_skin(p):
    d = smin(ellipsoid(p, (0, 1.64, -.005), (.078, .108, .097)), ellipsoid(p, (0, 1.582, .028), (.056, .062, .061)), .045)
    d = smin(d, capsule(p, (0, 1.4, -.01), (0, 1.55, -.005), .056, .052), .03)
    d = smin(d, capsule(p, (0, 1.65, .080), (0, 1.615, .088), .008, .013), .03)
    d = -smin(-d, ellipsoid(p, (0, 1.578, .104), (.026, .006, .012)), .014)
    for s in (-1, 1):
        d = -smin(-d, ellipsoid(p, (s * .032, 1.648, .104), (.021, .014, .019)), .016)
        d = smin(d, ellipsoid(p, (s * .080, 1.632, -.008), (.011, .032, .021)), .008)
        d = np.minimum(d, smin(capsule(p, (s * .25, .885, .035), (s * .252, .84, .045), .027, .028), ellipsoid(p, (s * .252, .795, .05), (.02, .046, .038)), .02))
        for k in range(4):
            zf = .022 + k * .02; d = np.minimum(d, capsule(p, (s * .252, .77, zf), (s * .24, .77 - (.075, .088, .083, .064)[k], zf + .014), .0098, .0072))
        d = np.minimum(d, capsule(p, (s * .243, .81, .083), (s * .228, .757, .104), .0108, .008))
    return d
sk3 = mesh_from(blank_skin, (-.3, .64, -.13), (.3, 1.77, .16), .0042); v = sk3.vertices
c = np.tile([.53, .43, .36], (len(v), 1)) + rng.normal(0, .007, (len(v), 1))
dent = np.exp(-(((np.abs(v[:, 0]) - .032) / .024) ** 2 + ((v[:, 1] - 1.648) / .016) ** 2)) + .8 * np.exp(-((v[:, 0] / .028) ** 2 + ((v[:, 1] - 1.578) / .007) ** 2)); c = c * (1 - .4 * dent * (v[:, 2] > .05))[:, None]
export("kahalili", {"Damit": mat(mb, None, .85, vc=ME), "Balat": mat(sk3, None, .6, vc=c), "BuhokMaikli": mat(hr2, None, .5, vc=np.tile([.035, .03, .028], (len(hr2.vertices), 1)))})
