# Ascendia Hub v7 (Ascendia Online, Roblox)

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

## Novidades da v7 (M1 não batia)

- **Bug achado:** a janela do hub fica no **centro da tela**, e o clique M1 de reserva clicava justamente no centro. Com o hub aberto, o clique caía em cima da janela e o jogo ignorava. Agora o M1 escolhe um ponto da tela **sem nenhuma interface** (nem o hub, nem botões do jogo).
- **Mais caminhos de M1:** clique pelo VirtualInputManager nesse ponto livre e, se o executor tiver, `mouse1click`/`mouse1press` com `mousemoveabs`. A ordem no modo Auto é: sistema do jogo, botão Attack (só existe no celular), clique M1, mouse1click, remote gravado, ação, Tool. Um método que dá erro ou passa 6 s sem tirar vida é pulado.
- **Posição de ataque "Auto":** fica em cima só quando o golpe do jogo alcança de cima (gancho do hitbox ativo). Sem isso, bate **de lado, no chão**, como a v4, já desde o primeiro golpe.
- **Dano medido de verdade:** além do `Humanoid.Health`, lê atributos de vida do mob (`Health`, `HP`, `CurrentHealth`), se o jogo usar.
- **Diagnóstico na aba Combate:** mostra o método em uso, quantos golpes cada método mandou e quantos tiraram vida, o último dano, onde a vida foi lida, o status dos sistemas do jogo, o ponto do clique M1 e o último erro. Tem um botão **Copiar diagnóstico**.
- Simulação: novo teste de **PC sem botão Attack e sem os módulos do jogo**, com o hub aberto no meio da tela. O M1 acertou 45 vezes e matou 15 mobs em 1 minuto, e nenhum clique caiu no hub. **88 de 88 testes passaram em 12 execuções.**

## Novidades da v6 (correção do teste da v5 no jogo)

**O que o vídeo da v5 mostrou (analisei só quadros extraídos do vídeo):** jogo no PC, sem o botão "Attack" na tela. O personagem ficava **deitado** em cima do mob, porque a opção "olhar para baixo" inclinava o corpo inteiro. Os golpes saíam, mas o XP ficou parado em 5/1106 e as quests em 0/12 e 0/4. O rastreador mostra o título da quest e "0/12" em rótulos separados.

**O que mudou:**
- **Ataque pelo sistema do próprio jogo.** O hub chama o controlador de arma do jogo, o mesmo caminho do clique do jogador, e saca a arma pelo jogo quando ela está guardada. Os métodos antigos (botão, Tool, clique) continuam como reserva.
- **Golpe que acerta de cima.** Um gancho no hitbox do jogo transforma a caixa do golpe, que fica na frente do personagem, num cubo em volta dele (alcance de 12 st, ajustável). Ele devolve só o alvo atual.
- **Não deita mais o personagem.** Ele fica em pé, 6 st acima do mob. A inclinação está desligada por padrão.
- **Reserva da v4.** Se de cima não tirar vida nem na altura mínima, o hub passa a bater **de lado, no chão**, como na v4, antes de trocar de método. Ele lembra isso por 2 minutos para cada tipo de mob.
- **Até 3 quests pelo sistema do jogo.** O hub lê as quests ativas direto dos dados do jogador e as ofertas de cada quadro direto do jogo. Escolhe as melhores e pede ao jogo para pegar cada uma, perto do quadro. Pula quests acima do seu nível e quests que não são de matar. Quando faltam mobs, usa os pontos de spawn do próprio jogo para procurar. Se o sistema do jogo não for encontrado, volta ao quadro pela tela, que também foi corrigido para não ignorar o quadro quando ele continua aberto depois de um clique.
- Perfis da v4 e da v5 carregam mantendo as gravações. A altura, a inclinação e a velocidade medida voltam ao padrão, porque a medição da v5 pode ter sido feita com golpes que erravam.

