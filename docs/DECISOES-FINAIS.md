# Decisões para a revisão final

Escolhas feitas sem parar o trabalho, para o Lucas confirmar ou trocar de uma vez antes de publicar. Autorizado em 2026-12-23. Nada aqui está aprovado por ele.

| Assunto | O que foi escolhido | Por quê | Como trocar |
|---|---|---|---|
| Apelido | Campo no lobby (T02), até 16 letras; vazio usa o nome do personagem | Uma tela a menos | Mover o campo |
| Queda do host | Diálogo sobre o menu (T01), com o motivo | O jogador já volta para onde pode agir | Trocar a tela de destino |
| Pausa | Menu só para quem apertou; a partida segue | Parar o jogo de todos deixaria um jogador travar os outros | Regra em `game/` |
| Lugar apontado | Marcador com cor e símbolo do jogador por 4 s, um por jogador | Aparece sem encher a tela | Tempo em `core/balance.gd` |
| Ouro guardado | Menu (T01) e fim da partida (T04) | Os dois momentos em que ele importa | Tirar de uma das telas |
| Personagem | Pela ordem de entrada na sala | Garante quatro diferentes sem tela de escolha | Criar escolha no lobby |
| Conexão | Direta quando possível | Menor atraso; em troca, quem está na sala pode descobrir o IP dos outros | Ligar a retransmissão (`relay_only`) |
| Padrão das opções | Volumes em 100%, idioma pelo sistema (português vira pt_BR, o resto en), texto em 100%, janela, segurar, legendas e redução de movimento desligadas | Não muda o jogo de quem nunca abriu as opções | `game/save/options.gd` |
| Tecla já em uso | A troca é recusada e diz qual ação usa; com confirmação, a outra ação fica com a entrada antiga; se ela fosse ficar sem nenhuma, a troca é recusada. Restaurar o padrão de uma ação também restaura, naquele aparelho, quem estiver usando a entrada padrão dela | Nunca há duas ações na mesma tecla | `Controls.rebind` e `Controls.reset` |
| O que dá para trocar | Teclas, botões do mouse (menos a roda) e botões do controle; analógico e gatilhos ficam fixos. Trocar o teclado de apontar substitui F e o botão do meio por uma só entrada | Uma entrada por ação é mais fácil de mostrar | `game/controls.gd` |
| Alternar | Um toque agacha ou agarra a estátua e outro solta; relíquia continua pegando e largando com um toque | A escolha vai com o comando, e o anfitrião decide pelo que o jogador carrega na hora | `game/player_input.gd`, `game/arena.gd` |

## Depende só do Lucas
- Revisar telas, arte e som.
- Ler `native/playtest/LICENCA.txt`, escrita sem advogado.
- Gerar os pacotes com as chaves da Epic (`tests/playtest_build.sh`).
- Testar um controle na mão.
- Criar a conta no itch.io e publicar.
- Abrir o jogo em computador limpo nos três sistemas (#25).

## Travado por causa externa
Nada até agora.
