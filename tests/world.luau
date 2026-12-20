---------------- mundo simulado ----------------
-- Reproduz o que o video mostrou: botao "Attack" na tela, mobs "Slime-<GUID>", dica do quadro de quests.
local LocalPlayer = Instance.new("Player")
LocalPlayer.Name = "Tester"
LocalPlayer.Parent = Players
Players.LocalPlayer = LocalPlayer
INST[Players].extra.GetPlayerFromCharacter = function(_, m) if m == LocalPlayer.Character then return LocalPlayer end return nil end
INST[Players].extra.GetPlayers = function() return { LocalPlayer } end

local function newPart(name, pos, parent)
    local p = Instance.new("Part")
    p.Name = name
    p.Position = pos
    p.Parent = parent
    return p
end

local char = Instance.new("Model")
char.Name = "Tester"
local root = newPart("HumanoidRootPart", Vector3.new(0, 3, 0), char)
local hum = Instance.new("Humanoid")
hum.Parent = char
char.Parent = workspace
LocalPlayer.Character = char
local backpack = Instance.new("Backpack")
backpack.Parent = LocalPlayer
local spear = Instance.new("Tool")
spear.Name = "Spear"
spear.Parent = backpack
local playerGui = Instance.new("PlayerGui")
playerGui.Parent = LocalPlayer

local WORLD = { quest = nil, completed = 0, kills = 0, mobs = {}, guid = 0 }

local mobsFolder = Instance.new("Folder")
mobsFolder.Name = "Mobs"
mobsFolder.Parent = workspace

local function spawnMob(kind, pos)
    WORLD.guid += 1
    local m = Instance.new("Model")
    m.Name = ("%s-%08x-56e8-4bb8-ab36-%012x"):format(kind, WORLD.guid * 7919, WORLD.guid)
    local r = newPart("HumanoidRootPart", pos, m)
    m.PrimaryPart = r
    local h = Instance.new("Humanoid")
    h.MaxHealth = 30
    h.Health = 30
    h.Parent = m
    m.Parent = mobsFolder
    WORLD.mobs[m] = kind
    return m
end
for i = 1, 3 do spawnMob("Slime", Vector3.new(60 + i * 8, 3, 40)) end
spawnMob("Direwolf", Vector3.new(-120, 3, -60))

-- Quadro de quests com ProximityPrompt (o texto "Quest Board" e o que o hub procura)
local board = Instance.new("Model")
board.Name = "QuestBoard"
local boardPart = newPart("Board", Vector3.new(-30, 3, 10), board)
local prompt = Instance.new("ProximityPrompt")
prompt.ActionText = "Open"
prompt.ObjectText = "Quest Board"
prompt.MaxActivationDistance = 10
prompt.Parent = boardPart
board.Parent = workspace

-- HUD: botao Attack, dica, XP e rastreador de quests
local hud = Instance.new("ScreenGui")
hud.Name = "HUD"
hud.Parent = playerGui
local attackBtn = Instance.new("TextButton")
attackBtn.Name = "AttackButton"
attackBtn.Text = "Attack"
attackBtn.Parent = hud
local sheathe = Instance.new("TextButton")
sheathe.Text = "Sheathe"
sheathe.Parent = hud
local xpLabel = Instance.new("TextLabel")
xpLabel.Parent = hud
local hint = Instance.new("TextLabel")
hint.Text = "Follow the gold arrows to the quest board for your next quest"
hint.Parent = hud
local tracker = Instance.new("Frame")
tracker.Name = "QuestTracker"
tracker.Parent = hud

WORLD.xp, WORLD.xpMax, WORLD.xpTotal = 273, 546, 0
local function addXp(n)
    WORLD.xpTotal += n
    WORLD.xp += n
    while WORLD.xp >= WORLD.xpMax do WORLD.xp -= WORLD.xpMax end -- sobe de nivel (mesmo maximo, simplificado)
    xpLabel.Text = ("Xp. %d / %d"):format(WORLD.xp, WORLD.xpMax)
end
addXp(0)

-- Quadro: 4 ofertas, no maximo 3 ativas (regra informada pelo usuario). XP/abate: Wolf 150 > A 40 > B 25 > D 20.
WORLD.MAX_ACTIVE = 3
WORLD.offers = {
    { id = "A", title = "Slime Hunt", mob = "Slime", plural = "Slimes", max = 3, xp = 120 },
    { id = "B", title = "Slime Purge", mob = "Slime", plural = "Slimes", max = 8, xp = 200 },
    { id = "C", title = "Wolf Trouble", mob = "Direwolf", plural = "Direwolfs", max = 2, xp = 300 },
    { id = "D", title = "Slime Chores", mob = "Slime", plural = "Slimes", max = 5, xp = 100 },
}
WORLD.active = {}      -- lista de { offer, cur }
WORLD.acceptLog = {}   -- ids na ordem em que foram aceitos

