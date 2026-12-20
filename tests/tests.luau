---------------- testes ----------------
local results = {}
local function check(name, cond, detail)
    table.insert(results, { name = name, ok = cond and true or false, detail = detail })
end

SCRIPT()
runSim(1)
local H = genv.__AscendiaHub
check("script carrega e publica a API", H ~= nil)
local T, CONFIG, State = H._test, H.Config, H.State
local QM, AT = T.QuestMachine, T.AttackTune
local DEFAULT_BOSS_UP = CONFIG.Quest.BossOnlyWhenUp

-- 0) Funcoes puras novas da v5
do
    local mobs = { "Slime", "Direwolf" }
    local o1 = QM.parseOffer("Slime Hunt Defeat 3 Slimes Reward: 120 XP Accept", mobs)
    check("oferta: 'Defeat 3 Slimes ... 120 XP'", o1 and o1.kills == 3 and o1.xp == 120 and o1.mob == "Slime",
        o1 and (tostring(o1.kills) .. "/" .. tostring(o1.xp) .. "/" .. tostring(o1.mob)))
    local o2 = QM.parseOffer("Kill Direwolf 0/2  +1,500 Exp", mobs)
    check("oferta: '0/2 ... +1,500 Exp'", o2 and o2.kills == 2 and o2.xp == 1500 and o2.mob == "Direwolf")
    local o3 = QM.parseOffer("XP: 80  Hunt 6 Slime", mobs)
    check("oferta: 'XP: 80  Hunt 6 Slime'", o3 and o3.kills == 6 and o3.xp == 80)
    check("oferta sem numeros = nil", QM.parseOffer("Accept", mobs) == nil)
    local offers = {
        { id = "A", xp = 120, kills = 3, mob = "Slime" }, { id = "B", xp = 200, kills = 8, mob = "Slime" },
        { id = "C", xp = 300, kills = 2, mob = "Direwolf" }, { id = "D", xp = 100, kills = 5, mob = "Slime" },
    }
    local function ids(list) local t = {} for _, o in ipairs(list) do table.insert(t, o.id) end return table.concat(t) end
    check("ranking XP por abate = CABD", ids(QM.rankOffers(offers, "XpPerKill")) == "CABD", ids(QM.rankOffers(offers, "XpPerKill")))
    check("ranking mais XP = CBAD", ids(QM.rankOffers(offers, "MostXp")) == "CBAD")
    check("ranking menos abates = CADB", ids(QM.rankOffers(offers, "Fastest")) == "CADB")
    local near = ids(QM.rankOffers(offers, "Nearest", function(m) return m == "Slime" and 20 or 400 end))
    check("ranking mob mais perto: Slimes antes do Direwolf", string.sub(near, 4, 4) == "C", near)
    check("altura: sem dano desce 1,5", QM.adaptHeight(7, "nodamage", 3, 14) == 5.5)
    check("altura: dano sobe 2 e respeita o maximo", QM.adaptHeight(13, "hurt", 3, 14) == 14)
    check("altura: nao passa do minimo", QM.adaptHeight(3.5, "nodamage", 3, 14) == 3)
    -- servidor com cooldown 0,2 s que IGNORA cliques adiantados: o melhor intervalo e 0,24
    local samples = {}
    for _, iv in ipairs(AT.STEPS) do
        local eff = math.ceil(0.2 / iv - 1e-9) * iv
        table.insert(samples, { interval = iv, dps = 10 / eff })
        if AT.done(samples) then break end
    end
    check("calibracao para quando o dano para de subir", #samples <= 6, tostring(#samples))
    check("calibracao escolhe 0,24 s com cooldown 0,2", AT.choose(samples) == 0.24, tostring(AT.choose(samples)))
    local free = {}
    for _, iv in ipairs(AT.STEPS) do table.insert(free, { interval = iv, dps = 10 / iv }); if AT.done(free) then break end end
    check("sem limite no servidor: usa o mais rapido medido", AT.choose(free) == 0.08, tostring(AT.choose(free)))
    check("XP: ganho simples", QM.xpGain({ a = 100, b = 546 }, { a = 150, b = 546 }) == 50)
    check("XP: virada de nivel", QM.xpGain({ a = 500, b = 546 }, { a = 30, b = 600 }) == 76)
    local base = { questEnabled = true, boardReady = true, maxActive = 3, questMobs = { "Slime" }, questMobVisible = true,
        anyMobVisible = true }
    local function with(t) local o = table.clone(base) for k, v in pairs(t) do o[k] = v end return o end
    check("decide: 1 de 3 quests -> pega mais", QM.decide(with({ quests = { { cur = 0, max = 3 } } })) == "GET_QUEST")
    check("decide: quadro cheio -> farma", QM.decide(with({ quests = { { cur = 0, max = 3 } }, boardFull = true })) == "FARM_QUEST")
    check("decide: 3 de 3 -> farma", QM.decide(with({ quests = { { cur = 0, max = 3 }, { cur = 1, max = 8 }, { cur = 0, max = 2 } } })) == "FARM_QUEST")
    check("decide: uma das 3 completa -> entrega", QM.decide(with({ quests = { { cur = 3, max = 3 }, { cur = 1, max = 8 } } })) == "TURN_IN")
    check("decide v8: bau pronto -> abre antes de lutar", QM.decide(with({ chestReady = true, quests = { { cur = 0, max = 3 } } })) == "CLAIM")
    check("decide v8: vida baixa ainda vem antes do bau", QM.decide(with({ chestReady = true, lowHealth = true })) == "REST")
    check("decide v8: completa com quadro em espera -> nao fica parado", QM.decide(with({ quests = { { cur = 3, max = 3 } }, boardReady = false })) ~= "TURN_IN")
    -- v9: rank
    local ro = { { id = "f", tier = "F", xp = 900, kills = 1 }, { id = "b", tier = "B", xp = 10, kills = 5 },
        { id = "s", tier = "S", xp = 50, kills = 9 }, { id = "a", tier = "A", xp = 20, kills = 2 }, { id = "u", xp = 5, kills = 5 } }
    local okR, fb = QM.filterRanks(ro, "B", false)
    check("rank: filtro B+ tira o F e deixa quem nao tem rank", #okR == 4 and not fb, tostring(#okR))
    local onlyF = { { id = "f", tier = "F" } }
    local none, fb2 = QM.filterRanks(onlyF, "B", false)
    check("rank: so F no quadro e sem permissao -> nenhuma", #none == 0 and not fb2)
    local some, fb3 = QM.filterRanks(onlyF, "B", true)
    check("rank: so F e 'aceitar menor' ligado -> pega o F", #some == 1 and fb3)
    check("rank: ordem S > A > B > sem rank, mesmo com XP pior", ids(QM.rankOffers(okR, "XpPerKill", nil, true)) == "sabu",
        ids(QM.rankOffers(okR, "XpPerKill", nil, true)))
    check("rank: lido na tela ('Rank S', '[A]', 'B-Rank')",
        (QM.parseOffer("Wolf Hunt Rank S Defeat 2", mobs) or {}).tier == "S"
        and (QM.parseOffer("[A] Slime Purge 0/8", mobs) or {}).tier == "A"
        and (QM.parseOffer("B-Rank Slime x3", mobs) or {}).tier == "B")
    local V = QM.attackVerdict
    check("veredito: jogo nao enviou o golpe", string.find(V({ calls = 10, sent = 0, queries = 0, found = 0, hits = 0, dmg = 0,
        watching = true, hookOn = true }), "nao enviou", 1, true) ~= nil)
    check("veredito: caixa nao achou o mob", string.find(V({ calls = 10, sent = 10, queries = 10, found = 0, hits = 0, dmg = 0,
        watching = true, hookOn = true }), "nao achou", 1, true) ~= nil)
    check("veredito: servidor recusou", string.find(V({ calls = 10, sent = 10, queries = 10, found = 10, hits = 10, dmg = 0,
        watching = true, hookOn = true }), "recusou", 1, true) ~= nil)
    check("veredito: batendo", string.find(V({ calls = 10, sent = 10, queries = 10, found = 10, hits = 10, dmg = 4,
        watching = true, hookOn = true }), "batendo", 1, true) ~= nil)
    local TL = H._test.travelLimit
    check("viagem: limite minimo de 20 s", TL(10, 70) == 20, tostring(TL(10, 70)))
    check("viagem longa: 1400 st a 70 st/s -> 42 s (antes cortava em 30)", math.abs(TL(1400, 70) - 42) < 0.01, tostring(TL(1400, 70)))
end

-- 1) GUI: todos os sliders/seletores com valor padrao valido
local badSliders = {}
for _, s in ipairs(T.registry.sliders) do
    local v = s.get()
    if type(v) ~= "number" or v < s.min - 1e-9 or v > s.max + 1e-9 then table.insert(badSliders, s.label .. "=" .. tostring(v)) end
end
check(("%d sliders com padrao dentro do limite"):format(#T.registry.sliders), #badSliders == 0, table.concat(badSliders, "; "))
local badDrop = {}
for _, d in ipairs(T.registry.dropdowns) do
    if not table.find(d.options, d.get()) then table.insert(badDrop, d.label .. "=" .. tostring(d.get())) end
end
check(("%d seletores com valor valido"):format(#T.registry.dropdowns), #badDrop == 0, table.concat(badDrop, "; "))
check(("%d interruptores, %d campos, %d atalhos criados"):format(#T.registry.toggles, #T.registry.inputs, #T.registry.keybinds),
    #T.registry.toggles >= 15 and #T.registry.keybinds == 4)

-- 2) Minimizar vira bolinha; tocar na bolinha reabre; arrastar a bolinha nao reabre
press(T.minBtn)
check("minimizar esconde a janela e mostra a bolinha", T.window.Visible == false and T.bubble.Visible == true)
local p0 = T.bubble.Position
T.bubble.InputBegan:Fire(inputObj("MouseButton1", 100, 100))
UIS.InputChanged:Fire(inputObj("MouseMovement", 160, 130))
UIS.InputEnded:Fire(inputObj("MouseButton1", 160, 130))
runSim(0.1)
check("arrastar a bolinha move e continua minimizado", math.abs(T.bubble.Position.X.Offset - (p0.X.Offset + 60 / CONFIG.UI.Scale)) < 0.01 and T.window.Visible == false)
T.bubble.InputBegan:Fire(inputObj("Touch", 160, 130))
UIS.InputEnded:Fire(inputObj("Touch", 161, 131))
runSim(0.1)
check("tocar na bolinha reabre o hub", T.window.Visible == true and T.bubble.Visible == false)

-- 3) Interruptor, seletor, slider e atalho
local t1
for _, t in ipairs(T.registry.toggles) do if t.label == "Pegar drops" then t1 = t end end
local before = CONFIG.Loot.Enabled
press(t1.button)
check("interruptor muda a config", CONFIG.Loot.Enabled == not before)
press(t1.button)
local dMove
for _, d in ipairs(T.registry.dropdowns) do if d.label == "Como ir" then dMove = d end end
press(dMove.button)
check("seletor troca Voar -> Teleporte", CONFIG.Farm.MoveMode == "Teleport")
press(dMove.button)
check("seletor troca Teleporte -> Andar", CONFIG.Farm.MoveMode == "Walk")
press(dMove.button)
check("seletor volta para Voar", CONFIG.Farm.MoveMode == "Fly")
local sFly
for _, s in ipairs(T.registry.sliders) do if s.label == "Velocidade do voo" then sFly = s end end
sFly.bar.InputBegan:Fire(inputObj("MouseButton1", 50, 0))
UIS.InputEnded:Fire(inputObj("MouseButton1", 50, 0))
runSim(0.1)
check("slider no meio da barra = valor do meio", CONFIG.Farm.FlySpeed == 83, tostring(CONFIG.Farm.FlySpeed))
sFly.set(70)
local kb = T.registry.keybinds[1]
press(kb.button)
UIS.InputBegan:Fire(inputObj("Keyboard", 0, 0, Enum.KeyCode.F8), false)
runSim(0.1)
check("atalho captura nova tecla", CONFIG.Keys.Toggle == "F8", tostring(CONFIG.Keys.Toggle))
UIS.InputBegan:Fire(inputObj("Keyboard", 0, 0, Enum.KeyCode.F8), false)
runSim(0.1)
check("nova tecla liga o farm", State.farming == true)
UIS.InputBegan:Fire(inputObj("Keyboard", 0, 0, Enum.KeyCode.F8), false)
runSim(0.1)
check("nova tecla desliga o farm", State.farming == false)
T.uiTick()

-- 4) Perfis: salvar, mudar, carregar (as tabelas da UI continuam as mesmas)
local farmTable, delayTable = CONFIG.Farm, CONFIG.Farm.AttackDelay
CONFIG.Profile = "teste"
CONFIG.Farm.FlySpeed = 99
local saveOk = SIM.files == nil
for _, inp in ipairs(T.registry.inputs) do
    if inp.label == "Nome do perfil" then inp.set("teste") end
end
-- botao "Salvar como este nome"
local function findButton(textStart)
    for _, page in pairs(T.tabs) do
        for _, d in ipairs(page:GetDescendants()) do
            if d.ClassName == "TextButton" and string.sub(d.Text, 1, #textStart) == textStart then return d end
        end
    end
end
press(findButton("Salvar como este nome"))
check("perfil salvo em arquivo", SIM.files["AscendiaHub/profiles/teste.json"] ~= nil)
CONFIG.Farm.FlySpeed = 40
press(findButton("Carregar este nome"))
check("carregar perfil restaura valores", CONFIG.Farm.FlySpeed == 99, tostring(CONFIG.Farm.FlySpeed))
check("carregar perfil mantem as tabelas ligadas a UI", CONFIG.Farm == farmTable and CONFIG.Farm.AttackDelay == delayTable)
CONFIG.Farm.FlySpeed = 70
local _ = saveOk
-- perfil salvo pela v4: carrega, mantem gravacoes e troca o voo para "em cima do mob"
SIM.files["AscendiaHub/profiles/velho.json"] = service("HttpService"):JSONEncode({ Version = 4,
    Farm = { FlyHeight = 0, FlyDistance = 4, FlySpeed = 88 }, Bindings = { Attack = { path = { "x" }, method = "FireServer", n = 0, args = {} } } })
for _, inp in ipairs(T.registry.inputs) do if inp.label == "Nome do perfil" then inp.set("velho") end end
press(findButton("Carregar este nome"))
check("perfil da v4 migra: mantem gravacao e velocidade, voo vai para cima (6 st)",
    CONFIG.Farm.FlyHeight == 6 and CONFIG.Farm.FlyDistance == 0 and CONFIG.Farm.FlySpeed == 88 and CONFIG.Bindings.Attack ~= nil,
    ("altura=%s dist=%s vel=%s"):format(tostring(CONFIG.Farm.FlyHeight), tostring(CONFIG.Farm.FlyDistance), tostring(CONFIG.Farm.FlySpeed)))
CONFIG.Bindings.Attack = nil
CONFIG.Farm.FlySpeed = 70
for _, inp in ipairs(T.registry.inputs) do if inp.label == "Nome do perfil" then inp.set("teste") end end
CONFIG.Profile = "teste"

-- 5) Ciclo completo pelo caminho da TELA (sem os sistemas do jogo): quest -> mobs da quest -> entregar
CONFIG.Native.Enabled = false
-- caminho da tela: entrega uma quest por vez (o contador de XP da tela perde subidas de varios niveis num passo so)
CONFIG.Quest.FinishAllFirst = false
CONFIG.Farm.Position = "Above" -- mundo da tela: o botao Attack alcanca 8 st em qualquer direcao
CONFIG.Human.BreakEveryMin, CONFIG.Human.BreakEveryMax = 99999, 99999
CONFIG.Human.MicroPause.chance = 0
CONFIG.Farm.AutoLearnAttack = false
T.setFarming(true)
SIM.trace = {}
for _ = 1, 48 do
    for _ = 1, 10 do runSim(0.5); SIM.maxActive = math.max(SIM.maxActive or 0, #WORLD.active) end
    local mobsAlive = 0
    for _ in pairs(WORLD.mobs) do mobsAlive += 1 end
    table.insert(SIM.trace, ("t=%.0f acao=%s status=%s quest=%s kills=%d pos=%.0f,%.0f mobs=%d"):format(SIM.time,
        tostring(State.action), State.status, tostring(State.questText),
        WORLD.kills, root.Position.X, root.Position.Z, mobsAlive))
end
T.setFarming(false)
runSim(1)
check("arma equipada sozinha (Tool foi para o personagem)", spear.Parent == char)
check("ataque usado: botao Attack do jogo", string.sub(State.attackUsed, 1, 6) == "Button", State.attackUsed)
check(("mobs mortos pelo hub no mundo simulado: %d"):format(WORLD.kills), WORLD.kills >= 9)
check(("quests entregues no mundo simulado: %d"):format(WORLD.completed), WORLD.completed >= 2,
    ("quest=%s, prompts=%s, longe=%s"):format(WORLD.quest and (WORLD.quest.cur .. "/" .. WORLD.quest.max) or "nil",
    tostring(SIM.promptsFired), tostring(SIM.promptTooFar)))
-- o golpe do mundo acerta o mob mais perto; as vezes e um vizinho do alvo, que o hub nao conta como seu
check("contador de abates do hub bate com o mundo (ate 2 de diferenca)", State.kills <= WORLD.kills and State.kills >= WORLD.kills - 2,
    State.kills .. " vs " .. WORLD.kills)
check("primeira visita aceitou as 3 de mais XP (C 300, B 200, A 120) e nunca a pior (D)",
    table.concat(WORLD.acceptLog, "", 1, math.min(3, #WORLD.acceptLog)) == "CBA", table.concat(WORLD.acceptLog, ","))
local maxActiveSeen = State.maxActiveSeen or 0
check("chegou a 3 quests ativas ao mesmo tempo", (SIM.maxActive or 0) == 3, tostring(SIM.maxActive))
check("nunca tentou aceitar alem do limite do quadro", (SIM.acceptRefused or 0) == 0, tostring(SIM.acceptRefused))
check(("matou mobs das duas quests (Slime %d, Direwolf %d)"):format(WORLD.killsByKind.Slime or 0, WORLD.killsByKind.Direwolf or 0),
    (WORLD.killsByKind.Slime or 0) >= 5 and (WORLD.killsByKind.Direwolf or 0) >= 2)
check(("voando em cima: dano levado %.0f (mob bate a 4 st de altura)"):format(SIM.damageTaken), SIM.damageTaken < 25)
check(("velocidade medida: %s s (servidor aceita 1 golpe a cada 0,2 s)"):format(tostring(CONFIG.Farm.CalibratedInterval)),
    CONFIG.Farm.CalibratedInterval ~= nil and CONFIG.Farm.CalibratedInterval >= 0.2 and CONFIG.Farm.CalibratedInterval <= 0.3)
check(("XP/h: hub contou %d de %d de XP"):format(State.xpGained or 0, WORLD.xpTotal),
    (State.xpGained or 0) > 0 and math.abs((State.xpGained or 0) - WORLD.xpTotal) <= 330)
check("nao bateu no mob disputado por outro jogador", WORLD.contestedHits == 0, tostring(WORLD.contestedHits))
local _ = maxActiveSeen
if (WORLD.killsByKind.Direwolf or 0) < 2 then for _, l in ipairs(SIM.trace) do realPrint("  trace5: " .. l) end end

-- 5b) Vida baixa: para de lutar e espera regenerar
T.setFarming(true)
runSim(2)
SIM.freezeWorld = true -- sem regenerar enquanto mede
hum.Health = 20
local restAt
for i = 1, 30 do runSim(0.5); if State.action == "REST" then restAt = i * 0.5 break end end
check(("vida baixa -> acao REST (em %s s; termina o clique no quadro se estiver nele)"):format(tostring(restAt)),
    State.action == "REST", tostring(State.action))
SIM.freezeWorld = false
hum.Health = 95
runSim(4)
check("vida recuperada -> volta a farmar", State.action ~= "REST", tostring(State.action))

-- 5c) Botao Attack para de funcionar: o hub percebe a falta de dano e troca de metodo
SIM.buttonBroken = true
SIM.toolActivations = 0
runSim(30)
local buttonFailedLogged = false
for _, w in ipairs(SIM.logs) do if string.find(w, "Ataque por Button nao tirou vida", 1, true) then buttonFailedLogged = true end end
check("sem dano pelo botao -> marca Button como falho", buttonFailedLogged)
check("troca para outro metodo (clique M1 ou Tool)", (SIM.toolActivations or 0) > 0 or (State.atkStats.Click and State.atkStats.Click.sent > 0),
    tostring(SIM.toolActivations))
SIM.buttonBroken = false
T.setFarming(false)
table.clear(State.attackFailed) -- o botao voltou a funcionar (como o botao 'Resetar metodos' da aba Combate)
runSim(1)

-- 5d) Lado do mob, sem altura: leva dano (prova que o mundo bate e que a altura e que protege)
CONFIG.Farm.SideFallback = false -- 5d-5f testam so a altura
CONFIG.Quest.OnlyQuestMobs = false -- testes de luta/altura: qualquer mob serve (o filtro de quest tem o teste 13)
for k in pairs(State.heightFor) do State.heightFor[k] = nil end
CONFIG.Farm.FlyHeight, CONFIG.Farm.FlyDistance, CONFIG.Farm.AdaptiveHeight, CONFIG.Farm.FlyHeightMin = 0, 3, false, 0
hum.Health = 100
SIM.damageTaken = 0
SIM.dmgPerHit = 2 -- lutas longas (15 golpes por mob) para medir o dano recebido
T.setFarming(true)
runSim(30)
T.setFarming(false)
check(("controle: no chao ao lado do mob levou %.0f de dano"):format(SIM.damageTaken), SIM.damageTaken > 30)
-- 5e) Altura automatica: comeca no chao, leva dano e sobe sozinha
CONFIG.Farm.AdaptiveHeight = true
for k in pairs(State.heightFor) do State.heightFor[k] = nil end
for k in pairs(State.sideFor) do State.sideFor[k] = nil end
hum.Health = 100
T.setFarming(true)
runSim(30)
SIM.damageTaken = 0
runSim(30)
T.setFarming(false)
check(("altura automatica subiu: Slime %.1f st"):format(State.heightFor.Slime or -1), (State.heightFor.Slime or 0) >= 4)
check(("depois de subir quase nao leva dano: %.0f"):format(SIM.damageTaken), SIM.damageTaken < 20)
-- 5f) Alto demais (14 st, fora do alcance do golpe de 8): desce sozinho ate acertar
for k in pairs(State.heightFor) do State.heightFor[k] = nil end
for k in pairs(State.sideFor) do State.sideFor[k] = nil end
CONFIG.Farm.FlyHeight, CONFIG.Farm.FlyDistance, CONFIG.Farm.FlyHeightMin = 14, 0, 3
SIM.dmgPerHit = 10
hum.Health = 100
local k0 = WORLD.kills
T.setFarming(true)
runSim(60)
T.setFarming(false)
-- so mobs da quest (v11): pode ter descido no Slime ou no Direwolf, conforme as quests ativas
local hf = State.heightFor.Slime or State.heightFor.Direwolf
check(("alto demais desce e volta a matar: %d abates, altura %.1f st"):format(WORLD.kills - k0, hf or -1),
    WORLD.kills - k0 >= 3 and (hf or 99) <= 8)
CONFIG.Farm.FlyHeight = 7
runSim(1)

-- 5g) Parar depois de X minutos
CONFIG.Safety.StopAfterMin = 1
hum.Health = 100
T.setFarming(true)
runSim(59)
check("ainda farmando antes de 1 minuto", State.farming == true)
runSim(21)
check("para sozinho depois de 1 minuto", State.farming == false and string.find(State.status, "min", 1, true) ~= nil, State.status)
CONFIG.Safety.StopAfterMin = 0

-- 5h) Protecao contra mortes: 1 morte com limite 1 para o farm
CONFIG.Safety.MaxDeaths = 1
T.setFarming(true)
runSim(2)
hum.Health = 0
runSim(1)
check("morrer demais para o farm", State.farming == false and string.find(State.status, "morreu", 1, true) ~= nil, State.status)
hum.Health = 100
CONFIG.Safety.MaxDeaths = 3
runSim(1)

-- 5i) Modo leve desliga e religa o 3D
local leve
for _, t in ipairs(T.registry.toggles) do if t.label == "Modo leve" then leve = t end end
press(leve.button)
check("modo leve desliga o render 3D", SIM.render3d == false, tostring(SIM.render3d))
press(leve.button)
check("modo leve desligado religa o 3D", SIM.render3d == true, tostring(SIM.render3d))

CONFIG.Farm.SideFallback = true

CONFIG.Farm.Position = "Auto"
CONFIG.Quest.OnlyQuestMobs = true
-- 7) Ciclo completo pelos SISTEMAS DO JOGO (WeaponController.Use + quests por pedido "Take")
CONFIG.Quest.FinishAllFirst = true
local N = T.Native
check("achou os modulos do jogo: " .. N.status, N.ok and N.questsOk, N.status)
check("gancho do golpe instalado", N.hooked ~= nil)
CONFIG.Native.Enabled = true
CONFIG.Farm.FlyHeight, CONFIG.Farm.FlyDistance, CONFIG.Farm.FlyHeightMin, CONFIG.Farm.AdaptiveHeight = 6, 0, 3, true
CONFIG.Farm.SkipContested = true
for k in pairs(State.heightFor) do State.heightFor[k] = nil end
for k in pairs(State.sideFor) do State.sideFor[k] = nil end
table.clear(State.attackFailed)
SIM.dmgPerHit, SIM.damageTaken, SIM.nativeHits, SIM.nativeMiss = 10, 0, 0, 0
hum.Health = 100
local k0, xp0 = WORLD.kills, WORLD.xpTotal
local done0 = State.questsDone or 0
T.setFarming(true)
SIM.trace = {}
for _ = 1, 48 do
    for _ = 1, 10 do runSim(0.5); SIM.maxNativeActive = math.max(SIM.maxNativeActive, WORLD.nativeActiveCount()) end
    table.insert(SIM.trace, ("t=%.0f acao=%s status=%s quests=%s kills=%d pos=%.0f,%.0f,%.0f atk=%s"):format(SIM.time,
        tostring(State.action), State.status, tostring(State.questText), WORLD.kills, root.Position.X, root.Position.Y,
        root.Position.Z, State.attackUsed))
end
T.setFarming(false)
runSim(1)
check("ataque pelo sistema do jogo (WeaponController.Use)", State.attackUsed == "Jogo", State.attackUsed)
check("sacou a arma pelo jogo antes de bater", (SIM.nativeEquips or 0) >= 1)
check(("acertos de cima pelo jogo: %d (erros %d)"):format(SIM.nativeHits, SIM.nativeMiss), SIM.nativeHits >= 30)
check(("mobs mortos (jogo): %d"):format(WORLD.kills - k0), WORLD.kills - k0 >= 12)
check("XP acima de tudo: pegou Wolf (300), Purge (200), Splatter (120)",
    table.concat(WORLD.nativeTakeLog, ",", 1, math.min(3, #WORLD.nativeTakeLog)) == "WolfTrouble,SlimePurge,SlimeSplatter",
    table.concat(WORLD.nativeTakeLog, ","))
local badTake = false
for _, id in ipairs(WORLD.nativeTakeLog) do if id == "EliteHunt" or id == "GatherHerbs" then badTake = true end end
check("nunca pegou quest de nivel alto nem de coletar", not badTake)
local tookF = false
for _, id in ipairs(WORLD.nativeTakeLog) do if id == "SlimeChores" then tookF = true end end
check("rank: com minimo B nunca pegou a quest rank F", not tookF, table.concat(WORLD.nativeTakeLog, ","))
check(("diagnostico conta golpes enviados (%d) e acertos (%d)"):format(N.counts.sent or 0, N.counts.hitsent or 0),
    (N.counts.sent or 0) > 0 and (N.counts.hitsent or 0) > 0 and N.reqHooked ~= nil)
check("chegou a 3 quests do jogo ao mesmo tempo", SIM.maxNativeActive == 3, tostring(SIM.maxNativeActive))
check(("quests completas pelo jogo: %d (hub contou %d)"):format(WORLD.nativeCompleted, (State.questsDone or 0) - done0),
    WORLD.nativeCompleted >= 4 and (State.questsDone or 0) - done0 >= WORLD.nativeCompleted - 2) -- as do ultimo segundo, com o farm ja parado, nao sao lidas
check(("pedidos recusados pelo quadro: %d"):format(SIM.nativeRefused), SIM.nativeRefused == 0, tostring(SIM.lastRefusal))
check(("em cima, de pe: dano levado %.0f"):format(SIM.damageTaken), SIM.damageTaken < 25)
check("com o gancho nao precisou bater de lado", State.sideFor.Slime == nil)
check(("XP ganho no ciclo: %d"):format(WORLD.xpTotal - xp0), WORLD.xpTotal - xp0 > 0)
check(("terminar todas: nunca pegou quest nova com outra pela metade (%d vezes)"):format(SIM.finishAllViolations),
    SIM.finishAllViolations == 0, tostring(SIM.lastViolation))
check(("terminar todas: mesmo assim voltou e pegou de novo (%d pedidos Take)"):format(#WORLD.nativeTakeLog), #WORLD.nativeTakeLog >= 6)

-- 7b) Sem o gancho (golpe so na caixa da frente): de cima erra, o hub cai para o lado (v4) e volta a acertar
CONFIG.Native.ReachHook = false
for k in pairs(State.heightFor) do State.heightFor[k] = nil end
for k in pairs(State.sideFor) do State.sideFor[k] = nil end
local h0 = SIM.nativeHits
hum.Health = 100
T.setFarming(true)
runSim(60)
T.setFarming(false)
runSim(1)
check(("sem gancho: bate de lado e acertou %d vezes"):format(SIM.nativeHits - h0),
    (T.Fly.side or State.sideFor.Slime ~= nil or State.sideFor.Direwolf ~= nil) and SIM.nativeHits - h0 >= 6)
check("sem gancho: nao marcou o ataque do jogo como quebrado", State.attackFailed.Native == nil)
CONFIG.Native.ReachHook = true

-- 9) v8: quest completa FICA na lista e o bau so aparece fora de combate (como no video da v7)
SIM.chestMode = true
for k in pairs(State.heightFor) do State.heightFor[k] = nil end
for k in pairs(State.sideFor) do State.sideFor[k] = nil end
table.clear(State.attackFailed)
hum.Health = 100
local takes9, done9, kills9, open9 = #WORLD.nativeTakeLog, WORLD.nativeCompleted, WORLD.kills, SIM.chestsOpened
local qd9 = State.questsDone or 0
local doneSince, maxWait = {}, 0
local nativeActive = LocalPlayer:FindFirstChild("Data"):FindFirstChild("Quests"):FindFirstChild("Active")
T.setFarming(true)
SIM.trace = {}
for _ = 1, 60 do
    for _ = 1, 8 do
        runSim(0.5)
        for _, v in ipairs(nativeActive:GetChildren()) do
            local need = ({ WolfTrouble = 2, SlimeSplatter = 3, SlimePurge = 8, SlimeChores = 5 })[v.Name] or 1
            if v.Value >= need then
                doneSince[v] = doneSince[v] or SIM.time
                maxWait = math.max(maxWait, SIM.time - doneSince[v])
            end
        end
    end
    table.insert(SIM.trace, ("t=%.0f acao=%s status=%s quests=%s pos=%.0f,%.0f,%.0f baus=%d"):format(SIM.time,
        tostring(State.action), State.status, tostring(State.questText), root.Position.X, root.Position.Y, root.Position.Z,
        SIM.chestsOpened) .. " recusa=" .. tostring(SIM.lastChestRefusal) .. " erro=" .. tostring(State.lastChestError))
end
T.setFarming(false)
runSim(1)
check(("bau: abriu %d baus de quest"):format(SIM.chestsOpened - open9), SIM.chestsOpened - open9 >= 4,
    tostring(SIM.lastChestRefusal))
check(("bau: quests entregues pelo bau %d (hub contou %d)"):format(WORLD.nativeCompleted - done9, (State.questsDone or 0) - qd9),
    WORLD.nativeCompleted - done9 >= 4 and (State.questsDone or 0) - qd9 >= WORLD.nativeCompleted - done9 - 1)
check(("bau: voltou ao quadro e pegou %d quests novas"):format(#WORLD.nativeTakeLog - takes9), #WORLD.nativeTakeLog - takes9 >= 4)
check(("bau: quest completa esperou no maximo %.0f s"):format(maxWait), maxWait < 50)
if maxWait >= 50 then for _, l in ipairs(SIM.trace) do realPrint("  trace9: " .. l) end end
check("bau: nunca pediu o bau de outro jogador", SIM.foreignChestRequests == 0)
check(("bau: continuou matando (%d)"):format(WORLD.kills - kills9), WORLD.kills - kills9 >= 10)

-- 9b) O bau nunca aparece: nao trava; marca a quest, avisa e volta a farmar
SIM.chestNever = true
local kills9b = WORLD.kills
local warned = #SIM.logs
hum.Health = 100
T.setFarming(true)
runSim(150)
T.setFarming(false)
runSim(1)
local stuckN = 0
for _, t in pairs(State.doneStuck) do if t > os.clock() then stuckN += 1 end end
local saidIt = false
for i = warned + 1, #SIM.logs do if string.find(SIM.logs[i], "sem bau", 1, true) then saidIt = true end end
check(("sem bau: marcou %d quest(s) completas para tentar depois"):format(stuckN), stuckN >= 1)
check("sem bau: avisou na tela", saidIt)
check(("sem bau: seguiu farmando (%d abates)"):format(WORLD.kills - kills9b), WORLD.kills - kills9b >= 5)
SIM.chestNever = false
table.clear(State.doneStuck)
local open9b = SIM.chestsOpened
T.setFarming(true)
runSim(90)
T.setFarming(false)
runSim(1)
check(("sem bau: com o bau de volta, abriu %d"):format(SIM.chestsOpened - open9b), SIM.chestsOpened - open9b >= 1)

-- 9c) Quadro vazio: mostra quando renova e volta a pegar quando renovar
for _, v in ipairs(nativeActive:GetChildren()) do v:Destroy() end
SIM.noOffers = true
State.boardFull = false
State.nextBoardVisit = 0
T.setFarming(true)
runSim(12)
local emptyStatus = tostring(State.status) .. " | " .. tostring(State.boardRefreshText)
check("quadro vazio: diz em quanto tempo renova", string.find(emptyStatus, "renova em", 1, true) ~= nil, emptyStatus)
local takes9c = #WORLD.nativeTakeLog
SIM.noOffers = false
runSim(75)
T.setFarming(false)
runSim(1)
check(("quadro renovou: pegou %d quests"):format(#WORLD.nativeTakeLog - takes9c), #WORLD.nativeTakeLog - takes9c >= 1)
SIM.chestMode = false
for _, v in ipairs(nativeActive:GetChildren()) do v:Destroy() end -- sem o modo bau, quests completas do modo bau nunca sairiam
table.clear(State.doneStuck)

-- 9c2) Chegar perto de verdade: o raio vale para o destino (antes parava ate 2x mais longe -> "Too far")
do
    local dest = root.Position + Vector3.new(120, 0, 40)
    local okArr, doneArr = nil, false
    task.spawn(function() okArr = T.goNear(dest, 8, function() return true end); doneArr = true end)
    runSim(15)
    local dArr = (root.Position - dest).Magnitude
    T.Fly.active = false
    runSim(0.2)
    check(("chegada: parou a %.1f st do destino (limite 8)"):format(dArr), doneArr and okArr and dArr <= 8.5)
end

-- 9d) Preso (servidor puxa de volta): sobe, tenta de novo e desiste sem travar
-- (v14: cada tentativa passa por cima e ganha +30 s de viagem; desistir em ate ~50 s continua sem travar)
local stuck0 = State.stuckCount or 0
local result, finished = nil, false
SIM.pinPos = root.Position
local tStuck = SIM.time
local tookStuck
task.spawn(function()
    result = T.goNear(root.Position + Vector3.new(400, 0, 0), 3, function() return true end)
    finished = true
    tookStuck = SIM.time - tStuck
end)
runSim(60)
SIM.pinPos = nil
T.Fly.active = false
runSim(0.5)
check(("preso: subiu e tentou de novo %d vezes e desistiu em %.0f s (limite da viagem)"):format(
    (State.stuckCount or 0) - stuck0, tookStuck or -1),
    finished and result == false and (State.stuckCount or 0) - stuck0 >= 2 and tookStuck <= 55)

-- 9e) Morte: solta o voo, espera, e volta a farmar quando a vida volta
CONFIG.Safety.MaxDeaths = 0
hum.Health = 100
T.setFarming(true)
runSim(5)
hum.Health = 0
runSim(3)
check("morte: status de espera e voo solto", string.find(State.status, "Morreu", 1, true) ~= nil and not T.Fly.active,
    State.status)
hum.Health = 100
local k9e = WORLD.kills
runSim(60)
check(("morte: voltou a farmar (%d abates)"):format(WORLD.kills - k9e), WORLD.kills - k9e >= 2)
T.setFarming(false)
runSim(1)
CONFIG.Safety.MaxDeaths = 3

-- 9f) Anti-travamento: uma chamada que nunca volta trava o loop; o vigia reinicia sozinho
CONFIG.Safety.Watchdog = 30
local realChests = T.Native.chests
local frozeOnce = false
T.Native.chests = function()
    -- trava so a thread do farm (a interface tambem le os baus)
    if not frozeOnce and coroutine.running() == State.farmThread then frozeOnce = true; while true do task.wait(1) end end
    return realChests()
end
local r0, k9f = State.loopRestarts, WORLD.kills
hum.Health = 100
T.setFarming(true)
runSim(80)
T.setFarming(false)
runSim(1)
T.Native.chests = realChests
check(("anti-travamento: reiniciou o loop %d vez(es)"):format(State.loopRestarts - r0), frozeOnce and State.loopRestarts - r0 == 1)
check(("anti-travamento: voltou a farmar (%d abates)"):format(WORLD.kills - k9f), WORLD.kills - k9f >= 2)
CONFIG.Safety.Watchdog = 120

-- 10) v9: rank, posicao embaixo, ataque do jogo nunca desligado para sempre, mob invulneravel
do
    -- so S pedido: a unica S pede nivel 50 -> nao pega nada e explica; com "aceitar menor" pega as outras
    CONFIG.Quest.MinRank, CONFIG.Quest.AllowLowerRanks = "S", false
    for _, v in ipairs(nativeActive:GetChildren()) do v:Destroy() end
    State.boardFull, State.nextBoardVisit = false, 0
    local t0 = #WORLD.nativeTakeLog
    hum.Health = 100
    T.setFarming(true)
    runSim(20)
    local st = tostring(State.rankStatus) .. " | " .. tostring(State.status)
    check("rank S sem quest S liberada: nao pega nada", #WORLD.nativeTakeLog == t0, table.concat(WORLD.nativeTakeLog, ",", t0 + 1))
    check("rank S: explica que a S pede nivel 50", string.find(st, "nivel 50", 1, true) ~= nil, st)
    CONFIG.Quest.AllowLowerRanks = true
    State.boardFull, State.nextBoardVisit = false, 0
    runSim(70)
    check(("aceitar rank menor ligado: pegou %d"):format(#WORLD.nativeTakeLog - t0), #WORLD.nativeTakeLog - t0 >= 1)
    T.setFarming(false)
    runSim(1)
    CONFIG.Quest.MinRank, CONFIG.Quest.AllowLowerRanks = "B", false

    CONFIG.Quest.OnlyQuestMobs = false -- daqui ate o teste 12: luta e movimento, qualquer mob serve
    -- posicao embaixo do mob: acerta pelo jogo e nao apanha
    CONFIG.Farm.Position = "Below"
    local h0, d0 = SIM.nativeHits, SIM.damageTaken
    hum.Health = 100
    T.setFarming(true)
    runSim(30)
    local below = T.Fly.below
    T.setFarming(false)
    runSim(1)
    check(("embaixo: acertou %d vezes, dano levado %.0f"):format(SIM.nativeHits - h0, SIM.damageTaken - d0),
        below and SIM.nativeHits - h0 >= 10 and SIM.damageTaken - d0 < 5)
    CONFIG.Farm.Position = "Auto"

    -- servidor recusa os acertos: o veredito diz isso, e o ataque do jogo volta depois de 60 s
    SIM.serverRejectsHits = true
    table.clear(State.attackFailed)
    hum.Health = 100
    T.setFarming(true)
    local verdict
    for _ = 1, 50 do
        runSim(0.5)
        local v = QM.attackVerdict(N.verdictInput())
        if string.find(v, "recusou", 1, true) then verdict = v end
    end
    check("veredito na tela quando o servidor recusa", verdict ~= nil, QM.attackVerdict(N.verdictInput()))
    local failedOnce = State.attackFailed.Native ~= nil
    SIM.serverRejectsHits = false
    runSim(75)
    T.setFarming(false)
    runSim(1)
    check("ataque do jogo pulado por um tempo e depois testado de novo", failedOnce and State.attackFailed.Native == nil
        and State.attackUsed == "Jogo", tostring(failedOnce) .. "/" .. tostring(State.attackUsed))

    -- mob invulneravel (acabou de nascer) nao e alvo
    local inv = 0
    local function shield()
        inv = 0
        for m in pairs(WORLD.mobs) do m:SetAttribute("IFramesUntil", workspace:GetServerTimeNow() + 1000); inv += 1 end
    end
    SIM.iframesAll = true
    shield()
    runSim(1)
    local u0 = N.counts.calls or 0
    hum.Health = 100
    T.setFarming(true)
    for _ = 1, 20 do shield(); runSim(0.5) end
    T.setFarming(false)
    runSim(1)
    check(("mobs invulneraveis (%d) nao viram alvo"):format(inv), (N.counts.calls or 0) == u0, tostring((N.counts.calls or 0) - u0))
    SIM.iframesAll = false
    for m in pairs(WORLD.mobs) do m:SetAttribute("IFramesUntil", nil) end
end

-- 11) Hub compacto: janela menor e cartoes que recolhem
check("hub compacto: janela 470x320", T.window.Size.X.Offset == 470 and T.window.Size.Y.Offset == 320)
do
    local title
    for _, page in pairs(T.tabs) do
        for _, f in ipairs(page:GetChildren()) do
            local t = f:FindFirstChild("CardTitle")
            if t and string.find(t.Text, "Floor", 1, true) then title = t end
        end
    end
    check("cartao 'Floor' comeca recolhido", title ~= nil and string.sub(title.Text, 1, 1) == "+", title and title.Text)
    if title then
        title.MouseButton1Click:Fire()
        runSim(0.1)
        check("tocar no titulo abre o cartao", string.sub(title.Text, 1, 1) == "-" and CONFIG.UI.Collapsed.Floor == false)
    end
end

-- 12) v10: atravessar paredes (noclip antes da fisica) e modo Teleporte
do
    -- noclip: o "Humanoid" do teste religa a colisao a cada quadro (como o Roblox); o hub tem que desligar no Stepped
    local legs = char:FindFirstChild("HumanoidRootPart")
    local collidedFrames = 0
    -- "fisica" entre o Stepped e o Heartbeat: conta quadros com colisao ligada
    SIM.physicsHook = function() if legs.CanCollide then collidedFrames += 1 end end
    -- depois de cada quadro o Humanoid religa a colisao (como no Roblox)
    local probe = service("RunService").Heartbeat:Connect(function() legs.CanCollide = true end)
    hum.Health = 100
    CONFIG.Farm.MoveMode, CONFIG.Move.Noclip = "Fly", true
    T.setFarming(true)
    runSim(3)
    local framesNoclip = collidedFrames
    T.setFarming(false)
    runSim(0.5)
    check(("noclip: colisao desligada em todos os quadros do farm (%d com colisao)"):format(framesNoclip), framesNoclip == 0)
    SIM.physicsHook = nil
    probe:Disconnect()
    legs.CanCollide = true

    -- teleporte em saltos: chega muito mais rapido que voando e nenhum salto passa do limite
    CONFIG.Farm.MoveMode, CONFIG.Move.TpStep, CONFIG.Move.TpDelay = "Teleport", 40, 0.15
    T.Fly.maxJump, T.Fly.tpJumps = 0, 0
    local dest = root.Position + Vector3.new(300, 0, 0)
    local okT, tDone, t0 = nil, nil, SIM.time
    task.spawn(function() okT = T.goNear(dest, 6, function() return true end); tDone = SIM.time - t0 end)
    runSim(6)
    T.Fly.active = false
    runSim(0.2)
    check(("teleporte em saltos: 300 st em %.1f s (voando levaria ~4,3 s), maior salto %.0f st"):format(tDone or -1,
        T.Fly.maxJump or 0), okT and tDone and tDone < 2.5 and (T.Fly.maxJump or 0) <= 40.01)
    -- teleporte direto
    CONFIG.Move.TpStep = 0
    dest = root.Position + Vector3.new(-250, 0, 60)
    okT, tDone, t0 = nil, nil, SIM.time
    task.spawn(function() okT = T.goNear(dest, 6, function() return true end); tDone = SIM.time - t0 end)
    runSim(3)
    T.Fly.active = false
    runSim(0.2)
    check(("teleporte direto: chegou em %.2f s"):format(tDone or -1), okT and tDone and tDone < 0.6)
    -- farm inteiro no modo teleporte
    CONFIG.Move.TpStep = 40
    local k12 = WORLD.kills
    hum.Health = 100
    T.setFarming(true)
    runSim(45)
    T.setFarming(false)
    runSim(1)
    check(("farm com teleporte: %d abates"):format(WORLD.kills - k12), WORLD.kills - k12 >= 4)
    CONFIG.Farm.MoveMode = "Fly"
end

-- 13) v11: so bate nos mobs que as quests ativas pedem
CONFIG.Quest.OnlyQuestMobs = true
do
    local base = { questEnabled = true, onlyQuest = true, boardReady = true, maxActive = 3, anyMobVisible = true,
        authoritative = true, occupied = 3, boardFull = true }
    local function with(t) local o = table.clone(base) for k, v in pairs(t) do o[k] = v end return o end
    check("so missao: mob da quest longe e outro mob perto -> nao bate no outro",
        QM.decide(with({ quests = { { cur = 0, max = 3 } }, questMobs = { "Slime" } })) == "SEARCH")
    check("so missao: todas completas -> nao farma outros", QM.decide(with({ quests = { { cur = 3, max = 3 } },
        questMobs = {}, boardReady = false })) == "SEARCH")
    check("so missao: sem quest e 'farmar sem missao' desligado -> espera", QM.decide(with({ quests = {}, boardFull = true })) == "SEARCH")
    check("so missao: sem quest e 'farmar sem missao' ligado -> farma", QM.decide(with({ quests = {}, farmNoQuest = true })) == "FARM_ANY")
    check("so missao desligado + bater em outros: comportamento antigo", QM.decide(with({ onlyQuest = false, farmOthers = true, quests = { { cur = 0, max = 3 } },
        questMobs = { "Slime" } })) == "FARM_ANY")

    -- mundo: Boars (nenhuma quest pede) colados nos Slimes; o hub nunca pode matar um Boar
    CONFIG.Native.Enabled, CONFIG.Native.ReachHook = true, true
    CONFIG.Farm.Position = "Auto"
    for _, v in ipairs(nativeActive:GetChildren()) do v:Destroy() end
    State.boardFull, State.nextBoardVisit = false, 0
    local boars = {}
    for i = 1, 3 do table.insert(boars, WORLD.spawnMob("Boar", Vector3.new(66 + i * 8, 3, 43))) end
    table.insert(boars, WORLD.spawnMob("Boar", Vector3.new(-30, 3, 18))) -- um perto do quadro
    local boarKills0, k13 = WORLD.killsByKind.Boar or 0, WORLD.kills
    hum.Health = 100
    T.setFarming(true)
    runSim(120)
    T.setFarming(false)
    runSim(1)
    check(("so missao: matou %d mobs da quest e %d Boars (nenhuma quest pede Boar)"):format(
        WORLD.kills - k13 - ((WORLD.killsByKind.Boar or 0) - boarKills0), (WORLD.killsByKind.Boar or 0) - boarKills0),
        (WORLD.killsByKind.Boar or 0) - boarKills0 == 0 and WORLD.kills - k13 >= 6)
    local boarHit = false
    for _, b in ipairs(boars) do
        local h = b:FindFirstChildOfClass("Humanoid")
        if b.Parent and h and h.Health < h.MaxHealth then boarHit = true end
    end
    check("so missao: nenhum Boar levou golpe", not boarHit)
    for _, b in ipairs(boars) do WORLD.mobs[b] = nil; b:Destroy() end
