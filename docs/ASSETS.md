# Assets — Templo Torto (Tippy Temple)

Lista de produção e registro de origem. Arquivo sem linha aqui não entra no jogo. A coluna IA alimenta a declaração exigida por itch.io e Steam.

Regra: só entra em repositório público o que permite redistribuição do arquivo. Mixamo, Fab, Megascans e Sonniss ficam fora por isso.

## Onde cada coisa é feita

| Tipo | Ferramenta | Original | No jogo |
|---|---|---|---|
| Personagens, relíquias, estátuas, peças do templo | Blockbench 5.2.4 | `art/models/*.bbmodel` | `assets/models/*.glb` |
| Esqueleto ou animação que o Blockbench não resolva | Blender (só se precisar) | `art/models/*.blend` | `assets/models/*.glb` |
| Textura dos modelos | Blockbench | dentro do `.bbmodel` | dentro do `.glb` |
| Paleta e peças da interface | Pixelorama 1.2.4 | `art/ui/*.pxo` | `assets/ui/*.png` |
| Ícones, logo e ícone do aplicativo | Scripts em Python (o logo é renderizado no Chrome sem janela) | `art/ui/icons.py`, `art/ui/render.py` | `assets/ui/` |
| Montagem dos cenários | Editor da Godot | `game/levels/*.tscn` | o mesmo arquivo |
| Efeitos visuais | Partículas da Godot; pixelfx se faltar | `game/fx/` | o mesmo arquivo |
| Efeitos sonoros | Earshot 1.0.0 | `art/audio/generate.py` | `assets/audio/sfx/*.wav` |
| Música | ACE-Step 1.5 (fatia vertical) | pedido em texto, anotado abaixo | `assets/audio/music/*.ogg` |
| Telas e identidade | Figma | `design/` | `ui/` |

## Lista de produção
Status: aprovada em 2026-12-22; escopo do lançamento alterado em 2026-12-22. O estado de cada item está nas tabelas abaixo.
Status: aprovada em 2026-12-22; escopo do lançamento alterado em 2026-12-22. Além do teste de arte, os efeitos sonoros foram produzidos.
Status: aprovada em 2026-12-22; escopo do lançamento alterado em 2026-12-22. Depois do teste de arte, os modelos e as animações da fatia foram produzidos e esperam a revisão final.

Marcos: **teste** (fase 2, feito), **fatia** (fase 4, templo completo com arte), **depois** (atualização após o primeiro lançamento). O primeiro lançamento (fase 5) leva só o Templo do Pino e não tem item além dos de teste e fatia. O protótipo da fase 3 usa blocos sem arte.

### Personagens

| ID | Nome | O que o identifica | Marco | Estado |
|---|---|---|---|---|
| A01 | Cartógrafa | Chapéu largo, mapa nas costas | teste | modelo e 4 animações aprovados; 7 animações da fatia: feito, revisão final pendente |
| A04 | Mergulhador | Capacete redondo de latão | fatia | feito, revisão final pendente |
| A05 | Cozinheira | Panela na cabeça, avental | fatia | feito, revisão final pendente |
| A06 | Carteiro | Boné, bolsa atravessada | fatia | feito, revisão final pendente |

Animações, feitas uma vez e copiadas para os quatro, que têm o mesmo esqueleto:

| Animação | Repete | Marco | Estado |
|---|---|---|---|
| parado (`idle`), andar (`walk`), pegar (`pick`), andar carregando (`carry`) | sim, menos pegar | teste | aprovadas |
| pular (`jump`), cair (`fall`), agachar (`crouch`), soltar (`drop`), empurrar (`push`), escorregar (`slide`), comemorar (`cheer`) | agachar, empurrar, cair, escorregar e comemorar | fatia | feito, revisão final pendente |

### Como encaixar os modelos
Todos os originais são regerados por [`art/generator/`](../art/generator/README.md). Capturas: [personagens](../design/screenshots/modelos/personagens.png), [de frente](../design/screenshots/modelos/frente.png), [poses](../design/screenshots/modelos/poses.png), [peças](../design/screenshots/modelos/pecas.png), [cena](../design/screenshots/modelos/cena.png), [inclinada](../design/screenshots/modelos/cena-inclinada.png), [pino](../design/screenshots/modelos/pino-e-coluna.png) e [janela 4:3](../design/screenshots/modelos/janela-alta.png).

