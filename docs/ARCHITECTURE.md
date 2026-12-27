# Arquitetura — Templo Torto (Tippy Temple)

Visão das partes do sistema e de como se conectam. Cada parte aqui ganha uma linha em [TESTING.md](TESTING.md). Decisões difíceis de reverter viram ADR em [adr/](adr/).
Parte com UI tem suas telas em [../design/telas.md](../design/telas.md).

Status: aprovada em 2026-12-22

## 1. Contexto
- **O que o sistema faz:** um jogo de computador em que um jogador hospeda a partida e até três se conectam a ele. Regras no [GDD](GDD.md).
- **Quem usa e quem integra:** jogadores; Epic Online Services (EOS) para salas e conexão; Steam depois.
- **Restrições:** custo zero até a Steam, Mac, Windows e Linux, uma pessoa desenvolvendo, repositório público.

## 2. Partes do sistema

| Parte | Responsabilidade | Tecnologia | Pasta | Depende de | Dado sensível? |
|---|---|---|---|---|---|
| Regras | Peso, inclinação, fim de partida, ouro | GDScript puro, sem nó de cena | `core/` | nada | não |
| Partida | Templo, personagem, relíquias, câmera, efeitos | Cenas da Godot | `game/` | Regras, Rede | não |
| Controle USB no Mac | Ler controles com fio do protocolo do Xbox 360, que o macOS não mostra à Godot | Extensão em C com IOKit; os bytes viram eventos em `game/usb_pad.gd` | `native/xpad/` | macOS | não |
| Rede | Criar e entrar em sala, transportar mensagens, avisar queda | Multiplayer da Godot, netfox, ENet, EOSG | `net/` | EOS | identificador do aparelho, IP |
| Interface | Menu, lobby, HUD, opções | `Control` montados em código, tema em `ui/theme.tres`, textos em `ui/texts.csv` | `ui/` | Rede, Regras | não |
| Progresso e opções | Ler e gravar arquivos locais, formato e conversão do progresso | `FileAccess`, JSON; `ConfigFile` nas opções | `game/save/` | Regras | não |
| Arte e áudio | Originais e arquivos prontos | Blockbench, Pixelorama, Earshot | `art/`, `assets/` | [ASSETS](ASSETS.md) | não |
| CI e exportação | Verificar e gerar os três builds | GitHub Actions | `.github/` | Godot | credenciais em secrets |

`ui/interface.gd` (`Interface`, um `CanvasLayer`) é o único dono da tela aberta: troca de telas (um arquivo por tela em `ui/screens/`), diálogo, foco, voltar e a resposta aos sinais de `Main`. A interface escala a própria raiz (1080 linhas de referência, ou 1600 de largura em janela estreita) e multiplica só a fonte por `text_scale`; o stretch da janela não muda, porque o `PixelView` depende do tamanho real dela.

`Main` cria a `Interface` e abre no menu. Com `--host`, `--join` ou `--online` a sala abre direto, com a interface escondida enquanto se joga; com `--e2e` não há interface. Criar e entrar (`RoomFormScreen`) mostram o erro no próprio formulário; o que tira a pessoa da sala abre diálogo sobre o menu. `LobbyScreen` só lê `main.lobby` e guarda, por vaga, quem saiu, para mostrar "desconectado". Campo de texto vem de `UiKit.text_field()`: escreve assim que ganha o foco, e cima, baixo e Esc saem dele.

HUD (`ui/screens/hud_screen.gd`): só lê o templo, a sala e `Main.sound.danger`, que todos os lados já têm. A pausa abre só para quem apertou; `PlayerInput.blocked` solta os controles e a partida segue. O fim (`ResultScreen`) abre no `round_ended`; na derrota espera 1,5 s para o templo terminar de virar.

Lugar apontado: `Pings` (`game/pings.gd`), filho de `Main`. `PixelView.floor_at` leva o pixel do mouse ao chão inclinado; com controle, vale um ponto à frente do personagem. O convidado pede, o anfitrião confere (joga, ponto existente, meio segundo de intervalo) e repassa só a quem está na rodada.

