# GDD — Templo Torto (Tippy Temple)

Documento de design do jogo: regras, conteúdo e sensação. Histórias e aceite ficam no [PRD](PRD.md); visual no [DESIGN](../DESIGN.md); origem dos arquivos em [ASSETS](ASSETS.md).

Status: aprovado em 2026-12-22; escopo do lançamento alterado em 2026-12-22 (o primeiro lançamento leva só o Templo do Pino)

## 1. Resumo
- **Em uma frase:** amigos saqueiam um templo equilibrado num pino, e cada passo ou relíquia muda a inclinação do chão.
- **Gênero, câmera e jogadores:** cooperativo de física e coordenação, 3D com cara de pixel art, câmera oblíqua ortográfica, 2 a 4 jogadores online.
- **Duração de uma partida:** 4 a 6 minutos.
- **Pilares**, em ordem de desempate:
  1. O peso explica tudo. Quem cai entende por quê.
  2. Ninguém resolve sozinho. O bom plano exige conversar.
  3. Falhar é engraçado e rápido. Recomeçar leva segundos.

### Parentes próximos e o que muda
Busca feita em 22/12/2026 na Steam, no itch.io e no Roblox, por palavras-chave em inglês. Não achou jogo igual, mas não prova que não exista. Chão que inclina e recolher tesouro nele já existem; o que é nosso é a combinação de peso carregado, contrapeso planejado e fuga em grupo.

| Jogo | O que tem em comum | O que muda aqui |
|---|---|---|
| Gem Gladiator (itch.io), o mais próximo | Recolher gemas numa plataforma que inclina, com modo cooperativo | Lá se foge de uma pedra e se marca ponto; aqui o peso do que se carrega causa a inclinação e exige contrapeso |
| YuraYura! Tidying up the tilting tower (itch.io) | Disco suspenso que inclina | Lá é arcade de limpeza; aqui é cooperativo de saque |
| Keep the Platform from Falling 2 (Roblox) | Plataforma que não pode cair | Lá blocos caem do céu em ondas; aqui os próprios jogadores causam o desequilíbrio |
| Counterweight (Steam, em breve) | Física de equilíbrio com amigos | Lá é torre com traidor; aqui não há traidor nem construção |
| Sponge Break (Steam) | Jangada cooperativa com física | Lá é percurso; aqui é uma arena fechada com plano de saída |

### Nome
Decidido pelo Lucas em 2026-12-22: **Templo Torto** em português, **Tippy Temple** em inglês. A busca da Steam em 22/12/2026 não trouxe resultado para nenhum dos nomes abaixo. Falta checar marca registrada antes de publicar.

| Opção | Português / inglês | Observação |
|---|---|---|
| A (escolhida) | Templo Torto / Tippy Temple | Diz o que é o jogo, som parecido nas duas línguas |
| B | Desaprumo | Curto e único, mas só funciona em português |
| C | Top Heavy | Expressão pronta em inglês, difícil de achar em busca |

"Contrapeso" foi descartado: Counterweight já é um cooperativo anunciado na Steam.

## 2. Ciclo de jogo
- **A cada segundo:** andar, olhar o nível de bolha, avisar os outros, carregar ou empurrar peso.
- **A cada partida:** entrar, ler onde estão os pesos, preparar contrapesos, levar uma relíquia por vez até a porta, decidir se arrisca mais uma, sair.
- **Entre partidas:** o ouro fica guardado. Gastar em ferramentas e escolher o próximo templo vêm em atualização depois do lançamento.

## 3. Regras

### Inclinação
1. O templo é um disco de 10 m de raio apoiado no centro.
2. Cada corpo sobre o disco puxa para o seu lado: peso vezes distância do centro. Os puxões são somados como setas no plano.
3. A inclinação alvo é essa soma vezes a rigidez do templo. O chão gira até o alvo com velocidade limitada, então sempre há tempo de reagir.
4. Pular não alivia o peso: no ar, o jogador continua pesando no ponto do chão logo abaixo dele. Só sair do disco tira o peso.
5. A rigidez usa o número de jogadores do início da partida. Se alguém desconecta, o templo não muda de comportamento no meio do jogo.

