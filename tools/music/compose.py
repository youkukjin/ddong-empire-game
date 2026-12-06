#!/usr/bin/env python3
"""똥제국의 위기 배경음 만들기 (직접 작곡 + 합성, 저작권 있는 곡 없음).

2026-12-01 테스터: "배경음악을 더 웅장하게, 너무 평화로워" → 오케스트라처럼 웅장한 곡으로 바꿨어요.
현악기(바이올린·첼로), 금관(트럼펫·호른), 합창, 팀파니, 큰북, 작은북, 심벌, 종을 전부 코드로 합성해요.
끝과 처음이 이어지게(끝의 울림을 처음에 겹쳐) 반복 재생이 끊기지 않아요.

실행: python3 tools/music/compose.py            → assets/music/*.ogg 만들기
      python3 tools/music/compose.py --wav DIR  → 들어 보기용 wav도 DIR에
필요: numpy, ffmpeg(libvorbis)
"""
import os
import subprocess
import sys
import numpy as np

SR = 32000
RNG = np.random.default_rng(7)
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "music"))

MODES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "harm": [0, 2, 3, 5, 7, 8, 11],     # 화성 단음계: 긴장감 (이끔음)
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "mixo": [0, 2, 4, 5, 7, 9, 10],
}


def hz(m):
    return 440.0 * 2.0 ** ((np.asarray(m, dtype=float) - 69.0) / 12.0)


# ------------------------------------------------------------------ 악기

def env_adsr(n, a, d, s, r, sr=SR):
    """n 샘플 길이 (울림 r 포함)."""
    t = np.arange(n) / sr
    hold = max(n / sr - r, 1e-3)
    e = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-4)))
    rel = np.clip((t - hold) / max(r, 1e-4), 0, 1)
    e = e * (1 - rel) ** 2
    return e


def additive(f, n, amps, vib=0.0, vib_rate=5.2, vib_delay=0.25, detune=0.0, scoop=0.0, bright=None):
    """배음 합성 (띠 제한이라 지글거림 없음). amps: 배음 크기 목록. bright: 배음마다 시간 곡선."""
    t = np.arange(n) / SR
    vd = np.clip((t - vib_delay) / 0.3, 0, 1)
    fm = 1 + vib * vd * np.sin(2 * np.pi * vib_rate * t + RNG.uniform(0, 6)) + detune
    if scoop:
        fm = fm * (1 - scoop * np.exp(-t / 0.04))
    phase = 2 * np.pi * np.cumsum(f * fm) / SR
    out = np.zeros(n)
    nyq = SR / 2 * 0.9
    for k, a in enumerate(amps, start=1):
        if f * k > nyq or a == 0:
            break
        h = a * np.sin(k * phase + RNG.uniform(0, 6))
        if bright is not None:
            h *= bright ** (0.35 * (k - 1))
        out += h
    return out


def saw_amps(nh, tilt=1.0):
    return [1.0 / k ** tilt for k in range(1, nh + 1)]


def formant_amps(f, nh, formants):
    a = []
    for k in range(1, nh + 1):
        fk = f * k
        g = 0.0
        for fc, bw, gain in formants:
            g += gain / (1 + ((fk - fc) / bw) ** 2)
        a.append(g / k ** 0.6)
    return a


def strings(f, dur, vol=1.0, attack=0.35, release=0.6, tilt=1.25):
    """현악기 합주: 살짝씩 다른 음 3개를 겹쳐 넓게."""
    n = int((dur + release) * SR)
    e = env_adsr(n, attack, 0.6, 0.85, release)
    nh = int(min(28, 4200 / f))
    L = np.zeros(n)
    R = np.zeros(n)
    for i, d in enumerate([-0.004, 0.0, 0.0045]):
        x = additive(f, n, saw_amps(nh, tilt), vib=0.004, vib_rate=5.0 + i * 0.4, detune=d)
        pan = [0.25, 0.5, 0.75][i]
        L += x * (1 - pan)
        R += x * pan
    return np.stack([L, R]) * e * vol * 0.22


def stacc(f, dur, vol=1.0):
    """짧게 끊는 현악기 (두근두근 반복음)."""
    n = int((dur + 0.08) * SR)
    t = np.arange(n) / SR
    e = np.minimum(t / 0.006, 1) * np.exp(-t / max(dur * 0.55, 0.03))
    nh = int(min(24, 5000 / f))
    x = additive(f, n, saw_amps(nh, 1.1)) + 0.6 * additive(f * 1.003, n, saw_amps(nh, 1.1))
    return np.stack([x, x]) * e * vol * 0.16


def brass(f, dur, vol=1.0, horn=False):
    """금관: 세게 불수록 밝아지는 소리 (트럼펫 / 호른)."""
    rel = 0.18 if not horn else 0.3
    n = int((dur + rel) * SR)
    a = 0.045 if not horn else 0.09
    e = env_adsr(n, a, 0.25, 0.72, rel)
    nh = int(min(30 if not horn else 14, 6000 / f))
    tilt = 0.9 if not horn else 1.6
    bright = np.clip(e * 1.15, 0.05, 1)
    x = additive(f, n, saw_amps(nh, tilt), vib=0.005, vib_delay=0.35, scoop=0.03, bright=bright)
    x2 = additive(f * 1.004, n, saw_amps(nh, tilt), vib=0.004, vib_delay=0.4, scoop=0.03, bright=bright)
    return np.stack([x * 0.62 + x2 * 0.38, x * 0.38 + x2 * 0.62]) * e * vol * 0.27


def choir(f, dur, vol=1.0, vowel="a"):
    """합창 '아-' / '오-' (목소리 울림 모양을 흉내)."""
    fm = {"a": [(750, 120, 1.0), (1150, 140, 0.55), (2700, 250, 0.2)],
          "o": [(450, 100, 1.0), (850, 120, 0.5), (2600, 250, 0.12)]}[vowel]
    rel = 0.7
    n = int((dur + rel) * SR)
    e = env_adsr(n, 0.4, 0.8, 0.9, rel)
    nh = int(min(40, 5000 / f))
    L = np.zeros(n)
    R = np.zeros(n)
    for i, d in enumerate([-0.006, -0.002, 0.003, 0.007]):
        x = additive(f, n, formant_amps(f, nh, fm), vib=0.008, vib_rate=4.6 + i * 0.35, detune=d)
        pan = 0.2 + i * 0.2
        L += x * (1 - pan)
        R += x * pan
    return np.stack([L, R]) * e * vol * 0.11


