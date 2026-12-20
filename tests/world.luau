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
    m:SetAttribute("MobType", kind)
    if SIM.iframesAll then m:SetAttribute("IFramesUntil", 1000000 + SIM.time + 1000) end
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
    WORLD.damageMob(best)
end)

-- Dano num mob (servidor): abate, XP, progresso das quests pela tela e pelo sistema do jogo, respawn.
function WORLD.damageMob(best)
    local kind = WORLD.mobs[best]
    if not kind then return end
    local mr = best:FindFirstChild("HumanoidRootPart")
    local h = best:FindFirstChildOfClass("Humanoid")
    if best == WORLD.contestedMob then WORLD.contestedHits += 1 end
    SIM.lastCombatAt = SIM.time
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
        if WORLD.nativeKill then WORLD.nativeKill(kind) end
        -- renasce perto do ponto de origem (antes andava +6 a cada abate e, em testes longos, saia do mapa)
        local home = WORLD.home[best] or mr.Position
        local contested = best == WORLD.contestedMob
        local off = Vector3.new(((WORLD.kills % 3) - 1) * 6, 0, 0)
        task.delay(5, function()
            best:Destroy()
            local m2 = spawnMob(kind, home + (contested and Vector3.zero or off))
            WORLD.home[m2] = home
            if contested then WORLD.contestedMob = m2 end
        end)
    end
end
WORLD.killsByKind = {}
WORLD.spawnMob = spawnMob
WORLD.home = setmetatable({}, { __mode = "k" })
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
            -- boss (SIM.bossAoE): golpe em area de 14 st que pega tudo acima do chao (y=0) ate 30 st de altura
            if SIM.bossAoE and WORLD.mobs[m] == "Bramble" and math.sqrt(dx * dx + dz * dz) < 14
                and root.Position.Y + 2.5 > 0 and root.Position.Y < mr.Position.Y + 30 then
                SIM.bossHits = (SIM.bossHits or 0) + dt
                hit = true
            end
        end
    end
    if hit then
        hum.Health = math.max(1, hum.Health - SIM.mobDps * dt)
        SIM.damageTaken += SIM.mobDps * dt
        SIM.lastCombatAt = SIM.time
    else
        hum.Health = math.min(hum.MaxHealth, hum.Health + 2 * dt)
    end
end

---------------- sistemas nativos simulados (formato visto no script publico; valores inventados para o teste) ----------------
local RS = service("ReplicatedStorage")
local function folder(name, parent) local f = Instance.new("Folder"); f.Name = name; f.Parent = parent; return f end
local function module(name, parent, value)
    local m = Instance.new("ModuleScript"); m.Name = name; INST[m].extra.__module = value; m.Parent = parent; return m
end
local Modules = folder("Modules", RS)
local Controllers, Packages, Data = folder("Controllers", Modules), folder("Packages", Modules), folder("Data", Modules)

SIM.nativeEquipped = false
local Hitbox = {}
-- Consulta de golpe: caixa (size) em offset na frente do personagem; devolve mobs dentro, do mais perto ao mais longe.
function Hitbox.Spawn(character, config)
    SIM.hitboxQueries = (SIM.hitboxQueries or 0) + 1
    local r = character:FindFirstChild("HumanoidRootPart")
    local look = r.CFrame.LookVector
    local fwd = Vector3.new(look.X, 0, look.Z)
    fwd = fwd.Magnitude > 0 and fwd.Unit or Vector3.new(0, 0, -1)
    local center = r.Position + fwd * (-config.offset.Position.Z)
    local half = config.size / 2
    local list = {}
    for m in pairs(WORLD.mobs) do
        local mr = m:FindFirstChild("HumanoidRootPart")
        local d = mr.Position - center
        if math.abs(d.X) <= half.X and math.abs(d.Y) <= half.Y and math.abs(d.Z) <= half.Z then table.insert(list, m) end
    end
    table.sort(list, function(a, b)
        return (a:FindFirstChild("HumanoidRootPart").Position - r.Position).Magnitude < (b:FindFirstChild("HumanoidRootPart").Position - r.Position).Magnitude
    end)
    return list