end

-- 14) v12: terminar todas as quests antes de voltar ao quadro + prioridade para a quest de boss
do
    local base = { questEnabled = true, onlyQuest = true, boardReady = true, maxActive = 3, authoritative = true,
        occupied = 3, finishAll = true, questMobs = { "Slime" }, questMobVisible = true }
    local function with(t) local o = table.clone(base) for k, v in pairs(t) do o[k] = v end return o end
    check("terminar todas: 1 completa e 2 andando -> continua lutando",
        QM.decide(with({ quests = { { cur = 3, max = 3 }, { cur = 1, max = 5 }, { cur = 0, max = 2 } } })) == "FARM_QUEST")
    check("terminar todas: todas completas -> vai entregar",
        QM.decide(with({ quests = { { cur = 3, max = 3 }, { cur = 5, max = 5 } }, questMobs = {} })) == "TURN_IN")
    check("terminar todas: quests paradas ha muito tempo -> entrega as completas",
        QM.decide(with({ quests = { { cur = 3, max = 3 }, { cur = 1, max = 5 } }, stalled = true })) == "TURN_IN")
    check("terminar todas: vaga livre com quest andando -> nao volta para pegar mais",
        QM.decide(with({ occupied = 2, quests = { { cur = 1, max = 5 }, { cur = 0, max = 2 } } })) == "FARM_QUEST")
    check("terminar todas: logo depois de pegar (nenhum abate) -> completa as vagas",
        QM.decide(with({ occupied = 2, quests = { { cur = 0, max = 5 }, { cur = 0, max = 2 } } })) == "GET_QUEST")
    check("terminar todas desligado: entrega a completa na hora (antigo)",
        QM.decide(with({ finishAll = false, quests = { { cur = 3, max = 3 }, { cur = 1, max = 5 } } })) == "TURN_IN")
    check("boss: quest de boss disponivel passa na frente da luta",
        QM.decide(with({ bossAvailable = true, quests = { { cur = 1, max = 5 } } })) == "GET_QUEST")
    check("boss: quadro em espera -> segue lutando",
        QM.decide(with({ bossAvailable = true, boardReady = false, quests = { { cur = 1, max = 5 } } })) == "FARM_QUEST")
    local drop = QM.pickAbandon({ { id = "a", cur = 3, max = 3, tier = "S" }, { id = "b", cur = 4, max = 8, tier = "B" },
        { id = "c", cur = 1, max = 2, tier = "A" }, { id = "d", cur = 0, max = 1, mob = "Bramble", boss = true } }, "Bramble")
    check("boss: larga a de menor valor (nunca a completa nem a do proprio boss)", drop and drop.id == "b", drop and drop.id)
    check("boss: nada para largar quando todas estao completas",
        QM.pickAbandon({ { id = "a", cur = 3, max = 3 }, { id = "b", cur = 8, max = 8 } }, "X") == nil)
    local ro = QM.rankOffers({ { tier = "S", xp = 999, kills = 1 }, { tier = "BOSS", boss = true, xp = 1, kills = 9 } }, "XpPerKill", nil, true)
    check("boss: oferta de boss vem antes ate da rank S", ro[1].boss == true)

    -- mundo: miniboss "Bramble" (Data.Mobs diz miniboss), quest so em MinibossOffers, nivel 40 (o jogo ignora p/ boss)
    CONFIG.Native.Enabled, CONFIG.Native.ReachHook = true, true
    CONFIG.Quest.FinishAllFirst, CONFIG.Quest.BossPriority, CONFIG.Quest.BossMakeRoom, CONFIG.Quest.BossOnlyWhenUp = true, true, true, true
    for _, v in ipairs(nativeActive:GetChildren()) do v:Destroy() end
    State.boardFull, State.nextBoardVisit = false, 0
    -- quadro renovado: o que foi pego nesta janela nos testes anteriores volta a aparecer
    for _, v in ipairs(nativeActive.Parent:FindFirstChild("Taken"):GetChildren()) do v:Destroy() end
    table.clear(T.Native.backoff)
    SIM.bossOffer = true
    local take0, viol0 = #WORLD.nativeTakeLog, SIM.finishAllViolations
    hum.Health = 100
    T.setFarming(true)
    -- golpe fraco: as quests andam devagar e as 3 vagas continuam cheias quando o boss nascer
    local dmg0 = SIM.dmgPerHit
    SIM.dmgPerHit = 2
    SIM.trace = {}
    for _ = 1, 45 do
        runSim(1)
        table.insert(SIM.trace, ("t=%.0f acao=%s status=%s quests=%s"):format(SIM.time, tostring(State.action), State.status, tostring(State.questText)))
        if WORLD.nativeActiveCount() == 3 then break end
        if WORLD.nativeActiveCount() < 3 and SIM.time % 8 < 1 then
            -- uma completou rapido e ja foi pega nesta janela: libera de novo para encher as 3 vagas
            for _, v in ipairs(nativeActive.Parent:FindFirstChild("Taken"):GetChildren()) do
                if v.Name ~= "BossHunt" then v:Destroy() end
            end
            State.boardFull, State.nextBoardVisit = false, 0
        end
    end
    runSim(5)
    if WORLD.nativeActiveCount() ~= 3 then for _, l in ipairs(SIM.trace) do realPrint("  trace14a: " .. l) end end
    local tookBoss = false
    for i = take0 + 1, #WORLD.nativeTakeLog do if WORLD.nativeTakeLog[i] == "BossHunt" then tookBoss = true end end
    check("boss: com o boss morto (sem timer vivo) nao pega a quest dele", not tookBoss, table.concat(WORLD.nativeTakeLog, ",", take0 + 1))
    check("boss: pegou as quests normais (3 vagas cheias)", WORLD.nativeActiveCount() == 3, tostring(WORLD.nativeActiveCount()))
    -- o boss nasce: timer vivo em ReplicatedStorage.BossSpawns e o modelo no mapa
    local spawns = folder("BossSpawns", RS)
    local timer = Instance.new("Folder"); timer.Name = "BrambleTimer"
    timer:SetAttribute("MobType", "Bramble"); timer:SetAttribute("Alive", true); timer.Parent = spawns
    local bramble = WORLD.spawnMob("Bramble", Vector3.new(40, 3, -30))
    local before = {}
    for _, v in ipairs(nativeActive:GetChildren()) do before[v.Name] = v.Value end
    local ab0, bk0, take1 = #WORLD.abandonLog, WORLD.killsByKind.Bramble or 0, #WORLD.nativeTakeLog
    SIM.trace = {}
    for _ = 1, 12 do
        runSim(5)
        table.insert(SIM.trace, ("t=%.0f acao=%s status=%s quests=%s"):format(SIM.time, tostring(State.action), State.status, tostring(State.questText)))
    end
    T.setFarming(false)
    runSim(1)
    local bossTakes = 0
    for i = take1 + 1, #WORLD.nativeTakeLog do if WORLD.nativeTakeLog[i] == "BossHunt" then bossTakes += 1 end end
    check(("boss: com o boss vivo pegou a quest dele uma vez so (%d)"):format(bossTakes), bossTakes == 1,
        table.concat(WORLD.nativeTakeLog, ",", take1 + 1))
    local dropped = WORLD.abandonLog[ab0 + 1]
    local need = dropped and ({ WolfTrouble = 2, SlimeSplatter = 3, SlimePurge = 8 })[dropped]
    check(("boss: abriu vaga largando 1 quest aberta (%s)"):format(tostring(dropped)),
        #WORLD.abandonLog - ab0 == 1 and need ~= nil and (before[dropped] or 0) < need, table.concat(WORLD.abandonLog, ","))
    check(("boss: matou o Bramble (%d)"):format((WORLD.killsByKind.Bramble or 0) - bk0), (WORLD.killsByKind.Bramble or 0) - bk0 >= 1)
    check("boss: contou a quest largada (e ela nao virou completa)", (State.questsAbandoned or 0) >= 1)
    check(("terminar todas: nenhuma quest normal pega com outra pela metade (%d)"):format(SIM.finishAllViolations - viol0),
        SIM.finishAllViolations == viol0, tostring(SIM.lastViolation))
    if bossTakes ~= 1 or (WORLD.killsByKind.Bramble or 0) - bk0 < 1 then for _, l in ipairs(SIM.trace) do realPrint("  trace14: " .. l) end end
    SIM.bossOffer = false
    SIM.dmgPerHit = dmg0
    timer:Destroy()
    runSim(6) -- deixa renascer o que ia renascer e tira todos os Bramble do mapa
    for m, kind in pairs(WORLD.mobs) do if kind == "Bramble" then WORLD.mobs[m] = nil; m:Destroy() end end
    local _ = bramble
end

-- 15) v13: sempre a melhor arma do inventario
do
    local wp = QM.weaponPower({ Damage = 12, AttackSpeed = 50, Cooldown = 3 })
    check("arma: poder vem do dano (velocidade e cooldown nao contam)", wp.dmg == 12, tostring(wp.dmg))
    check("arma: dano dentro de tabela (Stats.BaseDamage)", QM.weaponPower({ Stats = { BaseDamage = 30 } }).dmg == 30)
    check("arma: sem dano, usa a raridade", QM.weaponPower({ Rarity = "Legendary" }).rarity == 5)
    local list = {
        { name = "A", power = { dmg = 10 } }, { name = "B", power = { dmg = 20 } },
        { name = "Bow", power = { dmg = 50, ranged = true } }, { name = "Big", power = { dmg = 90, level = 60 } },
    }
    check("arma: escolhe a de mais dano, sem arco e sem nivel alto",
        QM.pickWeapon(list, { meleeOnly = true, level = 10 }).name == "B")
    check("arma: com tiro liberado escolhe o arco", QM.pickWeapon(list, { meleeOnly = false, level = 10 }).name == "Bow")
    check("arma: preferencia do usuario vence o calculo",
        QM.pickWeapon(list, { meleeOnly = true, level = 10, priority = { "A" } }).name == "A")
    local tpl = QM.weaponTemplate({ Action = "Equip", Item = "Iron Sword", Slot = 1 }, "Iron Sword")
    local filled = tpl and QM.weaponFill(tpl, "Steel Sword")
    check("arma: pedido aprendido troca so o nome", filled and filled.Item == "Steel Sword" and filled.Action == "Equip" and filled.Slot == 1)
    check("arma: pedido sem o nome da arma nao vira molde", QM.weaponTemplate({ Action = "Equip", Id = "x9" }, "Iron Sword") == nil)

    CONFIG.Farm.AutoBestWeapon, CONFIG.Farm.WeaponMeleeOnly = true, true
    CONFIG.Native.EquipLearned = nil
    local N = T.Native
    -- 1) arma melhor chega, mas o hub ainda nao sabe equipar por pedido: avisa e nao insiste
    WORLD.giveWeapon("Spear")
    WORLD.giveWeapon("Iron Sword")
    runSim(5)
    check(("arma: sem saber equipar, avisa (%s)"):format(tostring(State.weaponStatus)),
        WORLD.equipped.Value == "Spear" and string.find(tostring(State.weaponStatus), "nao sei equipar", 1, true) ~= nil)
    -- 2) voce troca uma vez pela tela do inventario: o hub aprende o pedido
    WORLD.playerEquip("Iron Sword")
    runSim(5)
    local L = CONFIG.Native.EquipLearned
    check(("arma: aprendeu o pedido de equipar (%s)"):format(L and L.event or "nada"), L ~= nil and L.event == "Inventory",
        tostring(State.equipLearnMiss))
    -- 3) armas novas entram no inventario: troca sozinho para a melhor usavel (nao o arco, nao a de nivel 60)
    local req0 = SIM.equipRequests
    WORLD.giveWeapon("Hunter Bow")
    WORLD.giveWeapon("Kings Blade")
    WORLD.giveWeapon("Steel Sword")
    local t0 = SIM.time
    while SIM.time - t0 < 8 and WORLD.equipped.Value ~= "Steel Sword" do runSim(0.25) end
    check(("arma: equipou a Steel Sword em %.1f s"):format(SIM.time - t0), WORLD.equipped.Value == "Steel Sword" and SIM.time - t0 <= 5,
        WORLD.equipped.Value .. " / " .. tostring(State.weaponStatus))
    runSim(10)
    check(("arma: depois de trocar nao fica pedindo de novo (%d pedidos)"):format(SIM.equipRequests - req0), SIM.equipRequests - req0 == 1)
    -- 4) arma como Tool na mochila (caso o jogo use Tools): equipa pela mochila
    local rune = Instance.new("Tool"); rune.Name = "Rune Sword"; rune.Parent = backpack
    runSim(5)
    check("arma: Tool melhor na mochila vai para a mao", rune.Parent == char, rune.Parent and rune.Parent.Name)
    -- limpa: volta a lanca na mao para os testes seguintes
    rune:Destroy()
    for _, x in ipairs(WORLD.inventory:GetChildren()) do x:Destroy() end
    WORLD.equipped.Value = "Spear"
    spear.Parent = char
    CONFIG.Native.EquipLearned = nil
    runSim(4)
