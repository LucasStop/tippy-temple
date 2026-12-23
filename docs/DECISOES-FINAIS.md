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
| Logo | Palavras em maiúsculas (dourado e vermelho) sobre o disco e o pino, sem personagem nem máscara do esboço | Lê melhor pequeno e serve sobre céu ou creme | Editar `art/ui/render.py` e rodar de novo |
| Ícone do aplicativo | Máscara de ouro sem a base escura, sobre o disco inclinado e o pino, sem texto | Poucas formas grandes, legível em 32 px | Editar `app_icon` em `art/ui/render.py` |
| Ícones de botão | Desenho próprio: Xbox em disco cinza, Switch em disco claro, PlayStation em disco roxo; nenhuma cor ou logotipo das marcas | Distingue as famílias sem copiar marca | Editar `art/ui/icons.py` |
| Tecla Ctrl no ícone | Escrita como `CTL` | As quatro letras não cabem em 16 px | Editar `key_ctrl` em `art/ui/icons.py` |
| Recursos do `.exe` | `modify_resources` ligado na exportação do Windows | Sem ele o `.exe` sai com o ícone da Godot | Voltar para `false` em `export_presets.cfg` |
| Rangido da pedra | Receita própria: porta rangendo bem grave e abafada fazendo o atrito, sobre estalos de rocha, um pouco de cascalho e ruído de fundo | O catálogo não tem pedra rangendo; o som precisa aguentar mudar de tom sem denunciar a repetição | Receita `CREAK` em `art/audio/generate.py`, ou trocar por gravação CC0 |
| Timbre da interface | Marimba nos botões, no pegar, na entrega e no aviso; toque de madeira ao mover o foco | Combina com o tom cômico e ensolarado | Trocar `--voice` em `art/audio/generate.py` |
| Aviso de perigo | Três batidas de marimba em lá agudo, o efeito mais alto do conjunto | Precisa se distinguir do erro da interface (duas notas graves) | Linha `danger` em `art/audio/generate.py` |
| Volume dos efeitos | Alvos em RMS (dBFS): perigo -12, passos com peso -17, passos -20, ações e interface -13 a -19, mover o foco -24, repetições -25 a -28. Na loudness momentânea (LUFS) as repetições ficam abaixo de pegar, soltar, cair, rachadura, virada e entrega | Aviso na frente; o que toca o tempo todo fica atrás | Coluna de volume em `art/audio/generate.py` |
| Progresso antigo | Arquivo sem `version` (só `gold`) é a versão 0 e vira a 1; nenhuma versão publicada o gravou, serve para exercitar a conversão | Ainda não há formato antigo de verdade | `ProgressFile.upgrade` e `tests/fixtures/progress_v0.json` |
| Convidado que sai no meio | Não ganha ouro, mesmo com relíquias já entregues; quem perde a ligação com o host conta como queda do host e ganha a metade | O GDD só fala da saída do host | `game/save/progress_keeper.gd` |
| Quem hospeda ou joga sozinho e sai no meio | Sair da sala ou fechar o jogo grava a metade, como derrota | Mesma regra da saída do host | `ProgressKeeper` |
| Progresso de versão mais nova | O jogo mostra o ouro que entender e não grava; o ouro ganho nessa versão velha se perde. Arquivo acima de 1 MiB conta como versão mais nova, mesmo se for lixo: nada é gravado até ele ser apagado | Nunca estragar o arquivo novo | `ProgressFile.add` |
| Jogo sem janela | Não lê nem grava o progresso | Teste e E2E nunca tocam no arquivo do jogador | `ProgressFile.path` |
| Padrão das opções | Volumes em 100%, idioma pelo sistema (português vira pt_BR, o resto en), texto em 100%, janela, segurar, legendas e redução de movimento desligadas | Não muda o jogo de quem nunca abriu as opções | `game/save/options.gd` |
| Tecla já em uso | A troca é recusada e diz qual ação usa; com confirmação, a outra ação fica com a entrada antiga; se ela fosse ficar sem nenhuma, a troca é recusada. Restaurar o padrão de uma ação também restaura, naquele aparelho, quem estiver usando a entrada padrão dela | Nunca há duas ações na mesma tecla | `Controls.rebind` e `Controls.reset` |
| O que dá para trocar | Teclas, botões do mouse (menos a roda) e botões do controle; analógico e gatilhos ficam fixos. Trocar o teclado de apontar substitui F e o botão do meio por uma só entrada | Uma entrada por ação é mais fácil de mostrar | `game/controls.gd` |
| Alternar | Um toque agacha ou agarra a estátua e outro solta; relíquia continua pegando e largando com um toque | A escolha vai com o comando, e o anfitrião decide pelo que o jogador carrega na hora | `game/player_input.gd`, `game/arena.gd` |
| Lugar da coroa | Coroa em (0, −4); vasos sobem de z = −6 para z = −3; máscara continua em (0, 6) | O templo segue em 0 grau e a tabela do GDD não muda. Com a máscara em (0, 9), levá-la sem preparo daria no mínimo 20 graus com dois, acima do escorregão | `layout` em `core/balance.gd`; refazer a tabela e `tilt_test.gd` |
| Cor da coroa | Roxo `#8E3FA8`, bloco baixo e largo | O laranja `#F2A71B` quase some no piso (contraste 1,0) e lembra a máscara | `game/item.gd` e `DESIGN.md` 3.4 |
| Ouro da coroa | 150 | Entre o vaso (100) e a máscara (250) | `gold` em `core/balance.gd` |
| Vaso levado sozinho | Com o colega parado na porta, o da esquerda vira o templo desde o começo; o da direita, só com a partida avançada | O peso explica tudo e ninguém resolve sozinho | `layout` ou rigidez em `core/balance.gd` |
| Dois jogadores, partida demorada | Sem ajuste de número: o plano sem estátuas só aguenta até cerca de 3,5 minutos de conversa; com estátuas não foi testado | Falta playtest para saber quanto as pessoas demoram | `limit_drop_every` ou `limit_min` em `core/balance.gd` |
| Versão | 0.3.0 em `project.godot` e `export_presets.cfg` | O templo mudou; a sala recusa versões diferentes | Trocar o número |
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