end
local HitboxModule = { Spawn = Hitbox.Spawn }
module("HitboxController", Controllers, HitboxModule)
-- Classe de pedidos de rede (NetRay.Client.RequestClient): o golpe manda "Use" e, achando alvo, "HitConfirm".
local RequestClient = {}
RequestClient.handlers = {}
function RequestClient.Request(obj, data)
    SIM.reqLog = (SIM.reqLog or 0) + 1
    local h = RequestClient.handlers[obj.Name]
    if h then return h(data) end
    return true
end
local WeaponReqObj = { Name = "WeaponRequest" }
local Weapon = {}
function Weapon.Equip(_) SIM.nativeEquipped = true; SIM.nativeEquips = (SIM.nativeEquips or 0) + 1 end
function Weapon.Use()
    SIM.nativeUses = (SIM.nativeUses or 0) + 1
    if not SIM.nativeEquipped then return end
    if SIM.lastAccepted and SIM.time - SIM.lastAccepted < SIM.attackCooldown then
        SIM.attackRejected = (SIM.attackRejected or 0) + 1
        return
    end
    SIM.lastAccepted = SIM.time
    RequestClient.Request(WeaponReqObj, { Request = "Use" })
    local targets = HitboxModule.Spawn(char, { debugDuration = 0.3, size = Vector3.new(6, 6, 6), offset = CFrame.new(0, 0, -3) })
    if targets[1] then
        RequestClient.Request(WeaponReqObj, { Request = "HitConfirm" })
        SIM.nativeHits = (SIM.nativeHits or 0) + 1
        if not SIM.serverRejectsHits then WORLD.damageMob(targets[1]) end -- servidor pode recusar (distancia)
    else
        SIM.nativeMiss = (SIM.nativeMiss or 0) + 1
    end
end
module("WeaponController", Controllers, Weapon)
module("Stand", Controllers, { IsOut = function() return false end })
module("StateService", Packages, { Has = function(_, st) return st == "WeaponEquipped" and SIM.nativeEquipped end })

-- Dados do jogador
local PData = folder("Data", LocalPlayer)
local PQuests = folder("Quests", PData)
local Active, Taken = folder("Active", PQuests), folder("Taken", PQuests)
local Prog = folder("Progression", PData)
local LevelV = Instance.new("IntValue"); LevelV.Name = "Level"; LevelV.Value = 5; LevelV.Parent = Prog

