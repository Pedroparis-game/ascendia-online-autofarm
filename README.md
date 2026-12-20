# Ascendia Hub v17 (Ascendia Online, Roblox)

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

## Novidades da v17 (modo liga e desliga sozinho, boss sem levar hit)

- **Modo forte liga e desliga sozinho.** O padrão agora é **ligar na luta da missão e desligar** depois de 3 s sem lutar, para poupar o medidor. A opção "com missão em andamento" continua existindo.
  - Primeiro o hub usa o **sistema de habilidades do próprio jogo** (`Controllers.Skills.Cast`) para Karma Awakening, Spine Implant e Demon Mark. Ele respeita a recarga, o custo e o medidor, como faz o script público, e não desliga quando isso custaria vida demais.
  - Se você não tiver nenhuma dessas, usa a **tecla** (H). Ele só aperta para desligar quando consegue ler que o modo está ligado.
  - Os nomes `Skills`, `Cast` e `ToggleAttribute` vêm do script público e **não foram medidos**.
- **Boss sem levar hit.** Na luta contra boss, o hub fica **embaixo do chão, logo abaixo do boss**, com o corpo inteiro abaixo da superfície e ainda dentro do alcance do golpe. É a mesma ideia do script público, que farma "coberto" embaixo do chão.
  - Se mesmo assim levar dano, ele desce mais 2 st de cada vez, sem sair do alcance.
  - Contra boss, ele não troca para bater de lado e não desiste depois de 35 s: pode lutar até 10 min.
  - Isso pode ser ajustado em **Combate > Boss**.
  - Não é invencibilidade de verdade. O hub só fica fora do golpe do boss. Se o boss tiver um golpe que alcança embaixo do chão, ainda vai pegar.

Simulação: **208 de 208 testes passaram em 10 execuções seguidas**:
- **modo pela tecla:** ligou na luta, desligou sozinho fora dela e nunca desligou no meio da luta;
- **modo pelo `Skills.Cast` do jogo:** ligou e desligou sem apertar a tecla;
- **boss de 300 de vida com golpe em área:** ele pega tudo acima do chão num raio de 14 st. O hub o matou em 13 s, ficou só 0,1 s exposto e não passou de 1 de dano.

**Não testado no jogo.**

## Novidades da v16 (modo forte da tecla H)

- **Liga sozinho o modo da tecla H** sempre que há missão em andamento. A tecla pode ser trocada em **Combate > Modo forte**. Também dá para ligar só durante a luta com o mob da missão.
- A tecla **liga e desliga** o modo. Por isso o hub só aperta quando sabe que o modo está desligado, e nunca o desliga.
  - Para saber o estado, ele lê os atributos do próprio jogo: `ToggleAttribute` de Karma Awakening, Spine Implant e Demon Mark em `Data.Skills`. Esses nomes vêm do script público e **não foram medidos**.
  - Se o modo da tecla H for outro, ele **aprende no primeiro aperto**: o atributo do personagem que virou "true" passa a ser o do modo.
  - Quando o modo acaba, ele aperta de novo. Se o modo não ligou, por exemplo em recarga, tenta de novo a cada 8 s.
  - Se o hub ainda não sabe ler o estado, só aperta a cada 60 s, para não desligar o modo por engano.

Simulação: **196 de 196 testes passaram em 10 execuções seguidas**. No teste, o modo dura 20 s e tem 15 s de recarga:
- sem missão, o hub não apertou nada;
- com missão, aprendeu o atributo, ligou o modo 3 vezes em 90 s e o deixou ligado 57% do tempo, que é o máximo possível;
- nunca desligou o modo apertando de novo.

**Não testado no jogo.**

## Novidades da v15 (XP acima de tudo, bosses e chegar nos inimigos)

- **XP acima de tudo.** A "melhor quest" agora é a que dá **mais XP**. O rank só desempata, por exemplo quando o XP da oferta não aparece. A quest de boss continua vindo antes de todas. O rank mínimo continua valendo (B por padrão). Perfis antigos são migrados para esse jeito.
  - Atenção: no sistema do jogo, o XP de cada quest é lido da definição dela por chaves com "xp"/"exp". O nome real desse campo **não foi medido**. Se ele não existir, a ordem cai no rank.
