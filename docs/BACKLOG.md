# Backlog — Templo Torto (Tippy Temple)

Fonte das issues iniciais. `~/.claude/templates/criar-issues.sh` lê este arquivo e cria uma issue por bloco `## `. Depois de criadas, a issue no GitHub é a fonte; este arquivo vira histórico.

Formato do bloco: `## título`, linhas de metadado (`id:` nome curto, `labels: a, b`, `pai: id` vira sub-issue do pai, `depende: id1, id2` vira "bloqueada por"), corpo em Markdown. Id que não existe (bloco removido no perfil) é ignorado. Uma issue por história do [PRD](PRD.md) (título `US-01: ...`, critério de aceite copiado) mais as de fundação abaixo. Issue grande demais para um PR vira duas.

Status: Aprovado em 2026-12-22; escopo do lançamento alterado em 2026-12-22

## epic: Fundação
id: fundacao
labels: epic

Base do projeto antes de qualquer feature: esteira, estratégia de testes, arquitetura, design system, protótipos e contratos. Sub-issues abaixo.

## epic: MVP
id: mvp
labels: epic
depende: fundacao

Histórias do PRD. Cada sub-issue é uma história com critério de aceite.

## chore(ci): esteira de CI e lefthook rodando
id: ci
labels: fundacao
pai: fundacao

Rodar cada passo do CI localmente, `lefthook install`, ligar o CI no GitHub e marcar como obrigatório no ruleset. Ver `~/.claude/templates/esteira/README.md`.

Aceite: PR de teste passa no CI; commit com segredo é barrado pelo hook.

## docs(testing): estratégia de testes aprovada
id: testing
labels: fundacao
pai: fundacao

Revisar `docs/TESTING.md` (matriz do perfil), ajustar por risco e registrar `aprovada em AAAA-MM-DD`.

Aceite: `docs/TESTING.md` sem marcador de pendência e com aprovação datada.

## docs(architecture): arquitetura e partes aprovadas
id: architecture
labels: fundacao
pai: fundacao

Fechar `docs/ARCHITECTURE.md` (partes, fluxos, riscos) e registrar `aprovada em AAAA-MM-DD`.

Aceite: `docs/ARCHITECTURE.md` sem marcador de pendência e com aprovação datada.

## docs(design): design system aprovado
id: design
labels: fundacao, design
pai: fundacao
depende: architecture

Preencher `DESIGN.md` (tokens, tipografia, componentes, acessibilidade, microcopy) e registrar aprovação.

Aceite: `DESIGN.md` sem marcador de pendência e com aprovação datada.

## docs(design): prototipar e aprovar as telas
id: telas
labels: fatia-vertical, design
pai: mvp
depende: design, playtest

Fazer depois do protótipo cinza aprovado. Um protótipo por tela do inventário em `design/telas.md`, usando os tokens do `DESIGN.md`. Tela só vira issue de implementação depois de aprovada.

Aceite: toda tela do MVP com protótipo e data de aprovação em `design/telas.md`. A T06 fica para depois do lançamento.


## docs(assets): direção de arte e teste de arte aprovados
id: arte
labels: fundacao, design
pai: fundacao
depende: design

Personagem, vaso e pedaço do templo feitos no Blockbench e animados na Godot em baixa resolução. Fechar a lista de produção em `docs/ASSETS.md` e aceitar o ADR 0001.

Aceite: capturas em três tamanhos de janela aprovadas pelo Lucas.

## chore(build): projeto vazio exportado para os três sistemas
id: esqueleto
labels: prototipo
pai: mvp
depende: ci, testing, architecture, arte

Criar `project.godot`, pastas, gdUnit4 e `export_presets.cfg`; o CI exporta Mac, Windows e Linux.

Aceite: os três arquivos saem do CI e abrem em máquina real.

## feat(net): dois jogadores com latência simulada no mesmo Mac
id: rede-local
labels: prototipo
pai: mvp
depende: us-02

Netfox sobre ENet, posição relativa ao chão, 100 ms simulados. Separa erro de previsão de erro de conexão antes de ligar a EOS.

Aceite: `tests/e2e/two_players.sh` passa sem teleporte acima de 0,5 m.

## US-01: chão inclina com o peso
id: us-01
labels: feature, prototipo
pai: mvp
depende: esqueleto

Como jogador, quero que o chão incline com o peso, para planejar com o grupo.

Aceite: Dado o templo da primeira versão com dois jogadores, quando os corpos ficam nas posições da tabela do GDD, então a inclinação final difere no máximo 0,5 grau do valor da tabela.

## US-02: andar no chão inclinado
id: us-02
labels: feature, prototipo
pai: mvp
depende: us-01

Como jogador, quero andar, pular e agachar no chão inclinado, para me posicionar.

Aceite: Dado o chão inclinado até o limite, quando ando, pulo e pouso por 60 segundos, então não atravesso o chão; acima do ângulo de escorregão deslizo, e agachado e parado não. A imagem pixelada não treme quando a câmera gira ou acompanha a inclinação.

## US-03: carregar relíquias e empurrar estátuas
id: us-03
labels: feature, prototipo
pai: mvp
depende: us-02

Como jogador, quero carregar relíquias e empurrar estátuas, para levar ouro e fazer contrapeso.

Aceite: Dado uma relíquia ao alcance, quando a pego, então ela soma ao meu peso, me deixa mais lento e não posso pegar outra; a estátua só se move empurrada ou puxada.

## US-04: vitória, fuga e derrota
id: us-04
labels: feature, prototipo
pai: mvp
depende: us-03

Como grupo, quero um fim claro, para saber se ganhamos.

