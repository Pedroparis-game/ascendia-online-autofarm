--[[
    Ascendia Hub v2 - arquivo unico (cole no executor; sem dependencias externas)
    Jogo: https://www.roblox.com/games/99739404483021/Ascendia-Online  (Joycade Studios)

    FILOSOFIA: nada de nomes de remote/pasta inventados. Tudo que depende do jogo e
    APRENDIDO em runtime (aba "Aprender"): um spy grava as chamadas de remote que o
    proprio jogo faz quando VOCE ataca / aceita quest / rola / resgata codigo, e voce
    liga cada chamada a uma funcao do hub. Pastas (inimigos, drops), NPC de quest e
    portal tambem sao aprendidos e salvos em AscendiaHub/config.json (writefile).

    CONFIRMADO por fontes publicas (dez/2026): place ID; Floor 1 The Forest, Floor 2
    The Tundra; Quest Board; codigos (sensiveis a maiusculas) resgatados na aba Destiny;
    racas Cyborg/Viltrumite/Demon/Angel/Dwarf; linhagens Gojo/Otsutsuki/Hanma;
    bencaos Sin of Wrath/Godspeed/Sunshine; nomes de bosses; Vespera com 14.000 HP.
    NAO CONFIRMADO: todos os remotes, pastas do Workspace, layout da GUI, teclas de
    skill, tabela de quests, validacao do servidor. Ver README.

    Teclas: F6 farm | End descarrega | RightControl esconde a janela.
]]

------------------------------------------------------------------------------------------------
-- CONFIG padrao (valores salvos em AscendiaHub/config.json sobrescrevem estes)
------------------------------------------------------------------------------------------------
local DEFAULT_CONFIG = {
    Version = 2,
    PlaceIds = { 99739404483021 }, -- confirmado: link oficial do jogo

    Farm = {
        TargetNames = {},  -- vazio = qualquer NPC com Humanoid (filtro parcial por nome do Model)
        IgnoreNames = { "Quest", "Merchant", "Shop", "Board", "Dummy", "Npc", "NPC" },
        EnemyFolder = nil, -- caminho aprendido (botao "Achar pasta de inimigos")
        MaxTargetDistance = 300,
        AttackRange = 9,
        StandOffset = 5,
        AttackMode = "Tool", -- usado so quando NAO ha binding "Attack": "Tool" | "Click"
        WeaponName = nil,
        TargetTimeout = 35,
        AttackDelay = { mean = 0.26, sd = 0.06, min = 0.16, max = 0.45 },
    },
    Skills = {
        Enabled = false,
        Keys = {}, -- teclas reais do jogo (desconhecidas), ex.: { "Q", "E" }
        Cooldown = { mean = 9, sd = 2.5, min = 5, max = 16 }, -- desconhecido: ajuste ao jogo
    },
    Loot = {
        Enabled = false,
        Folder = nil, -- aprendido em "Analisar drops recentes"
        Names = {},   -- aprendido idem
        Radius = 40,
        UseTouch = false, -- firetouchinterest (mais arriscado); padrao: caminhar ate o drop
    },
    Quest = {
        Enabled = false,
        NpcPath = nil, NpcPos = nil, -- aprendido em "Gravar NPC de quest"
        KillsPerCycle = 0,            -- 0 = usa so o tempo abaixo
        TurnInEvery = { mean = 180, sd = 40, min = 90, max = 300 },
    },
    Floor = {
        AutoEnabled = false,
        MinLevel = 0, -- 0 = nunca automatico
        PortalPos = nil,
    },
    Roll = {
        Targets = { Race = {}, Lineage = {}, Blessing = {} },
        MaxSpins = 10, -- spins custam recurso: limite baixo por padrao
        Delay = { mean = 2.4, sd = 0.5, min = 1.6, max = 4 },
    },
    Codes = {
        Redeemed = {}, -- codigos ja tentados (salvo)
    },
    ESP = {
        Mobs = false, Loot = false, Bosses = false,
        MaxDistance = 500,
        BossHealth = 5000,
    },
    Craft = { Count = 1, Delay = { mean = 2.2, sd = 0.5, min = 1.5, max = 4 } },
    Move = {
        TweenSpeedFactor = 1.1,
        MaxTweenDistance = 200,
        SpeedMultiplier = 1.0, -- 1 = nao mexe no WalkSpeed
        AutoMount = false,
    },
    Human = {
        MicroPause = { chance = 0.07, mean = 1.6, sd = 0.7, min = 0.5, max = 4 },
        BreakEveryMin = 9 * 60, BreakEveryMax = 17 * 60,
        BreakLengthMin = 25, BreakLengthMax = 90,
    },
    Safety = {
        LowHealthPercent = 30,
        ResumeHealthPercent = 85,
        PlayerNearPause = 0,
        RemoteBudgetPerSec = 5,
    },
    Keys = { Toggle = "F6", Unload = "End", HideUI = "RightControl" },
    Bindings = {},
}

-- Codigos ativos listados por destructoid.com em dez/2026 (nao persistidos: atualizam com o script).
local CODES = {
    "GoatedCommunity", "FLOOR3HYPE", "MOVIENIGHT", "FINALRESTART", "SORRYFORRESTART",
    "KELIKRBX", "Subaru", "Sunshine", "WhoDecidedThat", "FADE", "Rework", "Wrath",
    "400CCU", "500CCU",
}

-- Nomes de bosses citados nas wikis de fas (nome de exibicao; o nome do Model pode diferir).
local BOSS_NAMES = {
    "Vespera", "Gloomweaver", "Lord of Cinder", "Moonfang", "Tyrant", "Seaside Butcher",
    "Vorgath", "Bramwell", "Cairn Warden", "Raider Captain", "Glacius", "Vaelrime",
    "Rimefang", "Ulgrim", "Skaldris", "Crimson Knight", "Tusk", "Sin of Pride",
}

local FEATURES = {
    "Attack", "Skill1", "Skill2", "Skill3", "Skill4",
    "QuestAccept", "QuestTurnIn", "FloorUp",
    "RollRace", "RollLineage", "RollBlessing", "RedeemCode",
    "Collect", "Craft", "Mount",
}
-- Que argumentos sao trocados na hora de repetir a chamada.
local FEATURE_RULES = {
    Attack = { target = true }, Skill1 = { target = true }, Skill2 = { target = true },
    Skill3 = { target = true }, Skill4 = { target = true },
    Collect = { loot = true }, RedeemCode = { code = true },
}
-- Intervalo minimo entre duas chamadas da mesma funcao (segundos).
local FEATURE_MIN_INTERVAL = {
    Attack = 0.15, Skill1 = 1, Skill2 = 1, Skill3 = 1, Skill4 = 1,
    RedeemCode = 2.5, RollRace = 1.5, RollLineage = 1.5, RollBlessing = 1.5,
    Collect = 0.4,
}

------------------------------------------------------------------------------------------------
-- Servicos
------------------------------------------------------------------------------------------------
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local PathfindingService = game:GetService("PathfindingService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.__AscendiaHub and env.__AscendiaHub.Unload then pcall(env.__AscendiaHub.Unload) end
if env.__AscendiaFarm and env.__AscendiaFarm.Unload then pcall(env.__AscendiaFarm.Unload) end

local State = {
    running = true,
    farming = false,
    status = "Parado",
    kills = 0,
    killsSinceQuest = 0,
    questAccepted = false,
    nextTurnInAt = 0,
    nextBreakAt = 0,
    floorDone = false,
    rolling = {},
    redeeming = false,
    crafting = false,
    manual = false,
    connections = {},
    activeTween = nil,
    mountedChar = nil,
    log = {}, -- mensagens curtas para a UI
}

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(State.connections, c)
    return c
end

local function notify(msg)
    print("[Ascendia Hub] " .. msg)
    table.insert(State.log, 1, os.date("%H:%M:%S") .. " " .. msg)
    if #State.log > 6 then table.remove(State.log) end
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Ascendia Hub", Text = msg, Duration = 4 })
    end)
end

------------------------------------------------------------------------------------------------
-- Utilidades puras
------------------------------------------------------------------------------------------------
local rng = Random.new()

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

local function isArray(t)
    local count = 0
    for _ in pairs(t) do count += 1 end
    return count == #t, #t
end

local function deepCopy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = deepCopy(v) end
    return out
end

-- Mescla src em dst. Tabelas-dicionario nao vazias sao mescladas; listas sao substituidas.
local function deepMerge(dst, src)
    for k, v in pairs(src) do
        local d = dst[k]
        if type(v) == "table" and type(d) == "table" and next(d) ~= nil and not isArray(d) and not isArray(v) then
            deepMerge(d, v)
        else
            dst[k] = v
        end
    end
end

local function parseList(text)
    local list = {}
    for item in string.gmatch(text or "", "[^,]+") do
        local s = string.match(item, "^%s*(.-)%s*$")
        if s ~= "" then table.insert(list, s) end
    end
    return list
end

local function nameMatches(name, list)
    local lower = string.lower(name)
    for _, pat in ipairs(list) do
        if string.find(lower, string.lower(pat), 1, true) then return true end
    end
    return false
end

local function findAnyIn(text, list)
    local lower = string.lower(text)
    for _, pat in ipairs(list) do
        if pat ~= "" and string.find(lower, string.lower(pat), 1, true) then return pat end
    end
    return nil
end

------------------------------------------------------------------------------------------------
-- Config persistente
------------------------------------------------------------------------------------------------
local CONFIG = deepCopy(DEFAULT_CONFIG)
local CONFIG_DIR, CONFIG_FILE = "AscendiaHub", "AscendiaHub/config.json"
local canSave = type(writefile) == "function" and type(readfile) == "function"
local configDirty = false

local function markDirty() configDirty = true end

local function loadConfig()
    if not canSave or type(isfile) ~= "function" or not isfile(CONFIG_FILE) then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CONFIG_FILE)) end)
    if ok and type(data) == "table" and data.Version == DEFAULT_CONFIG.Version then
        deepMerge(CONFIG, data)
        CONFIG.PlaceIds = deepCopy(DEFAULT_CONFIG.PlaceIds)
    elseif ok then
        warn("[Ascendia Hub] config.json de outra versao ignorado.")
    end
end

local function saveConfig()
    if not canSave then return false end
    local ok, err = pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CONFIG_DIR) then
            makefolder(CONFIG_DIR)
        end
        writefile(CONFIG_FILE, HttpService:JSONEncode(CONFIG))
    end)
    if not ok then warn("[Ascendia Hub] Falha ao salvar config: " .. tostring(err)) end
    configDirty = false
    return ok
end

loadConfig()

------------------------------------------------------------------------------------------------
-- Codec: serializa argumentos de remote para JSON e reconstroi na hora de repetir
------------------------------------------------------------------------------------------------
local Codec = {}

function Codec.instancePath(inst)
    if typeof(inst) ~= "Instance" or inst == game then return nil end
    local parts = {}
    local cur = inst
    while cur.Parent ~= game do
        if cur.Parent == nil then return nil end
        table.insert(parts, 1, cur.Name)
        cur = cur.Parent
    end
    table.insert(parts, 1, cur.ClassName)
    return parts
end