end

-- 16) v14: parede que o jogo segura (o noclip do cliente nao passa): o hub vai POR CIMA
do
    local FL = T.Flow
    local r = FL.overRoute(Vector3.new(0, 5, 0), Vector3.new(100, 8, 0), 130)
    check("barreira: rota sobe na vertical, atravessa no alto e depois desce",
        r[1] == Vector3.new(0, 130, 0) and r[2] == Vector3.new(100, 130, 0))
    T.setFarming(false)
    runSim(1)
    CONFIG.Farm.MoveMode = "Fly"
    local function travel(goal, seconds)
        local done, ok = false, false
        task.spawn(function() ok = T.goNear(goal, 4, function() return true end); done = true end)
        local t0 = SIM.time
        while not done and SIM.time - t0 < seconds do runSim(0.5) end
        T.Fly.active = false
        return ok, SIM.time - t0
    end
    -- 1) penhasco visivel (o raycast acha o topo em y=120)
    SIM.walls = { { min = Vector3.new(150, -10, -400), max = Vector3.new(160, 120, 400) } }
    root.CFrame = CFrame.new(100, 5, 0); SIM.lastFree = nil
    local hr0, push0 = State.highRoutes or 0, SIM.wallPushes or 0
    local ok1, t1 = travel(Vector3.new(240, 5, 0), 90)
    check(("barreira: ja saiu pelo alto e passou o penhasco em %.0f s sem bater nele (empurroes: %d)"):format(t1, (SIM.wallPushes or 0) - push0),
        ok1 and root.Position.X > 230 and (State.highRoutes or 0) > hr0 and (SIM.wallPushes or 0) == push0 and t1 < 9, ("pos=%.0f,%.0f status=%s"):format(root.Position.X, root.Position.Y, State.status))
    -- 2) barreira invisivel ao raycast: sobe as cegas cada vez mais alto ate passar
    SIM.walls = { { min = Vector3.new(150, -10, -400), max = Vector3.new(160, 90, 400), invisible = true } }
    root.CFrame = CFrame.new(100, 5, 0); SIM.lastFree = nil
    local ok2, t2 = travel(Vector3.new(240, 5, 0), 150)
    check(("barreira invisivel: subiu as cegas e passou em %.0f s"):format(t2), ok2 and root.Position.X > 230,
        ("pos=%.0f,%.0f status=%s"):format(root.Position.X, root.Position.Y, State.status))
    -- 3) barreira sem fim (mais alta que tudo): desiste e marca o destino como bloqueado, sem travar
    SIM.walls = { { min = Vector3.new(150, -10, -400), max = Vector3.new(160, 5000, 400) } }
    root.CFrame = CFrame.new(100, 5, 0); SIM.lastFree = nil
    local b0 = State.lastBlocked
    local ok3, t3 = travel(Vector3.new(240, 5, 0), 200)
    check(("barreira sem fim: desistiu em %.0f s e marcou o destino"):format(t3), not ok3 and State.lastBlocked ~= b0 and t3 < 190)
    FL.markUnreachable("Yeti")
    check("barreira: mob atras dela fica de lado por um tempo", FL.reachable("Yeti") == false and FL.reachable("Slime") == true)
    State.unreachable.Yeti = nil
    SIM.walls = {}
    root.CFrame = CFrame.new(0, 5, 0)
    runSim(1)
