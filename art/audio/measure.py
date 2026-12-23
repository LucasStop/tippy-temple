#!/usr/bin/env python3
"""Mede assets/audio/sfx/ e sai com erro se algo sair do combinado.

Uso: python3 art/audio/measure.py [arquivo.wav ...] (com arquivos, só imprime o espectro).
A loudness usa o ffmpeg.
Só mede sinal: não diz se o som agrada nem se parece o que o nome promete.
"""

import array
import cmath
import math
import random
import re
import subprocess
import sys
import wave

sys.dont_write_bytecode = True
from generate import OUT, RATE, SOUNDS, db, loudest, rms

# duração aceita em segundos, por prefixo do nome
LENGTHS = {
    "creak_loop": (4.0, 8.0),
    "drag_loop": (2.0, 4.0),
    "slide_loop": (1.5, 3.0),
    "step_heavy": (0.2, 0.5),
    "step": (0.1, 0.35),
    "flip": (2.0, 4.5),
    "ui_move": (0.03, 0.15),
    "danger": (0.3, 0.8),
    "": (0.2, 1.0),
}


def read(path):
    with wave.open(str(path), "rb") as file:
        info = (file.getframerate(), file.getnchannels(), file.getsampwidth())
        if info[2] != 2:
            return info, []
        data = array.array("h", file.readframes(file.getnframes()))
    return info, [s / 32767 for s in data]


def fft(x):
    if len(x) == 1:
        return x
    even, odd = fft(x[0::2]), fft(x[1::2])
    half = len(x) // 2
    turned = [cmath.exp(-1j * math.pi * k / half) * odd[k] for k in range(half)]
    return [e + t for e, t in zip(even, turned)] + [e - t for e, t in zip(even, turned)]


def spectrum(samples, size=4096):
    """Planura (0 = tom puro, 1 = ruído branco) e a fração de energia no parcial mais forte,
    na faixa de 40 Hz a 4 kHz, em médias sobre o arquivo."""
    window = [0.5 - 0.5 * math.cos(2 * math.pi * i / size) for i in range(size)]
    samples = samples + [0.0] * (size - len(samples))
    flat, share, weight = 0.0, 0.0, 0.0
    low, high = int(40 * size / RATE), int(4000 * size / RATE)
    for start in range(0, len(samples) - size + 1, size):
        bins = fft([samples[start + i] * window[i] for i in range(size)])
        power = [abs(b) ** 2 + 1e-12 for b in bins[low:high]]
        total = sum(power)
        top = max(range(len(power)), key=power.__getitem__)
        geometric = math.exp(sum(map(math.log, power)) / len(power))
        flat += geometric / (total / len(power)) * total
        share += sum(power[max(top - 2, 0) : top + 3])
        weight += total
    return flat / weight, share / weight


def groans(samples, size=2048):
    """Conta os trechos tonais entre 500 Hz e 2 kHz: um pico bem acima da vizinhança que fica
    no mesmo lugar por dois quadros seguidos (86 ms). Ruído tem picos, mas eles não persistem,
    e a comparação com a vizinhança ignora o volume e a inclinação do espectro."""
    window = [0.5 - 0.5 * math.cos(2 * math.pi * i / size) for i in range(size)]
    low, high = int(500 * size / RATE), int(2000 * size / RATE)
    before, count = {}, 0
    for start in range(0, len(samples) - size + 1, size):
        bins = fft([samples[start + i] * window[i] for i in range(size)])
        power = [abs(b) ** 2 + 1e-12 for b in bins[: high + 21]]
        now = {}
        for k in range(low, high):
            around = sorted(power[k - 20 : k + 21])[20]
            if power[k] > 10 * around and power[k - 1] <= power[k] >= power[k + 1]:
                now[k] = 1 + max(before.get(k + d, 0) for d in (-1, 0, 1))
                count += now[k] == 2
        before = now
    return count


def brown_noise(length):
    """Controle que a conferência do rangido precisa reprovar."""
    dice, value, out = random.Random(1), 0.0, []
    for _ in range(length):
        value = 0.99 * value + dice.gauss(0, 1)
        out.append(value)
    return out


def momentary(path):
    """Maior loudness momentânea (LUFS, ponderação K). O silêncio em volta completa a janela de
    400 ms nos arquivos curtos."""
    chain = "adelay=500,apad=pad_dur=0.5,ebur128"
    command = ["ffmpeg", "-nostdin", "-hide_banner", "-i", str(path), "-af", chain]
    command += ["-f", "null", "-"]
    log = subprocess.run(command, check=True, capture_output=True, text=True).stderr
    return max(map(float, re.findall(r"M: *(-?[0-9.]+)", log)))


def check_mix(problems):
    """O volume em RMS é o que o gerador ajusta; a ordem de quem fica na frente é conferida
    pelo que se ouve."""
    heard = {name: momentary(OUT / f"{name}.wav") for name in SOUNDS}
    print("\nloudness momentânea (LUFS):", ", ".join(f"{n} {v}" for n, v in heard.items()))
    quietest = min(("pick", "drop", "fall", "crack", "flip", "deliver"), key=heard.get)
    for name in SOUNDS:
        if name.endswith("_loop") and heard[name] >= heard[quietest]:
            problems.append(f"{name}: repetição tão alta quanto {quietest} ({heard[name]} LUFS)")
    if max(heard, key=heard.get) != "danger":
        problems.append("danger: não é o efeito mais alto")


