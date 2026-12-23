# Música

Gerada no Mac com o ACE-Step 1.5 (licença MIT, código `v0.1.8` de `ACE-Music/ACE-Step-1.5`, modelos de `ACE-Music/Ace-Step1.5`, revisão `19671f406d603126926c1b7e2adc169acbcade22`). O programa e os modelos ocupam cerca de 12 GB e não ficam no repositório.

Para gerar de novo, dentro da pasta do ACE-Step instalada com `uv sync`:

```
PYTHONPATH=. .venv/bin/python <repo>/art/music/generate.py . saida temple 404
PYTHONPATH=. .venv/bin/python <repo>/art/music/generate.py . saida menu 77
.venv/bin/python <repo>/art/music/loop.py saida/temple_404.wav temple.ogg 108 temple_danger.ogg
.venv/bin/python <repo>/art/music/loop.py saida/menu_77.wav menu.ogg 88
.venv/bin/python <repo>/art/music/loop.py --check temple.ogg temple_danger.ogg menu.ogg
```

`generate.py` guarda os pedidos e as sementes. `loop.py` acha o trecho que se repete melhor, faz a emenda e cria a camada de perigo, que é percussão sintetizada pelo próprio script com a mesma duração da música: as duas tocam juntas e só o volume da camada muda.