end

-- 17) v15: XP acima de tudo, boss sem precisar ver vivo, explorar pelo alto
do
    local ro = QM.rankOffers({ { tier = "B", xp = 500, kills = 9 }, { tier = "S", xp = 200, kills = 1 } }, "MostXp", nil, false)
    check("XP: a de mais XP vem antes ate de rank maior", ro[1].xp == 500)
    local ro2 = QM.rankOffers({ { tier = "B", kills = 2 }, { tier = "S", kills = 9 } }, "MostXp", nil, false)
    check("XP desconhecido: desempata pelo rank", ro2[1].tier == "S")
    check("XP e o padrao (Melhor quest = MostXp, sem rank primeiro)", CONFIG.Quest.Choose == "MostXp" and CONFIG.Quest.RankFirst == false)
    local FL = T.Flow
    local a = Vector3.new(0, 0, 0)
    local p1, p7 = FL.explorePoint(a, 1, 150), FL.explorePoint(a, 7, 150)
    check("explorar: espiral cresce de 150 em 150 st", math.abs(p1.Magnitude - 150) < 0.01 and math.abs(p7.Magnitude - 300) < 0.01)

    -- boss sem timer nem modelo vivo: com o padrao novo pega a quest mesmo assim
    CONFIG.Quest.BossOnlyWhenUp = DEFAULT_BOSS_UP
    SIM.bossOffer = true
    local tk = nativeActive.Parent:FindFirstChild("Taken"):FindFirstChild("BossHunt")
    if tk then tk:Destroy() end -- ja pega nesta hora no teste 14
    local offers = T.Native.bossOffers()
    check(("boss: sem ver o boss vivo, a oferta entra (%d)"):format(#offers), #offers == 1 and offers[1].id == "BossHunt",
        State.bossDiag and ("vistas %d, mortas %d"):format(State.bossDiag.seen, State.bossDiag.down))
    SIM.bossOffer = false
    -- ponto do boss pelo timer do jogo (BossSpawns.Position)
    local spawns = RS:FindFirstChild("BossSpawns")
    local tm = Instance.new("Folder"); tm:SetAttribute("MobType", "Bramble"); tm:SetAttribute("Position", Vector3.new(300, 3, -200)); tm.Parent = spawns
    local pts = T.Native.spawnPoints("Bramble")
    check("boss: sabe onde ele nasce pelo timer", #pts >= 1 and pts[#pts] == Vector3.new(300, 3, -200))
    tm:Destroy()

    -- quest de um mob que ninguem viu (Ghost): voa pelo alto em espiral procurando
    for _, v in ipairs(nativeActive:GetChildren()) do v:Destroy() end
    local g = Instance.new("IntValue"); g.Name = "GhostHunt"; g.Value = 0; g.Parent = nativeActive
    SIM.noOffers = true
    State.boardFull, State.boardFullAt = true, os.clock()
    root.CFrame = CFrame.new(0, 5, 0)
    local ex0 = State.explored or 0
    local start = root.Position
    hum.Health = 100
    T.setFarming(true)
    local maxY, far = 0, 0
    for _ = 1, 60 do
        runSim(0.5)
        maxY = math.max(maxY, root.Position.Y)
        far = math.max(far, (root.Position - start).Magnitude)
    end
    T.setFarming(false)
    runSim(1)
    check(("explorar: sem achar o Ghost, explorou %d pontos, ate %.0f st longe e %.0f st de altura"):format(
        (State.explored or 0) - ex0, far, maxY), (State.explored or 0) - ex0 >= 2 and far >= 140 and maxY >= 40, State.status)
    g:Destroy()
    SIM.noOffers = false
    State.boardFull = false
    root.CFrame = CFrame.new(0, 5, 0)
    runSim(1)
end

-- 18) v16: modo forte da tecla H sempre ligado durante as missoes, sem nunca desligar apertando de novo
do
    check("modo H: acha o atributo que ligou", QM.flippedOn({ A = false, B = true }, { A = true, B = true }) == "A")
    check("modo H: dois ligando juntos e ambiguo, nao aprende", QM.flippedOn({}, { A = true, B = true }) == nil)
    -- sem missao: nao aperta
    for _, v in ipairs(nativeActive:GetChildren()) do v:Destroy() end
    SIM.noOffers = true
    State.boardFull, State.boardFullAt = true, os.clock()
    CONFIG.Buff.Enabled, CONFIG.Buff.ActiveAttr = true, nil
    check("modo: padrao novo e ligar na luta e desligar fora", CONFIG.Buff.When == "Combat")
    CONFIG.Buff.When = "Quest" -- 18a: modo antigo (ligado com qualquer missao, nunca desliga)
    char:SetAttribute("HMode", false) -- testes anteriores podem ter deixado o modo ligado
    T.Native.questSeenAt, State.questList = nil, {}
    runSim(3)
    local p0 = SIM.hPresses
    hum.Health = 100
    T.setFarming(true)
    runSim(8)
    check(("modo H: sem missao nao apertou (%d)"):format(SIM.hPresses - p0), SIM.hPresses - p0 == 0)
    -- com missao: liga, aprende o atributo, religa quando acaba e nunca desliga apertando
    SIM.noOffers = false
    State.boardFull, State.nextBoardVisit = false, 0
    for _, v in ipairs(nativeActive.Parent:FindFirstChild("Taken"):GetChildren()) do v:Destroy() end
    local on0, off0 = SIM.hModeOn, SIM.hModeOff
    local offWithQuest, lastOpenAt = 0, SIM.time
    local keyA = SIM.onKey
    SIM.onKey = function(down, name)
        if down and name == "H" and char:GetAttribute("HMode") and State.farming and SIM.time - lastOpenAt < 3 then offWithQuest += 1 end
        keyA(down, name)
    end
    local onTime, total = 0, 0
    SIM.trace = {}
    for _ = 1, 180 do
        runSim(0.5)
        local open = false
        for _, v in ipairs(nativeActive:GetChildren()) do open = true end
        if open then lastOpenAt = SIM.time; total += 0.5; if char:GetAttribute("HMode") then onTime += 0.5 end end
    end
    T.setFarming(false)
    runSim(1)
    check(("modo H: aprendeu o estado (%s)"):format(tostring(CONFIG.Buff.ActiveAttr)), CONFIG.Buff.ActiveAttr == "HMode", tostring(State.buffStatus))
    check(("modo H: ligou %d vezes em 90 s (dura 20 s, recarga 15 s)"):format(SIM.hModeOn - on0), SIM.hModeOn - on0 >= 2)
    SIM.onKey = keyA
    check(("modo H: nunca desligou com missao em andamento (%d; desligou %d sem missao)"):format(offWithQuest, SIM.hModeOff - off0), offWithQuest == 0)
    check(("modo H: ligado %.0f%% do tempo com missao (max ~57%%)"):format(onTime / math.max(total, 1) * 100), onTime / math.max(total, 1) >= 0.45)
    char:SetAttribute("HMode", false)

    -- 18b) padrao novo ("Combat"): liga na luta e DESLIGA fora dela, pela tecla, so quando sabe o estado
    check("modo: decisao pura liga na luta, desliga parado ha 3 s", QM.buffDesired({ active = false, combat = true, idle = 0, quest = true,
        when = "Combat", offAfter = 3, ready = true, meterOk = true }) == true and QM.buffDesired({ active = true, combat = false,
        idle = 5, quest = true, when = "Combat", offAfter = 3 }) == false)
    check("modo: nao desliga se custar vida demais", QM.buffDesired({ active = true, combat = false, idle = 9, quest = true,
        when = "Combat", offAfter = 3, unsafeOff = true }) == true)
    CONFIG.Buff.When = "Combat"
    local offWhileFighting = 0
    local baseKey = SIM.onKey
    SIM.onKey = function(down, name)
        if down and name == "H" and char:GetAttribute("HMode") and os.clock() - (State.fightingAt or -1e9) < 1 then
            offWhileFighting += 1
        end
        baseKey(down, name)
    end
    local onB, offB = SIM.hModeOn, SIM.hModeOff
    State.boardFull, State.nextBoardVisit = false, 0
    for _, v in ipairs(nativeActive.Parent:FindFirstChild("Taken"):GetChildren()) do v:Destroy() end
    T.setFarming(true)
    runSim(60)
    T.setFarming(false) -- parou de lutar: o modo tem que desligar sozinho
    runSim(6)
    check(("modo (luta): ligou %d vezes e desligou %d sozinho"):format(SIM.hModeOn - onB, SIM.hModeOff - offB),
        SIM.hModeOn - onB >= 1 and SIM.hModeOff - offB >= 1, tostring(State.buffStatus))
    check(("modo (luta): nunca desligou no meio da luta (%d)"):format(offWhileFighting), offWhileFighting == 0)
    check("modo (luta): parado, terminou desligado", char:GetAttribute("HMode") ~= true)
    SIM.onKey = baseKey

    -- 18c) habilidade de modo do proprio jogo (Skills.Cast), como o Karma Awakening do script publico
    local karma = { Name = "Karma Awakening", ToggleAttribute = "KarmaAwakened", MeterTime = "KarmaTime", MeterMax = "KarmaMax", MinTime = 5 }
    local casts = 0
    LocalPlayer:SetAttribute("KarmaTime", 30); LocalPlayer:SetAttribute("KarmaMax", 30)
    local N = T.Native
    local oldCtl, oldData = N.SkillsCtl, N.SkillData
    N.SkillsCtl = { Has = function(id) return id == "KarmaAwakening" end, GetCooldown = function() return 0 end,
        CanAfford = function() return true end, IsDisabled = function() return false end,
        Cast = function(id) casts += 1; char:SetAttribute("KarmaAwakened", not char:GetAttribute("KarmaAwakened")) end }
    N.SkillData = { Get = function(id) if id == "KarmaAwakening" then return karma end return nil end }
    local hp0 = SIM.hPresses
    State.boardFull, State.nextBoardVisit = false, 0
    T.setFarming(true)
    local sawOn = false
    for _ = 1, 60 do runSim(0.5); if char:GetAttribute("KarmaAwakened") then sawOn = true end end
    T.setFarming(false)
    runSim(6)
    check(("modo do jogo: ligou na luta pelo Skills.Cast e desligou depois (%d casts)"):format(casts),
        sawOn and char:GetAttribute("KarmaAwakened") ~= true and casts >= 2, tostring(State.buffStatus))
    check("modo do jogo: com habilidade do jogo nao apertou a tecla", SIM.hPresses == hp0)
    N.SkillsCtl, N.SkillData = oldCtl, oldData
    char:SetAttribute("KarmaAwakened", false)
    CONFIG.Buff.Enabled = false -- os testes seguintes nao precisam do modo
