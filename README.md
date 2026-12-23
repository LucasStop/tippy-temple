# Templo Torto (Tippy Temple)

Jogo 3D cooperativo online em que o templo inclina com o peso de quem está nele. Para Mac, Windows e Linux.

Estado: protótipo cinza jogável por duas a quatro pessoas, com menu, criar sala, entrar por código e lobby. Sem HUD, tela de fim nem opções.

## Documentação
| Documento | Para quê |
|---|---|
| [docs/GDD.md](docs/GDD.md) | Regras, controles, personagens e fases |
| [docs/PRD.md](docs/PRD.md) | Problema, solução, histórias e critérios de aceite |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Partes do sistema, dados, segurança, deploy |
| [docs/TESTING.md](docs/TESTING.md) | Testes por parte, comandos e definição de pronto |
| [docs/PLAYTEST.md](docs/PLAYTEST.md) | Roteiro do teste com jogadores e o resultado |
| [docs/ASSETS.md](docs/ASSETS.md) | Onde cada arte e som é feito, origem e licença |
| [docs/adr/](docs/adr/) | Decisões de arquitetura |
| [DESIGN.md](DESIGN.md) | Design system (tokens, componentes, regras) |
| [design/telas.md](design/telas.md) | Telas, protótipos e status de aprovação |

Perfil: jogo · Stack: Godot 4.7.2 (GDScript tipado)

## Requisitos
- Godot 4.7.2 (exatamente esta versão), `uv`, `lefthook` e `gitleaks`
- Para arte: Blockbench 5.2.4 e Pixelorama 1.2.4

## Começando
```bash
uv tool install --python 3.11 gdtoolkit==4.8.0 && lefthook install
cp .env.example .env   # preencher valores; nunca commitar .env
addons/epic-online-services-godot/download.sh   # EOSG e SDK da Epic (~100 MB)
godot --headless --path . --import   # na primeira vez e depois de baixar o EOSG
godot --path .                                        # abre no menu
godot --path . -- --host --players=2                  # abre a sala
godot --path . -- --join=127.0.0.1                    # entra nela
```
Online, com a biblioteca da Epic e as chaves no ambiente: `--online` cria a sala e mostra o código no título da janela; `--online=CÓDIGO` entra. Nos pacotes de teste, `jogar-online.bat` (Windows) e `jogar-online.command` (Mac) pedem o aceite da licença e perguntam o código.

`--port=` muda a porta (UDP 24565). A rodada começa quando entram os `--players` (2 a 4) e o resultado aparece no título da janela.

Sem o download o jogo abre e os testes passam, com um aviso; só não há sala online. No Windows, rodar o script pelo Git Bash.

## Testes
```bash
tests/run.sh
tests/e2e/two_players.sh
gdlint core net game ui tests && gdformat --check core net game ui tests
```
Detalhes em [docs/TESTING.md](docs/TESTING.md).

## Contribuindo
- Trabalho começa numa issue; branch criada pela issue (`N-slug`).
- PR com `Closes #N`, título em Conventional Commits (`tipo(escopo): resumo`).
- UI: protótipo aprovado em `design/telas.md` antes de implementar.

## Licença
Código em [MIT](LICENSE). Arte, documentação de design, nome e marca com direitos reservados: [LICENSE-ASSETS.md](LICENSE-ASSETS.md).
