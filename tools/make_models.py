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
    m.fix_normals(); trimesh.smoothing.filter_taubin(m, iterations=8); return m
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
    m = trimesh.creation.icosphere(subdivisions=4); v = m.vertices * [.0865, .119, .1045] + [0, 1.548, .012]
    m.vertices = v; keep = (v[:, 1] > 1.40)[m.faces].all(axis=1); m.update_faces(keep); m.remove_unreferenced_vertices(); return mat(m, None, .5, vc=np.tile([.016, .014, .013], (len(m.vertices), 1)))
export("babae", {"Bestida": g, "Balat": sk, "Buhok": hair(), "BuhokAnit": scalp()})

# ================= bantay (makikita lang sa CCTV) =================
def body(p):
    d = smin(capsule(p, (0, 1.0, 0), (0, 1.36, 0), .135, .15), ellipsoid(p, (0, 1.4, 0), (.2, .085, .1)), .08)
    d = smin(d, capsule(p, (0, 1.4, 0), (0, 1.55, .01), .055, .052), .04); d = smin(d, ellipsoid(p, (0, 1.65, .015), (.076, .115, .095)), .03)
    for s in (-1, 1):
        d = smin(d, capsule(p, (s * .2, 1.4, 0), (s * .26, 1.12, -.01), .056, .045), .05); d = smin(d, capsule(p, (s * .26, 1.12, -.01), (s * .25, .86, .07), .043, .035), .02)
        d = smin(d, capsule(p, (s * .09, .98, 0), (s * .1, .5, .01), .09, .062), .05); d = smin(d, capsule(p, (s * .1, .5, .01), (s * .1, .08, -.02), .06, .045), .02)
        d = smin(d, capsule(p, (s * .1, .05, -.02), (s * .11, .04, .13), .045, .04), .03)
    return d
b = mesh_from(body, (-.4, -.02, -.25), (.4, 1.82, .3), .014); y = b.vertices[:, 1:2]
c = np.where(y > 1.52, [[.36, .24, .17]], np.where(y > .98, [[.62, .62, .6]], [[.03, .035, .05]])); c = np.where(y > 1.68, [[.02, .015, .012]], c)
export("bantay", {"Katawan": mat(b, None, .8, vc=c)})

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