Opções (`ui/screens/options_screen.gd`) valem e são gravadas na hora. Abrem do menu ou, com `go(&"options", {"from": tela})`, voltam para a tela de origem. `ui/prompt.gd` (`Prompt.new(ação)`) é a dica de botão: segue `LastDevice.changed` e `Options.current.changed`, que também é o aviso de que uma tecla mudou. Enquanto ouve uma tecla, a tela consome em `_input` todo evento de teclado, mouse e controle.

Som: `TempleSound` (`game/temple_sound.gd`) vive dentro da `Arena`, observa o estado replicado e toca os efeitos da rodada; nada novo trafega na rede. `core/danger.gd` diz em que nível de perigo o templo está, com 1 grau de folga para não piscar, e som, música e HUD leem o mesmo nível. `Music` (`game/music.gd`) toca as duas camadas do templo juntas e só muda o volume da de perigo. `UiSound` (`ui/ui_sound.gd`) toca foco, confirmar, voltar, erro e sala pronta; `UiKit.button`, `Notice` e `UiDialog` já o chamam.

## 3. Diagrama

```mermaid
flowchart LR
  UI[ui/ menu, lobby, HUD] --> G[game/ partida]
  UI --> N[net/ sala e transporte]
  G --> C[core/ regras puras]
  G --> N
  G --> S[(user:// progresso e opções)]
  N -->|teste local| E[ENet]
  N -->|itch.io| O[EOS]
  N -.->|fase Steam| T[Steam]
```

Regra de dependência: `core/` não conhece ninguém. Só `net/` conhece ENet, EOS ou Steam.

## 4. Fluxos principais

### Quem decide o quê
O computador que hospeda é a autoridade. Os outros enviam intenção (andar, pegar), nunca resultado.

| Dado | Quem calcula | O que trafega |
|---|---|---|
| Inclinação | Host, com `core/` | Dois ângulos |
| Movimento do próprio jogador | Cada um prevê o seu; host corrige | Comandos e posição **relativa ao chão** |
| Outros jogadores | Host | Posição relativa ao chão, suavizada na chegada |
| Relíquias e estátuas soltas | Host, com `core/` | Posição relativa ao chão, suavizada na chegada |
| Poeira, cacos, tremor, som | Cada computador | Nada |

Posição relativa ao chão evita que o personagem trema quando o disco gira: se o ângulo chega um pouco atrasado, todos giram juntos.

O protótipo não usa a física da engine: andar, cair e deslizar são contas de `core/`, que a rede pode repetir. Jogadores e estátuas não colidem entre si. Quem segura cada peça é decidido só no host, em ordem fixa, então dois jogadores nunca pegam a mesma. Jolt segue configurado para efeitos da fatia vertical.

Na tela, tudo que está no disco gira com ele e a ponte fica parada. Nos primeiros 2 m da ponte a posição passa de um referencial ao outro aos poucos (`Tilt.frame`), para ninguém saltar ao cruzar a porta. Isso só muda o desenho.

### Arte na partida
| Peça | Papel |
|---|---|
| `Temple` (`game/temple.gd`) | Cenário: disco, pino, ponte, porta, nível de bolha e fundo. Lê `tilt`, `elapsed` e `frame` do `Arena`; não depende dos jogadores |
| `Avatar` (`game/avatar.gd`) | Modelo do `Player` e escolha da animação. `Player.look` (ordem de entrada, resto por 4) diz qual |
| `Item` | Modelo da relíquia; carregada, segue o pivô `hold` do `Avatar` sem trocar de pai |
| `Fx` (`game/fx.gd`) | Partículas de um disparo; `Options.current.reduce_motion` desliga todas menos a entrega, que encolhe |
| `Models` (`game/models.gd`) | Instancia um `.glb` com o material `toon` |

Animação e efeito saem da mudança do estado replicado, observada em `_process`, nunca de `Arena.step`: o convidado vê o mesmo. Nada disso escreve estado. A exceção é o agachar dos outros: os comandos deles não chegam ao convidado, só ao anfitrião.

`Arena.new` já desenha os materiais e dispara uma vez cada partícula (`Fx.warm_up`), então o aquecimento de `Main` compila tudo.

### Partida (US-01 a US-05)
1. O host soma pesos e posições a cada passo fixo e pede a `core/` o novo ângulo.
2. O disco gira como corpo cinemático, com velocidade limitada.
3. O host envia ângulos e posições; cada cliente suaviza.
4. `core/` diz se a partida acabou; o host anuncia o resultado e cada jogador grava o próprio ouro.