end

-- 19) v17: boss com golpe em area: fica protegido embaixo do chao, bate sem parar e mata sem morrer
do
    check("boss: posicao protegida fica com o corpo todo embaixo do chao",
        QM.coverY(0, 0, 3.5, 2, 0, 3, 11.5) == -3.5 and QM.coverY(0, 0, 3.5, 2, 20, 3, 11.5) == -8.5)
    CONFIG.Buff.Enabled = false
    CONFIG.Native.Enabled, CONFIG.Native.ReachHook = true, true
    CONFIG.Farm.Position = "Auto"
    for _, v in ipairs(nativeActive:GetChildren()) do v:Destroy() end
    local q = Instance.new("IntValue"); q.Name = "BossHunt"; q.Value = 0; q.Parent = nativeActive
    SIM.noOffers = true
    State.boardFull, State.boardFullAt = true, os.clock()
    local boss = WORLD.spawnMob("Bramble", Vector3.new(40, 3, -30))
    local bh = boss:FindFirstChildOfClass("Humanoid"); bh.MaxHealth = 300; bh.Health = 300
    SIM.bossAoE, SIM.bossHits = true, 0
    local dmg0, bk0 = SIM.damageTaken, WORLD.killsByKind.Bramble or 0
    hum.Health = 100
    root.CFrame = CFrame.new(0, 5, 0)
    local minY, deathLow = 99, 100
    T.setFarming(true)
    local t0 = SIM.time
    for _ = 1, 120 do
        runSim(0.5)
        if State.bossFight then minY = math.min(minY, root.Position.Y) end
        deathLow = math.min(deathLow, hum.Health)
        if (WORLD.killsByKind.Bramble or 0) > bk0 then break end
    end
    local took = SIM.time - t0
    T.setFarming(false)
    SIM.bossAoE = false
    runSim(6)
    for m, kind in pairs(WORLD.mobs) do if kind == "Bramble" then WORLD.mobs[m] = nil; m:Destroy() end end
    check(("boss: matou o boss de 300 de vida em %.0f s"):format(took), (WORLD.killsByKind.Bramble or 0) > bk0)
    check(("boss: golpe em area quase nao pegou (%.1f s exposto, dano %.0f, vida minima %.0f)"):format(SIM.bossHits,
        SIM.damageTaken - dmg0, deathLow), SIM.bossHits < 3 and deathLow > 50)
    check(("boss: lutou embaixo do chao (y minimo %.1f)"):format(minY), minY < -1)
    q:Destroy()
    SIM.noOffers = false
    State.boardFull = false
    root.CFrame = CFrame.new(0, 5, 0)
    runSim(1)
