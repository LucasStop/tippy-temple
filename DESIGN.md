# Templo Torto (Tippy Temple) — DESIGN.md

Fonte única da identidade visual e dos padrões de interface. Regras do jogo ficam no [GDD](docs/GDD.md). Mudança em token ou componente atualiza este arquivo no mesmo PR.

Nenhuma tela é implementada antes de ter protótipo aprovado pelo Lucas ([design/telas.md](design/telas.md)).

Status do design system: aprovado em 2026-12-22.

## 1. Marca
- **Produto:** jogo cooperativo em que amigos saqueiam um templo equilibrado num pino.
- **Público:** grupos de 2 a 4 amigos, no computador, em partidas de 4 a 6 minutos.
- **Personalidade:** cômico, ensolarado, tátil, direto.
- **Conceito visual:** Brinquedo de Pedra ao Sol. O templo parece um brinquedo de mesa que alguém pode derrubar; os exploradores são bonecos cabeçudos.
- **Evitar:** realismo, cena escura, detalhe que some no tamanho de jogo, texto pixelado difícil de ler.
- **Logo:** [português](assets/ui/logo_pt.png) e [inglês](assets/ui/logo_en.png), mais o [ícone do aplicativo](assets/ui/app_icon.png): palavra inclinada sobre o disco e o pino, em Fredoka 700. Gerados por `art/ui/render.py`, a partir dos esboços [b00-logo-pt](design/brand/b00-logo-pt.png) e [b00-logo-en](design/brand/b00-logo-en.png). Revisão final pendente.

## 2. Princípios
1. Ler a inclinação vem antes de enfeitar.
2. A silhueta identifica; a cor confirma.
3. Perigo aparece sempre em som e imagem.
4. O jogo é pixelado; o texto é nítido.

## 3. Imagem do jogo

### 3.1 Pixel e câmera

| Item | Regra |
|---|---|
| Altura interna | 360 linhas como base, ampliadas por número inteiro com `nearest` |
| Fator de ampliação | o maior inteiro que ainda mostra 640 × 360: 2 em 1280 × 720, 3 em 1920 × 1080, 4 em 2560 × 1440 |
| Janela fora de 16:9 | o fator continua inteiro e a câmera mostra mais cenário; nunca estica |
| Câmera | ortográfica, 35 graus para baixo, girada 20 graus na posição inicial |
| Enquadramento | 21 m de altura em 360 linhas, com a câmera apontada para o centro do disco. Mostra o disco e quem está na borda mesmo a 25 graus |
| Densidade da textura | 16 pixels por metro |

A direção foi escolhida com 270 linhas. O teste de arte passou para 360 porque 270 não amplia por inteiro em 1440p. O pixel fica mais fino e o personagem ganha detalhe.

### 3.2 Luz e contorno
- Uma luz de sol em 4 níveis, sem pontilhado. Sombra projetada de borda dura.
- Contorno externo de 1 pixel na cor `outline`.
- Personagens recebem mais luz ambiente (0,95) que o cenário (0,55), para o rosto não sumir sob chapéu ou panela.
- A luz vem de trás da câmera, pela esquerda, para iluminar o rosto de quem olha para a tela.

### 3.3 Proporções
- Explorador com cerca de 1,75 m sem o chapéu, mesma altura e mesmo esqueleto para os quatro.
- Cabeça com cerca de 43% do corpo. Olhos de 2 × 3 pixels de textura.
- Modelos de blocos feitos no Blockbench. A frente aponta para o norte (−Z).

### 3.4 Cores do mundo