local questUI = Instance.new("ScreenGui")
questUI.Name = "QuestUI"
questUI.Parent = playerGui
local qFrame = Instance.new("Frame")
qFrame.Visible = false
qFrame.Parent = questUI
local claimBtn = Instance.new("TextButton")
claimBtn.Text = "Claim Reward"
claimBtn.Parent = qFrame

local function isActive(offer)
    for _, a in ipairs(WORLD.active) do if a.offer == offer then return true end end
    return false
end

local trackerLabels = {}
local function refreshQuestLabel()
    for _, l in ipairs(trackerLabels) do l:Destroy() end
    table.clear(trackerLabels)
    for _, a in ipairs(WORLD.active) do
        local l = Instance.new("TextLabel")
        l.Text = ("Defeat %s %d/%d"):format(a.offer.plural, a.cur, a.offer.max)
        l.Parent = tracker
        table.insert(trackerLabels, l)
    end
    hint.Visible = #WORLD.active == 0
    WORLD.quest = WORLD.active[1] and { cur = WORLD.active[1].cur, max = WORLD.active[1].offer.max } or nil
end

for _, offer in ipairs(WORLD.offers) do
    local f = Instance.new("Frame")
    f.Name = "Offer" .. offer.id
    f.Parent = qFrame
    local t = Instance.new("TextLabel"); t.Text = offer.title; t.Parent = f
    local d = Instance.new("TextLabel"); d.Text = ("Defeat %d %s"):format(offer.max, offer.plural); d.Parent = f
    local r = Instance.new("TextLabel"); r.Text = ("Reward: %d XP"):format(offer.xp); r.Parent = f
    local b = Instance.new("TextButton"); b.Text = "Accept"; b.Parent = f
    offer.frame = f
    b.Activated:Connect(function()
        if not qFrame.Visible or isActive(offer) then return end
        if #WORLD.active >= WORLD.MAX_ACTIVE then SIM.acceptRefused = (SIM.acceptRefused or 0) + 1 return end
        table.insert(WORLD.active, { offer = offer, cur = 0 })
        table.insert(WORLD.acceptLog, offer.id)
        f.Visible = false
        refreshQuestLabel()
    end)
end

local function claimable()
    for i, a in ipairs(WORLD.active) do if a.cur >= a.offer.max then return i end end
    return nil
end

SIM.onPrompt = function(p)
    local d = (root.Position - boardPart.Position).Magnitude
    if p ~= prompt or d > prompt.MaxActivationDistance then
        SIM.promptTooFar = (SIM.promptTooFar or 0) + 1
        return
    end
    SIM.promptsOpened = (SIM.promptsOpened or 0) + 1
    qFrame.Visible = true
    for _, offer in ipairs(WORLD.offers) do offer.frame.Visible = not isActive(offer) end
    claimBtn.Visible = claimable() ~= nil
end
-- Claim entrega UMA quest completa e fecha o quadro (o hub precisa reabrir para a proxima)
claimBtn.Activated:Connect(function()
    local i = claimable()
    if i then
        local a = table.remove(WORLD.active, i)
        WORLD.completed += 1
        addXp(a.offer.xp)
    end
    qFrame.Visible = false
    refreshQuestLabel()
end)
refreshQuestLabel()

-- Outro jogador parado perto de um Slime (mob "disputado": o hub nao deve roubar)
local otherPlayer = Instance.new("Player")
otherPlayer.Name = "OutroJogador"
otherPlayer.Parent = Players
local otherChar = Instance.new("Model")
otherChar.Name = "OutroJogador"
newPart("HumanoidRootPart", Vector3.new(30, 3, 95), otherChar)
local oh = Instance.new("Humanoid"); oh.Parent = otherChar
otherChar.Parent = workspace
otherPlayer.Character = otherChar
INST[Players].extra.GetPlayerFromCharacter = function(_, m)
    if m == LocalPlayer.Character then return LocalPlayer end
    if m == otherChar then return otherPlayer end
    return nil
end
INST[Players].extra.GetPlayers = function() return { LocalPlayer, otherPlayer } end
WORLD.contestedMob = spawnMob("Slime", Vector3.new(30, 3, 100))
WORLD.contestedHits = 0