def check(name, problems):
    path = OUT / f"{name}.wav"
    if not path.exists():
        problems.append(f"{name}: arquivo ausente")
        return
    info, x = read(path)
    if info != (RATE, 1, 2) or not any(x):
        problems.append(f"{name}: formato {info} ou arquivo mudo, esperado 48 kHz mono 16 bits")
        return
    looping = name.endswith("_loop")
    peak = max(map(abs, x))
    length = len(x) / RATE
    volume = rms(x) if looping else loudest(x)
    line = f"{name:13} {length:5.3f} s  pico {db(peak):6.1f}  volume {db(volume):6.1f}"
    low, high = next(v for k, v in LENGTHS.items() if name.startswith(k))
    if not low <= length <= high:
        problems.append(f"{name}: duração {length:.3f} s fora de {low} a {high}")
    if db(peak) > -1.0:
        problems.append(f"{name}: pico {db(peak):.2f} dBFS acima de -1")
    if abs(db(volume) - SOUNDS[name][2]) > 1.0:
        problems.append(f"{name}: volume {db(volume):.1f}, esperado {SOUNDS[name][2]}")
    if looping:
        steps = sorted(abs(b - a) for a, b in zip(x, x[1:]))
        jump, usual = abs(x[0] - x[-1]), steps[int(len(steps) * 0.99)]
        size = RATE // 10
        blocks = [db(rms(x[i : i + size])) for i in range(0, len(x) - size + 1, size)]
        changes = [abs(b - a) for a, b in zip(blocks, blocks[1:])]
        seam = abs(db(rms(x[:size])) - db(rms(x[-size:])))
        wide = [db(rms(x[i : i + RATE // 2])) for i in range(0, len(x) - RATE // 2 + 1, RATE // 4)]
        spread = max(wide) - min(wide)
        line += f"  emenda: salto {jump:.4f} (p99 {usual:.4f}), energia {seam:.1f} dB"
        line += f" (maior interna {max(changes):.1f}), variação em 0,5 s {spread:.1f} dB"
        if jump > usual:
            problems.append(f"{name}: salto na emenda maior que o p99 interno")
        if seam > max(changes):
            problems.append(f"{name}: degrau de energia na emenda")
        # o rangido guarda parte dos gemidos, então pode variar mais
        if spread > (6.0 if name == "creak_loop" else 4.0):
            problems.append(f"{name}: volume varia {spread:.1f} dB, a repetição aparece")
    else:
        first = next(i for i, s in enumerate(x) if abs(s) > peak * 0.01) / RATE
        attack = next(i for i, s in enumerate(x) if abs(s) > peak * 0.1) / RATE
        line += f"  começa em {first * 1000:.1f} ms, -20 dB do pico em {attack * 1000:.1f} ms"
        if first >= 0.010:
            problems.append(f"{name}: {first * 1000:.1f} ms de silêncio no começo")
        if name.startswith(("step", "ui_", "pick", "drop", "crack", "danger")) and attack >= 0.05:
            problems.append(f"{name}: o som só aparece em {attack * 1000:.0f} ms")
    print(line)
    if name == "creak_loop":
        flat, share = spectrum(x)
        tonal = groans(x)
        print(
            f"{'':13} espectro: planura {flat:.3f}, parcial mais forte {share:.0%},"
            f" {tonal} trechos tonais"
        )
        # um seno dá planura perto de 0 e quase 100% no parcial
        if flat < 0.02 or share > 0.6:
            problems.append(f"{name}: soa como tom (planura {flat:.3f}, parcial {share:.0%})")
        noisy = groans(brown_noise(len(x)))
        if tonal < 10:
            problems.append(f"{name}: sem gemidos, soa como chiado ({tonal} trechos tonais)")
        if noisy >= 10:
            problems.append(f"controle: ruído passa como rangido ({noisy} trechos tonais)")


def main(paths):
    for path in paths:
        print(path, "planura %.3f, parcial mais forte %.3f" % spectrum(read(path)[1]))
    if paths:
        return
    problems = []
    for name in SOUNDS:
        check(name, problems)
    extra = sorted({p.stem for p in OUT.glob("*.wav")} - set(SOUNDS))
    problems += [f"{name}: fora da tabela do gerador" for name in extra]
    for group in ("step_", "step_heavy_"):
        files = [p.read_bytes() for p in OUT.glob(f"{group}[0-9].wav")]
        if len(set(files)) != len(files):
            problems.append(f"{group}*: variações repetidas")
    if all((OUT / f"{name}.wav").exists() for name in SOUNDS):
        check_mix(problems)
    print("\n".join(["", *problems]) if problems else "\ntudo dentro do combinado")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main(sys.argv[1:])