### Escorregar e virar
1. Acima do ângulo de escorregão, tudo que está solto desliza para o lado baixo. Jogador parado e agachado não desliza. Quanto mais o chão passa do ângulo, mais rápido o deslize.
2. Acima do ângulo limite por 1,5 segundo seguido, o templo vira e a partida acaba.
3. O pino racha com o tempo: o ângulo limite diminui aos poucos até um mínimo. Isso substitui um cronômetro na tela.

### Relíquias e contrapesos
1. Cada jogador carrega uma relíquia por vez. Carregando, anda mais devagar e soma o peso dela ao seu.
2. Relíquia grande pode ser carregada por uma pessoa, mas devagar.
3. Relíquia solta pesa onde estiver. Se cair do disco, está perdida.
4. Estátuas não são carregadas, só empurradas ou puxadas. Servem de contrapeso. Abaixo do ângulo de escorregão ficam onde estão; acima, escapam da mão e deslizam como tudo que está solto. Estátua que sai do disco está perdida, inclusive pela porta.
5. A porta fica na borda do disco e dá numa ponte fixa. A relíquia conta quando chega à ponte. Nesse instante, o peso dela e o de quem a carrega saem do templo, e o contrapeso que sobrou puxa para o outro lado. Relíquia solta que desliza pela porta também conta.
6. Quem cruza a borda dentro do arco da porta chega à ponte em qualquer inclinação, sem precisar pular. A 8 graus a borda já desce 1,4 m, mais que a altura do pulo; sem essa regra, o bom plano da tabela da seção 4 não teria saída.

### Cair e voltar
Quem cai do disco volta na ponte depois de 8 segundos, sem o que carregava. A relíquia cai junto e se perde, mesmo que ele tente soltá-la no ar; a estátua que ele empurrava fica no disco. Passou da borda no ar, caiu: não dá para voltar no meio do pulo. O peso dele some na queda e só volta quando ele entra de novo no disco.

### Fim da partida
A saída só é avaliada depois que todos os jogadores conectados entraram no disco ao menos uma vez. Ela vale quando todos ficam juntos na ponte por 3 segundos. Quem caiu e ainda não voltou não conta como fora, então a partida espera.

| Situação | Resultado |
|---|---|
| Todos na ponte por 3 segundos, com ao menos uma relíquia entregue | Vitória: ouro inteiro das relíquias entregues |
| Todos na ponte por 3 segundos, nenhuma relíquia entregue | Fuga: sem ouro |
| Templo vira | Derrota: metade do ouro das relíquias já entregues, arredondada para baixo |

### Casos de borda
- **Jogador desconecta:** o peso dele sai do templo e o que carregava cai no lugar. A partida segue. Desconectar não muda o destino da carga: quem já tinha caído perde a relíquia, e quem já tinha cruzado a porta a entrega.
- **Quem hospeda sai:** a partida acaba para todos com aviso claro; o ouro das relíquias entregues é gravado como derrota. Trocar de host no meio fica fora da primeira versão.
- **Entrar no meio:** não é permitido; quem chega, ou volta depois de sair, espera na sala a próxima partida.
- **Todos caídos ao mesmo tempo:** a partida continua, porque todos voltam. Só o templo virar encerra com derrota.
- **Nova partida:** começa 5 segundos depois do fim da anterior, no protótipo.

## 4. Números de balanceamento
Valores iniciais para o protótipo. Todos são hipótese até o playtest. Peso em unidades: um jogador pesa 1.