function Codec.resolvePath(parts)
    if type(parts) ~= "table" or #parts == 0 then return nil end
    local ok, cur = pcall(game.GetService, game, parts[1])
    if not ok or not cur then cur = game:FindFirstChildOfClass(parts[1]) end
    for i = 2, #parts do
        if not cur then return nil end
        cur = cur:FindFirstChild(parts[i])
    end
    return cur
end

function Codec.pathString(parts)
    return parts and table.concat(parts, ".") or "(nenhum)"
end

function Codec.encode(v, depth)
    depth = depth or 0
    if depth > 8 then return { __t = "unsupported", why = "profundidade" } end
    if v == nil then return { __t = "nil" } end
    local t = typeof(v)
    if t == "boolean" or t == "string" then return v end
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return { __t = "num", s = tostring(v) } end
        return v
    end
    if t == "table" then
        local arr, n = isArray(v)
        local items = {}
        if arr then
            for i = 1, n do items[i] = Codec.encode(v[i], depth + 1) end
        else
            for k, val in pairs(v) do
                table.insert(items, { k = Codec.encode(k, depth + 1), v = Codec.encode(val, depth + 1) })
            end
        end
        return { __t = "tbl", a = arr, items = items }
    end
    if t == "Vector3" then return { __t = "V3", x = v.X, y = v.Y, z = v.Z } end
    if t == "Vector2" then return { __t = "V2", x = v.X, y = v.Y } end
    if t == "CFrame" then return { __t = "CF", c = { v:GetComponents() } } end
    if t == "Color3" then return { __t = "C3", r = v.R, g = v.G, b = v.B } end
    if t == "EnumItem" then return { __t = "Enum", e = tostring(v.EnumType), n = v.Name } end
    if t == "Instance" then
        local p = Codec.instancePath(v)
        if p then return { __t = "Inst", p = p } end
        return { __t = "unsupported", why = "Instance fora da arvore: " .. v.Name }
    end
    return { __t = "unsupported", why = "tipo " .. t }
end

function Codec.hasUnsupported(e)
    if type(e) ~= "table" then return nil end
    if e.__t == "unsupported" then return e.why or "?" end
    if e.__t == "tbl" then
        for _, item in ipairs(e.items) do
            local why
            if e.a then
                why = Codec.hasUnsupported(item)
            else
                why = Codec.hasUnsupported(item.k) or Codec.hasUnsupported(item.v)
            end
            if why then return why end
        end
    end
    return nil
end

local function targetRoot(model)
    return model and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart)
end

-- Retorna valor, ok. ok=false aborta a chamada (nunca dispara remote com argumento errado).
function Codec.decode(e, ctx)
    if type(e) ~= "table" then return e, true end
    local t = e.__t
    if t == "nil" then return nil, true end
    if t == "num" then return tonumber(e.s), true end
    if t == "tbl" then
        local out = {}
        if e.a then
            for i, item in ipairs(e.items) do
                local v, ok = Codec.decode(item, ctx)
                if not ok then return nil, false end
                out[i] = v
            end
        else
            for _, item in ipairs(e.items) do
                local k, okK = Codec.decode(item.k, ctx)
                local v, okV = Codec.decode(item.v, ctx)
                if not (okK and okV) or k == nil then return nil, false end
                out[k] = v
            end
        end
        return out, true
    end
    if t == "V3" then return Vector3.new(e.x, e.y, e.z), true end
    if t == "V2" then return Vector2.new(e.x, e.y), true end
    if t == "CF" then return CFrame.new(table.unpack(e.c)), true end
    if t == "C3" then return Color3.new(e.r, e.g, e.b), true end
    if t == "Enum" then
        local ok, item = pcall(function() return Enum[e.e][e.n] end)
        return item, ok and item ~= nil
    end
    if t == "Inst" then
        local inst = Codec.resolvePath(e.p)
        return inst, inst ~= nil
    end
    if t == "Target" then
        local cur = ctx and ctx.target
        if not cur then return nil, false end
        for _, name in ipairs(e.sub or {}) do
            cur = cur:FindFirstChild(name)
            if not cur then return nil, false end
        end
        return cur, true
    end
    if t == "TargetPos" or t == "TargetCF" then
        local root = ctx and targetRoot(ctx.target)
        if not root then return nil, false end
        return (t == "TargetPos") and root.Position or root.CFrame, true
    end
    if t == "Loot" then return ctx and ctx.loot, ctx ~= nil and ctx.loot ~= nil end
    if t == "Code" then return ctx and ctx.code, ctx ~= nil and ctx.code ~= nil end
    return nil, false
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

-- Nivel lido em runtime: leaderstats ou atributos com "level"/"lvl" no nome (nome real nao confirmado).
local function readLevel()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if (v:IsA("IntValue") or v:IsA("NumberValue")) and nameMatches(v.Name, { "level", "lvl" }) then
                return v.Value, "leaderstats." .. v.Name
            end
        end
    end
    for name, value in pairs(LocalPlayer:GetAttributes()) do
        if type(value) == "number" and nameMatches(name, { "level", "lvl" }) then
            return value, "atributo " .. name
        end
    end
    return nil, nil
end

------------------------------------------------------------------------------------------------
-- Rastreamento de Humanoids e drops (para mobs, ESP e aprendizado)
------------------------------------------------------------------------------------------------
local humanoidSet = {}
local recentAdds = {} -- { inst, t } de partes/models que surgiram (para aprender drops)
local lootSet = {}

local function trackAdd(inst)
    if inst:IsA("Humanoid") then
        humanoidSet[inst] = true
        return
    end
    if #CONFIG.Loot.Names > 0 and (inst:IsA("BasePart") or inst:IsA("Model"))
        and nameMatches(inst.Name, CONFIG.Loot.Names) then
        lootSet[inst] = true
    end
end

for _, d in ipairs(workspace:GetDescendants()) do trackAdd(d) end
connect(workspace.DescendantAdded, function(inst)
    trackAdd(inst)
    if inst:IsA("BasePart") or inst:IsA("Model") then
        local char = LocalPlayer.Character
        if char and inst:IsDescendantOf(char) then return end
        table.insert(recentAdds, { inst = inst, t = os.clock() })
        if #recentAdds > 400 then table.remove(recentAdds, 1) end
    end
end)
connect(workspace.DescendantRemoving, function(inst)
    humanoidSet[inst] = nil
    lootSet[inst] = nil
end)

local function rebuildLootSet()
    table.clear(lootSet)
    if #CONFIG.Loot.Names == 0 then return end
    for _, d in ipairs(workspace:GetDescendants()) do
        if (d:IsA("BasePart") or d:IsA("Model")) and nameMatches(d.Name, CONFIG.Loot.Names) then lootSet[d] = true end
    end
end

local folderCache = { key = nil, inst = nil }
local function enemyFolder()
    local parts = CONFIG.Farm.EnemyFolder
    if not parts then return nil end
    local key = Codec.pathString(parts)
    if folderCache.key ~= key or not (folderCache.inst and folderCache.inst.Parent) then
        folderCache.key, folderCache.inst = key, Codec.resolvePath(parts)
    end
    return folderCache.inst
end

local function mobModelOf(inst)
    local cur = inst
    for _ = 1, 6 do
        if not cur or cur == workspace or cur == game then return nil end
        if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then
            if Players:GetPlayerFromCharacter(cur) or cur == LocalPlayer.Character then return nil end
            return cur
        end
        cur = cur.Parent
    end
    return nil
end

local function isBoss(model, hum)
    return hum.MaxHealth >= CONFIG.ESP.BossHealth or nameMatches(model.Name, BOSS_NAMES)
end

-- applyTargetFilter=false e usado pelo ESP (mostra todos os mobs, nao so os alvos).
local function asMob(hum, applyTargetFilter)
    local model = hum.Parent
    if not model or not model:IsA("Model") or hum.Health <= 0 or hum.MaxHealth <= 0 then return nil end
    if model == LocalPlayer.Character or Players:GetPlayerFromCharacter(model) then return nil end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
        or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
    if not root or not root:IsA("BasePart") then return nil end
    local p = root.Position
    if p.X ~= p.X or math.abs(p.Y) > 1e5 then return nil end
    local folder = enemyFolder()
    if folder and not model:IsDescendantOf(folder) then return nil end
    if nameMatches(model.Name, CONFIG.Farm.IgnoreNames) then return nil end
    if applyTargetFilter and #CONFIG.Farm.TargetNames > 0 and not nameMatches(model.Name, CONFIG.Farm.TargetNames) then
        return nil
    end
    return model, hum, root
end

local function nearMob(pos)
    for hum in pairs(humanoidSet) do
        local model, _, root = asMob(hum, false)
        if model and (root.Position - pos).Magnitude < 12 then return true end
    end
    return false
end

local function findTarget(myPos)
    local best, bestD, second, secondD = nil, math.huge, nil, math.huge
    for hum in pairs(humanoidSet) do
        local model, h, root = asMob(hum, true)
        if model then
            local d = (root.Position - myPos).Magnitude
            if d <= CONFIG.Farm.MaxTargetDistance then
                local entry = { model, h, root }
                if d < bestD then
                    second, secondD, best, bestD = best, bestD, entry, d
                elseif d < secondD then
                    second, secondD = entry, d
                end
            end
        end
    end
    if second and secondD - bestD < 25 and rng:NextNumber() < 0.2 then best = second end
    if best then return best[1], best[2], best[3] end
    return nil
end

local function otherPlayerNear(myPos)
    local radius = CONFIG.Safety.PlayerNearPause
    if radius <= 0 then return false end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local r = plr.Character:FindFirstChild("HumanoidRootPart")
            if r and (r.Position - myPos).Magnitude < radius then return true end
        end
    end
    return false
end

local function positionOf(inst)
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Model") then
        local ok, cf = pcall(inst.GetPivot, inst)
        if ok then return cf.Position end
    end
    return nil
end

------------------------------------------------------------------------------------------------
-- Spy / aprendizado de remotes
------------------------------------------------------------------------------------------------
local Learn = {
    enabled = false,
    hooked = false,
    oldNamecall = nil,
    entries = {},        -- log recente
    recentByRemote = {}, -- [remote] = { tempos }
    armed = nil,         -- { feature, untilT }
    selected = 1,        -- indice em FEATURES
    dirty = true,
}

local function isNoisy(remote, now)
    local times = Learn.recentByRemote[remote]
    if not times then return false end
    local n = 0
    for i = #times, 1, -1 do
        if now - times[i] <= 2 then n += 1 else break end
    end
    return n > 3
end

local function buildHints(args)
    local hints = {}
    for i = 1, args.n do
        local v = args[i]
        local t = typeof(v)
        if t == "Instance" then
            local mob = mobModelOf(v)
            if mob then
                local sub, cur = {}, v
                while cur ~= mob do
                    table.insert(sub, 1, cur.Name)
                    cur = cur.Parent
                end
                hints[i] = { mob = true, sub = sub }
            elseif v:IsDescendantOf(workspace) then
                hints[i] = { worldInst = true }
            end
        elseif t == "Vector3" and nearMob(v) then
            hints[i] = { nearMob = true, kind = "Vector3" }
        elseif t == "CFrame" and nearMob(v.Position) then
            hints[i] = { nearMob = true, kind = "CFrame" }
        end
    end
    return hints
end

local bindEntry -- definido abaixo

