"""Sintese dos sons do Husband: risadas (voz masculina grave) e corpo (passos, respiracao, ferrolho, tiro).
Tudo gerado do zero, sem amostras de terceiros."""
import numpy as np, json, sys
from scipy.signal import lfilter, butter, sosfilt, fftconvolve
import soundfile as sf

SR = 44100
rng = np.random.default_rng(7)

def env_adsr(n, a, d, s, r, sr=SR):
    a, d, r = int(a * sr), int(d * sr), int(r * sr)
    e = np.ones(n) * s
    if a: e[:a] = np.linspace(0, 1, a)
    if d: e[a:a + d] = np.linspace(1, s, len(e[a:a + d]))
    if r: e[-r:] *= np.linspace(1, 0, r)
    return e

def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], 'band', fs=SR, output='sos'), x)
def lp(x, f, order=2):
    return sosfilt(butter(order, f, 'low', fs=SR, output='sos'), x)
def hp(x, f, order=2):
    return sosfilt(butter(order, f, 'high', fs=SR, output='sos'), x)

def reverb(x, rt60=1.1, wet=.25, pre=.012, bright=3500, seed=1):
    r = np.random.default_rng(seed)
    n = int(rt60 * SR * 1.2)
    t = np.arange(n) / SR
    ir = r.standard_normal(n) * np.exp(-6.9 * t / rt60)
    ir = lp(ir, bright)
    # reflexoes iniciais de corredor de madeira
    for dly, g in [(.009, .5), (.017, .35), (.026, .3), (.041, .22), (.057, .15)]:
        ir[int(dly * SR)] += g * r.choice([-1, 1]) * 4
    ir = np.r_[np.zeros(int(pre * SR)), ir]
    ir /= np.sqrt(np.sum(ir ** 2))
    y = fftconvolve(x, ir)[:len(x) + len(ir) - 1]
    out = np.zeros(len(y)); out[:len(x)] += x * (1 - wet)
    out += y * wet * 1.6
    return out

# ---------------------------------------------------------------- voz
# formantes masculinos (Hz, banda)
VOG = {
    'a': [(700, 90), (1150, 110), (2500, 160), (3300, 250), (3900, 300)],
    'e': [(500, 80), (1550, 120), (2450, 150), (3300, 250), (3900, 300)],
    'o': [(480, 80), (820, 100), (2400, 150), (3200, 250), (3800, 300)],
    'u': [(320, 70), (700, 90), (2350, 150), (3200, 250), (3800, 300)],
    'm': [(260, 60), (1050, 200), (2200, 250), (3200, 300), (3800, 350)],
    'h': [(650, 180), (1200, 200), (2500, 260), (3300, 300), (3900, 350)],
}

def resonator_coefs(f, bw):
    r = np.exp(-np.pi * bw / SR)
    c = -r * r
    b = 2 * r * np.cos(2 * np.pi * f / SR)
    a0 = 1 - b - c
    return [a0], [1, -b, -c]

