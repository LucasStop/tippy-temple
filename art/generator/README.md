# Gerador dos modelos

Todos os modelos de `art/models/` e `assets/models/` saem destes scripts, executados no Blockbench 5.2.4 pelo protocolo de depuração, com perfil descartável. Precisa de `node` 22 ou mais novo e `godot`.

```bash
art/generator/generate.sh                 # todos
art/generator/generate.sh coroa vaso      # só estes
OUT=/tmp/modelos art/generator/generate.sh  # fora do repositório, para comparar
```

| Arquivo | O que tem |
|---|---|
| `lib.js` | cores, textura, blocos e exportação |
| `characters.js` | os quatro exploradores e as onze animações |
| `props.js` | relíquias, estátua e peças do templo |
| `../../game/model_import.gd` | marca, na importação, as animações que repetem |

Cartógrafa, vaso e fatia do disco foram aprovados no teste de arte: não mude a aparência deles. Editar um `.bbmodel` à mão vale, mas a próxima geração desse nome sobrescreve a edição.