| Modelo | Origem e orientação |
|---|---|
| Personagens | Nos pés, frente para −Z. Pivôs `root`, `body`, `head`, `arm_l`, `arm_r`, `leg_l`, `leg_r` e `hold`; as malhas terminam em `_mesh` |
| Relíquias, estátua, `nivel_bolha`, `corrimao` | Na base. O corrimão tem 2 m e corre em X. No nível, só o nó `bubble` se move |
| `coluna` | Na base; 64 m. Com o capitel à vista, a base precisa ficar abaixo de y = −45 |
| `porta` | Na base, no meio do vão. Vão de 3 m em Z; passa-se no eixo X, como na Arena |
| `ponte_tabua` | No topo da tábua: vai em y = 0, sem deslocamento. Largura de 3,6 m em Z |
| `pino_0` a `pino_3` | Na base; 32 m. Sob o disco, vai em y = −33,1, com o topo escondido dentro do cone. As rachaduras ficam de 21 a 27 m da base, o trecho que a câmera alcança |

### Relíquias, objetos e ferramentas

| ID | Nome | Marco | Estado |
|---|---|---|---|
| A02 | Vaso | teste | aprovado |
| A07 | Máscara de ouro, com base escura e brilho | fatia | feito, revisão final pendente |
| A08 | Estátua empurrável | fatia | feito, revisão final pendente |
| A09 | Coroa | fatia | feito, revisão final pendente |
| A10 | Bota pesada | depois | a fazer |
| A11 | Corda | depois | a fazer |
| A12 | Gancho | depois | a fazer |

### Cenários

| ID | Nome | Marco | Estado |
|---|---|---|---|
| A03 | Fatia de 45 graus do disco; oito cópias fecham o círculo | teste | aprovada |
| A13 | Pino, com três estágios de rachadura | fatia | feito, revisão final pendente |
| A14 | Porta e ponte fixa | fatia | feito, revisão final pendente |
| A15 | Nível de bolha do centro | fatia | feito, revisão final pendente |
| A16 | Colunas de fundo, névoa e horizonte | fatia | feito, revisão final pendente (névoa e horizonte por `game/shaders/backdrop.gdshader`) |
| A17 | Templo Alagado: piso, água e calha | depois | a fazer |
| A18 | Templo de Dois Andares: piso superior e escada | depois | a fazer |

### Efeitos visuais e interface

| ID | Nome | Marco | Estado |
|---|---|---|---|
| F01 | Poeira de passo e de escorregão | fatia | pouso e escorregão: feito, revisão final pendente (`game/fx.gd`); passo a fazer |
| F02 | Poeira e tremor de perigo | fatia | a fazer |
| F03 | Lascas do pino e do templo virando | fatia | pó da rachadura do pino: feito, revisão final pendente; templo virando a fazer |
| F04 | Brilho de relíquia e de entrega | fatia | máscara e entrega: feito, revisão final pendente (`game/fx.gd`) |
| U01 | Logo final em português e inglês, ícone do aplicativo | fatia | feito, revisão final pendente |
| U02 | Ícones: quatro símbolos, relíquias, avisos, teclas e botões | fatia | feito, revisão final pendente |
| U03 | Fontes Fredoka e Nunito (OFL) | fatia | feito, revisão final pendente |

### Sons
Os arquivos estão em `assets/audio/sfx/` (WAV, 48 kHz, mono, 16 bits). Ninguém ouviu nem aprovou ainda: a conferência foi só por medida (`python3 art/audio/measure.py`, que usa o ffmpeg), que não diz se o som agrada nem se parece o que o nome promete. O jogo ainda não toca nenhum deles.

Para gerar de novo: `python3 art/audio/generate.py` (todos) ou com os nomes. O script guarda o pedido, a receita, a semente, o volume e a duração máxima de cada arquivo; a mesma linha gera os mesmos bytes com o Earshot 1.0.0.

