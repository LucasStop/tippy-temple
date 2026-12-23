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
| Fim de sala | O templo fica congelado até `leave()`; quem decide quando voltar é a tela | Dá para mostrar o motivo sobre o jogo parado | Chamar `leave()` em `_on_ended` (`game/main.gd`) |
| Abrir com sala aberta | Toda abertura sai antes da sala atual, sem perguntar | O menu não precisa controlar a ordem | Recusar em `_new_session` |
| Música | Sementes 404 (templo) e 77 (menu), escolhidas entre 12 candidatas pela emenda da repetição | Ninguém ouviu: a escolha foi só por medida | Trocar a semente em `art/music/README.md` |

## Depende só do Lucas
- Revisar telas, arte e som.
- Ler `native/playtest/LICENCA.txt`, escrita sem advogado.
- Gerar os pacotes com as chaves da Epic (`tests/playtest_build.sh`).
- Testar um controle na mão.
- Criar a conta no itch.io e publicar.
- Abrir o jogo em computador limpo nos três sistemas (#25).

## Travado por causa externa
Nada até agora.
