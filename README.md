# Ascendia Hub v3 (Ascendia Online, Roblox)

Hub em **um único arquivo Luau** para o jogo Roblox
[Ascendia Online](https://www.roblox.com/games/99739404483021/Ascendia-Online) (Place ID `99739404483021`, Joycade Studios).
Tem janela com abas, modo de aprendizado com spy de remotes e config salva.

> **Aviso honesto:** o risco de ban **nunca é zero**. O hub evita os padrões mais óbvios (delays variados, caminhada em vez de teleporte, pausas, limite de remotes por segundo), mas o jogo pode validar distância, cooldown e dano no servidor de formas que este projeto não conhece. O Roblox também pode detectar o executor. Use uma conta alternativa.

## Como carregar

**Opção 1, sem link:** copie todo o [`src/AscendiaAutofarm.lua`](src/AscendiaAutofarm.lua) e execute no executor.

**Opção 2, loadstring (o repositório é público):**

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Pedroparis-game/ascendia-online-autofarm/main/src/AscendiaAutofarm.lua"))()
```

## Novidades da v3 (depois do teste no jogo)

O vídeo de teste mostrou a v1 rodando: o personagem andava até os Slimes, mas a barra de XP não saiu de 273/546. Ou seja, o ataque por `Tool:Activate()` não tirava vida, e os abates contados eram de outro jogador. A dica "Follow the gold arrows to the quest board for your next quest" ficava na tela sem a quest ser aceita.

- **Voo até o mob:** o modo padrão agora é `Fly`. O personagem voa em linha reta, sem colisão, a 70 studs/s (ajustável, com variação), e fica grudado a 4 studs do mob, virado para ele. Não é teleporte: o deslocamento por frame é limitado pela velocidade.
- **Ataque que se corrige sozinho:** o modo `Auto` tenta, nesta ordem, o remote aprendido, o **botão Attack da tela do jogo**, a ação do ContextActionService com "attack" no nome, a Tool e o clique. Se um método passar 6 s batendo sem o mob perder vida, ele é marcado como "sem dano" e o próximo é usado.
- **Aprende o ataque sozinho:** na primeira luta, o hub liga o spy por 1,5 s, aperta o botão Attack do jogo e grava o remote que ele disparar. Você não precisa gravar nada à mão. Se esse remote não tirar vida, ele é apagado.
- **Quest automática pelo quadro:** sem gravar nada, o hub procura um ProximityPrompt com "quest" no texto (ou segue as setas douradas, que são Beams), vai até lá, aciona o prompt e aperta os botões novos que aparecerem com textos como Accept, Claim, Complete ou Turn In. Ele lê a quest ativa na tela (texto com "3/5" e nome de mob), passa a priorizar esse mob e volta ao quadro quando o progresso completa.
- **Abates só contam se você tirou vida do mob.**
- Os nomes dos mobs no Workspace têm um sufixo GUID (ex.: `Slime-14a34e39-...`), visto no vídeo. O hub mostra e compara só o nome-base.

## Como funciona: primeiro aprender, depois automatizar

Nenhum nome de remote ou de pasta do jogo foi confirmado sem o jogo aberto. Por isso o hub **aprende** tudo isso com você na primeira vez e salva em `AscendiaHub/config.json` (precisa de `writefile` no executor). Depois disso, cada função usa o que foi aprendido.

### Passo a passo da primeira vez

1. Abra a aba **Aprender** e ligue **Spy de remotes**.
2. Clique em **Função: ...** até aparecer a função que você quer gravar (ex.: `Attack`).
3. Clique em **Gravar próxima chamada (15s)** e faça a ação no jogo (ex.: bata em um mob uma vez).
4. O hub liga o remote que o jogo disparou a essa função. Remotes que disparam sozinhos o tempo todo ficam marcados como `[ruído]` e são ignorados na gravação automática.
5. Se a gravação pegar o remote errado, clique direto em uma linha da lista de chamadas recentes para ligar aquela chamada. Com o botão direito, os argumentos aparecem no console (F9).
6. Repita para cada função que quiser usar. Depois desligue o spy.

| Função | O que fazer no jogo enquanto grava | O que o hub troca na hora de repetir |
|---|---|---|
| `Attack` | Bater em um mob | O mob/posição do argumento vira o alvo atual |
| `Skill1` a `Skill4` | Usar a skill em um mob | Idem |
| `QuestAccept` / `QuestTurnIn` | Aceitar / entregar uma quest | Nada (repete igual) |
| `FloorUp` | Subir de floor | Nada |
| `RollRace` / `RollLineage` / `RollBlessing` | Clicar em rolar na tela Destiny | Nada |
| `RedeemCode` | Resgatar qualquer código digitado na tela Destiny | O primeiro texto vira o código da lista |
| `Collect` | Pegar um drop | O objeto do drop vira o drop atual |
| `Craft` | Fazer um craft | Nada |
| `Mount` | Montar | Nada |

### Descoberta (aba Aprender)

- **Achar pasta de inimigos:** lista as pastas do Workspace que têm 3 ou mais mobs. Clique na certa para o farm atacar só o que está nela.
- **Analisar drops recentes:** mate um mob e clique em até 20 s. O hub lista objetos novos que apareceram perto de você. Clique no drop para aprender o nome e a pasta.
- **Escanear tudo:** imprime no F9 os mobs, as Tools, o nível, os leaderstats, os remotes e os textos da GUI com spin, race, lineage, blessing ou code.
- Na aba **Quest:** "Gravar NPC de quest mais próximo" e "Gravar posição do portal".

## Funções

| Aba | Função | Depende de |
|---|---|---|
| Farm | Auto-farm do mob vivo mais próximo, voando ou andando | Funciona sem gravar nada: botão Attack do jogo, auto-aprendizado do remote e troca automática de método |
| Farm | Auto-skill | Teclas que você informa e/ou `Skill1..4` gravados. Cooldown médio ajustável |
| Quest | Auto-quest | Automático pelo quadro (prompt com "quest" ou setas douradas + botões Accept/Claim). Alternativas: `QuestAccept`/`QuestTurnIn` gravados ou NPC gravado |
| Quest | Troca de floor | `FloorUp` gravado ou portal gravado. Automático opcional por nível mínimo |
| Destino | Auto-roll de Race, Lineage, Blessing | `Roll...` gravado e uma lista de alvos. Para quando o alvo aparece, quando a GUI mostra 0 spins ou no limite de spins |
| Destino | Resgate de códigos | `RedeemCode` gravado. Lembra os códigos já enviados |
| Loot | Auto-coleta | Drop aprendido. Usa ProximityPrompt, ClickDetector, `Collect` gravado ou caminha até encostar |
| Loot | Crafting repetido | `Craft` gravado |
| ESP/Mover | ESP de mobs, bosses e loot | Highlight nos 25 mais próximos e texto com nome, vida e distância |
| ESP/Mover | Velocidade | Multiplicador de WalkSpeed (1 a 2) e um teste que mede se o jogo reverte |
| ESP/Mover | Montaria automática | `Mount` gravado |

Teclas: **F6** liga/desliga o farm, **End** descarrega o hub, **RightControl** esconde a janela.

## Medidas de baixo risco

- Voo com velocidade limitada (padrão 70 studs/s, com variação de ±10%) e pequenas mudanças de ângulo em volta do mob. Nada de teleporte. **Voar é mais visível que andar:** se quiser o mínimo de risco, troque para `Walk` na aba Farm (Pathfinding + `MoveTo`, tween só se travar).
- Golpes com intervalo de distribuição normal (padrão: média 0,26 s, entre 0,16 e 0,45 s).
- Às vezes escolhe o segundo mob mais perto. Para em ângulos variados.
- Micro pausas entre alvos e pausa longa de 25 a 90 s a cada 9 a 17 min.
- No máximo 5 remotes por segundo no total (ajustável), e intervalo mínimo por função.
- Um remote nunca é disparado com argumento faltando: se o alvo, o drop ou o código não existir, a chamada é cancelada.
- O spy só é instalado quando você liga o modo aprendizado. Ao descarregar, o hook é restaurado (e fica inerte se a restauração falhar).
- Anti-AFK pelo evento `Idled` do próprio Roblox.
- Pausa opcional quando outro jogador chega perto.
- Para de lutar com vida abaixo de 30% e espera voltar a 85%.

## O que está confirmado e o que não está

**Confirmado por fontes públicas** (wikis de fãs e sites de códigos, dezembro de 2026):
- Place ID `99739404483021` e estúdio Joycade Studios.
- Floor 1 The Forest e Floor 2 The Tundra. Floor 3 Desert ainda não lançado.
- Quest Board. Códigos resgatados na tela Destiny, sensíveis a maiúsculas.
- Raças Cyborg, Viltrumite, Demon, Angel e Dwarf. Linhagens Gojo, Ōtsutsuki e Hanma. Bênçãos Sin of Wrath, Godspeed e Sunshine.
- Nomes de exibição de bosses (Vespera, Lord of Cinder, Moonfang, Glacius, Skaldris, Crimson Knight, Tusk, Sin of Pride e outros). Vespera tem 14.000 HP.
- Lista de códigos ativos usada no hub: a do destructoid.com em dezembro de 2026. Códigos podem expirar sem aviso.

**Não confirmado (aprendido ou detectado em runtime):**
- Todos os remotes (ataque, skill, quest, floor, roll, código, coleta, craft, montaria).
- As pastas do Workspace e os nomes reais dos Models de mobs e drops.
- O layout da GUI Destiny e o formato do contador de spins. A leitura de spins é heurística.
- Teclas e cooldowns de skill. Tabela de quests. Requisito real de nível de cada floor.
- Se o jogo usa `Tool` para as armas.
- Se o servidor valida distância, cooldown ou dano, e se reverte WalkSpeed. Use o botão de teste de velocidade para medir.

**Limitações conhecidas:**
- O quadro de quests é achado por texto ("quest" no prompt) e pelos Beams das setas douradas. Os botões são apertados por texto (Accept, Claim, Complete, Turn In, Next...), e só os que apareceram depois de abrir o quadro. Se o jogo usar outros textos ou ícones sem texto, grave `QuestAccept` no spy.
- O voo desliga a colisão do personagem e anula a gravidade com um `BodyVelocity`. Se o servidor validar a posição, pode puxar o personagem de volta.
- A troca de argumentos no aprendizado olha só os argumentos de primeiro nível. Se o jogo mandar o mob dentro de uma tabela, o binding repete o mob gravado (que já morreu) e a chamada é cancelada. Nesse caso, use o modo Tool ou Click.
- O auto-roll compara textos que mudaram na GUI depois do spin. Se a tela mostrar o nome do alvo por outro motivo (ex.: tabela de chances que se atualiza), pode parar antes. O limite padrão é 10 spins por rodada, porque spins custam recurso.
- Diálogos de NPC com várias opções não são automatizados.
- O hook de `__namecall` precisa de `hookmetamethod`, `getnamecallmethod` e, de preferência, `checkcaller` e `newcclosure` no executor.

## Status

- Sintaxe verificada com `luau-compile` e `luau-analyze` oficiais do Luau: sem erros nem avisos (além das globais do executor).
- Testes isolados das funções puras passaram: codec de argumentos (ida e volta, recusa de tipos não suportados, marcadores sem contexto), mescla de config, listas e busca de nomes, e distribuição dos delays (100 mil amostras dentro dos limites).
- A v1 foi rodada por você no jogo (vídeo): andou até os mobs, mas não tirou vida e não pegou quest. Isso motivou a v3.
- **A v3 não foi testada dentro do jogo.**