| ID | Som | Arquivo | Base no Earshot | Marco | Estado |
|---|---|---|---|---|---|
| S01 | Pedra rangendo, em repetição | `creak_loop` | receita `temple_creak` | fatia | feito, sem escuta humana, revisão final pendente |
| S02 | Passo | `step_1` a `step_4` | `step/stone` | fatia | feito, sem escuta humana, revisão final pendente |
| S03 | Passo com peso | `step_heavy_1` a `step_heavy_3` | `step/concrete` | fatia | feito, sem escuta humana, revisão final pendente |
| S04 | Pegar | `pick` | `pickup/blip` em marimba | fatia | feito, sem escuta humana, revisão final pendente |
| S05 | Soltar | `drop` | receita `set_down` (`plate/set`) | fatia | feito, sem escuta humana, revisão final pendente |
| S06 | Arrastar pedra | `drag_loop` | receita `stone_drag` | fatia | feito, sem escuta humana, revisão final pendente |
| S07 | Escorregar | `slide_loop` | receita `stone_slide` | fatia | feito, sem escuta humana, revisão final pendente |
| S08 | Cair | `fall` | receita `cartoon_fall` (`whoosh/fast`) | fatia | feito, sem escuta humana, revisão final pendente |
| S09 | Rachadura do pino | `crack` | `break/rock` | fatia | feito, sem escuta humana, revisão final pendente |
| S10 | Templo virando | `flip` | receita `rocks_tumbling` | fatia | feito, sem escuta humana, revisão final pendente |
| S11 | Relíquia entregue | `deliver` | `coin/bright` em marimba | fatia | feito, sem escuta humana, revisão final pendente |
| S12 | Botões e avisos da interface | `ui_move`, `ui_confirm`, `ui_back`, `ui_error`, `ui_ready` | `tick/wood`; `success/fifth`, `back/step`, `error/fall` e `success/rise` em marimba | fatia | feito, sem escuta humana, revisão final pendente |
| S13 | Aviso de passar do ângulo de escorregão | `danger` | `warning/pulse` em marimba, nota A5 | fatia | feito, sem escuta humana, revisão final pendente |

| ID | Som | Base no Earshot | Marco | Situação |
|---|---|---|---|---|
| M01 | Música do Templo do Pino, com camada de perigo | ACE-Step 1.5 | fatia | a fazer |
| M02 | Música do menu | ACE-Step 1.5 | fatia | a fazer |
| S01 | Pedra rangendo, em repetição | não existe no catálogo | fatia | montar receita; se ficar ruim, buscar gravação CC0 |
| S02 | Passo | `step/stone` | fatia | tem base |
| S03 | Passo com peso | `step/concrete` | fatia | tem base |
| S04 | Pegar | `pickup/blip` | fatia | tem base |
| S05 | Soltar | `plate/set` | fatia | tem base |
| S06 | Arrastar pedra | `slide/panel` | fatia | aproximado; resolver junto com S01 |
| S07 | Escorregar | `slide/panel` | fatia | aproximado |
| S08 | Cair | `whoosh/fast` | fatia | tem base |
| S09 | Rachadura do pino | `break/rock` | fatia | tem base; pedir pelo nome |
| S10 | Templo virando | receita `rocks_tumbling` | fatia | tem base |
| S11 | Relíquia entregue | `coin/bright` | fatia | tem base |
| S12 | Botões e avisos da interface | conjunto `ui` | fatia | a testar |
| M01 | Música do Templo do Pino, com camada de perigo | ACE-Step 1.5; a camada é percussão feita por script | fatia | feito, sem escuta humana, revisão final pendente |
| M02 | Música do menu | ACE-Step 1.5 | fatia | feito, sem escuta humana, revisão final pendente |
| M03, M04 | Música dos outros dois templos | ACE-Step 1.5 | depois | a fazer |

### Resultado do teste de arte
Os três modelos foram criados no Blockbench, exportados em `.glb` e abertos na Godot 4.7.2 com textura e animação, em três tamanhos de janela: [1280 × 720](../design/screenshots/teste-de-arte/janela-1280x720.png), [1920 × 1080](../design/screenshots/teste-de-arte/janela-1920x1080.png) e [3024 × 1964](../design/screenshots/teste-de-arte/janela-3024x1964.png). O [vídeo](../design/screenshots/teste-de-arte/andar-e-pegar.mp4) mostra andar, pegar e carregar. A inclinação do vídeo é encenada, não é a regra do jogo.