end

CONFIG.Quest.OnlyQuestMobs = false
-- 8) PC sem botao Attack e sem os modulos do jogo: tem que bater pelo M1 (clique), sem clicar em cima do hub
CONFIG.Native.Enabled = false
attackBtn.Visible = false
SIM.pcMode = true
T.setMinimized(false)
-- janela do hub no meio da tela (como no jogo real): 560x390 centralizada em 1280x720
T.window.AbsolutePosition = Vector2.new(360, 165)
T.window.AbsoluteSize = Vector2.new(560, 390)
SIM.hubRect = { x = 360, y = 165, w = 560, h = 390 }
table.clear(State.attackFailed)
table.clear(State.atkStats)
for k in pairs(State.sideFor) do State.sideFor[k] = nil end
CONFIG.Farm.Position = "Auto"
hum.Health = 100
local k8 = WORLD.kills
T.setFarming(true)
SIM.trace = {}
for _ = 1, 12 do
    runSim(5)
    table.insert(SIM.trace, ("PC t=%.0f acao=%s status=%s quests=%s pos=%.0f,%.0f,%.0f hp=%.0f"):format(SIM.time,
        tostring(State.action), State.status, tostring(State.questText), root.Position.X, root.Position.Y, root.Position.Z, hum.Health))
end
T.setFarming(false)
runSim(1)
local cst = State.atkStats.Click or { sent = 0, hits = 0 }
check(("PC: M1 pelo clique acertou %d vezes e matou %d mobs"):format(SIM.m1Hits, WORLD.kills - k8), SIM.m1Hits >= 10 and WORLD.kills - k8 >= 3)
check(("PC: nenhum clique caiu em cima do hub (%d)"):format(SIM.clicksOnHub), SIM.clicksOnHub == 0)
check(("PC: diagnostico conta golpes e acertos do clique (%d/%d)"):format(cst.sent, cst.hits), cst.sent > 0 and cst.hits > 0)
check("PC: sem gancho, bate de lado", T.Fly.side == true)
SIM.pcMode = false
attackBtn.Visible = true
CONFIG.Native.Enabled = true

