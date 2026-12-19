"""Sons da Mumia, sintetizados do zero (sem amostras de terceiros).
Voz:   Grito (quando te nota), Grito2 (variacao), Gemido1/Gemido2 (rondando), Rosnado (antes do golpe)
Corpo: Passo1-3 (pe enfaixado), Arrasto1-3 (pe se arrastando), Vento1-3 (facao cortando o ar),
       Corte1-2 (facao pegando na pele), Raspar (ponta do facao raspando no chao)"""
import numpy as np, json, sys
from scipy.ndimage import uniform_filter1d
from scipy.signal import fftconvolve
from sons_husband import SR, lp, hp, bp, reverb, formant_filter, glottal

R = np.random.default_rng(77)
T = lambda d: int(d * SR)

# formantes de um trato seco e estreito (mais agudo que o do Husband)
F = {
    'a': [(820, 120), (1300, 140), (2750, 200), (3600, 300), (4300, 350)],
    'o': [(560, 110), (900, 120), (2600, 200), (3500, 300), (4200, 350)],
    'u': [(380, 90), (800, 110), (2500, 200), (3400, 300), (4100, 350)],
    'e': [(600, 110), (1900, 150), (2700, 200), (3600, 300), (4300, 350)],
    'h': [(700, 260), (1400, 280), (2700, 320), (3600, 360), (4300, 400)],
}

def contour(points, n):
    """points: [(t, valor)] -> curva suave com n amostras"""
    t = np.arange(n) / SR
    ts, vs = zip(*points)
    y = np.interp(t, ts, vs)
    return uniform_filter1d(y, T(.03))

def vowel_track(points, n):
    ft = np.zeros((n, 5, 2))
    t = np.arange(n) / SR
    for k in range(5):
        for j in range(2):
            ts = [p[0] for p in points]
            vs = [F[p[1]][k][j] for p in points]
            ft[:, k, j] = np.interp(t, ts, vs)
    for k in range(5):
        for j in range(2):
            ft[:, k, j] = uniform_filter1d(ft[:, k, j], T(.05))
    return ft

def wander(n, rate, depth, seed):
    r = np.random.default_rng(seed)
    k = max(2, int(n / SR * rate))
    w = np.interp(np.arange(n), np.linspace(0, n - 1, k), r.normal(0, 1, k))
    return 1 + depth * uniform_filter1d(w, T(.04)) / 1.0

