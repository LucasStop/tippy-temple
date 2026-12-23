# Assets — Templo Torto (Tippy Temple)

Lista de produção e registro de origem. Arquivo sem linha aqui não entra no jogo. A coluna IA alimenta a declaração exigida por itch.io e Steam.

Regra: só entra em repositório público o que permite redistribuição do arquivo. Mixamo, Fab, Megascans e Sonniss ficam fora por isso.

## Onde cada coisa é feita

| Tipo | Ferramenta | Original | No jogo |
|---|---|---|---|
| Personagens, relíquias, estátuas, peças do templo | Blockbench 5.2.4 | `art/models/*.bbmodel` | `assets/models/*.glb` |
| Esqueleto ou animação que o Blockbench não resolva | Blender (só se precisar) | `art/models/*.blend` | `assets/models/*.glb` |
| Textura dos modelos | Blockbench | dentro do `.bbmodel` | dentro do `.glb` |
| Paleta, ícones e peças da interface | Pixelorama 1.2.4 | `art/ui/*.pxo` | `assets/ui/*.png` |
| Montagem dos cenários | Editor da Godot | `game/levels/*.tscn` | o mesmo arquivo |
| Efeitos visuais | Partículas da Godot; pixelfx se faltar | `game/fx/` | o mesmo arquivo |
| Efeitos sonoros | Earshot 1.0.0 | pedido em texto, anotado abaixo | `assets/audio/sfx/*.wav` |
| Música | ACE-Step 1.5 (fatia vertical) | pedido em texto, anotado abaixo | `assets/audio/music/*.ogg` |
| Telas e identidade | Figma | `design/` | `ui/` |

## Lista de produção
Status: aprovada em 2026-12-22; escopo do lançamento alterado em 2026-12-22. Nada além do teste de arte foi produzido.

Marcos: **teste** (fase 2, feito), **fatia** (fase 4, templo completo com arte), **depois** (atualização após o primeiro lançamento). O primeiro lançamento (fase 5) leva só o Templo do Pino e não tem item além dos de teste e fatia. O protótipo da fase 3 usa blocos sem arte.

### Personagens

| ID | Nome | O que o identifica | Marco | Estado |
|---|---|---|---|---|
| A01 | Cartógrafa | Chapéu largo, mapa nas costas | teste | modelo e 4 animações aprovados |
| A04 | Mergulhador | Capacete redondo de latão | fatia | a fazer |
| A05 | Cozinheira | Panela na cabeça, avental | fatia | a fazer |
| A06 | Carteiro | Boné, bolsa atravessada | fatia | a fazer |

Animações, feitas uma vez e copiadas para os quatro, que têm o mesmo esqueleto:

| Animação | Repete | Marco | Estado |
|---|---|---|---|
| parado (`idle`), andar (`walk`), pegar (`pick`), andar carregando (`carry`) | sim, menos pegar | teste | aprovadas |
| pular, cair, agachar, soltar, empurrar, escorregar, comemorar | agachar, empurrar, cair e escorregar | fatia | a fazer |

### Relíquias, objetos e ferramentas

| ID | Nome | Marco | Estado |
|---|---|---|---|
| A02 | Vaso | teste | aprovado |
| A07 | Máscara de ouro, com base escura e brilho | fatia | a fazer |
| A08 | Estátua empurrável | fatia | a fazer |
| A09 | Coroa | fatia | a fazer |
| A10 | Bota pesada | depois | a fazer |
| A11 | Corda | depois | a fazer |
| A12 | Gancho | depois | a fazer |

### Cenários

| ID | Nome | Marco | Estado |
|---|---|---|---|
| A03 | Fatia de 45 graus do disco; oito cópias fecham o círculo | teste | aprovada |
| A13 | Pino, com três estágios de rachadura | fatia | a fazer |
| A14 | Porta e ponte fixa | fatia | a fazer |
| A15 | Nível de bolha do centro | fatia | a fazer |
| A16 | Colunas de fundo, névoa e horizonte | fatia | a fazer |
| A17 | Templo Alagado: piso, água e calha | depois | a fazer |
| A18 | Templo de Dois Andares: piso superior e escada | depois | a fazer |

### Efeitos visuais e interface

| ID | Nome | Marco | Estado |
|---|---|---|---|
| F01 | Poeira de passo e de escorregão | fatia | a fazer |
| F02 | Poeira e tremor de perigo | fatia | a fazer |
| F03 | Lascas do pino e do templo virando | fatia | a fazer |
| F04 | Brilho de relíquia e de entrega | fatia | a fazer |
| U01 | Logo final em português e inglês, ícone do aplicativo | fatia | esboço |
| U02 | Ícones: quatro símbolos, relíquias, avisos, teclas e botões | fatia | a fazer |
| U03 | Fontes Fredoka e Nunito (OFL) | fatia | a baixar |

### Sons
Testados no Earshot em 2026-12-22, só para saber se ele consegue. Ninguém ouviu nem aprovou ainda, e os arquivos não estão no repositório.

| ID | Som | Base no Earshot | Marco | Situação |
|---|---|---|---|---|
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
| `art/models/cartografa.bbmodel`, `assets/models/cartografa.glb` | Projeto | Direitos reservados | Sim: modelo, textura e animação gerados por script escrito pelo Claude e executado no Blockbench | |
| `art/models/vaso.bbmodel`, `assets/models/vaso.glb` | Projeto | Direitos reservados | Sim, mesmo processo | |
| `art/models/fatia_disco.bbmodel`, `assets/models/fatia_disco.glb` | Projeto | Direitos reservados | Sim, mesmo processo | |
| `design/brand/b00-*.png`, `design/screenshots/teste-de-arte/*` | Projeto | Direitos reservados | Sim: cena da Godot escrita pelo Claude | |
| `assets/audio/music/temple.ogg`, `assets/audio/music/menu.ogg` | Projeto, gerado com o ACE-Step 1.5 | Direitos reservados; programa e modelos com licença MIT | Sim: pedidos e sementes em `art/music/generate.py` | Corte em repetição e volume por `art/music/loop.py` |
| `assets/audio/music/temple_danger.ogg` | Projeto | Direitos reservados | Sim: percussão sintetizada por script escrito pelo Claude, sem modelo de música | |

Fontes já verificadas como CC0, se faltar algo pronto: Kenney, KayKit, Quaternius, Poly Haven. No Freesound, só CC0 ou CC BY, com crédito.
