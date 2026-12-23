#!/usr/bin/env python3
"""Gera assets/audio/sfx/ com o Earshot 1.0.0. Uso: python3 art/audio/generate.py [nome ...]

Cada linha de SOUNDS é o pedido inteiro (design ou receita, argumentos e semente) e o
volume. A mesma linha gera o mesmo arquivo. Depois: python3 art/audio/measure.py
"""

import array
import json
import math
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"
RATE = 48000
CEILING_DB = -1.5


def scatter(sound, rate, dur, jitter=4, softer=8, **layer):
    spread = {"rate": rate, "dur": dur, "pitch": jitter, "gain": softer}
    return {"sound": sound, "scatter": spread, **layer}


def noise(dur, **layer):
    return {"source": "noise", "color": "brown", "dur": dur, **layer}


def recipe(name, says, *layers, **whole):
    return {"name": name, "says": says, "layers": list(layers), "space": "dry", **whole}


# Pedra não tem nota: gemidos irregulares de agarra e solta (a porta rangendo, grave, faz o
# atrito) sobre estalos de rocha e pouco cascalho. Cascalho demais vira chiado contínuo.
CREAK = recipe(
    "temple_creak",
    "a heavy stone floor creaking and grinding slowly",
    scatter("door/creak", 2.5, 9, 4, 6, pitch=-16, highpass=80, lowpass=1200, gain=2),
    scatter("break/rock", 2.5, 9, 3, 8, pitch=-9, highpass=140, lowpass=2600, gain=-6),
    scatter("step/gravel", 10, 9, 5, 10, pitch=-10, lowpass=3200, gain=-16),
    noise(9, highpass=70, lowpass=320, gain=-32),
)
DRAG = recipe(
    "stone_drag",
    "a heavy stone block dragged across a stone floor",
    scatter("step/gravel", 60, 5, 3, 6, pitch=-7, lowpass=4000),
    scatter("break/rock", 5, 5, 3, 6, pitch=-7, lowpass=1800, gain=-9),
    noise(5, lowpass=600, gain=-7),
)
SLIDE = recipe(
    "stone_slide",
    "shoes skidding and sliding down a sandy stone floor",
    noise(4, color="pink", highpass=900, lowpass=5000, gain=-6),
    scatter("step/gravel", 40, 4, 4, 10, pitch=2, highpass=1200, gain=-8),
    scatter("slide/sweep", 7, 4, 3, 4, gain=-6),
)
FALL = recipe(
    "cartoon_fall",
    "a cartoon character falling off a ledge",
    {"sound": "whoosh/fast", "stretch": 2.0, "pitch": 2, "glide": -10},
    {"sound": "whoosh/fast", "stretch": 2.0, "pitch": -5, "glide": -14, "at": 0.25, "gain": -4},
)

# A gravação do prato tem um toque leve antes da batida: o corte começa na batida.
DROP = recipe(
    "set_down",
    "a clay vase set down on stone",
    {"sound": "plate/set", "size": 0.5, "cut": [0.27, 0.85]},
)

# nome: (pedido do Earshot, semente, volume em dBFS, duração máxima em s)
# O volume é o maior RMS em 50 ms; nas repetições, o RMS do arquivo inteiro.
SOUNDS = {
    "creak_loop": (CREAK, 12, -25.0, 6.0),
    "drag_loop": (DRAG, 21, -26.0, 3.0),
    "slide_loop": (SLIDE, 31, -28.0, 2.0),
    **{f"step_{i}": (["--sound", "step/stone"], 40 + i, -20.0, 0.3) for i in range(1, 5)},
    # sementes escolhidas: as outras caem em gravações que demoram a soar
    **{
        f"step_heavy_{i}": (["--sound", "step/concrete", "--size", "0.6"], seed, -17.0, 0.45)
        for i, seed in enumerate((51, 56, 58), 1)
    },
    "pick": (["--sound", "pickup/blip", "--voice", "marimba"], 61, -15.0, 0.5),
    "drop": (DROP, 62, -15.0, 0.6),
    "fall": (FALL, 63, -15.0, 1.0),
    "crack": (["--sound", "break/rock"], 64, -13.0, 1.0),
    "flip": (["--recipe", "rocks_tumbling"], 65, -13.0, 4.5),
    "deliver": (["--sound", "coin/bright", "--voice", "marimba"], 66, -14.0, 0.9),
    "ui_move": (["--sound", "tick/wood"], 71, -24.0, 0.12),
    "ui_confirm": (["--sound", "success/fifth", "--voice", "marimba"], 72, -17.0, 0.6),
    "ui_back": (["--sound", "back/step", "--voice", "marimba"], 73, -19.0, 0.3),
    "ui_error": (["--sound", "error/fall", "--voice", "marimba"], 74, -17.0, 0.5),
    "ui_ready": (["--sound", "success/rise", "--voice", "marimba"], 75, -16.0, 0.8),
    "danger": (["--sound", "warning/pulse", "--voice", "marimba", "--pitch", "A5"], 81, -12.0, 0.7),
}