def bell(f, dur, vol=1.0):
    """종·글로켄슈필: 반짝반짝 (아이들 게임이라 귀엽게)."""
    n = int((dur + 1.5) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for r, a, d in [(1, 1.0, 1.1), (2.76, 0.35, 0.4), (5.4, 0.15, 0.18), (4.0, 0.1, 0.3)]:
        if f * r < SR / 2 * 0.9:
            x += a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / d)
    x *= np.minimum(t / 0.002, 1)
    return np.stack([x * 0.8, x]) * vol * 0.18


def bass_str(f, dur, vol=1.0):
    """첼로·콘트라베이스 (낮게 받쳐 줌)."""
    n = int((dur + 0.25) * SR)
    e = env_adsr(n, 0.03, 0.3, 0.7, 0.25)
    nh = int(min(30, 3000 / f))
    x = additive(f, n, saw_amps(nh, 1.05)) + 0.7 * additive(f * 1.004, n, saw_amps(nh, 1.05))
    return np.stack([x, x]) * e * vol * 0.11


def _noise(n):
    return RNG.uniform(-1, 1, n)


def _shape(x, lo, hi):
    """잡음을 lo~hi Hz만 남기기 (FFT)."""
    X = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.ones_like(fr)
    if lo:
        g *= 1 / (1 + (lo / np.maximum(fr, 1)) ** 4)
    if hi:
        g *= 1 / (1 + (fr / hi) ** 4)
    return np.fft.irfft(X * g, len(x))


def timpani(f, vol=1.0):
    n = int(1.8 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for r, a, d in [(1, 1.0, 0.7), (1.5, 0.5, 0.45), (1.98, 0.3, 0.35), (2.44, 0.15, 0.25)]:
        x += a * np.sin(2 * np.pi * f * r * t * (1 + 0.02 * np.exp(-t / 0.05))) * np.exp(-t / d)
    x += _shape(_noise(n), 60, 900) * np.exp(-t / 0.03) * 0.8
    x *= np.minimum(t / 0.002, 1)
    return np.stack([x, x * 0.9]) * vol * 0.26


def taiko(vol=1.0):
    """큰북 쿵! (무섭지 않게 둥글게)."""
    n = int(1.2 * SR)
    t = np.arange(n) / SR
    f = 52 + 60 * np.exp(-t / 0.04)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.32)
    x += _shape(_noise(n), 40, 400) * np.exp(-t / 0.06) * 0.9
    x *= np.minimum(t / 0.001, 1)
    return np.stack([x, x]) * vol * 0.32


def snare(vol=1.0):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    x = _shape(_noise(n), 900, 7000) * np.exp(-t / 0.07)
    x += np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.03) * 0.6
    return np.stack([x * 0.9, x]) * vol * 0.22


def crash(vol=1.0, dur=2.8):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = _shape(_noise(n), 3500, 12000) * np.exp(-t / 0.9) * np.minimum(t / 0.003, 1)
    y = _shape(_noise(n), 3500, 12000) * np.exp(-t / 0.9) * np.minimum(t / 0.003, 1)
    return np.stack([x, y]) * vol * 0.16


def swell(dur, vol=1.0):
    """심벌 쓸어 올리기 (다음 부분 직전에 쉬이익)."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = _shape(_noise(n), 2500, 11000) * (t / dur) ** 2.5
    y = _shape(_noise(n), 2500, 11000) * (t / dur) ** 2.5
    return np.stack([x, y]) * vol * 0.12


# ------------------------------------------------------------------ 악보

class Song:
    def __init__(self, bpm, root, mode, bars, beats=4):
        self.prog = []
        self.bpm = bpm * BPM_SCALE
        self.root = root
        self.scale = MODES[mode]
        self.step = 60.0 / self.bpm / 4.0           # 16분음표
        self.bars = bars
        self.beats = beats
        self.bar_len = self.step * beats * 4
        self.length = self.bar_len * bars
        tail = 4.0
        self.buf = np.zeros((2, int((self.length + tail) * SR) + 1))

    def deg(self, d, octave=0):
        """음계 몇 번째 음 → MIDI (0이 으뜸음)."""
        o, i = divmod(d, 7)
        return self.root + self.scale[i] + 12 * (o + octave)

    def put(self, sig, t, gain=1.0):
        i = int(t * SR)
        n = min(sig.shape[1], self.buf.shape[1] - i)
        if n > 0:
            self.buf[:, i:i + n] += sig[:, :n] * gain

    def t(self, bar, step16=0):
        return bar * self.bar_len + step16 * self.step

    def render(self, wet=0.28, target_rms=0.14):
        dry = self.buf
        out = dry + reverb(dry) * wet
        L = int(self.length * SR)
        loop = out[:, :L].copy()
        tail = out[:, L:]
        loop[:, :tail.shape[1]] += tail[:, :L]      # 끝 울림을 처음에 겹쳐서 이음새 없이
        return master(loop, target_rms)


def reverb(x, sec=2.2):
    """큰 홀 울림 (잡음으로 만든 울림 모양을 곱해요)."""
    n = int(sec * SR)
    t = np.arange(n) / SR
    out = np.zeros_like(x)
    for ch in range(2):
        ir = _noise(n) * np.exp(-t / (sec / 6.5))
        ir = _shape(ir, 120, 6000)
        ir[: int(0.02 * SR)] = 0
        ir /= np.sqrt(np.sum(ir ** 2))
        m = x.shape[1] + n
        size = 1 << (m - 1).bit_length()
        y = np.fft.irfft(np.fft.rfft(x[ch], size) * np.fft.rfft(ir, size), size)
        out[ch] = y[: x.shape[1]]
    return out


def master(x, target_rms):
    # 폰 스피커는 아주 낮은 소리를 못 내서 50Hz 아래는 덜고, 멜로디(1~3kHz)는 살짝 또렷하게
    X = np.fft.rfft(x, axis=1)
    fr = np.fft.rfftfreq(x.shape[1], 1 / SR)
    g = 1 / (1 + (50 / np.maximum(fr, 1)) ** 4)
    g *= 1 + 0.5 * np.exp(-((np.log2(np.maximum(fr, 1) / 1800)) ** 2) / 0.8)
    x = np.fft.irfft(X * g, x.shape[1], axis=1)
    x = x - x.mean(axis=1, keepdims=True)
    rms = np.sqrt(np.mean(x ** 2))
    x = x * (target_rms / max(rms, 1e-9))
    return np.tanh(x * 1.1) / np.tanh(1.1) * 0.95


def parse_line(s):
    """'5:4 5:2 6:2 -:4 1\':8' → [(음계, 길이16), ...]. -는 쉼, '는 한 옥타브 위, ,는 아래, #/b는 반음."""
    out = []
    for tok in s.split():
        d, ln = tok.split(":")
        ln = int(ln)
        if d == "-":
            out.append((None, ln))
            continue
        acc = d.count("#") - d.count("b")
        octv = d.count("'") - d.count(",")
        num = int(d.strip("#b',"))
        out.append(((num - 1) + 7 * octv, ln, acc))
    return out


