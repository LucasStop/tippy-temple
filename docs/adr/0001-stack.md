# ADR 0001 — Stack do projeto

- Status: aceita em 2026-12-22, com o teste de arte aprovado pelo Lucas.
- Data: 2026-12-22

## Contexto
Jogo 3D cooperativo online para Mac, Windows e Linux, feito por uma pessoa num Mac, com ajuda de agentes de código, orçamento zero até a Steam e repositório público. A tabela abaixo foi aprovada pelo Lucas em 2026-12-22 junto com o plano.

## Decisão

| Camada | Escolha | Segunda opção | Motivo | Versão | Fonte | Verificado em |
|---|---|---|---|---|---|---|
| Engine | Godot | Unity 6.7 LTS | Licença MIT, cenas em texto, exporta para os três sistemas a partir do Mac | 4.7.2 | [releases](https://github.com/godotengine/godot/releases) | 2026-12-22 |
| Linguagem | GDScript tipado | C# | Netfox é feito nela; C# lá é experimental | da engine | [netfox](https://github.com/foxssake/netfox) | 2026-12-22 |
| Física | Jolt embutido, só no host | Rapier | Já vem na engine; não há garantia de resultado idêntico entre máquinas | da engine | [docs](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html) | 2026-12-22 |
| Rede | Multiplayer da Godot e netfox | Suavização sem previsão | Previsão do próprio movimento, MIT | 1.49.12 | [netfox](https://github.com/foxssake/netfox/releases) | 2026-12-22 |
| Conexão no itch.io | EOS pelo EOSG | noray | Atravessa o roteador sem servidor pago nem conta Epic do jogador | 3.1.0 | [EOSG](https://github.com/3ddelano/epic-online-services-godot/releases) | 2026-12-22 |
| Conexão na Steam | GodotSteam | EOS | Só na fase Steam | 4.24 | [GodotSteam](https://codeberg.org/godotsteam/godotsteam) | 2026-12-22 |
| Testes | gdUnit4 | GUT 9.7.1 | Roda por linha de comando e testa cenas | 6.2.3 | [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) | 2026-12-22 |
| Lint e formato | gdtoolkit | formatador da GDQuest | gdlint e gdformat | 4.8.0 | [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit/releases) | 2026-12-22 |
| CI | GitHub Actions e setup-godot | godot-ci | Grátis em repositório público | 2.5.0 | [setup-godot](https://github.com/chickensoft-games/setup-godot) | 2026-12-22 |

Godot fica na 4.7.2, e não na 4.8, porque o gdUnit4 declara suporte só até a 4.7.1.

## O que já foi testado
- Godot 4.7.2 abre em modo headless no Mac M4 Pro.
- gdUnit4 6.2.3 roda na 4.7.2: teste que passa devolve código 0, teste que falha devolve 100.
- Modelo com textura e animação vai do Blockbench 5.2.4 para a Godot 4.7.2 em `.glb`, e aparece pixelado com ampliação inteira em três tamanhos de janela, no Mac.

- Exportação para os três sistemas a partir do Mac. O build do Mac abre; os de Windows e Linux só foram gerados.
- EOSG no Mac Apple Silicon: as classes nativas carregam no projeto e no app exportado, e cada pacote leva só a biblioteca do próprio sistema.

## Addons instalados
Lidos antes de instalar, em 2026-12-22. Destes, só o EOSG traz código nativo.

| Addon | Versão | O que a leitura mostrou |
|---|---|---|
| netfox e netfox.internals | 1.49.12 | Não abre processo nem conexão própria. Descarta dado de quem não é dono do objeto e não aceita objeto vindo da rede. Exceção: na 1.49.12 a ordem de acertar o relógio vale vinda de qualquer um, até no anfitrião; `net/clock_guard.gd` confere o remetente e o número antes. Rever ao atualizar |
| gdUnit4 | 6.2.3 (commit `f2e4f86`) | Abre conexão local para o executor de testes, consulta atualização só dentro do editor e pode chamar `dotnet`. Plugin do editor desligado e pasta fora dos builds |
| EOSG (EOS SDK 1.20.1.2) | 3.1.0 (commit `705827e`), MIT | Binários nativos para os três sistemas, lidos só como arquivo compilado. O GDScript não abre processo. A única rede própria é o transporte ENet do `HMultiplayer` (porta UDP), não usado aqui; a da Epic é do SDK, na biblioteca. Só os plugins de editor gravam arquivo. Plugin do editor desligado |

### EOSG
- **Fora do git:** `addons/epic-online-services-godot/download.sh` baixa os pacotes de macOS, Windows e Linux da release, confere o SHA-256 fixo e instala. O CI guarda os zips em cache pela soma do script.
- **Plugin desligado:** ligá-lo registra 15 autoloads e cria os campos `eosg/credentials/*` em Project Settings. Valor preenchido ali iria para o `project.godot`; o commit local e o CI falham se isso acontecer. As credenciais entram por código (`net/eos.gd`): variáveis `EOS_*` no desenvolvimento e `net/eos_credentials.gd` gerado no build.
- **Uso:** `net/eos.gd` carrega `HPlatform`, `HAuth`, `HLobbies` e `HP2P` por caminho e usa o `EOSGMultiplayerPeer`. O `HMultiplayer` do addon fica de fora, porque assumiria o `multiplayer_peer` e a entrada que já são da `Session`. Os testes conferem os nomes chamados quando o addon está baixado; o CI roda a suíte sem ele.
- **Sem o download:** o autoload `EosgCheck` avisa e o resto segue. Se o addon for apagado de um projeto já importado, a primeira abertura mostra erro de biblioteca ausente; depois de `--import` some.
- **Licença do SDK** ([acordo da Epic](https://onlineservices.epicgames.com/services/terms/agreements), seção 3.1): o binário só pode ser distribuído dentro do jogo, para quem aceita uma licença de usuário final que isente a Epic de garantias e responsabilidade. A seção 6.5 pede as atribuições de terceiros da pasta `ThirdPartyNotices` do SDK, que os pacotes do EOSG não trazem. `tests/playtest_build.sh` põe os dois no pacote, com a licença da Godot, do netfox e do EOSG, e o jogo pede o aceite na primeira abertura, antes do menu (`ui/screens/license_screen.gd`). O arquivo da Epic não vai para o git: baixar o "C SDK" 1.20.1.2 no portal do desenvolvedor e copiar `ThirdPartyNotices/ThirdPartySoftwareNotice.txt` para `.export/eos-notices-1.20.1.2/`. Trocar a versão do EOSG exige trocar esse arquivo e o hash no script.
- **Assinatura no Mac:** a Godot reassina o framework do EOSG e o selo fica inválido (`codesign --verify --deep --strict` reprova). `tests/playtest_build.sh` reassina o framework e o app e para se a verificação falhar. O pacote de `tests/export.sh` sai sem essa correção: não distribuir.

## Código nativo próprio
`native/xpad/` é uma extensão em C, só para Mac, de 2026-12-22. O macOS não mostra como controle os aparelhos com fio do protocolo do Xbox 360, como o Acer NGR200, e a Godot 4.7.2 não traz a parte do SDL que os leria. A extensão lê o USB sem driver, sem permissão extra e sem tomar o aparelho de outro programa.

- `native/xpad/build.sh` gera a biblioteca para Apple Silicon e Intel. O binário é commitado porque o CI exporta no Linux, que não compila para Mac.
- Lê um controle por vez, sem vibração e sem receptor sem fio.
- Pode ser removida se uma versão futura da Godot ler esses controles sozinha.

## O que ainda não foi testado
- Build de Linux em máquina real (o CI só o abre sem janela) e mais de dois jogadores pela EOS. Netfox com EOSG e a conexão pela EOS funcionaram entre Mac e Windows em redes diferentes ([ensaio](../PLAYTEST.md#ensaio-técnico)). Falta ver se o pixel treme quando a câmera se move ou gira: o teste usou câmera parada.

## Alternativas consideradas
- **Unity 6.7 LTS:** madura, muito material e retransmissão própria com cota grátis. Perde por ter código fechado, licença de US$ 2.310 por ano acima de US$ 200 mil e build de Windows feito no Mac limitado a Mono. É o plano B.
- **Unreal 5.9:** o melhor 3D realista. Perde por ser pesada para visual pixelado, cobrar 5% acima de US$ 1 milhão e não termos achado suporte oficial para gerar Windows a partir do Mac.
- **Bevy:** interessante em Rust, mas a API ainda quebra entre versões.

## Consequências
- **Positivas:** custo zero, arquivos que dá para revisar no git, um só projeto para três sistemas.
- **Negativas e riscos:** a física não é repetida nos clientes, então objetos soltos chegam com pequeno atraso; dependemos de addons mantidos por poucas pessoas; Windows e Linux precisam de teste em máquina real.
- **Impacto em testes e design:** o CI não tem placa de vídeo, então visual e desempenho são conferidos à mão.