| Nome | Cor | Uso | Contraste com o piso |
|---|---|---|---|
| `background` | `#6CB7D4` | Céu | |
| `floor_a` | `#E3C185` | Pedra clara | |
| `floor_b` | `#D6AE6E` | Pedra escura | |
| `floor_edge` | `#B5713C` | Borda do disco | |
| `bridge` | `#8A5A3A` | Ponte e porta | |
| `statue` | `#56626B` | Estátua | 3,0 |
| `vase` | `#0E7C7B` | Vaso | 2,4 |
| `mask` | `#FFD81A` | Máscara de ouro | 1,5 |
| `crown` | `#8E3FA8` | Coroa | 2,96 |
| `accent` | `#C4123F` | Porta e perigo | |
| `crown` | `#DCE6F0`, pedras `#B03A8C`, almofada `#4B2A6B` | Coroa | 1,6 (prata); 5,5 (almofada) |
| `column` | `#A6BCAE` | Colunas de fundo | 1,0; fundo de propósito, sem destaque |
| `cartografa` | `#1C4A27`, roupa `#2C6A3A` | Cartógrafa | 3,1 (roupa) |
| `mergulhador` | `#2C1A44` | Mergulhador | |
| `cozinheira` | `#7A2E22`, avental `#FBF7EE` | Cozinheira | 4,5 |
| `carteiro` | `#1B5796` | Carteiro | |
| `skin` | `#E9A978` | Pele | |
| `outline` | `#140F18` | Contorno | 9,1 |
| `light` / `ambient` | `#FFF0D0` / `#8FA9C8` | Sol e ambiente | |

Contraste medido contra `floor_b`. Vaso, máscara e coroa (2,96) ficam abaixo de 3, então dependem do contorno. A máscara também precisa de brilho animado e de base escura.

### 3.5 Fundo e efeitos
- Fundo em faixas chapadas, com horizonte reto a 36% da altura: céu `#6CB7D4`, névoa `#C4E3E4`, fundo `#5E97AE`. As colunas levam 75% de névoa e não projetam sombra.
- Partículas em cubos sem luz e sem contorno: poeira ao pousar e escorregar, brilho na máscara, pó quando o pino racha, estouro na entrega.
- Reduzir movimento desliga todas, menos a entrega, que fica menor.
- Na ponte, tábuas, corrimãos e porta abrem 0,65 m além de `door_half_width` de cada lado; a regra não muda.

## 4. Tokens da interface

Na fase 4 os valores vivem em `ui/theme.tres`, o tema da Godot. Nenhum componente usa valor literal.

### 4.1 Cor

| Token | Valor | Uso |
|---|---|---|
| `background` | `#FBF1DC` | Fundo de tela |
| `surface` | `#FFF9EC` | Painel |
| `surface-raised` | `#FFFFFF` | Diálogo |
| `foreground` | `#140F18` | Texto |
| `muted` | `#5F4B3E` | Texto secundário |
| `border` | `#8A5A3A` | Bordas |
| `primary` | `#0B6F6E` | Ação principal |
| `primary-hover` | `#0A5857` | Ação principal sob o cursor |
| `primary-foreground` | `#FFFFFF` | Texto sobre o primário |
| `success` | `#1C6B35` | Entrega, vitória |
| `warning` | `#8A5200` | Atenção |
| `danger` | `#C4123F` | Erro, templo virando |
| `info` | `#1B5796` | Informação |
| `focus-ring` | `#1B5796` | Foco de teclado e controle, com afastamento de 2 px |
| `disabled` | `#DDD0B8`, texto `#6B5D4C` | Controle desabilitado |

- Tema único, claro. Não há modo escuro.
- Texto tem contraste mínimo de 4,5:1. O texto desabilitado é exceção, com 4,2:1.
- HUD sobre o jogo usa sempre painel `surface` opaco, nunca texto solto sobre a cena.

### 4.2 Tipografia
- **Títulos:** Fredoka. **Interface:** Nunito. As duas têm licença OFL e acentos. Os arquivos estão em `assets/fonts/` e são variáveis: o peso é escolhido no tema com `FontVariation` (eixo `wght`).
- As fontes vão dentro do jogo e são desenhadas na resolução da janela, não na resolução interna.

| Estilo | Tamanho / linha em 1080p | Peso | Uso |
|---|---|---|---|
| `display` | 72 / 80 | 600 | Resultado da partida |
| `h1` | 48 / 56 | 600 | Título de tela |
| `h2` | 32 / 40 | 600 | Seção |
| `body` | 24 / 32 | 600 | Texto e botões |
| `caption` | 20 / 28 | 600 | Dicas e legendas |
| `code` | 40 / 48 | 700, algarismos de largura igual | Código da sala |

O tamanho acompanha a altura da janela. A opção de texto vai de 100% a 150%.