def melody(song, lines, inst, octave=1, vol=1.0, start_bar=0, double=None):
    """lines: 마디마다 문자열. inst(f, dur, vol)."""
    for b, line in enumerate(lines):
        pos = 0
        for item in parse_line(line):
            if item[0] is None:
                pos += item[1]
                continue
            d, ln, acc = item
            m = song.deg(d, octave) + acc
            dur = ln * song.step
            t = song.t(start_bar + b, pos)
            song.put(inst(hz(m), dur * 0.97, vol), t)
            if double:
                song.put(double(hz(m + 12), dur * 0.97, vol * 0.5), t)
            pos += ln


def chord_tones(song, c, octave=0, spread=(0, 2, 4)):
    return [song.deg(c + k, octave) for k in spread]


def pattern_hits(p):
    return [i for i, ch in enumerate(p) if ch != "."]


# ------------------------------------------------------------------ 반주 틀

def arrange(song, prog, *, pad=True, pad_oct=0, choir_bars=(), bass_pat="x.......x.......", bass_kind="sus",
            ost=None, ost_vol=1.0, stabs=None, timp="x.......x.......", taiko_pat="", snare_pat="",
            crash_bars=(0,), swell_bars=(), bells=None, pad_vol=1.0, timp_vol=1.0, horn_pad=False,
            choir_vol=1.0, vowel="a"):
    """prog: 마디마다 화음 (음계 번호 0=I). 반주를 깔아요."""
    S = song.beats * 4
    song.prog = list(prog)
    for b, c in enumerate(prog):
        t0 = song.t(b)
        if pad:
            for m in chord_tones(song, c, pad_oct):
                song.put(strings(hz(m), song.bar_len * 0.98, 0.55 * pad_vol), t0)
            song.put(strings(hz(song.deg(c, pad_oct + 1)), song.bar_len * 0.98, 0.3 * pad_vol), t0)
        if horn_pad:
            for m in chord_tones(song, c, pad_oct, (0, 4)):
                song.put(brass(hz(m), song.bar_len * 0.95, 0.35, horn=True), t0)
        if b in choir_bars:
            for m in chord_tones(song, c, pad_oct + 1, (0, 2, 4)):
                song.put(choir(hz(m), song.bar_len * 0.98, 0.8 * choir_vol, vowel), t0)
        # 낮은 현
        hits = pattern_hits(bass_pat)
        for j, i in enumerate(hits):
            nxt = hits[j + 1] if j + 1 < len(hits) else S
            ln = (nxt - i) * song.step
            m = song.deg(c, -2) if bass_pat[i] == "x" else song.deg(c + 4, -2)
            if bass_kind == "sus":
                song.put(bass_str(hz(m), ln * 0.95, 0.9), song.t(b, i))
            else:
                song.put(bass_str(hz(m), min(ln, song.step * 1.6), 1.0), song.t(b, i))
            song.put(bass_str(hz(m + 12), ln * 0.6, 0.35), song.t(b, i))
        # 두근두근 반복 현 (화음 음을 돌아가며)
        if ost:
            tones = chord_tones(song, c, 0, (0, 2, 4, 2)) if ost.get("arp") else [song.deg(c, 0)] * 4
            for i in pattern_hits(ost["p"]):
                m = tones[i % len(tones)] + 12 * ost.get("oct", 0)
                song.put(stacc(hz(m), song.step * 0.9, ost_vol), song.t(b, i))
                if ost.get("oct5"):
                    song.put(stacc(hz(m + 7), song.step * 0.9, ost_vol * 0.5), song.t(b, i))
        # 금관 화음 찌르기 (빰! 빠밤!)
        if stabs:
            for i in pattern_hits(stabs):
                ln = song.step * (3 if stabs[i] == "X" else 1.5)
                for m in chord_tones(song, c, 0, (0, 2, 4, 7)):
                    song.put(brass(hz(m), ln, 0.42), song.t(b, i))
        # 팀파니 (으뜸음과 5음)
        for i in pattern_hits(timp):
            f = hz(song.deg(c, -2) + (12 if song.deg(c, -2) < 41 else 0))
            if timp[i] == "r":     # 굴리기
                for k in range(4):
                    song.put(timpani(f, 0.35 * timp_vol * (0.6 + k * 0.15)), song.t(b, i) + k * song.step / 4)
            else:
                song.put(timpani(f, timp_vol * (1.0 if timp[i] == "X" else 0.7)), song.t(b, i))
        for i in pattern_hits(taiko_pat):
            song.put(taiko(1.0 if taiko_pat[i] == "X" else 0.65), song.t(b, i))
        for i in pattern_hits(snare_pat):
            song.put(snare(1.0 if snare_pat[i] == "X" else 0.45), song.t(b, i))
        if b in crash_bars:
            song.put(crash(1.0), t0)
        if b in swell_bars:
            song.put(swell(song.bar_len * 0.5, 1.0), t0 + song.bar_len * 0.5)
        if bells and b in bells:
            for k, m in enumerate(chord_tones(song, c, 2, (0, 2, 4, 7))):
                song.put(bell(hz(m), 0.3, 0.5), song.t(b, k * 4))