### Sala (US-06 a US-08)
Por ENet e IP direto (`net/session.gd`, `game/main.gd`):

1. `--host --players=N` abre a sala; `--join=ENDEREÇO` entra. Sem argumento o jogo abre no menu (`play_alone()` ficou para os testes). Antes de abrir ou entrar, o jogo desenha um templo descartável: o primeiro desenho prepara os shaders e pode travar quase 1 s, o que no meio da partida viraria salto na tela de todos.
2. N é o teto (`Session.capacity`): quem chega além disso é recusado, mesmo que todos cheguem juntos. Com N na sala ela é trancada; se alguém sai, a vaga reabre. Quando a sala enche pela primeira vez e todos acertaram o relógio do netfox, o host manda aos jogadores, por RPC confiável, os ids e o número da rodada.
3. Cada computador monta o mesmo templo com o mesmo caminho de nós (o netfox os identifica pelo caminho). Só o host conta os 5 s e manda a rodada seguinte, com todos os que estiverem na sala; se alguém ainda acerta o relógio, espera até 2 s a mais. Quem chega ou volta no meio espera por ela sem templo: o estado da partida só é enviado a quem começou nela (filtro de visibilidade do netfox, em `Arena.only_for_players`).
4. Host e convidados trocam um sinal de vida por segundo; 5 s sem notícia contam como queda, em qualquer transporte. O prazo da Epic chegou a 10 s no teste real, o limite da US-07.
5. Se a sala acaba, o relógio para, o templo congela e o título da janela diz o motivo; com a interface, ela volta ao menu e abre o diálogo.
6. A sala é reentrante. `leave()` volta ao estado inicial (sem sala, sem templo, relógio parado) e outra sala abre no mesmo processo. A `Session` e a `EosRoom` são novas a cada sala.

`Main` (`game/main.gd`) é o que o menu e o lobby usam. A linha de comando só traduz os argumentos para estas chamadas:

| Chamada | O que faz |
|---|---|
| `play_alone()` | Templo de um jogador |
| `host_enet(porta, jogadores)`, `join_enet(endereço, porta)` | Sala por IP direto |
| `host_online(jogadores, relay_only)`, `join_online(código, relay_only)` | Sala pela Epic |
| `open_menu()` | Só o templo de fundo, sem sala nem jogador |
| `create_room(jogadores)`, `join_room(código)` | Sala do menu: espera `start_match()`. Pela Epic, ou por ENet com `--enet[=ENDEREÇO]` (só para testar o menu sem as chaves; o código é `LOCAL`) |
| `can_start()`, `start_match()` | Começo da partida pelo host, com 2 ou mais prontos; as rodadas seguintes vêm sozinhas |
| `leave()` | Sai do que estiver aberto, inclusive de uma abertura ainda em andamento. Não emite `ended` |

Toda abertura sai antes do que estiver aberto. Os sinais:

- `failed(failure)`: a Epic não abriu a sala ou não deixou entrar; `ended(CONNECT_FAILED)` vem em seguida.
- `ended(reason)`: a sala acabou sozinha ou não abriu. O templo fica congelado até `leave()`.
- `round_started(round_number)`: o templo da rodada foi montado.
- `round_ended(result, gold)`: o host anuncia por RPC confiável, porque o resultado e o ouro replicados podem chegar incompletos.

`main.lobby` (`GameLobby`, `game/lobby.gd`) é a lista da sala: apelido, personagem, pronto, na rodada, relíquias entregues. O host é o dono e manda a lista inteira por RPC confiável a cada mudança; o convidado só pede o próprio apelido, que o host limpa. O personagem é da pessoa até ela sair, e vai junto do começo de cada rodada.

`PlayerInput.blocked` para o personagem e a câmera de quem abriu um menu por cima da partida; o jogo dos outros segue.

Pela Epic (`net/eos.gd`), com a mesma sala e a mesma rodada:

1. `--online` cria a sala na EOS e mostra no título da janela um código de 5 caracteres, sem os que se confundem ao ditar (0, O, 1, I, L). `--online=CÓDIGO` entra nela.
2. O convidado digita o código. Se a busca volta vazia e sem erro, ela se repete a cada segundo, até quatro vezes: a Epic demora um pouco a achar sala recém-criada. A EOS conecta os dois direto ou por retransmissão.
3. Versões diferentes do jogo não entram na mesma sala; a mensagem pede para atualizar.

