# Botcrowd

[English](../../README.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · **Português (Brasil)** · [हिन्दी](README.hi.md)

**Jogadores simulados para o seu jogo em Godot e comandos que consertam o que eles encontram.** Os bots jogam centenas de partidas em minutos e dizem onde e por que perderam. O Claude faz o resto: da ideia à primeira versão jogável, dificuldade, visual, telas de celular, progresso salvo e lojas.

Esta é a versão curta. As imagens, todas as opções e os limites estão na [página em inglês](../../README.md).

<img src="../demo.gif" width="700" alt="">

## Instalar

Você precisa do [Godot](https://godotengine.org/download) 4.5 ou mais novo e do [Claude Code](https://claude.com/claude-code). Abra o Claude assim na pasta do seu jogo:

```sh
git clone https://github.com/emirdege/botcrowd
claude --plugin-dir /path/to/botcrowd
```

Para um jogo novo, basta uma pasta vazia. Depois escreva com as suas palavras. O Claude escolhe o comando, ou você digita.

## Os comandos

| Comando | Você diz | Você recebe |
|---|---|---|
| `/botcrowd:start` | "Quero fazer um jogo de estratégia" "Por onde começo?" | Algumas perguntas sobre gênero, tema e o que você já tem, um plano de telas e receita e uma primeira versão que os bots já jogaram |
| `/botcrowd:test` | "Está difícil demais?" "Às vezes fecha sozinho" "Está travando" | O que cada jogador simulado viveu, fechamentos, progresso corrompido e quanto custa cada script |
| `/botcrowd:ui` | "No meu celular fica errado" | Cada tela em cinco tamanhos, medida, consertada e medida de novo |
| `/botcrowd:look` | "Funciona, mas parece sem graça" | Um visual novo e pronto no seu próprio jogo, e teclas para comparar versões enquanto joga |
| `/botcrowd:mobile` | "Salve o progresso" "O que ainda falta?" | Salvamento, toque, pausa em ligações, som, ajustes, traduções, lugares para anúncios |
| `/botcrowd:design` | "Tenho uma ideia sobre pesca noturna" | Jogos parecidos e como resolveram, um documento de design e um teste jogável |
| `/botcrowd:brief` | "Escreva um prompt de Blender para a heroína" | Instruções com medidas para personagens, animações, mapas, telas e sons, e uma conferência do que chega |
| `/botcrowd:release` | "Posso publicar no Google Play?" | Suas configurações comparadas com as regras das lojas e uma versão para testar |

## Experimentar sem o Claude

```sh
cd botcrowd
godot --headless --path . --import
godot --headless --path . --script res://addons/botcrowd/run.gd
```

Não sabe o termo? Procure com as suas palavras. A lista está em inglês, turco, alemão, espanhol, português e híndi.

```sh
godot --headless --path . --script res://addons/botcrowd/terms.gd -- lang=pt find="o chefe tem que parecer poderoso"
```

## Bom saber

- Os jogadores simulados são suposições. Eles comparam fases entre si, mas não dizem quantas pessoas reais vão ficar nem medem a diversão. Se você tem números de jogadores reais por fase, `calibrate.gd` compara os dois. Se uma fase chama a atenção, `try.gd` testa outros valores e mostra qual ajuda, sem mudar o seu jogo.
- Para conectar o seu próprio jogo há três modelos em `addons/botcrowd/templates`: match-3, plataforma e idle. `check_adapter.gd` diz o que está errado na conexão antes de os bots jogarem, e `idle.gd` joga 30 dias de um jogo idle. Também funciona dentro do Godot: ative "Botcrowd" nos plugins das configurações do projeto e um painel com botões aparece embaixo.
- `goals.gd` testa a economia de um jogo com jogadores que querem coisas diferentes: dinheiro do nada, recompensas repetidas, fases puladas, dinheiro sobrando ou faltando, barreiras de pagamento e produtos inúteis.
- `story.gd` percorre todos os caminhos de uma história com ramificações: cenas inalcançáveis, becos sem saída e escolhas que não mudam nada.
- Um computador não é um celular. Teste em um aparelho real antes de publicar.
- As ferramentas escrevem em inglês; o Claude fala a sua língua.
- Esta tradução foi escrita pelo Claude. Se alguma frase soar errada, sua correção ajuda.

[Contribuir](../../CONTRIBUTING.md) · [Licença](../../LICENSE)