# ------------------------------------------------------------------ 긴장감 (2026-12-06)
# 서바이버 판 곡에만: 템포를 올리고, 낮은 현 16분 반복(오스티나토) + 4마디마다 고조(쉬이익·북 굴리기)
# + 뒤쪽 마디에 높은 현 떨림을 얹어요. 처음 화면·이야기 곡은 그대로예요.
BPM_SCALE = 1.0
# 곡 이름: (템포 배율, 긴장 세기 0~1)
TENSION = {
    "happy": (1.06, 0.45), "forest": (1.06, 0.5), "icecave": (1.12, 0.55), "volcano": (1.07, 0.7),
    "lair": (1.12, 0.75), "nest": (1.06, 0.85), "altar": (1.10, 0.6), "cloud": (1.08, 0.55),
    "space": (1.10, 0.6), "shadow": (1.06, 0.9), "raid": (1.10, 0.95), "boss": (1.08, 0.9),
    "demon": (1.08, 1.0), "dragon": (1.05, 1.0),
}


def add_tension(s, lv):
    n = len(s.prog)
    for b, c in enumerate(s.prog):
        late = b >= n // 2
        root = s.deg(c, -2)
        # 낮은 현 16분 반복: 뒤쪽 마디일수록 빽빽하게
        pat = "x.xxx.xxx.xxx.xx" if not late else "xxxxxxxxxxxxxxxx"
        if lv >= 0.5:
            for i in pattern_hits(pat):
                acc = 1.0 if i % 4 == 0 else 0.6
                s.put(bass_str(hz(root), s.step * 0.8, 0.5 * lv * acc), s.t(b, i))
        # 4마디 단위 고조: 마지막 마디에 쉬이익 + 팀파니 굴리기
        if b % 4 == 3:
            s.put(swell(s.bar_len * 0.9, 0.5 + lv), s.t(b) + s.bar_len * 0.1)
            for k in range(8):
                s.put(timpani(hz(root + 12), 0.25 * lv * (0.5 + k * 0.12)), s.t(b, 8) + k * s.step)
        # 뒤쪽 마디: 높은 현 떨림 (불안하게 높은 음 두근두근)
        if late and lv >= 0.55:
            hi = s.deg(c, 1)
            for i in range(0, 16, 2):
                s.put(stacc(hz(hi + 12), s.step * 1.2, 0.35 * lv), s.t(b, i))
        # 마디 첫머리 불길한 반음 긁기 (보스급)
        if lv >= 0.85 and b % 2 == 0:
            s.put(stacc(hz(s.deg(c, 1) + 1), s.step * 3, 0.5 * lv), s.t(b))
        # 마지막 4마디는 크게 몰아치기
        if b >= n - 4:
            s.put(taiko(0.6 * lv), s.t(b, 0))
            s.put(taiko(0.5 * lv), s.t(b, 8))
    return s


# ------------------------------------------------------------------ 곡들
# 모두 직접 쓴 멜로디예요. 숫자는 계이름 (1=도 … 7=시), 뒤 숫자는 길이 (4 = 한 박).

def t_title():
    """처음 화면·메뉴: 영웅이 나오는 팡파르 (빠밤 빠-밤!)."""
    s = Song(104, 46, "major", 16)     # 시b 장조
    prog = [0, 0, 3, 4, 5, 3, 4, 4, 0, 5, 3, 4, 0, 3, 4, 0]
    arrange(s, prog, bass_pat="x.....x.x.......", ost={"p": "x.xxx.xxx.xxx.xx", "arp": True}, ost_vol=0.8,
            timp="X.......x.....r.", snare_pat="....x.......x.xx" * 1, crash_bars=(0, 8), swell_bars=(7, 15),
            choir_bars=range(8, 16), bells=(0, 4, 8, 12))
    A = ["1:2 1:1 1:1 5:8 -:4", "4:2 3:2 2:2 1:2 5:8", "6:4 4:2 6:2 1':6 6:2", "5:12 -:4",
         "3:2 3:1 3:1 6:8 5:2 3:2", "4:4 6:4 1':4 4':4", "3':4 2':2 1':2 7:4 2':4", "1':4 7:4 5:8"]
    B = ["5:2 5:1 5:1 1':8 -:4", "1':2 2':2 3':4 1':4 5:4", "4':4 3':2 2':2 1':4 6:4", "7:12 5:4",
         "1':4 5:2 1':2 3':8", "4':6 3':2 1':8", "2':4 1':2 7:2 6:4 7:4", "1':16"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v), octave=1, vol=1.0, double=lambda f, d, v: brass(f, d, v, horn=True))
    melody(s, A + B, lambda f, d, v: strings(f, d, v, attack=0.08), octave=0, vol=0.5)
    return s


def t_happy():
    """서바이버 1 똥 마을 마당: 씩씩한 행진곡."""
    s = Song(126, 48, "major", 16)     # 도 장조
    prog = [0, 4, 5, 3, 0, 4, 3, 4, 5, 3, 0, 4, 5, 3, 4, 0]
    arrange(s, prog, bass_pat="x...x...x...o...", bass_kind="stacc", ost={"p": "x.xxx.xxx.xxx.xx", "arp": True},
            timp="X...x...x...x...", snare_pat="x.xx....x.xx..x." , taiko_pat="X.......X.......",
            crash_bars=(0, 8), swell_bars=(7, 15), stabs="....X.......X...", choir_bars=range(12, 16))
    A = ["3:4 3:2 4:2 5:4 5:4", "5:2 4:2 3:2 2:2 3:8", "1:4 1:2 2:2 3:4 6,:4", "4:2 3:2 2:4 2:8",
         "3:4 3:2 4:2 5:4 1':4", "7:2 6:2 5:4 5:8", "6:4 4:2 6:2 1':4 6:4", "5:4 4:4 2:8"]
    B = ["6:4 6:2 7:2 1':4 6:4", "4:4 4:2 5:2 6:4 4:4", "1:2 3:2 5:4 1':4 3':4", "2':6 1':2 7:8",
         "6:2 7:2 1':4 3':4 1':4", "4':4 3':2 2':2 1':4 6:4", "5:4 1':4 2':4 7:4", "1':16"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v), octave=1, vol=0.9, double=lambda f, d, v: bell(f, d, v))
    melody(s, A + B, lambda f, d, v: brass(f, d, v, horn=True), octave=0, vol=0.6)
    return s


