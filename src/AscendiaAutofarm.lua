--[[
    Ascendia Online - Autofarm (arquivo unico, sem loadstring)
    Jogo: https://www.roblox.com/games/99739404483021/Ascendia-Online  (Joycade Studios)

    O QUE FOI CONFIRMADO (fontes publicas, dez/2026):
      - Place ID 99739404483021.
      - Andares: Floor 1 (The Forest) e Floor 2 (The Tundra). Floor 3 (Desert) ainda nao lancado.
      - Nomes de mobs/bosses citados em wikis de fas (Slimes, Direwolves, Mossback Elder, Moonfang,
        Vespera the Gloomweaver, Lord of Cinder, ...). ATENCAO: estes sao nomes de exibicao; o nome
        do Model no workspace NAO foi confirmado. Use o botao "Escanear" para ver os nomes reais.

    O QUE NAO FOI CONFIRMADO (detectado em runtime ou configuravel):
      - Nomes dos RemoteEvents de combate/quest.  -> modo "Remote" fica desligado ate voce preencher
        CONFIG.Remote com o que o Remote Spy mostrar.
      - Teclas de skill.                         -> CONFIG.SkillKeys vazio por padrao.
      - Estrutura do Quest Board.                 -> automacao de quest NAO implementada.
      - Se a arma e uma Tool do Roblox.           -> modo "Tool" tenta; se nao houver Tool, use "Click".

    Teclas padrao: F6 liga/desliga o farm | End descarrega o script | RightControl esconde a janela.
]]

------------------------------------------------------------------------------------------------
-- CONFIGURACAO (tudo que depende do jogo fica aqui)
------------------------------------------------------------------------------------------------
local CONFIG = {
    -- Place IDs onde o script roda sem aviso. Confirmado: link oficial do jogo.
    PlaceIds = { 99739404483021 },

    -- Filtro de alvos por nome do Model (busca parcial, sem diferenciar maiusculas).
    -- Vazio = qualquer NPC com Humanoid que nao seja jogador. Exemplo: { "Slime", "Wolf" }.
    -- Nomes NAO confirmados no workspace: rode "Escanear" e copie os nomes que aparecem.
    TargetNames = {},
    -- Nomes que nunca serao atacados (ex.: NPCs de loja/quest que tenham Humanoid).
    IgnoreNames = { "Quest", "Merchant", "Shop", "Board", "Dummy" },

    MaxTargetDistance = 300, -- studs: alvo mais longe que isso e ignorado
    AttackRange = 9,         -- studs: distancia para comecar a atacar
    StandOffset = 5,         -- studs: para a esta distancia do alvo (nao dentro dele)

    -- "Tool"   = tool:Activate() na arma equipada (padrao, sem remote direto)
    -- "Click"  = clique simulado no centro da tela via VirtualInputManager
    -- "Remote" = FireServer no remote definido em CONFIG.Remote (DESLIGADO ate voce preencher)
    AttackMode = "Tool",
    WeaponName = nil, -- nil = primeira Tool da mochila; ou o nome exato da arma

    Remote = {
        Path = nil, -- ex.: "ReplicatedStorage.Remotes.Combat"  (DESCONHECIDO - pegue no Remote Spy)
        Args = nil, -- tabela de argumentos exatamente como o Remote Spy mostrar
    },

    -- Intervalo entre golpes (segundos). Media ~4 cliques/s com variacao.
    AttackDelay = { mean = 0.26, sd = 0.06, min = 0.16, max = 0.45 },

    -- Teclas de skill (Enum.KeyCode). DESCONHECIDAS - preencha com as teclas reais do jogo.
    SkillKeys = {}, -- ex.: { "Q", "E", "R" }
    SkillDelay = { mean = 9, sd = 2.5, min = 5, max = 16 },

    -- Movimento: caminhar com Pathfinding primeiro; tween lento so se travar.
    TweenSpeedFactor = 1.1, -- velocidade do tween = WalkSpeed * fator (nada de teleporte)
    MaxTweenDistance = 200,  -- acima disso nao faz tween, procura outro alvo

    -- Pausas humanizadas
    MicroPause = { chance = 0.07, mean = 1.6, sd = 0.7, min = 0.5, max = 4 }, -- entre alvos
    Break = {
        everyMin = 9 * 60, everyMax = 17 * 60, -- a cada 9-17 minutos
        lengthMin = 25, lengthMax = 90,        -- pausa de 25-90 segundos
    },

    -- Seguranca
    LowHealthPercent = 30,    -- abaixo disso para de atacar e espera regenerar
    ResumeHealthPercent = 85,
    PlayerNearPause = 0,      -- studs; 0 = desligado. Ex.: 40 pausa quando alguem chega perto
    TargetTimeout = 35,       -- segundos maximos em um alvo antes de trocar

    Keys = {
        Toggle = Enum.KeyCode.F6,
        Unload = Enum.KeyCode.End,
        HideUI = Enum.KeyCode.RightControl,
    },
}