Aceite: Dado uma partida, quando todos entraram ao menos uma vez e ficam juntos na ponte por 3 segundos com relíquia entregue, então vence; quem caiu e não voltou não conta como fora. A vitória dá o ouro inteiro; quando o limite é passado por 1,5 segundo, então o templo vira e fica metade do ouro entregue.

## US-05: cair e voltar pela ponte
id: us-05
labels: feature, prototipo
pai: mvp
depende: us-02

Como jogador que caiu, quero voltar, para continuar com o grupo.

Aceite: Dado que caí, quando passam 8 segundos, então volto na ponte sem o que carregava.

## US-06: jogar entre duas redes
id: us-06
labels: feature, prototipo
pai: mvp
depende: rede-local, us-04

Como jogador, quero jogar com um amigo em outra casa, para não depender de estar junto.

Aceite: Dado dois computadores em redes diferentes, quando um cria a sala e o outro usa o código, então a partida começa sem mexer no roteador; com 100 ms de latência simulada, cinco partidas seguidas terminam sem teleporte visível.

## US-07: quedas de conexão
id: us-07
labels: feature, prototipo
pai: mvp
depende: us-06

Como jogador, quero que a partida reaja bem a quedas de conexão, para não travar.

Aceite: Dado uma partida, quando um convidado cai, então o peso dele some e a partida segue; quando o host cai, então todos veem o aviso e voltam ao início em até 10 segundos.

## test(playtest): protótipo cinza jogado por 2 ou 3 pessoas
id: playtest
labels: prototipo
pai: mvp
depende: us-05, us-07

Usar as perguntas da seção 13 do GDD. Decide se o projeto segue para a arte final.

Aceite: cinco partidas seguidas em duas máquinas a 100 ms e pelo menos dois de três testadores pedem outra partida. Se falhar, mudar design ou rede antes de continuar.

## US-08: criar e entrar em sala
id: us-08
labels: feature, fatia-vertical
pai: mvp
depende: playtest, telas

Como jogador, quero criar e entrar em sala por uma tela simples, para começar rápido.

Aceite: Dado o jogo aberto, quando crio uma sala, então vejo um código que posso copiar; com código errado ou sala cheia, então a mensagem diz o que houve e o que fazer.

## US-09: ver e ouvir o perigo
id: us-09
labels: feature, fatia-vertical
pai: mvp
depende: playtest, arte

Como jogador, quero ver e ouvir o perigo, para reagir a tempo.

Aceite: Dado a inclinação subindo, quando ela passa do ângulo de escorregão, então há aviso sonoro e visual ao mesmo tempo, e o nível de bolha aponta o lado baixo.

## US-10: opções e idiomas
id: us-10
labels: feature, fatia-vertical
pai: mvp
depende: playtest, telas

Como jogador, quero ajustar som, controles, idioma e conforto, para jogar do meu jeito.

Aceite: Dado as opções, quando mudo algo e reabro o jogo, então a escolha continua valendo; português e inglês cobrem todo o texto.

## US-11: teclado e controle
id: us-11
labels: feature, fatia-vertical
pai: mvp
depende: us-10

Como jogador, quero usar teclado ou controle, para jogar como prefiro.

Aceite: Dado um controle ligado no meio da partida, quando o uso, então ele funciona e os ícones de botão mudam. O suporte é o mais amplo possível: controles de Xbox, PlayStation e Switch e, no Mac, também os controles com fio do protocolo do Xbox 360.

## US-12: progresso salvo
id: us-12
labels: feature, lancamento
pai: mvp
depende: us-10

Como jogador, quero guardar meu ouro, para progredir.

Aceite: Dado progresso salvo, quando o jogo fecha no meio da gravação ou abre um arquivo de versão antiga, então o progresso anterior continua legível. O arquivo guarda o número da versão e, no primeiro lançamento, só o ouro.

## US-13: três templos e três ferramentas
id: us-13
labels: feature
depende: us-12, us-09

Como jogador, quero mais templos e ferramentas, para continuar jogando.

Atualização depois do lançamento.

Aceite: Dado a atualização depois do lançamento, quando venço um templo, então libero o próximo; há três templos e três ferramentas.

## US-14: abrir nos três sistemas
id: us-14
labels: feature, lancamento
pai: mvp
depende: us-08

Como jogador de Mac, Windows ou Linux, quero baixar e abrir sem ajuda, para jogar com qualquer amigo.

Aceite: Dado um computador limpo de cada sistema, quando sigo as instruções da página, então o jogo abre e entra na mesma sala que os outros dois.

## US-15: pausa
id: us-15
labels: feature, fatia-vertical
pai: mvp
depende: playtest, telas, us-10

Como jogador, quero pausar, com Esc ou Start.

Aceite: Dado uma partida, quando aperto Esc ou Start no controle, então a pausa é acionada; a tecla pode ser trocada.

## US-16: apontar um lugar
id: us-16
labels: feature, fatia-vertical
pai: mvp
depende: playtest, telas, us-10

Como jogador, quero apontar um lugar para todos, porque não há voz na primeira versão.

Aceite: Dado uma partida, quando aponto um lugar (botão do meio ou F, direcional para cima no controle), então todos veem o lugar apontado; a tecla pode ser trocada.

## US-17: coroa, a relíquia média
id: us-17
labels: feature, fatia-vertical
pai: mvp
depende: playtest, arte

Como jogador, quero carregar a coroa, relíquia média, para levar ouro e fazer contrapeso.

Aceite: Dado uma coroa ao alcance, quando a pego, então ela soma 1,5 ao meu peso, ando a 3,5 m/s e não posso pegar outra relíquia; solta, pesa onde estiver e, ao chegar à ponte, conta como relíquia entregue.