def t_forest():
    """서바이버 2 방귀 숲: 말 타고 달리는 모험 (따그닥 따그닥)."""
    s = Song(132, 50, "mixo", 16)      # 레 (믹솔리디안: 밝은 모험)
    prog = [0, 6, 3, 0, 0, 6, 4, 4, 3, 0, 6, 0, 3, 4, 6, 0]
    arrange(s, prog, bass_pat="x..xx..xx..xx..x", bass_kind="stacc", ost={"p": "x.xxx.xxx.xxx.xx", "arp": True, "oct": 1},
            ost_vol=0.8, timp="X..x..x.X..x..x.", timp_vol=0.7, snare_pat="..x...x...x...x.", crash_bars=(0, 8), swell_bars=(7, 15),
            horn_pad=True, pad_vol=0.7, bells=(2, 6, 10, 14))
    A = ["5:6 4:2 5:4 6:4", "7b:8 6:4 5:4", "4:6 5:2 6:4 1':4", "5:16",
         "5:6 4:2 5:4 6:4", "7b:4 1':4 2':8", "2':6 1':2 7b:4 6:4", "5:12 -:4"]
    B = ["1':6 7b:2 6:4 4:4", "5:8 2:8", "3:4 4:4 5:4 6:4", "7b:8 5:8",
         "4:6 6:2 1':4 4':4", "3':8 2':8", "2':4 7b:4 1':4 2':4", "1':12 -:4"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v, horn=True), octave=1, vol=1.0)
    melody(s, A + B, lambda f, d, v: strings(f, d, v, attack=0.05), octave=1, vol=0.6)
    return s


def t_icecave():
    """서바이버 3 얼음 동굴: 반짝이는 신비 + 천천히 커지는 웅장함."""
    s = Song(96, 50, "minor", 16)      # 레 단조
    prog = [0, 5, 2, 6, 0, 5, 3, 4, 5, 2, 6, 3, 0, 5, 3, 4]
    arrange(s, prog, bass_pat="x.......x.......", timp="X.......x.....r.", timp_vol=0.8,
            taiko_pat="X.........X.....", crash_bars=(0, 8), swell_bars=(7, 15), choir_bars=range(0, 16), vowel="o",
            ost={"p": "x.x.x.x.x.x.x.x.", "arp": True, "oct": 1}, ost_vol=0.55, bells=range(16))
    A = ["5:4 7b:4 1':8", "7b:4 6:4 5:8", "3:4 5:4 7b:4 6:4", "5:16",
         "5:4 7b:4 1':4 3':4", "2':8 1':4 7b:4", "6:4 1':4 7b:4 6:4", "#7:16"]
    B = ["3':6 2':2 1':8", "6:6 1':2 7b:8", "5:4 6:4 7b:4 1':4", "2':8 5:8",
         "3':4 4':4 5':8", "4':4 3':4 2':8", "1':4 7b:4 6:4 7b:4", "#7:16"]
    A[7] = "7:16"
    B[7] = "7:16"
    melody(s, A + B, lambda f, d, v: strings(f, d, v, attack=0.15), octave=1, vol=0.9, double=lambda f, d, v: bell(f, d, v))
    melody(s, B[4:] + A[4:], lambda f, d, v: brass(f, d, v, horn=True), octave=0, vol=0.6, start_bar=8)
    return s


def _minor_action(bpm, root, mode, *, A, B, prog, taiko_pat, snare_pat, stabs, choir_from=8, lead_vol=1.0, timp="X...x...X...x.r."):
    s = Song(bpm, root, mode, 16)
    arrange(s, prog, bass_pat="x.xxx.xxx.xxx.xx", bass_kind="stacc", ost={"p": "xxxxxxxxxxxxxxxx", "arp": False, "oct": 0, "oct5": True},
            ost_vol=0.75, timp=timp, taiko_pat=taiko_pat, snare_pat=snare_pat, crash_bars=(0, 4, 8, 12),
            swell_bars=(7, 15), stabs=stabs, choir_bars=range(choir_from, 16))
    melody(s, A + B, lambda f, d, v: brass(f, d, v), octave=1, vol=lead_vol, double=lambda f, d, v: brass(f, d, v, horn=True))
    melody(s, A + B, lambda f, d, v: strings(f, d, v, attack=0.04), octave=1, vol=0.45)
    return s


def t_volcano():
    """서바이버 4 똥 화산: 빠르고 뜨거운 모험 (두근두근)."""
    return _minor_action(
        138, 45, "minor",
        prog=[0, 0, 5, 6, 0, 0, 3, 4, 5, 5, 2, 6, 3, 3, 4, 4],
        A=["1:3 1:3 1:2 3:4 5:4", "4:3 3:3 2:2 3:8", "6,:3 1:3 3:2 6:4 5:4", "7b:12 -:4",
           "1:3 1:3 1:2 3:4 5:4", "7b:4 1':4 5:8", "6:4 5:4 4:4 3:4", "#7,:8 2:8"],
        B=["3':8 2':4 1':4", "7b:4 1':4 2':8", "4:4 5:4 6:4 7b:4", "1':12 -:4",
           "4':4 3':4 2':4 1':4", "7b:4 1':4 2':8", "5':6 4':2 3':4 2':4", "#7:16"],
        taiko_pat="X.....X...X.....", snare_pat="....X.......X.xx", stabs="X..X..X.........")