-- Quests: 4 de matar validas (XP/abate: Wolf 150, Splatter 40, Purge 25, Chores 20), 1 de nivel alto, 1 de coletar
local Defs = {
    WolfTrouble = { Name = "Wolf Trouble", Objective = { Kind = "Defeat", Mob = "Direwolf", Count = 2 }, Tier = "A", LevelRequirement = 3, Rewards = { XP = 300 } },
    SlimeSplatter = { Name = "Slime Splatter", Objective = { Kind = "Defeat", Mob = "Slime", Count = 3 }, Tier = "B", LevelRequirement = 1, Rewards = { XP = 120 } },
    SlimePurge = { Name = "Slime Purge", Objective = { Kind = "Defeat", Mob = "Slime", Count = 8 }, Tier = "B", LevelRequirement = 1, Rewards = { XP = 200 } },
    SlimeChores = { Name = "Slime Chores", Objective = { Kind = "Defeat", Mob = "Slime", Count = 5 }, Tier = "F", LevelRequirement = 1, Rewards = { XP = 100 } },
    EliteHunt = { Name = "Elite Hunt", Objective = { Kind = "Defeat", Mob = "Slime", Count = 1 }, Tier = "S", LevelRequirement = 50, Rewards = { XP = 9999 } },
    GatherHerbs = { Name = "Gather Herbs", Objective = { Kind = "Collect", Item = "Herb", Count = 1 }, Tier = "S", LevelRequirement = 1, Rewards = { XP = 9999 } },
    GhostHunt = { Name = "Ghost Hunt", Objective = { Kind = "Defeat", Mob = "Ghost", Count = 1 }, Tier = "B", LevelRequirement = 1, Rewards = { XP = 500 } },
    -- quest de miniboss (so aparece em MinibossOffers da hora; nivel alto, que o jogo ignora para boss)
    BossHunt = { Name = "Bramble Hunt", Miniboss = true, Objective = { Kind = "Defeat", Mob = "Bramble", Count = 1 }, Tier = "A", LevelRequirement = 40, Rewards = { XP = 800 } },
}
local QuestsMod = {
    Definitions = Defs, Floor = 1, MaxActive = 3, BoardReach = 12,
    Boards = { Forest = { Floor = 1 } },
    Window = function(t) return math.floor(t / 60) end, -- ofertas renovam a cada minuto (no teste)
    Offers = function(_, boardId)
        if boardId ~= "Forest" or SIM.noOffers then return {} end
        return { "SlimeChores", "SlimePurge", "EliteHunt", "GatherHerbs", "SlimeSplatter", "WolfTrouble" }
    end,
    BoardModels = function() return { Forest = board } end,
    MinibossHour = function(t) return math.floor(t / 3600) end,
    MinibossOffers = function(_, boardId)
        if boardId ~= "Forest" or not SIM.bossOffer then return {} end
        return { "BossHunt" }
    end,
}
module("Quests", Data, QuestsMod)
module("Mobs", Data, { GetByName = function(n) if n == "Bramble" then return { miniboss = true } end return { name = n } end })
WORLD.abandonLog, SIM.finishAllViolations = {}, 0
WORLD.nativeTakeLog, SIM.nativeRefused, WORLD.nativeCompleted = {}, 0, 0
local function promise(reply)
    return { andThen = function(self, ok) task.delay(0.3, function() ok(reply) end) return self end }
end
local Net = {}
function Net:RegisterRequestEvent(name)
    if name ~= "Quests" then return nil end
    return { Request = function(_, data)
        local def = Defs[data.Id]
        local occupied = #Active:GetChildren()
        local reply
        if (root.Position - boardPart.Position).Magnitude > QuestsMod.BoardReach then
            reply = { ok = false, message = "You must be at the quest board" }
        elseif data.Action == "Abandon" then
            local v = Active:FindFirstChild(data.Id)
            if v then v:Destroy(); table.insert(WORLD.abandonLog, data.Id); reply = { ok = true }
            else reply = { ok = false, message = "Not active" } end
        elseif data.Action ~= "Take" or not def or Active:FindFirstChild(data.Id) or occupied >= QuestsMod.MaxActive
            or (def.LevelRequirement > LevelV.Value and not def.Miniboss) then
            reply = { ok = false, message = "Cannot take quest" }
        else
            -- "terminar todas antes de voltar": pegar quest com outra ja andando (e nao completa) e violacao,
            -- menos quando e a de boss (prioridade pedida)
            for _, a in ipairs(Active:GetChildren()) do
                local d = Defs[a.Name]
                if a.Value > 0 and a.Value < d.Objective.Count and not def.Miniboss then
                    SIM.finishAllViolations += 1
                    SIM.lastViolation = ("%s com %s em %d/%d"):format(data.Id, a.Name, a.Value, d.Objective.Count)
                end
            end
            local v = Instance.new("IntValue"); v.Name = data.Id; v.Value = 0; v.Parent = Active
            local t = Taken:FindFirstChild(data.Id) or Instance.new("IntValue")
            t.Name = data.Id
            t.Value = def.Miniboss and -QuestsMod.MinibossHour(workspace:GetServerTimeNow()) or QuestsMod.Window(workspace:GetServerTimeNow())
            t.Parent = Taken
            table.insert(WORLD.nativeTakeLog, data.Id)
            reply = { ok = true }
        end
        if not reply.ok then SIM.nativeRefused += 1; SIM.lastRefusal = reply.message end
        return promise(reply)
    end }
