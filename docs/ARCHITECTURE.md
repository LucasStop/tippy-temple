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
| Regras | Peso, inclinação, fim de partida, ouro, formato do progresso | GDScript puro, sem nó de cena | `core/` | nada | não |
| Partida | Templo, personagem, relíquias, câmera, efeitos | Cenas da Godot | `game/` | Regras, Rede | não |
| Controle USB no Mac | Ler controles com fio do protocolo do Xbox 360, que o macOS não mostra à Godot | Extensão em C com IOKit; os bytes viram eventos em `game/usb_pad.gd` | `native/xpad/` | macOS | não |
| Rede | Criar e entrar em sala, transportar mensagens, avisar queda | Multiplayer da Godot, netfox, ENet, EOSG | `net/` | EOS | identificador do aparelho, IP |
| Interface | Menu, lobby, HUD, opções | Cenas `Control` da Godot | `ui/` | Rede, Regras | não |
| Progresso e opções | Ler e gravar arquivos locais | `FileAccess`, JSON | `game/save/` | Regras | não |
| Arte e áudio | Originais e arquivos prontos | Blockbench, Pixelorama, Earshot | `art/`, `assets/` | [ASSETS](ASSETS.md) | não |
| CI e exportação | Verificar e gerar os três builds | GitHub Actions | `.github/` | Godot | credenciais em secrets |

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

### Partida (US-01 a US-05)
1. O host soma pesos e posições a cada passo fixo e pede a `core/` o novo ângulo.
2. O disco gira como corpo cinemático, com velocidade limitada.
3. O host envia ângulos e posições; cada cliente suaviza.
4. `core/` diz se a partida acabou; o host anuncia o resultado e cada jogador grava o próprio ouro.

### Sala (US-06 a US-08)
Hoje, por ENet e IP direto (`net/session.gd`, `game/main.gd`):

1. `--host --players=N` abre a sala; `--join=ENDEREÇO` entra. Sem argumento joga-se sozinho.
2. N é o teto (`Session.capacity`): quem chega além disso é recusado, mesmo que todos cheguem juntos. Com N na sala ela é trancada. Quando todos acertaram o relógio do netfox, o host manda a todos, por RPC confiável, os ids e o número da rodada.
3. Cada computador monta o mesmo templo com o mesmo caminho de nós (o netfox os identifica pelo caminho). Só o host conta os 5 s e manda a rodada seguinte.
4. Se a sala acaba, o relógio para, o templo congela e o título da janela diz o motivo.

Com a Epic (PR 11):

1. O host cria a sala na EOS e recebe um código.
2. O convidado digita o código. A EOS conecta os dois direto ou por retransmissão.
3. Versões diferentes do jogo não entram na mesma sala; a mensagem pede para atualizar.

## 5. Dados
Não há banco de dados.

| Dado | Onde | Observação |
|---|---|---|
| Partida em andamento | Memória do host | Some ao fim |
| Progresso (ouro no lançamento; ferramentas e templos depois) | `user://progress.json` | Arquivo com número de versão |
| Opções | `user://options.cfg` | Entra na fatia vertical |
| Salas | EOS | Somem quando esvaziam |

- **Gravação segura:** escrever em arquivo temporário, copiar o atual para `.bak`, trocar pelo novo. Se o principal não abrir, usar o `.bak`.
- **Versão:** o arquivo tem o campo `version`; cada mudança de formato leva uma função de conversão e um teste com arquivo antigo. Arquivo de versão mais nova não é sobrescrito.
- **Trapaça:** dá para editar o arquivo. Aceito, porque não há ranking nem disputa.
- **Quando um banco faria sentido:** progresso entre plataformas, ranking protegido ou loja. Nada disso está previsto.

## 6. Segurança e privacidade
- **Autenticação:** sem cadastro. A EOS usa um identificador anônimo do aparelho.
- **Dados que saem do computador:** esse identificador, dados de conexão (IP) e o apelido digitado. A página do jogo informa isso. Numa conexão direta, os participantes da sala podem descobrir o IP uns dos outros; avaliar forçar retransmissão no protótipo.
- **Segredos:** credenciais da EOS fora do git, em `.env` local e secrets no CI. Os nomes entram em `.env.example` na fase do protótipo. O que vai dentro do jogo pode ser extraído, então a política do cliente na EOS recebe só o necessário para salas e conexão.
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
| Mecânica correta e sem graça | Arte desperdiçada | Playtest com blocos cinza antes da arte |
| Serviço da Epic mudar regra ou sair do ar | Salas param | `net/` isolado; ENet por IP continua funcionando |
| Câmera pixelada tremer ao mover | Visual ruim | Conferir na US-02, com câmera girando |

## 10. Trocar de engine
Documentação, arte (`.glb`, `.png`, `.ogg`) e o desenho das regras são reaproveitados. Código e cenas são reescritos. Não há camada de abstração sobre a Godot. A troca por Unity só volta à mesa se o protótipo de rede falhar.

## 11. Decisões (ADR)

| ADR | Decisão | Status |
|---|---|---|
| [0001](adr/0001-stack.md) | Godot 4.7.2, host autoritativo, EOS no itch.io | aceita |