| Número | Valor inicial |
|---|---|
| Raio do disco | 10 m |
| Rigidez | 1,6 grau dividido pelo número de jogadores, por unidade de peso e metro (0,8 com dois) |
| Velocidade máxima de inclinação | 12 graus por segundo |
| Ângulo de escorregão | limite menos 7 graus |
| Ângulo limite | começa em 25 graus, cai 1 grau a cada 30 segundos, de forma contínua, mínimo 15 |
| Velocidade do jogador | 5 m/s; 3,5 com relíquia pequena ou média; 2 com a grande |
| Altura do pulo | 1,2 m |
| Gravidade | 20 m/s² |
| Alcance para pegar e empurrar | 1,6 m |
| Velocidade empurrando ou puxando estátua | 2 m/s |
| Velocidade do deslize | 1 m/s ao passar do ângulo, mais 0,5 por grau acima, máximo 8 |
| Inclinação máxima do disco | 45 graus |
| Porta e ponte | 3 m de largura; ponte de x = 10 a x = 16, com corrimão |
| Peso das relíquias | pequena 1, média 1,5, grande 2 |
| Peso da estátua | 2 |
| Ouro | pequena 100, média 150, grande 250 |

### Templo da primeira versão, conferido por cálculo
Centro em (0, 0), porta em (10, 0). Relíquia grande em (0, 6), média em (0, −4), duas pequenas em (5, −3) e (−5, −3), estátuas em (3, 0) e (−3, 0). Com dois jogadores:

| Situação | Inclinação | Leitura |
|---|---|---|
| Ninguém dentro | 0 | Começa equilibrado |
| Dois jogadores juntos na porta | 16 graus | Assusta, não derruba |
| Relíquia pequena da direita na porta, colega em (−9, −4) | 5 graus | Fácil: é a lição inicial |
| Relíquia grande na porta, colega em (−8, 6), sem preparo | 18 graus | No limite do escorregão, no começo da partida |
| Relíquia grande na porta, colega também na porta | 33 graus | Vira |
| Relíquia grande na porta, estátuas em x = −5, colega em (0, 9) | 8 graus | O bom plano compensa |
| Logo depois dessa entrega | 16 graus | Assusta, mas fica abaixo do escorregão no começo da partida |
| Relíquia grande na porta, estátuas em x = −8, colega em (0, 9) | 3 graus | Parece perfeito |
| Logo depois dessa entrega | 26 graus | Vira, se o colega não correr para o lado da porta |
| Coroa na porta, colega em (−9, −4) | 13 graus | Susto médio, abaixo do escorregão no começo da partida |
| Vaso da esquerda levado à porta, colega parado na porta | 28 graus | Passa do limite: vira se ficar assim por 1,5 segundo |

A virada depois da entrega é intencional: contrapeso demais também derruba. O plano precisa valer para antes e para depois. Levar um vaso sem ninguém do outro lado também pode virar, porque ninguém resolve sozinho. Simulado com o colega parado na porta, levar o vaso da esquerda sozinho vira o templo desde o começo da partida (pico de cerca de 34 graus); no começo o colega só escapa se deixar o escorregão tirá-lo do disco pela porta. O vaso da direita, no mesmo caso, não vira no começo e vira aos 3 minutos.

### O templo é vencível
`tests/game/delivery_plan_test.gd` leva as quatro relíquias à ponte sem virar com 2, 3 e 4 jogadores, usando só os comandos do jogo: um carrega (coroa, um vaso, máscara, o outro vaso) e os outros fazem o contrapeso, sem estátuas. A caminhada leva cerca de 30 segundos; o resto da meta de 4 a 6 minutos depende de conversa e erro, e só o playtest mede. Esse plano aguenta começar aos 3 minutos com dois jogadores e aos 5 com três ou quatro.

## 5. Controles

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Andar | WASD | Analógico esquerdo |
| Pular | Espaço | A / Cruz |
| Pegar, soltar, empurrar | E (segurar para empurrar) | X / Quadrado |
| Agachar e firmar o pé | Ctrl | B / Círculo |
| Girar câmera em passos de 45 graus | Q e R | LB e RB |
| Apontar um lugar para todos | Botão do meio ou F | Direcional para cima |
| Pausar | Esc | Start |

Todas as teclas podem ser trocadas. O apontador existe porque não há voz na primeira versão.