def t_lair():
    """서바이버 5 드래곤 본거지: 낮고 묵직한 금관 (조심조심 무게감)."""
    s = Song(112, 41, "harm", 16)      # 파 단조 (화성)
    prog = [0, 0, 5, 4, 0, 0, 5, 4, 3, 3, 0, 4, 5, 3, 4, 4]
    arrange(s, prog, bass_pat="x.....x.x.....x.", bass_kind="stacc", ost={"p": "x.x.x.x.x.x.x.x.", "oct": 0, "oct5": True},
            ost_vol=0.8, timp="X.....x.X.....r.", taiko_pat="X.....X.....X...", snare_pat="........X.......",
            crash_bars=(0, 8), swell_bars=(7, 15), stabs="X.....X.........", choir_bars=range(8, 16))
    A = ["1:8 2:4 3:4", "5:8 4:4 3:4", "6,:8 1:4 3:4", "7,:16",
         "1:8 2:4 3:4", "5:4 6b:4 5:4 3:4", "4:6 3:2 2:4 1:4", "7,:16"]
    B = ["4:8 5:4 6:4", "5:8 3:8", "1':6 7:2 6:4 5:4", "5:16",
         "6:8 5:4 4:4", "3:8 4:4 5:4", "4:6 3:2 2:4 7,:4", "1:16"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v, horn=True), octave=0, vol=1.1, double=lambda f, d, v: brass(f, d, v))
    melody(s, B + A, lambda f, d, v: strings(f, d, v, attack=0.1), octave=1, vol=0.35)
    return s


def t_nest():
    """서바이버 6 드래곤 재도전 둥지: 가장 빠르고 뜨거운 싸움."""
    return _minor_action(
        150, 40, "harm",
        prog=[0, 5, 3, 4, 0, 5, 3, 4, 5, 6, 0, 4, 5, 3, 4, 4],
        A=["1':4 7:2 6:2 5:4 6:4", "3:8 -:4 3:2 4:2", "6:4 5:2 4:2 3:4 4:4", "7,:8 -:4 7,:2 2:2",
           "1':4 7:2 6:2 5:4 1'':4", "7':8 5':8", "6':4 5':2 4':2 3':4 2':4", "7:16"],
        B=["3':6 2':2 1':4 7:4", "6:8 1':8", "5:6 4:2 3:4 1:4", "2:8 7,:8",
           "3':6 4':2 5':4 3':4", "6':8 5':8", "4':4 3':4 2':4 7:4", "1':16"],
        taiko_pat="X..X..X.X..X..X.", snare_pat="x.x.X.x.x.x.X.xx", stabs="X.....X...X.....", choir_from=0, lead_vol=1.0,
        timp="X.x.X.x.X.x.X.r.")


def t_altar():
    """서바이버 7 똥의 신 제단: 빛나는 합창과 금관 (승리 직전)."""
    s = Song(108, 52, "major", 16)     # 미 장조
    prog = [0, 3, 0, 4, 5, 3, 1, 4, 3, 4, 2, 5, 3, 4, 0, 0]
    arrange(s, prog, bass_pat="x.......x...x...", timp="X.......x...x.r.", taiko_pat="X.......X.......",
            snare_pat="............x.xx", crash_bars=(0, 8, 14), swell_bars=(7, 13), choir_bars=range(0, 16),
            ost={"p": "x.xxx.xxx.xxx.xx", "arp": True, "oct": 1}, ost_vol=0.6, bells=range(0, 16, 2))
    A = ["1:4 3:4 5:8", "6:4 5:4 4:4 3:4", "1:4 3:4 5:4 1':4", "7:12 5:4",
         "6:4 7:4 1':8", "1':4 7:4 6:4 4:4", "4:4 5:4 6:4 6:4", "5:16"]
    B = ["4':6 3':2 1':8", "2':4 3':4 4':8", "3':6 2':2 1':4 6:4", "2':16",
         "1':4 6:4 4:4 6:4", "5:4 6:4 7:8", "1':16", "1':12 5:4"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v), octave=1, vol=1.0, double=lambda f, d, v: brass(f, d, v, horn=True))
    melody(s, A + B, lambda f, d, v: choir(f, d, v), octave=1, vol=0.7)
    return s


def t_cloud():
    """서바이버 8 뭉게뭉게 구름 왕국 (제안): 하늘을 나는 듯 시원하고 웅장하게."""
    s = Song(120, 50, "major", 16)     # 레 장조
    prog = [0, 4, 3, 4, 0, 5, 3, 4, 5, 2, 3, 4, 3, 4, 0, 0]
    arrange(s, prog, bass_pat="x.......x...x...", timp="X.......x.....r.", taiko_pat="X.......X.......",
            snare_pat="....x.......x.xx", crash_bars=(0, 8), swell_bars=(7, 15), choir_bars=range(8, 16),
            ost={"p": "x.xxx.xxx.xxx.xx", "arp": True, "oct": 1}, ost_vol=0.7, bells=range(0, 16, 2))
    A = ["5:4 1':4 3':6 2':2", "1':4 5:4 3:8", "4:4 6:4 1':4 6:4", "5:12 -:4",
         "5:4 1':4 3':4 5':4", "4':6 3':2 2':8", "1':4 6:4 4:4 2:4", "5:16"]
    B = ["6:4 1':4 4':8", "3':4 2':4 1':8", "2':4 3':4 4':4 2':4", "5':12 -:4",
         "4':6 3':2 2':4 1':4", "6:4 1':4 3':8", "2':4 1':4 7:4 2':4", "1':16"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v), octave=1, vol=0.95, double=lambda f, d, v: bell(f, d, v))
    melody(s, A + B, lambda f, d, v: strings(f, d, v, attack=0.1), octave=1, vol=0.55)
    return s


def t_space():
    """서바이버 9 반짝반짝 우주 똥별 (제안): 반짝이는 신비 + 두근두근 모험."""
    s = Song(116, 47, "dorian", 16)    # 시 도리안
    prog = [0, 6, 3, 0, 0, 6, 4, 4, 5, 3, 0, 6, 3, 4, 6, 0]
    arrange(s, prog, bass_pat="x..x..x.x..x..x.", bass_kind="stacc", ost={"p": "xxxxxxxxxxxxxxxx", "arp": True, "oct": 1},
            ost_vol=0.55, timp="X.......x.....r.", timp_vol=0.7, taiko_pat="X.....X...X.....", snare_pat="....x.......x...",
            crash_bars=(0, 8), swell_bars=(7, 15), choir_bars=range(0, 16), vowel="o", bells=range(16))
    A = ["1:4 5:4 7:8", "6:4 5:4 3:8", "4:4 5:4 6:4 1':4", "7:12 -:4",
         "1':4 7:4 5:8", "6:6 5:2 4:8", "3:4 4:4 5:4 2:4", "1:16"]
    B = ["3':6 2':2 1':8", "7:4 1':4 2':8", "5':4 4':4 3':4 1':4", "2':16",
         "3':4 1':4 6:4 1':4", "7:8 5:8", "6:4 5:4 4:4 2:4", "1:16"]
    melody(s, A + B, lambda f, d, v: strings(f, d, v, attack=0.12), octave=1, vol=0.9, double=lambda f, d, v: bell(f, d, v))
    melody(s, B + A, lambda f, d, v: brass(f, d, v, horn=True), octave=0, vol=0.6, start_bar=0)
    return s


