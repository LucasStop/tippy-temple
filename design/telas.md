# Inventário de telas — Templo Torto (Tippy Temple)

Fluxo e regras em [README.md](README.md). Tela só vai para desenvolvimento com status `aprovada` (exceção abaixo), e nenhuma tela é prototipada antes da B00 (identidade visual) estar `aprovada`.

| ID | Tela / fluxo | História (PRD) | Estados prototipados | Protótipo | Status | Aprovada em | Notas |
|---|---|---|---|---|---|---|---|
| B00 | Identidade visual: logo ou ícone, paleta e tipografia (`DESIGN.md` §1 e `brand/`) | todas | n/a | [brand/direcoes.md](brand/direcoes.md) | aprovada | 2026-12-22 | Logo final feito (`assets/ui/`), aprovado em 2026-12-27 |
| T00 | Licença, só na primeira abertura | US-14 | padrão | sem protótipo | implementada | 2026-12-27 | Exigida pelo acordo da Epic; volta se o texto mudar de versão |
| T01 | Menu principal | US-08 | padrão, vazio (sem ouro), erro (anfitrião saiu, conexão, recusa, sala caiu, sem biblioteca, sem chaves) | [prototypes/telas.html](prototypes/telas.html) | implementada | 2026-12-27 | Menu com o ouro guardado; diálogos sobre o menu; o jogo abre nele |
| T02 | Criar ou entrar em sala, lobby | US-07, US-08 | criar, entrar, carregando, lobby (vazio, código copiado, entrando, pronto, desconectado, convidado, partida em andamento), erro (código, sala cheia, internet, versões, serviço, mesmo computador, sala já aberta) | [prototypes/telas.html](prototypes/telas.html) | implementada | 2026-12-27 | Apelido no lobby; queda do host aparece sobre o menu |
| T03 | HUD da partida | US-04, US-09, US-15, US-16 | seguro, escorregando, virando, lugar apontado, vaga, queda de convidado, quem caiu, pausa, confirmar saída | [prototypes/telas.html](prototypes/telas.html) | implementada | 2026-12-27 | Pausa por Esc ou Start; o HUD não tem botão |
| T04 | Fim da partida | US-04 | vitória, fuga, derrota, confirmar saída | [prototypes/telas.html](prototypes/telas.html) | implementada | 2026-12-27 | Próxima partida em 5 s |
| T05 | Opções e controles | US-10, US-11 | som, jogo, teclas, ouvindo, conflito, restaurado | [prototypes/telas.html](prototypes/telas.html) | implementada | 2026-12-27 | Três abas; capturas em [screenshots/telas/](screenshots/telas/). Fora do protótipo: lista do controle (aparece quando o último aparelho é um controle), foco no controle deslizante e a folha de dicas de botão (`t05-dicas`). |
| T06 | Escolha de templo e loja de ferramentas | US-13 | | | rascunho | | Depois do lançamento (decidido em 2026-12-22); fora do primeiro |

Estados: padrão, vazio, carregando, erro (marcar os que se aplicam e foram prototipados).
Status: rascunho, em revisão, aprovada, implementada.

Exceção até o primeiro lançamento, autorizada pelo Lucas em 2026-12-23: telas, arte e som são feitos antes da aprovação e revisados juntos no fim. Nesse caso o status é `implementada, revisão final pendente`. Só o Lucas marca `aprovada`. **Encerrada em 2026-12-27:** ele aprovou telas, arte e som, e a versão 1.0.0 foi publicada. Tela nova volta à regra normal: aprovação antes da implementação.

O protótipo é um arquivo só: abrir no navegador. A barra de baixo, fora da tela, leva a qualquer tela e estado, troca idioma e tamanho do texto e pausa. Capturas em [screenshots/prototipo/](screenshots/prototipo/). As capturas são de antes de Fredoka e Nunito entrarem e usam a fonte do sistema.

## Fluxos

| Fluxo | Telas | Protótipo navegável | Status |
|---|---|---|---|
| Do menu ao fim da partida | T01, T02, T03, T04, T05 | [prototypes/telas.html](prototypes/telas.html) | implementado, aprovado em 2026-12-27 |