def finish(y, rt=1.5, wet=.32, seed=5, tail=1.4, peak=.92, drive=1.4):
    y = np.r_[y, np.zeros(T(tail))]
    y = reverb(y, rt, wet, seed=seed)
    y = hp(y, 50)
    y = np.tanh(y / (np.max(np.abs(y)) + 1e-9) * drive)
    y = y / (np.max(np.abs(y)) + 1e-9) * peak
    thr = np.max(np.abs(y)) * .0015
    idx = np.nonzero(np.abs(y) > thr)[0]
    y = y[:idx[-1] + T(.05)]
    f = min(len(y), T(.5))
    y[-f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    y[:T(.004)] *= np.linspace(0, 1, T(.004))
    return y

def voice(dur, f0pts, amppts, vowels, rough=.9, fry_end=.8, breath=.9, rattle=.5, seed=1, sub=.35, bright=0.0, crackle=1.5):
    n = T(dur)
    f0 = contour(f0pts, n) * wander(n, 9, .035, seed)
    f0 *= 1 + .03 * np.sin(2 * np.pi * 6.3 * np.arange(n) / SR + R.random() * 6)
    amp = contour(amppts, n)
    tt = np.linspace(0, 1, n)
    rgh = np.full(n, rough)
    fry = np.clip((tt - .7) / .3, 0, 1) * fry_end + .12
    src = glottal(f0, rgh, fry)
    # sub-harmonico: a garganta seca vibra junto, meio tom abaixo da metade
    src2 = glottal(f0 * .5 * 1.03, rgh, fry)
    src = src + sub * src2
    noise = R.standard_normal(n)
    puls = uniform_filter1d(np.abs(src), T(.0015)); puls /= puls.max() + 1e-9
    air = noise * (.25 + .6 * puls) * breath
    # chocalho da garganta: ar passando por pele ressecada (modulacao 28-40 Hz)
    rat = 1 + rattle * np.sign(np.sin(2 * np.pi * np.cumsum(30 + 10 * wander(n, 3, .5, seed + 3)) / SR))
    exc = (src + air) * amp * rat
    ft = vowel_track(vowels, n)
    y = formant_filter(exc, ft)
    # poeira/estalo de cordas secas
    crack = np.zeros(n)
    for _ in range(int(dur * 18)):
        i = R.integers(0, n - 200)
        crack[i:i + 60] += R.standard_normal(60) * np.exp(-np.arange(60) / 12) * R.uniform(.3, 1)
    if bright > 0:
        # grito: a garganta aberta joga energia para 1-4 kHz (o que fura o ouvido)
        y = y + bright * bp(y, 1100, 4200, 2) + .6 * bright * bp(noise * amp * (.3 + .7 * puls), 1800, 3800, 2) * np.std(y) * 3
    y = y + bp(crack, 1500, 6000) * np.std(y) * crackle * amp
    return y

def grito(seed=1, alt=0):
    if alt == 0:
        y = voice(2.4,
                  [(0, 150), (.12, 230), (.38, 430), (.8, 470), (1.15, 440), (1.4, 300), (1.9, 210), (2.4, 120)],
                  [(0, 0), (.06, .5), (.3, 1), (1.2, .95), (1.55, .7), (2.1, .35), (2.4, 0)],
                  [(0, 'h'), (.1, 'e'), (.35, 'a'), (1.2, 'a'), (1.6, 'o'), (2.4, 'u')], seed=seed, bright=3.0, crackle=.6)
    else:
        y = voice(1.9,
                  [(0, 200), (.1, 380), (.45, 520), (.7, 500), (.95, 330), (1.3, 240), (1.9, 140)],
                  [(0, 0), (.05, .8), (.25, 1), (.85, .9), (1.2, .55), (1.9, 0)],
                  [(0, 'h'), (.08, 'a'), (.9, 'a'), (1.3, 'o'), (1.9, 'u')], seed=seed, rough=.95, rattle=.6, bright=3.4, crackle=.6)
    return finish(y, 1.6, .34, seed=seed + 10)

def gemido(seed=3, alt=0):
    d = 2.8 if alt == 0 else 3.3
    y = voice(d,
              [(0, 95), (.6, 118), (1.4, 105), (2.2, 86), (d, 70)],
              [(0, 0), (.4, .6), (1.2, .75), (2.0, .5), (d, 0)],
              [(0, 'h'), (.4, 'u'), (1.4, 'o'), (2.2, 'u'), (d, 'u')], rough=.75, breath=1.3, rattle=.7,
              fry_end=1.0, seed=seed, sub=.5, crackle=.8)
    return finish(y, 1.4, .3, seed=seed + 20, drive=1.2, peak=.8)

def rosnado(seed=9):
    y = voice(.9, [(0, 110), (.3, 150), (.9, 95)], [(0, 0), (.1, .9), (.6, .8), (.9, 0)],
              [(0, 'h'), (.1, 'e'), (.9, 'a')], rough=1.0, breath=1.0, rattle=.8, seed=seed, sub=.6, bright=1.2, crackle=.7)
    return finish(y, 1.0, .22, seed=seed + 30, drive=1.6)

# ---------------------------------------------------------------- corpo
def passo(seed):
    r = np.random.default_rng(seed)
    n = T(.45)
    t = np.arange(n) / SR
    # pe enfaixado: baque abafado + pano
    thump = np.sin(2 * np.pi * (70 + 30 * np.exp(-t * 30)) * t) * np.exp(-t * 28)
    cloth = bp(r.standard_normal(n), 400, 3000) * np.exp(-t * 14) * .35
    grit = bp(r.standard_normal(n) * (r.random(n) < .02), 2500, 8000) * np.exp(-t * 9) * .8
    y = thump + cloth + grit
    return finish(y, .6, .12, seed=seed, tail=.3, peak=.75, drive=1.1)

def arrasto(seed, dur=.75):
    r = np.random.default_rng(seed)
    n = T(dur)
    t = np.linspace(0, 1, n)
    env = np.sin(np.pi * t) ** .7 * (1 - .4 * t)
    # atrito granulado no chao: ruido com graos irregulares
    grains = r.standard_normal(n) * (1 + 2.5 * (r.random(n) < .04))
    scrape = bp(grains, 300, 2600) * env
    rustle = bp(r.standard_normal(n), 1800, 7000) * env * .25 * wander(n, 20, .6, seed)
    low = lp(r.standard_normal(n), 220) * env * 1.5
    y = scrape + rustle + low
    return finish(y, .7, .14, seed=seed, tail=.3, peak=.62, drive=1.1)

def vento(seed, dur=.42):
    r = np.random.default_rng(seed)
    n = T(dur)
    t = np.linspace(0, 1, n)
    env = np.exp(-((t - .45) / .17) ** 2)
    x = r.standard_normal(n)
    # banda que sobe e desce (a lamina passando perto do ouvido)
    out = np.zeros(n)
    blk = 256
    for s in range(0, n, blk):
        c = 500 + 2600 * np.exp(-((s / n - .45) / .2) ** 2)
        out[s:s + blk] = bp(x[max(0, s - 512):s + blk], c * .7, c * 1.35, 2)[-len(out[s:s + blk]):]
    whoosh = out * env
    # assobio fino da lamina
    ph = np.cumsum(1900 + 900 * np.exp(-((t - .45) / .15) ** 2)) / SR
    whistle = np.sin(2 * np.pi * ph) * env ** 2 * .12
    y = whoosh + whistle + lp(x, 180) * env * .6
    return finish(y, .5, .1, seed=seed, tail=.2, peak=.85, drive=1.0)

def corte(seed):
    r = np.random.default_rng(seed)
    n = T(.7)
    t = np.arange(n) / SR
    # contato da lamina: estalo agudo
    hit = bp(r.standard_normal(n), 2500, 9000) * np.exp(-t * 90) * 1.4
    # rasgo: ruido que corta rapido, como tecido/pele abrindo
    tear_env = np.clip(t / .01, 0, 1) * np.exp(-t * 11)
    tear = bp(r.standard_normal(n) * (1 + 3 * (r.random(n) < .03)), 700, 4500) * tear_env
    # umido: borbulhas graves irregulares
    wet = np.zeros(n)
    for _ in range(14):
        i = r.integers(T(.02), T(.35)); L = T(r.uniform(.008, .025)); f = r.uniform(180, 520)
        tt = np.arange(L) / SR
        wet[i:i + L] += np.sin(2 * np.pi * f * tt * (1 + 4 * tt)) * np.exp(-tt * 120) * r.uniform(.4, 1)
    # baque do golpe no corpo
    thud = np.sin(2 * np.pi * (95 + 60 * np.exp(-t * 40)) * t) * np.exp(-t * 22) * .9
    y = hit + tear * .9 + wet * .7 + thud
    return finish(y, .7, .12, seed=seed, tail=.25, peak=.95, drive=1.3)

def raspar(seed=41, dur=1.6):
    r = np.random.default_rng(seed)
    n = T(dur)
    t = np.linspace(0, 1, n)
    env = np.clip(t / .08, 0, 1) * np.clip((1 - t) / .25, 0, 1) * wander(n, 6, .35, seed)
    x = r.standard_normal(n) * (1 + 3 * (r.random(n) < .05))
    noise = bp(x, 1200, 6500) * env
    # metal vibrando: modos de uma lamina comprida
    ring = np.zeros(n)
    for f, a in [(1830, 1), (2710, .6), (4120, .4), (5530, .25)]:
        ph = np.cumsum(f * (1 + .004 * np.sin(2 * np.pi * 3 * np.arange(n) / SR))) / SR
        ring += np.sin(2 * np.pi * ph) * a
    ring *= env * .07 * (1 + .8 * bp(r.standard_normal(n), 10, 40))
    y = noise + ring
    return finish(y, .9, .16, seed=seed, tail=.3, peak=.55, drive=1.1)

def pack(items, gap=.6):
    parts, mapa, pos = [], {}, 0.0
    for name, y in items:
        mapa[name] = [round(pos, 3), round(len(y) / SR, 3)]
        parts.append(y); parts.append(np.zeros(T(gap)))
        pos += len(y) / SR + gap
    return np.concatenate(parts), mapa

if __name__ == '__main__':
    import soundfile as sf
    out = sys.argv[1]
    voz, mv = pack([('Grito', grito(1, 0)), ('Grito2', grito(2, 1)), ('Gemido1', gemido(3, 0)),
                    ('Gemido2', gemido(4, 1)), ('Rosnado', rosnado(9))])
    corpo, mc = pack([('Passo1', passo(11)), ('Passo2', passo(12)), ('Passo3', passo(13)),
                      ('Arrasto1', arrasto(21)), ('Arrasto2', arrasto(22, .85)), ('Arrasto3', arrasto(23, .65)),
                      ('Vento1', vento(31)), ('Vento2', vento(32, .38)), ('Vento3', vento(33, .46)),
                      ('Corte1', corte(51)), ('Corte2', corte(52)), ('Raspar', raspar(41))], .35)
    for nome, y in (('Mumia_Voz', voz), ('Mumia_Corpo', corpo)):
        sf.write(f'{out}/{nome}.wav', y, SR)
        with sf.SoundFile(f'{out}/{nome}.ogg', 'w', SR, 1, format='OGG', subtype='VORBIS') as fo:
            for i in range(0, len(y), 8192):
                fo.write(y[i:i + 8192])
    json.dump({'Voz': mv, 'Corpo': mc}, open(f'{out}/mapa_mumia.json', 'w'), indent=1)
    print(json.dumps({'Voz': mv, 'Corpo': mc}))