def t_shadow():
    """서바이버 10 거꾸로 그림자 제국 (제안): 가장 어둡고 빠른 마지막 무대 (무섭진 않게)."""
    return _minor_action(
        146, 39, "harm",
        prog=[0, 0, 5, 4, 0, 0, 3, 4, 5, 5, 3, 4, 5, 3, 4, 4],
        A=["1:2 1:2 5,:4 1:4 2:4", "3:6 2:2 1:8", "6,:4 7,:4 1:4 3:4", "7,:12 -:4",
           "1:2 1:2 5,:4 1:4 3:4", "5:6 4:2 3:8", "4:4 3:4 2:4 7,:4", "1:16"],
        B=["5:4 6:4 5:4 3:4", "1':8 7:8", "6:4 5:4 4:4 6:4", "5:16",
           "1':4 7:4 6:4 5:4", "4:6 3:2 2:8", "3:4 2:4 7,:4 2:4", "1:16"],
        taiko_pat="X..X..X.X..X..X.", snare_pat="....X.......X.xx", stabs="X..X......X.....", choir_from=0, lead_vol=1.05,
        timp="X.x.X...X.x.X.r.")


def t_raid():
    """혼자 하는 레이드 돌연변이 똥드래곤 (제안): 느리고 묵직하게 시작해 보스가 쾅쾅 걸어오는 긴장, 부글부글 낮은 금관."""
    return _minor_action(
        124, 38, "harm",
        prog=[0, 0, 3, 4, 0, 0, 5, 4, 3, 3, 4, 4, 5, 3, 4, 0],
        A=["1:4 1:2 3:2 5:4 3:4", "4:6 3:2 2:8", "6,:4 7,:4 1:4 3:4", "7,:12 -:4",
           "1:4 1:2 3:2 5:4 6:4", "5:6 4:2 3:8", "4:4 3:4 2:4 7,:4", "1:16"],
        B=["3':6 2':2 1':4 7:4", "6:8 5:8", "4:4 5:4 6:4 1':4", "5:16",
           "1':4 7:4 6:4 5:4", "4:6 3:2 2:8", "3:4 2:4 7,:4 2:4", "1:16"],
        taiko_pat="X.....X...X.X...", snare_pat="....X.......X.xx", stabs="X.....X...X.....", choir_from=4, lead_vol=1.05,
        timp="X.x...X.X.x...r.")


def t_boss():
    """중간 보스 (박쥐·대장·골렘·용): 긴장감 있는 반복 (어린이용이라 무섭진 않게)."""
    return _minor_action(
        140, 43, "minor",
        prog=[0, 0, 5, 5, 3, 3, 4, 4, 0, 0, 5, 5, 3, 4, 0, 4],
        A=["1:4 1:2 2:2 3:4 1:4", "5:8 4:4 3:4", "6:4 6:2 5:2 4:4 3:4", "4:8 3:8",
           "2:4 2:2 3:2 4:4 2:4", "6:8 5:4 4:4", "#7,:4 1:4 2:4 #7,:4", "5,:16"],
        B=["1':4 1':2 7b:2 6:4 5:4", "7b:8 6:8", "6:4 5:4 4:4 6:4", "1':8 3:8",
           "4:4 4:2 5:2 6:4 1':4", "2':8 1':8", "7b:4 6:4 5:4 #7,:4", "1:16"],
        taiko_pat="X...X...X...X.X.", snare_pat="....X.......X..x", stabs="X..X......X.....", choir_from=8)


def t_demon():
    """똥 대마왕 (5분 보스): 무겁게 쿵쿵 + 합창."""
    s = Song(124, 38, "harm", 16)      # 레 단조 (낮게)
    prog = [0, 0, 5, 4, 0, 0, 3, 4, 5, 3, 0, 4, 5, 3, 4, 4]
    arrange(s, prog, bass_pat="x.xxx.xxx.xxx.xx", bass_kind="stacc", ost={"p": "x.xxx.xxx.xxx.xx", "oct": 1, "oct5": True},
            ost_vol=0.8, timp="X...X...X...X.r.", taiko_pat="X..X..X.X..X..X.", snare_pat="....X.......X.xx",
            crash_bars=(0, 4, 8, 12), swell_bars=(7, 15), stabs="X.......X.X.....", choir_bars=range(0, 16))
    A = ["1:8 7,:4 1:4", "2:8 3:8", "4:6 3:2 2:4 1:4", "7,:16",
         "1:8 2:4 3:4", "5:8 4:4 3:4", "6:6 5:2 4:4 3:4", "#2:8 7,:8"]
    A[7] = "2:8 7,:8"
    B = ["5:8 6:4 5:4", "3:8 1:8", "6:6 5:2 4:4 6:4", "5:16",
         "1':8 7:4 6:4", "5:8 4:4 3:4", "4:4 3:4 2:4 7,:4", "1:16"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v, horn=True), octave=1, vol=1.2, double=lambda f, d, v: brass(f, d, v))
    melody(s, A + B, lambda f, d, v: choir(f, d, v, "o"), octave=1, vol=0.6)
    return s