-- Botao Attack: precisa da arma na mao, de um mob a ate 8 studs e respeita o cooldown do "servidor"
SIM.attackCooldown = 0.2
attackBtn.Activated:Connect(function()
    SIM.attackPresses = (SIM.attackPresses or 0) + 1
    if SIM.buttonBroken then return end
    if spear.Parent ~= char then SIM.attackWithoutWeapon = (SIM.attackWithoutWeapon or 0) + 1 return end
    if SIM.lastAccepted and SIM.time - SIM.lastAccepted < SIM.attackCooldown then
        SIM.attackRejected = (SIM.attackRejected or 0) + 1 -- rapido demais: o servidor ignora (nao enfileira)
        return
    end
    local best, bestD = nil, 8 -- acerta so o mob mais perto (golpe de alvo unico)
    for m in pairs(WORLD.mobs) do
        local mr = m:FindFirstChild("HumanoidRootPart")
        local h = m:FindFirstChildOfClass("Humanoid")
        if mr and h and h.Health > 0 and (mr.Position - root.Position).Magnitude <= bestD then
            best, bestD = m, (mr.Position - root.Position).Magnitude
        end
    end
    if not best then SIM.attackMiss = (SIM.attackMiss or 0) + 1 return end
    SIM.lastAccepted = SIM.time
    local kind = WORLD.mobs[best]
    local mr = best:FindFirstChild("HumanoidRootPart")
    local h = best:FindFirstChildOfClass("Humanoid")
    if best == WORLD.contestedMob then WORLD.contestedHits += 1 end
    h.Health = math.max(0, h.Health - (SIM.dmgPerHit or 10))
    if h.Health <= 0 then
        WORLD.mobs[best] = nil
        WORLD.kills += 1
        WORLD.killsByKind[kind] = (WORLD.killsByKind[kind] or 0) + 1
        addXp(10)
        for _, a in ipairs(WORLD.active) do
            if a.offer.mob == kind and a.cur < a.offer.max then a.cur += 1 end
        end
        refreshQuestLabel()
        local pos = mr.Position
        local contested = best == WORLD.contestedMob
        task.delay(5, function()
            best:Destroy()
            local m2 = spawnMob(kind, pos + Vector3.new(6, 0, 0))
            if contested then WORLD.contestedMob = m2 end
        end)
    end
end)
WORLD.killsByKind = {}
SIM.render3d = true
INST[service("RunService")].extra.Set3dRenderingEnabled = function(_, v) SIM.render3d = v end

-- Mobs batem em quem esta perto e no mesmo nivel (alcance 6 na horizontal, 4 na vertical); vida regenera.
SIM.mobDps, SIM.damageTaken = 6, 0
local function worldStep(dt)
    if hum.Health <= 0 then return end
    local hit = false
    for m in pairs(WORLD.mobs) do
        local mr = m:FindFirstChild("HumanoidRootPart")
        if mr then
            local dx, dz = mr.Position.X - root.Position.X, mr.Position.Z - root.Position.Z
            if math.sqrt(dx * dx + dz * dz) < 6 and math.abs(mr.Position.Y - root.Position.Y) < 4 then hit = true end
        end
    end
    if hit then
        hum.Health = math.max(1, hum.Health - SIM.mobDps * dt)
        SIM.damageTaken += SIM.mobDps * dt
    else
        hum.Health = math.min(hum.MaxHealth, hum.Health + 2 * dt)
    end
end

local function runSim(seconds)
    local dt = 1 / 30
    local stop = SIM.time + seconds
    local heartbeat = service("RunService").Heartbeat
    while SIM.time < stop do
        SIM.time += dt
        if not SIM.freezeWorld then worldStep(dt) end
        heartbeat:Fire(dt)
        local ready, rest = {}, {}
        for _, th in ipairs(SIM.threads) do
            if th.wake <= SIM.time then table.insert(ready, th) else table.insert(rest, th) end
        end
        SIM.threads = rest
        for _, th in ipairs(ready) do
            if coroutine.status(th.co) == "suspended" then
                local ok, err = coroutine.resume(th.co)
                if not ok then report(tostring(err) .. "\n" .. debug.traceback(th.co)) end
            end
        end
    end
end

local function press(btn) -- simula toque num botao do hub
    btn.MouseButton1Click:Fire()
    runSim(0.1)
end
local function inputObj(kind, x, y, key)
    return { UserInputType = Enum.UserInputType[kind], Position = Vector3.new(x or 0, y or 0, 0), KeyCode = key or Enum.KeyCode.Unknown }
end
