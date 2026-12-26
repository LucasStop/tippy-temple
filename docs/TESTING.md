# Estratégia de testes — Templo Torto (Tippy Temple)

Decisão de quais testes valem para cada parte do projeto. Catálogo de tipos e matriz default: `~/.claude/TESTES.md`. Partes definidas em [ARCHITECTURE.md](ARCHITECTURE.md). Estratégia aprovada pelo Lucas antes da implementação.

Status: aprovada em 2026-12-22

## 1. Formato da suíte
- Formato: Pirâmide com protótipo jogável
- Por quê: Regras puras concentram o cálculo e são baratas de testar; física e rede pedem teste de cena e de duas instâncias; diversão e sensação de controle só gente jogando valida. Desde 2026-12-26 isso não trava: o agente testa o funcionamento no Mac e no Nitro, e a diversão fica anotada como não testada até o Lucas ou outra pessoa jogar.

## 2. Testes por parte

Preencher uma linha por parte listada em ARCHITECTURE.md. Tipos: estático, unitário, componente, integração, API, contrato, E2E, aceitação, visual, desempenho, segurança, acessibilidade, migração.

| Parte | Risco principal | Tipos aplicados | Ferramenta | Roda em | Fora de escopo e motivo |
|---|---|---|---|---|---|
| Regras do jogo | Cálculo, pontuação ou condição de fim errada | estático, unitário | gdUnit4 | local, PR | |
| Cenas, personagem e física | Atravessar o chão, controle quebrado | componente, integração | gdUnit4 scene runner | PR | Sensação de controle é validada em playtest |
| Rede e salas | Dessincronia, queda, sala que não abre | integração, E2E com duas instâncias | gdUnit4 (sala ENet e outro transporte; lista da sala em `tests/game/lobby_test.gd` e chamadas do menu em `tests/game/room_test.gd`; sala da Epic com serviço de mentira); `tests/e2e/two_players.sh` (2 e 4 instâncias, sala do menu começada pelo host com 2 de 4, sala reaberta no mesmo processo com os papéis trocados, host morto, convidado morto com outro entrando no meio e jogando a rodada seguinte, argumentos inválidos, 100 ms; falha por salto acima de 0,5 m, e `two_players.sh jump` prova que pega 1 m; no CI, `two_players.sh report` só relata o salto, que ainda oscila com a carga da máquina, ver #10); `tests/e2e/session_drop.py`; `tests/e2e/capacity_test.gd` (`--players=N` é teto) | PR (local simulado), manual entre redes | Serviço real nunca roda no PR |
| Progresso salvo | Perda ou corrupção do arquivo, versão antiga | unitário, integração, migração | gdUnit4 com cena e arquivo temporário (sem janela o jogo não toca no `user://progress.json`); gdUnit4 abrindo saves de versões antigas de `tests/fixtures/` | local, PR | |
| Interface (menu, HUD, lobby) | Divergência do protótipo, controle inacessível | componente, visual, acessibilidade | gdUnit4 scene runner; `tests/ui/interface_test.gd` (foco, teclado, direcional, analógico, voltar, diálogos de queda, escala), `tests/ui/lobby_screens_test.gd` (criar, entrar e lobby, com `tests/ui/fake_main.gd`), `tests/ui/options_test.gd` (opções na hora e gravadas, escuta de tecla e botão, conflito, restaurar, rolagem), `tests/ui/hud_test.gd` (HUD, pausa, confirmar saída e fim, sobre um templo de verdade), `tests/ui/button_icons_test.gd` (ícone por família, troca ao vivo) e `tests/ui/texts_test.gd` (toda chave em pt_BR e en); `tests/visual/capture_ui.sh --state=<estado> --lang=<pt_BR|en> --text=<100|125|150> --size=<LxA> --out=<png>` grava a tela em janela real, comparada à mão com o aprovado; `tests/visual/flow_ui.sh <pasta>` leva duas janelas com `--enet`, só pelo teclado, do menu à partida, ao fim, à pausa, à queda do host e a uma sala nova, e grava as telas (local, não roda no CI); checagem manual: contraste, remapear teclas, reduzir movimento | PR, passada manual antes de release | |
| Arte e áudio | Licença ausente, arquivo quebrado | estático, componente, visual | `tests/game/models_test.gd` (modelos carregam, tamanho, esqueleto, frente para −Z; cada animação mexe o boneco sem atravessar o chão nem a cabeça; sapatas da porta sem face coincidente); `tests/game/art_test.gd` (animação, rachadura e pouco movimento a partir do estado replicado, vão da porta livre dos postes); `godot --path . res://tests/visual/game_shots.tscn` (só na máquina local, abre janela: regrava `design/screenshots/jogo/`; `-- --only=turns` para um grupo, `-- --fps` mede criação do templo e quadros por segundo); captura de tela comparada à mão com o aprovado; `tests/core/danger_test.gd` (níveis de perigo e folga), `tests/game/temple_sound_test.gd` (cada som sai do estado replicado, uma vez), `tests/game/music_test.gd` (faixas e camada de perigo), `tests/game/main_sound_test.gd` (música conforme a partida), `tests/ui/ui_sound_test.gd` (sons dos botões); `tests/game/sfx_test.gd` (efeitos carregam, formato e só `*_loop` repete); `python3 art/audio/measure.py` (só na máquina local: pico, volume, loudness, silêncio inicial, emenda, duração e gemidos do rangido); `tests/ui/fonts_test.gd` (acentos do português nas fontes, tamanho de ícones e logos); `art/ui/icons.py` confere nomes, cantos e repetidos ao gerar | PR, manual | Escuta e gosto ficam com gente |
| Controle USB no Mac (`native/xpad/`) | Botão trocado, controle que some ao religar | integração, manual | `tests/game/usb_pad_test.gd`; aparelho real | PR, manual | O CI não tem aparelho; sem janela a leitura USB fica desligada |
| Desempenho | Queda de quadros | desempenho | monitores da Godot em máquina real | manual em máquina real | CI não tem placa de vídeo |
| Exportação | Build não abre em um dos sistemas | smoke | `tests/export.sh` exporta e confere os arquivos; o CI confere o SDK da Epic em cada pacote e abre o build de Linux sem janela; `tests/game/main_test.gd` abre a cena principal | PR (exporta), release (abre em máquina real) | |
| Diversão | Jogo correto e chato | aceitação, exploratório | playtest com roteiro | fim de cada marco | Não automatizável |

"Roda em": local (pré-commit ou sob demanda), PR (CI bloqueante), deploy (smoke pós-deploy), nightly (agendado).

## 3. Testes do projeto inteiro
- Estático: gdlint + gdformat + avisos de tipagem da Godot + gitleaks, no `lefthook.yml` e no CI.
- Smoke: o projeto importa sem erro e a cena principal abre em modo headless, no CI. Antes de cada lançamento, o build abre em máquina real nos três sistemas.
- Regressão: a suíte completa roda em todo PR. Bug corrigido entra com teste que falha antes da correção, no mesmo PR.
- Aceitação: cada história do `PRD.md` tem ao menos um teste (ou checagem manual descrita) ligado ao critério de aceite. Mapa em [Rastreabilidade](#5-rastreabilidade).
- Exploratório: sessão de 30 a 60 minutos com testadores no fim de cada marco, usando as perguntas da seção 13 do [GDD](GDD.md).
- Não funcionais: desempenho (monitores da Godot em máquina real; meta de 60 quadros por segundo no Mac M4 Pro e no Nitro; em 2026-12-23, 156 no Mac em 1920 × 1080 e 131 a 144 no Nitro), segurança (gitleaks + versão fixa e leitura de todo addon), acessibilidade (checagem manual: contraste, remapear teclas, reduzir movimento), compatibilidade (macOS Apple Silicon, Windows 11 e Linux x86_64).

## 4. Regras
- Cada teste no nível mais baixo que pega o defeito; sem repetir caso de borda entre níveis.
- Teste de regra de negócio nasce antes ou junto do código (TDD, `/tdd`).
- Dependência externa nunca é real nos testes automatizados de PR: usar fake, stub ou servidor de teste. Produção nunca.
- Dados de teste: arquivos fixos em `tests/fixtures/`, sem dado pessoal real.
- Flaky: corrigir ou quarentenar com issue em até 1 semana; nunca reexecutar até passar.
- Cobertura: gate de 100% dos arquivos com teste próprio sobre `core/` (a Godot não mede linhas cobertas nesta stack, então a regra é por arquivo). Cobertura é alarme, não meta.
- Teste visual/E2E de tela referencia o protótipo aprovado em `design/telas.md`.

## 5. Rastreabilidade

| História (PRD) | Critério de aceite | Teste(s) | Nível |
|---|---|---|---|
| US-01 | Inclinação bate com a tabela do GDD | `tests/core/tilt_test.gd` | unitário |
| US-02 | 60 s no chão inclinado sem atravessar; escorrega e firma | `tests/game/player_test.gd` | integração |
| US-03 | Uma relíquia por vez; estátua só anda empurrada ou puxada e escapa acima do escorregão | `tests/game/carry_test.gd` | integração |
| US-04 | Vitória, fuga e derrota com ouro certo; nova partida 5 s depois do fim | `tests/core/match_test.gd`, `tests/game/round_test.gd` | unitário e integração |
| US-05 | Volta em 8 s sem carga; relíquia se perde, estátua fica | `tests/game/respawn_test.gd` | integração |
| US-06 | Cinco partidas a 100 ms; duas redes | `tests/e2e/two_players.sh five` (cerca de 1 min, só na máquina local) e roteiro manual | E2E e manual |
| US-07 | Queda de convidado e de host | convidado: `tests/game/leave_test.gd` (no templo) e `tests/e2e/two_players.sh` (morto carregando, os outros vencem); host: `tests/e2e/two_players.sh`; os dois lados: `tests/e2e/session_drop.py`; sair e abrir outra sala no mesmo processo: `tests/game/main_test.gd`, `tests/net/eos_test.gd` e `tests/e2e/two_players.sh` | integração e E2E |
| US-08 | Código, sala cheia, código errado | `tests/ui/lobby_test.gd` | componente |
| US-09 | Aviso sonoro e visual juntos | `tests/game/temple_sound_test.gd` (som e legenda) e `tests/ui/hud_test.gd` (aviso, nível e seta nos oito giros da câmera) | integração |
| US-10 | Opções persistem; todo texto tem as duas línguas | `tests/game/options_test.gd` (arquivo e valores), `tests/game/toggle_test.gd` (alternar); tela: `tests/ui/options_test.gd` | integração e componente |
| US-11 | Qualquer controle ligado funciona; trocar para ele no meio da partida; ícones de botão mudam | `tests/game/controls_test.gd`, `tests/game/usb_pad_test.gd`, `tests/game/input_device_test.gd`, `tests/ui/button_icons_test.gd` e roteiro manual | integração, componente e manual |
| US-12 | Gravação interrompida e versão antiga; versão mais nova não é sobrescrita; arquivo com versão e só o ouro | `tests/game/save_test.gd` | integração e migração |
| US-13 | Vencer libera o próximo templo (depois do lançamento) | `tests/core/progress_test.gd` | unitário |
| US-14 | Abrir em computador limpo dos três sistemas | roteiro manual | manual |
| US-15 | Esc e Start acionam a pausa; a tecla pode ser trocada | `tests/game/controls_test.gd` (entradas e troca), `tests/ui/hud_test.gd` (abre, solta os controles, volta das opções) | componente |
| US-16 | Lugar apontado aparece para todos; o host confere o pedido; a tecla pode ser trocada | `tests/game/controls_test.gd` (entradas e troca), `tests/game/ping_test.gd`, E2E com duas instâncias | integração e E2E |
| US-17 | Coroa pesa 1,5, anda a 3,5 m/s e conta como entregue; o templo com ela é vencível com 2, 3 e 4 | `tests/game/carry_test.gd`, `tests/game/delivery_plan_test.gd` | integração |

## 6. Comandos

```bash
tests/run.sh    # unitário + componente + integração
tests/export.sh macOS        # smoke de exportação (ou Windows, Linux)
tests/e2e/two_players.sh     # E2E
tests/prototype/telas_test.sh  # regressões do protótipo HTML das telas (Chrome sem janela, só local)
tests/playtest_kit.sh        # licença com a parte da Epic e avisos da Godot
tests/playtest_build.sh .env # pacotes de Windows, macOS e Linux, com as chaves da Epic dentro
gdlint core net game ui tests && gdformat --check core net game ui tests    # estático
```

## 7. Pronto (Definition of Done) para PR
- [ ] Testes novos ou alterados cobrem a mudança no nível certo
- [ ] Suíte completa verde no CI
- [ ] Bug corrigido tem teste de regressão
- [ ] Tela nova ou alterada tem protótipo aprovado e teste (E2E/visual/a11y) conforme a tabela da seção 2
- [ ] Este arquivo atualizado se a estratégia mudou
