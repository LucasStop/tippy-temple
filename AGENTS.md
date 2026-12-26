# Templo Torto (Tippy Temple)

Contexto do projeto para a CLI de IA. Regras globais em `~/.claude/CLAUDE.md` valem; aqui só o específico do repo. `CLAUDE.md` e `GEMINI.md` são symlinks para este arquivo.

## O que é
Jogo cooperativo online para Mac, Windows e Linux: 2 a 4 amigos saqueiam um templo equilibrado num pino, e o peso de cada um inclina o chão. Regras em docs/GDD.md.
Perfil: jogo · Stack: Godot 4.7.2 (GDScript tipado) (ver `.projeto.yml`)

## Documentação (ler antes de mexer)
- [docs/PRD.md](docs/PRD.md): problema, histórias e critérios de aceite
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): partes do sistema e decisões (ADR em docs/adr/)
- [docs/TESTING.md](docs/TESTING.md): quais testes valem para cada parte e como rodar
- [DESIGN.md](DESIGN.md): design system
- [design/telas.md](design/telas.md): inventário de telas e aprovação

## Regras de fluxo
- Mudança de comportamento atualiza PRD/ARCHITECTURE/TESTING no mesmo PR.
- Teste no nível certo conforme `docs/TESTING.md`; bug corrigido ganha teste de regressão.
- Estratégia de testes e arquitetura precisam de "aprovado em AAAA-MM-DD" (Lucas) antes da implementação.
- Perfil jogo: `docs/GDD.md` define as regras do jogo; número de balanceamento mora em dado, nunca espalhado no código.
- Arte: original editável em `art/`, exportado em `assets/`. Todo arquivo de terceiro ou gerado por IA entra em `docs/ASSETS.md` com origem, licença e uso de IA no mesmo PR. Só entra asset que permita redistribuição.
- Protótipo antes da produção (Lucas, 2026-12-26): mecânica nova ganha primeiro um protótipo, testado pelo agente no Mac e no Nitro, com o resultado na issue dela. Só depois é programada para valer. O teste do Lucas não trava.
- Protótipo cinza (blocos sem arte, sem menu) não conta como tela. Menu, HUD, lobby e opções contam: precisam da B00 e de protótipo em `design/telas.md`. Exceção autorizada pelo Lucas em 2026-12-23, só até o primeiro lançamento: a tela pode ser implementada antes da aprovação, com status `implementada, revisão final pendente`; só o Lucas marca `aprovada`.
- Regra do jogo não depende de cena nem de rede; efeito visual nunca altera o estado do jogo.

## Comandos
- Instalar: `uv tool install --python 3.11 gdtoolkit==4.8.0 && lefthook install`
- Biblioteca da Epic (opcional, só para jogar online): `addons/epic-online-services-godot/download.sh`, depois `godot --headless --path . --import`
- Dev: `godot --path .`
- Build: `tests/export.sh macOS` (ou `Windows`, `Linux`); sai em `build/`
- Testes: `tests/run.sh` · E2E: `tests/e2e/two_players.sh`
- Lint/typecheck: `gdlint core net game ui tests && gdformat --check core net game ui tests`

## Convenções
- Godot 4.7.2 fixa: não abrir o projeto em outra versão (a engine reescreve arquivos). GDScript com tipo em toda variável, parâmetro e retorno.
- Pastas: `core/` (regras puras, sem nó de cena), `net/` (única que conhece o transporte), `game/` (cenas), `native/` (código C, só onde a Godot não alcança; o binário gerado é commitado), `ui/`, `tests/`, `addons/` (terceiros, versão fixa, não editar).
- Commitar `project.godot`, `.tscn`, `.tres`, `.import` e `.uid`; nunca `.godot/`. Rodar `godot --headless --path . --import` depois de clonar.
- Addon roda código no editor: ler antes de instalar e registrar versão no ADR.
- `export_presets.cfg` vai para o git sem credencial; senha de assinatura fica fora.
- Peso, inclinação e fim de partida são decididos só no host. O cliente envia comandos, nunca resultado.
- Ângulo em graus nos dados e na documentação, radiano só na chamada da engine.

## Notas do projeto
- As variáveis `EOS_*` do `.env.example` são da Epic. Valor real nunca entra no git nem em log.
- O CI não tem placa de vídeo: visual e desempenho são conferidos em máquina real.
- A imagem do jogo é desenhada em 360 linhas e ampliada por número inteiro (`DESIGN.md` §3.1).
