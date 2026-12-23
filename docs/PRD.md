# PRD — Templo Torto (Tippy Temple)

Jogo 3D cooperativo online para Mac, Windows e Linux em que o chão inclina com o peso dos jogadores. Regras completas no [GDD](GDD.md).

Status: aprovado em 2026-12-22; escopo do lançamento alterado em 2026-12-22 (o primeiro lançamento leva só o Templo do Pino)

## Problem Statement
Grupos pequenos de amigos querem um jogo curto, barato e engraçado para jogar junto, cada um no seu computador. Muitos jogos assim só rodam no Windows ou exigem conta e configuração de rede. Para o Lucas, o projeto também precisa ensinar desenvolvimento de jogos e servir de portfólio público.

## Solution
Partidas de 4 a 6 minutos, de 2 a 4 pessoas, que entram por um código de sala, sem cadastro e sem mexer no roteador. Uma única ideia física, o peso, gera a dificuldade e o humor. Primeiro lançamento grátis no itch.io, só com o Templo do Pino, completo (arte, som, menus e online); depois Steam.

## User Stories
Cada história tem critério de aceite, que vira teste (ver [TESTING.md](TESTING.md), seção Rastreabilidade).
Se a história envolve tela, ela aparece em [../design/telas.md](../design/telas.md).

"Marco P" é o protótipo cinza, "V" a fatia vertical, "L" o lançamento grátis, "D" a atualização depois do lançamento.

| ID | Marco | História | Critério de aceite (dado / quando / então) |
|---|---|---|---|
| US-01 | P | Como jogador, quero que o chão incline com o peso, para planejar com o grupo | Dado o templo da primeira versão com dois jogadores, quando os corpos ficam nas posições da tabela do GDD, então a inclinação final difere no máximo 0,5 grau do valor da tabela |
| US-02 | P | Como jogador, quero andar, pular e agachar no chão inclinado, para me posicionar | Dado o chão inclinado até o limite, quando ando, pulo e pouso por 60 segundos, então não atravesso o chão; acima do ângulo de escorregão deslizo, e agachado e parado não; a imagem não treme quando a câmera gira |
| US-03 | P | Como jogador, quero carregar relíquias e empurrar estátuas, para levar ouro e fazer contrapeso | Dado uma relíquia ao alcance, quando a pego, então ela soma ao meu peso, me deixa mais lento e não posso pegar outra; a estátua só se move empurrada ou puxada |
| US-04 | P | Como grupo, quero um fim claro, para saber se ganhamos | Dado uma partida, quando todos entraram ao menos uma vez e ficam juntos na ponte por 3 segundos com relíquia entregue, então vence; quem caiu e não voltou não conta como fora. A vitória dá o ouro inteiro; quando o limite é passado por 1,5 segundo, então o templo vira e fica metade do ouro entregue |
| US-05 | P | Como jogador que caiu, quero voltar, para continuar com o grupo | Dado que caí, quando passam 8 segundos, então volto na ponte sem o que carregava |
| US-06 | P | Como jogador, quero jogar com um amigo em outra casa, para não depender de estar junto | Dado dois computadores em redes diferentes, quando um cria a sala e o outro usa o código, então a partida começa sem mexer no roteador; com 100 ms de latência simulada, cinco partidas seguidas terminam sem teleporte visível |
| US-07 | P | Como jogador, quero que a partida reaja bem a quedas de conexão, para não travar | Dado uma partida, quando um convidado cai, então o peso dele some e a partida segue; quando o host cai, então todos veem o aviso e voltam ao início em até 10 segundos |
| US-08 | V | Como jogador, quero criar e entrar em sala por uma tela simples, para começar rápido | Dado o jogo aberto, quando crio uma sala, então vejo um código que posso copiar; com código errado ou sala cheia, então a mensagem diz o que houve e o que fazer |
| US-09 | V | Como jogador, quero ver e ouvir o perigo, para reagir a tempo | Dado a inclinação subindo, quando ela passa do ângulo de escorregão, então há aviso sonoro e visual ao mesmo tempo, e o nível de bolha aponta o lado baixo |
| US-10 | V | Como jogador, quero ajustar som, controles, idioma e conforto, para jogar do meu jeito | Dado as opções, quando mudo algo e reabro o jogo, então a escolha continua valendo; português e inglês cobrem todo o texto |
| US-11 | V | Como jogador, quero usar teclado ou controle, para jogar como prefiro | Dado um controle ligado no meio da partida, quando o uso, então ele funciona e os ícones de botão mudam. O suporte é o mais amplo possível: controles de Xbox, PlayStation e Switch e, no Mac, também os controles com fio do protocolo do Xbox 360 |
| US-12 | L | Como jogador, quero guardar meu ouro, para progredir | Dado progresso salvo, quando o jogo fecha no meio da gravação ou abre um arquivo de versão antiga, então o progresso anterior continua legível. O arquivo guarda o número da versão e, no primeiro lançamento, só o ouro |
| US-13 | D | Como jogador, quero mais templos e ferramentas, para continuar jogando | Dado a atualização depois do lançamento, quando venço um templo, então libero o próximo; há três templos e três ferramentas |
| US-14 | L | Como jogador de Mac, Windows ou Linux, quero baixar e abrir sem ajuda, para jogar com qualquer amigo | Dado um computador limpo de cada sistema, quando sigo as instruções da página, então o jogo abre e entra na mesma sala que os outros dois |
| US-15 | V | Como jogador, quero pausar, com Esc ou Start | Dado uma partida, quando aperto Esc ou Start no controle, então a pausa é acionada; a tecla pode ser trocada |
| US-16 | V | Como jogador, quero apontar um lugar para todos, porque não há voz na primeira versão | Dado uma partida, quando aponto um lugar (botão do meio ou F, direcional para cima no controle), então todos veem o lugar apontado; a tecla pode ser trocada |
| US-17 | V | Como jogador, quero carregar a coroa, relíquia média, para levar ouro e fazer contrapeso | Dado uma coroa ao alcance, quando a pego, então ela soma 1,5 ao meu peso, ando a 3,5 m/s e não posso pegar outra relíquia; solta, pesa onde estiver e, ao chegar à ponte, conta como relíquia entregue |