### 4.3 Espaço, forma e movimento
- Escala em 1080p: 8, 16, 24, 32, 48, 64. Margem de segurança da tela: 48.
- Raio 8 em botões e 16 em painéis. Borda de 3. Sem sombra desfocada: elevação é uma faixa sólida de 4 abaixo do elemento.
- Ordem das camadas: jogo, HUD, menu, diálogo, aviso.
- Durações: 100 ms para resposta de botão, 200 ms para painel, 400 ms para resultado.
- Com "reduzir movimento" ligado, a câmera não treme nem acompanha a inclinação, e painéis aparecem sem deslizar.

### 4.4 Ícones
PNG de 16 × 16 em `assets/ui/icons/`, gerados por `art/ui/icons.py`, com contorno `outline`, e ampliados por número inteiro com `nearest`. Ícone de botão muda conforme teclado ou controle. A base separa as famílias: Xbox é disco cinza com letra branca, Switch é disco claro com letra escura, PlayStation é disco roxo escuro com forma. `key_blank` recebe a letra por cima. Cada explorador tem um símbolo: bússola, bolha, panela e envelope. Folha de conferência: [icones.png](design/screenshots/interface/icones.png).

## 5. Componentes

Estados obrigatórios: padrão, foco, pressionado e desabilitado; carregando e erro quando houver rede.

| Componente | Variantes | Telas |
|---|---|---|
| Botão | primário, secundário, perigo | todas |
| Campo de código | vazio, preenchido, erro | T02 |
| Cartão de jogador | vazio, entrando, pronto, desconectado | T02, T04 |
| Seletor e controle deslizante | | T02, T05 |
| Linha de tecla | normal, ouvindo, conflito | T05 |
| Dica de botão | ícone, `key_blank` com letra, tecla por extenso; segue o último aparelho | T03, T05 |
| Nível de bolha | seguro, escorregando, virando | T03 |
| Contador de relíquias | | T03 |
| Marcador de lugar apontado | um por jogador | T03 |
| Aviso | informação, erro | todas |
| Diálogo | confirmação, erro | todas |
| Código da sala | com botão de copiar, copiado, vaga na partida | T02, T03 |
| Abas | selecionada, não selecionada | T05 |
| Indicador de espera | roda com texto; parada com reduzir movimento | T02, T04 |
| Legenda de som | entre colchetes, painel `surface` | T03 |
| Painel de resultado | vitória, fuga, derrota | T04 |

No nível de bolha, a bolha sobe para o lado alto e uma seta mostra o lado baixo. Cada estado muda cor, ícone, palavra e borda.

## 6. Padrões
- Tudo funciona só com teclado ou só com controle. O foco começa na ação principal.
- Um botão primário por tela.
- Erro diz o que houve e o que fazer. Exemplo: "Sala não encontrada. Confira o código com quem criou."
- Espera de rede mostra texto e animação depois de 300 ms, sempre com opção de cancelar.
- Só sair da partida pede confirmação.
- Durante a partida, a tela mostra apenas nível de bolha, relíquias e avisos. São avisos também a legenda de som, o lugar apontado e a vaga aberta (só para o anfitrião). Não há botão no HUD: a pausa é por Esc ou Start.

## 7. Acessibilidade
- Teclas configuráveis e escolha entre segurar e alternar.
- Texto ajustável, legendas para sons importantes, opção de reduzir movimento.
- Perigo nunca depende só de cor ou só de som.
- Conferência manual com teclado, controle, imagem em cinza e som desligado. Ferramentas de página web não se aplicam.

## 8. Texto
- Português do Brasil e inglês. Tratamento por "você", tom leve e frases curtas.
- Só a primeira letra da frase em maiúscula. Botão começa com verbo: "Criar sala".
- Textos ficam em arquivo de tradução da Godot, nunca escritos na cena.

## 9. Referências visuais
- Direção: [cena](design/brand/b00-cena.png), [personagens](design/brand/b00-personagens.png), [inclinação](design/brand/b00-inclinacao.png).
- Teste de arte: [poses](design/screenshots/teste-de-arte/poses.png), [1080p](design/screenshots/teste-de-arte/janela-1920x1080.png), [vídeo](design/screenshots/teste-de-arte/andar-e-pegar.mp4).

## Histórico
- 2026-12-22: direção 1 escolhida; teste de arte feito; primeira versão deste documento.
