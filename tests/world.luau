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

-- HUD: botao Attack, dica e rotulo da quest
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
local xp = Instance.new("TextLabel")
xp.Text = "Xp. 273 / 546"
xp.Parent = hud
local hint = Instance.new("TextLabel")
hint.Text = "Follow the gold arrows to the quest board for your next quest"
hint.Parent = hud
local questLabel = Instance.new("TextLabel")
questLabel.Visible = false
questLabel.Parent = hud

local questUI = Instance.new("ScreenGui")
questUI.Name = "QuestUI"
questUI.Parent = playerGui
local qFrame = Instance.new("Frame")
qFrame.Visible = false
qFrame.Parent = questUI
local acceptBtn = Instance.new("TextButton")
acceptBtn.Text = "Accept"
acceptBtn.Parent = qFrame
local claimBtn = Instance.new("TextButton")
claimBtn.Text = "Claim Reward"
claimBtn.Parent = qFrame

local function refreshQuestLabel()
    if WORLD.quest then
        questLabel.Text = ("Defeat Slimes %d/%d"):format(WORLD.quest.cur, WORLD.quest.max)
        questLabel.Visible = true
        hint.Visible = false
    else
        questLabel.Visible = false
        hint.Visible = true
    end
end

SIM.onPrompt = function(p)
    local d = (root.Position - boardPart.Position).Magnitude
    if p ~= prompt or d > prompt.MaxActivationDistance then
        SIM.promptTooFar = (SIM.promptTooFar or 0) + 1
        return
    end
    qFrame.Visible = true
    acceptBtn.Visible = WORLD.quest == nil
    claimBtn.Visible = WORLD.quest ~= nil and WORLD.quest.cur >= WORLD.quest.max
end
acceptBtn.Activated:Connect(function()
    if WORLD.quest == nil then WORLD.quest = { cur = 0, max = 3 } end
    qFrame.Visible = false
    refreshQuestLabel()
end)
claimBtn.Activated:Connect(function()
    if WORLD.quest and WORLD.quest.cur >= WORLD.quest.max then
        WORLD.completed += 1
        WORLD.quest = nil
    end
    qFrame.Visible = false
    refreshQuestLabel()
end)

-- Botao Attack: precisa da arma na mao e de um mob a ate 8 studs (validacao "do servidor")
attackBtn.Activated:Connect(function()
    SIM.attackPresses = (SIM.attackPresses or 0) + 1
    if SIM.buttonBroken then return end
    if spear.Parent ~= char then SIM.attackWithoutWeapon = (SIM.attackWithoutWeapon or 0) + 1 return end
    local best, bestD = nil, 8 -- acerta so o mob mais perto (golpe de alvo unico)
    for m in pairs(WORLD.mobs) do
        local mr = m:FindFirstChild("HumanoidRootPart")
        local h = m:FindFirstChildOfClass("Humanoid")
        if mr and h and h.Health > 0 and (mr.Position - root.Position).Magnitude <= bestD then
            best, bestD = m, (mr.Position - root.Position).Magnitude
        end
    end
    for m, kind in pairs(WORLD.mobs) do
        local mr = m:FindFirstChild("HumanoidRootPart")
        local h = m:FindFirstChildOfClass("Humanoid")
        if m == best then
            h.Health = math.max(0, h.Health - 10)
            if h.Health <= 0 then
                WORLD.mobs[m] = nil
                WORLD.kills += 1
                if WORLD.quest and kind == "Slime" and WORLD.quest.cur < WORLD.quest.max then
                    WORLD.quest.cur += 1
                    refreshQuestLabel()
                end
                local pos = mr.Position
                task.delay(5, function() m:Destroy(); spawnMob(kind, pos + Vector3.new(6, 0, 0)) end)
            end
            return
        end
    end
    SIM.attackMiss = (SIM.attackMiss or 0) + 1
end)

local function runSim(seconds)
    local dt = 1 / 30
    local stop = SIM.time + seconds
    local heartbeat = service("RunService").Heartbeat
    while SIM.time < stop do
        SIM.time += dt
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