## Implementation Decisions
- Godot 4.7.2 com GDScript tipado; motivos no [ADR 0001](adr/0001-stack.md).
- Um dos jogadores hospeda a partida. Não há servidor nem banco de dados próprio.
- Sem cadastro. Conexão pela Epic Online Services no itch.io e pela Steam depois.
- Partes do sistema: ver [ARCHITECTURE.md](ARCHITECTURE.md).

## Design Decisions
- Design system: [../DESIGN.md](../DESIGN.md). Telas e aprovação: [../design/telas.md](../design/telas.md).
- Visual 3D low-poly renderizado em baixa resolução, com câmera oblíqua ortográfica.
- Interface em português e inglês. Tema único; não há claro e escuro.

## Testing Decisions
- Estratégia e matriz por parte: [TESTING.md](TESTING.md).
- As regras de peso, fim de partida e gravação merecem o teste mais pesado: erro nelas estraga a partida ou apaga progresso.
- Diversão e sensação de controle só são aprovadas com gente jogando.

## Out of Scope
- Voz por proximidade, modo versus, inimigos, contas, ranking, servidor dedicado, troca de host, celular, console e jogo solo.
- Do primeiro lançamento (viram atualização depois dele): Templo Alagado, Templo de Dois Andares, as três ferramentas, a loja (tela T06) e a US-13.
- Comparação de estilos de arte: não é feita para este jogo; fica como referência para uma atualização ou outros jogos.
- Os jogos Coice e Correio de Balão, que terão repositórios próprios.

## Medidas de sucesso
- **Protótipo:** cinco partidas seguidas em duas máquinas com 100 ms, e pelo menos dois de três testadores pedem outra partida. Se falhar, o design ou a rede muda antes de produzir arte. O teste com pessoas foi dispensado pelo Lucas em 2026-12-23, então esta medida não foi verificada; as cinco partidas seguidas foram feitas no [ensaio técnico](PLAYTEST.md#ensaio-técnico), sem os 100 ms.
- **Lançamento grátis:** três pessoas de fora do grupo de teste completam uma partida no Templo do Pino nos três sistemas, sem ajuda.

## Further Notes
- Orçamento zero até a Steam (US$ 100 por jogo; Apple US$ 99 por ano).
- Checar marca registrada de "Templo Torto" e "Tippy Temple" antes da página pública.

### Pendências em aberto
- Onde o jogador digita o apelido.
- Qual tela mostra o aviso de queda do host (US-07).
- Se a pausa (US-15) para a partida para todos ou só abre um menu para quem apertou.
- Como o lugar apontado aparece e por quanto tempo (US-16).
- Em qual tela o jogador vê o ouro guardado (US-12).
- Ouro da coroa e lugar dela no Templo do Pino (US-17): escolha em [DECISOES-FINAIS.md](DECISOES-FINAIS.md), a confirmar.