**De onde vieram os nomes internos do jogo:** de um script público e legível deste jogo, [theneutral0ne/hub](https://github.com/theneutral0ne/hub) (`games/ascendia-online.lua`, v1.12.0). Esses nomes são `ReplicatedStorage.Modules` (WeaponController, HitboxController, StateService, NetRay, Data/Quests), `Player.Data.Quests.Active/Taken`, `workspace.Alive` e o atributo `MobType`. O repositório **não tem licença**, então não copiei o texto do código: escrevi a implementação do zero usando esses nomes. Não incluí o loader dele, que baixa e executa código de fora. Nada disso foi medido por mim no jogo. Tudo é conferido na hora: se algum módulo não existir, essa parte fica desligada e o hub usa o caminho antigo. A aba Combate > "Sistema do jogo" mostra o que foi encontrado.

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
| Combate | **Sistema do jogo (status, usar, golpe que acerta de cima, alcance)**, modo de ataque (Auto, Sistema do jogo, Botão, Ação, Tool, Clique), aprender o remote sozinho, **velocidade de ataque (Auto, Rápido, Normal)**, intervalos normal e rápido, medir a velocidade de novo, alcance, tempo sem dano para trocar de método, equipar arma, nome da arma, skills (teclas e intervalo) |
| Movimento | Voar ou andar, velocidade do voo, **altura sobre o mob**, distância de lado, **altura automática** (mínima e máxima), **bater de lado se de cima falhar** e a distância, inclinar o corpo (desligado), alturas aprendidas, multiplicador de corrida com teste de reversão, montaria |
| Extras | Rolls de Race, Lineage e Blessing com alvo e limite de spins, códigos, crafting repetido, ESP de mobs, bosses e drops |
| Config | Perfis, atalhos, pausas humanas (frequência, duração, micro pausas), segurança (vida mínima, vida para voltar, pausa perto de jogadores, remotes por segundo, **parar depois de X minutos**, **parar se morrer demais**), **modo leve** (3D desligado, limite de FPS), tamanho do hub, cor de destaque, notificações, abrir minimizado |

## Testes feitos antes da entrega

O repositório tem uma simulação em [`tests/`](tests/). Ela roda o script inteiro fora do Roblox, num ambiente simulado. Para rodar: `sh tests/run.sh` (precisa do binário `luau`).

Na v6, o mundo simulado também tem **versões falsas dos sistemas do jogo**, no formato descrito acima:
- um controlador de arma com cooldown de 0,2 s;
- um hitbox em caixa 3 st à frente do personagem, que **erra de cima sem o gancho**;
- quests em `Player.Data.Quests`, com limite de 3, nível mínimo e uma quest de coletar;
- pedido "Take" que só funciona perto do quadro.

O mundo antigo, pela tela, continua lá: botão Attack, quadro com 4 ofertas, mobs que batem de perto e outro jogador.

Resultado: **84 de 84 testes passaram em 12 execuções seguidas**. Destaques do ciclo de 4 minutos pelo sistema do jogo:
- 229 a 246 golpes acertaram de cima, sem nenhum erro, e 77 a 82 mobs morreram.
- As 3 primeiras quests pegas foram as 3 melhores por XP/abate. O hub ficou com 3 ativas e nunca pegou a de nível alto nem a de coletar.
- 18 a 20 quests foram completadas, sem nenhum pedido recusado pelo quadro.
- **0 de dano** levado, voando em pé acima dos mobs.
- **Sem o gancho**, de cima errava, como na v5 no jogo. O hub passou sozinho a bater de lado (v4) e voltou a acertar (21 a 36 golpes em 1 minuto), sem marcar o ataque como quebrado.
- Os testes antigos pela tela continuam passando: 3 melhores ofertas, 17 a 18 quests, altura automática, calibração, XP/h, mob disputado, parar por tempo e por mortes, modo leve e migração de perfil.

`luau-compile` passou e `luau-analyze` não deu avisos (fora as globais do executor).

**O que a simulação NÃO prova:** ela não é o Roblox, e os sistemas do jogo nela são imitações escritas a partir do script público. **Nada foi testado dentro do jogo.** Não se sabe ainda:
- se o seu executor consegue usar `require` nos módulos do jogo (a aba Combate > "Sistema do jogo" mostra isso);
- se o servidor aceita golpes com o alcance do gancho (12 st por padrão);
- se o jogo deixa 3 quests (foi o que você disse; pelo sistema do jogo, o hub usa o limite que o próprio jogo informa);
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
