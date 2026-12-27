# Página do itch.io

Textos da página, escritos para a versão 1.0.0. **Publicada em 2026-12-27**, a pedido do Lucas: https://drafttake.itch.io/tippy-temple. Os três pacotes baixados da página pública são idênticos aos testados (`docs/PLAYTEST.md`). Mudou um texto aqui, mudar também na página.

## Configuração

| Campo | Valor |
|---|---|
| Título | Tippy Temple (Templo Torto) |
| Endereço sugerido | `tippy-temple` |
| Tipo de projeto | Downloadable |
| Classificação | Game |
| Estado | Released |
| Preço | No payments (grátis) |
| Gênero | Puzzle |
| Tags | `co-op`, `multiplayer`, `physics`, `3d`, `funny`, `short` |
| Línguas | Portuguese (Brazil), English |
| Jogadores | 2 a 4, Online multiplayer (networked) |
| Entradas | Keyboard, Mouse, Gamepad (any), Xbox controller, Playstation controller |
| Acessibilidade | Subtitles, Configurable controls |
| Uso de IA generativa | Sim: Graphics, Sound, Text & Dialog, Code |
| Capa | `design/itch/cover.png` (630 × 500) |
| Capturas | `design/screenshots/telas/`: `t03-seguro-en.png`, `t03-escorregando-en.png`, `t03-virando-en.png`, `t02-lobby-pronto-en.png`, `t04-vitoria-en.png` |

Arquivos, todos gerados por `tests/playtest_build.sh` em `build/`:

| Arquivo | Marcar como |
|---|---|
| `templo-torto-windows.zip` | Windows |
| `templo-torto-mac.zip` | macOS |
| `templo-torto-linux.zip` | Linux |

## English

**Short description:** Carry the relics out before the temple tips over. Online co-op for 2 to 4 people.

> The temple balances on a single stone pin, and it tilts with the weight of whoever is on it. That includes you, your friends and everything you are carrying.
>
> Talk to each other, spread out, push the statues as a counterweight and get the relics to the door. The longer you take, the less tilt the pin can stand.
>
> - Online co-op for 2 to 4 people, by room code. No account and no router settings.
> - Matches of a few minutes.
> - Keyboard or controller, with remappable buttons.
> - English and Brazilian Portuguese.
> - Sound captions, larger text and reduced motion.
>
> You need at least two people, each on their own computer, and a voice call helps a lot. This first release has one temple.
>
> **How to open it**
>
> The game has no paid signature, so your system will warn you the first time.
>
> - **Windows (64-bit):** extract the whole zip and open `tippy-temple.exe`. If "Windows protected your PC" appears, click "More info", then "Run anyway". If the firewall asks, allow access on private networks.
> - **macOS 11 or newer:** open the app once and close the warning. Then go to System Settings, Privacy & Security, and click "Open Anyway".
> - **Linux (64-bit):** extract the zip and run `tippy-temple.x86_64`. If needed, mark it as executable first.
>
> **Privacy**
>
> The game asks for no name, email or account. Your gold, options and nickname stay on your computer; the nickname, if you type one, is shown to the people in your room. Online rooms use Epic Online Services: Epic creates an anonymous identifier for your computer and receives your system name, computer model, IP address and connection quality data. The people in your room may also be able to see your IP address. The author receives none of this.
>
> **Use of AI**
>
> The code, 3D models, textures, icons, sound recipes and texts were made with Claude, an AI model, directed by the author. The music was generated with ACE-Step 1.5. Some sound effects start from CC0 recordings. The fonts are Fredoka and Nunito, made by people.
>
> This game uses Epic Online Services but is not made, sponsored or endorsed by Epic Games.

## Português

**Descrição curta:** Tirem as relíquias antes que o templo vire. Cooperativo online para 2 a 4 pessoas.

> O templo se equilibra em um único pino de pedra e inclina com o peso de quem está nele. Isso inclui você, seus amigos e tudo o que vocês carregam.
>
> Conversem, espalhem-se, empurrem as estátuas como contrapeso e levem as relíquias até a porta. Quanto mais demoram, menos inclinação o pino aguenta.
>
> - Cooperativo online para 2 a 4 pessoas, por código de sala. Sem conta e sem mexer no roteador.
> - Partidas de poucos minutos.
> - Teclado ou controle, com botões que dá para trocar.
> - Português e inglês.
> - Legendas de som, texto maior e menos movimento.
>
> É preciso ter pelo menos duas pessoas, cada uma no seu computador, e uma chamada de voz ajuda muito. Este primeiro lançamento tem um templo.
>
> **Como abrir**
>
> O jogo não tem assinatura paga, então o sistema avisa na primeira vez.
>
> - **Windows (64 bits):** extraia o zip inteiro e abra `tippy-temple.exe`. Se aparecer "O Windows protegeu o computador", clique em "Mais informações" e em "Executar assim mesmo". Se o firewall perguntar, permita o acesso em redes privadas.
> - **macOS 11 ou mais novo:** abra o app uma vez e feche o aviso. Depois vá em Ajustes do Sistema, Privacidade e Segurança, e clique em "Abrir Mesmo Assim".
> - **Linux (64 bits):** extraia o zip e abra `tippy-temple.x86_64`. Se precisar, marque o arquivo como executável antes.
>
> **Privacidade**
>
> O jogo não pede nome, e-mail nem conta. O ouro, as opções e o apelido ficam no seu computador; o apelido, se você digitar um, aparece para quem está na sala. As salas usam o Epic Online Services: a Epic cria um identificador anônimo para o seu computador e recebe o nome do sistema, o modelo do computador, o endereço IP e dados de qualidade da conexão. Quem está na sala também pode conseguir ver o seu endereço IP. O autor não recebe nada disso.
>
> **Uso de IA**
>
> O código, os modelos 3D, as texturas, os ícones, as receitas de som e os textos foram feitos com o Claude, um modelo de IA, sob a direção do autor. A música foi gerada com o ACE-Step 1.5. Alguns efeitos partem de gravações CC0. As fontes são Fredoka e Nunito, feitas por pessoas.
>
> Este jogo usa o Epic Online Services, mas não é feito, patrocinado nem apoiado pela Epic Games.

## Antes de publicar
A 1.0.0 foi liberada pelo Lucas em 2026-12-27, com o passo 2 ainda aberto na #25. A lista vale para as próximas versões.

1. Ler a licença (`ui/legal/`), escrita sem advogado.
2. Gerar os três zips e abrir cada um em um computador que nunca viu o jogo (#25). Em 2026-12-27 os três jogaram na mesma sala, mas em computadores que já conheciam o jogo; o Linux, em tela virtual (`docs/PLAYTEST.md`).
3. Conferir o nome, como abaixo.

## Nome: o que foi procurado
Busca feita em 2026-12-23. **Não é parecer jurídico** e não prova que o nome está livre.

- Buscas na web por "Tippy Temple" e "Templo Torto", com e sem as palavras jogo, marca e trademark: nenhum jogo nem registro com esses nomes exatos.
- Nomes parecidos que apareceram: "Tippy Tumble" e "Temple Topple". Há marcas de terceiros com a palavra "Temple" sozinha.
- O TMview, que reúne bases de vários países, não carregou resultados no navegador automático. Essa conferência ficou sem fazer.

Falta o Lucas pesquisar os dois nomes, à mão, nas classes 9 e 41, na [base do INPI](https://busca.inpi.gov.br/pePI/) e no [TMview](https://www.tmdn.org/tmview/).