local function recordCall(remote, method, args)
    if typeof(remote) ~= "Instance" then return end
    if not (remote:IsA("RemoteEvent") or remote:IsA("RemoteFunction") or remote:IsA("UnreliableRemoteEvent")) then return end
    local now = os.clock()
    local noisy = isNoisy(remote, now)
    local times = Learn.recentByRemote[remote] or {}
    table.insert(times, now)
    if #times > 20 then table.remove(times, 1) end
    Learn.recentByRemote[remote] = times

    local raw = {}
    for i = 1, args.n do raw[i] = Codec.encode(args[i]) end
    local entry = {
        time = os.date("%H:%M:%S"),
        path = Codec.instancePath(remote),
        name = remote.Name,
        method = method,
        n = args.n,
        raw = raw,
        hints = buildHints(args),
        count = 1,
        noisy = noisy,
    }

    local last = Learn.entries[1]
    if last and noisy and last.method == entry.method and Codec.pathString(last.path) == Codec.pathString(entry.path) then
        last.count += 1
        last.noisy = true
    else
        table.insert(Learn.entries, 1, entry)
        if #Learn.entries > 40 then table.remove(Learn.entries) end
    end
    Learn.dirty = true

    if Learn.armed and now <= Learn.armed.untilT and not noisy then
        local feature = Learn.armed.feature
        Learn.armed = nil
        bindEntry(entry, feature)
    end
end

local function installSpy()
    if Learn.hooked then return true end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        notify("Executor sem hookmetamethod/getnamecallmethod: spy indisponivel.")
        return false
    end
    local wrap = type(newcclosure) == "function" and newcclosure or function(f) return f end
    local isOurs = type(checkcaller) == "function" and checkcaller or function() return false end
    local old
    old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
        if Learn.enabled and not isOurs() then
            local m = getnamecallmethod()
            if m == "FireServer" or m == "InvokeServer" then
                local args = table.pack(...)
                task.spawn(recordCall, self, m, args)
            end
        end
        return old(self, ...)
    end))
    Learn.oldNamecall = old
    Learn.hooked = true
    return true
end

bindEntry = function(entry, feature)
    if not entry.path then
        notify("Remote fora da arvore do jogo; nao da para salvar.")
        return false
    end
    local rules = FEATURE_RULES[feature] or {}
    local args, codeUsed = {}, false
    for i = 1, entry.n do
        local h, enc = entry.hints[i], nil
        if rules.target and h and h.mob then
            enc = { __t = "Target", sub = h.sub }
        elseif rules.target and h and h.nearMob then
            enc = { __t = (h.kind == "CFrame") and "TargetCF" or "TargetPos" }
        elseif rules.loot and h and h.worldInst then
            enc = { __t = "Loot" }
        elseif rules.code and type(entry.raw[i]) == "string" and not codeUsed then
            enc = { __t = "Code" }
            codeUsed = true
        else
            enc = entry.raw[i]
        end
        local why = Codec.hasUnsupported(enc)
        if why then
            notify(("Arg %d nao serializavel (%s). Binding de %s recusado."):format(i, why, feature))
            return false
        end
        args[i] = enc
    end
    if rules.code and not codeUsed then
        notify("Aviso: nenhuma string para trocar pelo codigo. Grave resgatando um codigo digitado.")
    end
    CONFIG.Bindings[feature] = { path = entry.path, method = entry.method, n = entry.n, args = args }
    markDirty()
    Learn.dirty = true
    notify(("%s ligado a %s:%s"):format(feature, Codec.pathString(entry.path), entry.method))
    return true
end

------------------------------------------------------------------------------------------------
-- Disparo de bindings (com limite de taxa)
------------------------------------------------------------------------------------------------
local Remotes = { last = {}, window = {} }

function Remotes.has(feature) return CONFIG.Bindings[feature] ~= nil end

function Remotes.fire(feature, ctx)
    local b = CONFIG.Bindings[feature]
    if not b then return false, "sem binding" end
    local now = os.clock()
    local minI = FEATURE_MIN_INTERVAL[feature] or 1
    if Remotes.last[feature] and now - Remotes.last[feature] < minI then return false, "cooldown" end
    while Remotes.window[1] and now - Remotes.window[1] > 1 do table.remove(Remotes.window, 1) end
    if #Remotes.window >= CONFIG.Safety.RemoteBudgetPerSec then return false, "limite" end

    local remote = Codec.resolvePath(b.path)
    if not remote then return false, "remote nao encontrado: " .. Codec.pathString(b.path) end
    local wantFn = b.method == "InvokeServer"
    if wantFn and not remote:IsA("RemoteFunction") then return false, "classe mudou" end
    if not wantFn and not (remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then
        return false, "classe mudou"
    end

    local args = {}
    for i = 1, b.n do
        local v, ok = Codec.decode(b.args[i], ctx)
        if not ok then return false, "argumento " .. i .. " indisponivel" end
        args[i] = v
    end
    table.insert(Remotes.window, now)
    Remotes.last[feature] = now
    if wantFn then
        local ok, res = pcall(function() return remote:InvokeServer(table.unpack(args, 1, b.n)) end)
        return ok, res
    end
    remote:FireServer(table.unpack(args, 1, b.n))
    return true, nil
end

-- Espera cooldown/limite (ate timeout) antes de disparar.
function Remotes.fireWait(feature, ctx, timeout, alive)
    local t0 = os.clock()
    while os.clock() - t0 < (timeout or 5) do
        if alive and not alive() then return false, "parado" end
        local ok, res = Remotes.fire(feature, ctx)
        if ok or (res ~= "cooldown" and res ~= "limite") then return ok, res end
        task.wait(0.1)
    end
    return false, "timeout"
end

------------------------------------------------------------------------------------------------
-- Esperas e pausas
------------------------------------------------------------------------------------------------
local function farmAlive() return State.running and State.farming end

local function waitWhile(seconds, alive)
    local t0 = os.clock()
    while os.clock() - t0 < seconds do
        if not alive() then return false end
        task.wait(0.1)
    end
    return true
end

local function scheduleBreak()
    local h = CONFIG.Human
    State.nextBreakAt = os.clock() + rng:NextNumber(h.BreakEveryMin, h.BreakEveryMax)
end

------------------------------------------------------------------------------------------------
-- Movimento: Pathfinding + MoveTo; tween na velocidade de caminhada so como fallback
------------------------------------------------------------------------------------------------
local function stopTween()
    if State.activeTween then
        State.activeTween:Cancel()
        State.activeTween = nil
    end
end

local function walkTo(hum, root, goal, alive, doneEarly)
    local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
    local ok = pcall(function() path:ComputeAsync(root.Position, goal) end)
    if not ok or path.Status ~= Enum.PathStatus.Success then return false end
    for _, wp in ipairs(path:GetWaypoints()) do
        if not alive() then return false end
        if doneEarly and doneEarly() then return true end
        if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
        hum:MoveTo(wp.Position)
        local t0, lastPos = os.clock(), root.Position
        while (root.Position - wp.Position).Magnitude > 3.5 do
            if not alive() then return false end
            if doneEarly and doneEarly() then return true end
            task.wait(0.1)
            if os.clock() - t0 > 2 then
                if (root.Position - lastPos).Magnitude < 1 then return false end
                t0, lastPos = os.clock(), root.Position
                hum:MoveTo(wp.Position)
            end
        end
    end
    return true
end

local function tweenTo(hum, root, goal, alive)
    local dist = (goal - root.Position).Magnitude
    if dist > CONFIG.Move.MaxTweenDistance then return false end
    local speed = math.max(hum.WalkSpeed, 12) * CONFIG.Move.TweenSpeedFactor
    local tween = TweenService:Create(root, TweenInfo.new(dist / speed, Enum.EasingStyle.Linear),
        { CFrame = CFrame.new(goal, goal + root.CFrame.LookVector) })
    State.activeTween = tween
    local done = false
    local c = tween.Completed:Connect(function() done = true end)
    tween:Play()
    while not done do
        if not alive() then stopTween(); break end
        task.wait(0.1)
    end
    c:Disconnect()
    State.activeTween = nil
    return done
end

-- Vai ate 'pos' e para a 'within' studs. Retorna true se chegou.
local function goNear(pos, within, alive)
    local _, hum, root = getCharacter()
    if not hum then return false end
    if (root.Position - pos).Magnitude <= within then return true end
    local flat = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
    local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(1, 0, 0)
    local goal = pos + dir * math.max(within - 1.5, 0.5)
    local function arrived() return (root.Position - pos).Magnitude <= within end
    if walkTo(hum, root, goal, alive, arrived) or arrived() then return true end
    return tweenTo(hum, root, goal, alive) or arrived()
end

local function standPoint(myPos, targetPos)
    local flat = Vector3.new(myPos.X - targetPos.X, 0, myPos.Z - targetPos.Z)
    local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(1, 0, 0)
    local rotated = CFrame.Angles(0, math.rad(rng:NextNumber(-35, 35)), 0):VectorToWorldSpace(dir)
    return targetPos + rotated * (CONFIG.Farm.StandOffset + rng:NextNumber(-1, 1))
end

local function approachMob(hum, root, mobRoot)
    local goal = standPoint(root.Position, mobRoot.Position)
    local function inRange() return (mobRoot.Position - root.Position).Magnitude <= CONFIG.Farm.AttackRange end
    if walkTo(hum, root, goal, farmAlive, inRange) then return true end
    State.status = "Caminho travado, movendo devagar"
    return tweenTo(hum, root, goal, farmAlive)
end

local function faceTarget(root, targetPos)
    local look = Vector3.new(targetPos.X, root.Position.Y, targetPos.Z)
    if (look - root.Position).Magnitude < 0.5 then return end
    root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, look), 0.35)
end

------------------------------------------------------------------------------------------------
-- Entrada simulada
------------------------------------------------------------------------------------------------
local function clickCenter()
    local vp = workspace.CurrentCamera.ViewportSize
    local x = vp.X / 2 + rng:NextInteger(-12, 12)
    local y = vp.Y / 2 + rng:NextInteger(-12, 12)
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
    task.wait(rng:NextNumber(0.03, 0.07))
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
end

local function pressKey(keyName)
    local key = Enum.KeyCode[keyName]
    if not key then return end
    VirtualInputManager:SendKeyEvent(true, key, false, game)
    task.wait(rng:NextNumber(0.05, 0.12))
    VirtualInputManager:SendKeyEvent(false, key, false, game)
end

local function triggerPrompt(prompt)
    if type(fireproximityprompt) == "function" then
        fireproximityprompt(prompt)
    else
        prompt:InputHoldBegin()
        task.wait(prompt.HoldDuration + rng:NextNumber(0.1, 0.25))
        prompt:InputHoldEnd()
    end
end

local function promptPosition(prompt)
    local parent = prompt.Parent
    if not parent then return nil end
    if parent:IsA("Attachment") then return parent.WorldPosition end
    return positionOf(parent)
end

