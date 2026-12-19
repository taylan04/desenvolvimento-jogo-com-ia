"""Monta a mumia para o jogo a partir de mumia_export.json:
cores calibradas + sombra de contato, divisao em partes animaveis, dados compactados para o Roblox."""
import json, base64, struct, os, sys
import numpy as np
from scipy.ndimage import binary_dilation

HERE = os.path.dirname(os.path.abspath(__file__))
D = json.load(open(os.path.join(HERE, 'mumia_export.json')))
ESCALA = 3.8   # studs por metro (altura final ~7.1 studs)

# juntas no espaco do Blender (metros)
J = {
    'ombroD': (-.21, .0, 1.46), 'cotoveloD': (-.30, .02, 1.18), 'pulsoD': (-.33, .03, .99),
    'ombroE': (.21, -.02, 1.46), 'cotoveloE': (.32, -.24, 1.33), 'pulsoE': (.47, -.45, 1.41),
    'pescoco': (0, -.03, 1.52), 'cintura': (0, 0, 1.0),
}
J = {k: np.array(v) for k, v in J.items()}

# material de cada objeto: (tipo, cor alvo sRGB media)
MAT = {
    'Faixas_Mumia linho': ('Pano', (192, 174, 142)),
    'Faixas_Mumia linho escuro': ('Pano', (138, 120, 94)),
    'Mumia_corpo': ('Pele', (112, 104, 94)),
    'Mumia_cabeca': ('Pele', (118, 110, 100)),
    'Mumia_mao_direita': ('Pele', (122, 96, 84)),
    'Mumia_mao_esquerda': ('Pele', (122, 96, 84)),
    'Corpo_Mumia unha': ('Unha', (66, 54, 46)),
    'Mumia_elmo': ('Bronze', (150, 118, 68)),
    'Metal_Mumia ouro envelhecido': ('Ouro', (176, 140, 74)),
    'Arma_Mumia ouro envelhecido': ('Ouro', (176, 140, 74)),
    'Metal_Mumia colar': ('Esmalte', None),
    'Metal_Mumia esmalte vermelho': ('Esmalte', None),
    'Arma_Mumia lamina': ('Lamina', (118, 102, 86)),
    'Arma_Mumia couro do cabo': ('Couro', (92, 70, 50)),
    'Corpo_Mumia olho': ('Olho', None),
}
TIPOS = ['Pano', 'Pele', 'Unha', 'Bronze', 'Ouro', 'Esmalte', 'Lamina', 'Couro', 'Olho']

def lin(c): return np.asarray(c, float) / 255 ** 1 if False else (np.asarray(c, float) / 255) ** 2.2
def srgb(c): return np.clip(c, 0, 1) ** (1 / 2.2)

def seg_dist(p, a, b):
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - (a + t[:, None] * ab), axis=1)

def part_of(name, v):
    """devolve o nome da parte de cada vertice"""
    n = len(v)
    out = np.empty(n, dtype=object)
    x, y, z = v[:, 0], v[:, 1], v[:, 2]
    if name.startswith('Arma') or name == 'Mumia_mao_direita':
        out[:] = 'AntebracoD'; return out
    if name == 'Mumia_mao_esquerda':
        out[:] = 'AntebracoE'; return out
    if name in ('Mumia_cabeca', 'Mumia_elmo', 'Corpo_Mumia olho'):
        out[:] = 'Cabeca'; return out
    out[:] = np.where(z >= .975, 'Tronco', 'Saia')
    if name == 'Corpo_Mumia unha':
        out[:] = np.where(x < 0, 'AntebracoD', 'AntebracoE'); return out
    if name.startswith('Metal'):
        return out
    dUD = seg_dist(v, J['ombroD'], J['cotoveloD'])
    dLD = seg_dist(v, J['cotoveloD'], J['pulsoD'] + np.array([-.02, 0, -.08]))
    dUE = seg_dist(v, J['ombroE'], J['cotoveloE'])
    dLE = seg_dist(v, J['cotoveloE'], J['pulsoE'] + np.array([.05, -.05, 0]))
    torso_r = np.hypot(x, y + .02)
    lateral = np.abs(x) > .17
    arm = lateral & (z > .86)
    r = .095
    for d, nm in ((dUD, 'BracoD'), (dLD, 'AntebracoD'), (dUE, 'BracoE'), (dLE, 'AntebracoE')):
        pass
    best = np.argmin(np.c_[dUD, dLD, dUE, dLE], axis=1)
    bestd = np.min(np.c_[dUD, dLD, dUE, dLE], axis=1)
    names = np.array(['BracoD', 'AntebracoD', 'BracoE', 'AntebracoE'])
    take = arm & (bestd < r) & (torso_r > .16)
    out[take] = names[best[take]]
    # faixas penduradas debaixo do braco esquerdo (estendido para frente)
    hang = (x > .24) & (y < -.08) & (z > .9) & (z < 1.42) & (out != 'BracoE') & (out != 'AntebracoE')
    if hang.any():
        xy = v[hang].copy()
        dU = seg_dist(np.c_[xy[:, 0], xy[:, 1], np.zeros(len(xy))], J['ombroE'] * [1, 1, 0], J['cotoveloE'] * [1, 1, 0])
        dL = seg_dist(np.c_[xy[:, 0], xy[:, 1], np.zeros(len(xy))], J['cotoveloE'] * [1, 1, 0], J['pulsoE'] * [1, 1, 0])
        idx = np.nonzero(hang)[0]
        out[idx[(dL <= dU) & (dL < .1)]] = 'AntebracoE'
        out[idx[(dU < dL) & (dU < .1)]] = 'BracoE'
    return out

