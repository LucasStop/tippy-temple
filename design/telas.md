# Inventário de telas — Templo Torto (Tippy Temple)

Fluxo e regras em [README.md](README.md). Tela só vai para desenvolvimento com status `aprovada` (exceção abaixo), e nenhuma tela é prototipada antes da B00 (identidade visual) estar `aprovada`.

| ID | Tela / fluxo | História (PRD) | Estados prototipados | Protótipo | Status | Aprovada em | Notas |
|---|---|---|---|---|---|---|---|
| B00 | Identidade visual: logo ou ícone, paleta e tipografia (`DESIGN.md` §1 e `brand/`) | todas | n/a | [brand/direcoes.md](brand/direcoes.md) | aprovada | 2026-12-22 | Logo final feito (`assets/ui/`), revisão final pendente |
| T01 | Menu principal | US-08 | | | rascunho | | |
| T02 | Criar ou entrar em sala, lobby | US-07, US-08 | | | rascunho | | Em aberto: onde se digita o apelido e qual tela mostra a queda do host |
| T03 | HUD da partida | US-04, US-09, US-15, US-16 | | | rascunho | | Inclui pausa e apontar um lugar |
| T04 | Fim da partida | US-04 | | | rascunho | | |
| T05 | Opções e controles | US-10, US-11 | | | rascunho | | |
| T06 | Escolha de templo e loja de ferramentas | US-13 | | | rascunho | | Depois do lançamento (decidido em 2026-12-22); fora do primeiro |

Estados: padrão, vazio, carregando, erro (marcar os que se aplicam e foram prototipados).
Status: rascunho, em revisão, aprovada, implementada.

Exceção até o primeiro lançamento, autorizada pelo Lucas em 2026-12-23: telas, arte e som são feitos antes da aprovação e revisados juntos no fim. Nesse caso o status é `implementada, revisão final pendente`. Só o Lucas marca `aprovada`.

## Fluxos

| Fluxo | Telas | Protótipo navegável | Status |
|---|---|---|---|
| Do menu ao fim da partida | T01, T02, T03, T04 | | rascunho |