end
local netModule = module("NetRay", Packages, Net)
module("RequestClient", folder("Client", netModule), RequestClient)
-- Abate conta nas quests do jogo; completa sozinha (entrega automatica, como o script publico supoe)
WORLD.nativeKill = function(kind)
    for _, v in ipairs(Active:GetChildren()) do
        local def = Defs[v.Name]
        if SIM.chestMode and def.Objective.Mob == kind then
            v.Value += 1 -- como no video da v7: a quest completa fica na lista e o numero continua subindo
        elseif def.Objective.Mob == kind and v.Value < def.Objective.Count then
            v.Value += 1
            if v.Value >= def.Objective.Count then
                task.delay(0.5, function()
                    if v.Parent then v:Destroy(); WORLD.nativeCompleted += 1; addXp(def.Rewards.XP) end
                end)
            end
        end
    end
end
-- Modo bau (SIM.chestMode): a quest completa so sai da lista quando o bau dela e aberto, e o bau so aparece
-- depois de 5 s fora de combate (sem bater e sem apanhar), perto do jogador. Um bau de outro jogador fica no mapa.
LocalPlayer.UserId = 4242
QuestsMod.ChestReach = 10
QuestsMod.SecondsLeft = function(t) return 60 - (t % 60) end
local ChestFolder = folder("QuestChests", workspace)
SIM.lastCombatAt, SIM.chestsOpened, SIM.chestRefused, SIM.foreignChestRequests = -100, 0, 0, 0
WORLD.chestFor, WORLD.chestN = {}, 0
local function newChest(owner, pos, questId)
    WORLD.chestN += 1
    local m = Instance.new("Model")
    m.Name = "QuestChest"
    local p = newPart("Lid", pos, m)
    m.PrimaryPart = p
    m:SetAttribute("OwnerUserId", owner)
    m:SetAttribute("ChestId", "C" .. WORLD.chestN)
    m:SetAttribute("SpawnedAt", workspace:GetServerTimeNow())
    m.Parent = ChestFolder
    if questId then WORLD.chestFor[questId] = m end
    return m
end
newChest(777, Vector3.new(-20, 3, 14), nil) -- bau de outro jogador, perto do quadro
WORLD.chestTick = function()
    if not SIM.chestMode or SIM.chestNever then return end
    if SIM.time - SIM.lastCombatAt < 5 then return end
    for _, v in ipairs(Active:GetChildren()) do
        local def = Defs[v.Name]
        if v.Value >= def.Objective.Count and not (WORLD.chestFor[v.Name] and WORLD.chestFor[v.Name].Parent) then
            newChest(LocalPlayer.UserId, root.Position + Vector3.new(5, -2, 0), v.Name)
        end
    end
