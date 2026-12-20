# Ascendia Hub v5 (Ascendia Online, Roblox)

Hub em **um único arquivo Luau** para o jogo Roblox
[Ascendia Online](https://www.roblox.com/games/99739404483021/Ascendia-Online) (Place ID `99739404483021`, Joycade Studios).

> **Aviso honesto:** o risco de ban **nunca é zero**. O hub evita os padrões mais óbvios (delays variados, voo com velocidade limitada em vez de teleporte, pausas, limite de remotes por segundo), mas o jogo pode validar distância, cooldown e dano no servidor de formas que este projeto não conhece. Use uma conta alternativa.

## Como carregar

**Sem link:** copie todo o [`src/AscendiaAutofarm.lua`](src/AscendiaAutofarm.lua) e execute no executor.

**Com loadstring:**

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Pedroparis-game/ascendia-online-autofarm/main/src/AscendiaAutofarm.lua"))()
```

Depois de carregar, aperte **INICIAR FARM** na aba Início. Não precisa gravar nada para começar.

## Novidades da v5

- **Até 3 quests ao mesmo tempo, sempre as melhores.** No quadro, o hub lê cada oferta (pedido, mob e recompensa, ex.: "Defeat 3 Slimes / Reward: 120 XP") e aceita as melhores até o limite. O critério é ajustável: mais XP por abate (padrão), mais XP, menos abates ou mob mais perto. Ele entrega cada quest completa na mesma visita e completa as vagas de novo. Se o quadro não tiver mais ofertas, ele para de voltar lá até a próxima entrega (ou 5 min).
- **Voa em cima do mob.** Por padrão fica 7 studs acima do mob, olhando para baixo. Com a **altura automática**: se o golpe não tira vida, ele desce 1,5 st por vez; se leva dano, sobe 2 st; se morre, sobe 3 st. A altura que funcionou fica guardada por tipo de mob.
- **Ataque mais rápido, só até onde o servidor aceita.** No modo **Auto**, ele mede o dano por segundo em intervalos cada vez menores (0,40 s até 0,08 s, 3 s em cada um) e fica com o intervalo mais lento que já dá o dano máximo. Bater mais rápido que o limite do servidor não dá mais dano e só gera pedidos extras. O resultado fica salvo no perfil. Também há os modos **Rápido** (fixo, ~0,12 s) e **Normal**.
- **Melhorias extras:** XP/hora lido do rótulo "Xp. a / b"; parar sozinho depois de X minutos; parar se morrer demais (3 vezes em 5 minutos, por padrão); não roubar mob que outro jogador está batendo; voo mais lento sozinho se o jogo puxar o personagem de volta; modo leve (desliga o 3D e limita o FPS); viagens interrompidas quando a vida fica baixa; perfis da v4 carregam sem perder as gravações.

## O que ele faz sozinho

1. **Equipa a arma:** move a Tool da mochila para a mão. Se a arma não for Tool, aperta um botão da tela chamado Unsheathe, Equip ou Draw.
2. **Pega as quests:** acha o quadro de quests (ProximityPrompt com "quest" no texto, ou as setas douradas), voa até ele, abre, entrega o que estiver completo e aceita as melhores ofertas até 3 quests.
3. **Vai até os mobs das quests:** lê todas as quests na tela (ex.: "Defeat Slimes 1/3"), descobre os mobs pedidos e prioriza esses mobs. Se nenhum estiver por perto, vai até onde o mais próximo deles foi visto. A busca vai até 1500 studs (ajustável).
4. **Bate de verdade, de cima:** fica em cima do mob e usa o botão **Attack** da tela do jogo. Se o golpe não tira vida, primeiro desce; se continuar sem dano, troca de método (botão Attack, ação do ContextActionService, Tool, clique). Na primeira luta, também tenta gravar sozinho o remote que o botão dispara.
5. **Entrega e repete:** quando qualquer quest completa, volta ao quadro, entrega e completa as vagas.

Por trás disso há uma máquina de estados simples: `GET_QUEST`, `FARM_QUEST`, `SEEK_QUEST`, `TURN_IN`, `FARM_ANY`, `REST`, `BREAK`, `WAIT` e `SEARCH`. A aba Início mostra a ação atual em português.

## O hub

- Barra lateral com as abas **Início, Farm, Quest, Combate, Movimento, Extras, Aprender e Config**.
- Interruptores, sliders (funcionam com mouse e toque), seletores e campos de texto, organizados em cartões.
- **Minimizar:** o botão `-` ou a tecla do atalho transforma o hub numa **bolinha flutuante**. A bolinha pode ser arrastada e reabre o hub com um toque. O anel fica verde enquanto o farm estiver ligado.
- **Perfis:** salve e carregue configurações com nome (`AscendiaHub/profiles/<nome>.json`). O último perfil usado é carregado sozinho.
- **Atalhos configuráveis:** liga/desliga farm (F6), minimizar (RightControl), pânico (Delete: para tudo e minimiza) e descarregar (End).

### Configurações disponíveis

| Aba | Configurações |
|---|---|
| Farm | Prioridade (mais perto / menos vida), lista de mobs, lista para ignorar, distância máxima, tempo máximo por alvo, pular mob de outro jogador (e o raio), coleta de drops (raio, nomes, toque direto), floor automático por nível |
| Quest | Quest automática, achar o quadro sozinho, **quests ao mesmo tempo (1 a 3)**, **critério da melhor quest**, bater em outros mobs enquanto o da quest não aparece, distância de busca, espera entre visitas ao quadro (só depois de uma visita que falhou), abates por quest como reserva, liberar o quadro |
| Combate | Modo de ataque, aprender o remote sozinho, **velocidade de ataque (Auto, Rápido, Normal)**, intervalos normal e rápido, medir a velocidade de novo, alcance, tempo sem dano para trocar de método, equipar arma, nome da arma, skills (teclas e intervalo) |
| Movimento | Voar ou andar, velocidade do voo, **altura sobre o mob**, distância de lado, **altura automática** (mínima e máxima), olhar para baixo, alturas aprendidas, multiplicador de corrida com teste de reversão, montaria |
| Extras | Rolls de Race, Lineage e Blessing com alvo e limite de spins, códigos, crafting repetido, ESP de mobs, bosses e drops |
| Config | Perfis, atalhos, pausas humanas (frequência, duração, micro pausas), segurança (vida mínima, vida para voltar, pausa perto de jogadores, remotes por segundo, **parar depois de X minutos**, **parar se morrer demais**), **modo leve** (3D desligado, limite de FPS), tamanho do hub, cor de destaque, notificações, abrir minimizado |

## Testes feitos antes da entrega

O repositório tem uma simulação em [`tests/`](tests/). Ela roda o script inteiro fora do Roblox, num ambiente simulado. O mundo de teste tem o que o vídeo mostrou (botão Attack, Slimes `Slime-<GUID>`, quadro com prompt, dica das setas, rótulo "Xp. a / b") e, na v5, também:
- um quadro com **4 ofertas** e limite de **3 quests ativas**;
- mobs que **batem em quem está perto e na mesma altura** (6 st na horizontal, 4 st na vertical);
- um **cooldown de 0,2 s no servidor** que ignora golpes adiantados;
- **outro jogador** parado ao lado de um Slime.

Para rodar: `sh tests/run.sh` (precisa do binário `luau`).

Resultado: **68 de 68 testes passaram em 12 execuções seguidas** (a simulação tem sorteio, então os números variam um pouco entre execuções). Destaques:
- **Quests:** a primeira visita aceitou as 3 melhores por XP/abate (Wolf 150, Slime 40, Slime 25) e nunca a pior. O hub ficou com 3 quests ativas e não tentou passar do limite. Em 4 minutos: 39 a 41 mobs mortos (Slime e Direwolf) e **17 a 18 quests entregues**.
- **Voo em cima:** 5 a 7 de dano levado em 4 minutos. No teste de controle, no chão ao lado do mob, foram 50 a 179 em 30 s.
- **Altura automática:** começando no chão, subiu sozinha para 4 a 5,5 st e passou a levar só 2 a 15 de dano em 30 s. Começando alto demais (14 st, fora do alcance do golpe), desceu para 5 a 8 st e voltou a matar.
- **Velocidade de ataque:** com o servidor aceitando 1 golpe a cada 0,2 s, a calibração escolheu **0,24 s**, e não o intervalo mais rápido (que perderia golpes).
- **XP/h:** o hub contou o XP ganho com no máximo 20 de diferença (de ~3700), incluindo viradas de nível.
- Não bateu no mob do outro jogador. Parou sozinho depois de 1 minuto, parou depois de morrer além do limite, e o modo leve desligou e religou o 3D.
- Testes que já existiam: hub (bolinha, arrastar, sliders, seletores, atalhos, perfis), arma equipada sozinha, vida baixa, troca de método sem dano, pânico e descarregar. Um perfil salvo na v4 carregou mantendo as gravações.
- Funções puras: leitura de ofertas em vários formatos, os 4 critérios de ranking, altura, calibração, XP e as decisões com várias quests.

Também passaram `luau-compile` e `luau-analyze` sem avisos (fora as globais do executor).

**O que a simulação NÃO prova:** ela não é o Roblox. **Nada foi testado dentro do jogo.** Não se sabe ainda:
- se o jogo deixa 3 quests (foi o que você disse; o hub respeita o que o quadro aceitar);
- o texto real das ofertas no quadro (se não tiver número de XP/abates, ele aceita na ordem em que aparecem);
- até que altura o golpe do jogo acerta (a altura automática procura isso sozinha);
- qual é o cooldown real do servidor (a calibração mede isso na primeira sessão);
- se o servidor aceita o voo.

## O que está confirmado e o que não está

**Confirmado:** place ID; Floor 1 The Forest e Floor 2 The Tundra; quadro de quests; códigos na tela Destiny (sensíveis a maiúsculas); raças, linhagens e bênçãos; nomes de bosses (wikis de fãs, dez/2026).

**Visto no seu vídeo (por quadros):** botões Attack, Run, Dodge, Lock e Sheathe na tela; mobs `Slime-<GUID>`; a dica "Follow the gold arrows to the quest board for your next quest"; XP parado em 273/546 com a v1 (o `Tool:Activate` não tirava vida).

**Não confirmado (detectado em runtime):** remotes, pastas do Workspace, textos exatos dos botões do quadro, formato do texto de progresso da quest, se a arma é Tool, validação do servidor.

## Aprender (opcional)

Se algo automático não funcionar, a aba **Aprender** tem um spy de remotes: escolha a função (Attack, QuestAccept, QuestTurnIn, RollRace, RedeemCode...), clique em gravar e faça a ação uma vez no jogo. O hub repete aquela chamada, trocando o alvo, o drop ou o código pelo atual. Precisa de `hookmetamethod` no executor.