def render(want, seed, folder):
    """Chama o Earshot e devolve as amostras mono em -1..1."""
    path = Path(folder) / "take.wav"
    args = want
    if isinstance(want, dict):
        source = Path(folder) / "recipe.json"
        source.write_text(json.dumps(want))
        args = ["--recipe", str(source)]
    command = ["earshot", "make", *args, "--seed", str(seed), "--mono", "-o", str(path)]
    subprocess.run(command, check=True, capture_output=True, stdin=subprocess.DEVNULL)
    # O Earshot grava PCM de 24 bits, que o módulo wave só entrega como bytes.
    with wave.open(str(path), "rb") as file:
        assert (file.getframerate(), file.getnchannels(), file.getsampwidth()) == (RATE, 1, 3)
        data = file.readframes(file.getnframes())
    return [
        int.from_bytes(data[i : i + 3], "little", signed=True) / 2**23
        for i in range(0, len(data), 3)
    ]


def db(value):
    return 20 * math.log10(max(value, 1e-9))


def rms(samples):
    return math.sqrt(sum(s * s for s in samples) / max(len(samples), 1))


def loudest(samples, window=RATE // 20):
    starts = range(0, max(len(samples) - window, 0) + 1, window // 4)
    return max(rms(samples[i : i + window]) for i in starts)


def loop(samples, length):
    """Sobrepõe a sobra do fim ao começo, com potência constante: a emenda vira áudio contínuo."""
    frames, fade = int(length * RATE), RATE
    skip = RATE // 2  # o começo do Earshot entra com as camadas ainda se formando
    part = samples[skip : skip + frames + fade]
    assert len(part) == frames + fade, "render curto demais para a repetição"
    out = part[:frames]
    for i in range(fade):
        angle = math.pi / 2 * i / fade
        out[i] = part[i] * math.sin(angle) + part[frames + i] * math.cos(angle)
    return out


def level(samples, low=0.5, high=2.0):
    """Aplana o volume em janelas de 0,5 s: um acento isolado entregaria a repetição,
    e no jogo o volume vem da inclinação."""
    hop, total = RATE // 4, len(samples)
    count = total // hop
    target = rms(samples)
    gains = []
    for n in range(count):
        window = [samples[(n * hop - hop // 2 + i) % total] for i in range(hop * 2)]
        gains.append(min(max(target / max(rms(window), 1e-9), low), high))
    out = []
    for i, sample in enumerate(samples):
        position = i / total * count - 0.5
        left = math.floor(position)
        mix = position - left
        out.append(sample * (gains[left % count] * (1 - mix) + gains[(left + 1) % count] * mix))
    return out


def trim(samples, length):
    peak = max(abs(s) for s in samples)
    over = [i for i, s in enumerate(samples) if abs(s) > peak * 0.01]
    start = max(over[0] - RATE // 1000, 0)
    out = samples[start : min(over[-1] + 1, start + int(length * RATE))]
    cut = start + len(out) < over[-1]
    head, tail = RATE // 1000, min(len(out) // 3 if cut else RATE // 50, len(out) // 3)
    for i in range(head):
        out[i] *= i / head
    for i in range(tail):
        out[-1 - i] *= i / tail
    return out


def gain_to(samples, target_db, looping):
    """Leva ao volume pedido; o que passar do teto é arredondado, sem corte seco."""
    measure = rms if looping else loudest
    ceiling = 10 ** (CEILING_DB / 20)
    knee = ceiling * 0.6
    gain = 10 ** (target_db / 20) / measure(samples)
    for _ in range(3):
        out = []
        for s in samples:
            value = s * gain
            if abs(value) > knee:
                over = math.tanh((abs(value) - knee) / (ceiling - knee))
                value = math.copysign(knee + (ceiling - knee) * over, value)
            out.append(value)
        gain *= 10 ** (target_db / 20) / measure(out)
    return out


def write(path, samples):
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(array.array("h", [round(s * 32767) for s in samples]).tobytes())


def main(names):
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names or SOUNDS:
        want, seed, target, length = SOUNDS[name]
        looping = name.endswith("_loop")
        with tempfile.TemporaryDirectory() as folder:
            samples = render(want, seed, folder)
        if looping:
            # o rangido é nivelado só de leve: os gemidos são o que o separa de um chiado
            limits = (0.7, 1.4) if name == "creak_loop" else (0.5, 2.0)
            samples = level(loop(samples, length), *limits)
        else:
            samples = trim(samples, length)
        samples = gain_to(samples, target, looping)
        write(OUT / f"{name}.wav", samples)
        print(f"{name}: {len(samples) / RATE:.3f} s, pico {db(max(map(abs, samples))):.1f} dBFS")


if __name__ == "__main__":
    main(sys.argv[1:])