end
local ChestNet = { Request = function(_, data)
    local reply
    local target
    for _, m in ipairs(ChestFolder:GetChildren()) do if m:GetAttribute("ChestId") == data.Id then target = m end end
    if not target then
        reply = { ok = false, message = "No chest" }
    elseif target:GetAttribute("OwnerUserId") ~= LocalPlayer.UserId then
        SIM.foreignChestRequests += 1
        reply = { ok = false, message = "Not your chest" }
    elseif (target.PrimaryPart.Position - root.Position).Magnitude > QuestsMod.ChestReach then
        reply = { ok = false, message = "Too far" }
    elseif workspace:GetServerTimeNow() - target:GetAttribute("SpawnedAt") < 2 then
        reply = { ok = false, message = "Too early" }
    else
        for id, m in pairs(WORLD.chestFor) do
            if m == target then
                local v = Active:FindFirstChild(id)
                if v then v:Destroy(); WORLD.nativeCompleted += 1; addXp(Defs[id].Rewards.XP) end
                WORLD.chestFor[id] = nil
            end
        end
        target:Destroy()
        SIM.chestsOpened += 1
        reply = { ok = true }
    end
    if not reply.ok then SIM.chestRefused += 1; SIM.lastChestRefusal = reply.message end
    return promise(reply)
end }
-- Armas (formato inventado para o teste: o jogo real nao foi medido). Perfil por Data.Weapons.GetByName;
-- equipada em Player.Data.Equipment.Weapon; inventario em Player.Data.Inventory; troca pelo pedido "Inventory".
local WeaponDefs = {
    Spear = { Damage = 8, LevelRequirement = 1 },
    ["Iron Sword"] = { Damage = 14, AttackSpeed = 50, LevelRequirement = 1 },
    ["Steel Sword"] = { Damage = 22, LevelRequirement = 3 },
    ["Hunter Bow"] = { Damage = 40, Projectile = { Range = 120 } },
    ["Kings Blade"] = { Damage = 99, LevelRequirement = 60 },
    ["Rune Sword"] = { Damage = 30 },
}
module("Weapons", Data, { GetByName = function(n) return WeaponDefs[n] end })
local Equipment = folder("Equipment", PData)
local EquippedV = Instance.new("StringValue"); EquippedV.Name = "Weapon"; EquippedV.Value = "Spear"; EquippedV.Parent = Equipment
local Inventory = folder("Inventory", PData)
WORLD.equipped, WORLD.inventory, SIM.equipRequests = EquippedV, Inventory, 0
local InventoryReq = setmetatable({ Name = "Inventory" }, { __index = RequestClient })
RequestClient.handlers.Inventory = function(data)
    SIM.equipRequests += 1
    local reply = { ok = false, message = "Not owned" }
    if data.Action == "Equip" and type(data.Item) == "string" and Inventory:FindFirstChild(data.Item) then
        EquippedV.Value = data.Item
        reply = { ok = true }
    end
    return promise(reply)
end
-- o jogador troca de arma pela tela do inventario (passa pela classe de pedidos, como o jogo)
WORLD.playerEquip = function(name) return InventoryReq:Request({ Action = "Equip", Item = name }) end
WORLD.giveWeapon = function(name) local f = Instance.new("Folder"); f.Name = name; f.Parent = Inventory; return f end
local baseRegister = Net.RegisterRequestEvent
function Net:RegisterRequestEvent(name, opts)
    if name == "QuestChest" then return ChestNet end
    if name == "Inventory" then return InventoryReq end
    return baseRegister(self, name, opts)
end

SIM.maxNativeActive = 0
WORLD.nativeActiveCount = function() return #Active:GetChildren() end
-- pontos de spawn por mob
local QA = folder("QuestAreas", RS)
local wolfArea = folder("Direwolf", QA)
local wp = Instance.new("Vector3Value"); wp.Value = Vector3.new(-120, 3, -60); wp.Parent = wolfArea

-- M1 do PC: clique do mouse no mundo ataca (caixa na frente, cooldown); clique em cima de interface e ignorado.
SIM.clicksOnHub, SIM.m1Hits = 0, 0
SIM.onMouseDown = function(x, y)
    if not SIM.pcMode then return end
    local r = SIM.hubRect
    if r and x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then SIM.clicksOnHub += 1 return end
    if spear.Parent ~= char then return end
    if SIM.lastAccepted and SIM.time - SIM.lastAccepted < SIM.attackCooldown then return end
    SIM.lastAccepted = SIM.time
    local targets = HitboxModule.Spawn(char, { debugDuration = 0.3, size = Vector3.new(6, 6, 6), offset = CFrame.new(0, 0, -3) })
    if targets[1] then SIM.m1Hits += 1; WORLD.damageMob(targets[1]) end
end