- **Quest de boss:**
  - **Pega mesmo sem ver o boss vivo** e depois vai até ele. Antes, ele só pegava com o boss já visto vivo ou com o timer de respawn vencido, e por isso podia nunca pegar.
  - O lugar do boss vem dos pontos de spawn do jogo (`QuestAreas`) e dos timers em `BossSpawns` (`Position`).
  - **No quadro pela tela**, ele aperta a aba de minibosses no topo antes de aceitar (textos "Miniboss", "Mini boss", "Bosses"; o texto exato **não foi medido**).
  - O cartão Quest mostra se o jogo tem a lista de minibosses (`MinibossOffers`), quantas ofertas de boss viu e quantas ficaram de fora.
- **Chegar nos inimigos:**
  - **Vai pelo alto já de saída.** Em viagem de mais de 100 st, se o raycast vê algo no caminho, ele sobe acima do topo, atravessa e desce, sem esperar ficar preso. Isso vale também para chegar no mob.
  - **Explora voando.** Quando o mob da quest não foi visto e não tem ponto de spawn, o hub voa a 50 st do chão, em espiral de 150 em 150 st, procurando, até a distância de busca. Antes, ele ficava parado esperando.

Simulação: **189 de 189 testes passaram em 10 execuções seguidas**:
- ordem por XP: Wolf (300), Purge (200), Splatter (120);
- oferta de boss entra sem ver o boss;
- o penhasco é passado pelo alto em menos de 9 s, sem bater nele;
- a busca pelo "Ghost" percorreu 11 pontos, até 295 st longe, a 50 st de altura.

**Não testado no jogo.**

## Novidades da v14 (preso em paredão)

No vídeo, o personagem ficava colado num paredão, a caminho de um Wolf a 545 st, e a distância até subia (545, depois 580, depois 595). O voo do hub escreve a posição do personagem direto a cada quadro, e isso atravessa parede com ou sem noclip. Se mesmo assim ele não passa e ainda é empurrado para trás, quem está segurando é o **jogo/servidor**, não a colisão local. Isso foi deduzido pelos quadros do vídeo, **não medido**. Também não mudou nada no noclip desde a v10. O que mudou na v12 é que o hub agora termina todas as quests, então foi atrás de um Wolf longe, atrás desse paredão.

O que a v14 faz:
- **Passa por cima.** Se fica 5 s sem chegar mais perto do destino ou do mob, o hub procura o topo da barreira com raycast, sobe na vertical, atravessa lá no alto e desce do outro lado. Se o raycast não vê a barreira, ele sobe às cegas: 25 st, depois 70 st, depois 150 st.
- **Não fica preso para sempre.** Se nem por cima der, ele desiste desse mob por 3 min e avisa. Se todas as quests abertas pedem mobs que ele não alcança, isso conta como "quests paradas": ele entrega as completas e pega outras.
- **Diagnóstico** em Movimento: mostra se o noclip está ligado, se a física do personagem está com você ou com o servidor (precisa de `isnetworkowner` no executor), quantas vezes passou por cima e quais mobs ficaram de lado.

Simulação: **182 de 182 testes passaram em 7 execuções seguidas**. O "servidor" do teste nunca deixa o personagem entrar na parede, com ou sem noclip:
- penhasco de 120 st: passou por cima em 11 s;
- barreira invisível ao raycast: passou em 19 s, subindo às cegas;
- barreira sem fim: desistiu e marcou o destino, sem travar.

**Não testado no jogo.**

## Novidades da v13 (sempre a melhor espada)

- **Troca sozinho para a melhor arma** assim que ela entra no inventário. O hub confere a cada 3 s e também na hora em que algo novo chega na mochila ou nos dados do jogador.
- **Como ele mede "melhor":** pelo perfil que o próprio jogo dá para cada arma (`Data.Weapons.GetByName`). Vale o maior número com "damage", "attack" ou "power" no nome; velocidade e cooldown não contam. Sem dano no perfil, vale a raridade e depois o nível. Os nomes desses campos **não foram medidos no jogo**.
  - Por padrão, escolhe só entre armas **corpo a corpo** (espadas), sem arcos. Isso pode ser desligado em **Combate > Arma > Só corpo a corpo**.
  - Pula arma de nível maior que o seu.
  - Em **Preferência**, você pode pôr nomes em ordem. Essa lista vence o cálculo.
