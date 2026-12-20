# Ascendia Online: Autofarm

Script Luau em **um único arquivo** para o jogo Roblox
[Ascendia Online](https://www.roblox.com/games/99739404483021/Ascendia-Online) (Place ID `99739404483021`, Joycade Studios).
Não tem `loadstring` nem link externo: você copia e cola o arquivo no executor.

> **Aviso honesto:** o risco de ban **nunca é zero**. O script reduz padrões óbvios (delays variados, caminhada em vez de teleporte, pausas, nenhum spam de remote), mas o jogo pode ter anti-cheat no servidor que este projeto não conhece, e o próprio Roblox pode detectar o executor. Use uma conta alternativa.

## Como usar

1. Abra o Ascendia Online e espere o personagem carregar.
2. Copie todo o conteúdo de [`src/AscendiaAutofarm.lua`](src/AscendiaAutofarm.lua) e execute no seu executor.
3. Uma janelinha aparece no lado esquerdo.
4. Clique em **Escanear (F9)** e abra o console (F9). Ele lista:
   - os nomes reais dos NPCs/mobs perto de você,
   - as Tools (armas) que você tem,
   - os RemoteEvents do jogo.
5. Digite no campo de alvos os nomes que quer farmar, separados por vírgula (ex.: `Slime, Wolf`). Em branco, ele ataca qualquer NPC com vida que não seja jogador, exceto os nomes em `IgnoreNames`.
6. Aperte **F6** (ou o botão) para ligar e desligar.

| Tecla | Ação |
|---|---|
| F6 | Liga / desliga o farm |
| End | Descarrega o script (para tudo e remove a janela) |
| RightControl | Esconde / mostra a janela |

### Opção com loadstring (link)

Se preferir uma linha só no executor, use:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Pedroparis-game/ascendia-online-autofarm/main/src/AscendiaAutofarm.lua"))()
```

Isso **só funciona se o repositório for público**. Em repositório privado o GitHub pede token e o `HttpGet` recebe 404. Colar o arquivo inteiro funciona sempre e não depende de internet nem do GitHub.

## O que o script faz

- Acha mobs **em tempo de execução** (Models com `Humanoid` vivos que não são jogadores). Não depende de nomes inventados.
- Anda até o alvo com **Pathfinding + MoveTo** (caminhada normal). Só usa tween se travar, e o tween é na velocidade de caminhada (`WalkSpeed × 1.1`), nunca teleporte. Alvos a mais de 200 studs são ignorados no tween.
- Para a ~5 studs do alvo, em ângulo variado, e vira para ele suavemente.
- Ataca com delays de distribuição normal (~4 golpes/s em média, entre 0,16 e 0,45 s).
- Às vezes escolhe o segundo mob mais perto, faz micro pausas entre alvos e uma pausa maior (25 a 90 s) a cada 9 a 17 minutos.
- Para de atacar com vida abaixo de 30% e espera regenerar até 85%.
- Opcional: pausa quando outro jogador chega perto (`PlayerNearPause`).
- Anti-AFK usando o evento `Idled` do próprio Roblox.
- Desistir de um alvo depois de 35 s (mob preso, imune etc.).

## Configuração (topo do arquivo, tabela `CONFIG`)

| Campo | Padrão | O que é |
|---|---|---|
| `TargetNames` | vazio | Filtro de nomes de mob (busca parcial) |
| `IgnoreNames` | Quest, Merchant, Shop, Board, Dummy | Nunca atacar |
| `AttackMode` | `"Tool"` | `"Tool"` (tool:Activate), `"Click"` (clique simulado) ou `"Remote"` |
| `WeaponName` | `nil` | Nome exato da arma, ou primeira Tool da mochila |
| `Remote.Path` / `Remote.Args` | `nil` | Só para o modo Remote. **Desconhecido**, ver abaixo |
| `SkillKeys` | vazio | Teclas de skill, ex. `{ "Q", "E" }`. **Desconhecidas** |
| `AttackRange` / `StandOffset` | 9 / 5 | Distâncias em studs |
| `PlayerNearPause` | 0 (desligado) | Distância para pausar perto de jogadores |
| `LowHealthPercent` / `ResumeHealthPercent` | 30 / 85 | Fuga de vida baixa |
| `Break` | 9 a 17 min, 25 a 90 s | Pausas longas |

## O que foi confirmado e o que não foi

**Confirmado por fontes públicas (wikis de fãs e sites de códigos, dez/2026):** Place ID, estúdio, andares (Floor 1 The Forest, Floor 2 The Tundra, Floor 3 Desert ainda não lançado), Quest Board, nomes de exibição de mobs e bosses (Slimes, Direwolves, Mossback Elder, Moonfang, Vespera the Gloomweaver, Lord of Cinder, bosses da Tundra).

**Não confirmado (o script não chuta esses valores):**
- O nome do Model de cada mob no `workspace` pode ser diferente do nome de exibição. Use o **Escanear**.
- Os RemoteEvents de combate: o modo `"Remote"` fica bloqueado até você preencher `CONFIG.Remote`.
- As teclas de skill.
- Se a arma do jogo é uma `Tool` do Roblox. Se o modo `"Tool"` avisar que não achou Tool, troque para `"Click"`.
- Automação de quest e coleta de baús/drops **não foi implementada**, porque a estrutura do Quest Board e dos drops não pôde ser verificada sem o jogo aberto.

### Como achar o remote de ataque (opcional)

1. Rode um Remote Spy (ex.: SimpleSpy) no executor.
2. Ataque um mob manualmente uma vez.
3. Veja qual `RemoteEvent` disparou e com quais argumentos.
4. Preencha, por exemplo:
   ```lua
   Remote = { Path = "ReplicatedStorage.Caminho.Do.Remote", Args = { ... } },
   ```
   e troque `AttackMode = "Remote"`.
   Os modos `"Tool"` e `"Click"` costumam ser mais seguros, porque passam pelo mesmo caminho que o clique normal do jogo.

## Status

- Sintaxe verificada com `luau-compile` e `luau-analyze` (Luau oficial). Sem erros.
- A distribuição de delays foi testada isolada (100 mil amostras, média 0,262 s, sempre dentro de 0,16 a 0,45 s).
- **Não testado dentro do jogo.** Comportamento real (alcance de ataque, tipo de arma, nomes dos mobs) precisa ser conferido na primeira execução.