def formant_filter(src, ftrack, block=256):
    """ftrack: array (n, 5, 2) com frequencia e banda por amostra; filtro em cascata por blocos."""
    y = src.copy()
    n = len(src)
    for k in range(5):
        out = np.zeros(n)
        zi = np.zeros(2)
        for s in range(0, n, block):
            f, bw = ftrack[min(s + block // 2, n - 1), k]
            bb, aa = resonator_coefs(f, bw)
            seg, zi = lfilter(bb, aa, y[s:s + block], zi=zi * 1.0) if True else None
            out[s:s + block] = seg
        y = out
    return y

def glottal(f0, rough, fry, sr=SR):
    """Trem de pulsos glotais (Rosenberg) com jitter, shimmer, dobra de periodo (rouco) e fry."""
    n = len(f0)
    out = np.zeros(n)
    t = 0.0
    k = 0
    i = 0
    while i < n:
        f = f0[i]
        if f <= 0:
            i += 64; continue
        jit = 1 + rng.normal(0, .018 + .05 * fry[i])
        T0 = max(sr / (f * jit), 30)
        # dobra de periodo: um pulso forte, um fraco e atrasado (voz rasgada)
        if k % 2 == 1:
            amp = 1 - .55 * rough[i]
            T0 *= 1 + .12 * rough[i]
        else:
            amp = 1.0
        amp *= 1 + rng.normal(0, .06)
        if fry[i] > .2 and rng.random() < fry[i] * .6:
            T0 *= 1.8 + rng.random()  # pulsos esparsos do fry
        L = int(T0)
        tp, tn = int(L * .42), int(L * .16)
        pulse = np.zeros(L)
        x1 = np.arange(tp) / max(tp, 1)
        pulse[:tp] = .5 * (1 - np.cos(np.pi * x1))
        x2 = np.arange(tn) / max(tn, 1)
        pulse[tp:tp + tn] = np.cos(np.pi * x2 / 2)
        d = np.diff(np.r_[0, pulse])  # derivada do fluxo
        end = min(n, i + L)
        out[i:end] += amp * d[:end - i] * (L * .3)
        i += L
        k += 1
    return out

def syllable_track(sylls, total, base_vowel='a'):
    """sylls: lista de dicts com t, dur, f0a, f0b, vog, hdur, amp, rough, fry."""
    n = int(total * SR)
    f0 = np.zeros(n); amp = np.zeros(n); asp = np.zeros(n)
    rough = np.zeros(n); fry = np.zeros(n)
    ft = np.zeros((n, 5, 2))
    for k in range(5): ft[:, k] = VOG['h'][k]
    for s in sylls:
        h0 = int(s['t'] * SR); hd = int(s.get('hdur', .05) * SR)
        v0 = h0 + hd; vd = int(s['dur'] * SR)
        v1 = min(n, v0 + vd)
        # aspiracao do 'h'
        if hd > 0:
            e = np.sin(np.linspace(0, np.pi, hd)) ** .7
            asp[h0:h0 + hd] += e * s.get('hamp', .5) * s['amp']
        seg = np.linspace(0, 1, v1 - v0)
        f0[v0:v1] = s['f0a'] + (s['f0b'] - s['f0a']) * seg ** .8
        ev = np.minimum(1, seg / .1) * np.clip((1 - seg) / .45, 0, 1) ** 1.3
        amp[v0:v1] = np.maximum(amp[v0:v1], ev * s['amp'])
        asp[v0:v1] += ev * s['amp'] * s.get('breath', .25)
        rough[v0:v1] = s.get('rough', .5)
        fr = s.get('fry', .1)
        fry[v0:v1] = fr + (1 - fr) * np.clip((seg - .7) / .3, 0, 1) * s.get('fryend', .6)
        vg = VOG[s['vog']]
        for k in range(5):
            ft[h0:v1, k] = vg[k]
    # suaviza formantes
    from scipy.ndimage import uniform_filter1d
    for k in range(5):
        for j in range(2):
            ft[:, k, j] = uniform_filter1d(ft[:, k, j], int(.03 * SR))
    amp = uniform_filter1d(amp, int(.008 * SR))
    f0 = np.where(f0 > 0, uniform_filter1d(f0, int(.01 * SR)), 0)
    # vibrato lento e tremulo
    tt = np.arange(n) / SR
    f0 = f0 * (1 + .012 * np.sin(2 * np.pi * 5.2 * tt))
    src = glottal(f0, rough, fry) * amp
    noise = rng.standard_normal(n)
    # ruido de respiracao modulado pelo ciclo glotal fica mais natural na voz rasgada
    src = src * 1.0 + noise * asp * .05
    y = formant_filter(src, ft)
    # nasal + peito: reforco grave
    y = y + .35 * lp(y, 300)
    return y

def master(y, peak=.9):
    y = hp(y, 45)
    y = np.tanh(y / (np.max(np.abs(y)) + 1e-9) * 1.25)
    return y / (np.max(np.abs(y)) + 1e-9) * peak

def laugh_long():
    """'heh... heh heh heh hah-hah-hah... hhhh' lento, descendo, grave e rasgado."""
    S = []
    t = .05
    S.append(dict(t=t, dur=.22, f0a=118, f0b=96, vog='e', hdur=.11, amp=.55, rough=.55, fry=.3, hamp=.8)); t += .85
    gaps = [.3, .27, .25, .23, .21, .2, .2, .21, .24, .3]
    f0s = [124, 120, 116, 113, 110, 106, 101, 96, 90, 82]
    vog = ['e', 'e', 'a', 'a', 'a', 'a', 'a', 'o', 'o', 'u']
    for i, g in enumerate(gaps):
        S.append(dict(t=t, dur=g * .42, f0a=f0s[i] + 6, f0b=f0s[i] - 8, vog=vog[i], hdur=g * .2, amp=.8 + .2 * np.sin(i / 3),
                      rough=.55 + .03 * i, fry=.12 + .04 * i, hamp=.65, breath=.3))
        t += g
    t += .2
    S.append(dict(t=t, dur=.55, f0a=80, f0b=62, vog='u', hdur=.25, amp=.45, rough=.8, fry=.6, hamp=.9, breath=.5))
    y = syllable_track(S, t + 1.0)
    return master(reverb(y, 1.25, .3, seed=2))

def laugh_chuckle():
    """riso contido, boca quase fechada: 'hm-hm-hm-hmm' bem grave, perto do ouvido."""
    S = []
    t = .04
    S.append(dict(t=t, dur=.16, f0a=100, f0b=92, vog='m', hdur=.06, amp=.6, rough=.5, fry=.3, hamp=.9, breath=.5)); t += .42
    for i, (g, f) in enumerate([(.19, 98), (.18, 94), (.18, 90), (.2, 85), (.26, 78)]):
        S.append(dict(t=t, dur=g * .45, f0a=f + 4, f0b=f - 7, vog='m' if i < 3 else 'u', hdur=g * .2, amp=.85, rough=.6, fry=.25 + .08 * i, hamp=.8, breath=.45))
        t += g
    S.append(dict(t=t + .1, dur=.5, f0a=74, f0b=58, vog='u', hdur=.2, amp=.35, rough=.85, fry=.7, hamp=.9, breath=.6))
    y = syllable_track(S, t + .9)
    return master(reverb(y, .9, .2, seed=3))

def laugh_wheeze():
    """riso arfado e quebrado, como alguem que se diverte com a caca."""
    S = []
    t = .05
    for i in range(7):
        g = .16 + .02 * rng.random()
        S.append(dict(t=t, dur=g * .4, f0a=135 - 6 * i, f0b=118 - 6 * i, vog='a' if i % 3 else 'e', hdur=g * .3, amp=.7, rough=.7, fry=.2, hamp=1.1, breath=.7))
        t += g
    t += .35
    S.append(dict(t=t, dur=.3, f0a=96, f0b=84, vog='e', hdur=.12, amp=.7, rough=.65, fry=.3, hamp=.9, breath=.5)); t += .5
    S.append(dict(t=t, dur=.6, f0a=88, f0b=60, vog='a', hdur=.18, amp=.8, rough=.75, fry=.4, fryend=1, hamp=.8, breath=.45))
    y = syllable_track(S, t + 1.0)
    return master(reverb(y, 1.2, .28, seed=4))

# ---------------------------------------------------------------- corpo
def creak(dur, f0=420, seed=0):
    r = np.random.default_rng(seed)
    n = int(dur * SR)
    out = np.zeros(n)
    t = 0
    rate = f0 * (.7 + .3 * r.random())
    while t < n:
        rate *= np.exp(r.normal(0, .06))
        rate = np.clip(rate, 120, 900)
        out[int(t)] += r.uniform(.4, 1)
        t += SR / rate
    env = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    out *= env
    y = sum(g * bp(out, f * .92, f * 1.08, 2) for f, g in [(380, 1), (870, .7), (1650, .45), (2900, .2)])
    return y

def step(seed, heavy=1.0, creaky=0.0):
    r = np.random.default_rng(seed)
    n = int(.62 * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    # calcanhar: baque grave da bota no assoalho
    f = 78 + 20 * r.random()
    thump = np.sin(2 * np.pi * f * t * (1 - .25 * t)) * np.exp(-t / .045)
    y += thump * .9 * heavy
    nb = r.standard_normal(n) * np.exp(-t / .018)
    y += lp(nb, 900) * .55 * heavy
    # couro e sola raspando
    y += bp(r.standard_normal(n), 1800, 5200) * np.exp(-t / .03) * .06
    # ponta do pe pousando depois (pisada cautelosa, calcanhar-ponta)
    d = int((.085 + .05 * r.random()) * SR)
    toe = np.zeros(n)
    tt = t[:n - d]
    toe[d:] = lp(r.standard_normal(n - d), 1400) * np.exp(-tt / .022) * .35 + np.sin(2 * np.pi * (f * 1.3) * tt) * np.exp(-tt / .03) * .35
    y += toe * heavy
    # madeira do piso ressoando
    body = bp(y, 150, 600) * .6
    y += body
    if creaky > 0:
        c = creak(.28 + .18 * r.random(), 300 + 300 * r.random(), seed + 100)
        st = int(.05 * SR)
        y[st:st + len(c)] += c / (np.max(np.abs(c)) + 1e-9) * .22 * creaky
    y = reverb(y, .55, .12, seed=seed + 10)[:n]
    y *= np.minimum(1, (n - np.arange(n)) / (.08 * SR))
    return y / (np.max(np.abs(y)) + 1e-9) * .9

def sniff():
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    noise = rng.standard_normal(n)
    for st, du, g in [(.05, .14, 1), (.26, .12, .9), (.45, .18, 1)]:
        e = np.zeros(n); a = int(st * SR); b = int((st + du) * SR)
        e[a:b] = np.sin(np.linspace(0, np.pi, b - a)) ** .6 * g
        y += bp(noise, 1400, 5200) * e
    # expiracao lenta pela boca (grave)
    a = int(.85 * SR); b = int(1.5 * SR)
    e = np.zeros(n); e[a:b] = np.sin(np.linspace(0, np.pi, b - a)) ** 1.2 * .5
    y += bp(noise, 300, 1500) * e
    y = reverb(y, .7, .18, seed=21)[:n]
    return y / np.max(np.abs(y)) * .7

def metal_click(n, t0, f_modes, decay, g, seed):
    r = np.random.default_rng(seed)
    t = np.arange(n) / SR
    y = np.zeros(n); a = int(t0 * SR)
    tt = t[:n - a]
    for f in f_modes:
        y[a:] += np.sin(2 * np.pi * f * (1 + r.normal(0, .01)) * tt + r.random() * 6) * np.exp(-tt / decay) * r.uniform(.4, 1)
    y[a:a + 60] += r.standard_normal(60) * 2
    return y * g

def bolt():
    n = int(.9 * SR)
    y = metal_click(n, .02, [2300, 3700, 5100, 7400], .018, .8, 31)
    y += bp(rng.standard_normal(n), 2000, 6000) * np.r_[np.zeros(int(.05 * SR)), np.exp(-np.arange(n - int(.05 * SR)) / SR / .06)] * .25
    y += metal_click(n, .24, [1900, 3100, 4600, 6900], .025, 1.0, 32)
    y += metal_click(n, .27, [140, 260], .05, .4, 33)
    y = reverb(y, .8, .2, seed=34)[:n]
    return y / np.max(np.abs(y)) * .85

def shot():
    n = int(2.2 * SR)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    crack = noise * np.exp(-t / .006)
    blast = lp(noise, 2500) * np.exp(-t / .05)
    boom = np.sin(2 * np.pi * 55 * t * (1 - .3 * t)) * np.exp(-t / .16)
    y = crack * .9 + blast * 1.2 + boom * 1.4
    y = np.tanh(y * 2.2)
    y = reverb(y, 1.6, .45, bright=2500, seed=41)[:n]
    y *= np.minimum(1, (n - np.arange(n)) / (.3 * SR))
    return y / np.max(np.abs(y)) * .95

def pack(items, gap=.25):
    """Junta os sons num arquivo so e devolve o mapa {nome: [inicio, duracao]}."""
    parts, mapa, pos = [], {}, 0.0
    for name, y in items:
        # corta silencio do fim
        thr = np.max(np.abs(y)) * .003
        idx = np.nonzero(np.abs(y) > thr)[0]
        y = y[:idx[-1] + int(.02 * SR)] if len(idx) else y
        fade = min(len(y), int(.02 * SR)); y[-fade:] *= np.linspace(1, 0, fade)
        mapa[name] = [round(pos, 3), round(len(y) / SR, 3)]
        parts.append(y); parts.append(np.zeros(int(gap * SR)))
        pos += len(y) / SR + gap
    return np.concatenate(parts), mapa

if __name__ == '__main__':
    out = sys.argv[1]
    vozes = [('RisoLongo', laugh_long()), ('RisoContido', laugh_chuckle()), ('RisoArfado', laugh_wheeze())]
    corpo = [('Passo1', step(1)), ('Passo2', step(2, .9)), ('Passo3', step(3, 1, .9)), ('Passo4', step(4, .85)),
             ('Passo5', step(5, 1, .6)), ('Passo6', step(6, .95)), ('Fungada', sniff()), ('Ferrolho', bolt()), ('Tiro', shot())]
    a, ma = pack(vozes)
    b, mb = pack(corpo, .15)
    sf.write(out + '/Husband_Voz.ogg', a, SR, format='OGG', subtype='VORBIS')
    sf.write(out + '/Husband_Corpo.ogg', b, SR, format='OGG', subtype='VORBIS')
    sf.write(out + '/Husband_Voz.wav', a, SR)
    sf.write(out + '/Husband_Corpo.wav', b, SR)
    json.dump({'Voz': ma, 'Corpo': mb}, open(out + '/mapa.json', 'w'), indent=1)
    print(json.dumps({'Voz': ma, 'Corpo': mb}))