local function nearestPrompt(pos, radius, under)
    local best, bestD = nil, radius
    for _, d in ipairs((under or workspace):GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Enabled then
            local p = promptPosition(d)
            if p and (p - pos).Magnitude < bestD then best, bestD = d, (p - pos).Magnitude end
        end
    end
    return best
end

------------------------------------------------------------------------------------------------
-- Ataque e skills
------------------------------------------------------------------------------------------------
local warned = {}
local function warnOnce(key, msg)
    if warned[key] then return end
    warned[key] = true
    notify(msg)
end

local function getWeapon(char)
    local name = CONFIG.Farm.WeaponName
    local function ok(t) return t:IsA("Tool") and (not name or t.Name == name) end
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

local function attackOnce(char, model)
    if Remotes.has("Attack") then
        local ok, why = Remotes.fire("Attack", { target = model })
        if not ok and why ~= "cooldown" and why ~= "limite" then warnOnce("atk" .. tostring(why), "Attack: " .. tostring(why)) end
        return
    end
    if CONFIG.Farm.AttackMode == "Click" then
        clickCenter()
    else
        local tool = getWeapon(char)
        if tool then tool:Activate() else warnOnce("notool", "Nenhuma Tool. Grave o Attack na aba Aprender ou use modo Click.") end
    end
end

local skillReadyAt = {}
local function useSkills(model)
    if not CONFIG.Skills.Enabled then return end
    local now = os.clock()
    local options = {}
    for _, k in ipairs(CONFIG.Skills.Keys) do table.insert(options, "key:" .. k) end
    for i = 1, 4 do if Remotes.has("Skill" .. i) then table.insert(options, "Skill" .. i) end end
    if #options == 0 then return end
    local pick = options[rng:NextInteger(1, #options)]
    if (skillReadyAt[pick] or 0) > now then return end
    skillReadyAt[pick] = now + humanDelay(CONFIG.Skills.Cooldown)
    if string.sub(pick, 1, 4) == "key:" then
        pressKey(string.sub(pick, 5))
    else
        Remotes.fire(pick, { target = model })
    end
end

------------------------------------------------------------------------------------------------
-- Loot
------------------------------------------------------------------------------------------------
local function lootCandidates(myPos, radius)
    local list = {}
    local function consider(inst)
        if not inst.Parent or not (inst:IsA("BasePart") or inst:IsA("Model")) then return end
        if #CONFIG.Loot.Names > 0 and not nameMatches(inst.Name, CONFIG.Loot.Names) then return end
        local p = positionOf(inst)
        if p then
            local d = (p - myPos).Magnitude
            if d <= radius then table.insert(list, { inst = inst, pos = p, d = d }) end
        end
    end
    local folder = Codec.resolvePath(CONFIG.Loot.Folder)
    if folder then
        for _, c in ipairs(folder:GetChildren()) do consider(c) end
    elseif #CONFIG.Loot.Names > 0 then
        for inst in pairs(lootSet) do consider(inst) end
    end
    table.sort(list, function(a, b) return a.d < b.d end)
    return list
end

local function collectItem(item, alive)
    local inst = item.inst
    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
    local click = inst:FindFirstChildWhichIsA("ClickDetector", true)
    if prompt then
        if not goNear(item.pos, math.max(prompt.MaxActivationDistance - 2, 3), alive) then return false end
        task.wait(rng:NextNumber(0.15, 0.4))
        triggerPrompt(prompt)
    elseif click and type(fireclickdetector) == "function" then
        if not goNear(item.pos, math.max(click.MaxActivationDistance - 2, 4), alive) then return false end
        task.wait(rng:NextNumber(0.15, 0.4))
        fireclickdetector(click)
    elseif Remotes.has("Collect") then
        if not goNear(item.pos, 8, alive) then return false end
        Remotes.fireWait("Collect", { loot = inst }, 3, alive)
    else
        local part = inst:IsA("BasePart") and inst or inst:FindFirstChildWhichIsA("BasePart", true)
        if CONFIG.Loot.UseTouch and part and type(firetouchinterest) == "function" then
            local _, _, root = getCharacter()
            if not root or not goNear(item.pos, 10, alive) then return false end
            firetouchinterest(root, part, 0)
            task.wait(0.05)
            firetouchinterest(root, part, 1)
        else
            return goNear(item.pos, 1.5, alive) -- encosta caminhando
        end
    end
    return true
end

local function collectNearbyLoot(alive)
    if not CONFIG.Loot.Enabled then return end
    if not CONFIG.Loot.Folder and #CONFIG.Loot.Names == 0 then
        warnOnce("noloot", "Auto-loot sem pasta/nome aprendido. Use 'Analisar drops recentes'.")
        return
    end
    local _, _, root = getCharacter()
    if not root then return end
    for i, item in ipairs(lootCandidates(root.Position, CONFIG.Loot.Radius)) do
        if i > 5 or not alive() then break end
        State.status = "Coletando " .. item.inst.Name
        collectItem(item, alive)
        waitWhile(rng:NextNumber(0.2, 0.6), alive)
    end
end

------------------------------------------------------------------------------------------------
-- Quest e floor
------------------------------------------------------------------------------------------------
local function talkToQuestNpc(alive)
    local pos = CONFIG.Quest.NpcPos
    if not pos then return false end
    local p = Vector3.new(pos.x, pos.y, pos.z)
    if not goNear(p, 6, alive) then return false end
    local npc = Codec.resolvePath(CONFIG.Quest.NpcPath)
    local prompt = nearestPrompt(p, 15, npc)
    if prompt then
        task.wait(rng:NextNumber(0.3, 0.8))
        triggerPrompt(prompt)
        return true
    end
    warnOnce("noprompt", "NPC de quest sem ProximityPrompt; grave QuestAccept/QuestTurnIn no spy.")
    return false
end

local function questAccept(alive)
    State.status = "Aceitando quest"
    local ok
    if Remotes.has("QuestAccept") then
        ok = Remotes.fireWait("QuestAccept", {}, 5, alive)
    else
        ok = talkToQuestNpc(alive)
    end
    if ok then
        State.questAccepted = true
        State.killsSinceQuest = 0
        State.nextTurnInAt = os.clock() + humanDelay(CONFIG.Quest.TurnInEvery)
    end
    return ok
end

local function questTurnIn(alive)
    State.status = "Entregando quest"
    local ok
    if Remotes.has("QuestTurnIn") then
        ok = Remotes.fireWait("QuestTurnIn", {}, 5, alive)
    else
        ok = talkToQuestNpc(alive)
    end
    State.questAccepted = false
    return ok
end

local function questTick(alive)
    if not CONFIG.Quest.Enabled then return end
    if not Remotes.has("QuestAccept") and not CONFIG.Quest.NpcPos then
        warnOnce("noquest", "Auto-quest sem dados: grave QuestAccept ou o NPC de quest.")
        return
    end
    if not State.questAccepted then
        questAccept(alive)
        return
    end
    local k = CONFIG.Quest.KillsPerCycle
    if (k > 0 and State.killsSinceQuest >= k) or os.clock() >= State.nextTurnInAt then
        questTurnIn(alive)
        waitWhile(rng:NextNumber(0.8, 2), alive)
        questAccept(alive)
    end
end

local function floorUp(alive)
    State.status = "Subindo de floor"
    if Remotes.has("FloorUp") then
        local ok, res = Remotes.fireWait("FloorUp", {}, 5, alive)
        notify("FloorUp: " .. (ok and "enviado" or tostring(res)))
        return ok
    end
    local pos = CONFIG.Floor.PortalPos
    if not pos then
        notify("Sem binding FloorUp nem posicao de portal gravada.")
        return false
    end
    local p = Vector3.new(pos.x, pos.y, pos.z)
    if not goNear(p, 4, alive) then notify("Nao consegui chegar ao portal."); return false end
    local prompt = nearestPrompt(p, 14)
    if prompt then task.wait(rng:NextNumber(0.3, 0.7)); triggerPrompt(prompt) end
    notify("No portal" .. (prompt and " (prompt acionado)" or " (encostando)"))
    return true
end

local function floorTick(alive)
    if not CONFIG.Floor.AutoEnabled or State.floorDone or CONFIG.Floor.MinLevel <= 0 then return end
    local lvl = readLevel()
    if not lvl then warnOnce("nolevel", "Nivel nao encontrado (leaderstats/atributos). Floor automatico parado."); return end
    if lvl >= CONFIG.Floor.MinLevel then
        State.floorDone = true
        floorUp(alive)
    end
end

------------------------------------------------------------------------------------------------
-- Loop principal do farm
------------------------------------------------------------------------------------------------
local function fightTarget(model, mobHum, mobRoot)
    State.status = "Indo ate " .. model.Name
    local t0 = os.clock()
    while farmAlive() do
        local char, hum, root = getCharacter()
        if not char then return end
        if mobHum.Health <= 0 or not model.Parent or not mobRoot.Parent then
            State.kills += 1
            State.killsSinceQuest += 1
            return
        end
        if os.clock() - t0 > CONFIG.Farm.TargetTimeout then return end
        if healthPercent(hum) < CONFIG.Safety.LowHealthPercent then return end
        local dist = (mobRoot.Position - root.Position).Magnitude
        if dist > CONFIG.Farm.MaxTargetDistance then return end
        if dist > CONFIG.Farm.AttackRange then
            if not approachMob(hum, root, mobRoot) then return end
        else
            State.status = "Atacando " .. model.Name
            faceTarget(root, mobRoot.Position)
            attackOnce(char, model)
            useSkills(model)
            if not waitWhile(humanDelay(CONFIG.Farm.AttackDelay), farmAlive) then return end
        end
    end
end

local function farmLoop()
    scheduleBreak()
    while State.running do
        if not State.farming then task.wait(0.25); continue end

        local char, hum, root = getCharacter()
        if not char then State.status = "Aguardando personagem"; task.wait(1); continue end

        if CONFIG.Move.AutoMount and State.mountedChar ~= char and Remotes.has("Mount") then
            if Remotes.fireWait("Mount", {}, 3, farmAlive) then State.mountedChar = char end
        end

        if healthPercent(hum) < CONFIG.Safety.LowHealthPercent then
            State.status = "Vida baixa, esperando regenerar"
            hum:MoveTo(root.Position)
            while farmAlive() and getCharacter() and healthPercent(hum) < CONFIG.Safety.ResumeHealthPercent do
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
            local h = CONFIG.Human
            local len = rng:NextNumber(h.BreakLengthMin, h.BreakLengthMax)
            State.status = ("Pausa humana (%ds)"):format(math.floor(len))
            waitWhile(len, farmAlive)
            scheduleBreak()
            continue
        end

        floorTick(farmAlive)
        questTick(farmAlive)

        local model, mobHum, mobRoot = findTarget(root.Position)
        if model then
            fightTarget(model, mobHum, mobRoot)
            if farmAlive() then
                waitWhile(rng:NextNumber(0.3, 0.8), farmAlive) -- tempo para o drop aparecer
                collectNearbyLoot(farmAlive)
            end
            local mp = CONFIG.Human.MicroPause
            if rng:NextNumber() < mp.chance then
                State.status = "Micro pausa"
                waitWhile(humanDelay(mp), farmAlive)
            end
        else
            collectNearbyLoot(farmAlive)
            State.status = "Sem alvos por perto"
            waitWhile(rng:NextNumber(1.5, 3), farmAlive)
        end
    end
end

------------------------------------------------------------------------------------------------
-- Auto-roll (Race / Lineage / Blessing)
------------------------------------------------------------------------------------------------
local function snapshotTexts()
    local snap = {}
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        local n = 0
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") or d:IsA("TextButton") then
                snap[d] = d.Text
                n += 1
                if n > 5000 then break end
            end
        end
    end
    for name, v in pairs(LocalPlayer:GetAttributes()) do snap["attr:" .. name] = tostring(v) end
    for _, d in ipairs(LocalPlayer:GetDescendants()) do
        if d:IsA("StringValue") then snap[d] = d.Value end
    end
    return snap
end

local function changedTexts(before)
    local after = snapshotTexts()
    local changed = {}
    for k, v in pairs(after) do
        if before[k] ~= v then table.insert(changed, v) end
    end
    return changed, after
end

local function flatten(v, out, depth)
    out = out or {}
    depth = depth or 0
    if depth > 4 then return out end
    if type(v) == "table" then
        for k, x in pairs(v) do
            table.insert(out, tostring(k))
            flatten(x, out, depth + 1)
        end
    elseif v ~= nil then
        table.insert(out, tostring(v))
    end
    return out
end

-- Heuristica: texto visivel com o tipo ("race"), "spin" e um numero.
local function readSpins(kind, snap)
    for _, text in pairs(snap) do
        if type(text) == "string" then
            local lower = string.lower(text)
            if string.find(lower, string.lower(kind), 1, true) and string.find(lower, "spin", 1, true) then
                local num = string.match(text, "(%d+)")
                if num then return tonumber(num) end
            end
        end
    end
    return nil
end

local function rollLoop(kind)
    local feature = "Roll" .. kind
    if not Remotes.has(feature) then notify(feature .. " nao gravado (aba Aprender)."); return end
    local targets = CONFIG.Roll.Targets[kind]
    if #targets == 0 then notify("Defina os alvos de " .. kind .. " antes de rolar."); return end
    State.rolling[kind] = true
    local function alive() return State.running and State.rolling[kind] end
    local spins = 0
    while alive() and spins < CONFIG.Roll.MaxSpins do
        local before = snapshotTexts()
        local ok, res = Remotes.fireWait(feature, {}, 5, alive)
        if not ok then notify(kind .. ": falhou (" .. tostring(res) .. ")"); break end
        spins += 1
        if not waitWhile(humanDelay(CONFIG.Roll.Delay), alive) then break end
        local changed, after = changedTexts(before)
        local found = findAnyIn(table.concat(flatten(res), " "), targets)
        if not found then
            for _, text in ipairs(changed) do
                found = findAnyIn(text, targets)
                if found then break end
            end
        end
        if found then notify(("%s: '%s' encontrado apos %d spins. Parado."):format(kind, found, spins)); break end
        local left = readSpins(kind, after)
        if left == 0 then notify(kind .. ": sem spins (leitura da GUI)."); break end
    end
    if spins >= CONFIG.Roll.MaxSpins then notify(kind .. ": limite de " .. CONFIG.Roll.MaxSpins .. " spins atingido.") end
    State.rolling[kind] = false
end

------------------------------------------------------------------------------------------------
-- Codigos
------------------------------------------------------------------------------------------------
local function redeemAll()
    if not Remotes.has("RedeemCode") then notify("RedeemCode nao gravado (aba Aprender)."); return end
    State.redeeming = true
    local function alive() return State.running and State.redeeming end
    local sent = 0
    for _, code in ipairs(CODES) do
        if not alive() then break end
        if not CONFIG.Codes.Redeemed[code] then
            local ok, res = Remotes.fireWait("RedeemCode", { code = code }, 6, alive)
            if ok then
                CONFIG.Codes.Redeemed[code] = true
                markDirty()
                sent += 1
                print(("[Ascendia Hub] Codigo %s enviado. Resposta: %s"):format(code, table.concat(flatten(res), " ")))
            else
                notify("Codigo " .. code .. ": " .. tostring(res))
            end
            waitWhile(gaussian(3.5, 1, 2.5, 6), alive)
        end
    end
    notify(("Codigos: %d enviados."):format(sent))
    State.redeeming = false
end

------------------------------------------------------------------------------------------------
-- Crafting
------------------------------------------------------------------------------------------------
local function craftLoop()
    if not Remotes.has("Craft") then notify("Craft nao gravado (aba Aprender)."); return end
    State.crafting = true
    local function alive() return State.running and State.crafting end
    for i = 1, CONFIG.Craft.Count do
        if not alive() then break end
        local ok, res = Remotes.fireWait("Craft", {}, 5, alive)
        if not ok then notify("Craft: " .. tostring(res)); break end
        State.status = ("Craft %d/%d"):format(i, CONFIG.Craft.Count)
        waitWhile(humanDelay(CONFIG.Craft.Delay), alive)
    end
    State.crafting = false
end

------------------------------------------------------------------------------------------------
-- Velocidade (com deteccao de reversao pelo jogo)
------------------------------------------------------------------------------------------------
local Speed = { lastSet = nil, base = nil, reverts = {}, char = nil }

local function speedTick()
    local char, hum = getCharacter()
    if not char then return end
    if Speed.char ~= char then Speed.char, Speed.base, Speed.lastSet = char, nil, nil end
    local mult = CONFIG.Move.SpeedMultiplier
    if mult == 1 then
        if Speed.lastSet and Speed.base and math.abs(hum.WalkSpeed - Speed.lastSet) < 0.01 then hum.WalkSpeed = Speed.base end
        Speed.lastSet = nil
        return
    end
    if Speed.lastSet and math.abs(hum.WalkSpeed - Speed.lastSet) > 0.01 then
        table.insert(Speed.reverts, os.clock()) -- o jogo mudou o valor depois de nos
        Speed.base = hum.WalkSpeed
    end
    Speed.base = Speed.base or hum.WalkSpeed
    local want = Speed.base * mult
    if math.abs(hum.WalkSpeed - want) > 0.01 then hum.WalkSpeed = want end
    Speed.lastSet = want
    while Speed.reverts[1] and os.clock() - Speed.reverts[1] > 60 do table.remove(Speed.reverts, 1) end
end

local function speedTest()
    local char, hum, root = getCharacter()
    if not char then return end
    local base = hum.WalkSpeed
    local target = base * 1.25
    local reverted, rubber = false, 0
    local c = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if math.abs(hum.WalkSpeed - target) > 0.01 then reverted = true end
    end)
    hum.WalkSpeed = target
    local last = root.Position
    local t0 = os.clock()
    notify("Teste de velocidade: ande por 5 segundos.")
    while os.clock() - t0 < 5 and getCharacter() do
        local dt = task.wait(0.05)
        local p = root.Position
        -- deslocamento horizontal maior que o possivel no intervalo = puxada do servidor
        local moved = Vector3.new(p.X - last.X, 0, p.Z - last.Z).Magnitude
        if moved > target * dt * 2 + 3 then rubber += 1 end
        last = p
    end
    c:Disconnect()
    if hum.Parent and not reverted then hum.WalkSpeed = base end
    notify(("Velocidade: %s; saltos suspeitos (rubberband): %d"):format(
        reverted and "o jogo REVERTEU o WalkSpeed" or "nao revertido no cliente", rubber))
end

------------------------------------------------------------------------------------------------
-- ESP
------------------------------------------------------------------------------------------------
local gui -- ScreenGui (criado na UI)
local espFolder
local ESP = { objects = {} }

local function espClear(inst)
    local o = ESP.objects[inst]
    if o then
        if o.hl then o.hl:Destroy() end
        o.bb:Destroy()
        ESP.objects[inst] = nil
    end
end

local function espEnsure(inst, adornee, color, wantHighlight)
    local o = ESP.objects[inst]
    if not o then
        local bb = Instance.new("BillboardGui")
        bb.Size = UDim2.fromOffset(160, 36)
        bb.StudsOffset = Vector3.new(0, 3, 0)
        bb.AlwaysOnTop = true
        bb.Adornee = adornee
        local tl = Instance.new("TextLabel")
        tl.BackgroundTransparency = 1
        tl.Size = UDim2.fromScale(1, 1)
        tl.Font = Enum.Font.GothamBold
        tl.TextSize = 12
        tl.TextStrokeTransparency = 0.4
        tl.Parent = bb
        bb.Parent = espFolder
        o = { bb = bb, label = tl }
        ESP.objects[inst] = o
    end
    o.label.TextColor3 = color
    if wantHighlight and not o.hl then
        local hl = Instance.new("Highlight")
        hl.Adornee = inst
        hl.FillTransparency = 0.75
        hl.OutlineTransparency = 0
        hl.Parent = espFolder
        o.hl = hl
    elseif not wantHighlight and o.hl then
        o.hl:Destroy()
        o.hl = nil
    end
    if o.hl then o.hl.FillColor, o.hl.OutlineColor = color, color end
    return o
end

local function espTick()
    local cfg = CONFIG.ESP
    local _, _, root = getCharacter()
    if not root or not espFolder then return end
    local want, list = {}, {}
    if cfg.Mobs or cfg.Bosses then
        for hum in pairs(humanoidSet) do
            local model, h, r = asMob(hum, false)
            if model then
                local d = (r.Position - root.Position).Magnitude
                if d <= cfg.MaxDistance then
                    local boss = isBoss(model, h)
                    if (boss and cfg.Bosses) or (not boss and cfg.Mobs) then
                        table.insert(list, { inst = model, adornee = r, d = d, boss = boss, hum = h })
                    end
                end
            end
        end
    end
    if cfg.Loot then
        for _, item in ipairs(lootCandidates(root.Position, cfg.MaxDistance)) do
            local adornee = item.inst:IsA("BasePart") and item.inst or item.inst:FindFirstChildWhichIsA("BasePart", true)
            if adornee then table.insert(list, { inst = item.inst, adornee = adornee, d = item.d, loot = true }) end
        end
    end
    table.sort(list, function(a, b) return a.d < b.d end)
    for i, e in ipairs(list) do
        if i > 80 then break end
        want[e.inst] = true
        local color = e.loot and Color3.fromRGB(255, 220, 60)
            or (e.boss and Color3.fromRGB(190, 90, 255) or Color3.fromRGB(255, 80, 80))
        local o = espEnsure(e.inst, e.adornee, color, i <= 25) -- Roblox renderiza no maximo ~31 Highlights
        if e.hum then
            o.label.Text = ("%s%s\n%d/%d  %dm"):format(e.boss and "[BOSS] " or "", e.inst.Name,
                math.floor(e.hum.Health), math.floor(e.hum.MaxHealth), math.floor(e.d))
        else
            o.label.Text = ("%s\n%dm"):format(e.inst.Name, math.floor(e.d))
        end
    end
    for inst in pairs(ESP.objects) do
        if not want[inst] then espClear(inst) end
    end
end

------------------------------------------------------------------------------------------------
-- Descoberta (pastas, drops, NPC, portal, scan geral)
------------------------------------------------------------------------------------------------
local Discovery = { candidates = {}, title = "" }

local function findEnemyFolders()
    local counts = {}
    for hum in pairs(humanoidSet) do
        local model = hum.Parent
        if model and model:IsA("Model") and model ~= LocalPlayer.Character and not Players:GetPlayerFromCharacter(model) then
            local cur = model.Parent
            while cur and cur ~= workspace and cur ~= game do
                counts[cur] = (counts[cur] or 0) + 1
                cur = cur.Parent
            end
        end
    end
    local list = {}
    for inst, n in pairs(counts) do
        if n >= 3 and (inst:IsA("Folder") or inst:IsA("Model")) then table.insert(list, { inst = inst, n = n }) end
    end
    table.sort(list, function(a, b) return a.n > b.n end)
    Discovery.title = "Pastas com mobs (clique para usar)"
    Discovery.candidates = {}
    for i, e in ipairs(list) do
        if i > 8 then break end
        local path = Codec.instancePath(e.inst)
        table.insert(Discovery.candidates, {
            text = ("%s  (%d mobs)"):format(Codec.pathString(path), e.n),
            apply = function()
                CONFIG.Farm.EnemyFolder = path
                markDirty()
                notify("Pasta de inimigos: " .. Codec.pathString(path))
            end,
        })
    end
    if #list == 0 then notify("Nenhuma pasta com 3+ mobs (os mobs podem estar soltos no Workspace).") end
    Learn.dirty = true
end

local function analyzeDrops()
    local now = os.clock()
    local groups = {}
    local _, _, root = getCharacter()
    for _, e in ipairs(recentAdds) do
        local inst = e.inst
        if now - e.t <= 20 and inst.Parent and not mobModelOf(inst) then
            local p = positionOf(inst)
            if p and root and (p - root.Position).Magnitude <= 60 then
                local parentPath = Codec.instancePath(inst.Parent)
                local key = Codec.pathString(parentPath) .. "|" .. inst.Name
                local g = groups[key] or { parent = parentPath, name = inst.Name, n = 0 }
                g.n += 1
                groups[key] = g
            end
        end
    end
    local list = {}
    for _, g in pairs(groups) do table.insert(list, g) end
    table.sort(list, function(a, b) return a.n > b.n end)
    Discovery.title = "Objetos novos perto de voce nos ultimos 20s (clique = e um drop)"
    Discovery.candidates = {}
    for i, g in ipairs(list) do
        if i > 8 then break end
        table.insert(Discovery.candidates, {
            text = ("%s  em %s  (x%d)"):format(g.name, Codec.pathString(g.parent), g.n),
            apply = function()
                local parentInst = Codec.resolvePath(g.parent)
                -- So usa a pasta se ela for dedicada (nao o proprio Workspace).
                if parentInst and parentInst ~= workspace then CONFIG.Loot.Folder = g.parent end
                if not table.find(CONFIG.Loot.Names, g.name) then table.insert(CONFIG.Loot.Names, g.name) end
                rebuildLootSet()
                markDirty()
                notify("Drop aprendido: " .. g.name)
            end,
        })
    end
    if #list == 0 then notify("Nada novo perto de voce. Mate um mob e clique de novo em ate 20s.") end
    Learn.dirty = true
end

local function recordQuestNpc()
    local _, _, root = getCharacter()
    if not root then return end
    local best = nearestPrompt(root.Position, 25)
    local holder = best and (best:FindFirstAncestorOfClass("Model") or best.Parent)
    local p = root.Position
    CONFIG.Quest.NpcPos = { x = p.X, y = p.Y, z = p.Z }
    CONFIG.Quest.NpcPath = holder and Codec.instancePath(holder) or nil
    markDirty()
    notify("NPC de quest: " .. (holder and holder.Name or "sem prompt perto; so a posicao foi salva"))
end

local function recordPortal()
    local _, _, root = getCharacter()
    if not root then return end
    local p = root.Position
    CONFIG.Floor.PortalPos = { x = p.X, y = p.Y, z = p.Z }
    markDirty()
    notify(("Portal salvo em %.0f, %.0f, %.0f"):format(p.X, p.Y, p.Z))
end

local function scanAll()
    local _, _, root = getCharacter()
    local myPos = root and root.Position or Vector3.zero
    local counts, nearest, paths = {}, {}, {}
    for hum in pairs(humanoidSet) do
        local model = hum.Parent
        if model and model:IsA("Model") and model ~= LocalPlayer.Character and not Players:GetPlayerFromCharacter(model) then
            local r = targetRoot(model)
            local d = r and (r.Position - myPos).Magnitude or math.huge
            counts[model.Name] = (counts[model.Name] or 0) + 1
            nearest[model.Name] = math.min(nearest[model.Name] or math.huge, d)
            paths[model.Name] = paths[model.Name] or model:GetFullName()
        end
    end
    print("===== [Ascendia Hub] NPCs com Humanoid (nome | qtd | mais perto | caminho) =====")
    for name, n in pairs(counts) do
        print(("  %s | %d | %.0f studs | %s"):format(name, n, nearest[name], paths[name]))
    end
    print("===== Tools =====")
    for _, holder in ipairs({ LocalPlayer.Character, LocalPlayer:FindFirstChildOfClass("Backpack") }) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do if t:IsA("Tool") then print("  " .. t:GetFullName()) end end
        end
    end
    local lvl, src = readLevel()
    print("===== Nivel: " .. tostring(lvl) .. " (" .. tostring(src) .. ")")
    print("===== leaderstats / atributos do jogador =====")
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    if ls then for _, v in ipairs(ls:GetChildren()) do print("  " .. v.Name .. " = " .. tostring(v.Value)) end end
    for k, v in pairs(LocalPlayer:GetAttributes()) do print("  @" .. k .. " = " .. tostring(v)) end
    print("===== Remotes em ReplicatedStorage (max 200) =====")
    local n = 0
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
            n += 1
            print("  [" .. d.ClassName .. "] " .. d:GetFullName())
            if n >= 200 then print("  ... (cortado)"); break end
        end
    end
    print("===== Textos da GUI com spin/race/lineage/blessing/code =====")
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        local shown = 0
        for _, d in ipairs(pg:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and d.Text ~= ""
                and findAnyIn(d.Text, { "spin", "race", "lineage", "blessing", "code" }) then
                print("  " .. d:GetFullName() .. " = " .. d.Text)
                shown += 1
                if shown >= 60 then break end
            end
        end
    end
    print("===== Fim. Use a aba Aprender para ligar remotes as funcoes. =====")
    notify("Escaneado: veja o console (F9).")
end

------------------------------------------------------------------------------------------------
-- Interface
------------------------------------------------------------------------------------------------
local function guiParent()
    if type(gethui) == "function" then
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

gui = Instance.new("ScreenGui")
gui.Name = tostring(rng:NextInteger(100000, 999999))
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent()
espFolder = Instance.new("Folder")
espFolder.Name = "e"
espFolder.Parent = gui

local COLORS = {
    bg = Color3.fromRGB(22, 22, 28), panel = Color3.fromRGB(32, 32, 40), item = Color3.fromRGB(44, 44, 56),
    text = Color3.fromRGB(232, 232, 238), dim = Color3.fromRGB(160, 160, 175),
    on = Color3.fromRGB(46, 140, 80), off = Color3.fromRGB(70, 70, 85), act = Color3.fromRGB(60, 90, 160),
    danger = Color3.fromRGB(150, 50, 50),
}

local function corner(inst, r) Instance.new("UICorner", inst).CornerRadius = UDim.new(0, r or 6) end

local window = Instance.new("Frame")
window.Size = UDim2.fromOffset(430, 460)
window.Position = UDim2.new(0, 20, 0.5, -230)
window.BackgroundColor3 = COLORS.bg
window.BorderSizePixel = 0
window.Active = true
window.Draggable = true
window.Parent = gui
corner(window, 8)

local header = Instance.new("TextLabel")
header.BackgroundTransparency = 1
header.Position = UDim2.fromOffset(12, 4)
header.Size = UDim2.new(1, -24, 0, 22)
header.Font = Enum.Font.GothamBold
header.TextSize = 14
header.TextColor3 = COLORS.text
header.TextXAlignment = Enum.TextXAlignment.Left
header.Text = "Ascendia Hub v2   F6 farm | End sair | RCtrl esconder"
header.Parent = window

local statusBar = Instance.new("TextLabel")
statusBar.BackgroundTransparency = 1
statusBar.Position = UDim2.fromOffset(12, 26)
statusBar.Size = UDim2.new(1, -24, 0, 18)
statusBar.Font = Enum.Font.Gotham
statusBar.TextSize = 12
statusBar.TextColor3 = COLORS.dim
statusBar.TextXAlignment = Enum.TextXAlignment.Left
statusBar.TextTruncate = Enum.TextTruncate.AtEnd
statusBar.Parent = window

local sidebar = Instance.new("Frame")
sidebar.Position = UDim2.fromOffset(8, 48)
sidebar.Size = UDim2.new(0, 86, 1, -56)
sidebar.BackgroundTransparency = 1
sidebar.Parent = window
Instance.new("UIListLayout", sidebar).Padding = UDim.new(0, 4)

local content = Instance.new("Frame")
content.Position = UDim2.fromOffset(100, 48)
content.Size = UDim2.new(1, -108, 1, -56)
content.BackgroundColor3 = COLORS.panel
content.BorderSizePixel = 0
content.Parent = window
corner(content)

local tabs, tabButtons = {}, {}
local updaters = {}

local function selectTab(name)
    for n, page in pairs(tabs) do
        page.Visible = (n == name)
        tabButtons[n].BackgroundColor3 = (n == name) and COLORS.act or COLORS.item
    end
end

local function newTab(name)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 28)
    b.BackgroundColor3 = COLORS.item
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.TextColor3 = COLORS.text
    b.Text = name
    b.Parent = sidebar
    corner(b)
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -8, 1, -8)
    page.Position = UDim2.fromOffset(4, 4)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.CanvasSize = UDim2.new()
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = content
    local layout = Instance.new("UIListLayout", page)
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    tabs[name], tabButtons[name] = page, b
    connect(b.MouseButton1Click, function() selectTab(name) end)
    return page
end

local order = 0
local function nextOrder() order += 1; return order end

local function uiLabel(page, text, dynamic)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Size = UDim2.new(1, -6, 0, 0)
    l.AutomaticSize = Enum.AutomaticSize.Y
    l.Font = Enum.Font.Gotham
    l.TextSize = 12
    l.TextColor3 = COLORS.dim
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextWrapped = true
    l.Text = text
    l.LayoutOrder = nextOrder()
    l.Parent = page
    if dynamic then table.insert(updaters, function() l.Text = dynamic() end) end
    return l
end

local function uiSection(page, text)
    local l = uiLabel(page, text)
    l.Font = Enum.Font.GothamBold
    l.TextColor3 = COLORS.text
    return l
end

local function uiButton(page, text, fn, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -6, 0, 26)
    b.BackgroundColor3 = color or COLORS.item
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.TextColor3 = COLORS.text
    b.Text = text
    b.LayoutOrder = nextOrder()
    b.Parent = page
    corner(b)
    connect(b.MouseButton1Click, function() task.spawn(fn) end)
    return b
end

local function uiToggle(page, text, get, set)
    local b = uiButton(page, "", function()
        set(not get())
        markDirty()
    end)
    table.insert(updaters, function()
        local on = get()
        b.Text = (on and "[ON]  " or "[OFF] ") .. text
        b.BackgroundColor3 = on and COLORS.on or COLORS.off
    end)
    return b
end

local function uiInput(page, text, get, set)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, -6, 0, 26)
    holder.BackgroundTransparency = 1
    holder.LayoutOrder = nextOrder()
    holder.Parent = page
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Size = UDim2.new(0.45, 0, 1, 0)
    l.Font = Enum.Font.Gotham
    l.TextSize = 12
    l.TextColor3 = COLORS.dim
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextWrapped = true
    l.Text = text
    l.Parent = holder
    local box = Instance.new("TextBox")
    box.Position = UDim2.new(0.45, 0, 0, 0)
    box.Size = UDim2.new(0.55, 0, 1, 0)
    box.BackgroundColor3 = COLORS.item
    box.BorderSizePixel = 0
    box.Font = Enum.Font.Gotham
    box.TextSize = 12
    box.TextColor3 = COLORS.text
    box.ClearTextOnFocus = false
    box.Text = get()
    box.Parent = holder
    corner(box)
    connect(box.FocusLost, function()
        set(box.Text)
        box.Text = get()
        markDirty()
    end)
    return box
