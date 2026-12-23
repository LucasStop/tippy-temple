"""Gera as candidatas de música com o ACE-Step 1.5.

Uso: python generate.py <pasta do ACE-Step> <pasta de saída> [faixa] [semente ...]
A pasta do ACE-Step precisa ter os modelos em checkpoints/ (ver README.md).
"""

import json
import shutil
import sys
from pathlib import Path

SEEDS = [11, 23, 42, 77]
TRACKS = {
    "temple": {
        "caption": (
            "playful sunny adventure video game music, instrumental, bouncy marimba and kalimba melody, "
            "pizzicato strings, ukulele, light hand percussion, shakers and woodblocks, warm upright bass, "
            "comic and curious mood, steady tempo, clean mix, seamless looping background music"
        ),
        "bpm": 108,
        "keyscale": "C major",
        "duration": 100,
    },
    "menu": {
        "caption": (
            "relaxed sunny video game menu music, instrumental, gentle kalimba and soft marimba melody, "
            "warm ukulele chords, soft flute, light shaker, ancient temple in the sky, cozy and inviting, "
            "steady tempo, clean mix, seamless looping background music"
        ),
        "bpm": 88,
        "keyscale": "F major",
        "duration": 80,
    },
}


def main() -> None:
    root, out = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    names = [sys.argv[3]] if len(sys.argv) > 3 else list(TRACKS)
    seeds = [int(s) for s in sys.argv[4:]] or SEEDS
    from acestep.handler import AceStepHandler
    from acestep.inference import GenerationConfig, GenerationParams, generate_music
    from acestep.llm_inference import LLMHandler

    model = AceStepHandler()
    status, ok = model.initialize_service(project_root=str(root), config_path="acestep-v15-turbo", device="auto")
    print(status)
    if not ok:
        sys.exit(1)
    out.mkdir(parents=True, exist_ok=True)
    for name in names:
        for seed in seeds:
            params = GenerationParams(
                lyrics="[Instrumental]", instrumental=True, timesignature="4",
                thinking=False, use_cot_metas=False, use_cot_caption=False, use_cot_language=False,
                inference_steps=8, seed=seed, **TRACKS[name],
            )
            config = GenerationConfig(batch_size=1, use_random_seed=False, seeds=[seed], audio_format="wav")
            result = generate_music(model, LLMHandler(), params, config, save_dir=str(out / "raw"))
            if not result.success:
                sys.exit(f"{name} {seed}: {result.error}")
            shutil.move(result.audios[0]["path"], out / f"{name}_{seed}.wav")
            print(json.dumps({"track": name, "seed": seed, "time": result.extra_outputs.get("time_costs")}, default=str))


if __name__ == "__main__":
    main()
