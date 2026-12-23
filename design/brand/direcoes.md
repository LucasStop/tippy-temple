# Direção de arte (B00)

Status: direção escolhida pelo Lucas em 2026-12-22. Paleta, tipografia e regras de uso em [DESIGN.md](../../DESIGN.md) aprovados em 2026-12-22.

## Escolhida: Brinquedo de Pedra ao Sol
Brinquedo de mesa: bonecos cabeçudos, sol, contorno escuro. Clara e cômica.

Imagens feitas numa cena descartável da Godot, com formas simples. Mostram cor, proporção e luz; não são os modelos finais. O logo é esboço.

![Cena](b00-cena.png)
![Personagens em cor e em cinza](b00-personagens.png)
![Inclinação](b00-inclinacao.png)
![Logo](b00-logo-pt.png)

Ajustes feitos depois da escolha:
- A roupa da Cozinheira passou de creme para `#7A2E22`, porque sumia no piso.
- A estátua escureceu para `#56626B`.
- A altura interna passou de 270 para 360 linhas, para ampliar por número inteiro em 1440p. As imagens acima ainda usam 270; as do [teste de arte](../screenshots/teste-de-arte/janela-1920x1080.png) usam 360.

## Logo final
Feito a partir do esboço, com revisão final pendente: [português](../../assets/ui/logo_pt.png), [inglês](../../assets/ui/logo_en.png), [ícone do aplicativo](../../assets/ui/app_icon.png) e a [folha de conferência](../screenshots/interface/marca.png).

## Não escolhidas
- **Nanquim e Alarme:** templo escuro, 180 linhas, luz pontilhada. Personagens de 18 pixels perdiam detalhe.
- **Brasa no Crepúsculo:** céu rosado, 360 linhas, sem contorno. Sobreposição de personagens lia pior.

## O que o teste mostrou
- Inclinação para os lados se lê bem desde 8 graus. Para perto ou para longe da câmera, 10 graus se leem pior: o nível de bolha no centro e as colunas fixas atrás precisam ajudar.
- A 25 graus na direção da câmera, a borda do disco saía do quadro. O enquadramento foi aberto para 21 m e [conferido](../screenshots/teste-de-arte/inclinacao-25.png). Inclinado para longe, o disco fica quase de perfil, e a distância entre os jogadores se lê pior.
