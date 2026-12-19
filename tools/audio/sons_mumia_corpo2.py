"""Mumia_Corpo v2: passos de verdade no piso de madeira, arrasto sem "papel aluminio", corte realista.
Mantem Vento1-3 e Raspar do v1. Uso: python sons_mumia_corpo2.py pasta_saida"""
import numpy as np, json, sys
from sons_husband import SR, lp, hp, bp, reverb
import sons_mumia as v1  # tools/audio/sons_mumia.py

T = lambda d: int(d * SR)

def modal(n, modes, r):
    """banco de ressonancias amortecidas (piso de tabua, corpo, lamina)"""
    t = np.arange(n) / SR
    y = np.zeros(n)
    for f, dec, a in modes:
        f = f * r.uniform(.96, 1.04)
        y += a * np.sin(2 * np.pi * f * t + r.uniform(0, 6.28)) * np.exp(-t * dec)
    return y

def pulse(n, at, width, amp):
    """forca de impacto (meio seno) em 'at' segundos"""
    x = np.zeros(n)
    i, w = T(at), max(2, T(width))
    x[i:i + w] += amp * np.sin(np.linspace(0, np.pi, w))
    return x

def fim(y, rt=.55, wet=.16, seed=1, peak=.6):
    y = np.r_[y, np.zeros(T(.35))]
    y = reverb(y, rt, wet, seed=seed, bright=2800)
    y = hp(y, 38)
    y = y / (np.max(np.abs(y)) + 1e-9) * peak
    idx = np.nonzero(np.abs(y) > peak * .002)[0]
    y = y[:idx[-1] + T(.04)]
    f = min(len(y), T(.12))
    y[-f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    y[:T(.002)] *= np.linspace(0, 1, T(.002))
    return y

def passo(seed, forte=1.0):
    """pisada pesada no assoalho: calcanhar bate, sola assenta, as tabuas ressoam"""
    r = np.random.default_rng(seed)
    n = T(.5)
    t = np.arange(n) / SR
    toe = r.uniform(.055, .085)
    force = pulse(n, 0, .0016, 1.0) + pulse(n, toe, .0035, .5)
    # tabuas e vigas do piso (graves longos, medios curtos)
    floor = [(82, 48, .45), (128, 52, .6), (186, 60, .75), (257, 72, .8), (348, 88, .75), (472, 108, .6),
             (640, 135, .45), (880, 170, .3), (1220, 230, .18), (1760, 310, .1), (2550, 420, .05)]
    ir = modal(T(.4), floor, r)
    body = hp(np.convolve(force, ir)[:n], 70)
    # contato do pe enfaixado: estalo abafado, sem agudo de sapato
    slap = lp(r.standard_normal(n), 2600) * (np.exp(-t * 160) + .4 * np.exp(-np.maximum(t - toe, 0) * 90) * (t >= toe))
    # rangido curto da tabua em algumas pisadas
    creak = np.zeros(n)
    if r.random() < .5:
        L = T(r.uniform(.08, .14)); s = T(toe + .01)
        tt = np.arange(L) / SR
        f0 = r.uniform(380, 520)
        saw = np.sign(np.sin(2 * np.pi * np.cumsum(f0 * (1 + .25 * tt / tt[-1]) * (1 + .03 * r.standard_normal(L))) / SR))
        creak[s:s + L] = bp(saw, 300, 1800) * np.sin(np.pi * tt / tt[-1]) * .05
    y = body * 1.0 + slap * .45 * np.max(np.abs(body)) + creak * np.max(np.abs(body))
    y = lp(y, 5000)
    return fim(y, .55, .17, seed=seed, peak=.62 * forte)

def arrasto(seed, dur=.8):
    """pe enfaixado escorregando no assoalho: atrito grave e macio, sem chiado"""
    r = np.random.default_rng(seed)
    n = T(dur)
    u = np.linspace(0, 1, n)
    env = np.clip(u / .12, 0, 1) ** 1.5 * np.clip((1 - u) / .35, 0, 1) ** 1.2 * (1 - .35 * u)
    # prende-solta do atrito: modulacao lenta e irregular (nao graos)
    k = int(dur * 38)
    stick = np.interp(np.arange(n), np.linspace(0, n - 1, k), r.uniform(.55, 1.0, k))
    stick = lp(stick, 60)
    x = r.standard_normal(n)
    rub = bp(x, 110, 700, 2) * 1.0 + bp(x, 700, 1600, 2) * .22
    rub = lp(rub, 1800, 4)
    linen = lp(bp(r.standard_normal(n), 500, 2200), 2400, 4) * .08 * v1.wander(n, 3, .3, seed)
    y = (rub * stick + linen) * env
    # o peso passando para o pe que arrasta: baque leve no fim
    t = np.arange(n) / SR
    tl = T(dur * .78)
    thump = np.zeros(n)
    thump[tl:] = (np.sin(2 * np.pi * 75 * t[:n - tl]) * np.exp(-t[:n - tl] * 35))[:n - tl]
    y = y + thump * .35 * np.max(np.abs(y))
    return fim(y, .5, .12, seed=seed, peak=.32)

def corte(seed):
    """lamina pegando: chegada do ar, pancada carnuda, tecido e pele abrindo, metal vibrando baixo"""
    r = np.random.default_rng(seed)
    n = T(.75)
    t = np.arange(n) / SR
    at = .045
    a = T(at)
    ta = np.maximum(t - at, 0)
    on = (t >= at).astype(float)
    # 1. ar chegando (cauda do golpe)
    swoosh = bp(r.standard_normal(n), 400, 2500) * np.clip(t / at, 0, 1) ** 2 * (t < at) * .5
    # 2. pancada no corpo: grave seco e curto
    punch = modal(n, [(78, 26, 1.0), (126, 34, .7), (190, 48, .45), (310, 70, .3)], r)
    punch = np.r_[np.zeros(a), punch[:n - a]] * np.minimum(1, ta / .002)
    thick = lp(r.standard_normal(n), 900) * np.exp(-ta * 45) * on * .6
    # 3. carne: estalo umido curto com formante descendo
    sq = np.zeros(n)
    L = T(.11)
    tt = np.arange(L) / SR
    xs = r.standard_normal(L)
    for c0, c1, g in [(1600, 650, 1.0), (2900, 1500, .5)]:
        blk = 128
        for s in range(0, L, blk):
            c = c1 + (c0 - c1) * np.exp(-s / L * 4)
            seg = bp(xs[max(0, s - 256):s + blk], c * .75, c * 1.3, 2)[-len(range(s, min(L, s + blk))):]
            sq[a + s:a + s + len(seg)] += seg * g
    sq[a:a + L] *= np.exp(-tt * 28)
    # 4. tecido/pele rasgando: chiado curto e liso, que corre rapido
    tear = np.zeros(n)
    L2 = T(.16)
    t2 = np.arange(L2) / SR
    tr = bp(r.standard_normal(L2), 1800, 6500) * (np.clip(t2 / .006, 0, 1) * np.exp(-t2 * 26))
    tr *= 1 + .5 * np.sin(2 * np.pi * 70 * t2) * np.exp(-t2 * 20)
    tear[a + T(.008):a + T(.008) + L2] = tr
    # 5. lamina vibrando de leve depois do impacto
    ring = modal(n, [(2470, 9, 1), (3690, 12, .6), (5150, 16, .35)], r)
    ring = np.r_[np.zeros(a), ring[:n - a]] * .045
    pk = lambda z: z / (np.max(np.abs(z)) + 1e-9)
    y = swoosh * .35 + pk(punch) * 1.0 + pk(thick) * .35 + pk(sq) * .55 + pk(tear) * .38 + ring
    return fim(y, .5, .14, seed=seed, peak=.95)

if __name__ == '__main__':
    import soundfile as sf
    out = sys.argv[1]
    corpo, mc = v1.pack([('Passo1', passo(111)), ('Passo2', passo(112)), ('Passo3', passo(113)),
                         ('Arrasto1', arrasto(121)), ('Arrasto2', arrasto(122, .9)), ('Arrasto3', arrasto(123, .72)),
                         ('Vento1', v1.vento(31)), ('Vento2', v1.vento(32, .38)), ('Vento3', v1.vento(33, .46)),
                         ('Corte1', corte(151)), ('Corte2', corte(152)), ('Raspar', v1.raspar(41))], .35)
    sf.write(f'{out}/Mumia_Corpo_v2.wav', corpo, SR)
    with sf.SoundFile(f'{out}/Mumia_Corpo_v2.ogg', 'w', SR, 1, format='OGG', subtype='VORBIS') as fo:
        for i in range(0, len(corpo), 8192):
            fo.write(corpo[i:i + 8192])
    json.dump(mc, open(f'{out}/mapa_corpo_v2.json', 'w'), indent=1)
    print(json.dumps(mc))