-- Barreiras (paredes/penhascos) para o raycast e para o "servidor" que segura o personagem fora delas.
-- SIM.walls = { { min = V3, max = V3, invisible = bool } }; invisivel = o raycast nao ve (barreira sem forma).
SIM.walls = {}
local function segBox(o, d, mn, mx)
    local tmin, tmax = 0, 1
    for _, ax in ipairs({ "X", "Y", "Z" }) do
        local oo, dd, lo, hi = o[ax], d[ax], mn[ax], mx[ax]
        if math.abs(dd) < 1e-9 then
            if oo < lo or oo > hi then return nil end
        else
            local t1, t2 = (lo - oo) / dd, (hi - oo) / dd
            if t1 > t2 then t1, t2 = t2, t1 end
            tmin, tmax = math.max(tmin, t1), math.min(tmax, t2)
            if tmin > tmax then return nil end
        end
    end
    return tmin
end
INST[workspace].extra.Raycast = function(_, origin, dir, params)
    SIM.raycasts = (SIM.raycasts or 0) + 1
    local best
    for _, w in ipairs(SIM.walls) do
        if not w.invisible then
            local t = segBox(origin, dir, w.min, w.max)
            if t and (not best or t < best) then best = t end
        end
    end
    -- chao em y = 0 (so para raios que descem)
    if dir.Y < 0 and origin.Y > 0 and origin.Y + dir.Y < 0 then
        local t = origin.Y / -dir.Y
        if not best or t < best then best = t end
    end
    return best and { Position = origin + dir * best } or nil
end
WORLD.insideWall = function(p, pad)
    for _, w in ipairs(SIM.walls) do
        if p.X >= w.min.X - pad and p.X <= w.max.X + pad and p.Y >= w.min.Y - pad and p.Y <= w.max.Y + pad
            and p.Z >= w.min.Z - pad and p.Z <= w.max.Z + pad then return true end
    end
    return false
end

-- Modo forte na tecla H (inventado para o teste): a tecla LIGA e DESLIGA; ligado 20 s, depois 15 s de recarga.
-- O estado aparece no atributo "HMode" do personagem (nome que o hub nao conhece: tem que aprender).
SIM.hModeOn, SIM.hModeOff, SIM.hPresses, SIM.hModeReadyAt = 0, 0, 0, 0
SIM.onKey = function(down, name)
    if not down or name ~= "H" then return end
    SIM.hPresses += 1
    if char:GetAttribute("HMode") then
        char:SetAttribute("HMode", false) -- apertar de novo DESLIGA (o que o hub nao pode fazer)
        SIM.hModeOff += 1
        return
    end
    if SIM.time < SIM.hModeReadyAt then return end
    char:SetAttribute("HMode", true)
    SIM.hModeOn += 1
    local myOn = SIM.hModeOn
    task.delay(20, function()
        if SIM.hModeOn == myOn and char:GetAttribute("HMode") then
            char:SetAttribute("HMode", false)
            SIM.hModeReadyAt = SIM.time + 15
        end
    end)
end

local function runSim(seconds)
    local dt = 1 / 30
    local stop = SIM.time + seconds
    local heartbeat = service("RunService").Heartbeat
    while SIM.time < stop do
        SIM.time += dt
        service("RunService").Stepped:Fire(SIM.time, dt)
        if SIM.physicsHook then SIM.physicsHook() end
        if not SIM.freezeWorld then worldStep(dt); if WORLD.chestTick then WORLD.chestTick() end end
        heartbeat:Fire(dt)
        if SIM.pinPos then root.CFrame = CFrame.new(SIM.pinPos) end -- servidor puxando o personagem de volta
        -- servidor com a fisica do personagem: nunca deixa entrar na parede (o noclip do cliente nao vale)
        if #SIM.walls > 0 then
            if WORLD.insideWall(root.Position, 1.5) then
                SIM.wallPushes = (SIM.wallPushes or 0) + 1
                if SIM.lastFree then root.CFrame = CFrame.new(SIM.lastFree) end
            else
                SIM.lastFree = root.Position
            end
        end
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