`net/session.gd` cuida da entrada (até 4, porta trancada com a sala cheia, avisos de saída) sobre qualquer `MultiplayerPeer`: ela cria o ENet, e `net/eos.gd` (`EosRoom`) cria o lobby e entrega o peer P2P do EOSG. O resto do jogo só conhece a `Session`.

- `await room.host()` e `await room.join(código)` devolvem o motivo quando não dá: sem addon, sem credencial, sem internet, código errado, sala cheia, versão diferente, mesmo jogador, ocupado, cancelado ou falha do serviço. Depois disso, conexão e recusa chegam pelos sinais da `Session`; sala cheia é `REFUSED`, como no ENet. O lobby da Epic tem 4 lugares a mais que a sala, porque quem caiu pode ocupar o dele por um tempo; quem impõe o teto é a `Session`.
- `relay_only` obriga a retransmissão da Epic, que esconde o IP dos jogadores.
- `room.leave()` sai ou desiste; o host apaga o lobby. Sem migração de host. Fechar o jogo não espera a Epic apagar a sala.
- Perder só a ligação com o lobby não encerra a partida, mas no host o código deixa de funcionar. O convidado só sai com `HOST_LEFT` por aviso do lobby quando ele é apagado ou o expulsa.
- `HOST_LEFT` também vale para 5 s sem ouvir quem hospeda. O convidado não tem como saber de quem foi a queda, então a tela diz "O anfitrião saiu ou a conexão caiu".
- O `EosRoom` vive enquanto a partida durar. Tirado da árvore com a sala aberta, sai dela; liberado antes de `host`/`join` responder, a sala que a Epic ainda criar fica sem quem a apague.
- O addon é carregado por caminho, sem citar tipos dele, para o jogo compilar sem o download.
- **Credenciais:** lidas só em `EosRoom.load_credentials`: as variáveis `EOS_*` ([.env.example](../.env.example)) por cima de `net/eos_credentials.gd`, arquivo gerado no build e fora do git. A Godot não lê o `.env` sozinha: no desenvolvimento, `set -a; . ./.env; set +a` antes de abrir o jogo pelo mesmo terminal.
- **Login por aparelho:** o identificador é do usuário do sistema. Duas cópias no mesmo usuário são o mesmo jogador e não entram uma na sala da outra; o teste real precisa de outro computador ou de outro usuário do macOS.

## 5. Dados
Não há banco de dados.

| Dado | Onde | Observação |
|---|---|---|
| Partida em andamento | Memória do host | Some ao fim |
| Progresso (ouro no lançamento; ferramentas e templos depois) | `user://progress.json` | Arquivo com número de versão |
| Opções | `user://options.cfg` | `game/save/options.gd`: carregadas ao abrir; valor inválido ou arquivo corrompido volta ao padrão |
| Salas | EOS | Somem quando esvaziam |

- **Gravação segura:** escrever em arquivo temporário, copiar o atual para `.bak`, trocar pelo novo. Se o principal não abrir, usar o `.bak`.
- **Opções:** gravadas em arquivo temporário e trocadas, sem `.bak` nem `version`: perder o arquivo só volta ao padrão. `Options.current` guarda volumes (barramentos `Music` e `Sfx` em `default_bus_layout.tres`), idioma, texto, movimento, tela cheia, alternar, legendas e apelido; `apply` e o sinal `changed` avisam quem usa. Teclas e botões trocados vivem no `InputMap` (`game/controls.gd`) e só o que difere do padrão vai para o arquivo. O autoload `LastDevice` (`game/input_device.gd`) diz qual aparelho foi usado por último.
- **Versão:** o arquivo tem o campo `version`; cada mudança de formato leva uma função de conversão (`ProgressFile.upgrade`) e um teste com arquivo antigo em `tests/fixtures/`. Arquivo de versão mais nova não é sobrescrito, nem a cópia.
- **Conteúdo inválido:** tipo errado, negativo, fracionário ou acima de 1 bilhão contam como arquivo estragado; sem principal nem cópia, começa do zero. Arquivo acima de 1 MiB não é lido e vale como versão mais nova: não é sobrescrito.
- **Quando grava** (`game/save/progress_keeper.gd`, filho de `Main`): uma vez por rodada, só quem está no templo, quando o anfitrião anuncia o resultado. Host que sai no meio grava derrota para todos; convidado que sai no meio não grava nada.
- **Testes:** sem janela o caminho é vazio e nada é lido nem gravado; o teste troca `ProgressFile.path` por um arquivo temporário.
- **Trapaça:** dá para editar o arquivo. Aceito, porque não há ranking nem disputa.
- **Quando um banco faria sentido:** progresso entre plataformas, ranking protegido ou loja. Nada disso está previsto.

