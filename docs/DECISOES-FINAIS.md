# Decisões para a revisão final

Escolhas feitas sem parar o trabalho, para o Lucas confirmar ou trocar de uma vez antes de publicar. Autorizado em 2026-12-23. A versão 1.0.0 saiu em 2026-12-27 com estas escolhas: o Lucas aprovou telas, arte e som em conjunto, sem passar por esta lista item a item.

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
| Máscara | Textura sem brilho animado; o brilho é uma partícula (F04) | Basta para o DESIGN 3.4 e não mexe no modelo | `_sparkle` em `game/item.gd` |
| Conexão | Direta quando possível | Menor atraso; em troca, quem está na sala pode descobrir o IP dos outros | Ligar a retransmissão (`relay_only`) |
| Criar e entrar (T02) | Uma tela para criar e outra para entrar, com um botão para trocar | Um botão principal por tela | Juntar as duas |
| Quantidade de jogadores | Escolhida ao criar, de 2 a 4; começa em 4 | A sala aceita até 4 | Trocar o valor inicial |
| Começar partida | Botão só do anfitrião, ligado com 2 ou mais prontos. Nas salas abertas pela linha de comando o jogo começa sozinho quando a sala enche | Permite jogar sem esperar quem não veio | Tirar o botão e manter o início automático |
| Entrar no meio da partida | Tela de espera com quem está jogando e quantas relíquias já foram entregues | Mostra que não travou | Trocar por só um aviso |
| Botão de pausa no HUD | Nenhum; só Esc ou Start | O HUD mostra apenas nível, relíquias e avisos | Pôr um botão no canto |
| Nível de bolha | Bolha no lado alto e seta para o lado baixo | Bolha de verdade sobe, e a US-09 pede o lado baixo | Mover a bolha para o lado baixo |
| Opções (T05) | Três abas: som, jogo e teclas | Cabe com texto a 150% | Lista única com rolagem |
| Conflito de tecla | Oferece trocar as duas ou cancelar | Ninguém fica sem tecla | Recusar a tecla repetida |
| Sair | Sair do jogo e sair da sala antes da partida não pedem confirmação | Só sair da partida pede (`DESIGN.md` §6) | Pedir confirmação |
| Onde cada falha aparece | Erro de criar ou entrar fica no próprio formulário; o que tira o jogador da sala ou da partida, e a falta da biblioteca ou das chaves da Epic, abre diálogo sobre o menu | Quem está preenchendo corrige ali mesmo | Levar tudo para diálogo |
| Aviso de queda do host | Diz que a partida acabou e quanto ouro foi guardado (metade do entregue, como na derrota) | O GDD grava como derrota | Tirar o valor do texto |
| Lugar dos avisos no HUD | Avisos no alto, ao centro, abaixo da altura dos painéis de relíquias e de vaga; legenda de som no canto de baixo, à direita | Não cobre as relíquias nem o nível | Mudar no protótipo |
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
| Versão | 1.0.0 em `project.godot` e `export_presets.cfg` | Primeiro lançamento; a sala recusa versões diferentes | Trocar o número |
| Fim de sala | O templo fica congelado até `leave()`; quem decide quando voltar é a tela | Dá para mostrar o motivo sobre o jogo parado | Chamar `leave()` em `_on_ended` (`game/main.gd`) |
| Abrir com sala aberta | Toda abertura sai antes da sala atual, sem perguntar | O menu não precisa controlar a ordem | Recusar em `_new_session` |
| Música | Sementes 404 (templo) e 77 (menu), escolhidas entre 12 candidatas pela emenda da repetição | Ninguém ouviu: a escolha foi só por medida | Trocar a semente em `art/music/README.md` |
| Escala da interface | Raiz escalada por `min(altura/1080, largura/1600)`; `text_scale` só na fonte | O stretch da janela quebraria o `PixelView`; a largura mínima evita cortar em janela estreita | `Interface.scale_for` |
| Controle nos menus | A confirma e B volta, somados a `ui_accept` e `ui_cancel` em tempo de execução | As ações padrão da Godot não têm botão de controle nessas duas | `Interface._add_pad_actions` |
| Tentar de novo na queda | Leva à tela de entrar com código (ou criar, se a sala caiu) | O menu não guarda o código usado | `ui/fall_dialog.gd` |
| Sala direta pela linha de comando | `--host`, `--join` e `--online` não abrem o menu; com `--e2e` não há interface | Os pacotes de teste e o E2E continuam iguais | `Main._ready` |
| Envio do apelido | Vai ao confirmar ou ao sair do campo, não a cada letra | Menos mensagens na rede | `LobbyScreen._send_nickname` |
| Quem saiu do lobby | A vaga mostra "desconectado" até outra pessoa ocupar | O lobby da rede tira a pessoa na hora | `LobbyScreen._seats` |
| Campo de texto | Escreve assim que ganha o foco; cima e baixo mudam o foco | Quem chega pelas setas ou pelo controle não precisa de Enter | `UiKit.text_field` |
| Código só com controle | As letras do código aparecem na tela quando o último aparelho é um controle; completo o código, o foco vai para "Entrar na sala" | Sem elas, quem só tem o controle não entrava por código. Não está no protótipo | `letters` em `ui/screens/join_screen.gd` |
| Licença | Aceita uma vez, na primeira abertura do jogo, antes do menu; vale de novo se o texto mudar de versão | O acordo da Epic exige o aceite, e o menu tornou os lançadores desnecessários | `VERSION` em `ui/screens/license_screen.gd` |
| Sistemas do pacote | Windows, macOS e Linux, cada um no seu zip | O CI já exporta os três. O de Linux nunca foi aberto numa máquina Linux de verdade | Laço em `tests/playtest_build.sh` |
| Controle na aba Teclas | As mesmas linhas mostram o teclado ou o controle, conforme o último aparelho; andar no controle é sempre o analógico | O protótipo só tem o teclado, e sem seletor não há o que aprender | `ui/screens/options_screen.gd` |
| Cancelar a escuta | Esc sempre; no controle, Start; B cancela só quando se espera uma tecla | B precisa poder ser escolhido | `OptionsScreen._cancels` |
| Restaurar padrão | Só o lado na tela (teclado ou controle) | Não desfaz o que não está à vista | `OptionsScreen.restore` |
| Tela cheia | Ao abrir as opções, vale o estado real da janela | Mexer no volume não pode tirar quem entrou em tela cheia pelo sistema | `OptionsScreen.build` |
| Vão da porta no desenho | Postes, viga, tábuas e corrimão abrem 0,65 m além de `door_half_width` | Sem isso o boneco atravessa o poste; a regra não muda | `CLEARANCE` em `game/temple.gd` |
| Relíquia nas mãos | Encolhida para 80 a 85% e abaixo do pivô `hold` | No pivô, cobria o rosto | `IN_HANDS` em `game/item.gd` |
| Rachadura do pino | Quatro faixas iguais entre o limite inicial e o mínimo | Há quatro modelos | `Balance.pin_stage_at` |
| Fundo | Seis colunas fixas, topo baixo, névoa em faixas | A da frente nunca cobre o disco em nenhum giro | `COLUMNS` em `game/temple.gd` |
| Nível de bolha no chão | Afundado 6 cm | Para não engolir os pés de quem passa | `level.position.y` em `game/temple.gd` |
| Som sem direção | Todos ouvem tudo no mesmo volume, menos os passos dos outros, 6 dB abaixo | A câmera mostra o templo inteiro | `OTHERS_DB` em `game/temple_sound.gd` |
| Quando o perigo volta atrás | 1 grau abaixo do ponto em que entrou | Perto do limite, aviso e música piscariam | `SLACK` em `core/danger.gd` |
| Volume da música | 6 dB abaixo do arquivo; a camada de perigo entra em 1 s | O rangido é o aviso principal | `LEVEL_DB` e `FADE_SECONDS` em `game/music.gd` |
| Apontar com controle | Um ponto 3 m à frente do personagem | Sem mouse não há cursor, e uma mira a mais complicaria o controle | `ping_distance` em `core/balance.gd` |
| Tela da derrota | Abre 1,5 s depois de o templo virar | Antes disso o painel cobriria a queda | `FLIP_SECONDS` em `ui/interface.gd` |
| Tremor no perigo | Um pixel da imagem, só em "Virando", e nunca com "reduzir movimento" | Mais do que isso borra o contorno | `_shake` em `game/pixel_view.gd` |
| Fechar a sala com gente dentro | Pede confirmação ao anfitrião | Esc apertado sem querer tirava todos da sala | `LobbyScreen.back` |
| Avisos da partida | Logo abaixo dos painéis do alto, seguindo a altura deles | Com distância fixa, tocavam o painel de relíquias em 3024 × 1964 | `NOTICES_GAP` em `ui/screens/hud_screen.gd` |

## Depende só do Lucas
- Revisar telas, arte e som.
- Ler `ui/legal/license_pt.txt` e `ui/legal/license_en.txt`, escritas sem advogado.
- Gerar os pacotes com as chaves da Epic (`tests/playtest_build.sh`).
- Testar um controle na mão.
- Criar a conta no itch.io e publicar.
- Abrir o jogo em computador limpo nos três sistemas (#25).

## Travado por causa externa
- Busca de marca no TMview: a página não carregou. O que foi pesquisado está em `docs/ITCH.md`; falta conferir "Tippy Temple" e "Templo Torto" no INPI e no TMview.