## 6. Personagens
Quatro exploradores com o mesmo esqueleto, a mesma altura e o mesmo peso. A diferença é só visual, para ninguém ter vantagem e para reaproveitar animação.

| Personagem | Silhueta que o identifica de longe |
|---|---|
| Cartógrafa | Chapéu largo e mapa enrolado nas costas |
| Mergulhador | Capacete redondo de latão |
| Cozinheira | Panela na cabeça e avental |
| Carteiro | Boné e bolsa atravessada |

- Cada um tem cor própria e um símbolo próprio, para não depender só de cor.
- Animações da primeira versão: parado, andar, correr carregando, pular, cair, agachar, pegar, soltar, empurrar, escorregar, comemorar.

## 7. Objetos e ferramentas

| Objeto | Peso | Quando |
|---|---|---|
| Vaso (relíquia pequena) | 1 | Primeira versão |
| Máscara de ouro (relíquia grande) | 2 | Primeira versão |
| Estátua empurrável | 2 | Primeira versão |
| Coroa (relíquia média) | 1,5 | Fatia vertical (já no templo, em bloco cinza) |

| Ferramenta | Efeito | Quando |
|---|---|---|
| Bota pesada | Dobra o próprio peso enquanto ligada | Depois do lançamento |
| Corda | Prende dois jogadores; um segura o outro na borda | Depois do lançamento |
| Gancho | Puxa objeto leve de longe | Depois do lançamento |

## 8. Cenários e fases

| Templo | Ideia nova | Quando |
|---|---|---|
| Templo do Pino | Regras básicas, disco vazio | Primeira versão |
| Templo Alagado | Água escorre para o lado baixo e aumenta o peso dele | Depois do lançamento |
| Templo de Dois Andares | Peso em cima e embaixo, escada no centro | Depois do lançamento |
| Templo do Vento | Rajadas empurram o disco | Depois |

Em volta do disco há névoa e um horizonte sempre reto, que serve de referência para ler a inclinação. A porta fica na borda do disco, em (10, 0), e dá numa ponte fixa que não inclina. Um nível de bolha no centro do templo mostra direção e força da inclinação.

## 9. Som e música
- **Pedra rangendo:** volume e tom sobem com a inclinação. É o aviso principal, e tem equivalente visual (poeira e tremor).
- **Efeitos da primeira versão:** passo, passo com peso, pegar, soltar, arrastar pedra, escorregar, cair, rachadura do pino, templo virando, relíquia entregue.
- **Música:** uma faixa por templo, com camada extra acima do ângulo de escorregão. Entra na fatia vertical.

## 10. Progressão
- Ouro é de cada jogador e fica no computador dele.
- Compra ferramentas e roupas. Ferramenta abre estratégia, não aumenta atributo.
- Os templos são liberados em ordem, por partida vencida. Se um jogador do grupo tem o templo, todos podem jogar.
- No primeiro lançamento só o ouro é guardado. Compras, ferramentas, roupas e liberação de templos ficam para depois do lançamento.

## 11. Acessibilidade
- Teclas e botões configuráveis; segurar ou alternar para agachar e empurrar.
- Opção de reduzir movimento: a câmera não acompanha a inclinação nem treme.
- Aviso de perigo sempre em som e imagem. Cor nunca é o único sinal.
- Tamanho do texto ajustável, legendas para sons importantes.

## 12. Fora da primeira versão
Voz por proximidade, modo versus, inimigos, contas, ranking, servidor dedicado, troca de host, celular, console, jogo solo. Também ficam para depois do lançamento: Templo Alagado, Templo de Dois Andares, ferramentas, roupas e loja.

## 13. Perguntas para o playtest
1. As pessoas entendem a inclinação sem explicação em até um minuto?
2. Elas conversam para planejar ou só correm?
3. Quem cai ri ou se irrita?
4. Dois jogadores conseguem as quatro relíquias em até 5 tentativas?
5. Pedem para jogar de novo?
