"""Corta um trecho que repete sem emenda e cria a camada de perigo no mesmo compasso.

Uso: python loop.py <entrada.wav> <saída.ogg> <bpm aproximado> [saída da camada de perigo.ogg]
     python loop.py --check <arquivo.ogg> ...
"""

import json
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import soundfile as sf

RATE = 48000
HOP = 480
FADE = RATE // 20
MIN_SECONDS, MAX_SECONDS = 36.0, 75.0
LUFS = -18.0


def spectra(mono: np.ndarray) -> np.ndarray:
    """Energia em 64 faixas logarítmicas, uma linha a cada 10 ms."""
    size = 4096
    padded = np.pad(mono, (size // 2, size // 2))
    window = np.hanning(size)
    edges = np.geomspace(60, 12000, 65) * size / RATE
    bins = np.digitize(np.arange(size // 2 + 1), edges)
    rows = []
    for start in range(0, len(mono) - HOP, HOP):
        power = np.abs(np.fft.rfft(padded[start : start + size] * window))
        rows.append(np.bincount(bins, power, minlength=66)[1:65])
    return np.log1p(np.array(rows))


def beat_frames(rows: np.ndarray, bpm: float) -> float:
    """Duração da batida em quadros, refinada por autocorrelação perto do pedido."""
    onset = np.maximum(0, np.diff(rows, axis=0)).sum(axis=1)
    onset -= onset.mean()
    size = 1 << (len(onset) * 2).bit_length()
    auto = np.fft.irfft(np.abs(np.fft.rfft(onset, size)) ** 2)[: len(onset)]
    guesses = np.arange(0.92, 1.08, 0.0005) * 60 * RATE / HOP / bpm
    beats = np.arange(1, 65)
    return max(guesses, key=lambda g: np.interp(beats * g, np.arange(len(auto)), auto).sum())


def find_loop(audio: np.ndarray, bpm: float) -> tuple[int, int, float, float]:
    mono = audio.mean(axis=1)
    rows = spectra(mono)
    bar = beat_frames(rows, bpm) * 4
    level = np.convolve(rows.mean(axis=1), np.ones(100) / 100, "same")
    unit = rows - rows.mean(axis=1, keepdims=True)
    unit /= np.linalg.norm(unit, axis=1, keepdims=True) + 1e-9
    span = 100  # 1 s de cada lado da emenda
    best = (-1.0, 0, 0)
    for bars in range(4, 60, 4):
        base = round(bars * bar)
        if not MIN_SECONDS <= base * HOP / RATE <= MAX_SECONDS:
            continue
        for length in range(base - 4, base + 5):
            stop = len(rows) - length - span
            if stop <= span:
                continue
            same = (unit[: len(rows) - length] * unit[length:]).sum(axis=1)
            smooth = np.convolve(same, np.ones(span * 2) / (span * 2), "same")
            jump = np.abs(level[: len(rows) - length] - level[length:])
            score = smooth - jump * 0.3
            # Trecho com pausa no meio soa como fim de música.
            for start in range(span, stop, 5):
                if level[start : start + length].min() < np.median(level) * 0.45:
                    continue
                if score[start] > best[0]:
                    best = (float(score[start]), start, length)
    score, start, length = best
    if score < 0:
        sys.exit("nenhum trecho serve para repetir")
    begin, size = start * HOP, length * HOP
    # Alinha a onda: procura até 10 ms o ponto em que os dois lados coincidem.
    ref = mono[begin - 2048 : begin + 2048]
    shifts = range(-480, 481)
    size += max(shifts, key=lambda s: float(ref @ mono[begin + size + s - 2048 : begin + size + s + 2048]))
    return begin, size, score, bar * HOP / RATE


def cut(audio: np.ndarray, begin: int, size: int) -> np.ndarray:
    """O fim do trecho se transforma no que vinha antes do começo."""
    out = audio[begin : begin + size].copy()
    ramp = np.sin(np.linspace(0, np.pi / 2, FADE))[:, None]
    out[-FADE:] = out[-FADE:] * ramp[::-1] + audio[begin - FADE : begin] * ramp
    return out


def onsets(audio: np.ndarray) -> np.ndarray:
    """Ataques a cada 10 ms, com o trecho tratado como círculo e média zero."""
    wrapped = np.vstack([audio, audio[:RATE]]).mean(axis=1)
    found = np.maximum(0, np.diff(spectra(wrapped), axis=0)).sum(axis=1)[: len(audio) // HOP]
    return found - found.mean()


def lag(music: np.ndarray, layer: np.ndarray, beat: float) -> tuple[float, float]:
    """Quanto a camada precisa andar, em segundos, para bater com a música, e a correlação nesse ponto."""
    a, b = onsets(music), onsets(layer)
    norm = np.linalg.norm(a) * np.linalg.norm(b)
    shifts = range(round(beat * RATE / HOP))
    scores = [float(np.roll(b, s) @ a / norm) for s in shifts]
    best = int(np.argmax(scores))
    return best * HOP / RATE, scores[best]


def danger(size: int, beat: float, phase: float = 0.0) -> np.ndarray:
    """Tambor grave no tempo, tambor agudo no contratempo e chocalho: só percussão, sem nota que brigue com a música."""
    rng = np.random.default_rng(7)
    out = np.zeros((size, 2))

    def hit(when: float, sound: np.ndarray, gain: float, pan: float) -> None:
        index = (int(when * RATE) + np.arange(len(sound))) % size
        np.add.at(out[:, 0], index, sound * gain * (1 - pan))
        np.add.at(out[:, 1], index, sound * gain * (1 + pan))

    def drum(low: float, seconds: float) -> np.ndarray:
        t = np.arange(int(seconds * RATE)) / RATE
        sweep = low * t + low * 0.6 * 0.04 * (1 - np.exp(-t / 0.04))
        skin = np.sin(2 * np.pi * sweep) * np.exp(-t / (seconds / 5))
        slap = rng.standard_normal(len(t)) * np.exp(-t / 0.006) * 0.25
        return (skin + slap) * np.minimum(1, t / 0.002)

    shake_t = np.arange(int(0.07 * RATE)) / RATE
    shake = np.diff(rng.standard_normal(len(shake_t) + 1)) * np.exp(-shake_t / 0.015) * np.minimum(1, shake_t / 0.004)
    low, high = drum(70, 0.5), drum(180, 0.22)
    # A batida é esticada para caber um número inteiro de vezes no trecho.
    total = round(size / RATE / beat)
    beat = size / RATE / total
    for i in range(total):
        now = phase + i * beat
        hit(now, low, 0.8 if i % 2 == 0 else 0.5, 0)
        hit(now + beat * 0.5, high, 0.35, -0.3)
        hit(now + beat * 0.75, high, 0.5, 0.3)
        for k in range(4):
            hit(now + beat * k / 4, shake, 0.16 if k % 2 else 0.1, 0.2)
    return out


def loudness(path: Path) -> tuple[float, float]:
    text = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "loudnorm=print_format=json", "-f", "null", "-"],
        capture_output=True, text=True, check=True,
    ).stderr
    data, _ = json.JSONDecoder().raw_decode(text[text.rindex("{") :])
    return float(data["input_i"]), float(data["input_tp"])


def save(audio: np.ndarray, path: Path, target: float) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "a.wav"
        sf.write(wav, audio, RATE, subtype="FLOAT")
        level, peak = loudness(wav)
        gain = min(target - level, -1.5 - peak)
    # Em blocos: a libsndfile falha ao codificar Vorbis de uma vez só.
    with sf.SoundFile(path, "w", RATE, audio.shape[1], format="OGG", subtype="VORBIS") as out:
        for start in range(0, len(audio), RATE):
            out.write(audio[start : start + RATE] * 10 ** (gain / 20))


def check(path: Path) -> dict:
    audio, rate = sf.read(path, always_2d=True)
    mono = audio.mean(axis=1)
    rms = lambda x: 20 * np.log10(np.sqrt((x**2).mean()) + 1e-9)
    steps = np.abs(np.diff(mono))
    level, peak = loudness(path)
    return {
        "file": path.name, "seconds": round(len(mono) / rate, 3), "rate": rate, "lufs": level, "true_peak": peak,
        "seam_step": round(float(abs(mono[0] - mono[-1]) / np.percentile(steps, 99.9)), 2),
        "seam_db": round(float(rms(mono[: rate // 4]) - rms(mono[-rate // 4 :])), 1),
    }


def main() -> None:
    if sys.argv[1] == "--check":
        bad = False
        for name in sys.argv[2:]:
            row = check(Path(name))
            print(json.dumps(row))
            bad |= row["true_peak"] > -1.0 or row["seam_step"] > 1.0
        sys.exit(bad)
    audio, rate = sf.read(sys.argv[1], always_2d=True)
    assert rate == RATE, rate
    begin, size, score, bar = find_loop(audio, float(sys.argv[3]))
    piece = cut(audio, begin, size)
    print(json.dumps({"from": round(begin / RATE, 2), "seconds": round(size / RATE, 3), "score": round(score, 3), "bpm": round(240 / bar, 2)}))
    save(piece, Path(sys.argv[2]), LUFS)
    if len(sys.argv) > 4:
        beat = bar / 4
        phase, _ = lag(piece, danger(size, beat), beat)
        layer = danger(size, beat, phase)
        left, match = lag(piece, layer, beat)
        assert min(left, beat - left) <= 0.02, f"camada fora do tempo: {left:.3f} s"
        print(json.dumps({"danger_phase": round(phase, 3), "match": round(match, 3)}))
        save(layer, Path(sys.argv[4]), LUFS - 1)


if __name__ == "__main__":
    main()