------------------------------------------------------------------------------------------------
-- Servicos e estado
------------------------------------------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local PathfindingService = game:GetService("PathfindingService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local env = (getgenv and getgenv()) or _G
if env.__AscendiaFarm and env.__AscendiaFarm.Unload then
    pcall(env.__AscendiaFarm.Unload)
end

local State = {
    running = true,   -- script carregado
    farming = false,  -- farm ligado
    status = "Parado",
    target = nil,
    kills = 0,
    nextBreakAt = 0,
    connections = {},
    activeTween = nil,
}

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(State.connections, c)
    return c
end

------------------------------------------------------------------------------------------------
-- Aleatoriedade humanizada (funcoes puras)
------------------------------------------------------------------------------------------------
local rng = Random.new()

-- Normal via Box-Muller, limitada a [min, max].
local function gaussian(mean, sd, min, max)
    local u1 = math.max(rng:NextNumber(), 1e-9)
    local u2 = rng:NextNumber()
    local z = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
    local v = mean + z * sd
    if v < min then v = min + rng:NextNumber() * (mean - min) * 0.3 end
    if v > max then v = max - rng:NextNumber() * (max - mean) * 0.3 end
    return v
end

local function humanDelay(spec)
    return gaussian(spec.mean, spec.sd, spec.min, spec.max)
end

local function scheduleBreak()
    State.nextBreakAt = os.clock() + rng:NextNumber(CONFIG.Break.everyMin, CONFIG.Break.everyMax)
end

-- Espera interrompivel: retorna false se o farm foi desligado durante a espera.
local function waitFor(seconds)
    local t0 = os.clock()
    while os.clock() - t0 < seconds do
        if not (State.running and State.farming) then return false end
        task.wait(0.1)
    end
    return true
end

------------------------------------------------------------------------------------------------
-- Personagem
------------------------------------------------------------------------------------------------
local function getCharacter()
    local char = LocalPlayer.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return nil end
    return char, hum, root
end

local function healthPercent(hum)
    if hum.MaxHealth <= 0 then return 0 end
    return hum.Health / hum.MaxHealth * 100
end

------------------------------------------------------------------------------------------------
-- Deteccao de mobs em runtime (sem nomes inventados)
------------------------------------------------------------------------------------------------
local humanoidSet = {} -- [Humanoid] = true

local function trackHumanoid(inst)
    if inst:IsA("Humanoid") then humanoidSet[inst] = true end
end

for _, d in ipairs(workspace:GetDescendants()) do trackHumanoid(d) end
connect(workspace.DescendantAdded, trackHumanoid)
connect(workspace.DescendantRemoving, function(inst)
    if humanoidSet[inst] then humanoidSet[inst] = nil end
end)

local function nameMatches(name, list)
    local lower = string.lower(name)
    for _, pat in ipairs(list) do
        if string.find(lower, string.lower(pat), 1, true) then return true end
    end
    return false
end

-- Retorna model, humanoid, parte-raiz se for um mob valido.
local function asMob(hum)
    if not hum.Parent or hum.Health <= 0 or hum.MaxHealth <= 0 then return nil end
    local model = hum.Parent
    if not model:IsA("Model") or model == LocalPlayer.Character then return nil end
    if Players:GetPlayerFromCharacter(model) then return nil end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
        or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
    if not root or not root:IsA("BasePart") then return nil end
    local p = root.Position
    if p.X ~= p.X or math.abs(p.Y) > 1e5 then return nil end -- NaN / posicao absurda
    if nameMatches(model.Name, CONFIG.IgnoreNames) then return nil end
    if #CONFIG.TargetNames > 0 and not nameMatches(model.Name, CONFIG.TargetNames) then return nil end
    return model, hum, root
end

local function findTarget(myPos)
    local best, bestHum, bestRoot, bestD = nil, nil, nil, math.huge
    local second, secondHum, secondRoot, secondD = nil, nil, nil, math.huge
    for hum in pairs(humanoidSet) do
        local model, h, root = asMob(hum)
        if model then
            local d = (root.Position - myPos).Magnitude
            if d <= CONFIG.MaxTargetDistance then
                if d < bestD then
                    second, secondHum, secondRoot, secondD = best, bestHum, bestRoot, bestD
                    best, bestHum, bestRoot, bestD = model, h, root, d
                elseif d < secondD then
                    second, secondHum, secondRoot, secondD = model, h, root, d
                end
            end
        end
    end
    -- As vezes pega o segundo mais proximo (evita padrao sempre-o-mais-perto).
    if second and secondD - bestD < 25 and rng:NextNumber() < 0.2 then
        return second, secondHum, secondRoot
    end
    return best, bestHum, bestRoot
end

local function otherPlayerNear(myPos)
    if CONFIG.PlayerNearPause <= 0 then return false end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local r = plr.Character:FindFirstChild("HumanoidRootPart")
            if r and (r.Position - myPos).Magnitude < CONFIG.PlayerNearPause then return true end
        end
    end
    return false
end

------------------------------------------------------------------------------------------------
-- Movimento (Pathfinding -> MoveTo; tween lento so como fallback)
------------------------------------------------------------------------------------------------
local function stopTween()
    if State.activeTween then
        State.activeTween:Cancel()
        State.activeTween = nil
    end
end

local function standPoint(myPos, targetPos)
    local flat = Vector3.new(myPos.X - targetPos.X, 0, myPos.Z - targetPos.Z)
    local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(1, 0, 0)
    -- leve variacao de angulo para nao parar sempre no mesmo ponto
    local ang = math.rad(rng:NextNumber(-35, 35))
    local rotated = CFrame.Angles(0, ang, 0):VectorToWorldSpace(dir)
    return targetPos + rotated * (CONFIG.StandOffset + rng:NextNumber(-1, 1))
end

local function walkTo(hum, root, goal, mobRoot)
    local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
    local ok = pcall(function() path:ComputeAsync(root.Position, goal) end)
    if not ok or path.Status ~= Enum.PathStatus.Success then return false end

    for _, wp in ipairs(path:GetWaypoints()) do
        if not (State.running and State.farming) then return false end
        if mobRoot and (mobRoot.Position - root.Position).Magnitude <= CONFIG.AttackRange then return true end
        if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
        hum:MoveTo(wp.Position)
        local t0, lastPos = os.clock(), root.Position
        while (root.Position - wp.Position).Magnitude > 3.5 do
            if not (State.running and State.farming) then return false end
            task.wait(0.1)
            if os.clock() - t0 > 2 then
                if (root.Position - lastPos).Magnitude < 1 then return false end -- travou
                t0, lastPos = os.clock(), root.Position
                hum:MoveTo(wp.Position)
            end
        end
    end
    return true
end

local function tweenTo(hum, root, goal)
    local dist = (goal - root.Position).Magnitude
    if dist > CONFIG.MaxTweenDistance then return false end
    local speed = math.max(hum.WalkSpeed, 12) * CONFIG.TweenSpeedFactor
    local tween = TweenService:Create(root, TweenInfo.new(dist / speed, Enum.EasingStyle.Linear),
        { CFrame = CFrame.new(goal, goal + root.CFrame.LookVector) })
    State.activeTween = tween
    tween:Play()
    local done = false
    local c = tween.Completed:Connect(function() done = true end)
    while not done do
        if not (State.running and State.farming) then stopTween(); break end
        task.wait(0.1)
    end
    c:Disconnect()
    State.activeTween = nil
    return done
end

local function approach(hum, root, mobRoot)
    local goal = standPoint(root.Position, mobRoot.Position)
    if walkTo(hum, root, goal, mobRoot) then return true end
    State.status = "Caminho travado, movendo devagar"
    return tweenTo(hum, root, goal)
end

local function faceTarget(root, targetPos)
    local look = Vector3.new(targetPos.X, root.Position.Y, targetPos.Z)
    if (look - root.Position).Magnitude < 0.5 then return end
    local wanted = CFrame.lookAt(root.Position, look)
    root.CFrame = root.CFrame:Lerp(wanted, 0.35)
end

------------------------------------------------------------------------------------------------
-- Ataque
------------------------------------------------------------------------------------------------
local function resolvePath(path)
    local current = game
    for part in string.gmatch(path, "[^%.]+") do
        if current == game then
            local okSvc, svc = pcall(game.GetService, game, part)
            current = (okSvc and svc) or game:FindFirstChild(part)
        else
            current = current:FindFirstChild(part)
        end
        if not current then return nil end
    end
    return current
end

local cachedRemote = nil
local function getRemote()
    if not CONFIG.Remote.Path then return nil end
    if cachedRemote and cachedRemote.Parent then return cachedRemote end
    local r = resolvePath(CONFIG.Remote.Path)
    if r and (r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent")) then
        cachedRemote = r
        return r
    end
    return nil
end

local function getWeapon(char)
    local function ok(t) return t:IsA("Tool") and (not CONFIG.WeaponName or t.Name == CONFIG.WeaponName) end
    for _, t in ipairs(char:GetChildren()) do if ok(t) then return t end end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, t in ipairs(backpack:GetChildren()) do
            if ok(t) then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then hum:EquipTool(t); task.wait(rng:NextNumber(0.25, 0.5)) end
                return t
            end
        end
    end
    return nil
end

local function clickCenter()
    local vp = Camera.ViewportSize
    local x = vp.X / 2 + rng:NextInteger(-12, 12)
    local y = vp.Y / 2 + rng:NextInteger(-12, 12)
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
    task.wait(rng:NextNumber(0.03, 0.07))
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
end

local warnedNoWeapon, warnedNoRemote = false, false
local function attackOnce(char)
    if CONFIG.AttackMode == "Tool" then
        local tool = getWeapon(char)
        if tool then
            tool:Activate()
        elseif not warnedNoWeapon then
            warnedNoWeapon = true
            warn("[Ascendia Farm] Nenhuma Tool encontrada. Troque CONFIG.AttackMode para \"Click\".")
        end
    elseif CONFIG.AttackMode == "Click" then
        clickCenter()
    elseif CONFIG.AttackMode == "Remote" then
        local remote = getRemote()
        if remote then
            remote:FireServer(table.unpack(CONFIG.Remote.Args or {}))
        elseif not warnedNoRemote then
            warnedNoRemote = true
            warn("[Ascendia Farm] CONFIG.Remote nao definido ou nao encontrado. Modo Remote bloqueado.")
        end
    end
end

local function pressKey(keyName)
    local key = Enum.KeyCode[keyName]
    if not key then return end
    VirtualInputManager:SendKeyEvent(true, key, false, game)
    task.wait(rng:NextNumber(0.05, 0.12))
    VirtualInputManager:SendKeyEvent(false, key, false, game)
end

------------------------------------------------------------------------------------------------
-- Loop principal
------------------------------------------------------------------------------------------------
local function fightTarget(model, mobHum, mobRoot)
    State.target = model
    State.status = "Indo ate " .. model.Name
    local t0 = os.clock()
    local nextSkill = os.clock() + humanDelay(CONFIG.SkillDelay)

    while State.running and State.farming do
        local char, hum, root = getCharacter()
        if not char then return end
        if mobHum.Health <= 0 or not model.Parent or not mobRoot.Parent then
            State.kills += 1
            return
        end
        if os.clock() - t0 > CONFIG.TargetTimeout then return end
        if healthPercent(hum) < CONFIG.LowHealthPercent then return end

        local dist = (mobRoot.Position - root.Position).Magnitude
        if dist > CONFIG.MaxTargetDistance then return end
        if dist > CONFIG.AttackRange then
            if not approach(hum, root, mobRoot) then return end
        else
            State.status = "Atacando " .. model.Name
            faceTarget(root, mobRoot.Position)
            attackOnce(char)
            if #CONFIG.SkillKeys > 0 and os.clock() >= nextSkill then
                pressKey(CONFIG.SkillKeys[rng:NextInteger(1, #CONFIG.SkillKeys)])
                nextSkill = os.clock() + humanDelay(CONFIG.SkillDelay)
            end
            if not waitFor(humanDelay(CONFIG.AttackDelay)) then return end
        end
    end
end

local function farmLoop()
    scheduleBreak()
    while State.running do
        if not State.farming then
            task.wait(0.25)
            continue
        end

        local char, hum, root = getCharacter()
        if not char then
            State.status = "Aguardando personagem"
            task.wait(1)
            continue
        end

        if healthPercent(hum) < CONFIG.LowHealthPercent then
            State.status = "Vida baixa, esperando regenerar"
            hum:MoveTo(root.Position)
            while State.running and State.farming and getCharacter()
                and healthPercent(hum) < CONFIG.ResumeHealthPercent do
                task.wait(0.5)
            end
            continue
        end

        if otherPlayerNear(root.Position) then
            State.status = "Jogador por perto, pausado"
            task.wait(rng:NextNumber(2, 4))
            continue
        end

        if os.clock() >= State.nextBreakAt then
            local len = rng:NextNumber(CONFIG.Break.lengthMin, CONFIG.Break.lengthMax)
            State.status = string.format("Pausa humana (%ds)", math.floor(len))
            waitFor(len)
            scheduleBreak()
            continue
        end

        local model, mobHum, mobRoot = findTarget(root.Position)
        if model then
            fightTarget(model, mobHum, mobRoot)
            State.target = nil
            if rng:NextNumber() < CONFIG.MicroPause.chance then
                State.status = "Micro pausa"
                waitFor(humanDelay(CONFIG.MicroPause))
            else
                waitFor(rng:NextNumber(0.2, 0.7))
            end
        else
            State.status = "Sem alvos por perto"
            waitFor(rng:NextNumber(1.5, 3))
        end
    end
end

------------------------------------------------------------------------------------------------
-- Escaner: mostra nomes reais de mobs, tools e remotes no console (F9)
------------------------------------------------------------------------------------------------
local function scan()
    local _, _, root = getCharacter()
    local myPos = root and root.Position or Vector3.zero
    local counts, nearest = {}, {}
    for hum in pairs(humanoidSet) do
        local model = hum.Parent
        if model and model:IsA("Model") and model ~= LocalPlayer.Character
            and not Players:GetPlayerFromCharacter(model) and hum.Health > 0 then
            local r = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            local d = r and (r.Position - myPos).Magnitude or math.huge
            counts[model.Name] = (counts[model.Name] or 0) + 1
            nearest[model.Name] = math.min(nearest[model.Name] or math.huge, d)
        end
    end
    print("===== [Ascendia Farm] NPCs com Humanoid (nome | quantidade | mais perto) =====")
    for name, n in pairs(counts) do
        print(string.format("  %s | %d | %.0f studs | caminho: %s", name, n, nearest[name],
            (function()
                for hum in pairs(humanoidSet) do
                    if hum.Parent and hum.Parent.Name == name then return hum.Parent:GetFullName() end
                end
                return "?"
            end)()))
    end
    print("===== Tools (personagem + mochila) =====")
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    for _, holder in ipairs({ char, backpack }) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") then print("  " .. t:GetFullName()) end
            end
        end
    end
    print("===== RemoteEvents/RemoteFunctions em ReplicatedStorage (max 200) =====")
    local n = 0
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
            n += 1
            print("  [" .. d.ClassName .. "] " .. d:GetFullName())
            if n >= 200 then print("  ... (cortado)"); break end
        end
    end
    print("===== Fim do escaneamento. Copie nomes para CONFIG.TargetNames / CONFIG.Remote =====")
    State.status = "Escaneado (veja F9)"
end

------------------------------------------------------------------------------------------------
-- Interface
------------------------------------------------------------------------------------------------
local function guiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok, core = pcall(function() return game:GetService("CoreGui") end)
    if ok and core then
        local okW = pcall(function() local f = Instance.new("Folder"); f.Parent = core; f:Destroy() end)
        if okW then return core end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = tostring(rng:NextInteger(100000, 999999))
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent()

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(240, 196)
frame.Position = UDim2.new(0, 20, 0.5, -98)
frame.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local function label(text, y, size)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Position = UDim2.fromOffset(10, y)
    l.Size = UDim2.new(1, -20, 0, size or 18)
    l.Font = Enum.Font.GothamMedium
    l.TextSize = 13
    l.TextColor3 = Color3.fromRGB(230, 230, 235)
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextWrapped = true
    l.Text = text
    l.Parent = frame
    return l
end

local function button(text, y, color)
    local b = Instance.new("TextButton")
    b.Position = UDim2.fromOffset(10, y)
    b.Size = UDim2.new(1, -20, 0, 26)
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Text = text
    b.AutoButtonColor = true
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

label("Ascendia Farm  (F6 liga | End sai)", 6)
local statusLabel = label("Status: Parado", 26, 32)
local killsLabel = label("Abates: 0", 58)

local filterBox = Instance.new("TextBox")
filterBox.Position = UDim2.fromOffset(10, 80)
filterBox.Size = UDim2.new(1, -20, 0, 24)
filterBox.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
filterBox.BorderSizePixel = 0
filterBox.Font = Enum.Font.Gotham
filterBox.TextSize = 12
filterBox.TextColor3 = Color3.new(1, 1, 1)
filterBox.PlaceholderText = "Alvos (ex.: Slime, Wolf) vazio = todos"
filterBox.Text = table.concat(CONFIG.TargetNames, ", ")
filterBox.ClearTextOnFocus = false
filterBox.Parent = frame
Instance.new("UICorner", filterBox).CornerRadius = UDim.new(0, 6)

local toggleBtn = button("Ligar farm", 110, Color3.fromRGB(46, 140, 80))
local scanBtn = button("Escanear (F9)", 140, Color3.fromRGB(60, 90, 160))
local unloadBtn = button("Descarregar", 170 - 4, Color3.fromRGB(150, 50, 50))
unloadBtn.Size = UDim2.new(1, -20, 0, 22)

connect(filterBox.FocusLost, function()
    local list = {}
    for name in string.gmatch(filterBox.Text, "[^,]+") do
        local trimmed = string.match(name, "^%s*(.-)%s*$")
        if trimmed ~= "" then table.insert(list, trimmed) end
    end
    CONFIG.TargetNames = list
end)

local function setFarming(on)
    State.farming = on
    toggleBtn.Text = on and "Desligar farm" or "Ligar farm"
    toggleBtn.BackgroundColor3 = on and Color3.fromRGB(170, 120, 40) or Color3.fromRGB(46, 140, 80)
    if not on then
        stopTween()
        State.status = "Parado"
        local _, hum, root = getCharacter()
        if hum and root then hum:MoveTo(root.Position) end
    else
        scheduleBreak()
    end
end

local function unload()
    State.running = false
    State.farming = false
    stopTween()
    for _, c in ipairs(State.connections) do pcall(function() c:Disconnect() end) end
    table.clear(State.connections)
    if gui then gui:Destroy() end
    local _, hum, root = getCharacter()
    if hum and root then hum:MoveTo(root.Position) end
    env.__AscendiaFarm = nil
    print("[Ascendia Farm] Descarregado.")
end

connect(toggleBtn.MouseButton1Click, function() setFarming(not State.farming) end)
connect(scanBtn.MouseButton1Click, scan)
connect(unloadBtn.MouseButton1Click, unload)

connect(UserInputService.InputBegan, function(input, processed)
    if processed then return end
    if input.KeyCode == CONFIG.Keys.Toggle then
        setFarming(not State.farming)
    elseif input.KeyCode == CONFIG.Keys.Unload then
        unload()
    elseif input.KeyCode == CONFIG.Keys.HideUI then
        frame.Visible = not frame.Visible
    end
end)

-- Anti-AFK: responde ao evento Idled do proprio Roblox (so dispara apos ~20 min parado).
connect(LocalPlayer.Idled, function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

-- Para tudo ao morrer/renascer para nao continuar movendo um personagem antigo.
connect(LocalPlayer.CharacterAdded, function()
    stopTween()
    State.target = nil
end)

connect(RunService.Heartbeat, function()
    statusLabel.Text = "Status: " .. State.status
    killsLabel.Text = "Abates: " .. State.kills
end)

env.__AscendiaFarm = { Unload = unload, Config = CONFIG, State = State }

if not table.find(CONFIG.PlaceIds, game.PlaceId) then
    warn(("[Ascendia Farm] PlaceId %d nao esta em CONFIG.PlaceIds. Confira se esta no jogo certo."):format(game.PlaceId))
end

print("[Ascendia Farm] Carregado. Use 'Escanear' primeiro, depois F6 para ligar.")
task.spawn(farmLoop)