def t_dragon():
    """똥 드래곤 (6·7번 마지막 보스): 가장 웅장하게."""
    s = Song(152, 45, "harm", 16)      # 라 단조
    prog = [0, 5, 3, 4, 0, 5, 1, 4, 5, 3, 0, 4, 5, 6, 4, 4]
    arrange(s, prog, bass_pat="xxxxxxxxxxxxxxxx", bass_kind="stacc", ost={"p": "xxxxxxxxxxxxxxxx", "arp": True, "oct": 1},
            ost_vol=0.7, timp="X.x.X.x.X.x.X.rr", taiko_pat="X..X..X.X.X.X..X", snare_pat="x.x.X.x.x.x.X.xx",
            crash_bars=(0, 4, 8, 12), swell_bars=(3, 7, 11, 15), stabs="X..X..X...X.....", choir_bars=range(0, 16))
    A = ["5:4 5:2 6:2 5:4 3:4", "1':8 7:4 6:4", "6:4 6:2 7:2 1':4 6:4", "#7:12 -:4",
         "5:4 5:2 6:2 5:4 3':4", "2':8 1':4 7:4", "1':4 7:4 6:4 4:4", "5:16"]
    A[3] = "7:12 -:4"
    B = ["3':6 2':2 1':4 7:4", "6:8 5:8", "4':6 3':2 2':4 1':4", "7:16",
         "1':4 2':4 3':4 5':4", "4':8 3':8", "2':4 1':4 7:4 2':4", "1':16"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v), octave=1, vol=1.0, double=lambda f, d, v: brass(f, d, v, horn=True))
    melody(s, A + B, lambda f, d, v: choir(f, d, v), octave=0, vol=0.8)
    return s


def t_peace():
    """이야기책 8장 평화: 크고 따뜻한 찬가 (조용하지만 웅장하게)."""
    s = Song(84, 48, "major", 16)
    prog = [0, 4, 5, 3, 0, 3, 4, 4, 5, 3, 0, 4, 3, 4, 0, 0]
    arrange(s, prog, bass_pat="x.......x.......", timp="X...............", timp_vol=0.5, crash_bars=(0, 8),
            swell_bars=(7,), choir_bars=range(8, 16), horn_pad=True, pad_vol=0.9, bells=range(0, 16, 2))
    A = ["3:4 4:4 5:8", "5:4 4:4 3:4 2:4", "1:4 2:4 3:8", "2:12 -:4",
         "3:4 4:4 5:8", "6:4 5:4 4:4 3:4", "2:4 3:4 2:4 7,:4", "1:12 5,:4"]
    B = ["6:8 5:4 3:4", "4:8 2:8", "5:4 3:4 1:4 3:4", "2:16",
         "1':8 7:4 6:4", "4:8 6:8", "5:4 3:4 2:4 4:4", "1:16"]
    melody(s, A + B, lambda f, d, v: brass(f, d, v, horn=True), octave=1, vol=0.9)
    melody(s, A + B, lambda f, d, v: strings(f, d, v, attack=0.2), octave=1, vol=0.6)
    return s


def t_awaken():
    """각성! 짧고 장엄한 팡파르 (한 번만, 4초)."""
    s = Song(90, 46, "major", 2)
    t = s.t(0)
    s.put(timpani(hz(34), 1.0), t)
    s.put(crash(1.3, 3.5), t)
    s.put(taiko(1.0), t)
    for k in range(6):
        s.put(timpani(hz(34), 0.3 + k * 0.08), t + 0.9 + k * 0.06)
    seq = [(0, 0.0, 0.18), (0, 0.2, 0.18), (4, 0.4, 0.5), (7, 0.95, 1.9)]
    for d, st, ln in seq:
        for oc in (1, 2):
            s.put(brass(hz(s.deg(d, oc)), ln, 0.9), t + st)
    for m in [s.deg(0, 0), s.deg(2, 0), s.deg(4, 0), s.deg(0, 1), s.deg(4, 1)]:
        s.put(choir(hz(m), 2.6, 0.9), t + 0.95)
        s.put(strings(hz(m), 2.6, 0.5, attack=0.05), t + 0.95)
    s.put(taiko(1.0), t + 0.95)
    s.put(crash(1.0, 3.0), t + 0.95)
    for k, m in enumerate([s.deg(0, 2), s.deg(2, 2), s.deg(4, 2), s.deg(0, 3)]):
        s.put(bell(hz(m), 0.3, 0.6), t + 1.0 + k * 0.08)
    # 한 번만 울리는 소리라 이어 붙이지 않고 끝까지 울리게
    out = s.buf + reverb(s.buf) * 0.3
    n = int(4.2 * SR)
    out = out[:, :n]
    fade = np.ones(n)
    fade[-int(0.8 * SR):] = np.linspace(1, 0, int(0.8 * SR)) ** 2
    return master(out * fade, 0.16)


TRACKS = {
    "title": t_title, "happy": t_happy, "forest": t_forest, "icecave": t_icecave, "volcano": t_volcano,
    "lair": t_lair, "nest": t_nest, "altar": t_altar, "cloud": t_cloud, "space": t_space, "shadow": t_shadow, "raid": t_raid, "boss": t_boss, "demon": t_demon, "dragon": t_dragon,
    "peace": t_peace, "awaken": t_awaken,
}


def write_ogg(x, path, quality="1"):
    pcm = (np.clip(x.T, -1, 1) * 32000).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", quality, path], input=pcm, check=True)


def write_wav(x, path):
    import wave
    pcm = (np.clip(x.T, -1, 1) * 32000).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm)


def main():
    wav_dir = None
    only = []
    args = sys.argv[1:]
    while args:
        a = args.pop(0)
        if a == "--wav":
            wav_dir = args.pop(0)
        else:
            only.append(a)
    os.makedirs(OUT, exist_ok=True)
    for name, fn in TRACKS.items():
        if only and name not in only:
            continue
        global RNG
        RNG = np.random.default_rng(sum(map(ord, name)))  # 매번 같은 소리
        global BPM_SCALE
        BPM_SCALE, lv = TENSION.get(name, (1.0, 0.0))
        s = fn()
        if lv and not isinstance(s, np.ndarray):
            add_tension(s, lv)
        x = s if isinstance(s, np.ndarray) else s.render()
        write_ogg(x, os.path.join(OUT, name + ".ogg"))
        if wav_dir:
            os.makedirs(wav_dir, exist_ok=True)
            write_wav(x, os.path.join(wav_dir, name + ".wav"))
        kb = os.path.getsize(os.path.join(OUT, name + ".ogg")) / 1024
        print(f"{name:8s} {x.shape[1] / SR:5.1f}s  {kb:6.0f}KB  peak {np.abs(x).max():.2f}")


if __name__ == "__main__":
    main()