-- 6) Panico e descarregar
T.setFarming(true)
runSim(0.5)
T.panic()
runSim(0.2)
check("panico para o farm e minimiza", State.farming == false and T.bubble.Visible == true)
H.Unload()
runSim(0.5)
check("descarregar destroi a GUI", T.window.Parent == nil or T.window:FindFirstAncestorOfClass("ScreenGui") == nil or genv.__AscendiaHub == nil)

-- erros capturados
check("nenhum erro de execucao nas threads", #SIM.errors == 0, SIM.errors[1])
local uiErrors = {}
for _, w in ipairs(SIM.logs) do if string.find(w, "Erro", 1, true) then table.insert(uiErrors, w) end end
check("nenhum 'Erro' no log do hub", #uiErrors == 0, uiErrors[1])

local failed = 0
for _, r in ipairs(results) do
    if not r.ok then failed += 1 end
    realPrint((r.ok and "PASSOU  " or "FALHOU  ") .. r.name .. ((not r.ok and r.detail) and ("  -> " .. r.detail) or ""))
end
realPrint(("%d/%d testes passaram"):format(#results - failed, #results))
for i = 1, math.min(#SIM.logs, 60) do
    if string.find(SIM.logs[i], "Quest", 1, true) or string.find(SIM.logs[i], "Ataque", 1, true) then realPrint("  log: " .. SIM.logs[i]) end
end
if failed > 0 then
    for _, l in ipairs(SIM.trace or {}) do realPrint("  trace: " .. l) end
    error("testes falharam")
end