- **Como ele equipa**, nesta ordem:
  1. se a arma for uma Tool na mochila, coloca na mão;
  2. senão, usa o **pedido de equipar do próprio jogo**. O hub aprende esse pedido sozinho: basta você **trocar de arma uma vez pela tela do inventário** com o hub aberto. Ele guarda o pedido que levava o nome da arma no perfil;
  3. senão, usa um remote gravado em Aprender > EquipWeapon.
  - Até aprender, ele mostra "não sei equipar" no cartão Arma e não fica insistindo.
  - Se o jogo identificar a arma por um id, em vez do nome, o aprendizado não funciona. O cartão mostra quais pedidos viu na troca.
- **Onde ele procura o inventário:** Tools na mochila e qualquer item dentro de `Player.Data` cujo nome o jogo reconhece como arma. O lugar exato do inventário não foi medido.
- Quando troca de arma, ele mede de novo a velocidade de ataque (modo Auto).

Simulação: **177 de 177 testes passaram em 7 execuções seguidas**. No teste novo, sem saber equipar, ele avisou. Depois de uma troca feita "na mão" pela tela, ele aprendeu o pedido. Com Steel Sword, um arco mais forte e uma espada de nível 60 entrando no inventário, ele equipou a **Steel Sword em 0,3 s com 1 pedido só**. **Não testado no jogo.**

## Novidades da v12 (termina as 3 quests e prioriza boss)

- **Termina todas as quests antes de voltar ao quadro.** Uma quest completa não faz mais o hub sair da luta. Ele continua nos mobs das outras quests e só volta ao quadro, para abrir os baús e pegar quests novas, quando **todas** as quests pegas estiverem completas. Logo depois de pegar quests (antes do primeiro abate), ele ainda pode ir a outro quadro completar as vagas.
  - **Escape:** se nenhuma quest aberta andar por **5 min** (por exemplo, mob que não aparece), ele entrega as completas e pega outras mesmo assim. Isso fica em **Quest > Quest parada libera o quadro** (0 = nunca).
  - Para voltar ao jeito antigo, desligue **Quest > Terminar todas antes de voltar**.
- **Prioridade para quest de boss.** O hub lê as quests de boss e de miniboss do próprio jogo. São as ofertas normais cujo mob é boss em `Data.Mobs`, mais as ofertas de miniboss da hora atual (`MinibossOffers`). Quando uma delas está disponível **e o boss está vivo**, ele vai ao quadro na hora, mesmo no meio das outras quests, e pega essa quest antes de qualquer outra.
  - O boss conta como vivo quando aparece em `workspace.Alive` ou quando o timer em `ReplicatedStorage.BossSpawns` diz que ele está vivo ou que o respawn já venceu.
  - A quest de boss ignora o rank mínimo e o nível, como no script público.
  - Com as 3 vagas cheias, ele **larga a quest aberta com menos progresso** para abrir vaga. Nunca larga uma completa nem outra do mesmo boss. Isso pode ser desligado em **Quest > Abrir vaga para o boss**.
  - Com **Quest > Boss só quando vivo** desligado, ele pega a quest do boss mesmo com o boss morto.
- Os nomes `MinibossOffers`, `MinibossHour`, `Data.Mobs`, `BossSpawns`, o pedido `Abandon` e a marca `Taken = -hora` do miniboss vêm do script público. **Não foram medidos no jogo.**

Simulação: **164 de 164 testes passaram em 7 execuções seguidas**. Testes novos:
- no ciclo de 4 min pelo sistema do jogo, o hub fez 15 pedidos de quest e **nunca pegou quest nova com outra pela metade**;
- com o boss morto, a quest dele ficou no quadro;
- quando o boss nasceu, com as 3 vagas cheias, o hub largou 1 quest aberta, pegou a de boss **uma vez só** e matou o boss.

**Não testado no jogo.**

## Novidades da v11 (só os mobs da missão)

Com a quest ligada, o hub agora **só bate nos mobs que as quests ativas pedem**. Ele batia em outros mobs por três caminhos, e os três foram fechados:
- **"Bater em outros mobs"** vinha **ligado** por padrão, e os perfis salvos guardavam isso ligado. Agora vem desligado, e o perfil antigo é migrado.
- A **decisão do farm** passava a bater no mob mais perto quando todas as quests estavam completas ou quando o mob da quest não estava à vista. Agora ele procura o mob da quest (memória e pontos de spawn do jogo) ou espera.
- A **caixa do golpe** do jogo podia acertar outro mob que estivesse dentro dela. O gancho agora devolve só o alvo atual ou outro mob da quest, nunca um mob que nenhuma quest pede.

