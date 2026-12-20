# Ascendia Hub v4 (Ascendia Online, Roblox)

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

## O que ele faz sozinho

1. **Equipa a arma:** move a Tool da mochila para a mão. Se a arma não for Tool, aperta um botão da tela chamado Unsheathe, Equip ou Draw.
2. **Pega a quest:** acha o quadro de quests (ProximityPrompt com "quest" no texto, ou as setas douradas), voa até ele, abre e aperta o botão novo que aparecer (Accept, Claim, Complete, Turn In, Next...).
3. **Vai até os mobs da quest:** lê a quest na tela (ex.: "Defeat Slimes 1/3"), descobre o mob pedido e prioriza esse mob. Se o mob não estiver por perto, vai até onde ele foi visto pela última vez. A busca vai até 1500 studs (ajustável).
4. **Bate de verdade:** usa o botão **Attack** da tela do jogo. Se 6 s de golpes não tirarem vida, troca sozinho de método (botão Attack, ação do ContextActionService, Tool, clique). Na primeira luta, também tenta gravar sozinho o remote que o botão dispara.
5. **Entrega e repete:** quando o progresso completa, volta ao quadro, entrega e pega a próxima quest.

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
| Farm | Prioridade (mais perto / menos vida), lista de mobs, lista para ignorar, distância máxima, tempo máximo por alvo, coleta de drops (raio, nomes, toque direto), floor automático por nível |
| Quest | Quest automática, achar o quadro sozinho, bater em outros mobs enquanto o da quest não aparece, distância de busca do mob da quest, espera entre visitas ao quadro (só depois de uma visita que falhou), abates por quest como reserva |
| Combate | Modo de ataque, aprender o remote sozinho, intervalo entre golpes, alcance, tempo sem dano para trocar de método, equipar arma, nome da arma, skills (teclas e intervalo) |
| Movimento | Voar ou andar, velocidade do voo, distância e altura em relação ao mob, multiplicador de corrida com teste de reversão, montaria |
| Extras | Rolls de Race, Lineage e Blessing com alvo e limite de spins, códigos, crafting repetido, ESP de mobs, bosses e drops |
| Config | Perfis, atalhos, pausas humanas (frequência, duração, micro pausas), segurança (vida mínima, vida para voltar, pausa perto de jogadores, remotes por segundo), tamanho do hub, cor de destaque, notificações, abrir minimizado |

## Testes feitos antes da entrega

O repositório tem uma simulação em [`tests/`](tests/). Ela roda o script inteiro fora do Roblox, num ambiente simulado com um mundo de teste igual ao do vídeo: botão Attack na tela, Slimes com nome `Slime-<GUID>`, um quadro de quests com prompt, botões Accept e Claim Reward, e a dica "Follow the gold arrows...". Para rodar: `sh tests/run.sh` (precisa do binário `luau`).

Resultado da última execução: **32 de 32 testes passaram**. Eles cobrem:
- Carga do script sem erro, com 29 sliders e 5 seletores dentro dos limites.
- Minimizar vira bolinha. Arrastar a bolinha não reabre o hub, e tocar nela reabre.
- Interruptor, seletor, slider (pela barra), captura de atalho e o atalho novo ligando e desligando o farm.
- Salvar perfil, mudar um valor, carregar e conferir que o valor voltou, sem quebrar a ligação com a UI.
- **4 minutos de farm simulado:** a arma foi equipada, o ataque saiu pelo botão Attack, 47 mobs morreram, **11 quests foram pegas e entregues** e o contador de abates bateu com o mundo.
- Vida baixa fez o hub parar e esperar, e ele voltou quando a vida subiu.
- Com o botão Attack quebrado, o hub percebeu a falta de dano e trocou para a Tool.
- Pânico e descarregar.

Também passaram: `luau-compile` e `luau-analyze` sem avisos (fora as globais do executor), e testes isolados das funções puras (codec, máquina de estados com 14 casos, leitura de progresso que ignora "Xp. 273 / 546", nomes com GUID e delays).

**O que a simulação NÃO prova:** ela não é o Roblox. Não testa se o jogo real usa esses textos de botão, se o quadro tem ProximityPrompt, se o servidor aceita o voo ou se o botão Attack responde a `getconnections`/clique simulado no seu executor. **Nada disso foi testado dentro do jogo.**

## O que está confirmado e o que não está

**Confirmado:** place ID; Floor 1 The Forest e Floor 2 The Tundra; quadro de quests; códigos na tela Destiny (sensíveis a maiúsculas); raças, linhagens e bênçãos; nomes de bosses (wikis de fãs, dez/2026).

**Visto no seu vídeo (por quadros):** botões Attack, Run, Dodge, Lock e Sheathe na tela; mobs `Slime-<GUID>`; a dica "Follow the gold arrows to the quest board for your next quest"; XP parado em 273/546 com a v1 (o `Tool:Activate` não tirava vida).

**Não confirmado (detectado em runtime):** remotes, pastas do Workspace, textos exatos dos botões do quadro, formato do texto de progresso da quest, se a arma é Tool, validação do servidor.

## Aprender (opcional)

Se algo automático não funcionar, a aba **Aprender** tem um spy de remotes: escolha a função (Attack, QuestAccept, QuestTurnIn, RollRace, RedeemCode...), clique em gravar e faça a ação uma vez no jogo. O hub repete aquela chamada, trocando o alvo, o drop ou o código pelo atual. Precisa de `hookmetamethod` no executor.
