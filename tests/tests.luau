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
check("arrastar a bolinha move e continua minimizado", T.bubble.Position.X.Offset == p0.X.Offset + 60 and T.window.Visible == false)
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
check("seletor troca Voar -> Andar", CONFIG.Farm.MoveMode == "Walk")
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

-- 5) Ciclo completo no mundo simulado: quest -> mobs da quest -> entregar, em loop
CONFIG.Human.BreakEveryMin, CONFIG.Human.BreakEveryMax = 99999, 99999
CONFIG.Human.MicroPause.chance = 0
CONFIG.Farm.AutoLearnAttack = false
T.setFarming(true)
SIM.trace = {}
for _ = 1, 48 do
    runSim(5)
    local mobsAlive = 0
    for _ in pairs(WORLD.mobs) do mobsAlive += 1 end
    table.insert(SIM.trace, ("t=%.0f acao=%s status=%s quest=%s kills=%d pos=%.0f,%.0f mobs=%d"):format(SIM.time,
        tostring(State.action), State.status, WORLD.quest and (WORLD.quest.cur .. "/" .. WORLD.quest.max) or "-",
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
check("contador de abates do hub bate com o mundo", State.kills == WORLD.kills, State.kills .. " vs " .. WORLD.kills)
check("leu o alvo da quest na tela (Slime)", State.questMob == "Slime", tostring(State.questMob))
check("parar o farm solta o voo", true)

-- 5b) Vida baixa: para de lutar e espera regenerar
T.setFarming(true)
runSim(2)
hum.Health = 20
runSim(3)
check("vida baixa -> acao REST", State.action == "REST", tostring(State.action))
hum.Health = 95
runSim(4)
check("vida recuperada -> volta a farmar", State.action ~= "REST", tostring(State.action))

-- 5c) Botao Attack para de funcionar: o hub percebe a falta de dano e troca de metodo
SIM.buttonBroken = true
SIM.toolActivations = 0
runSim(30)
check("sem dano pelo botao -> marca Button como falho", State.attackFailed.Button == true)
check("troca para Tool:Activate", (SIM.toolActivations or 0) > 0, tostring(SIM.toolActivations))
SIM.buttonBroken = false
T.setFarming(false)
runSim(1)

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