end

local function numInput(page, text, tbl, key, min, max)
    return uiInput(page, text, function() return tostring(tbl[key]) end, function(t)
        local v = tonumber(t)
        if v then tbl[key] = math.clamp(v, min, max) end
    end)
end

-- Campo que ajusta uma distribuicao {mean, sd, min, max} a partir da media.
local function delayInput(page, text, spec, minMean, maxMean)
    return uiInput(page, text, function() return tostring(spec.mean) end, function(t)
        local v = tonumber(t)
        if v then
            spec.mean = math.clamp(v, minMean, maxMean)
            spec.sd, spec.min, spec.max = spec.mean * 0.22, spec.mean * 0.55, spec.mean * 1.7
        end
    end)
end

local function listInput(page, text, tbl, key, after)
    return uiInput(page, text, function() return table.concat(tbl[key], ", ") end, function(t)
        tbl[key] = parseList(t)
        if after then after() end
    end)
end

local function setFarming(on)
    State.farming = on
    if not on then
        stopTween()
        State.status = "Parado"
        local _, hum, root = getCharacter()
        if hum and root then hum:MoveTo(root.Position) end
    else
        State.manual = false
        scheduleBreak()
    end
end

-- Executa uma acao com movimento manual (pausa o farm antes).
local function manualTask(fn)
    if State.manual then return end
    setFarming(false)
    State.manual = true
    local ok, err = pcall(fn, function() return State.running and State.manual end)
    if not ok then warn("[Ascendia Hub] " .. tostring(err)) end
    State.manual = false