def vnormals(v, f):
    n = np.zeros_like(v)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3): np.add.at(n, f[:, k], fn)
    l = np.linalg.norm(n, axis=1, keepdims=True); l[l == 0] = 1
    return n / l

def ao_bake(meshes, vox=.012):
    allv = np.vstack([m[0] for m in meshes])
    lo = allv.min(0) - .1; hi = allv.max(0) + .1
    shape = tuple(np.ceil((hi - lo) / vox).astype(int))
    grid = np.zeros(shape, bool)
    rng = np.random.default_rng(0)
    for v, f in meshes:
        tri = v[f]
        area = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1) / 2
        k = np.clip((area / vox ** 2 * 2.5).astype(int) + 3, 3, 300)
        idx = np.repeat(np.arange(len(f)), k)
        r1 = np.sqrt(rng.random(len(idx))); r2 = rng.random(len(idx))
        p = tri[idx, 0] * (1 - r1)[:, None] + tri[idx, 1] * (r1 * (1 - r2))[:, None] + tri[idx, 2] * (r1 * r2)[:, None]
        g = np.floor((np.vstack([p, v]) - lo) / vox).astype(int)
        g = g[np.all((g >= 0) & (g < shape), axis=1)]
        grid[g[:, 0], g[:, 1], g[:, 2]] = True
    N = 40
    kk = np.arange(N) + .5
    phi = np.arccos(1 - kk / N); th = np.pi * (1 + 5 ** .5) * kk
    dirs = np.c_[np.cos(th) * np.sin(phi), np.sin(th) * np.sin(phi), np.cos(phi)]
    steps = np.r_[np.linspace(.03, .1, 4), np.linspace(.13, .3, 6)]
    res = []
    for v, f in meshes:
        n = np.nan_to_num(vnormals(v, f))
        a = np.where(np.abs(n[:, 0:1]) < .9, np.array([[1, 0, 0]]), np.array([[0, 1, 0]]))
        t1 = np.cross(n, a); t1 /= np.linalg.norm(t1, axis=1, keepdims=True) + 1e-9
        t2 = np.cross(n, t1)
        def side(sg):
            occ = np.zeros(len(v)); ws = 0
            nn = n * sg
            for d in dirs:
                dw = t1 * d[0] + t2 * d[1] + nn * d[2]
                hit = np.zeros(len(v), bool)
                st = v + nn * vox * 3
                for s in steps:
                    g = np.floor((st + dw * s - lo) / vox).astype(int)
                    ok = np.all((g >= 0) & (g < shape), axis=1)
                    h = np.zeros(len(v), bool); h[ok] = grid[g[ok, 0], g[ok, 1], g[ok, 2]]
                    hit |= h
                occ += hit * d[2]; ws += d[2]
            return 1 - occ / ws
        res.append(np.maximum(side(1), side(-1)))
    return res

def neighbors(nv, f):
    import scipy.sparse as sp
    i = np.r_[f[:, 0], f[:, 1], f[:, 2], f[:, 1], f[:, 2], f[:, 0]]
    j = np.r_[f[:, 1], f[:, 2], f[:, 0], f[:, 0], f[:, 1], f[:, 2]]
    A = sp.coo_matrix((np.ones(len(i)), (i, j)), shape=(nv, nv)).tocsr()
    A.data[:] = 1
    return A

