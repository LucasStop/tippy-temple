# Playtest do protótipo cinza

Foi escrito para decidir se o projeto seguia para a arte final (#18). O Lucas o dispensou em 2026-12-23; ver [Resultado](#resultado). Quem conduz é o Lucas, com 2 ou 3 pessoas que nunca viram o jogo.

## Passa quando
- cinco partidas seguidas terminam entre computadores em casas diferentes; e
- pelo menos dois de cada três testadores pedem outra partida sem ninguém sugerir.

Se falhar, muda o design ou a rede antes de produzir telas, arte e som.

## Antes
1. Gerar os pacotes com `tests/playtest_build.sh` e mandar a cada pessoa só o do sistema dela. Não publicar em lugar aberto: as chaves da Epic vão dentro.
2. Pedir que abram o jogo antes do dia, para resolver os avisos do Windows ou do Mac. O `LEIA-ME.txt` do pacote ensina.
3. Marcar 45 minutos, com chamada de voz. Pedir permissão se for gravar.
4. Conferir que todos têm a mesma versão.

## Ensaio técnico
Feito em 2026-12-23 pelo agente, com os pacotes gerados do commit `04dc43d`, entre o Mac e o Nitro em redes diferentes, pela Epic. Não substitui o playtest: ninguém avaliou se o jogo é divertido. Os lançadores `jogar-online.*` da tabela existiram até a versão 0.6.0; hoje a sala se abre pelo menu.

| O que | Resultado |
|---|---|
| Sala no Mac, entrada pelo Nitro (`jogar-online.bat`) | Conectou; partida igual nos dois |
| Sala no Nitro, entrada pelo Mac (`jogar-online.command`) | Conectou; partida igual nos dois |
| Cinco partidas seguidas na mesma sala | Terminaram e recomeçaram sozinhas, sem ninguém cair; todas foram fuga com 0 de ouro |
| Convidado fecha o jogo e volta com o mesmo código | Esperou e jogou a partida seguinte |
| Convidado cai sem sair (processo morto) | Boneco sumiu em cerca de 5 s; voltou com o mesmo código |
| Anfitrião fecha o jogo | Convidado viu "Sala encerrada: o anfitrião saiu" |
| Anfitrião cai sem sair (processo morto) | Mesmo aviso em 5 a 6 s |

Não coberto:
- Latência de 100 ms entre as duas redes. Os 100 ms são testados com atraso simulado em `tests/e2e/two_players.sh five`.
- Os avisos de segurança num Mac que nunca viu o jogo. O macOS rejeita a assinatura do app (`spctl`), como o `LEIA-ME.txt` prevê, mas no Mac do ensaio ele abriu sem mostrar o aviso.
- O aviso azul do Windows ("O Windows protegeu o computador"). Com o lançador marcado como baixado, apareceu o "Aviso de Segurança"; o teste parou nele, sem executar.
- Quatro jogadores pela Epic. Três foram testados em 2026-12-27.
- Atraso com a retransmissão obrigatória da Epic (`--relay`) comparado ao da conexão comum.

### Versão 1.0.0, pelo menu
Feito em 2026-12-23 pelo agente, com a versão exportada do código do PR #70, sem as chaves da Epic: Mac e Nitro por ENet, pela rede privada do Tailscale.

| O que | Resultado |
|---|---|
| Licença, menu, criar sala no Mac e entrar pelo Nitro com o código | Funcionou; os dois se viram prontos |
| Andar nos dois computadores | Mesma posição e mesma inclinação nas duas telas |
| Pegar a máscara, escorregar, cair e virar o templo | Avisos, queda e derrota nos dois |
| Fim da partida | "The temple flipped", 50 de ouro guardados em cada computador |
| Segunda rodada | Começou sozinha nos dois |
| Quadros por segundo no Nitro | 131 a 144, medidos a cada segundo com `--print-fps` |
| Erros no registro | Nenhum nos dois |

O ensaio achou um defeito: o nível de bolha dizia "Seguro" enquanto o templo virava. Corrigido com teste em `tests/ui/hud_test.gd`. A sala pelo menu com a Epic foi testada depois, como abaixo.

### Versão 1.0.0, três sistemas pela Epic
Feito em 2026-12-27 pelo agente, com os três pacotes gerados em 2026-12-23. Mac em uma rede; Windows e Linux no Nitro, em outra. O Linux foi um Ubuntu 24.04 recém-extraído, com tela virtual, dentro do WSL: não é um computador com Linux instalado, e o som e a placa de vídeo não foram testados nele.

| O que | Resultado |
|---|---|
| Abrir o pacote de Linux | Licença, menu e entrada por código funcionaram |
| Sala criada no Mac pelo menu, Windows e Linux entrando pelo código | Os três prontos na mesma sala, três personagens diferentes |
| Andar nos três | Mesma posição e mesma inclinação nas três telas |
| Cair do templo | Aviso e volta à ponte |
| Todos na ponte sem relíquia | "Escape", 0 de ouro, rodada seguinte começou sozinha |
| Pegar o vaso, levar à ponte e sair | "Victory!", 100 de ouro nos três |
| Windows morto no meio da partida | Mac avisou "Diver dropped out" em 6 s; a partida seguiu |
| Mac (anfitrião) morto no meio da partida | Linux voltou ao menu com aviso em até 7 s |

**Uma queda sem causa encontrada.** Na primeira entrada, o Windows saiu do saguão segundos depois, com o aviso do Firewall do Windows aberto na tela. Outras 12 entradas, de 25 a 60 s cada, ficaram firmes: em pasta sem regra no Firewall, bloqueada e liberada, com a janela minimizada e com troca de foco. O Firewall não é a causa. O que se sabe é que os dois lados passaram 5 s sem se ouvir, o que uma falha da internet também faz. A tela acusava quem hospeda ("The host left"), e ele não tinha saído: o texto agora diz também que a conexão pode ter caído.

**Pacotes finais.** Refeitos em 2026-12-27 no commit `90ebcd1`, já com esse texto, e enviados ao rascunho do itch.io. Repetido com eles: Windows criou a sala e o Linux entrou; Mac criou a sala, e Windows e Linux entraram. A partida abriu igual em todas as telas, e quem hospedava foi derrubado nas duas vezes: os convidados leram "The host left or the connection dropped". A partida completa, até a vitória, não foi repetida com esses pacotes.

## Durante
1. Dizer só isto: "Vocês são ladrões de relíquias. Levem o que conseguirem até a porta por onde entraram." **Não explicar a inclinação, o peso nem o contrapeso.**
2. Passar os comandos. Um testador abre a sala e passa o código. Contar o tempo a partir do primeiro passo no templo.
3. Jogar cinco partidas. Não dar dica; se travarem por 3 minutos, anotar onde e só então ajudar.
4. Depois da quinta, ficar em silêncio por uns 20 segundos e anotar quem pede outra.

Quem abre a sala joga: não há modo de assistir, e a partida só termina quando todos os da sala saem ou caem. Com 2 testadores ou mais, o Lucas fica fora da sala e assiste pela tela compartilhada na chamada. Com 1, entra para completar e não lidera.

## O que anotar

| Pergunta (GDD, seção 13) | Como medir | Resposta |
|---|---|---|
| Entendem a inclinação em até um minuto, sem explicação? | Tempo até alguém falar ou agir para equilibrar | |
| Conversam para planejar ou só correm? | Uma frase dita por partida | |
| Quem cai ri ou se irrita? | Reação na primeira e na última queda | |
| Dois jogadores conseguem as quatro relíquias em até 5 tentativas? | Número da partida, ou "não" | |
| Pedem para jogar de novo? | Quem pediu, sem sugestão | |

| Partida | Jogadores | Resultado e ouro | Alguém caiu da rede? | Algo travou ou pulou na tela? |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |
| 4 | | | | |
| 5 | | | | |

## Depois, com cada pessoa
1. O que você contaria deste jogo para um amigo?
2. Em que momento ficou confuso ou chato?
3. O que você tentou fazer e o jogo não deixou?

## Resultado
Não aplicado. Em 2026-12-23 o Lucas decidiu não chamar testadores e seguir para telas, arte e som.

O que isso deixa em aberto: ninguém de fora jogou, então não se sabe se a inclinação é entendida sem explicação nem se as pessoas pedem outra partida. O equilíbrio dos números é conferido só por cálculo e pelos testes. O roteiro acima continua valendo se alguém for chamado depois; nesse caso, registrar aqui a data e as respostas, sem nome de testador.