end

local function bindingLine(f)
    local b = CONFIG.Bindings[f]
    return b and (Codec.pathString(b.path) .. ":" .. b.method) or "nao gravado"
end

---------------- Aba Farm ----------------
local pFarm = newTab("Farm")
uiToggle(pFarm, "Auto-farm (F6)", function() return State.farming end, function(v) setFarming(v) end)
uiLabel(pFarm, "", function()
    local lvl = readLevel()
    return ("Abates: %d   Nivel: %s   Ataque: %s"):format(State.kills, lvl and tostring(lvl) or "?",
        Remotes.has("Attack") and "remote gravado" or CONFIG.Farm.AttackMode)
end)
listInput(pFarm, "Alvos (vazio = todos)", CONFIG.Farm, "TargetNames")
listInput(pFarm, "Ignorar", CONFIG.Farm, "IgnoreNames")
uiLabel(pFarm, "", function() return "Pasta de inimigos: " .. Codec.pathString(CONFIG.Farm.EnemyFolder) end)
uiButton(pFarm, "Limpar pasta de inimigos", function() CONFIG.Farm.EnemyFolder = nil; markDirty() end)
local modeBtn = uiButton(pFarm, "", function()
    CONFIG.Farm.AttackMode = (CONFIG.Farm.AttackMode == "Tool") and "Click" or "Tool"
    markDirty()
end)
table.insert(updaters, function()
    modeBtn.Text = "Ataque sem remote: " .. CONFIG.Farm.AttackMode .. " (clique troca)"
end)
uiInput(pFarm, "Arma (nome exato)", function() return CONFIG.Farm.WeaponName or "" end,
    function(t) CONFIG.Farm.WeaponName = (t ~= "" and t) or nil end)
