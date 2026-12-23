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
| Capacete do mergulhador | Roxo como na B00, com latão só no aro e nos detalhes | A cor identifica o jogador; o capacete todo de latão sumiria no piso | Trocar as cores em `art/generator/characters.js` |
| Símbolo da cozinheira | Além do avental, uma panela creme na tampa que ela usa na cabeça | O avental some sob a cabeça na câmera do jogo | Desenho `POT` em `art/generator/characters.js` |
| Coroa | Prata com pedras violeta sobre almofada roxa | Não confundir com a máscara dourada | Cores em `art/generator/lib.js` |
| Nomes dos nós | Pivô com o nome limpo (`head`); malha com `_mesh`, inclusive na Cartógrafa | A Godot não repete nomes no mesmo modelo | `art/generator/characters.js` |
| Agachar | Perna encurtada e corpo mais baixo | O boneco não tem joelho | Animação `crouch` |
| Pino e colunas | Pino de 32 m e colunas de 64 m, para a ponta de baixo não aparecer; rachaduras de 21 a 27 m da base, com pedaços faltando nos estágios 2 e 3 | O disco esconde o topo do pino | `art/generator/props.js` |
| Máscara | Sem o brilho animado pedido no DESIGN 3.4 | Fica para os efeitos (F04) | Criar o efeito em `game/` |
| Conexão | Direta quando possível | Menor atraso; em troca, quem está na sala pode descobrir o IP dos outros | Ligar a retransmissão (`relay_only`) |

## Depende só do Lucas
- Revisar telas, arte e som.
- Ler `native/playtest/LICENCA.txt`, escrita sem advogado.
- Gerar os pacotes com as chaves da Epic (`tests/playtest_build.sh`).
- Testar um controle na mão.
- Criar a conta no itch.io e publicar.
- Abrir o jogo em computador limpo nos três sistemas (#25).

## Travado por causa externa
Nada até agora.