Sem **nenhuma** quest ativa (por exemplo, quando o quadro não tem S/A/B no seu nível), o hub fica parado esperando. Para ele farmar qualquer mob enquanto espera, ligue **Quest > Farmar sem missão**. Para voltar ao jeito antigo, desligue **Quest > Só mobs da missão**.

Simulação: **144 de 144 testes passaram em 5 execuções seguidas**. No teste novo, Boars, que nenhuma quest pede, ficaram colados nos Slimes e perto do quadro. Em 2 minutos, o hub matou 14 mobs da quest e **nenhum Boar levou golpe**. **Não testado no jogo.**

## Novidades da v10 (travava em paredes)

- **Atravessar paredes (noclip de verdade).** Até a v9, a colisão do personagem era desligada só depois da física de cada quadro. Como o Roblox religa a colisão, o personagem ainda batia em paredes. Agora ela é desligada **antes da física de cada quadro** (`RunService.Stepped`), durante todo o farm, também no modo Andar. Quando o farm para, as colisões voltam ao normal. Isso pode ser desligado em **Movimento > Atravessar paredes**.
- **Modo "Teleporte"** em Movimento > Como ir. Ele vai até o mob em saltos de 40 st a cada 0,15 s, ajustável. Com o salto em 0, vai direto, numa vez só. Esse é o modo mais arriscado, porque o servidor pode puxar o personagem de volta. Se isso acontecer 3 vezes em 10 s, o hub diminui o salto sozinho. Perto do mob, ele volta ao voo suave para não tremer.
- Simulação: **137 de 137 testes passaram em 3 execuções seguidas**:
  - o "Humanoid" do teste religa a colisão a cada quadro, como no Roblox, e o hub não deixou nenhum quadro com colisão durante o farm;
  - o teleporte em saltos percorreu 300 st em 1,2 s, contra cerca de 4,3 s voando, e nenhum salto passou de 40 st;
  - o teleporte direto chegou em 0,07 s;
  - o farm inteiro no modo Teleporte matou 21 mobs em 45 s.
- **Não testado no jogo:** se o servidor aceita os saltos sem puxar o personagem de volta, e com que tamanho de salto.

## Novidades da v9 (só quests S/A/B, ataque, hub compacto)

**Quests só dos ranks bons.** O hub lê o rank (Tier) de cada oferta direto dos dados do jogo e só pega do **rank mínimo para cima** (padrão **B**: pega S, A e B, nessa ordem). Rank F e os outros abaixo do mínimo são ignorados. Se não houver nenhuma S/A/B que o seu nível deixe pegar, ele **não pega nada e só farma mobs**, e mostra o motivo na tela, por exemplo "rank S pede nível 50 (você: 5)". A opção **Aceitar rank menor se faltar** (desligada) muda isso. A aba Quest lista as ofertas do quadro com rank e nível, inclusive as trancadas por nível.

**Ataque.** O vídeo da v7 mostrou o golpe do jogo tirando vida. Foram encontrados três motivos para ele parar:
- Depois de 6 s sem dano numa luta (por exemplo, um mob invulnerável logo depois de nascer), o hub **desligava o ataque do jogo até recarregar** e passava para o clique, que não funciona no PC. Agora o método só fica de fora por 60 s, e antes disso ele tenta **em cima, embaixo do mob** (como o script público do jogo faz) **e de lado**.
- Mobs com `IFramesUntil` no futuro (invulneráveis) não viram mais alvo.
- A identidade da thread agora é refeita antes de cada chamada ao jogo, como o script público faz a cada passo, porque alguns executores a perdem depois de uma espera.
- O golpe do jogo é chamado a cada 0,1 s. O próprio jogo controla o cooldown.

**Diagnóstico na tela.** Uma **barra fixa no topo** mostra o status e onde o golpe está parando, com base nos últimos 10 s:
- "o jogo não enviou o golpe": a arma está guardada, o menu do jogo está aberto ou o personagem está atordoado;
- "a caixa do golpe não achou o mob": problema de posição ou alcance;
- "acerto enviado, mas a vida não caiu": o servidor recusou;
- "batendo".