numInput(pFarm, "Distancia max. do alvo", CONFIG.Farm, "MaxTargetDistance", 20, 1000)
numInput(pFarm, "Alcance de ataque", CONFIG.Farm, "AttackRange", 3, 40)
delayInput(pFarm, "Intervalo medio de golpe (s)", CONFIG.Farm.AttackDelay, 0.12, 3)
uiSection(pFarm, "Skills")
uiToggle(pFarm, "Auto-skill", function() return CONFIG.Skills.Enabled end, function(v) CONFIG.Skills.Enabled = v end)
listInput(pFarm, "Teclas (ex.: Q, E)", CONFIG.Skills, "Keys")
delayInput(pFarm, "Cooldown medio (s)", CONFIG.Skills.Cooldown, 1, 120)
uiLabel(pFarm, "", function()
    local parts = {}
    for i = 1, 4 do table.insert(parts, ("Skill%d %s"):format(i, Remotes.has("Skill" .. i) and "ok" or "-")) end
    return "Remotes de skill: " .. table.concat(parts, "  ")
end)

---------------- Aba Quest/Floor ----------------
local pQuest = newTab("Quest")
uiToggle(pQuest, "Auto-quest (roda junto com o farm)", function() return CONFIG.Quest.Enabled end,
    function(v) CONFIG.Quest.Enabled = v; State.questAccepted = false end)
uiLabel(pQuest, "", function()
    return ("Aceitar: %s\nEntregar: %s\nNPC: %s"):format(bindingLine("QuestAccept"), bindingLine("QuestTurnIn"),
        CONFIG.Quest.NpcPos and Codec.pathString(CONFIG.Quest.NpcPath) or "nao gravado")
end)
numInput(pQuest, "Abates por quest (0 = tempo)", CONFIG.Quest, "KillsPerCycle", 0, 1000)
delayInput(pQuest, "Entregar a cada (s, media)", CONFIG.Quest.TurnInEvery, 20, 3600)
uiButton(pQuest, "Gravar NPC de quest mais proximo", recordQuestNpc)
uiButton(pQuest, "Ir ao NPC e interagir agora", function() manualTask(talkToQuestNpc) end)
uiSection(pQuest, "Troca de floor")
uiLabel(pQuest, "", function()
    local p = CONFIG.Floor.PortalPos
    return ("FloorUp: %s\nPortal: %s"):format(bindingLine("FloorUp"),
        p and ("%.0f, %.0f, %.0f"):format(p.x, p.y, p.z) or "nao gravado")
end)
uiButton(pQuest, "Gravar posicao do portal (fique em cima)", recordPortal)
uiButton(pQuest, "Subir floor agora", function() manualTask(floorUp) end, COLORS.act)
uiToggle(pQuest, "Subir automatico ao atingir nivel", function() return CONFIG.Floor.AutoEnabled end,
    function(v) CONFIG.Floor.AutoEnabled = v; State.floorDone = false end)
numInput(pQuest, "Nivel minimo (0 = nunca)", CONFIG.Floor, "MinLevel", 0, 10000)
uiLabel(pQuest, "Wiki: derrotar Lord of Cinder (Lv. 50) antes do Floor 2. Requisito real nao verificado.")

---------------- Aba Destino (rolls + codigos) ----------------
local pDest = newTab("Destino")
for _, kind in ipairs({ "Race", "Lineage", "Blessing" }) do
    uiSection(pDest, kind)
    listInput(pDest, "Parar ao tirar", CONFIG.Roll.Targets, kind)
    local b = uiButton(pDest, "", function()
        if State.rolling[kind] then State.rolling[kind] = false else rollLoop(kind) end
    end)
    table.insert(updaters, function()
        local on = State.rolling[kind]
        b.Text = (on and "Parar " or "Rolar ") .. kind .. "  (" .. bindingLine("Roll" .. kind) .. ")"
        b.BackgroundColor3 = on and COLORS.danger or COLORS.act
    end)