def clean_colors(c, f, strong):
    """o bake erra alguns vertices (sai preto): preenche com os vizinhos, suaviza e tira o excesso de contraste"""
    A = neighbors(len(c), f)
    lum = c.mean(1)
    med = np.median(lum[lum > 1e-3]) if (lum > 1e-3).any() else .1
    bad = lum < med * .18
    c = c.copy()
    for _ in range(12):
        if not bad.any(): break
        good = (~bad).astype(float)
        s = A @ (c * good[:, None]); k = A @ good
        fill = bad & (k > 0)
        c[fill] = s[fill] / k[fill, None]
        bad = bad & ~fill
    if bad.any():
        c[bad] = np.median(c[~bad], axis=0) if (~bad).any() else .1
    deg = np.asarray(A.sum(1)).ravel() + 1e-9
    for _ in range(2 if strong else 1):
        c = .5 * c + .5 * (A @ c) / deg[:, None]
    if strong:
        lum = c.mean(1, keepdims=True) + 1e-6
        m = np.median(lum)
        c = c / lum * (m * (lum / m) ** .5)
    return c

def to_roblox(v):
    # Blender (x, y, z) com frente em -Y  ->  Roblox (-x, z, y) com frente em -Z
    return np.c_[-v[:, 0], v[:, 2], v[:, 1]] * ESCALA

def build(passo):
    names = [n for n in D if not n.startswith('_')]
    meshes = [(np.array(D[n][passo]['v']), np.array(D[n][passo]['f'], int)) for n in names]
    aos = ao_bake(meshes)
    groups = {}   # (parte, tipo) -> listas
    for n, (v, f), ao in zip(names, meshes, aos):
        tipo, alvo = MAT[n]
        c = np.clip(np.array(D[n][passo]['c']), 0, 1)
        if tipo != 'Olho':
            c = clean_colors(c, f, strong=tipo in ('Pano', 'Pele'))
        if alvo is not None:
            cur = c.mean(0) + 1e-6
            g = lin(alvo) / cur
            c = c * (.75 * g + .25 * g.mean())
        elif tipo == 'Esmalte':
            c = c * 2.2
        if tipo == 'Olho':
            shade = np.ones(len(v))
        else:
            shade = .42 + .58 * np.clip(ao, 0, 1) ** 1.1
        c = srgb(c) * shade[:, None]
        parts = part_of(n, v)
        # cada triangulo vai para a parte da maioria dos seus vertices
        fp = parts[f]
        tri_part = np.where(fp[:, 1] == fp[:, 2], fp[:, 1], fp[:, 0])
        for pn in np.unique(tri_part):
            ff = f[tri_part == pn]
            used = np.unique(ff)
            remap = -np.ones(len(v), int); remap[used] = np.arange(len(used))
            key = (pn, tipo)
            gr = groups.setdefault(key, {'v': [], 'c': [], 'f': [], 'n': 0})
            gr['f'].append(remap[ff] + gr['n'])
            gr['v'].append(v[used]); gr['c'].append(c[used]); gr['n'] += len(used)
    out = {}
    for key, gr in groups.items():
        out[key] = (to_roblox(np.vstack(gr['v'])), np.vstack(gr['c']), np.vstack(gr['f']))
    return out

def encode(v, c, f):
    q = np.round(v * 2000).astype(int)
    assert np.abs(q).max() < 32767, np.abs(q).max()
    assert len(v) < 65535
    b = struct.pack('<HH', len(v), len(f))
    col = np.round(np.clip(c, 0, 1) * 255).astype(int)
    b += b''.join(struct.pack('<hhhBBB', *q[i], *col[i]) for i in range(len(v)))
    b += np.asarray(f, '<u2').tobytes()
    return base64.b64encode(b).decode()

if __name__ == '__main__':
    import pickle
    res = {}
    for passo in ('1', '2'):
        res[passo] = build(passo)
        tot = sum(len(x[2]) for x in res[passo].values())
        print('passo', passo, 'grupos', len(res[passo]), 'triangulos', tot)
    pickle.dump(res, open(os.path.join(HERE, 'mumia_partes.pkl'), 'wb'))
    blobs = []
    for passo in ('1', '2'):
        for (pn, tipo), (v, c, f) in sorted(res[passo].items()):
            blobs.append(f'{passo}/{pn}/{tipo}/' + encode(v, c, f))
    data = ';'.join(blobs)
    open(os.path.join(HERE, 'mumia_dados.txt'), 'w').write(data)
    joints = {k: [round(float(x), 4) for x in to_roblox(v[None])[0]] for k, v in J.items()}
    luz = D['_luz_olhos']
    joints['olhos'] = [round(float(x), 4) for x in to_roblox(np.array(luz['pos'])[None])[0]]
    json.dump(joints, open(os.path.join(HERE, 'mumia_juntas.json'), 'w'), indent=1)
    print('dados', len(data), 'caracteres;', joints)