Para isso o hub só **conta** os pedidos `WeaponRequest` (`Use` e `HitConfirm`) que o jogo envia, sem mudar nenhum deles. A aba Combate mostra os números.

**Chegada no quadro e no baú.** O voo parava até 2x mais longe do que devia do destino. Isso podia fazer o quadro ou o baú recusarem por distância ("Too far" na simulação). Foi corrigido.

**Hub compacto.** A janela agora tem 470x320 (antes 560x390), com escala 0,9, barra lateral e textos menores. Os cartões recolhem com um toque no título, e os menos usados já começam recolhidos. A barra de status pode ser desligada em Config > Interface.

Simulação: **132 de 132 testes passaram em 6 execuções seguidas.**

## Novidades da v8 (não voltava para pegar missão)

**O que o vídeo da v7 mostrou (analisei só quadros extraídos do vídeo):** os golpes agora acertam (números de dano, XP subindo de 318 para 357, "+5/+12 EXP Obtained", drops). Mas aparecia o aviso **"Slime Splatter complete / Your chest (in combat)"** várias vezes, e o contador perto do XP seguia subindo ("Boar: 8/0" até "Boar: 34/0"). A leitura mais provável: a quest completa **fica na lista** até a recompensa (um baú) sair, e o baú só sai **fora de combate**. O hub nunca saía da luta, então as vagas ficavam ocupadas e ele não voltava ao quadro.

**O que mudou:**
- **Ciclo de entrega novo.** Quando uma quest do jogo completa e não some sozinha em 2 s, o hub **para de lutar, vai até o quadro** (lugar seguro e onde se pega a próxima), espera o baú aparecer (até 30 s), **abre o baú** e logo pega as melhores quests de novo. Abre só baús **seus** (atributo de dono). O baú é aberto pelo canal do próprio jogo (`QuestChest`) e, se não der, pelo ProximityPrompt do baú.
- **Sem travar se o baú não vier.** Depois do tempo limite, ele tenta os botões de entrega do quadro pela tela. Se ainda assim não sair, deixa aquela quest de lado por 2 min, avisa na tela e volta a farmar.
- **Baú pronto tem prioridade:** se aparecer um baú seu durante o farm, ele abre antes de voltar a lutar.
- **Quadro vazio:** mostra em quantos segundos o quadro renova, e volta quando renova.
- **Rodízio de quests:** uma quest aberta parada há 90 s (mob mais longe, sempre trocado pelo mais perto) vira prioridade até andar.
- **Viagens:** o tempo máximo agora depende da distância (antes era fixo em 30 s e viagens longas falhavam). Se ficar 6 s sem chegar mais perto, sobe 12 st e tenta de novo; depois de 3 vezes, desiste daquele destino.
- **Vida baixa:** sai de perto dos mobs (vai ao quadro ou sobe 20 st) antes de esperar a vida voltar, e desiste da espera depois de 90 s.
- **Morte:** solta o voo na hora, mostra "Morreu: esperando renascer", e no personagem novo espera 2,5 s e volta ao farm.
- **Anti-travamento:** erros no passo do farm não derrubam mais o loop. Um vigia reinicia o farm se ele ficar 120 s sem nenhum sinal de vida.
- **Aba Quest > Recompensa (baú da quest):** liga/desliga os baús, tempo de espera, tempo para tentar de novo, rodízio, baús abertos e o último erro. Tem os botões **Abrir baú agora** e **Tentar entregar as completas de novo**. Na aba Config > Segurança: espera máxima de vida e anti-travamento.
- Simulação: **110 de 110 testes passaram em 14 execuções seguidas** (detalhes em "Testes").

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
| Quest | **Terminar todas antes de voltar, quest parada libera o quadro (min), prioridade de quest de boss, abrir vaga para o boss, boss só quando vivo**, **Rank mínimo (S/A/B...), rank primeiro, aceitar rank menor se faltar, lista de ofertas com rank e nível**, quest automática, achar o quadro sozinho, **quests ao mesmo tempo (1 a 3)**, **critério da melhor quest**, bater em outros mobs enquanto o da quest não aparece, distância de busca, espera entre visitas ao quadro (só depois de uma visita que falhou), abates por quest como reserva, liberar o quadro, **abrir baús das quests, espera pelo baú, tentar de novo quest sem baú, rodízio de quests** |
| Combate | **Veredito do golpe (barra no topo e diagnóstico)**, **Sistema do jogo (status, usar, golpe que acerta de cima, alcance)**, modo de ataque (Auto, Sistema do jogo, Botão, Ação, Tool, Clique), aprender o remote sozinho, **velocidade de ataque (Auto, Rápido, Normal)**, intervalos normal e rápido, medir a velocidade de novo, alcance, tempo sem dano para trocar de método, equipar arma, nome da arma, **sempre a melhor arma, só corpo a corpo, preferência de armas, lista das armas com dano**, skills (teclas e intervalo) |
| Movimento | Voar, **teleporte (salto e intervalo)** ou andar, **atravessar paredes**, velocidade do voo, **posição (Auto, em cima, embaixo, de lado) e profundidade embaixo**, **altura sobre o mob**, distância de lado, **altura automática** (mínima e máxima), **bater de lado se de cima falhar** e a distância, inclinar o corpo (desligado), alturas aprendidas, multiplicador de corrida com teste de reversão, montaria |
| Extras | Rolls de Race, Lineage e Blessing com alvo e limite de spins, códigos, crafting repetido, ESP de mobs, bosses e drops |
| Config | Perfis, atalhos, pausas humanas (frequência, duração, micro pausas), segurança (vida mínima, vida para voltar, pausa perto de jogadores, remotes por segundo, **parar depois de X minutos**, **parar se morrer demais**, **espera máxima de vida**, **anti-travamento**), **modo leve** (3D desligado, limite de FPS), tamanho do hub, cor de destaque, notificações, abrir minimizado |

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