end
uiLabel(pDest, "Nomes da wiki: racas Cyborg, Viltrumite, Demon, Angel, Dwarf; linhagens Gojo, Otsutsuki, Hanma; bencaos Sin of Wrath, Godspeed, Sunshine.")
numInput(pDest, "Max. spins por rodada", CONFIG.Roll, "MaxSpins", 1, 500)
uiSection(pDest, "Codigos")
uiLabel(pDest, "", function()
    local pending = 0
    for _, c in ipairs(CODES) do if not CONFIG.Codes.Redeemed[c] then pending += 1 end end
    return ("%d codigos na lista, %d pendentes. RedeemCode: %s"):format(#CODES, pending, bindingLine("RedeemCode"))
end)
local codeBtn = uiButton(pDest, "", function()
    if State.redeeming then State.redeeming = false else redeemAll() end
end)
table.insert(updaters, function()
    codeBtn.Text = State.redeeming and "Parar resgate" or "Resgatar codigos pendentes"
    codeBtn.BackgroundColor3 = State.redeeming and COLORS.danger or COLORS.act
end)
uiButton(pDest, "Esquecer codigos ja tentados", function() CONFIG.Codes.Redeemed = {}; markDirty() end)

---------------- Aba Loot/Craft ----------------
local pLoot = newTab("Loot")
uiToggle(pLoot, "Auto-coleta (junto com o farm)", function() return CONFIG.Loot.Enabled end,
    function(v) CONFIG.Loot.Enabled = v end)
uiLabel(pLoot, "", function()
    return ("Pasta: %s\nCollect: %s"):format(Codec.pathString(CONFIG.Loot.Folder), bindingLine("Collect"))
end)
listInput(pLoot, "Nomes de drop", CONFIG.Loot, "Names", rebuildLootSet)
numInput(pLoot, "Raio de coleta", CONFIG.Loot, "Radius", 5, 200)
uiToggle(pLoot, "Usar firetouchinterest (mais arriscado)", function() return CONFIG.Loot.UseTouch end,
    function(v) CONFIG.Loot.UseTouch = v end)
uiButton(pLoot, "Limpar pasta/nomes de drop", function()
    CONFIG.Loot.Folder = nil; CONFIG.Loot.Names = {}; rebuildLootSet(); markDirty()
end)
uiSection(pLoot, "Crafting")
uiLabel(pLoot, "", function() return "Craft: " .. bindingLine("Craft") end)
numInput(pLoot, "Repeticoes", CONFIG.Craft, "Count", 1, 500)
local craftBtn = uiButton(pLoot, "", function()
    if State.crafting then State.crafting = false else craftLoop() end
end)
table.insert(updaters, function()
    craftBtn.Text = State.crafting and "Parar craft" or "Repetir craft gravado"
    craftBtn.BackgroundColor3 = State.crafting and COLORS.danger or COLORS.act
end)

---------------- Aba ESP/Mover ----------------
local pEsp = newTab("ESP/Mover")
uiToggle(pEsp, "ESP de mobs", function() return CONFIG.ESP.Mobs end, function(v) CONFIG.ESP.Mobs = v end)
uiToggle(pEsp, "ESP de bosses", function() return CONFIG.ESP.Bosses end, function(v) CONFIG.ESP.Bosses = v end)
uiToggle(pEsp, "ESP de loot", function() return CONFIG.ESP.Loot end, function(v) CONFIG.ESP.Loot = v end)
numInput(pEsp, "Distancia do ESP", CONFIG.ESP, "MaxDistance", 50, 5000)
numInput(pEsp, "HP minimo p/ boss", CONFIG.ESP, "BossHealth", 100, 1e7)
uiSection(pEsp, "Movimento")
numInput(pEsp, "Multiplicador de velocidade (1 = off)", CONFIG.Move, "SpeedMultiplier", 1, 2)
uiLabel(pEsp, "", function() return ("Reversoes do WalkSpeed no ultimo minuto: %d"):format(#Speed.reverts) end)
uiButton(pEsp, "Testar se o jogo reverte velocidade (5s)", speedTest)
uiToggle(pEsp, "Montar ao iniciar o farm", function() return CONFIG.Move.AutoMount end,
    function(v) CONFIG.Move.AutoMount = v end)
uiLabel(pEsp, "", function() return "Mount: " .. bindingLine("Mount") end)
numInput(pEsp, "Pausar se jogador a (studs, 0=off)", CONFIG.Safety, "PlayerNearPause", 0, 500)

---------------- Aba Aprender ----------------
local pLearn = newTab("Aprender")
uiToggle(pLearn, "Spy de remotes (modo aprendizado)", function() return Learn.enabled end, function(v)
    if v and not installSpy() then return end
    Learn.enabled = v
end)
local featBtn = uiButton(pLearn, "", function()
    Learn.selected = Learn.selected % #FEATURES + 1
    Learn.dirty = true
end)
table.insert(updaters, function()
    local f = FEATURES[Learn.selected]
    featBtn.Text = ("Funcao: %s (clique troca) [%s]"):format(f, bindingLine(f))
end)
local armBtn = uiButton(pLearn, "", function()
    if not Learn.enabled then notify("Ligue o spy primeiro."); return end
    Learn.armed = { feature = FEATURES[Learn.selected], untilT = os.clock() + 15 }
    notify("Faca a acao de " .. FEATURES[Learn.selected] .. " no jogo nos proximos 15s.")
end, COLORS.act)
table.insert(updaters, function()
    local a = Learn.armed
    if a and os.clock() > a.untilT then Learn.armed = nil; a = nil end
    armBtn.Text = a and ("Gravando %s... %ds"):format(a.feature, math.ceil(a.untilT - os.clock()))
        or "Gravar proxima chamada (15s)"
end)
uiButton(pLearn, "Apagar binding da funcao selecionada", function()
    CONFIG.Bindings[FEATURES[Learn.selected]] = nil
    markDirty()
    Learn.dirty = true
end, COLORS.danger)
uiLabel(pLearn, "Chamadas recentes: clique = liga a funcao selecionada; botao direito = mostra os argumentos no F9. [ruido] = remote que dispara sozinho o tempo todo.")
local logList = Instance.new("Frame")
logList.Size = UDim2.new(1, -6, 0, 0)
logList.AutomaticSize = Enum.AutomaticSize.Y
logList.BackgroundTransparency = 1
logList.LayoutOrder = nextOrder()
logList.Parent = pLearn
Instance.new("UIListLayout", logList).Padding = UDim.new(0, 2)

uiSection(pLearn, "Descoberta")
uiButton(pLearn, "Achar pasta de inimigos", findEnemyFolders)
uiButton(pLearn, "Analisar drops recentes (mate um mob antes)", analyzeDrops)
uiButton(pLearn, "Escanear tudo (console F9)", scanAll)
local candTitle = uiLabel(pLearn, "")
local candList = Instance.new("Frame")
candList.Size = UDim2.new(1, -6, 0, 0)
candList.AutomaticSize = Enum.AutomaticSize.Y
candList.BackgroundTransparency = 1
candList.LayoutOrder = nextOrder()
candList.Parent = pLearn
Instance.new("UIListLayout", candList).Padding = UDim.new(0, 2)

local function smallButton(parent, text, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 22)
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Font = Enum.Font.Code
    b.TextSize = 11
    b.TextColor3 = COLORS.text
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.TextTruncate = Enum.TextTruncate.AtEnd
    b.Text = " " .. text
    b.Parent = parent
    corner(b, 4)
    return b
end

local function refreshLearnLists()
    for _, c in ipairs(logList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
    for i, e in ipairs(Learn.entries) do
        if i > 25 then break end
        local text = ("%s %s %s (%d args)%s%s"):format(e.time, e.method == "InvokeServer" and "Invoke" or "Fire",
            Codec.pathString(e.path), e.n, e.count > 1 and (" x" .. e.count) or "", e.noisy and " [ruido]" or "")
        local b = smallButton(logList, text, e.noisy and COLORS.off or COLORS.item)
        b.MouseButton1Click:Connect(function() bindEntry(e, FEATURES[Learn.selected]) end)
        b.MouseButton2Click:Connect(function()
            print(("[Ascendia Hub] %s %s"):format(Codec.pathString(e.path), e.method))
            for a = 1, e.n do
                local ok, json = pcall(HttpService.JSONEncode, HttpService, e.raw[a])
                local okH, hint = pcall(HttpService.JSONEncode, HttpService, e.hints[a])
                print(("  arg%d = %s   dica: %s"):format(a, ok and json or "?", (e.hints[a] and okH) and hint or "-"))
            end
        end)
    end
    for _, c in ipairs(candList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
    candTitle.Text = Discovery.title
    for _, cand in ipairs(Discovery.candidates) do
        local b = smallButton(candList, cand.text, COLORS.act)
        b.MouseButton1Click:Connect(cand.apply)
    end
end

---------------- Aba Config ----------------
local pCfg = newTab("Config")
uiLabel(pCfg, "", function()
    return canSave and ("Config salva em " .. CONFIG_FILE .. (configDirty and " (alteracoes pendentes)" or ""))
        or "Executor sem writefile: a config NAO sera salva."
end)
uiButton(pCfg, "Salvar agora", function() if saveConfig() then notify("Config salva.") end end, COLORS.on)
uiLabel(pCfg, "", function()
    local lines = {}
    for _, f in ipairs(FEATURES) do table.insert(lines, ("%s: %s"):format(f, bindingLine(f))) end
    return table.concat(lines, "\n")
end)
uiSection(pCfg, "Humanizacao e seguranca")
uiInput(pCfg, "Pausa longa a cada (min, de)", function() return tostring(CONFIG.Human.BreakEveryMin / 60) end, function(t)
    local v = tonumber(t)
    if v then
        CONFIG.Human.BreakEveryMin = math.clamp(v, 1, 120) * 60
        CONFIG.Human.BreakEveryMax = math.max(CONFIG.Human.BreakEveryMax, CONFIG.Human.BreakEveryMin)
    end
end)
uiInput(pCfg, "Pausa longa a cada (min, ate)", function() return tostring(CONFIG.Human.BreakEveryMax / 60) end, function(t)
    local v = tonumber(t)
    if v then CONFIG.Human.BreakEveryMax = math.clamp(v * 60, CONFIG.Human.BreakEveryMin, 7200) end
end)
numInput(pCfg, "Vida minima (%)", CONFIG.Safety, "LowHealthPercent", 0, 95)
numInput(pCfg, "Remotes por segundo (max)", CONFIG.Safety, "RemoteBudgetPerSec", 1, 20)
uiButton(pCfg, "Apagar TODOS os bindings", function() CONFIG.Bindings = {}; markDirty(); Learn.dirty = true end, COLORS.danger)
local unloadBtn = uiButton(pCfg, "Descarregar hub (End)", function() end, COLORS.danger)
uiLabel(pCfg, "", function() return table.concat(State.log, "\n") end)

selectTab("Farm")

------------------------------------------------------------------------------------------------
-- Ciclo de vida
------------------------------------------------------------------------------------------------
local function unload()
    if not State.running then return end
    State.running = false
    State.farming = false
    State.redeeming, State.crafting, State.manual = false, false, false
    for k in pairs(State.rolling) do State.rolling[k] = false end
    Learn.enabled = false
    stopTween()
    if configDirty then saveConfig() end
    if Learn.hooked and Learn.oldNamecall and type(hookmetamethod) == "function" then
        -- O hook fica inerte (Learn.enabled=false) mesmo se a restauracao falhar.
        pcall(hookmetamethod, game, "__namecall", Learn.oldNamecall)
    end
    for _, c in ipairs(State.connections) do pcall(function() c:Disconnect() end) end
    table.clear(State.connections)
    local _, hum, root = getCharacter()
    if hum and root then
        hum:MoveTo(root.Position)
        if Speed.lastSet and Speed.base and math.abs(hum.WalkSpeed - Speed.lastSet) < 0.01 then hum.WalkSpeed = Speed.base end
    end
    if gui then gui:Destroy() end
    env.__AscendiaHub = nil
    print("[Ascendia Hub] Descarregado.")
end
connect(unloadBtn.MouseButton1Click, unload)

local function keyFromName(name, fallback)
    local ok, key = pcall(function() return Enum.KeyCode[name] end)
    return (ok and key) or fallback
end

connect(UserInputService.InputBegan, function(input, processed)
    if processed then return end
    local k = CONFIG.Keys
    if input.KeyCode == keyFromName(k.Toggle, Enum.KeyCode.F6) then
        setFarming(not State.farming)
    elseif input.KeyCode == keyFromName(k.Unload, Enum.KeyCode.End) then
        unload()
    elseif input.KeyCode == keyFromName(k.HideUI, Enum.KeyCode.RightControl) then
        window.Visible = not window.Visible
    end
end)

-- Anti-AFK: responde ao Idled do proprio Roblox (dispara apos ~20 min sem entrada).
connect(LocalPlayer.Idled, function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

connect(LocalPlayer.CharacterAdded, function()
    stopTween()
    State.mountedChar = nil
end)

-- Atualizacao da UI e tarefas leves, no nosso proprio thread.
task.spawn(function()
    local lastEsp, lastSave = 0, os.clock()
    while State.running do
        statusBar.Text = "Status: " .. State.status
        for _, fn in ipairs(updaters) do pcall(fn) end
        if Learn.dirty then
            Learn.dirty = false
            refreshLearnLists()
        end
        speedTick()
        if os.clock() - lastEsp > 0.4 then
            lastEsp = os.clock()
            if CONFIG.ESP.Mobs or CONFIG.ESP.Bosses or CONFIG.ESP.Loot then
                pcall(espTick)
            elseif next(ESP.objects) then
                for inst in pairs(ESP.objects) do espClear(inst) end
            end
        end
        if configDirty and os.clock() - lastSave > 3 then
            lastSave = os.clock()
            saveConfig()
        end
        task.wait(0.25)
    end
end)

env.__AscendiaHub = { Unload = unload, Config = CONFIG, State = State, Learn = Learn }

if not table.find(CONFIG.PlaceIds, game.PlaceId) then
    warn(("[Ascendia Hub] PlaceId %d nao esta em PlaceIds. Confira se esta no jogo certo."):format(game.PlaceId))
end

notify("Carregado. Aba Aprender: grave os remotes antes de ligar as funcoes.")
task.spawn(farmLoop)