## 6. Segurança e privacidade
- **Autenticação:** sem cadastro. A EOS usa um identificador anônimo do aparelho.
- **Dados que saem do computador:** esse identificador, o nome do sistema e o modelo do computador (enviados pelo EOSG no login), dados de conexão (IP) e o apelido digitado. O nome do login é sempre "Jogador". A página do jogo informa isso. Numa conexão direta, os participantes da sala podem descobrir o IP uns dos outros; avaliar forçar retransmissão no protótipo.
- **Segredos:** credenciais da EOS fora do git, em `.env` local e secrets no CI. Os nomes estão em `.env.example`. O que vai dentro do jogo pode ser extraído, então a política do cliente na EOS recebe só o necessário para salas e conexão.
- **Mensagens da rede são entrada não confiável:** o host valida quem enviou, tipo, tamanho e limites. Nenhum objeto da Godot é desserializado vindo da rede (`allow_object_decoding` fica desligado).
- **Addons** rodam com as permissões do usuário: versão fixa e leitura antes de instalar. O EOSG é baixado por script com SHA-256 fixo e não entra no git ([ADR 0001](adr/0001-stack.md)).

## 7. Ambientes e deploy
- **Ambientes:** local com ENet (duas janelas no mesmo computador), teste com EOS, lançamento.
- **Portas locais:** as regras de painel e site não se aplicam; não há servidor web.
- **Distribuição:** itch.io pelo `butler`; Steam depois. Voltar atrás é publicar de novo a versão anterior.
- **Mac:** sem conta paga da Apple, o jogador precisa liberar o app em Ajustes. **Windows:** sem assinatura, o SmartScreen avisa. As instruções ficam na página.

## 8. Qualidade e operação
- **Estratégia de testes:** [TESTING.md](TESTING.md).
- **Diagnóstico:** log local da Godot, sem envio automático e sem código de sala nem IP.
- **Metas:** 60 quadros por segundo no Mac M4 Pro e no Nitro; jogável com 100 ms de latência; build de até 300 MB. Nitro de teste: Windows 11, i9-13900H, 16 GB, RTX 4060 Laptop.

## 9. Riscos

| Risco | Impacto | Resposta |
|---|---|---|
| EOSG com netfox nunca foi verificado por nós | Sem jogo online sem servidor | Testar primeiro no protótipo; depois noray; depois só suavização, sem previsão |
| EOSG no Mac Apple Silicon | Mac fora do online | Conferir a arquitetura da biblioteca e conectar no primeiro teste |
| Personagem tremer no chão que gira | Jogo ruim de controlar | Posição relativa ao chão; medir com 100 ms |
| Mecânica correta e sem graça | Arte desperdiçada | Risco aceito em 2026-12-23: o playtest com blocos cinza foi dispensado e a diversão não foi validada. Os números ficam em `core/balance.gd`, fáceis de mudar depois |
| Serviço da Epic mudar regra ou sair do ar | Salas param | `net/` isolado; ENet por IP continua funcionando |
| Câmera pixelada tremer ao mover | Visual ruim | Conferir na US-02, com câmera girando |

## 10. Trocar de engine
Documentação, arte (`.glb`, `.png`, `.ogg`) e o desenho das regras são reaproveitados. Código e cenas são reescritos. Não há camada de abstração sobre a Godot. A troca por Unity só volta à mesa se o protótipo de rede falhar.

## 11. Decisões (ADR)

| ADR | Decisão | Status |
|---|---|---|
| [0001](adr/0001-stack.md) | Godot 4.7.2, host autoritativo, EOS no itch.io | aceita |