## Origem e licença

| Arquivo | Autor / fonte | Licença | IA | Alterações |
|---|---|---|---|---|
| `art/models/cartografa.bbmodel`, `assets/models/cartografa.glb` | Projeto | Direitos reservados | Sim: modelo, textura e animação gerados por script escrito pelo Claude (`art/generator/`) e executado no Blockbench | Sete animações novas; cubos renomeados com `_mesh`, sem mudar a aparência |
| `art/models/vaso.bbmodel`, `assets/models/vaso.glb` | Projeto | Direitos reservados | Sim, mesmo processo | |
| `art/models/fatia_disco.bbmodel`, `assets/models/fatia_disco.glb` | Projeto | Direitos reservados | Sim, mesmo processo | |
| `assets/audio/sfx/*.wav`, `art/audio/*.py` | Projeto, gerado com o [Earshot](https://github.com/Leonxlnx/earshot) 1.0.0 (código MIT); gravações de origem na tabela abaixo | Direitos reservados. A licença do Earshot diz que o que ele gera é de quem gerou, livre para qualquer uso e sem crédito; as gravações de origem são CC0 | Sim: pedidos, receitas e scripts escritos pelo Claude. O Earshot sintetiza por código e a partir de modelos de gravações; nenhum modelo gera áudio | Corte, volume, teto de pico e emenda por `art/audio/generate.py` |
| `art/models/mergulhador.bbmodel`, `assets/models/mergulhador.glb`, `art/models/cozinheira.bbmodel`, `assets/models/cozinheira.glb`, `art/models/carteiro.bbmodel`, `assets/models/carteiro.glb` | Projeto | Direitos reservados | Sim: modelo, textura e animação gerados por script escrito pelo Claude (`art/generator/`) e executado no Blockbench | |
| `art/models/mascara.bbmodel`, `assets/models/mascara.glb`, `art/models/coroa.bbmodel`, `assets/models/coroa.glb`, `art/models/estatua.bbmodel`, `assets/models/estatua.glb` | Projeto | Direitos reservados | Sim: modelo e textura gerados por script escrito pelo Claude (`art/generator/`) e executado no Blockbench | |
| `art/models/pino_0.bbmodel`, `assets/models/pino_0.glb`, `art/models/pino_1.bbmodel`, `assets/models/pino_1.glb`, `art/models/pino_2.bbmodel`, `assets/models/pino_2.glb`, `art/models/pino_3.bbmodel`, `assets/models/pino_3.glb`, `art/models/porta.bbmodel`, `assets/models/porta.glb`, `art/models/ponte_tabua.bbmodel`, `assets/models/ponte_tabua.glb`, `art/models/corrimao.bbmodel`, `assets/models/corrimao.glb`, `art/models/nivel_bolha.bbmodel`, `assets/models/nivel_bolha.glb`, `art/models/coluna.bbmodel`, `assets/models/coluna.glb` | Projeto | Direitos reservados | Sim: modelo e textura gerados por script escrito pelo Claude (`art/generator/`) e executado no Blockbench | |
| `design/brand/b00-*.png`, `design/screenshots/teste-de-arte/*`, `design/screenshots/modelos/*` | Projeto | Direitos reservados | Sim: cena da Godot escrita pelo Claude | |
| `design/prototypes/telas.html`, `design/screenshots/prototipo/*` | Projeto | Direitos reservados | Sim: protótipo escrito pelo Claude; o fundo é a `b00-cena.png` embutida | |
| `design/brand/b00-*.png`, `design/screenshots/teste-de-arte/*` | Projeto | Direitos reservados | Sim: cena da Godot escrita pelo Claude | |
| `design/screenshots/jogo/*` | Projeto | Direitos reservados | Sim: cena da Godot escrita pelo Claude | Regerado por `tests/visual/game_shots.tscn` |
| `art/ui/icons.py`, `assets/ui/icons/*.png` | Projeto | Direitos reservados | Sim: desenho escrito pelo Claude em um script Python | |
| `art/ui/render.py`, `assets/ui/logo_pt.png`, `assets/ui/logo_en.png`, `assets/ui/app_icon.png`, `design/screenshots/interface/*` | Projeto | Direitos reservados | Sim: SVG escrito pelo Claude e renderizado no Chrome | Letras em Fredoka |
| `assets/fonts/Fredoka.ttf` | [The Fredoka Project Authors](https://raw.githubusercontent.com/google/fonts/main/ofl/fredoka/Fredoka%5Bwdth%2Cwght%5D.ttf) | [OFL 1.1](../assets/fonts/OFL-Fredoka.txt) | Não | Só o nome do arquivo. SHA-256 `2ba02e68b152868aef9ba28e24b3648c7d457fe6f25c761f2c2c53fb61a73fc8` |
| `assets/fonts/Nunito.ttf` | [The Nunito Project Authors](https://raw.githubusercontent.com/google/fonts/main/ofl/nunito/Nunito%5Bwght%5D.ttf) | [OFL 1.1](../assets/fonts/OFL-Nunito.txt) | Não | Só o nome do arquivo. SHA-256 `bb55a5ca5c2042335b3991af27c4d0705d0ef41cac6164ac737fd8f2a1e85207` |
| `assets/fonts/OFL-Fredoka.txt`, `assets/fonts/OFL-Nunito.txt` | [Fredoka](https://raw.githubusercontent.com/google/fonts/main/ofl/fredoka/OFL.txt), [Nunito](https://raw.githubusercontent.com/google/fonts/main/ofl/nunito/OFL.txt) | OFL 1.1 | Não | Nenhuma; vão dentro dos três pacotes. SHA-256 `5c9e7eee5c6b25f4b05b8d53b2e470ea4962f9ced742d044a98f7d95d1375bab` e `580df76c95a1ec5ab878ceb25bb3d85c6a076804e9c970c8c6972aea775fdf65` |
| `assets/audio/music/temple.ogg`, `assets/audio/music/menu.ogg` | Projeto, gerado com o ACE-Step 1.5 | Direitos reservados; programa e modelos com licença MIT | Sim: pedidos e sementes em `art/music/generate.py` | Corte em repetição e volume por `art/music/loop.py` |
| `assets/audio/music/temple_danger.ogg` | Projeto | Direitos reservados | Sim: percussão sintetizada por script escrito pelo Claude, sem modelo de música | |

### Gravações por trás dos efeitos
O Earshot não distribui áudio: guarda números tirados de gravações CC0 e as toca como variações. A lista completa, por gravação, está nos `CREDITS.md` instalados com ele (`earshot/data/resyn/` e `earshot/data/notes/`). O CC0 não exige crédito.

| Design usado | Arquivos | Gravações (todas CC0 1.0) |
|---|---|---|
| `door/creak` | `creak_loop` | BigSoundBank "Creaking Door #2" e "#8"; Kenney "rpg-audio/creak2" |
| `step/concrete` | `step_heavy_*` | BigSoundBank "Footsteps, Shoe on Concrete" e "Step, Shoe on Stone Staircase" |
| `plate/set` | `drop` | BigSoundBank "Large Plate, set on Table" e "Small plate, set on table" |
| `whoosh/fast` (usa `whoosh/stick`) | `fall` | qubodup "SWOSH-01" e "swosh-08"; BigSoundBank "Whoosh #5" e "#10"; zapsplat.com "Fast whoosh, bamboo swoosh through air, version 2" (publicada no Freesound como CC0) |
| `slide/sweep` (usa `broom/sweep`) | `slide_loop` | BigSoundBank "Straw broom" |
| voz marimba | `pick`, `deliver`, `ui_confirm`, `ui_back`, `ui_error`, `ui_ready`, `danger` | Versilian Studios, VCSL |

Os demais designs (`break/rock`, `step/gravel`, `step/stone`, `rumble/quake`, `tick/wood`) e o ruído das receitas são síntese por código.

Fontes já verificadas como CC0, se faltar algo pronto: Kenney, KayKit, Quaternius, Poly Haven. No Freesound, só CC0 ou CC BY, com crédito.
