"""Risadas v3 do Husband: mesmo timbre da v2 (grave, rasgado), mais humano.
- ritmo e altura irregulares (ninguem ri como metronomo)
- voz soprada: ruido de ar sincronizado com a vibracao das cordas vocais
- puxadas de ar audiveis entre as frases e no fim (o 'hhhk' de quem ri sem folego)
- estalo de boca/saliva antes do riso longo
- final arrastado em fry que some devagar, cauda de eco inteira e fade longo (nada de corte seco)
Tudo sintetizado, sem amostras de terceiros."""
import numpy as np, json, sys
from scipy.ndimage import uniform_filter1d
import sons_husband as sons
from sons_husband import SR, VOG, lp, hp, bp, reverb, formant_filter, glottal

R = np.random.default_rng(31)

def track(sylls, total, breaths=()):
    n = int(total * SR)
    f0 = np.zeros(n); amp = np.zeros(n); asp = np.zeros(n)
    rough = np.zeros(n); fry = np.zeros(n)
    ft = np.zeros((n, 5, 2))
    for k in range(5): ft[:, k] = VOG['h'][k]
    for s in sylls:
        h0 = int(s['t'] * SR); hd = int(s.get('hdur', .05) * SR)
        v0 = h0 + hd; vd = int(s['dur'] * SR)
        v1 = min(n, v0 + vd)
        if hd > 0:
            e = np.sin(np.linspace(0, np.pi, hd)) ** .6
            asp[h0:h0 + hd] += e * s.get('hamp', .5) * s['amp']
        seg = np.linspace(0, 1, v1 - v0)
        # altura: sobe um pouco no ataque e cai (como 'HA' de verdade), com desvio aleatorio
        bend = 1 + .05 * np.exp(-seg * 9)
        f0[v0:v1] = (s['f0a'] + (s['f0b'] - s['f0a']) * seg ** .8) * bend
        ev = np.minimum(1, seg / .07) * np.clip((1 - seg) / .5, 0, 1) ** 1.2
        amp[v0:v1] = np.maximum(amp[v0:v1], ev * s['amp'])
        asp[v0:v1] += ev * s['amp'] * s.get('breath', .35)
        rough[v0:v1] = s.get('rough', .5)
        fr = s.get('fry', .1)
        fry[v0:v1] = fr + (1 - fr) * np.clip((seg - .65) / .35, 0, 1) * s.get('fryend', .7)
        vg = VOG[s['vog']]
        dev = 1 + R.normal(0, .04, 5)   # cada silaba com a boca num jeito um pouco diferente
        for k in range(5):
            ft[h0:v1, k, 0] = vg[k][0] * dev[k]
            ft[h0:v1, k, 1] = vg[k][1]
    for k in range(5):
        for j in range(2):
            ft[:, k, j] = uniform_filter1d(ft[:, k, j], int(.025 * SR))
    amp = uniform_filter1d(amp, int(.006 * SR))
    f0 = np.where(f0 > 0, uniform_filter1d(f0, int(.008 * SR)), 0)
    tt = np.arange(n) / SR
    # tremor lento e irregular
    wob = np.cumsum(R.normal(0, 1, n // 2000 + 2))
    wob = np.interp(tt, np.linspace(0, tt[-1] if n else 1, len(wob)), wob - wob.mean())
    f0 = f0 * (1 + .012 * np.sin(2 * np.pi * 5.0 * tt) + .006 * wob / (np.abs(wob).max() + 1e-9))
    src = glottal(f0, rough, fry)
    # ruido de ar sincronizado com a glote: o ar 'bate' a cada pulso
    puls = uniform_filter1d(np.abs(src), int(.0015 * SR))
    puls = puls / (puls.max() + 1e-9)
    noise = R.standard_normal(n)
    air = noise * asp * (.10 + .35 * puls)
    y = formant_filter(src * amp + air, ft)
    y = y + .35 * lp(y, 300)
    # puxadas de ar (inspiracao): ruido com ressonancia subindo, sem voz
    for b in breaths:
        t0, dur, a = b
        i0 = int(t0 * SR); m = int(dur * SR)
        if i0 + m > n: m = n - i0
        if m <= 0: continue
        x = R.standard_normal(m)
        e = np.sin(np.linspace(0, np.pi, m)) ** 1.6 * np.linspace(.5, 1, m)
        # garganta apertada: duas bandas que sobem
        f1 = np.linspace(900, 1500, m); f2 = np.linspace(2200, 3000, m)
        g1 = bp(x, 700, 1700, 2); g2 = bp(x, 1900, 3400, 2)
        w = (g1 * (1 + .5 * np.sin(np.cumsum(f1) / SR * .5)) + .7 * g2) * e
        w = lp(w, 3800, 2)
        y[i0:i0 + m] += w / (np.std(w) + 1e-9) * a * np.std(y[np.abs(y) > 1e-6]) * .42
    return y

def smack(dur=.12):
    """estalo de boca/saliva"""
    m = int(dur * SR)
    y = np.zeros(m)
    for k, (t, a) in enumerate([(.005, 1), (.035, .55), (.07, .35)]):
        i = int(t * SR); L = int(.006 * SR)
        y[i:i + L] += R.standard_normal(L) * np.exp(-np.arange(L) / (L * .25)) * a
    return bp(y, 1200, 6000, 2)

def finish(y, rt=1.25, wet=.3, seed=2, tail=1.6, peak=.9):
    y = np.r_[y, np.zeros(int(tail * SR))]
    y = reverb(y, rt, wet, seed=seed)
    y = hp(y, 45)
    y = np.tanh(y / (np.max(np.abs(y)) + 1e-9) * 1.2)
    y = y / (np.max(np.abs(y)) + 1e-9) * peak
    # fim: some devagar (fade de 0.6 s ate o zero)
    thr = np.max(np.abs(y)) * .0015
    idx = np.nonzero(np.abs(y) > thr)[0]
    y = y[:idx[-1] + int(.05 * SR)]
    f = min(len(y), int(.6 * SR))
    y[-f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    y[:int(.004 * SR)] *= np.linspace(0, 1, int(.004 * SR))
    return y

def jitter(x, p):
    return x * (1 + R.uniform(-p, p))

def laugh_long():
    S, B = [], []
    t = .16
    S.append(dict(t=t, dur=.2, f0a=116, f0b=95, vog='e', hdur=.13, amp=.5, rough=.55, fry=.3, hamp=.9, breath=.45)); t += .8
    gaps = [.31, .27, .25, .24, .21, .2, .21, .22, .25, .31]
    f0s = [124, 121, 116, 114, 109, 106, 100, 96, 89, 82]
    vog = ['e', 'e', 'a', 'a', 'a', 'a', 'a', 'o', 'o', 'u']
    for i, g in enumerate(gaps):
        g = jitter(g, .14)
        S.append(dict(t=t, dur=g * jitter(.42, .1), f0a=jitter(f0s[i] + 6, .03), f0b=jitter(f0s[i] - 8, .03), vog=vog[i],
                      hdur=g * .22, amp=jitter(.8 + .2 * np.sin(i / 3), .12), rough=.55 + .03 * i, fry=.12 + .04 * i,
                      hamp=.75, breath=.38))
        t += g
        if i == 5:   # perde o ar no meio e puxa
            B.append((t + .02, .34, .55)); t += .42
    t += .22
    S.append(dict(t=t, dur=.6, f0a=80, f0b=60, vog='u', hdur=.28, amp=.45, rough=.8, fry=.6, hamp=1.0, breath=.6, fryend=1)); t += .95
    B.append((t, .55, .75)); t += .6
    y = track(S, t + .4, B)
    y[:len(smack())] += smack() * np.std(y[y != 0]) * 1.5
    return finish(y, 1.25, .3, 2)

def laugh_chuckle():
    S, B = [], []
    t = .05
    S.append(dict(t=t, dur=.16, f0a=100, f0b=91, vog='m', hdur=.08, amp=.6, rough=.5, fry=.3, hamp=1.0, breath=.6)); t += .44
    for i, (g, f) in enumerate([(.19, 98), (.18, 94), (.19, 90), (.21, 85), (.27, 78)]):
        g = jitter(g, .15)
        S.append(dict(t=t, dur=g * .45, f0a=jitter(f + 4, .03), f0b=f - 7, vog='m' if i < 3 else 'u', hdur=g * .22,
                      amp=jitter(.85, .12), rough=.6, fry=.25 + .08 * i, hamp=.9, breath=.55))
        t += g
    S.append(dict(t=t + .1, dur=.55, f0a=74, f0b=56, vog='u', hdur=.22, amp=.35, rough=.85, fry=.7, hamp=1.0, breath=.7, fryend=1))
    t += .85
    B.append((t, .4, .45)); t += .45
    y = track(S, t + .3, B)
    return finish(y, .9, .22, 3)

def laugh_wheeze():
    S, B = [], []
    t = .05
    for i in range(7):
        g = .16 + .03 * R.random()
        S.append(dict(t=t, dur=g * .4, f0a=jitter(135 - 6 * i, .03), f0b=118 - 6 * i, vog='a' if i % 3 else 'e', hdur=g * .32,
                      amp=jitter(.7, .15), rough=.7, fry=.2, hamp=1.2, breath=.85))
        t += g
    B.append((t + .05, .3, .6)); t += .42
    S.append(dict(t=t, dur=.3, f0a=96, f0b=84, vog='e', hdur=.12, amp=.7, rough=.65, fry=.3, hamp=1.0, breath=.6)); t += .5
    S.append(dict(t=t, dur=.65, f0a=88, f0b=58, vog='a', hdur=.18, amp=.8, rough=.75, fry=.4, fryend=1, hamp=.9, breath=.55))
    t += 1.0
    B.append((t, .5, .7)); t += .55
    y = track(S, t + .3, B)
    return finish(y, 1.2, .28, 4)

def pack(items, gap=.7):
    parts, mapa, pos = [], {}, 0.0
    for name, y in items:
        mapa[name] = [round(pos, 3), round(len(y) / SR, 3)]
        parts.append(y); parts.append(np.zeros(int(gap * SR)))
        pos += len(y) / SR + gap
    return np.concatenate(parts), mapa

if __name__ == '__main__':
    out = sys.argv[1]
    a, ma = pack([('RisoLongo', laugh_long()), ('RisoContido', laugh_chuckle()), ('RisoArfado', laugh_wheeze())])
    import soundfile as sf
    sf.write(out + '/Husband_Voz2.ogg', a, SR, format='OGG', subtype='VORBIS')
    sf.write(out + '/Husband_Voz2.wav', a, SR)
    json.dump(ma, open(out + '/mapa_voz2.json', 'w'), indent=1)
    print(json.dumps(ma))