Na v8 entraram mais testes no mundo simulado:
- **Modo baú:** a quest completa fica na lista (o número continua subindo, como no vídeo) e o baú só aparece depois de 5 s sem bater e sem apanhar; o pedido de abrir só vale perto do baú e 2 s depois de ele aparecer; há um baú de outro jogador perto do quadro. Em 4 minutos o hub abriu os baús, entregou as quests, voltou ao quadro e pegou quests novas; nenhuma quest completa esperou 50 s ou mais, e ele **nunca pediu o baú do outro jogador**.
- **Baú que nunca aparece:** o hub não travou, deixou a quest de lado, avisou e continuou matando. Quando o baú voltou a aparecer, abriu.
- **Quadro vazio:** mostrou "renova em Ns" e pegou quests de novo quando o quadro renovou.
- **Preso** (servidor puxando o personagem de volta): subiu, tentou de novo e desistiu dentro do tempo limite da viagem.
- **Morte:** soltou o voo, mostrou o status e voltou a matar quando a vida voltou.
- **Travamento:** uma chamada que nunca volta trava o loop; o vigia reiniciou o farm uma vez e ele voltou a matar.
- O mundo simulado também foi corrigido: os mobs renasciam 6 st mais longe a cada abate e, em testes longos, saíam do mapa.

`luau-compile` passou (código de saída 0). O `luau-analyze` só reclama das globais do executor e diz que a função da interface é grande demais para checar os tipos (é só um limite do verificador, o código compila e roda na simulação).

**O que a simulação NÃO prova:** ela não é o Roblox, e os sistemas do jogo nela são imitações escritas a partir do script público. **Nada da v9 foi testado dentro do jogo.** Não se sabe ainda:
- quais ranks o quadro oferece no seu nível (se S/A/B pedirem nível alto, o hub não pega quest e só farma até você subir);
- se `NetRay.Client.RequestClient` existe nesta versão do jogo (sem ele, a barra mostra "?" nos números de envio, mas o resto funciona);
- se ficar embaixo do mob funciona no seu executor (o script público faz isso);
- se o baú da quest aparece mesmo fora de combate, onde aparece e quanto tempo leva (o hub espera até 30 s, ajustável);
- se `workspace.QuestChests`, os atributos do baú (`OwnerUserId`, `ChestId`, `SpawnedAt`, `RevealOnLook`) e o canal `QuestChest` existem nesta versão do jogo (vieram do script público, não medi);
- se a quest completa sai da lista quando o baú é aberto;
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
