--[[
    Ascendia Hub v17 - arquivo unico (cole no executor; sem dependencias externas)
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

    Teclas padrao: F6 farm | RightControl minimiza | Delete panico | End descarrega (mude na aba Config).
]]

------------------------------------------------------------------------------------------------
-- CONFIG padrao (valores salvos em AscendiaHub/config.json sobrescrevem estes)
------------------------------------------------------------------------------------------------
local DEFAULT_CONFIG = {
    Version = 17,
    PlaceIds = { 99739404483021 }, -- confirmado: link oficial do jogo

    Farm = {
        TargetNames = {},  -- vazio = qualquer NPC com Humanoid (filtro parcial por nome do Model)
        IgnoreNames = { "Quest", "Merchant", "Shop", "Board", "Dummy", "Npc", "NPC" },
        EnemyFolder = nil, -- caminho aprendido (botao "Achar pasta de inimigos")
        MaxTargetDistance = 300,
        AttackRange = 9,
        StandOffset = 5,
        AttackMode = "Auto", -- "Auto" (remote aprendido -> botao Attack -> acao CAS -> Tool -> clique) | "Button" | "Action" | "Tool" | "Click"
        AutoLearnAttack = true, -- grava sozinho o remote de ataque na primeira luta (precisa de hookmetamethod)
        WeaponName = nil,
        TargetTimeout = 35,
        BossTimeout = 600, -- s maximos numa luta contra boss (o normal desiste em TargetTimeout)
        BossCovered = true, -- contra boss: fica embaixo do chao, so com o golpe alcancando (fora do alcance dele)
        CoverDepth = 2,     -- st extras abaixo do chao na posicao protegida
        MoveMode = "Fly",  -- "Fly" (voa direto, atravessando paredes) | "Teleport" (saltos/instantaneo) | "Walk" (Pathfinding)
        FlySpeed = 70,     -- studs/s (nao e teleporte; ~4x a caminhada padrao)
        FlyDistance = 0,   -- distancia horizontal do mob enquanto bate (0 = bem em cima)
        FlyHeight = 6,     -- altura sobre o mob (acima do alcance do golpe dele)
        AdaptiveHeight = true, -- sem dano desce, levando dano sobe; lembra a melhor altura de cada tipo de mob
        FlyHeightMin = 3, FlyHeightMax = 14,
        LookDown = false,  -- inclina o corpo para o mob (na v5 deitava o personagem e o golpe errava: desligado)
        Position = "Auto",   -- "Auto" (em cima -> embaixo -> de lado, ate tirar vida) | "Above" | "Below" | "Side"
        BelowDepth = 6.5,    -- st abaixo do mob no modo "Below" (o script publico farma assim, embaixo do chao)
        SideFallback = true, -- sem dano mesmo na altura minima: bate de lado, no chao (como a v4)
        SideDistance = 4,
        NoDamageTimeout = 6, -- s batendo sem tirar vida -> troca o metodo de ataque
        TargetPriority = "Nearest", -- "Nearest" (mais perto) | "LowestHP" (menos vida)
        AutoEquip = true,           -- equipa a arma sozinho (Tool da mochila ou botao Unsheathe/Equip)
        AutoBestWeapon = true,      -- troca sozinho para a melhor arma do inventario assim que ela aparece
        WeaponMeleeOnly = true,     -- melhor arma so entre as corpo a corpo (espadas); desligado inclui as de tiro
        WeaponPriority = {},        -- nomes em ordem de preferencia (opcional; vence o calculo automatico)
        ExploreWhenLost = true, -- mob da quest sumido (nem visto, nem ponto de spawn): voa pelo alto em espiral procurando
        FarmOthersWhenNoQuestMob = false, -- sem mob da quest por perto, bate no que tiver (so vale com Quest.OnlyQuestMobs desligado)
        QuestSearchDistance = 1500, -- ate onde procura o mob da quest
        AttackDelay = { mean = 0.26, sd = 0.06, min = 0.16, max = 0.45 },
        AttackSpeed = "Auto", -- "Normal" (AttackDelay) | "Fast" (FastDelay) | "Auto" (mede o que o servidor aceita)
        FastDelay = { mean = 0.12, sd = 0.02, min = 0.08, max = 0.2 },
        CalibratedInterval = nil, -- s; medido pelo modo Auto (salvo no perfil)
        SkipContested = true,     -- pula mob que outro jogador esta batendo
        ContestRadius = 14,
    },
    Buff = {
        Enabled = true,   -- aperta a tecla do modo forte (pedido do usuario: tecla H) durante as missoes
        Key = "H",
        When = "Combat",  -- "Combat" (liga na luta e desliga fora dela) | "Quest" (ligado com qualquer missao em andamento)
        OffAfter = 3,     -- s sem lutar para desligar (modo "Combat"; poupa o medidor do modo)
        UseKey = true,    -- sem habilidade de modo conhecida do jogo: usa a tecla
        Retry = 8,        -- s entre tentativas quando o modo nao ligou (cooldown/recurso)
        BlindRetry = 60,  -- s entre apertos quando o hub ainda nao sabe ler se o modo esta ligado
        ActiveAttr = nil, -- atributo que fica true com o modo ligado (aprendido no primeiro aperto)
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
        Enabled = true,
        AutoBoard = true, -- acha o quadro de quests sozinho (prompt com "quest" / setas douradas) e clica nos botoes
        NpcPath = nil, NpcPos = nil, -- aprendido em "Gravar NPC de quest"
        KillsPerCycle = 0,            -- 0 = so pela GUI; >0 = entrega apos N abates se a GUI nao mostrar progresso
        BoardCooldown = 20,           -- s minimos entre duas visitas ao quadro
        MaxActive = 3,                -- quests ao mesmo tempo (informado pelo usuario: o jogo deixa ate 3)
        Choose = "MostXp",            -- MostXp (padrao: XP acima de tudo) | XpPerKill | Fastest | Nearest
        TurnInEvery = { mean = 180, sd = 40, min = 90, max = 300 },
        CollectChests = true, -- abre os baus de recompensa das quests (o jogo so entrega fora de combate)
        ChestWait = 30,       -- s esperando o bau aparecer depois de sair da luta
        StuckRetry = 120,     -- s ate tentar de novo uma quest completa que nao soltou bau
        DoneGrace = 2,        -- s que uma quest completa pode sumir sozinha antes de ir entregar
        FocusAfter = 90,      -- s sem progresso numa quest aberta -> vai atras do mob dela (0 = desliga)
        OnlyQuestMobs = true, -- com quest ligada, so bate nos mobs que as quests ativas pedem
        FarmWhenNoQuest = false, -- sem nenhuma quest ativa (ex.: quadro sem S/A/B), farma qualquer mob enquanto espera
        MinRank = "B",        -- so pega quests deste rank para cima (ordem S > A > B > C > D > E > F)
        RankFirst = false,    -- true: ordena pelo rank antes do criterio "Melhor quest" (padrao: XP primeiro)
        AllowLowerRanks = false, -- sem quest do rank minimo disponivel, aceita as de rank menor
        FinishAllFirst = true, -- termina TODAS as quests pegas antes de voltar ao quadro (entregar e pegar mais)
        StallMinutes = 5,      -- min sem progresso em nenhuma quest aberta -> entrega/pega mesmo assim (0 = nunca)
        BossPriority = true,   -- quest de boss/miniboss disponivel (e o boss vivo) vem antes de tudo
        BossMakeRoom = true,   -- vagas cheias: abandona a quest aberta com menos progresso para pegar a de boss
        BossOnlyWhenUp = false, -- true: so pega a quest de boss com o boss vivo visto (vivo/timer); false: pega e vai ate ele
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
        Noclip = true,     -- atravessa paredes enquanto o farm/voo esta ligado (colisao desligada antes da fisica)
        TpStep = 40,       -- modo Teleporte: st por salto (0 = vai direto, instantaneo)
        TpDelay = 0.15,    -- modo Teleporte: s entre saltos
        HighRoute = true,  -- viagem longa com barreira no caminho: ja sai pelo alto (sobe, atravessa, desce)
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
        RemoteBudgetPerSec = 8,
        StopAfterMin = 0,  -- para o farm sozinho apos N minutos (0 = nunca)
        MaxDeaths = 3,     -- mortes em 5 min que fazem o farm parar (0 = nunca)
        RestTimeout = 90,  -- s maximos esperando a vida voltar (depois segue, para nao travar)
        Watchdog = 120,    -- s sem progresso no farm -> reinicia o loop (anti-travamento)
    },
    Perf = { LowGraphics = false, FpsCap = 30 },
    Native = {
        Enabled = true,   -- usa os sistemas do proprio jogo (ataque e quests) quando encontrados
        ReachHook = true, -- golpe acerta o alvo dentro de Reach studs (de cima), em vez da caixa na frente
        Reach = 12,
        UseInterval = 0.1, -- s entre chamadas de Use (o proprio jogo segura o cooldown; o script publico usa 0,05)
        EquipLearned = nil, -- pedido de equipar arma aprendido quando voce equipa uma no inventario: { event, data }
    },
    Keys = { Toggle = "F6", Minimize = "RightControl", Panic = "Delete", Unload = "End" },
    UI = { Scale = 0.9, Accent = "Roxo", StartMinimized = false, Notifications = true, Hud = true,
        Collapsed = { -- cartoes que comecam recolhidos (toque no titulo para abrir)
            ["Floor"] = true, ["Coleta de drops"] = true, ["Skills"] = true, ["Arma"] = true, ["Codigos"] = true,
            ["Crafting"] = true, ["Chamadas recentes"] = true, ["Descoberta"] = true, ["Atalhos"] = true,
            ["Comportamento humano"] = true, ["Gravacoes e hub"] = true,
        } },
    Profile = "default",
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
    "Collect", "Craft", "Mount", "EquipWeapon",
}
-- Que argumentos sao trocados na hora de repetir a chamada.
local FEATURE_RULES = {
    Attack = { target = true }, Skill1 = { target = true }, Skill2 = { target = true },
    Skill3 = { target = true }, Skill4 = { target = true },
    Collect = { loot = true }, RedeemCode = { code = true }, EquipWeapon = { weapon = true },
}
-- Intervalo minimo entre duas chamadas da mesma funcao (segundos).
local FEATURE_MIN_INTERVAL = {
    Attack = 0.07, Skill1 = 1, Skill2 = 1, Skill3 = 1, Skill4 = 1,
    RedeemCode = 2.5, RollRace = 1.5, RollLineage = 1.5, RollBlessing = 1.5,
    Collect = 0.4,
}

------------------------------------------------------------------------------------------------
-- Servicos
------------------------------------------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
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
    doneStuck = {},   -- id da quest completa sem bau -> ate quando ignorar
    unreachable = {}, -- tipo de mob atras de barreira -> ate quando pular
    chestsOpened = 0,
    loopBeat = 0,     -- ultimo "batimento" do farmLoop (anti-travamento)
    loopRestarts = 0,
    cardAppliers = {},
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
    attackFailed = {},     -- [metodo] = true quando nao tirou vida
    atkStats = {},         -- [metodo] = { sent, hits } para o diagnostico
    attackUsed = "?",      -- ultimo metodo de ataque usado (para a UI)
    autoLearnTried = false,
    autoLearned = false,   -- binding Attack veio do auto-aprendizado
    questMob = nil,        -- mob alvo lido do texto da quest
    questText = nil,
    nextQuestCheck = 0,
    nextBoardVisit = 0,
}

local gui -- ScreenGui do hub (criado na secao Interface)

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(State.connections, c)
    return c
end

local function notify(msg)
    print("[Ascendia Hub] " .. msg)
    table.insert(State.log, 1, os.date("%H:%M:%S") .. " " .. msg)
    if #State.log > 6 then table.remove(State.log) end
    if State.toasts == false then return end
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

-- "Slime-14a34e39-56e8-4bb8-ab36-71cc0..." -> "Slime" (sufixo GUID visto no jogo); tambem tira numeros finais.
local function baseName(name)
    local b = string.gsub(name, "%-%x+%-%x+%-%x+%-%x+%-%x+$", "")
    b = string.gsub(b, "[%s_%-]*%d+$", "")
    return b ~= "" and b or name
end

-- Progresso "a/b" em texto de quest. Ignora barras de XP/HP/mana. Retorna atual, maximo.
local function parseProgress(text)
    local lower = string.lower(text)
    if string.find(lower, "xp", 1, true) or string.find(lower, "hp", 1, true) or string.find(lower, "mana", 1, true)
        or string.find(lower, "%", 1, true) then
        return nil
    end
    local a, b = string.match(text, "(%d+)%s*/%s*(%d+)")
    a, b = tonumber(a), tonumber(b)
    if not a or not b or b <= 0 or b > 10000 or a > b * 10 then return nil end
    return a, b
end

local function findAnyIn(text, list)
    local lower = string.lower(text)
    for _, pat in ipairs(list) do
        if pat ~= "" and string.find(lower, string.lower(pat), 1, true) then return pat end
    end
    return nil
end

-- Maquina de estados do farm (pura: so decide; quem executa e o farmLoop).
-- o = observacoes do mundo; retorna acao, motivo.
local QuestMachine = {}
function QuestMachine.decide(o)
    if o.lowHealth then return "REST", "vida baixa" end
    if o.playerNear then return "WAIT", "jogador por perto" end
    if o.breakDue then return "BREAK", "pausa humana" end
    -- bau de recompensa da quest (do jogador) pronto: abre antes de qualquer luta
    if o.chestReady then return "CLAIM", "bau da quest pronto" end
    local quests = o.quests or (o.progress and { o.progress }) or {}
    local anyComplete, open, started = false, 0, false
    for _, q in ipairs(quests) do
        if q.cur >= q.max then anyComplete = true else open += 1 end
        if q.cur > 0 then started = true end
    end
    local hasMob = o.questMob ~= nil or (o.questMobs ~= nil and #o.questMobs > 0)
    -- "terminar todas antes de voltar": quadro so com tudo pronto, logo depois de pegar (nenhum abate ainda)
    -- ou quando nenhuma quest aberta anda ha muito tempo (mob sumido, quest impossivel)
    local backToBoard = not o.finishAll or open == 0 or o.stalled
    if o.questEnabled then
        -- quest de boss disponivel (boss vivo): passa na frente de tudo, ate de "terminar todas"
        if o.bossAvailable and o.boardReady then return "GET_QUEST", "quest de boss disponivel" end
        if anyComplete and o.boardReady and backToBoard then
            return "TURN_IN", open == 0 and "todas as quests completas" or "quests paradas: entregando as completas"
        end
        -- lista vinda do jogo (authoritative) e exata: lista vazia = sem quest, sem precisar da dica na tela
        if #quests == 0 and (o.authoritative or o.hintNewQuest or not o.hasQuest) and o.boardReady
            and not (o.authoritative and o.boardFull) then
            return "GET_QUEST", "sem quest ativa"
        end
        local occupied = o.occupied or #quests
        if #quests > 0 and occupied < (o.maxActive or 1) and not o.boardFull and o.boardReady
            and (backToBoard or not (started or anyComplete)) then
            return "GET_QUEST", ("pegando mais quests (%d/%d)"):format(occupied, o.maxActive)
        end
        if hasMob and (open > 0 or #quests == 0) then
            if o.questMobVisible then return "FARM_QUEST", "mob da quest a vista" end
            if o.questMobRemembered then return "SEEK_QUEST", "indo onde o mob da quest apareceu" end
        end
    end
    if o.questEnabled and o.onlyQuest then
        -- so mobs da quest: outro mob so quando nao ha NENHUMA quest e o usuario pediu para farmar enquanto espera
        if o.anyMobVisible and #quests == 0 and o.farmNoQuest then return "FARM_ANY", "sem quest: farmando enquanto espera" end
        return "SEARCH", hasMob and "procurando o mob da quest" or "sem quest ativa"
    end
    if o.anyMobVisible and (not o.questEnabled or o.farmOthers or not hasMob or (#quests > 0 and open == 0)) then
        return "FARM_ANY", "mob mais proximo"
    end
    return "SEARCH", "sem alvos por perto"
end

-- Le uma oferta de quest do quadro: XP de recompensa, abates pedidos e o mob. Pura.
-- Formatos aceitos (o texto real do jogo nao foi medido): "Defeat 5 Slimes", "0/5", "150 XP", "XP: 150", "+150 Exp".
local KILL_VERBS = { "defeat", "kill", "slay", "hunt", "derrote", "derrotar", "mate", "matar", "elimine" }
function QuestMachine.parseOffer(text, mobNames)
    local lower = string.lower(text)
    local xp = string.match(lower, "(%d[%d,%.]*)%s*e?xp") or string.match(lower, "e?xp%s*[:%+]?%s*(%d[%d,%.]*)")
    xp = xp and tonumber((string.gsub(xp, "[,%.]", ""))) or nil
    local kills
    for _, v in ipairs(KILL_VERBS) do
        local n = string.match(lower, v .. "%s+(%d+)")
        if n then kills = tonumber(n); break end
    end
    if not kills then
        local _, b = string.match(lower, "(%d+)%s*/%s*(%d+)")
        kills = tonumber(b)
    end
    local mob = mobNames and findAnyIn(text, mobNames) or nil
    if not kills and mob then
        local n = string.match(lower, "(%d+)%s+" .. string.lower(mob))
        kills = tonumber(n)
    end
    if kills and (kills <= 0 or kills > 10000) then kills = nil end
    -- rank na tela: "Rank S", "Rank: A", "[B]", "S-Rank", "S Rank" (formato real nao medido)
    local tier = string.match(lower, "rank%s*[:%-]?%s*([sabcdef])%f[^%w]") or string.match(text, "%[([SABCDEF])%]")
        or string.match(lower, "%f[%w]([sabcdef])%s*%-?%s*rank")
    tier = tier and string.upper(tier) or nil
    if not kills and not xp and not tier then return nil end
    return { xp = xp, kills = kills, mob = mob, text = text, tier = tier }
end

-- Ordena ofertas pela melhor primeiro. dist(mob) -> distancia conhecida ou nil. Pura.
-- Rank das quests (Tier na definicao do jogo; F/C/B/A/S vistos no script publico). Pura.
local RANK_VALUE = { S = 7, A = 6, B = 5, C = 4, D = 3, E = 2, F = 1 }
QuestMachine.RANKS = { "S", "A", "B", "C", "D", "E", "F" }
function QuestMachine.rankValue(tier)
    return RANK_VALUE[string.upper(tostring(tier or ""))] or 0
end
-- Separa as ofertas do rank minimo para cima. Sem nenhuma e com allowLower: devolve todas (fallback = true).
-- Oferta sem rank conhecido (tela sem a letra) passa, porque nao da para filtrar.
function QuestMachine.filterRanks(offers, minRank, allowLower)
    local min = QuestMachine.rankValue(minRank)
    local ok = {}
    for _, o in ipairs(offers) do
        local v = QuestMachine.rankValue(o.tier)
        if v == 0 or v >= min then table.insert(ok, o) end
    end
    if #ok == 0 and allowLower then return table.clone(offers), true end
    return ok, false
end

function QuestMachine.rankOffers(offers, criterion, dist, rankFirst)
    local function score(o)
        local xp, k = o.xp or 0, o.kills or 10
        if criterion == "MostXp" then return xp end
        if criterion == "Fastest" then return -k end
        if criterion == "Nearest" then
            local d = o.mob and dist and dist(o.mob)
            return d and -d or -1e9
        end
        return xp / math.max(k, 1)
    end
    local list = table.clone(offers)
    table.sort(list, function(a, b)
        if (a.boss == true) ~= (b.boss == true) then return a.boss == true end -- quest de boss sempre primeiro
        if rankFirst then
            local ra, rb = QuestMachine.rankValue(a.tier), QuestMachine.rankValue(b.tier)
            if ra ~= rb then return ra > rb end
        end
        local sa, sb = score(a), score(b)
        if sa ~= sb then return sa > sb end
        -- empate (ex.: XP da oferta desconhecido): rank maior primeiro
        local ra, rb = QuestMachine.rankValue(a.tier), QuestMachine.rankValue(b.tier)
        if ra ~= rb then return ra > rb end
        return (a.xp or 0) / math.max(a.kills or 10, 1) > (b.xp or 0) / math.max(b.kills or 10, 1)
    end)
    return list
end

-- Quest a largar para abrir vaga para a de boss (como o script publico): a aberta de menor valor,
-- valor = (boss 1000) + progresso% + rank; nunca uma completa nem uma do proprio boss. Pura.
function QuestMachine.pickAbandon(active, bossMob)
    local drop, cost
    for _, q in ipairs(active) do
        if q.id and q.cur < q.max and q.mob ~= bossMob then
            local v = (q.boss and 1000 or 0) + q.cur / math.max(q.max, 1) * 100 + QuestMachine.rankValue(q.tier)
            if not cost or v < cost then drop, cost = q, v end
        end
    end
    return drop
end

-- Melhor arma. Os campos do perfil (Data.Weapons.GetByName) nao foram medidos: o "poder" vem do maior numero
-- com dano/attack/power no nome; sem isso, raridade (escala comum de jogos, suposta) e por fim nivel. Pura.
local WEAPON_RARITY = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5, mythic = 6, mythical = 6,
    divine = 7, celestial = 7, secret = 8 }
function QuestMachine.weaponPower(profile)
    if type(profile) ~= "table" then return nil end
    local dmg
    local function scan(t, depth)
        for k, v in pairs(t) do
            if type(k) == "string" then
                local l = string.lower(k)
                if type(v) == "number" and v == v and v < 1e9 and (string.find(l, "damage", 1, true) or l == "dmg"
                    or string.find(l, "attack", 1, true) or l == "power") and not string.find(l, "speed", 1, true)
                    and not string.find(l, "cooldown", 1, true) then
                    dmg = math.max(dmg or v, v)
                elseif type(v) == "table" and depth < 2 then
                    scan(v, depth + 1)
                end
            end
        end
    end
    scan(profile, 0)
    local rarity, level = 0, 0
    for k, v in pairs(profile) do
        if type(k) == "string" then
            local l = string.lower(k)
            if type(v) == "string" and (l == "rarity" or l == "tier" or l == "grade") then
                rarity = WEAPON_RARITY[string.lower(v)] or 0
            elseif type(v) == "number" and (l == "levelrequirement" or l == "level" or l == "requiredlevel" or l == "minlevel") then
                level = v
            end
        end
    end
    return { dmg = dmg, rarity = rarity, level = level, ranged = profile.Projectile ~= nil }
end
-- a melhor que b? priority = lista de nomes do usuario (primeiro = melhor). Pura.
function QuestMachine.weaponBetter(a, b, priority)
    local pa, pb = table.find(priority or {}, a.name), table.find(priority or {}, b.name)
    if pa or pb then return pa ~= nil and (pb == nil or pa < pb) end
    local wa, wb = a.power or {}, b.power or {}
    if wa.dmg and wb.dmg and wa.dmg ~= wb.dmg then return wa.dmg > wb.dmg end
    if (wa.dmg ~= nil) ~= (wb.dmg ~= nil) then return wa.dmg ~= nil end
    if (wa.rarity or 0) ~= (wb.rarity or 0) then return (wa.rarity or 0) > (wb.rarity or 0) end
    if (wa.level or 0) ~= (wb.level or 0) then return (wa.level or 0) > (wb.level or 0) end
    return false
end
-- Escolhe a melhor entre as que o jogador tem e pode usar. Pura.
function QuestMachine.pickWeapon(list, opts)
    local best
    for _, w in ipairs(list) do
        local p = w.power or {}
        local usable = not (opts.meleeOnly and p.ranged) and not (opts.level and (p.level or 0) > opts.level)
            and not (opts.blocked and opts.blocked[w.name])
        if usable and (not best or QuestMachine.weaponBetter(w, best, opts.priority)) then best = w end
    end
    return best
end
-- Pedido aprendido: copia os dados trocando o nome da arma por um marcador; so tipos simples (vai para o JSON). Pura.
function QuestMachine.weaponTemplate(data, name)
    local found = false
    local function copy(v, depth)
        if type(v) == "string" then
            if v == name then found = true; return { __weapon = true } end
            return v
        elseif type(v) == "number" or type(v) == "boolean" then
            return v
        elseif type(v) == "table" and depth < 4 then
            local out = {}
            for k, x in pairs(v) do
                if type(k) ~= "string" and type(k) ~= "number" then return nil end
                local c = copy(x, depth + 1)
                if c == nil then return nil end
                out[k] = c
            end
            return out
        end
        return nil
    end
    local t = copy(data, 0)
    return found and t or nil
end
function QuestMachine.weaponFill(template, name)
    if type(template) ~= "table" then return template end
    if template.__weapon then return name end
    local out = {}
    for k, v in pairs(template) do out[k] = QuestMachine.weaponFill(v, name) end
    return out
end

-- Altura adaptativa sobre o mob. ev: "nodamage" (nao acertamos) | "hurt" (levamos dano). Pura.
function QuestMachine.adaptHeight(h, ev, minH, maxH)
    if ev == "nodamage" then return math.max(minH, h - 1.5) end
    if ev == "hurt" then return math.min(maxH, h + 2) end
    return math.clamp(h, minH, maxH)
end

-- Calibracao da velocidade de ataque: amostras { interval, dps } do mais lento ao mais rapido.
-- O servidor limita o dano por segundo; bater mais rapido que esse limite so gasta pedidos.
local AttackTune = { STEPS = { 0.40, 0.30, 0.24, 0.19, 0.15, 0.12, 0.10, 0.08 }, STAGE_TIME = 3 }
function AttackTune.done(samples)
    local n = #samples
    if n >= #AttackTune.STEPS then return true end
    if n < 3 then return false end
    local bestBefore = 0
    for i = 1, n - 2 do bestBefore = math.max(bestBefore, samples[i].dps) end
    -- dois passos seguidos sem ganhar 8%: chegou no limite do servidor
    return samples[n].dps < bestBefore * 1.08 and samples[n - 1].dps < bestBefore * 1.08
end
function AttackTune.choose(samples)
    local best = 0
    for _, sm in ipairs(samples) do best = math.max(best, sm.dps) end
    if best <= 0 then return nil end
    local pick
    for _, sm in ipairs(samples) do
        if sm.dps >= best * 0.92 and (not pick or sm.interval > pick) then pick = sm.interval end
    end
    return pick
end

-- Ganho de XP entre duas leituras "Xp. a / b"; trata a virada de nivel. Pura.
function QuestMachine.xpGain(prev, cur)
    if not prev or not cur then return 0 end
    if cur.b == prev.b and cur.a >= prev.a then return cur.a - prev.a end
    if cur.a < prev.a or cur.b ~= prev.b then return math.max(0, prev.b - prev.a) + cur.a end
    return 0
end

-- Escolhe o alvo numa lista {d=distancia, hp=vida}. Pura.
function QuestMachine.pick(list, priority)
    local best
    for _, e in ipairs(list) do
        if not best then
            best = e
        elseif priority == "LowestHP" then
            if e.hp < best.hp or (e.hp == best.hp and e.d < best.d) then best = e end
        elseif e.d < best.d then
            best = e
        end
    end
    return best
end


------------------------------------------------------------------------------------------------
-- Config persistente
------------------------------------------------------------------------------------------------
local CONFIG = deepCopy(DEFAULT_CONFIG)
local CONFIG_DIR = "AscendiaHub"
local PROFILE_DIR = CONFIG_DIR .. "/profiles"
local LAST_FILE = CONFIG_DIR .. "/last_profile.txt"
local canSave = type(writefile) == "function" and type(readfile) == "function"
local configDirty = false

local function markDirty() configDirty = true end

-- Nome de perfil seguro para arquivo.
local function cleanProfileName(name)
    local n = string.gsub(tostring(name or ""), "[^%w%-_ ]", "")
    n = string.match(n, "^%s*(.-)%s*$")
    if n == "" then n = "default" end
    return string.sub(n, 1, 32)
end

local function profilePath(name) return PROFILE_DIR .. "/" .. cleanProfileName(name) .. ".json" end

-- Volta CONFIG aos padroes SEM trocar as tabelas (a UI guarda referencias a CONFIG.Farm etc.).
local function resetInPlace(dst, def)
    for k in pairs(dst) do
        if def[k] == nil then dst[k] = nil end
    end
    for k, v in pairs(def) do
        if type(v) == "table" and type(dst[k]) == "table" and not isArray(v) then
            resetInPlace(dst[k], v)
        else
            dst[k] = deepCopy(v)
        end
    end
end

local function ensureDirs()
    if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return end
    if not isfolder(CONFIG_DIR) then makefolder(CONFIG_DIR) end
    if not isfolder(PROFILE_DIR) then makefolder(PROFILE_DIR) end
end

local function saveConfig()
    if not canSave then return false end
    local ok, err = pcall(function()
        ensureDirs()
        CONFIG.Profile = cleanProfileName(CONFIG.Profile)
        writefile(profilePath(CONFIG.Profile), HttpService:JSONEncode(CONFIG))
        writefile(LAST_FILE, CONFIG.Profile)
    end)
    if not ok then warn("[Ascendia Hub] Falha ao salvar perfil: " .. tostring(err)) end
    configDirty = false
    return ok
end

-- Carrega um perfil por cima dos padroes. Retorna true, ou false e o motivo.
local function loadProfile(name)
    name = cleanProfileName(name)
    if not canSave or type(isfile) ~= "function" then return false, "executor sem readfile/isfile" end
    local path = profilePath(name)
    if not isfile(path) then return false, "perfil nao existe" end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if not ok or type(data) ~= "table" then return false, "arquivo invalido" end
    if data.Version == 6 then data.Version = 7 end -- v6 -> v7: so campos novos
    if data.Version == 4 or data.Version == 5 then
        -- v4/v5 -> v6: mantem gravacoes e ajustes; volta voo, inclinacao e velocidade medida para os padroes novos
        -- (a medicao da v5 pode ter sido feita com golpes que nao acertavam)
        if type(data.Farm) == "table" then
            data.Farm.FlyHeight, data.Farm.FlyDistance, data.Farm.LookDown, data.Farm.CalibratedInterval = nil, nil, nil, nil
        end
        if data.Version == 4 and type(data.Safety) == "table" then data.Safety.RemoteBudgetPerSec = nil end
        data.Version = 7
    end
    if data.Version == 7 then data.Version = 8 end -- v7 -> v8: so campos novos (baus, tempos limite)
    if data.Version == 8 then
        -- v8 -> v9: metodos marcados como quebrados e a escala antiga nao valem mais (hub compacto)
        if type(data.UI) == "table" then data.UI.Scale = nil end
        data.Version = 9
    end
    if data.Version == 9 then data.Version = 10 end -- v9 -> v10: so campos novos (noclip, teleporte)
    if data.Version == 10 then
        -- v10 -> v11: o perfil salvo trazia "bater em outros mobs" ligado; agora so os mobs da quest
        if type(data.Farm) == "table" then data.Farm.FarmOthersWhenNoQuestMob = nil end
        data.Version = 11
    end
    if data.Version == 11 then data.Version = 12 end -- v11 -> v12: so campos novos (terminar todas, boss)
    if data.Version == 12 then data.Version = 13 end -- v12 -> v13: so campos novos (melhor arma)
    if data.Version == 13 then data.Version = 14 end -- v13 -> v14: sem campos novos (rota por cima de barreiras)
    if data.Version == 14 then
        -- v14 -> v15: pedido do usuario: XP acima de tudo e quest de boss mesmo sem ver o boss vivo
        if type(data.Quest) == "table" then data.Quest.Choose, data.Quest.RankFirst, data.Quest.BossOnlyWhenUp = nil, nil, nil end
        data.Version = 15
    end
    if data.Version == 15 then data.Version = 16 end -- v15 -> v16: so campos novos (modo da tecla H)
    if data.Version == 16 then
        -- v16 -> v17: modo forte agora liga na luta e desliga fora dela (pedido do usuario)
        if type(data.Buff) == "table" then data.Buff.When = nil end
        data.Version = 17
    end
    if data.Version ~= DEFAULT_CONFIG.Version then return false, "perfil de outra versao" end
    resetInPlace(CONFIG, DEFAULT_CONFIG)
    deepMerge(CONFIG, data)
    CONFIG.PlaceIds = deepCopy(DEFAULT_CONFIG.PlaceIds)
    CONFIG.Profile = name
    configDirty = false
    return true
end

local function listProfiles()
    local names = {}
    if type(listfiles) ~= "function" or type(isfolder) ~= "function" or not isfolder(PROFILE_DIR) then return names end
    local ok, files = pcall(listfiles, PROFILE_DIR)
    if not ok then return names end
    for _, f in ipairs(files) do
        local n = string.match(f, "([^/\\]+)%.json$")
        if n then table.insert(names, n) end
    end
    table.sort(names)
    return names
end

do -- carrega o ultimo perfil usado
    local last = "default"
    if canSave and type(isfile) == "function" and isfile(LAST_FILE) then
        local ok, txt = pcall(readfile, LAST_FILE)
        if ok and txt then last = txt end
    end
    local ok, why = loadProfile(last)
    if not ok and why ~= "perfil nao existe" and why ~= "executor sem readfile/isfile" then
        warn("[Ascendia Hub] Perfil '" .. last .. "' ignorado: " .. why)
    end
end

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
    if t == "Weapon" then return ctx and ctx.weapon, ctx ~= nil and ctx.weapon ~= nil end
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
-- Tipo do mob: atributo MobType (visto num script publico do jogo; nao medido aqui) ou o nome sem o GUID.
local function mobType(model)
    local t = model:GetAttribute("MobType")
    return type(t) == "string" and t ~= "" and t or baseName(model.Name)
end

local function asMob(hum, applyTargetFilter)
    local model = hum.Parent
    if not model or not model:IsA("Model") or hum.Health <= 0 or hum.MaxHealth <= 0 then return nil end
    if model == LocalPlayer.Character or Players:GetPlayerFromCharacter(model) then return nil end
    -- invocacoes de jogadores e NPCs pacificos (atributos vistos no mesmo script publico)
    if model:GetAttribute("Friendly") or model:GetAttribute("NonCombat") or model:GetAttribute("Summoned")
        or model:GetAttribute("Owner") ~= nil or model:GetAttribute("OwnerUserId") ~= nil then return nil end
    -- invulneravel (acabou de nascer): golpes nao tiram vida e o hub achava que o ataque estava quebrado
    local iframes = tonumber(model:GetAttribute("IFramesUntil"))
    if iframes and iframes > workspace:GetServerTimeNow() then return nil end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
        or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
    if not root or not root:IsA("BasePart") then return nil end
    local p = root.Position
    if p.X ~= p.X or math.abs(p.Y) > 1e5 then return nil end
    local folder = enemyFolder()
    if folder and not model:IsDescendantOf(folder) then return nil end
    if not folder then -- pasta dos vivos do jogo (workspace.Alive), quando existe
        local alive = workspace:FindFirstChild("Alive")
        if alive and not model:IsDescendantOf(alive) then return nil end
    end
    if nameMatches(model.Name, CONFIG.Farm.IgnoreNames) then return nil end
    if applyTargetFilter then
        local list = CONFIG.Farm.TargetNames
        if type(applyTargetFilter) == "table" then list = applyTargetFilter end
        if #list > 0 and not nameMatches(model.Name, list) then return nil end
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
        elseif rules.weapon and type(entry.raw[i]) == "string" and Learn.isWeapon and Learn.isWeapon(entry.raw[i]) then
            enc = { __t = "Weapon" }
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
        State.loopBeat = os.clock()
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

------------------------------------------------------------------------------------------------
-- Voo: move a HumanoidRootPart em linha reta (sem colisao) a FlySpeed studs/s e gruda no alvo.
-- Nao e teleporte: o deslocamento por frame e limitado pela velocidade.
------------------------------------------------------------------------------------------------
local Fly = {
    active = false,
    goal = nil,       -- Vector3 fixo
    follow = nil,     -- BasePart do mob a seguir
    offsetDir = Vector3.new(0, 0, 1),
    nextJitter = 0,
    speed = 70,
    arrived = false,
    hover = nil,      -- BodyVelocity que anula a gravidade
    side = false,     -- true = bate de lado, no nivel do mob (fallback da v4)
    below = false,    -- true = fica BelowDepth st embaixo do mob (como o script publico)
    savedCollide = {},
    height = nil,     -- altura atual sobre o mob (adaptativa); nil = CONFIG.Farm.FlyHeight
    lastSet = nil,    -- ultima posicao que escrevemos (detecta o servidor puxando de volta)
    rubber = {},      -- tempos das puxadas
    speedFactor = 1,  -- cai 15% a cada 3 puxadas em 10 s
}

local function flyEnsureHover(root)
    if Fly.hover and Fly.hover.Parent == root then return end
    if Fly.hover then Fly.hover:Destroy() end
    local bv = Instance.new("BodyVelocity")
    bv.Name = tostring(rng:NextInteger(1000, 9999))
    bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    bv.Velocity = Vector3.zero
    bv.P = 1e4
    bv.Parent = root
    Fly.hover = bv
end

local function flyRestoreCollisions()
    for part, was in pairs(Fly.savedCollide) do
        if part.Parent then part.CanCollide = was end
    end
    table.clear(Fly.savedCollide)
end

local function flyStop()
    Fly.active, Fly.goal, Fly.follow, Fly.arrived, Fly.lastSet = false, nil, nil, false, nil
    if Fly.hover then Fly.hover:Destroy(); Fly.hover = nil end
    flyRestoreCollisions()
end

-- Voo e teleporte usam o mesmo motor (posicao escrita a cada quadro); so "Walk" anda pelo chao.
function Fly.air() return CONFIG.Farm.MoveMode ~= "Walk" end

local function flyNewSpeed()
    local s = CONFIG.Farm.FlySpeed * Fly.speedFactor
    Fly.speed = gaussian(s, s * 0.08, s * 0.8, s * 1.15)
end

local function flySetFollow(mobRoot, myPos)
    if Fly.follow ~= mobRoot then
        local flat = Vector3.new(myPos.X - mobRoot.Position.X, 0, myPos.Z - mobRoot.Position.Z)
        local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
        Fly.offsetDir = CFrame.Angles(0, math.rad(rng:NextNumber(-30, 30)), 0):VectorToWorldSpace(dir)
        Fly.nextJitter = os.clock() + rng:NextNumber(2, 4)
        flyNewSpeed()
    end
    Fly.follow, Fly.goal, Fly.active = mobRoot, nil, true
end

local function flySetGoal(pos)
    if Fly.goal ~= pos then flyNewSpeed() end
    Fly.goal, Fly.follow, Fly.active, Fly.arrived = pos, nil, true, false
end

local function flyStep(dt)
    if not Fly.active then return end
    local char, hum, root = getCharacter()
    if not char then return end
    local goal, lookAt
    if Fly.follow then
        local r = Fly.follow
        if not r.Parent then Fly.active = false; return end
        if os.clock() > Fly.nextJitter then -- pequena variacao de angulo enquanto bate
            Fly.offsetDir = CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0):VectorToWorldSpace(Fly.offsetDir)
            Fly.nextJitter = os.clock() + rng:NextNumber(2, 4)
        end
        if Fly.side then -- modo de lado (v4): no nivel do mob, a SideDistance dele
            goal = r.Position + Fly.offsetDir * CONFIG.Farm.SideDistance
        elseif Fly.below and Fly.covered then -- boss: corpo inteiro embaixo do chao, golpe ainda alcancando
            if not Fly.coverAt or os.clock() - Fly.coverAt > 0.25 or Fly.coverFor ~= r then
                Fly.coverAt, Fly.coverFor = os.clock(), r
                Fly.coverGoal = Fly.coverPoint(r, char, root)
            end
            goal = Vector3.new(r.Position.X, Fly.coverGoal.Y, r.Position.Z)
        elseif Fly.below then -- embaixo do mob, fora do alcance do golpe dele
            goal = r.Position - Vector3.new(0, CONFIG.Farm.BelowDepth, 0)
        else
            local h = Fly.height or CONFIG.Farm.FlyHeight
            goal = r.Position + Fly.offsetDir * CONFIG.Farm.FlyDistance + Vector3.new(0, h, 0)
        end
        lookAt = r.Position
    else
        goal = Fly.goal
    end
    if not goal then return end
    flyEnsureHover(root)
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            if Fly.savedCollide[p] == nil then Fly.savedCollide[p] = true end
            p.CanCollide = false
        end
    end
    local pos = root.Position
    if type(isnetworkowner) == "function" and os.clock() >= (Fly.nextOwnerCheck or 0) then
        Fly.nextOwnerCheck = os.clock() + 1
        local okO, own = pcall(isnetworkowner, root)
        State.netOwner = okO and own or nil -- false: o servidor controla a fisica (noclip do cliente nao vale)
    end
    -- Servidor puxou o personagem de volta (anti-teleporte): desacelera o voo.
    if Fly.lastSet and (pos - Fly.lastSet).Magnitude > 8 then
        local now = os.clock()
        table.insert(Fly.rubber, now)
        while Fly.rubber[1] and now - Fly.rubber[1] > 10 do table.remove(Fly.rubber, 1) end
        if #Fly.rubber >= 3 and Fly.speedFactor > 0.5 then
            Fly.speedFactor = math.max(0.5, Fly.speedFactor * 0.85)
            table.clear(Fly.rubber)
            flyNewSpeed()
            notify(("O jogo puxou o personagem de volta; voo reduzido para %d%%."):format(math.floor(Fly.speedFactor * 100)))
        end
    end
    local delta = goal - pos
    local dist = delta.Magnitude
    local stepLen = Fly.speed * math.min(dt, 0.1)
    if CONFIG.Farm.MoveMode == "Teleport" and dist > 8 then
        -- teleporte: salto de TpStep st a cada TpDelay s (0 = direto); perto do alvo volta ao voo suave
        if os.clock() >= (Fly.tpNext or 0) then
            local jump = CONFIG.Move.TpStep
            stepLen = (jump <= 0) and dist or jump * Fly.speedFactor
            Fly.tpNext = os.clock() + CONFIG.Move.TpDelay
            Fly.tpJumps = (Fly.tpJumps or 0) + 1
            Fly.maxJump = math.max(Fly.maxJump or 0, math.min(stepLen, dist))
        else
            stepLen = 0
        end
    end
    local newPos = (dist <= stepLen) and goal or (pos + delta.Unit * stepLen)
    local face
    local above = lookAt and (newPos.Y - lookAt.Y) > 2 and not Fly.below
    if above and CONFIG.Farm.LookDown and dist <= stepLen + 0.5 then
        -- olha para o mob de cima; mira um pouco alem dele para nunca ficar exatamente na vertical
        face = lookAt - Fly.offsetDir * 1.5
    elseif lookAt then
        face = Vector3.new(lookAt.X, newPos.Y, lookAt.Z)
    else
        face = newPos + Vector3.new(delta.X, 0, delta.Z)
    end
    if (face - newPos).Magnitude < 0.05 then face = newPos + root.CFrame.LookVector end
    root.CFrame = CFrame.lookAt(newPos, face)
    root.AssemblyLinearVelocity = Vector3.zero
    Fly.lastSet = newPos
    Fly.arrived = dist <= stepLen + 0.5
    if hum:GetState() == Enum.HumanoidStateType.Freefall then
        hum:ChangeState(Enum.HumanoidStateType.Running) -- evita animacao de queda
    end
end

-- Farm ligado e vida abaixo do limite: interrompe viagens para ir descansar.
local function farmLowHealth(hum)
    return State.farming and not State.resting and hum ~= nil and healthPercent(hum) < CONFIG.Safety.LowHealthPercent
        and os.clock() >= (State.restSkipUntil or 0)
end

local Flow = {} -- funcoes do ciclo (tabela para nao estourar o limite de 200 locais)

-- Tempo maximo de uma viagem: proporcional a distancia (viagens longas nao estouram mais o limite fixo). Pura.
function Flow.travelLimit(dist, speed)
    return math.max(20, dist / math.max(speed or 1, 1) * 1.6 + 10)
end

-- Rota por cima de uma barreira: sobe na vertical ate 'cruise', atravessa nessa altura, depois desce. Pura.
function Flow.overRoute(from, to, cruise)
    local y = math.max(cruise, from.Y, to.Y)
    return { Vector3.new(from.X, y, from.Z), Vector3.new(to.X, y, to.Z) }
end

function Flow.rayParams()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local skip = { LocalPlayer.Character }
    for _, n in ipairs({ "Alive", "Mobs", "Enemies", "NPCs" }) do
        local f = workspace:FindFirstChild(n)
        if f then table.insert(skip, f) end
    end
    params.FilterDescendantsInstances = skip
    return params
end

-- Altura do chao em (x, z): raycast de cima para baixo. nil = sem raycast ou nada embaixo.
function Flow.groundY(x, z, fromY)
    if not RaycastParams then return nil end
    local ok, y = pcall(function()
        local hit = workspace:Raycast(Vector3.new(x, fromY + 1000, z), Vector3.new(0, -2500, 0), Flow.rayParams())
        return hit and hit.Position.Y or nil
    end)
    return ok and y or nil
end

-- Viagem longa com algo no caminho: ja sai pelo alto (Move.HighRoute), sem esperar ficar preso.
function Flow.highRoute(here, there, alive)
    if not CONFIG.Move.HighRoute or (here - there).Magnitude < 100 then return false end
    local top = Flow.obstacleTop(here, there)
    if not top or top <= math.min(here.Y, there.Y) + 3 then return false end
    State.highRoutes = (State.highRoutes or 0) + 1
    State.status = ("Barreira no caminho: indo pelo alto (%.0f st)"):format(top + 12 - here.Y)
    for _, wp in ipairs(Flow.overRoute(here, there, math.min(top + 12, here.Y + 800))) do
        if not Flow.flyLeg(wp, alive, 25) then break end
    end
    return true
end

-- Altura da posicao protegida contra boss (pura): abaixo do chao o corpo inteiro (clearance = topo do corpo
-- acima do root), e abaixo do fundo do boss; mas nunca mais longe do que o golpe alcanca (reach).
function QuestMachine.coverY(bottomY, groundY, clearance, depth, extra, mobY, reach)
    local y = bottomY - depth - extra
    if groundY then y = math.min(y, groundY - clearance - extra) end
    return math.max(y, mobY - reach)
end

-- Ponto protegido embaixo do boss: chao por raycast (ignorando o boss e os mobs), corpo medido uma vez.
function Fly.coverPoint(mobRoot, char, root)
    local model = mobRoot.Parent
    local bottom = mobRoot.Position.Y - 3
    pcall(function()
        local cf, size = model:GetBoundingBox()
        bottom = cf.Position.Y - size.Y / 2
    end)
    if Fly.bodyFor ~= char then
        Fly.bodyFor, Fly.bodyClear = char, 3.5
        pcall(function()
            local cf, size = char:GetBoundingBox()
            Fly.bodyClear = math.max(1, cf.Position.Y + size.Y / 2 - root.Position.Y) + 0.5
        end)
    end
    local g
    if RaycastParams then
        pcall(function()
            local params = Flow.rayParams()
            local skip = params.FilterDescendantsInstances
            table.insert(skip, model)
            params.FilterDescendantsInstances = skip
            local p = mobRoot.Position
            local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 60, p.Z), Vector3.new(0, -400, 0), params)
            g = hit and hit.Position.Y or nil
        end)
    end
    State.coverGround = g
    local y = QuestMachine.coverY(bottom, g, Fly.bodyClear, CONFIG.Farm.CoverDepth, Fly.coverExtra or 0,
        mobRoot.Position.Y, math.max(CONFIG.Native.Reach - 0.5, 3))
    return Vector3.new(mobRoot.Position.X, y, mobRoot.Position.Z)
end

-- Ponto n da espiral de busca em volta de 'anchor' (aneis de 'step' st, 6 pontos por anel). Pura.
function Flow.explorePoint(anchor, n, step)
    local ring = math.floor((n - 1) / 6) + 1
    local k = (n - 1) % 6
    local a = math.rad(k * 60 + ring * 30)
    return anchor + Vector3.new(math.cos(a), 0, math.sin(a)) * (ring * step)
end

-- Altura do topo do que esta entre 'from' e 'to' (raycast ignorando personagem e mobs). nil = nada no caminho
-- ou raycast indisponivel. Amostra o topo ao longo de ate 200 st depois do ponto de batida.
function Flow.obstacleTop(from, to)
    if not RaycastParams then return nil end
    local ok, top = pcall(function()
        local params = Flow.rayParams()
        local delta = to - from
        local hit = workspace:Raycast(from, delta, params)
        if not hit then return nil end
        local flat = Vector3.new(delta.X, 0, delta.Z)
        local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.zero
        local best = hit.Position.Y
        for i = 0, 13 do
            local q = hit.Position + dir * (i * 15)
            local down = workspace:Raycast(Vector3.new(q.X, from.Y + 1500, q.Z), Vector3.new(0, -3000, 0), params)
            if down then best = math.max(best, down.Position.Y) end
        end
        return best
    end)
    return ok and top or nil
end

-- Um trecho do voo: vai ate p (ou desiste em 'timeout' s / sem avancar 4 s). true se chegou.
function Flow.flyLeg(p, alive, timeout)
    flySetGoal(p)
    local t0, bestD, bestAt = os.clock(), math.huge, os.clock()
    while alive() and Fly.active and os.clock() - t0 < timeout do
        local _, _, root = getCharacter()
        if not root then return false end
        State.loopBeat = os.clock()
        local d = (root.Position - p).Magnitude
        if d <= 3 or Fly.arrived then return true end
        if d < bestD - 2 then bestD, bestAt = d, os.clock() elseif os.clock() - bestAt > 4 then return false end
        task.wait(0.05)
    end
    return false
end

local function flyTo(pos, within, alive)
    local _, _, rs = getCharacter()
    if rs and Flow.highRoute(rs.Position, pos, alive) and not alive() then return false end
    flySetGoal(pos)
    local t0 = os.clock()
    local _, _, r0 = getCharacter()
    local limit = r0 and Flow.travelLimit((r0.Position - pos).Magnitude, Fly.speed) or 30
    local bestD, bestAt, nudges = math.huge, os.clock(), 0
    while alive() and Fly.active do
        local _, hum, root = getCharacter()
        if not root or farmLowHealth(hum) then return false end
        State.loopBeat = os.clock()
        local d = (root.Position - pos).Magnitude
        if d <= within or Fly.arrived then return true end
        if d < bestD - 2 then
            bestD, bestAt = d, os.clock()
        elseif os.clock() - bestAt > 5 then
            -- sem chegar mais perto ha 5 s: barreira que o jogo segura (o noclip nao basta quando o servidor
            -- controla a fisica do personagem). Passa POR CIMA: acha o topo com raycast, sobe, atravessa, desce.
            nudges += 1
            State.stuckCount = (State.stuckCount or 0) + 1
            if nudges > 3 then
                State.status = "Preso no caminho: desisti deste destino"
                State.lastBlocked = { pos = pos, t = os.clock() }
                return false
            end
            local here = root.Position
            local top = Flow.obstacleTop(here, pos)
            -- sem raycast (barreira invisivel ou executor sem Raycast): sobe cada vez mais alto as cegas
            local cruise = top and (top + 12) or (here.Y + ({ 25, 70, 150 })[nudges])
            State.status = ("Preso no caminho: passando por cima (%.0f st de altura, tentativa %d/3)"):format(cruise - here.Y, nudges)
            State.overRoutes = (State.overRoutes or 0) + 1
            for _, wp in ipairs(Flow.overRoute(here, pos, math.min(cruise, here.Y + 800))) do
                if not Flow.flyLeg(wp, alive, 25) then break end
            end
            flySetGoal(pos)
            bestD, bestAt = math.huge, os.clock()
            limit += 30 -- a volta por cima conta tempo extra
        end
        if os.clock() - t0 > limit then State.status = "Viagem demorou demais: tentando outra coisa"; return false end
        task.wait(0.05)
    end
    return false
end

-- Vai ate 'pos' e para a 'within' studs. Retorna true se chegou.
local function goNear(pos, within, alive)
    local _, hum, root = getCharacter()
    if not hum then return false end
    if (root.Position - pos).Magnitude <= within then return true end
    if Fly.air() then
        local flat = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
        local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(1, 0, 0)
        -- o raio 'within' vale para o DESTINO (quadro, bau), nao para o ponto de parada ao lado dele: antes o voo
        -- parava a ate within st do ponto de parada, ou seja, ate 2x mais longe do destino ("Too far" no bau/quadro)
        local ok = flyTo(pos + dir * math.max(within - 1.5, 0.5) + Vector3.new(0, 1.5, 0), 1.5, alive)
        local _, _, r2 = getCharacter()
        ok = ok and r2 ~= nil and (r2.Position - pos).Magnitude <= within + 0.5
        if not State.farming then flyStop() end -- uso manual: solta o personagem ao chegar
        return ok
    end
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

-- Alcance para comecar a bater. Voando, a posicao de ataque fica a 'altura' do mob, entao o alcance cresce junto.
local function attackRange()
    local f = CONFIG.Farm
    if not Fly.air() or Fly.side then return f.AttackRange end
    local h = Fly.below and f.BelowDepth or (Fly.height or f.FlyHeight)
    return math.max(f.AttackRange, math.sqrt(h * h + f.FlyDistance * f.FlyDistance) + 2)
end

local function approachMob(hum, root, mobRoot)
    if Fly.air() then
        if Flow.highRoute(root.Position, mobRoot.Position + Vector3.new(0, 10, 0), farmAlive) and not mobRoot.Parent then
            return false
        end
        flySetFollow(mobRoot, root.Position)
        local t0 = os.clock()
        local limit = math.max(20, Flow.travelLimit((mobRoot.Position - root.Position).Magnitude, Fly.speed))
        local bestD, bestAt, tries = math.huge, os.clock(), 0
        while farmAlive() and Fly.active and mobRoot.Parent do
            State.loopBeat = os.clock()
            if farmLowHealth(hum) then return false end
            local d = (mobRoot.Position - root.Position).Magnitude
            if d <= attackRange() then return true end
            if os.clock() - t0 > limit then return false end
            if d < bestD - 2 then
                bestD, bestAt = d, os.clock()
            elseif os.clock() - bestAt > 5 then
                -- barreira no caminho ate o mob: passa por cima (mesma rota do flyTo), depois volta a seguir
                tries += 1
                if tries > 2 then
                    State.status = "Barreira entre voce e o mob: desisti dele"
                    State.lastBlocked = { pos = mobRoot.Position, t = os.clock() }
                    return false
                end
                local here, there = root.Position, mobRoot.Position
                local top = Flow.obstacleTop(here, there)
                local cruise = top and (top + 12) or (here.Y + ({ 40, 120 })[tries])
                State.status = ("Barreira no caminho: passando por cima (%.0f st, tentativa %d/2)"):format(cruise - here.Y, tries)
                State.overRoutes = (State.overRoutes or 0) + 1
                for _, wp in ipairs(Flow.overRoute(here, there + Vector3.new(0, 10, 0), math.min(cruise, here.Y + 800))) do
                    if not Flow.flyLeg(wp, farmAlive, 25) then break end
                end
                if not mobRoot.Parent then return false end
                flySetFollow(mobRoot, root.Position)
                bestD, bestAt = math.huge, os.clock()
                limit += 30
            end
            task.wait(0.05)
        end
        return false
    end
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
-- Ponto da tela para o M1 que NAO cai em cima de interface (o hub fica no centro da tela: clicar
-- no centro com o hub aberto acertava a janela do hub e o jogo ignorava o clique).
State.hubFrames = {} -- janela e bolinha do hub (preenchido pela interface)
local function guiCovers(f, x, y)
    if not f or not f.Parent or not f.Visible then return false end
    local p, sz = f.AbsolutePosition, f.AbsoluteSize
    return x >= p.X - 8 and x <= p.X + sz.X + 8 and y >= p.Y - 8 and y <= p.Y + sz.Y + 8
end
local CLICK_SPOTS = { { 0.5, 0.5 }, { 0.5, 0.38 }, { 0.62, 0.5 }, { 0.38, 0.5 }, { 0.5, 0.65 }, { 0.75, 0.4 },
    { 0.25, 0.4 }, { 0.82, 0.62 }, { 0.18, 0.62 } }
local function freeClickPoint()
    local vp = workspace.CurrentCamera.ViewportSize
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    for _, c in ipairs(CLICK_SPOTS) do
        local x, y = vp.X * c[1], vp.Y * c[2]
        local blocked = false
        for _, f in ipairs(State.hubFrames) do
            if guiCovers(f, x, y) then blocked = true; break end
        end
        if not blocked and pg then
            local ok, objs = pcall(function() return pg:GetGuiObjectsAtPosition(x, y) end)
            if ok and type(objs) == "table" then
                for _, o in ipairs(objs) do
                    if o.Visible and (o:IsA("GuiButton") or o.Active) then blocked = true; break end
                end
            end
        end
        if not blocked then
            State.clickSpot = ("%.0f,%.0f"):format(x, y)
            return x, y
        end
    end
    State.clickSpot = "nenhum livre"
    return nil
end

-- M1 por VirtualInputManager num ponto livre. Retorna false se nao achou ponto livre.
local function clickCenter()
    local x, y = freeClickPoint()
    if not x then return false end
    x, y = x + rng:NextInteger(-6, 6), y + rng:NextInteger(-6, 6)
    pcall(function() VirtualInputManager:SendMouseMoveEvent(x, y, game) end)
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
    task.wait(rng:NextNumber(0.03, 0.07))
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
    return true
end

-- M1 pelas funcoes de mouse do executor (mousemoveabs + mouse1click), no mesmo ponto livre.
local function mouseClick()
    if type(mouse1click) ~= "function" and type(mouse1press) ~= "function" then return false end
    local x, y = freeClickPoint()
    if not x then return false end
    if type(mousemoveabs) == "function" then pcall(mousemoveabs, x, y) end
    if type(mouse1click) == "function" then
        pcall(mouse1click)
    else
        pcall(mouse1press); task.wait(rng:NextNumber(0.03, 0.07)); pcall(mouse1release)
    end
    return true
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
-- Botoes da GUI do proprio jogo (Attack, quest board...). Visto no video: botoes "Attack",
-- "Run", "Dodge", "Lock", "Sheathe" na tela. Nomes das instancias NAO confirmados: busca por texto.
------------------------------------------------------------------------------------------------
local function isOnScreen(gobj)
    local cur = gobj
    while cur and not cur:IsA("LayerCollector") do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        cur = cur.Parent
    end
    return cur ~= nil and cur.Enabled ~= false
end

local function buttonText(btn)
    local parts = {}
    if btn:IsA("TextButton") then table.insert(parts, btn.Text) end
    for _, d in ipairs(btn:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then table.insert(parts, d.Text) end
    end
    return table.concat(parts, " ")
end

local function visibleButtons()
    local list = {}
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return list end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("GuiButton") and isOnScreen(d) and not d:IsDescendantOf(gui) then table.insert(list, d) end
    end
    return list
end

-- Botao visivel cujo texto e exatamente uma das palavras (exact=true) ou contem uma delas.
local function findGameButton(words, exact, among)
    for _, b in ipairs(among or visibleButtons()) do
        if b.Parent and isOnScreen(b) then
            local text = string.lower((string.gsub(buttonText(b), "^%s*(.-)%s*$", "%1")))
            for _, w in ipairs(words) do
                if (exact and text == w) or (not exact and string.find(text, w, 1, true)) then return b end
            end
        end
    end
    return nil
end

-- Aciona o botao chamando os handlers do jogo (getconnections) ou com clique simulado na posicao dele.
-- Botoes moveis do ContextActionService nao usam Activated: nesses cai no clique simulado.
local function activateButton(btn)
    if type(getconnections) == "function" then
        local fired = false
        for _, sigName in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down" }) do
            local ok, conns = pcall(getconnections, btn[sigName])
            if ok and type(conns) == "table" then
                for _, c in ipairs(conns) do
                    local okF = pcall(function()
                        if c.Function then task.spawn(c.Function) else c:Fire() end
                    end)
                    fired = fired or okF
                end
            end
        end
        if fired then return "getconnections" end
    end
    local inset = game:GetService("GuiService"):GetGuiInset()
    local center = btn.AbsolutePosition + btn.AbsoluteSize / 2 + inset
    local x = center.X + rng:NextInteger(-4, 4)
    local y = center.Y + rng:NextInteger(-4, 4)
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
    task.wait(rng:NextNumber(0.04, 0.08))
    VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
    return "clique"
end

-- Acao do ContextActionService com "attack" no nome/titulo (botoes moveis costumam ser assim).
local ContextActionService = game:GetService("ContextActionService")
local function findAttackAction()
    local ok, info = pcall(function() return ContextActionService:GetAllBoundActionInfo() end)
    if not ok or type(info) ~= "table" then return nil end
    for name, data in pairs(info) do
        local title = type(data) == "table" and tostring(data.title or "") or ""
        if findAnyIn(tostring(name) .. " " .. title, { "attack", "atacar" }) then return name end
    end
    return nil
end

local function pressAction(name)
    local ok = pcall(function()
        ContextActionService:CallFunction(name, Enum.UserInputState.Begin, nil)
        task.wait(rng:NextNumber(0.04, 0.08))
        ContextActionService:CallFunction(name, Enum.UserInputState.End, nil)
    end)
    return ok
end

local attackButtonCache = nil
local function getAttackButton()
    if attackButtonCache and attackButtonCache.Parent and isOnScreen(attackButtonCache) then return attackButtonCache end
    attackButtonCache = findGameButton({ "attack", "atacar" }, true)
    return attackButtonCache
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

------------------------------------------------------------------------------------------------
-- Sistemas nativos do jogo (ModuleScripts do proprio Ascendia Online)
-- Os nomes abaixo (Modules/Controllers/WeaponController, HitboxController, StateService, NetRay,
-- Data/Quests, Player.Data.Quests.Active/Taken, workspace.Alive, atributo MobType) foram vistos no
-- script publico github.com/theneutral0ne/hub (games/ascendia-online.lua v1.12.0, sem licenca).
-- O codigo aqui e proprio; nada foi medido por este projeto: cada peca e opcional e validada em runtime,
-- e sem ela o hub volta ao caminho antigo (botao/Tool/clique e quadro pela tela).
------------------------------------------------------------------------------------------------
local Native = { ok = false, questsOk = false, status = "procurando modulos do jogo...", backoff = {}, recentReqs = {} }

local function nativeRequire(parent, path)
    local cur = parent
    for _, name in ipairs(path) do
        if not cur then return nil end
        cur = cur:WaitForChild(name, 6)
    end
    if not cur or not cur:IsA("ModuleScript") then return nil end
    local ok, mod = pcall(require, cur)
    if ok and type(mod) == "table" then return mod end
    return nil
end

function Native.init()
    if type(require) ~= "function" then Native.status = "executor sem require"; return end
    pcall(function() if setthreadidentity then setthreadidentity(2) end end)
    local mods = ReplicatedStorage:WaitForChild("Modules", 10)
    if not mods then Native.status = "ReplicatedStorage.Modules nao existe"; return end
    Native.Weapon = nativeRequire(mods, { "Controllers", "WeaponController" })
    Native.Hitbox = nativeRequire(mods, { "Controllers", "HitboxController" })
    Native.Stand = nativeRequire(mods, { "Controllers", "Stand" })
    Native.StateSvc = nativeRequire(mods, { "Packages", "StateService" })
    Native.Quests = nativeRequire(mods, { "Data", "Quests" })
    Native.Mobs = nativeRequire(mods, { "Data", "Mobs" }) -- GetByName(mob).boss/.miniboss (script publico)
    Native.Weapons = nativeRequire(mods, { "Data", "Weapons" }) -- GetByName(arma) -> perfil (script publico)
    Native.SkillData = nativeRequire(mods, { "Data", "Skills" }) -- Get(id).ToggleAttribute (script publico)
    Native.SkillsCtl = nativeRequire(mods, { "Controllers", "Skills" }) -- Cast/Has/GetCooldown/CanAfford (script publico)
    Native.Net = nativeRequire(mods, { "Packages", "NetRay" })
    Native.ok = Native.Weapon ~= nil and type(Native.Weapon.Use) == "function"
    local q, net = Native.Quests, Native.Net
    if q and net and type(net.RegisterRequestEvent) == "function" then
        local ok, req = pcall(function() return net:RegisterRequestEvent("Quests", { timeout = 8 }) end)
        if ok and type(req) == "table" and type(req.Request) == "function" then Native.QuestReq = req end
        -- bau de recompensa: quest completa vira um bau do jogador em workspace.QuestChests (visto no script publico)
        local okC, creq = pcall(function() return net:RegisterRequestEvent("QuestChest", { timeout = 10 }) end)
        if okC and type(creq) == "table" and type(creq.Request) == "function" then Native.ChestReq = creq end
    end
    -- classe dos pedidos de rede (Packages.NetRay.Client.RequestClient): so para CONTAR golpes e acertos enviados
    local pk = mods:FindFirstChild("Packages")
    local netMod = pk and pk:FindFirstChild("NetRay")
    local client = netMod and netMod:FindFirstChild("Client")
    local rc = client and client:FindFirstChild("RequestClient")
    if rc and rc:IsA("ModuleScript") then
        local okR, cls = pcall(require, rc)
        if okR and type(cls) == "table" and type(cls.Request) == "function" then Native.RequestClass = cls end
    end
    Native.questsOk = Native.QuestReq ~= nil and type(q.Definitions) == "table" and type(q.Offers) == "function"
        and type(q.Window) == "function" and type(q.Boards) == "table"
    Native.status = ("ataque do jogo: %s | quests do jogo: %s | bau: %s"):format(Native.ok and "ok" or "nao achado",
        Native.questsOk and "ok" or "nao achado", Native.ChestReq and "ok" or "nao achado")
end

-- Hitbox do golpe: a consulta normal e uma caixa na frente do personagem. Com o gancho ligado, vira um
-- cubo centrado no personagem com lado 2*Reach, e devolve so o alvo atual (golpe de alvo unico).
-- Marca da consulta de golpe corpo a corpo: debugDuration == 0.3 (visto no script publico; sem ela, nao mexe).
function Native.installHook()
    local H = Native.Hitbox
    if Native.hooked or not H or type(H.Spawn) ~= "function" then return end
    local original = H.Spawn
    local function wrapper(character, config, ...)
        if not (State.running and State.farming and CONFIG.Native.Enabled and CONFIG.Native.ReachHook)
            or character ~= LocalPlayer.Character or type(config) ~= "table" or config.debugDuration ~= 0.3 then
            return original(character, config, ...)
        end
        local r = math.clamp(CONFIG.Native.Reach, 4, 30)
        local q = table.clone(config)
        q.size = Vector3.new(r * 2, r * 2, r * 2)
        q.offset = CFrame.new()
        local targets = original(character, q, ...)
        Native.count("queries")
        if type(targets) == "table" and #targets > 0 then Native.count("found") end
        if type(targets) ~= "table" then return targets end
        if State.target then
            for _, m in ipairs(targets) do
                if m == State.target then return { m } end
            end
        end
        -- so mobs da quest: o golpe nunca acerta outro mob que esteja dentro da caixa
        if CONFIG.Quest.Enabled and CONFIG.Quest.OnlyQuestMobs and State.questMobs then
            local out = {}
            for _, m in ipairs(targets) do
                if typeof(m) == "Instance" and m:IsA("Model") and table.find(State.questMobs, mobType(m)) then
                    table.insert(out, m); break
                end
            end
            return out
        end
        return targets
    end
    H.Spawn = wrapper
    Native.hooked = { obj = H, original = original, wrapper = wrapper }
end

-- Contadores do diagnostico do ataque (total e ultimos 10 s).
Native.counts, Native.recent = {}, {}
function Native.count(key)
    Native.counts[key] = (Native.counts[key] or 0) + 1
    local list = Native.recent[key] or {}
    Native.recent[key] = list
    table.insert(list, os.clock())
    if #list > 200 then table.remove(list, 1) end
end
function Native.last(key, window)
    local n, list = 0, Native.recent[key] or {}
    for i = #list, 1, -1 do
        if os.clock() - list[i] > (window or 10) then break end
        n += 1
    end
    return n
end
-- Explica em uma frase, a partir dos contadores dos ultimos 10 s, onde o golpe esta parando. Pura nos numeros.
function QuestMachine.attackVerdict(c)
    if c.calls == 0 then return "sem golpes nos ultimos 10 s (nenhum mob em alcance ou farm parado)" end
    if c.watching and c.sent == 0 then
        return "o jogo nao enviou o golpe (arma guardada, menu do jogo aberto, atordoado ou chamada fora do jogo)"
    end
    if c.hookOn and c.queries == 0 and c.sent > 0 then return "golpe enviado, mas o jogo nao procurou alvo" end
    if c.hookOn and c.queries > 0 and c.found == 0 then return "a caixa do golpe nao achou o mob: posicao/alcance" end
    if c.dmg > 0 then return "batendo: o mob perde vida" end
    if c.watching and c.hits > 0 then return "acerto enviado, mas a vida nao caiu: o servidor recusou (distancia?)" end
    return "golpes saindo, mas a vida do mob nao caiu"
end
function Native.verdictInput()
    return { calls = Native.last("calls"), sent = Native.last("sent"), queries = Native.last("queries"),
        found = Native.last("found"), hits = Native.last("hitsent"), dmg = Native.last("dmg"),
        watching = Native.reqHooked ~= nil, hookOn = Native.hooked ~= nil }
end

-- Observa (sem mudar nada) os pedidos WeaponRequest do jogo: conta "Use" e "HitConfirm" enviados.
function Native.installRequestWatch()
    local cls = Native.RequestClass
    if Native.reqHooked or not cls then return end
    local original = cls.Request
    local function wrapper(obj, data, ...)
        if type(data) == "table" then
            local okN, name = pcall(function() return obj.Name end)
            if okN and name == "WeaponRequest" then
                if data.Request == "Use" then Native.count("sent")
                elseif data.Request == "HitConfirm" then Native.count("hitsent") end
            elseif okN and type(name) == "string" and not Native.equipping then
                -- ultimos pedidos do proprio jogo (so na memoria): para aprender o "equipar arma" quando voce troca
                table.insert(Native.recentReqs, 1, { name = name, obj = obj, data = data, t = os.clock() })
                if #Native.recentReqs > 20 then table.remove(Native.recentReqs) end
            end
        end
        return original(obj, data, ...)
    end
    cls.Request = wrapper
    Native.reqHooked = { obj = cls, original = original, wrapper = wrapper }
end

-- Melhor arma ------------------------------------------------------------------------------------
Native.weaponCache = {}
function Native.weaponProfile(name)
    if type(name) ~= "string" or name == "" then return nil end
    local c = Native.weaponCache[name]
    if c ~= nil then return c or nil end
    local W, prof = Native.Weapons, false
    if type(W) == "table" and type(W.GetByName) == "function" then
        local ok, p = pcall(W.GetByName, name)
        if ok and type(p) == "table" then prof = p end
    end
    Native.weaponCache[name] = prof
    return prof or nil
end
Learn.isWeapon = function(s) return Native.weaponProfile(s) ~= nil end

-- Arma equipada: Data.Equipment.Weapon (StringValue, visto no script publico) ou a Tool na mao.
function Native.equipmentValue()
    local data = LocalPlayer:FindFirstChild("Data")
    local eq = data and data:FindFirstChild("Equipment")
    local w = eq and eq:FindFirstChild("Weapon")
    return w and w:IsA("ValueBase") and w or nil
end
function Native.currentWeapon()
    local v = Native.equipmentValue()
    if v and type(v.Value) == "string" and v.Value ~= "" then return v.Value end
    local char = LocalPlayer.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    return tool and tool.Name or nil
end

-- Armas que o jogador tem. O lugar do inventario nao foi medido: vale Tool na mochila/mao e qualquer item
-- dentro de Player.Data cujo nome (ou valor de texto) o jogo reconhece como arma (Data.Weapons.GetByName).
function Native.ownedWeapons()
    local out, seen = {}, {}
    local function add(n, src)
        if type(n) ~= "string" or seen[n] then return end
        local prof = Native.weaponProfile(n)
        if prof then
            seen[n] = true
            table.insert(out, { name = n, power = QuestMachine.weaponPower(prof), src = src })
        end
    end
    for _, holder in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
        for _, t in ipairs(holder and holder:GetChildren() or {}) do
            if t:IsA("Tool") then add(t.Name, "tool") end
        end
    end
    local data = LocalPlayer:FindFirstChild("Data")
    if data then
        local n = 0
        for _, d in ipairs(data:GetDescendants()) do
            n += 1
            if n > 4000 then break end
            add(d.Name, "dados")
            if d:IsA("StringValue") then add(d.Value, "dados") end
        end
    end
    return out
end

function Native.bestWeapon()
    local f = CONFIG.Farm
    local lv = select(3, Native.questFolders())
    Native.weaponBlocked = Native.weaponBlocked or {}
    local blocked = {}
    for n, t in pairs(Native.weaponBlocked) do if t > os.clock() then blocked[n] = true end end
    local owned = Native.ownedWeapons()
    return QuestMachine.pickWeapon(owned, { meleeOnly = f.WeaponMeleeOnly, priority = f.WeaponPriority,
        level = lv and tonumber(lv.Value) or nil, blocked = blocked }), owned
end

-- Voce trocou de arma na mao: procura nos ultimos pedidos do jogo o que levava o nome da arma nova e guarda.
function Native.learnEquip(newName)
    if Native.equipping or type(newName) ~= "string" or not Native.weaponProfile(newName) then return end
    for _, r in ipairs(Native.recentReqs) do
        if os.clock() - r.t <= 4 then
            local tpl = QuestMachine.weaponTemplate(r.data, newName)
            if tpl then
                CONFIG.Native.EquipLearned = { event = r.name, data = tpl }
                Native.equipReq = r.obj
                Native.weaponBlocked, State.weaponFail = {}, nil -- agora da para tentar as que falharam
                markDirty()
                State.equipLearnMiss = nil
                notify(("Aprendi a equipar arma pelo pedido '%s' do jogo."):format(r.name))
                return
            end
        end
    end
    local names = {}
    for _, r in ipairs(Native.recentReqs) do if os.clock() - r.t <= 4 then table.insert(names, r.name) end end
    State.equipLearnMiss = #names > 0 and ("pedidos sem o nome da arma: " .. table.concat(names, ", ")) or "nenhum pedido visto na troca"
end

-- Equipa a arma 'name': Tool da mochila -> pedido aprendido -> remote gravado (aba Aprender). Confere no fim.
function Native.equipWeapon(name)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    local tool = bp and bp:FindFirstChild(name)
    local how
    Native.equipping = true
    if hum and tool and tool:IsA("Tool") then
        local old = char:FindFirstChildOfClass("Tool")
        if old then old.Parent = bp end
        hum:EquipTool(tool)
        how = "Tool"
    elseif CONFIG.Native.EquipLearned and Native.Net then
        local L = CONFIG.Native.EquipLearned
        if not Native.equipReq or (pcall(function() return Native.equipReq.Name end) and Native.equipReq.Name ~= L.event) then
            local ok, req = pcall(function() return Native.Net:RegisterRequestEvent(L.event, { timeout = 8 }) end)
            Native.equipReq = ok and type(req) == "table" and req or nil
        end
        if Native.equipReq then
            Native.request(Native.equipReq, QuestMachine.weaponFill(L.data, name), 8)
            how = "pedido " .. L.event
        end
    elseif Remotes.has("EquipWeapon") then
        Remotes.fireWait("EquipWeapon", { weapon = name }, 5)
        how = "remote gravado"
    end
    if not how then
        Native.equipping = false
        return false, "nao sei equipar: equipe uma arma no inventario uma vez para o hub aprender"
    end
    local function done()
        return Native.currentWeapon() == name or (how == "Tool" and tool.Parent == LocalPlayer.Character)
    end
    local t0 = os.clock()
    while os.clock() - t0 < 3 and not done() do task.wait(0.2) end
    Native.equipping = false
    if done() then return true, how end
    return false, "o jogo nao trocou (" .. how .. ")"
end

-- Laco: a cada 3 s (e quando algo entra na mochila/dados) confere se ha arma melhor que a da mao e troca.
function Native.weaponTick()
    if not CONFIG.Farm.AutoBestWeapon then State.weaponStatus = "desligado"; return end
    local cur = Native.currentWeapon()
    if cur ~= Native.lastWeaponSeen then
        if Native.lastWeaponSeen ~= nil and cur and not Native.equipping then pcall(Native.learnEquip, cur) end
        Native.lastWeaponSeen = cur
    end
    if type(Native.Weapons) ~= "table" then State.weaponStatus = "Data.Weapons do jogo nao achado"; return end
    local best, owned = Native.bestWeapon()
    State.weaponOwned = owned
    if not best then State.weaponStatus = ("%d armas no inventario, nenhuma usavel"):format(#owned); return end
    State.bestWeapon = best.name
    local curW = cur and { name = cur, power = QuestMachine.weaponPower(Native.weaponProfile(cur)) }
    local char = LocalPlayer.Character
    local inHand = char and char:FindFirstChild(best.name)
    if cur == best.name or (inHand and inHand:IsA("Tool")) or (curW and not QuestMachine.weaponBetter(best, curW, CONFIG.Farm.WeaponPriority)) then
        local f = State.weaponFail
        if f and f.untilT > os.clock() then
            State.weaponStatus = ("melhor: %s, mas %s (tento de novo em %ds)"):format(f.name, f.why, math.ceil(f.untilT - os.clock()))
        else
            State.weaponStatus = ("na mao a melhor: %s"):format(tostring(cur))
        end
        return
    end
    State.weaponStatus = ("trocando %s -> %s"):format(tostring(cur), best.name)
    local ok, why = Native.equipWeapon(best.name)
    if ok then
        State.weaponSwaps = (State.weaponSwaps or 0) + 1
        State.weaponFail = nil
        Native.lastWeaponSeen = best.name
        CONFIG.Farm.CalibratedInterval = nil -- arma nova pode ter outro ritmo: o modo Auto mede de novo
        State.calib = nil
        State.weaponStatus = ("equipada a melhor: %s (%s)"):format(best.name, why)
        notify("Arma melhor equipada: " .. best.name)
    else
        Native.weaponBlocked[best.name] = os.clock() + 60
        State.weaponFail = { name = best.name, why = why, untilT = os.clock() + 60 }
        State.weaponStatus = ("melhor: %s, mas %s"):format(best.name, why)
        warnOnce("weapon" .. best.name, "Melhor arma " .. best.name .. ": " .. why)
    end
end
function Native.weaponLoop()
    while State.running do
        pcall(Native.weaponTick)
        local t0 = os.clock()
        task.wait(1) -- no maximo 1 conferencia por segundo, mesmo com muitos itens chegando
        while State.running and os.clock() - t0 < 3 and not Native.weaponPoke do task.wait(0.25) end
        Native.weaponPoke = false
    end
end

-- Modo forte da tecla H ------------------------------------------------------------------------
-- A tecla H LIGA e DESLIGA o modo, entao o hub so aperta quando sabe (ou acha) que ele esta desligado.
-- Estado: atributos booleanos do personagem/jogador. Os do jogo vem de Data.Skills.Get(id).ToggleAttribute
-- (ids KarmaAwakening, SpineImplant, DemonMark, vistos no script publico; nao medidos); o resto e aprendido:
-- no primeiro aperto, o atributo que virou true e o do modo.
Native.BUFF_IDS = { "KarmaAwakening", "SpineImplant", "DemonMark" }
function Native.buffAttrs()
    local list = {}
    if CONFIG.Buff.ActiveAttr then table.insert(list, CONFIG.Buff.ActiveAttr) end
    local D = Native.SkillData
    if type(D) == "table" and type(D.Get) == "function" then
        for _, id in ipairs(Native.BUFF_IDS) do
            local ok, def = pcall(D.Get, id)
            local a = ok and type(def) == "table" and def.ToggleAttribute
            if type(a) == "string" and not table.find(list, a) then table.insert(list, a) end
        end
    end
    return list
end
-- true/false com algum atributo conhecido; nil = ainda nao sabe ler o estado
function Native.buffActive()
    local attrs = Native.buffAttrs()
    if #attrs == 0 then return nil end
    local char = LocalPlayer.Character
    for _, a in ipairs(attrs) do
        if (char and char:GetAttribute(a) == true) or LocalPlayer:GetAttribute(a) == true then return true, a end
    end
    return false
end
function Native.boolSnapshot()
    local snap = {}
    local char = LocalPlayer.Character
    for n, v in pairs(char and char:GetAttributes() or {}) do if type(v) == "boolean" then snap[n] = v end end
    for n, v in pairs(LocalPlayer:GetAttributes()) do if type(v) == "boolean" and snap[n] == nil then snap[n] = v end end
    return snap
end
-- Atributo que ligou entre dois retratos (pura): o unico que foi de false/nil para true.
function QuestMachine.flippedOn(before, after)
    local found
    for n, v in pairs(after) do
        if v == true and before[n] ~= true then
            if found then return nil end -- mais de um: ambiguo, nao aprende
            found = n
        end
    end
    return found
end

function Native.buffTick(quest, combat, idle)
    local B = CONFIG.Buff
    if not B.Enabled then State.buffStatus = "desligado"; return end
    local active, attr = Native.buffActive()
    local want = QuestMachine.buffDesired({ active = active == true, combat = combat, idle = idle, quest = quest,
        when = B.When, offAfter = B.OffAfter, ready = true, meterOk = true })
    if active then
        -- desliga com a mesma tecla, mas so quando SABE que esta ligado (estado lido) e parou de lutar
        if not want and os.clock() >= (Native.buffNext or 0) then
            pressKey(B.Key)
            State.buffPresses = (State.buffPresses or 0) + 1
            State.buffOffs = (State.buffOffs or 0) + 1
            Native.buffNext = os.clock() + 2
            State.buffStatus = "desligando (fora da luta)"
            return
        end
        State.buffStatus = ("ligado (%s)"):format(attr)
        return
    end
    if not want then State.buffStatus = "esperando " .. (B.When == "Combat" and "a luta da missao" or "missao"); return end
    if os.clock() < (Native.buffNext or 0) then return end
    local before = Native.boolSnapshot()
    pressKey(B.Key)
    State.buffPresses = (State.buffPresses or 0) + 1
    task.wait(1.2)
    local nowActive = Native.buffActive()
    if nowActive then
        State.buffActivations = (State.buffActivations or 0) + 1
        Native.buffNext = os.clock() + 2
        State.buffStatus = "ligado"
        return
    end
    local flipped = QuestMachine.flippedOn(before, Native.boolSnapshot())
    if flipped then
        B.ActiveAttr = flipped
        markDirty()
        State.buffActivations = (State.buffActivations or 0) + 1
        Native.buffNext = os.clock() + 2
        State.buffStatus = ("ligado (aprendi: %s)"):format(flipped)
        notify(("Modo da tecla %s ligado. Aprendi que ele aparece como '%s'."):format(B.Key, flipped))
    elseif nowActive == false then
        Native.buffNext = os.clock() + B.Retry -- conhecido e ainda desligado: recarga ou sem recurso
        State.buffStatus = ("apertei %s, nao ligou (recarga?); de novo em %ds"):format(B.Key, B.Retry)
    else
        Native.buffNext = os.clock() + B.BlindRetry -- sem saber ler o estado: aperta pouco para nao desligar
        State.buffStatus = ("apertei %s, mas nao sei ler se ligou; de novo em %ds"):format(B.Key, B.BlindRetry)
    end
end
-- Decide ligar/desligar um modo (pura). o = { active, combat, idle, quest, when, offAfter, ready, meterOk, unsafeOff }
function QuestMachine.buffDesired(o)
    if o.active then
        if o.unsafeOff then return true end -- desligar custaria vida demais agora
        if o.when == "Quest" then return o.quest end
        return o.combat or o.idle < o.offAfter
    end
    local want = (o.when == "Quest") and o.quest or (o.quest and o.combat)
    return want and o.ready and o.meterOk
end

-- Modos do proprio jogo (Skills.Cast): liga na luta, desliga quando para de lutar. Retorna quantos o jogador tem.
Native.buffState = {}
function Native.nativeBuffTick(quest, combat, idle)
    local S, D = Native.SkillsCtl, Native.SkillData
    if type(S) ~= "table" or type(S.Cast) ~= "function" or type(D) ~= "table" or type(D.Get) ~= "function" then return 0 end
    local char, hum = getCharacter()
    if not char then return 0 end
    local owned, parts = 0, {}
    for _, id in ipairs(Native.BUFF_IDS) do
        local okH, has = pcall(S.Has, id)
        local okD, def = pcall(D.Get, id)
        if okH and has and okD and type(def) == "table" and type(def.ToggleAttribute) == "string" then
            owned += 1
            local e = Native.buffState[id] or {}
            Native.buffState[id] = e
            local active = char:GetAttribute(def.ToggleAttribute) == true
            if id == "DemonMark" then active = active and char:GetAttribute("StandOut") == id end
            if e.pending and (active == e.pending.on or os.clock() > e.pending.untilT) then e.pending = nil end
            local cd = select(2, pcall(S.GetCooldown, id))
            local afford = select(2, pcall(S.CanAfford, id))
            local disabled = type(S.IsDisabled) == "function" and select(2, pcall(S.IsDisabled, id)) == true
            local meterOk = true
            local t, mx = LocalPlayer:GetAttribute(def.MeterTime or ""), LocalPlayer:GetAttribute(def.MeterMax or "")
            if id == "KarmaAwakening" then
                meterOk = type(t) == "number" and type(mx) == "number" and t >= math.max(def.MinTime or 0, mx * 0.5)
            elseif id == "DemonMark" then
                meterOk = type(t) == "number" and t >= (def.MeterMin or 0) and char:GetAttribute("StandOut") == nil
            end
            local hp = hum.Health / math.max(1, hum.MaxHealth)
            local desired = QuestMachine.buffDesired({ active = active, combat = combat, idle = idle, quest = quest,
                when = CONFIG.Buff.When, offAfter = CONFIG.Buff.OffAfter,
                ready = (tonumber(cd) or 0) <= 0 and afford ~= false and not disabled, meterOk = meterOk,
                unsafeOff = (def.OffCost or 0) > 0 and hp <= (def.OffCost or 0) + 0.05 })
            if desired ~= active and not e.pending and os.clock() >= (e.next or 0) and (tonumber(cd) or 0) <= 0 then
                e.pending, e.next = { on = desired, untilT = os.clock() + 5 }, os.clock() + 2
                local ok = pcall(S.Cast, id)
                State.buffCasts = (State.buffCasts or 0) + 1
                if desired then State.buffActivations = (State.buffActivations or 0) + 1 else State.buffOffs = (State.buffOffs or 0) + 1 end
                if not ok then e.pending = nil end
            end
            table.insert(parts, ("%s %s"):format(tostring(def.Name or id), active and "LIGADO" or "desligado"))
        end
    end
    if owned > 0 then State.buffStatus = table.concat(parts, " | ") end
    return owned
end

function Native.buffLoop()
    pcall(function() if setthreadidentity then setthreadidentity(2) end end)
    while State.running do
        local quest = false
        if State.farming and CONFIG.Quest.Enabled then
            for _, q in ipairs(State.questList or {}) do if q.cur < q.max then quest = true end end
        end
        -- missao "em andamento" com folga de OffAfter s: a lista some por instantes entre entregar e pegar
        if quest then Native.questSeenAt = os.clock() end
        quest = quest or (State.farming and os.clock() - (Native.questSeenAt or -1e9) < CONFIG.Buff.OffAfter + 2)
        local idle = os.clock() - (State.fightingAt or -1e9)
        local combat = State.farming and idle < 1
        local ok, err = pcall(function()
            if not CONFIG.Buff.Enabled then State.buffStatus = "desligado"; return end
            local owned = Native.nativeBuffTick(quest, combat, idle)
            if owned == 0 and CONFIG.Buff.UseKey then Native.buffTick(quest, combat, idle) end
        end)
        if not ok then State.buffStatus = "erro: " .. tostring(err) end
        task.wait(0.5)
    end
end

function Native.removeHook()
    local h = Native.hooked
    if h and h.obj.Spawn == h.wrapper then h.obj.Spawn = h.original end
    Native.hooked = nil
    local r = Native.reqHooked
    if r and r.obj.Request == r.wrapper then r.obj.Request = r.original end
    Native.reqHooked = nil
end

function Native.usable()
    return CONFIG.Native.Enabled and Native.ok
end

function Native.equipped(char)
    local S = Native.StateSvc
    if not S or type(S.Has) ~= "function" then return true end
    local ok, has = pcall(S.Has, char, "WeaponEquipped")
    return not ok or has == true
end

-- Um golpe pelo controlador de arma do jogo (o mesmo caminho do clique do jogador). Saca a arma se precisar.
function Native.attack(char)
    if not Native.equipped(char) then
        if os.clock() >= (Native.nextEquip or 0) and type(Native.Weapon.Equip) == "function" then
            Native.nextEquip = os.clock() + 1.5
            local out = false
            if Native.Stand and type(Native.Stand.IsOut) == "function" then
                pcall(function() out = Native.Stand.IsOut() == true end)
            end
            pcall(function() if setthreadidentity then setthreadidentity(2) end end)
            pcall(Native.Weapon.Equip, out)
        end
        return "equip"
    end
    -- alguns executores perdem a identidade da thread depois de um task.wait (o script publico refaz a cada passo)
    pcall(function() if setthreadidentity then setthreadidentity(2) end end)
    local ok, err = pcall(Native.Weapon.Use)
    if not ok then
        Native.lastError = tostring(err)
        State.attackFailed.Native = true -- erro de chamada: nao adianta insistir neste metodo
        warnOnce("nativeuse", "Ataque do jogo deu erro (" .. tostring(err) .. "); usando o clique M1.")
    end
    return ok and "use" or "erro"
end

-- Quests pelo sistema do jogo -------------------------------------------------------------------
function Native.questFolders()
    local data = LocalPlayer:FindFirstChild("Data")
    local q = data and data:FindFirstChild("Quests")
    local prog = data and data:FindFirstChild("Progression")
    return q and q:FindFirstChild("Active"), q and q:FindFirstChild("Taken"), prog and prog:FindFirstChild("Level")
end

function Native.questsUsable()
    return CONFIG.Native.Enabled and Native.questsOk and (Native.questFolders()) ~= nil
end

-- Quests ativas de matar: { id, cur, max, mob, text }; e quantas vagas estao ocupadas (todas as quests).
function Native.activeQuests()
    local active = Native.questFolders()
    if not active then return {}, 0 end
    local defs = Native.Quests.Definitions
    local list, occupied = {}, 0
    for _, e in ipairs(active:GetChildren()) do
        local def = defs[e.Name]
        if e:IsA("ValueBase") and not (def and def.Outside) then
            occupied += 1
            local obj = def and type(def.Objective) == "table" and def.Objective
            if obj and obj.Kind == "Defeat" and type(e.Value) == "number" then
                table.insert(list, { id = e.Name, cur = e.Value, max = tonumber(obj.Count) or 1, mob = obj.Mob,
                    text = tostring(def.Name or e.Name), tier = def.Tier,
                    boss = def.Miniboss == true or Native.isBossMob(obj.Mob) })
            end
        end
    end
    return list, occupied
end

-- XP de recompensa, se a definicao tiver (o nome do campo nao foi confirmado: procura chaves com xp/exp).
local function defXp(def)
    local function scan(t)
        for k, v in pairs(t) do
            if type(k) == "string" and type(v) == "number" then
                local l = string.lower(k)
                if l == "xp" or string.find(l, "exp", 1, true) or string.find(l, "xp", 1, true) then return v end
            end
        end
        return nil
    end
    for _, key in ipairs({ "Rewards", "Reward" }) do
        if type(def[key]) == "table" then
            local v = scan(def[key])
            if v then return v end
        end
    end
    return scan(def)
end

local TIER_RANK = { F = 1, E = 2, D = 3, C = 4, B = 5, A = 6, S = 7 }

local function boardPoint(model)
    if not model then return nil end
    local ok, cf = pcall(function() return model:GetPivot() end)
    return ok and cf and cf.Position or nil
end

-- Ofertas que podemos pegar agora em todos os quadros deste floor.
function Native.offers()
    local Q = Native.Quests
    local active, taken, level = Native.questFolders()
    if not active then return {} end
    local okW, window = pcall(Q.Window, workspace:GetServerTimeNow())
    if not okW then return {} end
    local models = {}
    if type(Q.BoardModels) == "function" then
        local ok, m = pcall(Q.BoardModels)
        if ok and type(m) == "table" then models = m end
    end
    local out, locked = {}, {}
    for boardId, board in pairs(Q.Boards) do
        if type(board) == "table" and (board.Floor or 1) == (Q.Floor or 1) then
            local point = boardPoint(models[boardId])
            local ok, ids = pcall(Q.Offers, window, boardId)
            if point and ok and type(ids) == "table" then
                for _, id in ipairs(ids) do
                    local def = Q.Definitions[id]
                    local obj = def and type(def.Objective) == "table" and def.Objective
                    local prev = taken and taken:FindFirstChild(id)
                    local usable = obj and def.Enabled ~= false and not def.Miniboss and obj.Kind == "Defeat"
                        and not Native.isBossMob(obj.Mob)
                        and not active:FindFirstChild(id) and not (prev and prev.Value == window)
                    if usable and level and (def.LevelRequirement or 0) > level.Value then
                        -- quest boa que o nivel ainda nao deixa pegar: aparece no diagnostico
                        table.insert(locked, { text = tostring(def.Name or id), tier = def.Tier,
                            level = def.LevelRequirement })
                    elseif usable and (Native.backoff[id] or 0) <= os.clock() then
                        table.insert(out, { id = id, board = boardId, point = point, mob = obj.Mob,
                            kills = tonumber(obj.Count), xp = defXp(def), text = tostring(def.Name or id),
                            tier = def.Tier, level = def.LevelRequirement,
                            rank = (TIER_RANK[def.Tier] or 0) * 1000 + (def.LevelRequirement or 0) })
                    end
                end
            end
        end
    end
    Native.locked = locked
    return out
end

-- Mob e boss/miniboss? Pelos dados do jogo (Data.Mobs.GetByName -> .boss/.miniboss, como o script publico);
-- sem o modulo, pela lista de nomes das wikis.
Native.bossCache = {}
function Native.isBossMob(mob)
    if type(mob) ~= "string" then return false end
    local c = Native.bossCache[mob]
    if c ~= nil then return c end
    local M, r = Native.Mobs, nil
    if type(M) == "table" and type(M.GetByName) == "function" then
        local ok, d = pcall(M.GetByName, mob)
        if ok then r = type(d) == "table" and (d.boss or d.miniboss) and true or false end
    end
    if r == nil then r = nameMatches(mob, BOSS_NAMES) end
    Native.bossCache[mob] = r
    return r
end

-- Boss vivo agora? Modelo vivo em workspace.Alive (atributo MobType) ou timer em ReplicatedStorage.BossSpawns
-- (atributos MobType, Alive, RespawnAt, NoRespawn; nomes do script publico, nao medidos).
function Native.bossUp(mob)
    local alive = workspace:FindFirstChild("Alive")
    if alive then
        for _, m in ipairs(alive:GetChildren()) do
            if m:GetAttribute("MobType") == mob then
                local h = m:FindFirstChildOfClass("Humanoid")
                if h and h.Health > 0 then return true end
            end
        end
    end
    local timers = ReplicatedStorage:FindFirstChild("BossSpawns")
    if timers then
        local now = workspace:GetServerTimeNow()
        for _, t in ipairs(timers:GetChildren()) do
            if t:GetAttribute("MobType") == mob then
                local respawn = tonumber(t:GetAttribute("RespawnAt")) or 0
                if t:GetAttribute("Alive") == true
                    or (not t:GetAttribute("NoRespawn") and respawn > 0 and respawn <= now) then return true end
            end
        end
    end
    return false
end

-- Ofertas de quest de boss/miniboss nos quadros deste floor (Offers + MinibossOffers da hora atual).
-- Como o script publico: ignoram o nivel; "ja pega" = Taken[id] == -MinibossHour (miniboss) ou a janela.
function Native.bossOffers()
    local Q, q = Native.Quests, CONFIG.Quest
    if not q.BossPriority or not Native.questsUsable() then return {} end
    local active, taken = Native.questFolders()
    local now = workspace:GetServerTimeNow()
    local okW, window = pcall(Q.Window, now)
    if not okW then return {} end
    local hour
    if type(Q.MinibossHour) == "function" then
        local ok, h = pcall(Q.MinibossHour, now)
        if ok and type(h) == "number" then hour = h end
    end
    local models = {}
    if type(Q.BoardModels) == "function" then
        local ok, m = pcall(Q.BoardModels)
        if ok and type(m) == "table" then models = m end
    end
    local out, seen, up = {}, {}, {}
    local diag = { api = hour ~= nil and type(Q.MinibossOffers) == "function", seen = 0, down = 0 }
    State.bossDiag = diag
    for boardId, board in pairs(Q.Boards) do
        local point = type(board) == "table" and (board.Floor or 1) == (Q.Floor or 1) and boardPoint(models[boardId])
        if point then
            local ids = {}
            local ok, list = pcall(Q.Offers, window, boardId)
            if ok and type(list) == "table" then for _, id in ipairs(list) do table.insert(ids, id) end end
            if hour and type(Q.MinibossOffers) == "function" then
                local okM, mlist = pcall(Q.MinibossOffers, hour, boardId)
                if okM and type(mlist) == "table" then for _, id in ipairs(mlist) do table.insert(ids, id) end end
            end
            for _, id in ipairs(ids) do
                local def = Q.Definitions[id]
                local obj = def and type(def.Objective) == "table" and def.Objective
                local isBoss = obj and (def.Miniboss == true or Native.isBossMob(obj.Mob))
                local epoch = def and def.Miniboss and hour and -hour or window
                local prev = taken and taken:FindFirstChild(id)
                if isBoss and not seen[id] and def.Enabled ~= false and obj.Kind == "Defeat"
                    and not active:FindFirstChild(id) and not (prev and prev.Value == epoch)
                    and (Native.backoff[id] or 0) <= os.clock() then
                    seen[id] = true
                    diag.seen += 1
                    if up[obj.Mob] == nil then up[obj.Mob] = not q.BossOnlyWhenUp or Native.bossUp(obj.Mob) end
                    if not up[obj.Mob] then diag.down += 1 end
                    if up[obj.Mob] then
                        table.insert(out, { id = id, board = boardId, point = point, mob = obj.Mob, boss = true,
                            kills = tonumber(obj.Count), xp = defXp(def), text = tostring(def.Name or id),
                            tier = "BOSS", level = def.LevelRequirement })
                    end
                end
            end
        end
    end
    return out
end

-- Ofertas que passam no filtro de rank (Quest.MinRank; ranks menores so com AllowLowerRanks).
-- As de boss (Quest.BossPriority, boss vivo) passam por fora do filtro e vem primeiro.
function Native.goodOffers()
    local all = Native.offers()
    local q = CONFIG.Quest
    local list, fallback = QuestMachine.filterRanks(all, q.MinRank, q.AllowLowerRanks)
    State.rankFallback = fallback
    State.rankSkipped = #all - (fallback and 0 or #list)
    local bosses = Native.bossOffers()
    for i, o in ipairs(bosses) do table.insert(list, i, o) end
    return list
end

-- Vale ir ao quadro pela quest de boss agora? Ha oferta e ha vaga (ou da para abrir vaga largando uma aberta).
function Native.bossWanted(maxActive)
    local offers = Native.bossOffers()
    if #offers == 0 then return false, nil end
    local list, occupied = Native.activeQuests()
    if occupied < maxActive then return true, offers end
    if not CONFIG.Quest.BossMakeRoom then return false, nil end
    return QuestMachine.pickAbandon(list, offers[1].mob) ~= nil, offers
end

-- Resumo para a tela: por que nao ha quest boa (rank baixo no quadro ou nivel baixo para as boas).
function Native.rankReason()
    local q = CONFIG.Quest
    local min = QuestMachine.rankValue(q.MinRank)
    local parts = {}
    local best
    for _, o in ipairs(Native.locked or {}) do
        if QuestMachine.rankValue(o.tier) >= min and (not best or (o.level or 0) < (best.level or 0)) then best = o end
    end
    if best then
        local lv = select(3, Native.questFolders())
        table.insert(parts, ("rank %s pede nivel %s (voce: %s)"):format(tostring(best.tier), tostring(best.level),
            lv and tostring(lv.Value) or "?"))
    end
    if (State.rankSkipped or 0) > 0 then table.insert(parts, ("%d abaixo do rank %s ignoradas"):format(State.rankSkipped, q.MinRank)) end
    return #parts > 0 and table.concat(parts, "; ") or nil
end

-- Pedido ao servidor pelo canal do proprio jogo; espera a resposta (Promise) ate 'timeout'.
function Native.request(req, data, timeout)
    local done, reply = false, nil
    if not req then return { ok = false, message = "canal do jogo nao achado" } end
    local ok, promise = pcall(function() return req:Request(data) end)
    if not ok then return { ok = false, message = tostring(promise) } end
    if type(promise) == "table" and type(promise.andThen) == "function" then
        pcall(function()
            promise:andThen(function(r) done, reply = true, r end,
                function(e) done, reply = true, { ok = false, message = tostring(e) } end)
        end)
    else
        done, reply = true, promise
    end
    local t0 = os.clock()
    while not done and os.clock() - t0 < (timeout or 8) do State.loopBeat = os.clock(); task.wait(0.1) end
    return reply
end
function Native.questRequest(data, timeout) return Native.request(Native.QuestReq, data, timeout) end

-- Baus de quest do jogador ainda fechados: { model, id, part, reveal }.
-- Atributos (do script publico, nao medidos): OwnerUserId, ChestId, OpenedAt, Gone, SpawnedAt, RevealOnLook, RevealedAt.
function Native.chests()
    local folder = workspace:FindFirstChild("QuestChests")
    local out = {}
    if not folder then return out end
    for _, m in ipairs(folder:GetChildren()) do
        if m:IsA("Model") and m:GetAttribute("OwnerUserId") == LocalPlayer.UserId and m:GetAttribute("OpenedAt") == nil
            and not m:GetAttribute("Gone") and (Native.chestBackoff[m] or 0) <= os.clock() then
            local part = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
            if part then
                table.insert(out, { model = m, id = m:GetAttribute("ChestId"), part = part,
                    reveal = m:GetAttribute("RevealOnLook") == true and m:GetAttribute("RevealedAt") == nil,
                    spawnedAt = tonumber(m:GetAttribute("SpawnedAt")) or 0 })
            end
        end
    end
    return out
end
Native.chestBackoff = setmetatable({}, { __mode = "k" })

-- Segundos ate o quadro renovar as ofertas (Quests.SecondsLeft, visto no script publico), ou nil.
function Native.boardRefreshIn()
    local Q = Native.Quests
    if not Q or type(Q.SecondsLeft) ~= "function" then return nil end
    local ok, v = pcall(Q.SecondsLeft, workspace:GetServerTimeNow())
    v = ok and tonumber(v) or nil
    return (v and v >= 0 and v < 86400) and v or nil
end

function Native.chestReach()
    local r = Native.Quests and tonumber(Native.Quests.ChestReach)
    return (r and r > 2) and r or 10
end

-- Pontos de spawn por tipo de mob (ReplicatedStorage.QuestAreas.<Mob>.<Vector3Value>), se existirem.
function Native.spawnPoints(mob)
    local areas = ReplicatedStorage:FindFirstChild("QuestAreas")
    local f = areas and areas:FindFirstChild(mob)
    local list = {}
    if f then
        for _, v in ipairs(f:GetDescendants()) do
            if v:IsA("Vector3Value") then table.insert(list, v.Value) end
        end
    end
    -- boss: timers em ReplicatedStorage.BossSpawns (atributos MobType/Position, do script publico)
    local timers = ReplicatedStorage:FindFirstChild("BossSpawns")
    for _, t in ipairs(timers and timers:GetChildren() or {}) do
        local p = t:GetAttribute("Position")
        if t:GetAttribute("MobType") == mob and typeof(p) == "Vector3" then table.insert(list, p) end
    end
    return list
end

-- Ordem do modo Auto. Metodos que nao tiraram vida (State.attackFailed) sao pulados.
local ATTACK_ORDER = { "Native", "Button", "Click", "Mouse", "Remote", "Action", "Tool" } -- Button so existe no celular

local function attackMethodAvailable(method, char)
    if method == "Native" then return Native.usable() end
    if method == "Remote" then return Remotes.has("Attack") end
    if method == "Button" then return getAttackButton() ~= nil end
    if method == "Action" then return findAttackAction() ~= nil end
    if method == "Tool" then return getWeapon(char) ~= nil end
    if method == "Mouse" then return type(mouse1click) == "function" or type(mouse1press) == "function" end
    return method == "Click"
end

local function chooseAttackMethod(char)
    local mode = CONFIG.Farm.AttackMode
    -- metodo marcado como sem dano volta a ser testado depois de 60 s (antes ficava fora ate recarregar)
    State.attackFailedAt = State.attackFailedAt or {}
    for m in pairs(State.attackFailed) do
        State.attackFailedAt[m] = State.attackFailedAt[m] or os.clock()
        if os.clock() - State.attackFailedAt[m] > 60 then State.attackFailed[m], State.attackFailedAt[m] = nil, nil end
    end
    if (mode == "Auto" or mode == "Native") and Native.usable() and not State.attackFailed.Native then return "Native" end
    if Remotes.has("Attack") and not State.attackFailed.Remote then return "Remote" end
    if mode ~= "Auto" and mode ~= "Native" then return mode end
    for _, m in ipairs(ATTACK_ORDER) do
        if not State.attackFailed[m] and attackMethodAvailable(m, char) then return m end
    end
    table.clear(State.attackFailed) -- todos falharam: recomeca a rodada
    return "Click"
end

local function attackOnce(char, model)
    local method = chooseAttackMethod(char)
    Native.count("calls") -- qualquer metodo: o clique tambem passa pelo Use do jogo
    State.attackUsed = method
    if method == "Native" then
        local r = Native.attack(char)
        if r == "equip" then State.attackUsed = "Jogo/sacando arma" else State.attackUsed = "Jogo" end
    elseif method == "Remote" then
        local ok, why = Remotes.fire("Attack", { target = model })
        if not ok and why ~= "cooldown" and why ~= "limite" then warnOnce("atk" .. tostring(why), "Attack: " .. tostring(why)) end
    elseif method == "Button" then
        local btn = getAttackButton()
        if btn then State.attackUsed = "Button/" .. activateButton(btn) end
    elseif method == "Action" then
        local name = findAttackAction()
        if name and not pressAction(name) then State.attackFailed.Action = true end
    elseif method == "Tool" then
        local tool = getWeapon(char)
        if tool then tool:Activate() end
    elseif method == "Mouse" then
        if not mouseClick() then State.attackUsed = "Mouse/sem ponto livre" end
    else
        if not clickCenter() then State.attackUsed = "Click/sem ponto livre" end
    end
    local st = State.atkStats[method]
    if not st then st = { sent = 0, hits = 0 }; State.atkStats[method] = st end
    st.sent += 1
    return method
end

-- Primeira luta: liga o spy por 1,5 s, aperta o botao Attack do jogo e grava o remote que ele disparar.
local function autoLearnAttack()
    if State.autoLearnTried or Remotes.has("Attack") or not CONFIG.Farm.AutoLearnAttack or Native.usable() then return end
    State.autoLearnTried = true
    if type(hookmetamethod) ~= "function" or not installSpy() then return end
    local btn = getAttackButton()
    if not btn then return end
    local was = Learn.enabled
    Learn.enabled = true
    Learn.armed = { feature = "Attack", untilT = os.clock() + 1.5 }
    activateButton(btn)
    task.wait(1.6)
    Learn.armed = nil
    Learn.enabled = was
    if Remotes.has("Attack") then
        State.autoLearned = true
        notify("Remote de ataque aprendido automaticamente.")
    else
        notify("O botao Attack nao disparou remote (ataque pode ser so no cliente). Usando o botao.")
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

------------------------------------------------------------------------------------------------
-- Quest automatica pelo quadro (sem gravacao). Visto no video: dica "Follow the gold arrows to the
-- quest board for your next quest". O resto (prompt, botoes) e detectado por texto em runtime.
------------------------------------------------------------------------------------------------
local QUEST_HINT_WORDS = { "quest board", "next quest", "quadro de miss" }
local ACCEPT_WORDS = { "accept", "aceitar", "start", "take", "begin" }
local TURNIN_WORDS = { "claim", "complete", "turn in", "finish", "reward", "entregar", "resgatar", "concluir" }
local PASS_WORDS = { "next", "continue", "ok", "proximo", "continuar" }
-- aba de minibosses no topo do quadro (relato do usuario; texto exato nao medido)
local BOSS_TAB_WORDS = { "miniboss", "mini boss", "mini-boss", "bosses", "chefes" }

local function questHintVisible()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return false end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text ~= "" and isOnScreen(d) and findAnyIn(d.Text, QUEST_HINT_WORDS) then return true end
    end
    return false
end

-- Nomes-base dos mobs vivos agora (ex.: "Slime"), para reconhecer o alvo no texto da quest.
local function liveMobNames()
    local set, list = {}, {}
    for hum in pairs(humanoidSet) do
        local model = asMob(hum, false)
        if model then
            local b = mobType(model)
            if not set[b] then set[b] = true; table.insert(list, b) end
        end
    end
    return list
end

-- Le TODAS as quests ativas na GUI: textos com "a/b" e o nome de um mob conhecido (ou verbo de matar).
local function readQuestProgress()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return {} end
    local mobs = liveMobNames()
    for n in pairs(State.mobMemory or {}) do if not table.find(mobs, n) then table.insert(mobs, n) end end
    for _, n in ipairs(BOSS_NAMES) do table.insert(mobs, n) end
    local list, seen = {}, {}
    for _, d in ipairs(pg:GetDescendants()) do
        if #list >= 6 then break end
        if d:IsA("TextLabel") and d.Text ~= "" and isOnScreen(d) and not seen[d] then
            local a, b = parseProgress(d.Text)
            if a then
                -- o nome do mob pode estar no mesmo texto ou num irmao (titulo da quest)
                local context = d.Text
                if d.Parent then
                    for _, sib in ipairs(d.Parent:GetChildren()) do
                        if sib ~= d and sib:IsA("TextLabel") and not parseProgress(sib.Text) then
                            context = context .. " " .. sib.Text
                        end
                    end
                end
                local mob = findAnyIn(context, mobs)
                local plural = mob == nil and findAnyIn(context, KILL_VERBS)
                if mob or plural then
                    seen[d] = true
                    table.insert(list, { cur = a, max = b, mob = mob, text = context })
                end
            end
        end
    end
    return list
end

local function findQuestPrompt(myPos)
    local best, bestD = nil, math.huge
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Enabled then
            local model = d:FindFirstAncestorOfClass("Model")
            local text = d.ActionText .. " " .. d.ObjectText .. " " .. (d.Parent and d.Parent.Name or "")
                .. " " .. (model and model.Name or "")
            if findAnyIn(text, { "quest", "miss" }) then
                local p = promptPosition(d)
                if p and (p - myPos).Magnitude < bestD then best, bestD = d, (p - myPos).Magnitude end
            end
        end
    end
    return best
end

-- Setas douradas: Beam com uma ponta perto do jogador; a outra ponta aponta para o quadro.
local function questArrowTarget(myPos)
    local bestPos, bestD = nil, 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Beam") and d.Enabled and d.Attachment0 and d.Attachment1 then
            local p0, p1 = d.Attachment0.WorldPosition, d.Attachment1.WorldPosition
            local near, far = p0, p1
            if (p1 - myPos).Magnitude < (p0 - myPos).Magnitude then near, far = p1, p0 end
            local dFar = (far - myPos).Magnitude
            if (near - myPos).Magnitude < 15 and dFar > bestD then bestPos, bestD = far, dFar end
        end
    end
    return bestPos
end

-- Aperta um botao NOVO (que nao estava visivel antes do prompt) com uma das palavras.
local function pressNewButton(words, before)
    local fresh = {}
    for _, b in ipairs(visibleButtons()) do
        if not before[b] then table.insert(fresh, b) end
    end
    local btn = findGameButton(words, false, fresh)
    if btn then
        before[btn] = true -- nao aperta o mesmo botao duas vezes na mesma abertura
        task.wait(rng:NextNumber(0.35, 0.8))
        activateButton(btn)
        return buttonText(btn)
    end
    return nil
end

-- Texto em volta de um botao de aceitar (titulo, pedido, recompensa da oferta).
local function offerContext(btn)
    local parts = {}
    local container = btn.Parent
    for _ = 1, 2 do
        if not container or container:IsA("ScreenGui") or container:IsA("PlayerGui") then break end
        for _, d in ipairs(container:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" and isOnScreen(d) then table.insert(parts, d.Text) end
        end
        if #parts > 0 then break end
        container = container.Parent
    end
    return table.concat(parts, " ")
end

-- Distancia ate onde um tipo de mob foi visto (para o criterio "mais perto").
local function mobDistance(name)
    local _, _, root = getCharacter()
    local mem = State.mobMemory and State.mobMemory[name]
    if not root or not mem then return nil end
    return (mem.pos - root.Position).Magnitude
end

-- Escolhe e aperta a melhor oferta entre os botoes de aceitar novos. Retorna texto do botao ou nil.
local function acceptBestOffer(before, used, bossTab)
    local fresh = {}
    for _, b in ipairs(visibleButtons()) do
        if not before[b] and not used[b] and findAnyIn(buttonText(b), ACCEPT_WORDS) then table.insert(fresh, b) end
    end
    if #fresh == 0 then return nil end
    local mobs = liveMobNames()
    for n in pairs(State.mobMemory or {}) do if not table.find(mobs, n) then table.insert(mobs, n) end end
    local offers = {}
    for _, b in ipairs(fresh) do
        local o = QuestMachine.parseOffer(offerContext(b) .. " " .. buttonText(b), mobs) or { text = buttonText(b) }
        o.button = b
        table.insert(offers, o)
    end
    local q = CONFIG.Quest
    -- na aba de boss o rank nao filtra (como no sistema do jogo)
    if not bossTab then offers = QuestMachine.filterRanks(offers, q.MinRank, q.AllowLowerRanks) end
    if #offers == 0 then
        State.rankStatus = ("Quadro so tem quests abaixo do rank %s"):format(q.MinRank)
        return nil
    end
    local best = QuestMachine.rankOffers(offers, q.Choose, mobDistance, q.RankFirst)[1]
    used[best.button] = true
    task.wait(rng:NextNumber(0.35, 0.8))
    activateButton(best.button)
    State.lastOffer = ("%s%s%s%s"):format(best.tier and ("[" .. best.tier .. "] ") or "", best.mob or "?",
        best.kills and (" x" .. best.kills) or "", best.xp and (" " .. best.xp .. " XP") or "")
    return "Accept (" .. State.lastOffer .. ")"
end

local function questMaxActive()
    local m = math.clamp(CONFIG.Quest.MaxActive, 1, 3)
    local nm = Native.questsUsable() and tonumber(Native.Quests.MaxActive)
    if nm and nm >= 1 then m = math.min(m, nm) end
    return m
end

-- Pega as melhores quests pelo sistema do jogo: vai ao quadro da melhor oferta e pede "Take" de cada uma.
local function nativeTakeQuests(alive)
    local activeList, occupied = Native.activeQuests()
    local maxActive = questMaxActive()
    local offers = Native.goodOffers()
    -- vagas cheias: so continua se ha quest de boss e da para abrir vaga (Quest.BossMakeRoom)
    local makeRoom = offers[1] ~= nil and offers[1].boss and CONFIG.Quest.BossMakeRoom
        and QuestMachine.pickAbandon(activeList, offers[1].mob) ~= nil
    if occupied >= maxActive and not makeRoom then State.boardFull, State.boardFullAt = true, os.clock(); return true end
    if #offers == 0 then
        State.boardFull, State.boardFullAt = true, os.clock()
        local secs = Native.boardRefreshIn() or -1
        local why = Native.rankReason()
        State.status = ("Sem quest rank %s+ agora"):format(CONFIG.Quest.MinRank) .. (why and (": " .. why) or "")
            .. (secs >= 0 and (" (renova em %ds)"):format(math.ceil(secs)) or "")
        State.rankStatus = State.status
        return true
    end
    State.rankStatus = nil
    local ranked = QuestMachine.rankOffers(offers, CONFIG.Quest.Choose, mobDistance, CONFIG.Quest.RankFirst)
    local best = ranked[1]
    State.status = ("Indo ao quadro (%s)"):format(best.text)
    local reach = tonumber(Native.Quests.BoardReach) or 12
    if not goNear(best.point, math.max(reach - 3, 3), alive) then return false end
    local took, names = 0, {}
    for _, o in ipairs(ranked) do
        if not alive() then break end
        if occupied >= maxActive then
            -- so a de boss abre vaga: larga a aberta de menor valor (nunca completa nem do mesmo boss)
            if not (o.boss and CONFIG.Quest.BossMakeRoom and o.board == best.board) then break end
            local drop = QuestMachine.pickAbandon((Native.activeQuests()), o.mob)
            if not drop then break end
            task.wait(rng:NextNumber(0.5, 1.1))
            local r = Native.questRequest({ Action = "Abandon", Id = drop.id }, 8)
            if not (type(r) == "table" and r.ok) then
                State.lastQuestError = type(r) == "table" and tostring(r.message) or "sem resposta"
                Native.backoff[o.id] = os.clock() + 15
                break
            end
            occupied -= 1
            if State.nativeLast then State.nativeLast[drop.id] = nil end -- largada nao conta como completa
            State.questsAbandoned = (State.questsAbandoned or 0) + 1
            notify(("Larguei %s (%d/%d) para pegar a quest de boss %s"):format(drop.text or drop.id, drop.cur, drop.max, o.text))
        end
        if o.board == best.board then
            task.wait(rng:NextNumber(0.5, 1.1))
            local r = Native.questRequest({ Action = "Take", Id = o.id }, 8)
            if type(r) == "table" and r.ok then
                took += 1
                occupied += 1
                State.nativeLast = State.nativeLast or {}
                State.nativeLast[o.id] = { id = o.id, cur = 0, max = o.kills or 1 } -- conta mesmo se completar antes da proxima leitura
                table.insert(names, ("[%s] %s"):format(tostring(o.tier or "?"), o.text))
                State.lastOffer = ("[%s] %s (%s x%s%s)"):format(tostring(o.tier or "?"), o.text, tostring(o.mob),
                    tostring(o.kills or "?"), o.xp and (", " .. o.xp .. " XP") or "")
            else
                Native.backoff[o.id] = os.clock() + 15
                State.lastQuestError = type(r) == "table" and tostring(r.message) or "sem resposta"
            end
        end
    end
    if took > 0 then notify("Quests pegas: " .. table.concat(names, ", ")) end
    if took == 0 and State.lastQuestError then notify("Quadro recusou: " .. State.lastQuestError) end
    -- sem mais ofertas em nenhum quadro: nao volta ate a proxima entrega (ou 5 min)
    if occupied < maxActive and #Native.goodOffers() == 0 then State.boardFull, State.boardFullAt = true, os.clock() end
    State.questAccepted = State.questAccepted or took > 0
    State.nextQuestCheck = 0
    return took > 0
end


-- Ponto do quadro mais perto deste floor: lugar seguro para sair da luta e onde se pega a proxima quest.
function Flow.nearestBoardPoint(myPos)
    local Q = Native.Quests
    if not Q or type(Q.BoardModels) ~= "function" then return nil end
    local ok, models = pcall(Q.BoardModels)
    if not ok or type(models) ~= "table" then return nil end
    local best, bd
    for id, m in pairs(models) do
        local b = type(Q.Boards) == "table" and Q.Boards[id]
        if not b or (b.Floor or 1) == (Q.Floor or 1) then
            local p = boardPoint(m)
            if p and (not bd or (p - myPos).Magnitude < bd) then best, bd = p, (p - myPos).Magnitude end
        end
    end
    return best
end

-- Abre um bau de quest do jogador: chega perto, respeita 2 s desde o surgimento e pede pelo canal do jogo
-- (QuestChest {Id}; Reveal antes quando o bau pede); sem canal ou recusado, tenta o ProximityPrompt do bau.
function Flow.openChest(c, alive)
    State.status = "Indo abrir o bau da quest"
    if not goNear(c.part.Position, math.max(Native.chestReach() - 2, 3), alive) then
        Native.chestBackoff[c.model] = os.clock() + 5
        return false
    end
    local early = c.spawnedAt > 0 and (c.spawnedAt + 2 - workspace:GetServerTimeNow()) or 0
    if early > 0 then waitWhile(math.min(early, 3), alive) end
    local ok = false
    if Native.ChestReq and type(c.id) == "string" then
        if c.reveal then
            State.status = "Revelando o bau da quest"
            Native.request(Native.ChestReq, { Id = c.id, Reveal = true }, 10)
            waitWhile(2.1, alive)
        end
        State.status = "Abrindo o bau da quest"
        local r = Native.request(Native.ChestReq, { Id = c.id }, 10)
        ok = type(r) == "table" and r.ok == true
        if not ok then State.lastChestError = type(r) == "table" and tostring(r.message) or "sem resposta" end
    end
    if not ok and c.model.Parent then
        local prompt = c.model:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt then
            triggerPrompt(prompt)
            waitWhile(1, alive)
            ok = c.model.Parent == nil or c.model:GetAttribute("OpenedAt") ~= nil
        end
    end
    if ok then
        State.chestsOpened = (State.chestsOpened or 0) + 1
        State.lastChestError = nil
        notify("Bau da quest aberto")
    else
        Native.chestBackoff[c.model] = os.clock() + 20 -- recusado: nao fica preso tentando o mesmo bau
        warnOnce("chestfail", "Bau da quest nao abriu: " .. tostring(State.lastChestError or "sem canal nem prompt"))
    end
    State.nextQuestCheck = 0
    return ok
end

-- Quest do jogo completa e parada na lista. No video da v7 o jogo mostrava "Slime Splatter complete /
-- Your chest (in combat)": a recompensa (bau) so sai fora de combate, e o hub seguia lutando.
-- Agora: para de lutar, vai ao quadro, espera o bau, abre, e a proxima volta do loop pega quests novas.
function Flow.nativeTurnIn(alive)
    local _, _, root = getCharacter()
    if not root then return false end
    local waiting = {}
    for _, q in ipairs(State.questList or {}) do
        if q.id and q.cur >= q.max then waiting[q.id] = q.text or q.id end
    end
    if next(waiting) == nil then return true end
    local safe = Flow.nearestBoardPoint(root.Position)
    State.status = "Quest completa: saindo da luta (indo ao quadro) para o bau aparecer"
    if safe then
        goNear(safe, math.max((tonumber(Native.Quests.BoardReach) or 12) - 3, 3), alive)
    else
        goNear(root.Position + Vector3.new(0, 25, 0), 3, alive) -- sem quadro conhecido: sobe, longe dos mobs
    end
    local t0, limit = os.clock(), CONFIG.Quest.ChestWait
    while alive() and os.clock() - t0 < limit do
        local _, hum = getCharacter()
        if not hum or farmLowHealth(hum) then return false end
        local chests = Native.chests()
        if #chests > 0 then
            Flow.openChest(chests[1], alive)
        else
            State.loopBeat = os.clock()
            State.status = ("Quest completa: esperando o bau fora de combate (%d/%ds)"):format(
                math.floor(os.clock() - t0), limit)
            task.wait(0.5)
        end
        -- saiu da lista do jogo = entregue
        local list = Native.activeQuests()
        local left = 0
        for _, q in ipairs(list) do if waiting[q.id] and q.cur >= q.max then left += 1 end end
        if left == 0 then
            State.status = "Quest entregue: indo pegar a proxima"
            State.boardFull = false
            return true
        end
    end
    if not alive() then return false end
    -- sem bau: tenta o quadro pela tela (botoes de entregar), e depois segue farmando sem travar
    if CONFIG.Quest.AutoBoard then pcall(Flow.visitQuestBoardRef, "turnin", alive) end
    local list = Native.activeQuests()
    local names = {}
    for _, q in ipairs(list) do
        if waiting[q.id] and q.cur >= q.max then
            State.doneStuck[q.id] = os.clock() + CONFIG.Quest.StuckRetry
            table.insert(names, waiting[q.id])
        end
    end
    if #names == 0 then State.boardFull = false; return true end
    notify(("Quest completa sem bau em %ds (%s). Sigo farmando e tento de novo em %ds."):format(limit,
        table.concat(names, ", "), CONFIG.Quest.StuckRetry))
    return false
end

-- Uma visita ao quadro: entrega tudo que esta completo e aceita as melhores quests ate MaxActive.
local function visitQuestBoard(mode, alive)
    local _, _, root = getCharacter()
    if not root then return false end
    State.status = (mode == "turnin") and "Indo entregar a quest" or "Indo pegar quest"
    local prompt = findQuestPrompt(root.Position)
    local pos = prompt and promptPosition(prompt) or questArrowTarget(root.Position)
        or (CONFIG.Quest.NpcPos and Vector3.new(CONFIG.Quest.NpcPos.x, CONFIG.Quest.NpcPos.y, CONFIG.Quest.NpcPos.z))
    if not pos then
        warnOnce("noboard", "Quadro de quests nao encontrado (sem prompt com 'quest' nem setas). Use 'Gravar NPC de quest'.")
        return false
    end
    local within = prompt and math.max(prompt.MaxActivationDistance - 2, 3) or 6
    if not goNear(pos, within, alive) then return false end
    prompt = prompt or nearestPrompt(pos, 15)
    if not prompt then
        warnOnce("noboardprompt", "Cheguei no quadro mas nao ha ProximityPrompt. Grave QuestAccept no spy.")
        return false
    end
    local active = #(State.questList or {})
    local claimable = 0
    for _, q in ipairs(State.questList or {}) do if q.cur >= q.max then claimable += 1 end end
    local maxActive = questMaxActive()
    local pressed, used, accepted = {}, {}, 0
    State.bossTabDone = false
    -- botoes que ja estavam na tela antes de abrir o quadro (HUD): nunca sao apertados
    local baseline = {}
    for _, b in ipairs(visibleButtons()) do baseline[b] = true end
    for _ = 1, 4 do -- reabre o quadro se ele fechar depois de um clique
        if not alive() then break end
        local before = table.clone(baseline)
        task.wait(rng:NextNumber(0.3, 0.7))
        triggerPrompt(prompt)
        task.wait(rng:NextNumber(0.9, 1.5))
        local progressed = false
        -- quest de boss primeiro: abre a aba de minibosses (no topo do quadro) e aceita o que der
        if CONFIG.Quest.BossPriority and active < maxActive and not State.bossTabDone then
            local tab = pressNewButton(BOSS_TAB_WORDS, before)
            if tab then
                State.bossTabDone = true
                table.insert(pressed, tab)
                task.wait(rng:NextNumber(0.8, 1.3))
                local t = acceptBestOffer(before, used, true)
                if t then active += 1; accepted += 1; table.insert(pressed, t); progressed = true end
                task.wait(rng:NextNumber(0.6, 1))
            end
        end
        for _ = 1, 6 do
            if not alive() then break end
            local t = pressNewButton(TURNIN_WORDS, before)
            if t then
                active = math.max(active - 1, 0)
                claimable = math.max(claimable - 1, 0)
            elseif active < maxActive then
                t = acceptBestOffer(before, used)
                if t then active += 1; accepted += 1 end
            end
            t = t or pressNewButton(PASS_WORDS, before)
            if not t then break end
            progressed = true
            table.insert(pressed, t)
            task.wait(rng:NextNumber(0.7, 1.2))
        end
        if not progressed or (active >= maxActive and claimable == 0) then break end
    end
    if #pressed == 0 and active > 0 and claimable == 0 then
        -- ja temos quest e o quadro nao ofereceu mais nenhuma: esta cheio por agora
        State.boardFull, State.boardFullAt = true, os.clock()
        return true
    end
    if #pressed == 0 then
        notify("Quadro aberto, mas nenhum botao de aceitar/entregar reconhecido. Grave QuestAccept no spy.")
        return false
    end
    notify("Quest: apertei " .. table.concat(pressed, " | "))
    -- nao conseguiu chegar no maximo: o quadro nao tem mais quests agora
    State.boardFull = active < maxActive
    if State.boardFull then State.boardFullAt = os.clock() end
    State.questAccepted = true
    State.killsSinceQuest = 0
    return true
end

Flow.visitQuestBoardRef = visitQuestBoard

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
-- Velocidade de ataque -------------------------------------------------------------------------
-- Calibracao (modo Auto): bate ~3 s em cada intervalo de AttackTune.STEPS, mede o dano por segundo
-- e fica com o intervalo mais lento que ja da o dano maximo que o servidor aceita.
local function calibStart()
    State.calib = { step = 1, samples = {}, dmg = 0, time = 0 }
    State.calibText = "medindo..."
end

local function attackInterval()
    local f = CONFIG.Farm
    if f.AttackSpeed == "Auto" then
        if not f.CalibratedInterval and not State.calib then calibStart() end
        if State.calib then
            local iv = AttackTune.STEPS[State.calib.step]
            return gaussian(iv, iv * 0.04, iv * 0.92, iv * 1.08)
        end
        local m = f.CalibratedInterval
        return gaussian(m, m * 0.1, m * 0.85, m * 1.35)
    elseif f.AttackSpeed == "Fast" then
        return humanDelay(f.FastDelay)
    end
    return humanDelay(f.AttackDelay)
end

-- dmg = vida que o alvo perdeu desde o ultimo golpe; dt = tempo desde o ultimo golpe (em alcance).
local function calibFeed(dmg, dt)
    local c = State.calib
    if not c or CONFIG.Farm.AttackSpeed ~= "Auto" then State.calib = nil; return end
    if dt > 1.5 then return end -- pausa/troca de alvo: nao conta
    c.dmg += dmg
    c.time += dt
    if c.time < AttackTune.STAGE_TIME then return end
    local iv = AttackTune.STEPS[c.step]
    table.insert(c.samples, { interval = iv, dps = c.dmg / c.time })
    State.calibText = ("%.2fs -> %.1f dano/s"):format(iv, c.dmg / c.time)
    c.dmg, c.time = 0, 0
    if AttackTune.done(c.samples) then
        local pick = AttackTune.choose(c.samples)
        State.calib = nil
        if pick then
            CONFIG.Farm.CalibratedInterval = pick
            markDirty()
            State.calibText = ("%.2f s entre golpes"):format(pick)
            notify(("Velocidade de ataque medida: %.2f s entre golpes (%.1f golpes/s)."):format(pick, 1 / pick))
        else
            State.calibText = "sem dano medido; usando o normal"
            CONFIG.Farm.CalibratedInterval = DEFAULT_CONFIG.Farm.AttackDelay.mean
        end
    else
        c.step += 1
    end
end

-- Altura sobre o mob ------------------------------------------------------------------------------
State.heightFor = {} -- [nomeBase] = altura que funcionou (lembrada durante a sessao)
State.sideFor = {}   -- [nomeBase] = hora em que so acertou de lado
local function heightFor(base)
    local f = CONFIG.Farm
    return math.clamp(State.heightFor[base] or f.FlyHeight, f.FlyHeightMin, math.max(f.FlyHeightMin, f.FlyHeightMax))
end

-- Vida do mob: atributo de vida se o jogo usar (Health/HP/CurrentHealth), senao o Humanoid.
local HP_ATTRS = { "Health", "HP", "CurrentHealth", "Hp" }
local function mobHealth(model, hum)
    for _, a in ipairs(HP_ATTRS) do
        local v = model:GetAttribute(a)
        if type(v) == "number" then return v, "atributo " .. a end
    end
    return hum.Health, "Humanoid.Health"
end

-- Posicao de ataque: em cima so faz sentido se o golpe alcanca de cima (gancho ativo) ou se o usuario quer.
local function wantSide()
    local p = CONFIG.Farm.Position
    if p == "Side" then return true end
    if p == "Above" or p == "Below" then return false end
    return not (Native.usable() and Native.hooked ~= nil and CONFIG.Native.ReachHook
        and not State.attackFailed.Native)
end
local function wantBelow()
    return CONFIG.Farm.Position == "Below"
end

local function fightTarget(model, mobHum, mobRoot, maxDist)
    State.status = "Indo ate " .. model.Name
    local f = CONFIG.Farm
    local base = mobType(model)
    local t0 = os.clock()
    local damaged = false            -- tiramos vida deste mob?
    local lastHealth, hpSource = mobHealth(model, mobHum)
    State.hpSource = hpSource
    local methodStart, currentMethod = nil, nil
    local hitSinceMethod = false     -- tiramos vida desde que o metodo atual comecou?
    local lastSwing = nil            -- hora do ultimo golpe (para a calibracao)
    local _, myHum0 = getCharacter()
    local myLast = myHum0 and myHum0.Health or 0
    local lastHurtAdapt, lastLowerAdapt = 0, os.clock()
    local hurtHere = false           -- levou dano nesta luta: nao desce mais (evita subir/descer sem fim)
    Fly.height = heightFor(base)
    -- lado lembrado por 2 min; depois tenta de cima de novo (a altura boa pode ter mudado)
    Fly.side = wantSide() or (f.SideFallback and State.sideFor[base] ~= nil and os.clock() - State.sideFor[base] < 120)
    -- posicao que funcionou para este tipo de mob (lembrada por 2 min)
    local remembered = State.belowFor and State.belowFor[base]
    Fly.below = not Fly.side and (wantBelow() or (remembered ~= nil and os.clock() - remembered < 120))
    -- boss: embaixo do chao (posicao protegida), sem trocar para o lado e sem desistir em TargetTimeout
    local bossFight = Native.isBossMob(base) or isBoss(model, mobHum)
    Fly.covered = Fly.air() and bossFight and f.BossCovered
    Fly.coverExtra = 0
    if Fly.covered then Fly.side, Fly.below = false, true end
    State.bossFight = bossFight and model or nil
    State.target = model
    while farmAlive() do
        local char, hum, root = getCharacter()
        if not char then return end
        local hpNow = mobHealth(model, mobHum)
        local lost = lastHealth - hpNow
        if lost > 0.01 then damaged, hitSinceMethod = true, true; lastLowerAdapt = os.clock(); Native.count("dmg") end
        lastHealth = hpNow
        if lost > 0.01 and currentMethod then
            local st = State.atkStats[currentMethod]
            if st then st.hits += 1; st.lastHit = os.clock() end
            State.lastHitAt = os.clock()
        end
        -- levamos dano parado em cima do mob: sobe (no maximo a cada 1,5 s)
        local inFlyAttack = Fly.air() and (mobRoot.Position - root.Position).Magnitude <= attackRange()
        if hum.Health < myLast - 0.01 and Fly.covered and os.clock() - lastHurtAdapt > 1.5 then
            -- levou dano na posicao protegida: desce mais (o golpe ainda alcanca: limitado pelo alcance)
            lastHurtAdapt = os.clock()
            Fly.coverExtra = math.min((Fly.coverExtra or 0) + 2, 12)
            State.coverHurts = (State.coverHurts or 0) + 1
        end
        if hum.Health < myLast - 0.01 and inFlyAttack and not Fly.side and not Fly.below and f.AdaptiveHeight and os.clock() - lastHurtAdapt > 1.5 then
            lastHurtAdapt = os.clock()
            hurtHere = true
            Fly.height = QuestMachine.adaptHeight(Fly.height, "hurt", f.FlyHeightMin, f.FlyHeightMax)
            State.heightFor[base] = Fly.height
        end
        myLast = hum.Health
        if mobHum.Health <= 0 or hpNow <= 0 or not model.Parent or not mobRoot.Parent then
            if damaged then -- so conta abate se o mob perdeu vida enquanto lutavamos
                State.kills += 1
                State.killsSinceQuest += 1
                if Fly.air() then State.heightFor[base] = Fly.height end
            end
            return
        end
        if os.clock() - t0 > (bossFight and f.BossTimeout or f.TargetTimeout) then return end
        if healthPercent(hum) < CONFIG.Safety.LowHealthPercent then return end
        local dist = (mobRoot.Position - root.Position).Magnitude
        if dist > (maxDist or f.MaxTargetDistance) + 20 then return end
        if dist > attackRange() then
            lastSwing = nil
            if not approachMob(hum, root, mobRoot) then return end
        else
            if Fly.air() then flySetFollow(mobRoot, root.Position) else faceTarget(root, mobRoot.Position) end
            autoLearnAttack()
            State.fightingAt = os.clock()
            State.status = (Fly.covered and "Atacando o boss %s (protegido embaixo)" or "Atacando %s"):format(base)
            -- so mede quando o metodo atual ja tirou vida (metodo quebrado daria dano 0 em tudo)
            if lastSwing and damaged then calibFeed(math.max(lost, 0), os.clock() - lastSwing) end
            lastSwing = os.clock()
            local method = attackOnce(char, model)
            if method ~= currentMethod then currentMethod, methodStart, hitSinceMethod = method, os.clock(), false end
            if hitSinceMethod then
                methodStart = os.clock() -- funcionou: reinicia a janela
                hitSinceMethod = false
            elseif Fly.air() and f.AdaptiveHeight and not Fly.side and not Fly.below
                and Fly.height > f.FlyHeightMin and not hurtHere and os.clock() - lastLowerAdapt > 3 then
                -- sem dano: primeiro tenta mais baixo (golpe pode nao alcancar de cima) antes de culpar o metodo
                lastLowerAdapt = os.clock()
                methodStart = os.clock()
                Fly.height = QuestMachine.adaptHeight(Fly.height, "nodamage", f.FlyHeightMin, f.FlyHeightMax)
                State.status = ("Sem dano; descendo para %.1f st"):format(Fly.height)
            elseif Fly.air() and f.Position == "Auto" and not Fly.side and not Fly.below
                and os.clock() - methodStart > 3 then
                -- de cima nao tirou vida: tenta por baixo, como o script publico do jogo
                Fly.below = true
                State.belowFor = State.belowFor or {}
                State.belowFor[base] = os.clock()
                methodStart = os.clock()
                notify(("De cima nao acertou %s; tentando por baixo."):format(base))
            elseif Fly.air() and f.SideFallback and not Fly.side and not Fly.covered and os.clock() - methodStart > 3 then
                Fly.below = false
                if State.belowFor then State.belowFor[base] = nil end
                -- nem na altura minima acertou: tenta de lado, no chao (como a v4), antes de culpar o metodo
                Fly.side = true
                State.sideFor[base] = os.clock()
                methodStart = os.clock()
                notify(("De cima nao acertou %s; batendo de lado (como na v4)."):format(base))
            elseif os.clock() - methodStart > f.NoDamageTimeout then
                -- Batendo ha NoDamageTimeout s sem tirar vida em todas as posicoes. O metodo fica de fora por 60 s
                -- (antes ficava para sempre: na v7/v8 o ataque do jogo podia cair numa luta ruim e nunca mais voltar).
                State.attackFailed[method] = true
                State.attackFailedAt = State.attackFailedAt or {}
                State.attackFailedAt[method] = os.clock()
                if method == "Remote" and State.autoLearned then
                    CONFIG.Bindings.Attack = nil
                    State.autoLearned = false
                    markDirty()
                end
                notify("Ataque por " .. method .. " nao tirou vida; trocando de metodo.")
                currentMethod = nil
                Fly.height = heightFor(base)
                Fly.side = wantSide() and not Fly.covered -- metodo novo: volta a posicao padrao
                Fly.below = wantBelow() or Fly.covered
                State.sideFor[base] = nil
            end
            useSkills(model)
            local iv = method == "Native" and math.max(CONFIG.Native.UseInterval, 0.05) or attackInterval()
            if not waitWhile(iv, farmAlive) then return end
        end
    end
end

-- Varre os mobs uma vez: mais proximo de cada tipo, alvo geral e memoria de onde cada tipo apareceu.
State.mobMemory = {} -- [nomeBase] = { pos = Vector3, t = os.clock() }
-- Posicoes dos outros jogadores (para pular mob que alguem ja esta batendo).
local function otherPlayerPositions()
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local r = plr.Character:FindFirstChild("HumanoidRootPart")
            if r then table.insert(list, r.Position) end
        end
    end
    return list
end

local function contested(pos, others)
    local r = CONFIG.Farm.ContestRadius
    for _, p in ipairs(others) do
        if (p - pos).Magnitude <= r then return true end
    end
    return false
end

local function scanMobs(myPos, questMobs)
    local general, quest = {}, {}
    local questMax = CONFIG.Farm.QuestSearchDistance
    local others = CONFIG.Farm.SkipContested and otherPlayerPositions() or {}
    for hum in pairs(humanoidSet) do
        local model, h, root = asMob(hum, false)
        if model and not (#others > 0 and contested(root.Position, others)) then
            local d = (root.Position - myPos).Magnitude
            local base = mobType(model)
            State.mobMemory[base] = { pos = root.Position, t = os.clock() }
            local entry = { model = model, hum = h, root = root, d = d, hp = h.Health }
            if questMobs and #questMobs > 0 and d <= questMax and Flow.reachable(base)
                and (table.find(questMobs, base) or nameMatches(model.Name, questMobs)) then
                table.insert(quest, entry)
            end
            local manual = CONFIG.Farm.TargetNames
            if d <= CONFIG.Farm.MaxTargetDistance and (#manual == 0 or nameMatches(model.Name, manual)) then
                table.insert(general, entry)
            end
        end
    end
    local pr = CONFIG.Farm.TargetPriority
    local generalPick = QuestMachine.pick(general, pr)
    -- de vez em quando pega o segundo mais perto (evita padrao sempre-o-mais-perto)
    if pr == "Nearest" and #general > 1 and rng:NextNumber() < 0.2 then
        table.sort(general, function(a, b) return a.d < b.d end)
        if general[2].d - general[1].d < 25 then generalPick = general[2] end
    end
    return { general = generalPick, quest = QuestMachine.pick(quest, pr) }
end

local function ensureWeapon(char, hum)
    if not CONFIG.Farm.AutoEquip or os.clock() < (State.nextEquipCheck or 0) then return end
    State.nextEquipCheck = os.clock() + 3
    if char:FindFirstChildOfClass("Tool") then return end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        local best = CONFIG.Farm.AutoBestWeapon and State.bestWeapon and backpack:FindFirstChild(State.bestWeapon)
        for _, t in ipairs(best and best:IsA("Tool") and { best } or backpack:GetChildren()) do
            if t:IsA("Tool") and (not CONFIG.Farm.WeaponName or t.Name == CONFIG.Farm.WeaponName or t == best) then
                hum:EquipTool(t)
                State.status = "Equipando " .. t.Name
                task.wait(rng:NextNumber(0.3, 0.6))
                return
            end
        end
    end
    -- Arma sem Tool: botao da tela (o video mostra "Sheathe" com a arma na mao; o texto do outro estado nao foi visto)
    local btn = findGameButton({ "unsheathe", "equip", "draw", "desembainhar", "equipar", "sacar" }, true)
    if btn then
        State.status = "Equipando arma"
        task.wait(rng:NextNumber(0.2, 0.5))
        activateButton(btn)
    end
end

-- A espera entre visitas (BoardCooldown) so vale depois de uma visita que FALHOU;
-- depois de uma visita que deu certo, a proxima acao de quest pode vir logo.
local function afterBoardVisit(ok)
    -- visita interrompida porque o farm foi parado nao conta como falha
    State.nextBoardVisit = os.clock() + ((ok or not State.farming) and 2 or CONFIG.Quest.BoardCooldown)
    State.nextQuestCheck = 0
end

local function doGetQuest(alive)
    State.nextBoardVisit = os.clock() + CONFIG.Quest.BoardCooldown
    local ok = false
    if Native.questsUsable() then
        ok = nativeTakeQuests(alive)
    elseif Remotes.has("QuestAccept") then
        ok = questAccept(alive)
    elseif CONFIG.Quest.AutoBoard then
        ok = visitQuestBoard("accept", alive)
    elseif CONFIG.Quest.NpcPos then
        ok = questAccept(alive)
    else
        warnOnce("noquest", "Auto-quest sem dados: ligue 'Quadro automatico' ou grave QuestAccept/NPC.")
    end
    afterBoardVisit(ok)
    return ok
end

local function doTurnIn(alive)
    if Native.questsUsable() then
        local ok = Flow.nativeTurnIn(alive)
        State.nextBoardVisit = os.clock() + (ok and 0 or 3)
        State.nextQuestCheck = 0
        return ok
    end
    State.nextBoardVisit = os.clock() + CONFIG.Quest.BoardCooldown
    local ok
    if Remotes.has("QuestTurnIn") then
        ok = questTurnIn(alive)
    elseif CONFIG.Quest.AutoBoard then
        ok = visitQuestBoard("turnin", alive) -- a mesma visita costuma aceitar a proxima quest
    else
        ok = questTurnIn(alive)
    end
    local before = State.questList or {}
    local done = 0
    for _, q in ipairs(before) do if q.cur >= q.max then done += 1 end end
    State.killsSinceQuest = 0
    State.questList = nil
    if ok then
        State.questsDone = (State.questsDone or 0) + math.max(done, 1)
        State.boardFull = false -- entregou: o quadro pode ter quests novas
    end
    if Remotes.has("QuestTurnIn") or not CONFIG.Quest.AutoBoard then State.questAccepted = false end
    afterBoardVisit(ok)
    return ok
end

local function refreshQuestInfo()
    if os.clock() < State.nextQuestCheck then return end
    State.nextQuestCheck = os.clock() + 2
    local list
    State.questSource = "tela"
    if Native.questsUsable() then
        local occ
        list, occ = Native.activeQuests()
        -- quest sumiu da lista = o jogo entregou sozinho: conta e libera o quadro
        local doneNow = 0
        local seenIds = {}
        for _, q in ipairs(list) do seenIds[q.id] = true end
        for id, q in pairs(State.nativeLast or {}) do
            if not seenIds[id] then doneNow += 1 end -- sumiu = completou (as que o hub larga saem de nativeLast antes)
        end
        State.nativeLast = {}
        for _, q in ipairs(list) do State.nativeLast[q.id] = q end
        if doneNow > 0 then
            State.questsDone = (State.questsDone or 0) + doneNow
            State.boardFull = false
        end
        State.questOccupied = occ
        State.questSource = "jogo"
        -- quadro "cheio": os quadros do jogo renovam as ofertas por janela de tempo; confere de novo a cada 15 s
        if State.boardFull and os.clock() - (State.boardFullAt or 0) > 15 and occ < questMaxActive() then
            State.boardFullAt = os.clock()
            if #Native.goodOffers() > 0 then State.boardFull = false end
        end
        local secs = State.boardFull and Native.boardRefreshIn() or -1
        State.boardRefreshText = secs >= 0 and ("renova em %ds"):format(math.ceil(secs)) or nil
        -- quest completa que continua na lista: vai entregar (sair da luta e abrir o bau) depois de DoneGrace s.
        -- As que ja falharam (sem bau) ficam de lado por StuckRetry s para o farm nao travar.
        State.nativeDoneAt = State.nativeDoneAt or {}
        local kept, waitingDone = {}, 0
        for _, q in ipairs(list) do
            if q.cur >= q.max then
                State.nativeDoneAt[q.id] = State.nativeDoneAt[q.id] or os.clock()
                local stuck = (State.doneStuck[q.id] or 0) > os.clock()
                if stuck then
                    waitingDone += 1
                elseif os.clock() - State.nativeDoneAt[q.id] >= CONFIG.Quest.DoneGrace then
                    table.insert(kept, q)
                end
            else
                State.nativeDoneAt[q.id] = nil
                table.insert(kept, q)
            end
        end
        State.questDoneStuck = waitingDone
        list = kept
    else
        list = readQuestProgress()
        State.questOccupied = nil
    end
    local k = CONFIG.Quest.KillsPerCycle
    if #list == 0 and k > 0 and State.questAccepted then
        list = { { cur = State.killsSinceQuest, max = k, mob = State.questMob } } -- contagem propria
    end
    State.questList = list
    -- Rodizio: quest aberta sem progresso ha FocusAfter s (mob mais longe, sempre trocado pelo mais perto)
    -- vira o foco ate andar; se nem assim andar em 60 s, solta e espera de novo.
    local now = os.clock()
    State.questSeen = State.questSeen or {}
    local oldest, oldestT
    for i, q in ipairs(list) do
        local key = tostring(q.id or q.text or q.mob or i)
        local seen = State.questSeen[key]
        if not seen or seen.cur ~= q.cur then
            State.questSeen[key] = { cur = q.cur, t = now, p = now } -- t: rodizio (reinicia); p: ultimo progresso
            if State.questFocusKey == key then State.questFocusKey, State.questFocusMob = nil, nil end
        elseif q.cur < q.max and q.mob and (not oldestT or seen.t < oldestT) then
            oldest, oldestT = { key = key, mob = q.mob }, seen.t
        end
    end
    -- parada: ha quest aberta e nenhuma andou nos ultimos StallMinutes (libera o quadro com "terminar todas")
    local newest, anyOpen = nil, false
    for i, q in ipairs(list) do
        local seen = State.questSeen[tostring(q.id or q.text or q.mob or i)]
        if q.cur < q.max and seen then
            anyOpen = true
            local pt = seen.p or seen.t
            if not newest or pt > newest then newest = pt end
        end
    end
    local stallMin = CONFIG.Quest.StallMinutes
    State.questStalled = anyOpen and stallMin > 0 and newest ~= nil and now - newest > stallMin * 60
    -- todas as quests abertas pedem mobs que nao da para alcancar: tambem libera o quadro
    local allBlocked = anyOpen
    for _, q in ipairs(list) do
        if q.cur < q.max and (not q.mob or Flow.reachable(q.mob)) then allBlocked = false end
    end
    if allBlocked then State.questStalled = true end
    -- quest de boss: confere as ofertas a cada leitura (2 s); so com o sistema de quests do jogo
    State.bossWanted = false
    if Native.questsUsable() and CONFIG.Quest.BossPriority then
        local ok, want, offers = pcall(Native.bossWanted, questMaxActive())
        State.bossWanted = ok and want == true
        State.bossOffer = ok and offers and offers[1] and ("%s (%s)"):format(offers[1].text, tostring(offers[1].mob)) or nil
    end
    local focusAfter = CONFIG.Quest.FocusAfter
    if State.questFocusKey and (now - (State.questFocusAt or now) > 60 or not State.questSeen[State.questFocusKey]) then
        local s0 = State.questSeen[State.questFocusKey]
        if s0 then s0.t = now end
        State.questFocusKey, State.questFocusMob = nil, nil
    elseif not State.questFocusKey and focusAfter > 0 and oldest and now - oldestT > focusAfter and #list > 1 then
        State.questFocusKey, State.questFocusMob, State.questFocusAt = oldest.key, oldest.mob, now
    end
    local mobs, texts = {}, {}
    for _, q in ipairs(list) do
        if q.mob and q.cur < q.max and not table.find(mobs, q.mob) then table.insert(mobs, q.mob) end
        table.insert(texts, ("%s %d/%d"):format(q.mob or "?", q.cur, q.max))
    end
    State.questMobs = mobs
    if #list > 0 then
        State.questAccepted = true
        State.questMob = mobs[1] or State.questMob
        State.questText = table.concat(texts, "  |  ")
    else
        State.questText = nil
    end
    -- boardFull expira em 5 min (o quadro pode ter renovado)
    if State.boardFull and os.clock() - (State.boardFullAt or 0) > 300 then State.boardFull = false end
    State.questHint = questHintVisible()
end

-- Onde procurar o mob da quest: o tipo lembrado mais perto entre os que faltam.
-- Mob atras de uma barreira que nem por cima deu: fica de lado por 3 min (a quest dele conta como parada).
function Flow.markUnreachable(kind)
    if not kind then return end
    State.unreachable[kind] = os.clock() + 180
    State.mobMemory[kind] = nil
    notify(("Nao consegui chegar ate %s (barreira do jogo). Pulo esse mob por 3 min."):format(kind))
end
function Flow.reachable(kind) return (State.unreachable[kind] or 0) <= os.clock() end

local function rememberedQuestMob(myPos, mobs)
    local best, bestD
    for _, m in ipairs(mobs) do
        if not Flow.reachable(m) then continue end
        if not State.mobMemory[m] then -- nunca visto: usa o ponto de spawn do jogo, se houver
            local pts, near, nd = Native.spawnPoints(m), nil, nil
            for _, p in ipairs(pts) do
                local d = (p - myPos).Magnitude
                if not nd or d < nd then near, nd = p, d end
            end
            if near then State.mobMemory[m] = { pos = near, t = os.clock(), hint = true } end
        end
        local mem = State.mobMemory[m]
        if mem then
            local d = (mem.pos - myPos).Magnitude
            if d > 15 and (not bestD or d < bestD) then best, bestD = m, d end
        end
    end
    return best
end

-- XP por hora a partir do rotulo "Xp. a / b" (visto no video do jogo).
local function readXp()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text ~= "" then
            local a, b = string.match(d.Text, "^%s*[Ee]?[Xx][Pp]%.?:?%s*([%d,]+)%s*/%s*([%d,]+)")
            if a then
                a, b = tonumber((string.gsub(a, ",", ""))), tonumber((string.gsub(b, ",", "")))
                if a and b and b > 0 then return { a = a, b = b } end
            end
        end
    end
    return nil
end

local function xpTick()
    if os.clock() < (State.nextXpCheck or 0) then return end
    State.nextXpCheck = os.clock() + 2
    local cur = readXp()
    if cur then
        State.xpGained = (State.xpGained or 0) + QuestMachine.xpGain(State.xpLast, cur)
        State.xpLast = cur
    end
end

-- Mortes: muitas em pouco tempo = algo errado (mob forte, altura ruim) -> para o farm.
State.deaths = {}
local function onDeath()
    local now = os.clock()
    State.diedAt = now
    table.insert(State.deaths, now)
    while State.deaths[1] and now - State.deaths[1] > 300 do table.remove(State.deaths, 1) end
    if Fly.follow and Fly.follow.Parent then -- morreu lutando: sobe a altura deste tipo de mob
        local m = Fly.follow:FindFirstAncestorOfClass("Model")
        if m then
            local base = mobType(m)
            State.heightFor[base] = math.min(CONFIG.Farm.FlyHeightMax, heightFor(base) + 3)
        end
    end
    flyStop()
    local max = CONFIG.Safety.MaxDeaths
    if State.farming and max > 0 and #State.deaths >= max then
        State.farming = false
        flyStop()
        State.status = "Parado: morreu demais"
        notify(("Farm parado: %d mortes em 5 min. Confira a altura e o mob."):format(#State.deaths))
    end
end

-- Um passo do farm (uma decisao + a acao dela). Erros aqui nao derrubam o loop.
function Flow.farmStep()
    local char, hum, root = getCharacter()
    if not char then
        flyStop()
        State.status = State.diedAt and "Morreu: esperando renascer" or "Aguardando personagem"
        task.wait(1)
        return
    end

    if CONFIG.Move.AutoMount and State.mountedChar ~= char and Remotes.has("Mount") then
        if Remotes.fireWait("Mount", {}, 3, farmAlive) then State.mountedChar = char end
    end
    local stopMin = CONFIG.Safety.StopAfterMin
    if stopMin > 0 and State.farmStart and os.clock() - State.farmStart >= stopMin * 60 then
        State.farming = false
        flyStop()
        State.status = ("Parado: %d min concluidos"):format(stopMin)
        notify(State.status)
        return
    end
    if State.deathChar ~= char then -- conecta a morte de cada personagem novo
        local respawned = State.deathChar ~= nil
        State.deathChar = char
        connect(hum.Died, onDeath)
        if respawned then
            -- personagem novo (renasceu): solta o voo antigo e da tempo do jogo carregar arma e mapa
            flyStop()
            Fly.side = false
            State.status = "Renasceu: voltando ao farm"
            State.nextQuestCheck = 0
            State.respawns = (State.respawns or 0) + 1
            waitWhile(2.5, farmAlive)
            return
        end
    end
    ensureWeapon(char, hum)
    floorTick(farmAlive)
    xpTick()
    if CONFIG.Quest.Enabled then refreshQuestInfo() end

    local qms = CONFIG.Quest.Enabled and State.questMobs or nil
    if qms and State.questFocusMob and table.find(qms, State.questFocusMob) then qms = { State.questFocusMob } end
    local scan = scanMobs(root.Position, qms)
    local remembered = qms and rememberedQuestMob(root.Position, qms)
    local qm = remembered
    local mem = remembered and State.mobMemory[remembered]
    local action, why = QuestMachine.decide({
        lowHealth = healthPercent(hum) < CONFIG.Safety.LowHealthPercent and os.clock() >= (State.restSkipUntil or 0),
        playerNear = otherPlayerNear(root.Position),
        breakDue = os.clock() >= State.nextBreakAt,
        questEnabled = CONFIG.Quest.Enabled,
        quests = State.questList,
        questMobs = qms,
        maxActive = questMaxActive(),
        occupied = State.questOccupied,
        authoritative = State.questSource == "jogo",
        boardFull = State.boardFull,
        hintNewQuest = State.questHint,
        hasQuest = State.questAccepted,
        boardReady = os.clock() >= State.nextBoardVisit,
        questMobVisible = scan.quest ~= nil,
        questMobRemembered = mem ~= nil,
        anyMobVisible = scan.general ~= nil,
        farmOthers = CONFIG.Farm.FarmOthersWhenNoQuestMob,
        onlyQuest = CONFIG.Quest.OnlyQuestMobs,
        farmNoQuest = CONFIG.Quest.FarmWhenNoQuest,
        chestReady = CONFIG.Quest.CollectChests and Native.questsUsable() and #Native.chests() > 0,
        finishAll = CONFIG.Quest.FinishAllFirst,
        stalled = State.questStalled,
        bossAvailable = State.bossWanted,
    })
    State.action, State.actionWhy = action, why

    if action == "REST" then
        -- sai de perto dos mobs antes de esperar (parado embaixo deles a vida nao volta)
        State.resting = true
        State.status = "Vida baixa: saindo da luta para regenerar"
        local safe = Native.questsUsable() and Flow.nearestBoardPoint(root.Position)
        if Fly.air() then
            if safe and (safe - root.Position).Magnitude < 600 then
                goNear(safe, 8, farmAlive)
            else
                goNear(root.Position + Vector3.new(0, 20, 0), 2, farmAlive)
            end
        else
            flyStop()
            hum:MoveTo(root.Position)
        end
        local t0 = os.clock()
        while farmAlive() and getCharacter() and healthPercent(hum) < CONFIG.Safety.ResumeHealthPercent do
            State.loopBeat = os.clock()
            State.status = ("Vida baixa: regenerando (%d%%)"):format(math.floor(healthPercent(hum)))
            if os.clock() - t0 > CONFIG.Safety.RestTimeout then
                State.status = "Vida nao voltou a tempo: seguindo"
                State.restSkipUntil = os.clock() + 20
                break
            end
            task.wait(0.5)
        end
        State.resting = false
    elseif action == "WAIT" then
        State.status = "Jogador por perto, pausado"
        flyStop()
        waitWhile(rng:NextNumber(2, 4), farmAlive)
    elseif action == "BREAK" then
        local h = CONFIG.Human
        local len = rng:NextNumber(h.BreakLengthMin, h.BreakLengthMax)
        State.status = ("Pausa humana (%ds)"):format(math.floor(len))
        flyStop()
        waitWhile(len, farmAlive)
        scheduleBreak()
    elseif action == "CLAIM" then
        local c = Native.chests()[1]
        if c then Flow.openChest(c, farmAlive) end
    elseif action == "GET_QUEST" then
        doGetQuest(farmAlive)
    elseif action == "TURN_IN" then
        doTurnIn(farmAlive)
    elseif action == "FARM_QUEST" or action == "FARM_ANY" then
        local t = (action == "FARM_QUEST") and scan.quest or scan.general
        local maxDist = (action == "FARM_QUEST") and CONFIG.Farm.QuestSearchDistance or CONFIG.Farm.MaxTargetDistance
        local b0 = State.lastBlocked
        fightTarget(t.model, t.hum, t.root, maxDist)
        if State.lastBlocked ~= b0 then Flow.markUnreachable(mobType(t.model)) end
        if farmAlive() then
            waitWhile(rng:NextNumber(0.3, 0.8), farmAlive) -- tempo para o drop aparecer
            collectNearbyLoot(farmAlive)
            State.nextQuestCheck = 0 -- rele o progresso logo apos o abate
        end
        local mp = CONFIG.Human.MicroPause
        if rng:NextNumber() < mp.chance then
            State.status = "Micro pausa"
            waitWhile(humanDelay(mp), farmAlive)
        end
    elseif action == "SEEK_QUEST" then
        State.status = "Procurando " .. qm
        local b0 = State.lastBlocked
        goNear(mem.pos, 10, farmAlive)
        if State.lastBlocked ~= b0 then Flow.markUnreachable(qm) end
        if State.mobMemory[qm] == mem then State.mobMemory[qm] = nil end -- chegou e nao achou: esquece
    elseif action == "SEARCH" and why == "procurando o mob da quest" and CONFIG.Farm.ExploreWhenLost and Fly.air() then
        Flow.explore(root, farmAlive)
    else
        collectNearbyLoot(farmAlive)
        flyStop()
        State.status = "Sem alvos por perto"
        waitWhile(rng:NextNumber(1.5, 3), farmAlive)
    end
    if action == "FARM_QUEST" then State.exploreN, State.exploreAnchor = 0, nil end
end

-- Mob da quest nao visto e sem ponto de spawn: voa pelo alto (50 st sobre o chao) em espiral procurando.
-- Os mobs perto aparecem no proximo passo (e o jogo carrega o mapa por onde o personagem passa).
function Flow.explore(root, alive)
    local step = 150
    State.exploreAnchor = State.exploreAnchor or root.Position
    State.exploreN = (State.exploreN or 0) + 1
    local p = Flow.explorePoint(State.exploreAnchor, State.exploreN, step)
    if (p - State.exploreAnchor).Magnitude > CONFIG.Farm.QuestSearchDistance then
        State.exploreN = 1
        p = Flow.explorePoint(State.exploreAnchor, 1, step)
    end
    local g = Flow.groundY(p.X, p.Z, root.Position.Y)
    local goal = Vector3.new(p.X, (g or root.Position.Y) + 50, p.Z)
    State.status = ("Procurando %s: explorando pelo alto (ponto %d)"):format(tostring((State.questMobs or {})[1] or "mob"), State.exploreN)
    State.explored = (State.explored or 0) + 1
    flyTo(goal, 8, alive)
end

local function farmLoop()
    -- os modulos do jogo esperam a identidade de script do jogo (o script publico faz o mesmo)
    pcall(function() if setthreadidentity then setthreadidentity(2) end end)
    scheduleBreak()
    local errors = 0
    while State.running do
        State.loopBeat = os.clock()
        if not State.farming then task.wait(0.25); continue end
        local ok, err = pcall(Flow.farmStep)
        if ok then
            errors = 0
        else
            errors += 1
            State.lastError = tostring(err)
            State.status = "Erro no farm, recuperando: " .. string.sub(State.lastError, 1, 80)
            warnOnce("farmerr" .. string.sub(State.lastError, 1, 40), "[Ascendia Hub] erro no farm: " .. State.lastError)
            flyStop()
            task.wait(math.min(errors, 5)) -- erro repetido: espera mais antes de tentar de novo
        end
    end
end

-- Anti-travamento: se o farm ficar Watchdog s sem nenhum sinal de vida (espera eterna, pedido que nunca
-- volta), cancela a thread e comeca outra.
function Flow.startFarmThread()
    State.loopBeat = os.clock()
    State.farmThread = task.spawn(farmLoop)
end
function Flow.watchdogLoop()
    while State.running do
        task.wait(5)
        local limit = CONFIG.Safety.Watchdog
        if State.farming and limit > 0 and os.clock() - (State.loopBeat or os.clock()) > limit then
            State.loopRestarts += 1
            pcall(task.cancel, State.farmThread)
            stopTween()
            flyStop()
            State.resting = false
            notify(("O farm ficou %ds sem progresso; reiniciei o loop."):format(limit))
            Flow.startFarmThread()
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

-- A interface roda numa funcao propria: o chunk principal ja usa muitos locais (limite de 200 do Luau).
local function runHub()
    ------------------------------------------------------------------------------------------------
    -- Interface (hub com barra lateral, cartoes, interruptores, sliders e bolinha ao minimizar)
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
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = guiParent()
    espFolder = Instance.new("Folder")
    espFolder.Name = "e"
    espFolder.Parent = gui
    local uiScale = Instance.new("UIScale")
    uiScale.Parent = gui

    local ACCENTS = {
        Roxo = Color3.fromRGB(139, 92, 246), Azul = Color3.fromRGB(59, 130, 246),
        Verde = Color3.fromRGB(34, 197, 94), Vermelho = Color3.fromRGB(239, 68, 68),
        Laranja = Color3.fromRGB(249, 115, 22), Rosa = Color3.fromRGB(236, 72, 153),
    }
    local ACCENT_NAMES = { "Roxo", "Azul", "Verde", "Vermelho", "Laranja", "Rosa" }
    local function accent() return ACCENTS[CONFIG.UI.Accent] or ACCENTS.Roxo end

    local C = {
        bg = Color3.fromRGB(15, 16, 22), side = Color3.fromRGB(20, 21, 29), card = Color3.fromRGB(26, 27, 37),
        item = Color3.fromRGB(36, 38, 51), stroke = Color3.fromRGB(48, 50, 66),
        text = Color3.fromRGB(236, 237, 243), dim = Color3.fromRGB(148, 151, 170),
        off = Color3.fromRGB(58, 60, 78), danger = Color3.fromRGB(220, 60, 60), good = Color3.fromRGB(34, 197, 94),
    }

    local updaters = {}  -- funcoes chamadas a cada 0,25 s para atualizar textos/estados
    local accentParts = {} -- { inst, prop } pintados com a cor de destaque
    local registry = { sliders = {}, toggles = {}, dropdowns = {}, inputs = {}, keybinds = {} } -- usado pelos testes

    local function corner(inst, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = inst; return c end
    local function stroke(inst, color, t) local s = Instance.new("UIStroke"); s.Color = color or C.stroke; s.Thickness = t or 1; s.Parent = inst; return s end
    local function paintAccent(inst, prop) table.insert(accentParts, { inst, prop }); inst[prop] = accent() end
    local function pad(inst, px)
        local p = Instance.new("UIPadding")
        p.PaddingLeft, p.PaddingRight, p.PaddingTop, p.PaddingBottom = UDim.new(0, px), UDim.new(0, px), UDim.new(0, px), UDim.new(0, px)
        p.Parent = inst
    end
    local function text(parent, str, size, color, font)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Font = font or Enum.Font.Gotham
        l.TextSize = size or 13
        l.TextColor3 = color or C.text
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextWrapped = true
        l.Text = str
        l.Parent = parent
        return l
    end
    local function isPress(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
    end
    local function isMove(input)
        return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
    end

    -- Arrastar com mouse ou toque. onClick e chamado quando quase nao houve movimento.
    local function makeDraggable(handle, target, onClick)
        local dragging, startInput, startPos, moved = false, nil, nil, false
        connect(handle.InputBegan, function(input)
            if isPress(input) then
                dragging, startInput, startPos, moved = true, input.Position, target.Position, false
            end
        end)
        connect(UserInputService.InputChanged, function(input)
            if dragging and isMove(input) then
                local delta = input.Position - startInput
                if delta.Magnitude > 6 then moved = true end
                local s = uiScale.Scale
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X / s,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y / s)
            end
        end)
        connect(UserInputService.InputEnded, function(input)
            if dragging and isPress(input) then
                dragging = false
                if not moved and onClick then onClick() end
            end
        end)
    end

    ---------------- Janela ----------------
    local window = Instance.new("Frame")
    window.Size = UDim2.fromOffset(470, 320) -- v9: mais compacto (era 560x390)
    window.Position = UDim2.new(0.5, -235, 0.5, -160)
    window.BackgroundColor3 = C.bg
    window.BorderSizePixel = 0
    window.Active = true
    window.Parent = gui
    corner(window, 12)
    stroke(window, C.stroke)

    local topbar = Instance.new("Frame")
    topbar.Size = UDim2.new(1, 0, 0, 36)
    topbar.BackgroundTransparency = 1
    topbar.Active = true
    topbar.Parent = window

    local logo = Instance.new("Frame")
    logo.Size = UDim2.fromOffset(22, 22)
    logo.Position = UDim2.fromOffset(10, 7)
    logo.Parent = topbar
    corner(logo, 13)
    paintAccent(logo, "BackgroundColor3")
    local logoT = text(logo, "A", 15, Color3.new(1, 1, 1), Enum.Font.GothamBold)
    logoT.Size = UDim2.fromScale(1, 1)
    logoT.TextXAlignment = Enum.TextXAlignment.Center

    local title = text(topbar, "Ascendia Hub", 14, C.text, Enum.Font.GothamBold)
    title.Position = UDim2.fromOffset(40, 2)
    title.Size = UDim2.new(0, 200, 0, 18)
    local subtitle = text(topbar, "", 10, C.dim)
    subtitle.Position = UDim2.fromOffset(40, 19)
    subtitle.Size = UDim2.new(0, 300, 0, 13)
    table.insert(updaters, function()
        subtitle.Text = ("v17  |  perfil: %s  |  %s"):format(CONFIG.Profile, State.farming and "farm LIGADO" or "farm parado")
    end)

    local function topButton(str, xOffset, color)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(24, 24)
        b.Position = UDim2.new(1, xOffset, 0, 6)
        b.BackgroundColor3 = color or C.item
        b.Text = str
        b.Font = Enum.Font.GothamBold
        b.TextSize = 16
        b.TextColor3 = C.text
        b.AutoButtonColor = true
        b.Parent = topbar
        corner(b, 8)
        return b
    end
    local minBtn = topButton("-", -32)

    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, 0, 0, 1)
    divider.Position = UDim2.fromOffset(0, 36)
    divider.BackgroundColor3 = C.stroke
    divider.BorderSizePixel = 0
    divider.Parent = window

    local sidebar = Instance.new("ScrollingFrame")
    sidebar.Size = UDim2.new(0, 100, 1, -44)
    sidebar.Position = UDim2.fromOffset(6, 40)
    sidebar.BackgroundColor3 = C.side
    sidebar.BorderSizePixel = 0
    sidebar.ScrollBarThickness = 0
    sidebar.CanvasSize = UDim2.new()
    sidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sidebar.Parent = window
    corner(sidebar, 10)
    pad(sidebar, 4)
    local sideList = Instance.new("UIListLayout")
    sideList.Padding = UDim.new(0, 3)
    sideList.SortOrder = Enum.SortOrder.LayoutOrder
    sideList.Parent = sidebar

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -118, 1, -44)
    content.Position = UDim2.fromOffset(112, 40)
    content.BackgroundTransparency = 1
    content.Parent = window

    ---------------- Bolinha (minimizado) ----------------
    local bubble = Instance.new("TextButton")
    bubble.Size = UDim2.fromOffset(54, 54)
    bubble.Position = UDim2.new(0, 24, 0.5, -27)
    bubble.Text = "A"
    bubble.Font = Enum.Font.GothamBold
    bubble.TextSize = 22
    bubble.TextColor3 = Color3.new(1, 1, 1)
    bubble.AutoButtonColor = false
    bubble.Visible = false
    bubble.Parent = gui
    State.hubFrames = { window, bubble } -- o M1 nunca clica em cima do hub (a barra de status entra abaixo)
    corner(bubble, 27)
    paintAccent(bubble, "BackgroundColor3")
    local bubbleRing = stroke(bubble, C.off, 3)
    table.insert(updaters, function()
        bubbleRing.Color = State.farming and C.good or C.off
    end)

    ---------------- Barra de status (sempre na tela; mostra onde o golpe para) ----------------
    local hud = Instance.new("TextLabel")
    hud.Size = UDim2.fromOffset(430, 30)
    hud.Position = UDim2.new(0.5, -215, 0, 6)
    hud.BackgroundColor3 = C.bg
    hud.BackgroundTransparency = 0.25
    hud.BorderSizePixel = 0
    hud.Font = Enum.Font.GothamMedium
    hud.TextSize = 11
    hud.TextColor3 = C.text
    hud.TextWrapped = true
    hud.Text = ""
    hud.Parent = gui
    corner(hud, 8)
    table.insert(State.hubFrames, hud)
    table.insert(updaters, function()
        hud.Visible = CONFIG.UI.Hud
        if not hud.Visible then return end
        local vi = Native.verdictInput()
        hud.Text = ("%s | %s\nGolpe: %s"):format(State.farming and "FARM" or "parado",
            string.sub(tostring(State.status), 1, 70), State.farming and QuestMachine.attackVerdict(vi) or "-")
    end)

    local function setMinimized(min)
        window.Visible = not min
        bubble.Visible = min
    end
    connect(minBtn.MouseButton1Click, function() setMinimized(true) end)
    makeDraggable(topbar, window)
    makeDraggable(bubble, bubble, function() setMinimized(false) end)

    ---------------- Abas ----------------
    local tabs, tabButtons, tabOrder = {}, {}, 0
    local function selectTab(name)
        for n, page in pairs(tabs) do
            local on = n == name
            page.Visible = on
            tabButtons[n].BackgroundColor3 = on and C.item or C.side
            tabButtons[n].TextColor3 = on and C.text or C.dim
            tabButtons[n]:FindFirstChild("Bar").Visible = on
        end
    end

    local function newTab(name, icon)
        tabOrder += 1
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 26)
        b.BackgroundColor3 = C.side
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 12
        b.TextColor3 = C.dim
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.Text = "  " .. icon .. " " .. name
        b.LayoutOrder = tabOrder
        b.Parent = sidebar
        corner(b, 8)
        local bar = Instance.new("Frame")
        bar.Name = "Bar"
        bar.Size = UDim2.new(0, 3, 0.6, 0)
        bar.Position = UDim2.new(0, 0, 0.2, 0)
        bar.BorderSizePixel = 0
        bar.Visible = false
        bar.Parent = b
        paintAccent(bar, "BackgroundColor3")
        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.fromScale(1, 1)
        page.BackgroundTransparency = 1
        page.BorderSizePixel = 0
        page.ScrollBarThickness = 3
        page.ScrollBarImageColor3 = C.stroke
        page.CanvasSize = UDim2.new()
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Visible = false
        page.Parent = content
        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0, 6)
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Parent = page
        local p = Instance.new("UIPadding")
        p.PaddingRight = UDim.new(0, 6)
        p.Parent = page
        tabs[name], tabButtons[name] = page, b
        connect(b.MouseButton1Click, function() selectTab(name) end)
        return page
    end

    -- Cartao (secao) com titulo; os itens entram em ordem.
    local cardOrder = 0
    local function card(page, titleStr)
        cardOrder += 1
        local f = Instance.new("Frame")
        f.Size = UDim2.new(1, 0, 0, 0)
        f.AutomaticSize = Enum.AutomaticSize.Y
        f.BackgroundColor3 = C.card
        f.LayoutOrder = cardOrder
        f.Parent = page
        corner(f, 8)
        pad(f, 8)
        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0, 4)
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Parent = f
        if titleStr then
            -- titulo clicavel: recolhe/expande o cartao (lembrado no perfil) para o hub ocupar menos
            local t = Instance.new("TextButton")
            t.BackgroundTransparency = 1
            t.Font = Enum.Font.GothamBold
            t.TextSize = 12
            t.TextColor3 = C.text
            t.TextXAlignment = Enum.TextXAlignment.Left
            t.Size = UDim2.new(1, 0, 0, 16)
            t.LayoutOrder = 0
            t.Name = "CardTitle"
            t.Parent = f
            local function apply()
                local collapsed = CONFIG.UI.Collapsed[titleStr] == true
                t.Text = (collapsed and "+  " or "-  ") .. titleStr
                for _, ch in ipairs(f:GetChildren()) do
                    if ch:IsA("GuiObject") and ch ~= t then ch.Visible = not collapsed end
                end
            end
            connect(t.MouseButton1Click, function()
                CONFIG.UI.Collapsed[titleStr] = CONFIG.UI.Collapsed[titleStr] ~= true
                apply()
                markDirty()
            end)
            table.insert(State.cardAppliers, apply)
            t.Text = "-  " .. titleStr
        end
        f:SetAttribute("n", 0)
        return f
    end
    local function nextIn(c)
        local n = (c:GetAttribute("n") or 0) + 1
        c:SetAttribute("n", n)
        return n
    end

    local function row(c, height)
        local r = Instance.new("Frame")
        r.Size = UDim2.new(1, 0, 0, height or 34)
        r.BackgroundTransparency = 1
        r.LayoutOrder = nextIn(c)
        r.Parent = c
        return r
    end

    local function rowLabels(r, label, desc, rightWidth)
        local l = text(r, label, 13, C.text, Enum.Font.GothamMedium)
        l.Size = UDim2.new(1, -(rightWidth + 8), 0, desc and 16 or 34)
        l.TextTruncate = Enum.TextTruncate.AtEnd
        if desc then
            local d = text(r, desc, 11, C.dim)
            d.Position = UDim2.fromOffset(0, 16)
            d.Size = UDim2.new(1, -(rightWidth + 8), 0, 18)
            d.TextTruncate = Enum.TextTruncate.AtEnd
        end
        return l
    end

    -- Le/escreve um caminho "Farm.FlySpeed" em CONFIG.
    local function getPath(path)
        local cur = CONFIG
        for part in string.gmatch(path, "[^%.]+") do cur = cur[part] end
        return cur
    end
    local function setPath(path, value)
        local cur, last = CONFIG, nil
        local parts = {}
        for part in string.gmatch(path, "[^%.]+") do table.insert(parts, part) end
        for i = 1, #parts - 1 do cur = cur[parts[i]] end
        last = parts[#parts]
        cur[last] = value
        markDirty()
    end

    local function toggle(c, label, desc, get, set)
        local r = row(c, desc and 36 or 30)
        rowLabels(r, label, desc, 46)
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(40, 22)
        sw.Position = UDim2.new(1, -40, 0.5, -11)
        sw.Text = ""
        sw.AutoButtonColor = false
        sw.Parent = r
        corner(sw, 11)
        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(16, 16)
        knob.BackgroundColor3 = Color3.new(1, 1, 1)
        knob.Parent = sw
        corner(knob, 8)
        connect(sw.MouseButton1Click, function() set(not get()); markDirty() end)
        table.insert(updaters, function()
            local on = get() and true or false
            sw.BackgroundColor3 = on and accent() or C.off
            knob.Position = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3)
        end)
        table.insert(registry.toggles, { label = label, button = sw, get = get })
        return sw
    end
    local function toggleP(c, label, desc, path)
        return toggle(c, label, desc, function() return getPath(path) end, function(v) setPath(path, v) end)
    end

    local function fmtNum(v, step)
        if step >= 1 then return tostring(math.floor(v + 0.5)) end
        local decimals = step >= 0.1 and 1 or 2
        return string.format("%." .. decimals .. "f", v)
    end

    local function slider(c, label, desc, get, set, min, max, step, suffix)
        local r = row(c, desc and 50 or 42)
        local l = rowLabels(r, label, desc, 70)
        l.Size = UDim2.new(1, -78, 0, 16)
        local val = text(r, "", 12, C.dim, Enum.Font.GothamMedium)
        val.Size = UDim2.new(0, 70, 0, 16)
        val.Position = UDim2.new(1, -70, 0, 0)
        val.TextXAlignment = Enum.TextXAlignment.Right
        local bar = Instance.new("TextButton")
        bar.Text = ""
        bar.AutoButtonColor = false
        bar.Size = UDim2.new(1, 0, 0, 8)
        bar.Position = UDim2.new(0, 0, 1, -10)
        bar.BackgroundColor3 = C.item
        bar.Parent = r
        corner(bar, 4)
        local fill = Instance.new("Frame")
        fill.BorderSizePixel = 0
        fill.Parent = bar
        corner(fill, 4)
        paintAccent(fill, "BackgroundColor3")
        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(14, 14)
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.BackgroundColor3 = Color3.new(1, 1, 1)
        knob.Parent = bar
        corner(knob, 7)
        local function setFromX(x)
            local w = bar.AbsoluteSize.X
            if w <= 0 then return end
            local rel = math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
            local v = min + math.floor(rel * (max - min) / step + 0.5) * step
            set(math.clamp(v, min, max))
            markDirty()
        end
        local dragging = false
        connect(bar.InputBegan, function(input)
            if isPress(input) then dragging = true; setFromX(input.Position.X) end
        end)
        connect(UserInputService.InputChanged, function(input)
            if dragging and isMove(input) then setFromX(input.Position.X) end
        end)
        connect(UserInputService.InputEnded, function(input)
            if isPress(input) then dragging = false end
        end)
        table.insert(updaters, function()
            local v = get()
            local rel = math.clamp((v - min) / (max - min), 0, 1)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            knob.Position = UDim2.new(rel, 0, 0.5, 0)
            val.Text = fmtNum(v, step) .. (suffix or "")
        end)
        table.insert(registry.sliders, { label = label, get = get, set = set, min = min, max = max, step = step, bar = bar })
        return bar
    end
    local function sliderP(c, label, desc, path, min, max, step, suffix)
        return slider(c, label, desc, function() return getPath(path) end, function(v) setPath(path, v) end, min, max, step, suffix)
    end

    -- Distribuicao {mean, sd, min, max}: slider da media; variacao fixa em +-~25%.
    local function delaySlider(c, label, desc, spec, min, max, step, suffix)
        return slider(c, label, desc, function() return spec.mean end, function(v)
            spec.mean = v
            spec.sd, spec.min, spec.max = v * 0.22, math.max(v * 0.6, 0.08), v * 1.7
        end, min, max, step, suffix)
    end

    -- Seletor: clique avanca para a proxima opcao (funciona igual no PC e no celular).
    local function dropdown(c, label, desc, options, labels, get, set)
        local r = row(c, desc and 36 or 30)
        rowLabels(r, label, desc, 140)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(136, 26)
        b.Position = UDim2.new(1, -136, 0.5, -13)
        b.BackgroundColor3 = C.item
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 12
        b.TextColor3 = C.text
        b.Parent = r
        corner(b, 7)
        stroke(b, C.stroke)
        connect(b.MouseButton1Click, function()
            local i = table.find(options, get()) or 0
            set(options[i % #options + 1])
            markDirty()
        end)
        table.insert(updaters, function()
            local i = table.find(options, get())
            b.Text = ((i and labels[i]) or tostring(get())) .. "  >"
        end)
        table.insert(registry.dropdowns, { label = label, button = b, get = get, options = options })
        return b
    end
    local function dropdownP(c, label, desc, path, options, labels)
        return dropdown(c, label, desc, options, labels, function() return getPath(path) end, function(v) setPath(path, v) end)
    end

    local function input(c, label, desc, get, set, placeholder)
        local r = row(c, desc and 36 or 30)
        rowLabels(r, label, desc, 170)
        local box = Instance.new("TextBox")
        box.Size = UDim2.fromOffset(166, 26)
        box.Position = UDim2.new(1, -166, 0.5, -13)
        box.BackgroundColor3 = C.item
        box.Font = Enum.Font.Gotham
        box.TextSize = 12
        box.TextColor3 = C.text
        box.PlaceholderText = placeholder or ""
        box.PlaceholderColor3 = C.dim
        box.ClearTextOnFocus = false
        box.TextTruncate = Enum.TextTruncate.AtEnd
        box.Text = get()
        box.Parent = r
        corner(box, 7)
        stroke(box, C.stroke)
        connect(box.FocusLost, function()
            set(box.Text)
            box.Text = get()
            markDirty()
        end)
        table.insert(updaters, function()
            if not box:IsFocused() then box.Text = get() end
        end)
        table.insert(registry.inputs, { label = label, box = box, get = get, set = set })
        return box
    end
    local function listInputP(c, label, desc, path, placeholder, after)
        return input(c, label, desc, function() return table.concat(getPath(path), ", ") end, function(t)
            setPath(path, parseList(t))
            if after then after() end
        end, placeholder)
    end

    local function button(c, label, fn, style)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 32)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 13
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Text = label
        b.LayoutOrder = nextIn(c)
        b.Parent = c
        corner(b, 8)
        if style == "danger" then
            b.BackgroundColor3 = C.danger
        elseif style == "plain" then
            b.BackgroundColor3 = C.item
        else
            paintAccent(b, "BackgroundColor3")
        end
        connect(b.MouseButton1Click, function() task.spawn(fn) end)
        return b
    end

    local function info(c, fn, size)
        local l = text(c, "", size or 12, C.dim)
        l.Size = UDim2.new(1, 0, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.LayoutOrder = nextIn(c)
        table.insert(updaters, function() l.Text = fn() end)
        return l
    end

    local capturingKey = nil -- { path, button }
    local function keybind(c, label, desc, path)
        local r = row(c, desc and 36 or 30)
        rowLabels(r, label, desc, 110)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(106, 26)
        b.Position = UDim2.new(1, -106, 0.5, -13)
        b.BackgroundColor3 = C.item
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 12
        b.TextColor3 = C.text
        b.Parent = r
        corner(b, 7)
        stroke(b, C.stroke)
        connect(b.MouseButton1Click, function() capturingKey = { path = path, button = b } end)
        table.insert(updaters, function()
            if capturingKey and capturingKey.button == b then b.Text = "aperte uma tecla" else b.Text = "[" .. getPath(path) .. "]" end
        end)
        table.insert(registry.keybinds, { label = label, path = path, button = b })
        return b
    end

    ---------------- Acoes compartilhadas ----------------
    -- Modo leve: desliga o render 3D e limita o FPS (menos CPU/bateria em sessoes longas).
    local perfApplied = false
    local function applyPerf()
        local on = CONFIG.Perf.LowGraphics and State.running
        pcall(function() RunService:Set3dRenderingEnabled(not on) end)
        if type(setfpscap) == "function" then
            if on then pcall(setfpscap, CONFIG.Perf.FpsCap) elseif perfApplied then pcall(setfpscap, 60) end
        end
        perfApplied = on
    end

    local function setFarming(on)
        State.farming = on
        if not on then
            stopTween()
            flyStop()
            State.status = "Parado"
            local _, hum, root = getCharacter()
            if hum and root then hum:MoveTo(root.Position) end
        else
            State.manual = false
            State.sessionStart = State.sessionStart or os.clock()
            State.farmStart = os.clock()
            scheduleBreak()
        end
    end

    -- Acao com movimento manual (pausa o farm antes).
    local function manualTask(fn)
        if State.manual then return end
        setFarming(false)
        State.manual = true
        local ok, err = pcall(fn, function() return State.running and State.manual end)
        if not ok then warn("[Ascendia Hub] " .. tostring(err)) end
        State.manual = false
        flyStop()
    end

    local function panic()
        setFarming(false)
        State.manual, State.redeeming, State.crafting = false, false, false
        for k in pairs(State.rolling) do State.rolling[k] = false end
        flyStop()
        setMinimized(true)
        notify("Panico: tudo parado.")
    end

    local function bindingLine(f)
        local b = CONFIG.Bindings[f]
        return b and (Codec.pathString(b.path) .. ":" .. b.method) or "nao gravado"
    end

    local ACTION_TEXT = {
        REST = "Recuperando vida", WAIT = "Esperando jogador sair", BREAK = "Pausa humana",
        GET_QUEST = "Pegando quest", TURN_IN = "Entregando quest", FARM_QUEST = "Matando mob da quest",
        FARM_ANY = "Matando mob proximo", SEEK_QUEST = "Procurando mob da quest", SEARCH = "Procurando alvos",
    }

    local function sessionTime()
        if not State.sessionStart then return 0 end
        return os.clock() - State.sessionStart
    end

    ---------------- Aba Inicio ----------------
    local pHome = newTab("Inicio", ">")
    do
        local c = card(pHome, nil)
        local big = Instance.new("TextButton")
        big.Size = UDim2.new(1, 0, 0, 46)
        big.Font = Enum.Font.GothamBold
        big.TextSize = 16
        big.TextColor3 = Color3.new(1, 1, 1)
        big.LayoutOrder = nextIn(c)
        big.Parent = c
        corner(big, 10)
        connect(big.MouseButton1Click, function() setFarming(not State.farming) end)
        table.insert(updaters, function()
            big.Text = State.farming and ("PARAR FARM  [" .. CONFIG.Keys.Toggle .. "]") or ("INICIAR FARM  [" .. CONFIG.Keys.Toggle .. "]")
            big.BackgroundColor3 = State.farming and C.danger or accent()
        end)
        info(c, function()
            local a = State.farming and (ACTION_TEXT[State.action] or "-") or "Parado"
            return ("Agora: %s\nDetalhe: %s"):format(a, State.status)
        end, 13)
    end
    do
        local c = card(pHome, "Quest")
        toggleP(c, "Fazer quests sozinho", "Pega no quadro, mata os mobs pedidos e entrega", "Quest.Enabled")
        info(c, function()
            local n = State.questOccupied or #(State.questList or {})
            return ("Quests ativas (%d/%d, lidas %s): %s\nAlvos: %s\nEntregues: %d%s"):format(
                n, questMaxActive(), State.questSource or "-", State.questText or "nenhuma lida",
                (State.questMobs and #State.questMobs > 0) and table.concat(State.questMobs, ", ") or "-",
                State.questsDone or 0, State.boardFull and ("   (quadro sem quest nova" ..
                    (State.boardRefreshText and (", " .. State.boardRefreshText) or "") .. ")") or "")
                .. (State.rankStatus and ("\n" .. State.rankStatus) or "")
        end)
    end
    do
        local c = card(pHome, "Sessao")
        info(c, function()
            local t = sessionTime()
            local perHour = t > 60 and State.kills / (t / 3600) or 0
            local lvl = readLevel()
            local xph = t > 60 and (State.xpGained or 0) / (t / 3600) or 0
            local cal = rawget(CONFIG.Farm, "CalibratedInterval")
            local fh = rawget(Fly, "height")
            local heightTxt = type(fh) == "number" and ("%.1f st"):format(fh) or "-"
            local speedTxt = State.calibText or (type(cal) == "number" and ("%.2f s"):format(cal)) or "-"
            return ("Tempo: %dm %02ds   Abates: %d (%.0f/h)\nXP ganho: %d (%.0f/h)   Nivel: %s\nAtaque: %s   Altura: %s   Velocidade: %s"):format(
                math.floor(t / 60), math.floor(t % 60), State.kills, perHour, State.xpGained or 0, xph,
                lvl and tostring(lvl) or "?", State.attackUsed, heightTxt,
                speedTxt)
        end)
    end

    ---------------- Aba Farm ----------------
    local pFarm = newTab("Farm", "#")
    do
        local c = card(pFarm, "Alvos")
        dropdownP(c, "Prioridade", "Quem atacar primeiro", "Farm.TargetPriority", { "Nearest", "LowestHP" }, { "Mais perto", "Menos vida" })
        listInputP(c, "So estes mobs", "Vazio = todos (a quest tem prioridade)", "Farm.TargetNames", "ex.: Slime, Wolf")
        listInputP(c, "Nunca atacar", nil, "Farm.IgnoreNames", "ex.: Npc, Dummy")
        sliderP(c, "Distancia maxima", "Ate onde procura mob comum", "Farm.MaxTargetDistance", 20, 1000, 10, " st")
        sliderP(c, "Tempo maximo por alvo", "Desiste se nao matar", "Farm.TargetTimeout", 10, 120, 1, " s")
        toggleP(c, "Pular mob de outro jogador", "Nao rouba mob que alguem esta batendo", "Farm.SkipContested")
        sliderP(c, "Raio do mob disputado", nil, "Farm.ContestRadius", 5, 40, 1, " st")
        info(c, function() return "Pasta de inimigos: " .. Codec.pathString(CONFIG.Farm.EnemyFolder) end)
        button(c, "Limpar pasta de inimigos", function() CONFIG.Farm.EnemyFolder = nil; markDirty() end, "plain")
    end
    do
        local c = card(pFarm, "Coleta de drops")
        toggleP(c, "Pegar drops", "Depois de cada abate", "Loot.Enabled")
        sliderP(c, "Raio de coleta", nil, "Loot.Radius", 5, 200, 5, " st")
        listInputP(c, "Nomes de drop", "Aprenda em Aprender > Analisar drops", "Loot.Names", "ex.: Coin", rebuildLootSet)
        toggleP(c, "Usar toque direto", "firetouchinterest (mais arriscado)", "Loot.UseTouch")
    end
    do
        local c = card(pFarm, "Floor")
        toggleP(c, "Subir de floor sozinho", "Quando atingir o nivel abaixo", "Floor.AutoEnabled")
        sliderP(c, "Nivel para subir", "0 = nunca", "Floor.MinLevel", 0, 300, 1)
        button(c, "Gravar portal (fique em cima)", recordPortal, "plain")
        button(c, "Subir floor agora", function() manualTask(floorUp) end)
    end

    ---------------- Aba Quest ----------------
    local pQuest = newTab("Quest", "!")
    do
        local c = card(pQuest, "Quest automatica")
        toggleP(c, "Fazer quests sozinho", nil, "Quest.Enabled")
        toggleP(c, "Achar o quadro sozinho", "Prompt com 'quest' ou setas douradas", "Quest.AutoBoard")
        sliderP(c, "Quests ao mesmo tempo", "Pega ate este numero por visita", "Quest.MaxActive", 1, 3, 1)
        dropdownP(c, "Rank minimo", "So pega deste rank para cima (S > A > B)", "Quest.MinRank",
            { "S", "A", "B", "C", "D", "E", "F" }, { "S", "A ou S", "B, A ou S", "C+", "D+", "E+", "Qualquer" })
        toggleP(c, "Rank primeiro", "Desligado (padrao): mais XP primeiro", "Quest.RankFirst")
        toggleP(c, "Aceitar rank menor se faltar", "Desligado: sem S/A/B, so farma mobs", "Quest.AllowLowerRanks")
        toggleP(c, "Terminar todas antes de voltar", "So volta ao quadro com todas as quests pegas completas", "Quest.FinishAllFirst")
        sliderP(c, "Quest parada libera o quadro", "Min sem progresso em nenhuma quest. 0 = nunca", "Quest.StallMinutes", 0, 30, 1, " min")
        toggleP(c, "Prioridade: quest de boss", "Boss vivo e quest dele no quadro: pega antes de tudo", "Quest.BossPriority")
        toggleP(c, "Abrir vaga para o boss", "Vagas cheias: larga a quest aberta com menos progresso", "Quest.BossMakeRoom")
        toggleP(c, "Boss so quando vivo", "Desligado (padrao): pega a quest e vai ate o boss", "Quest.BossOnlyWhenUp")
        dropdownP(c, "Melhor quest", "Desempate dentro do rank", "Quest.Choose", { "XpPerKill", "MostXp", "Fastest", "Nearest" },
            { "Mais XP por abate", "Mais XP", "Menos abates", "Mob mais perto" })
        toggleP(c, "So mobs da missao", "Nunca bate em mob que as quests ativas nao pedem", "Quest.OnlyQuestMobs")
        toggleP(c, "Farmar sem missao", "Sem nenhuma quest ativa, bate em qualquer mob", "Quest.FarmWhenNoQuest")
        toggleP(c, "Bater em outros mobs", "So vale com 'So mobs da missao' desligado", "Farm.FarmOthersWhenNoQuestMob")
        sliderP(c, "Busca do mob da quest", "Distancia maxima para ir atras", "Farm.QuestSearchDistance", 100, 5000, 50, " st")
        sliderP(c, "Espera entre visitas ao quadro", nil, "Quest.BoardCooldown", 5, 120, 1, " s")
        sliderP(c, "Abates por quest (reserva)", "So se a tela nao mostrar o progresso. 0 = desliga", "Quest.KillsPerCycle", 0, 100, 1)
        info(c, function()
            return ("Lido: %s\nUltima escolhida: %s\nRank: %s\nBoss: %s | largadas: %d%s\nAceitar: %s | Entregar: %s"):format(State.questText or "nada",
                State.lastOffer or "-", State.rankStatus or Native.rankReason() or "ok",
                (State.bossOffer or "nenhuma quest de boss no quadro") .. (State.bossDiag and (" [miniboss do jogo: %s, ofertas %d, boss nao visto %d]"):format(
                    State.bossDiag.api and "sim" or "NAO ACHADO", State.bossDiag.seen, State.bossDiag.down) or ""), State.questsAbandoned or 0,
                State.questStalled and " | quests paradas" or "",
                bindingLine("QuestAccept"), bindingLine("QuestTurnIn"))
        end)
        info(c, function()
            -- ofertas do quadro agora (pelo sistema do jogo), com rank e nivel
            if not Native.questsUsable() then return "Ofertas: (sistema de quests do jogo nao achado)" end
            local lines = {}
            for _, o in ipairs(QuestMachine.rankOffers(Native.offers(), CONFIG.Quest.Choose, mobDistance, true)) do
                if #lines >= 6 then break end
                table.insert(lines, ("[%s] %s - %s x%s (nv %s)"):format(tostring(o.tier or "?"), o.text, tostring(o.mob),
                    tostring(o.kills or "?"), tostring(o.level or "?")))
            end
            for _, o in ipairs(Native.locked or {}) do
                if #lines >= 9 then break end
                table.insert(lines, ("[%s] %s - trancada: nivel %s"):format(tostring(o.tier or "?"), o.text, tostring(o.level)))
            end
            return "Ofertas no quadro:\n" .. (#lines > 0 and table.concat(lines, "\n") or "nenhuma de matar agora")
        end, 11)
        button(c, "Ir ao quadro agora", function()
            manualTask(function(alive)
                if Native.questsUsable() then nativeTakeQuests(alive) else visitQuestBoard("accept", alive) end
            end)
        end)
        button(c, "Liberar quadro (tentar pegar mais)", function() State.boardFull = false end, "plain")
        button(c, "Gravar NPC de quest mais proximo", recordQuestNpc, "plain")
    end
    do
        local c = card(pQuest, "Recompensa (bau da quest)")
        toggleP(c, "Abrir baus das quests", "Sai da luta quando completa, espera o bau e abre", "Quest.CollectChests")
        sliderP(c, "Esperar o bau ate", "Fora de combate, perto do quadro", "Quest.ChestWait", 10, 120, 5, " s")
        sliderP(c, "Tentar de novo quest sem bau", "Enquanto isso segue farmando", "Quest.StuckRetry", 30, 600, 10, " s")
        sliderP(c, "Rodizio de quests", "Quest parada ha X s vira prioridade. 0 = desliga", "Quest.FocusAfter", 0, 600, 10, " s")
        info(c, function()
            local stuck = 0
            for _, t in pairs(State.doneStuck) do if t > os.clock() then stuck += 1 end end
            return ("Baus abertos: %d | prontos agora: %d\nCompletas esperando de novo: %d\nQuadro: %s\nCanal do bau: %s%s"):format(
                State.chestsOpened or 0, Native.questsUsable() and #Native.chests() or 0, stuck,
                State.boardFull and ("sem quest nova" .. (State.boardRefreshText and (" (" .. State.boardRefreshText .. ")") or ""))
                    or "ok",
                Native.ChestReq and "ok" or "nao achado",
                State.lastChestError and ("\nUltimo erro do bau: " .. State.lastChestError) or "")
        end)
        button(c, "Abrir bau agora", function()
            manualTask(function(alive)
                local list = Native.questsUsable() and Native.chests() or {}
                if #list == 0 then notify("Nenhum bau seu esperando."); return end
                Flow.openChest(list[1], alive)
            end)
        end)
        button(c, "Tentar entregar as completas de novo", function() table.clear(State.doneStuck) end, "plain")
    end

    ---------------- Aba Combate ----------------
    local pCombat = newTab("Combate", "x")
    do
        local c = card(pCombat, "Diagnostico do ataque (mande print disto)")
        local function diagText()
            local lines = {}
            local vi = Native.verdictInput()
            table.insert(lines, "Veredito: " .. QuestMachine.attackVerdict(vi))
            table.insert(lines, ("Ultimos 10 s: Use chamado %d | enviado %s | caixa %s (achou %s) | acerto enviado %s | dano %d"):format(
                vi.calls, vi.watching and tostring(vi.sent) or "?", vi.hookOn and tostring(vi.queries) or "?",
                vi.hookOn and tostring(vi.found) or "?", vi.watching and tostring(vi.hits) or "?", vi.dmg))
            table.insert(lines, ("Metodo agora: %s   Posicao: %s"):format(State.attackUsed,
                Fly.side and "de lado (chao)" or Fly.below and ("embaixo " .. CONFIG.Farm.BelowDepth)
                    or ("em cima " .. tostring(rawget(Fly, "height") or ""))))
            for _, m in ipairs(ATTACK_ORDER) do
                local st = State.atkStats[m]
                if st then
                    table.insert(lines, ("  %s: %d golpes, %d com dano%s"):format(m, st.sent, st.hits,
                        State.attackFailed[m] and "  [sem dano -> pulado]" or ""))
                end
            end
            if #lines == 1 then table.insert(lines, "  (ligue o farm e chegue num mob)") end
            table.insert(lines, ("Ultimo dano: %s   Vida lida em: %s"):format(
                State.lastHitAt and ("%ds atras"):format(math.floor(os.clock() - State.lastHitAt)) or "nunca",
                State.hpSource or "-"))
            table.insert(lines, ("Jogo: %s   Gancho: %s"):format(Native.status, Native.hooked and "sim" or "nao"))
            table.insert(lines, ("Clique M1 em: %s   mouse1click: %s   Erro: %s"):format(State.clickSpot or "-",
                type(mouse1click) == "function" and "sim" or "nao", Native.lastError or "-"))
            return table.concat(lines, "\n")
        end
        info(c, diagText, 12)
        button(c, "Copiar diagnostico", function()
            if type(setclipboard) == "function" then pcall(setclipboard, diagText()); notify("Diagnostico copiado.")
            else notify("Executor sem setclipboard: mande um print.") end
        end, "plain")
        button(c, "Zerar contadores", function()
            table.clear(State.atkStats); State.lastHitAt = nil
            table.clear(Native.counts); table.clear(Native.recent)
            table.clear(State.attackFailed)
        end, "plain")
    end
    do
        local c = card(pCombat, "Ataque")
        dropdownP(c, "Modo de ataque", "Auto testa e troca sozinho", "Farm.AttackMode",
            { "Auto", "Native", "Click", "Mouse", "Button", "Action", "Tool" },
            { "Auto", "Sistema do jogo", "M1 (clique)", "M1 (mouse1click)", "Botao Attack", "Acao (CAS)", "Tool" })
        toggleP(c, "Aprender remote sozinho", "Grava o remote do botao Attack na 1a luta", "Farm.AutoLearnAttack")
        dropdownP(c, "Velocidade de ataque", "Auto mede o maximo que o servidor aceita", "Farm.AttackSpeed",
            { "Auto", "Fast", "Normal" }, { "Auto (medir)", "Rapido", "Normal" })
        delaySlider(c, "Intervalo normal", "Modo Normal; varia sozinho", CONFIG.Farm.AttackDelay, 0.12, 2, 0.01, " s")
        delaySlider(c, "Intervalo rapido", "Modo Rapido; varia sozinho", CONFIG.Farm.FastDelay, 0.05, 0.5, 0.01, " s")
        info(c, function()
            local iv = CONFIG.Farm.CalibratedInterval
            return ("Medido: %s%s"):format(iv and ("%.2f s (%.1f golpes/s)"):format(iv, 1 / iv) or "ainda nao",
                State.calib and ("   medindo passo %d/%d"):format(State.calib.step, #AttackTune.STEPS) or "")
        end)
        button(c, "Medir velocidade de novo", function() CONFIG.Farm.CalibratedInterval = nil; State.calib = nil; markDirty() end, "plain")
        sliderP(c, "Alcance de ataque", nil, "Farm.AttackRange", 3, 40, 1, " st")
        sliderP(c, "Trocar metodo sem dano apos", nil, "Farm.NoDamageTimeout", 3, 30, 1, " s")
        info(c, function()
            local failed = {}
            for m in pairs(State.attackFailed) do table.insert(failed, m) end
            return ("Usando: %s   Sem dano: %s"):format(State.attackUsed, #failed > 0 and table.concat(failed, ", ") or "-")
        end)
        button(c, "Resetar metodos de ataque", function()
            table.clear(State.attackFailed); State.autoLearnTried = false
            table.clear(State.sideFor)
        end, "plain")
    end
    do
        local c = card(pCombat, "Sistema do jogo")
        info(c, function() return "Status: " .. Native.status .. (Native.hooked and "\nGancho do golpe: instalado" or "") end)
        toggleP(c, "Usar sistemas do jogo", "Ataque e quests pelos modulos do proprio jogo", "Native.Enabled")
        toggleP(c, "Golpe acerta de cima", "Alcance do golpe vira um cubo em volta de voce", "Native.ReachHook")
        sliderP(c, "Alcance do golpe", "Maior = mais longe (o servidor pode recusar)", "Native.Reach", 4, 30, 1, " st")
    end
    do
        local c = card(pCombat, "Arma")
        toggleP(c, "Equipar arma sozinho", "Tool da mochila ou botao Equip/Unsheathe", "Farm.AutoEquip")
        input(c, "Nome da arma", "Vazio = a primeira", function() return CONFIG.Farm.WeaponName or "" end,
            function(t) CONFIG.Farm.WeaponName = (t ~= "" and t) or nil end, "ex.: Rapier")
        toggleP(c, "Sempre a melhor arma", "Troca sozinho assim que uma melhor entra no inventario", "Farm.AutoBestWeapon")
        toggleP(c, "So corpo a corpo", "Escolhe entre espadas; desligado inclui armas de tiro", "Farm.WeaponMeleeOnly")
        listInputP(c, "Preferencia (opcional)", "Nomes em ordem; vence o calculo", "Farm.WeaponPriority", "ex.: Iron Sword, Rapier")
        info(c, function()
            local lines = {}
            local list = table.clone(State.weaponOwned or {})
            table.sort(list, function(x, y) return QuestMachine.weaponBetter(x, y, CONFIG.Farm.WeaponPriority) end)
            for i, w in ipairs(list) do
                if i > 5 then break end
                local p = w.power or {}
                table.insert(lines, ("%s%s: %s%s"):format(w.name == State.bestWeapon and "> " or "  ", w.name,
                    p.dmg and ("dano " .. p.dmg) or (p.rarity > 0 and ("raridade " .. p.rarity) or ("nivel " .. p.level)),
                    p.ranged and " (tiro)" or ""))
            end
            local L = CONFIG.Native.EquipLearned
            return ("Arma: %s\nTrocas: %d | Equipar por: %s%s\n%s"):format(State.weaponStatus or "-", State.weaponSwaps or 0,
                L and ("pedido " .. L.event) or (Remotes.has("EquipWeapon") and "remote gravado" or "Tool (ou troque uma vez na mao)"),
                State.equipLearnMiss and ("\nAprender: " .. State.equipLearnMiss) or "",
                #lines > 0 and table.concat(lines, "\n") or "Nenhuma arma reconhecida no inventario")
        end)
        button(c, "Esquecer pedido de equipar", function() CONFIG.Native.EquipLearned = nil; Native.equipReq = nil; markDirty() end, "plain")
    end
    do
        local c = card(pCombat, "Boss")
        toggleP(c, "Protegido embaixo do chao", "Fica abaixo do chao sob o boss, so o golpe alcanca", "Farm.BossCovered")
        sliderP(c, "Profundidade extra", "Mais fundo = mais seguro (limitado pelo alcance)", "Farm.CoverDepth", 0, 10, 0.5, " st")
        sliderP(c, "Tempo maximo na luta", nil, "Farm.BossTimeout", 60, 1800, 30, " s")
        info(c, function()
            return ("Luta com boss: %s | chao lido: %s\nDano levado protegido: %d vezes (desce mais a cada um)"):format(
                State.bossFight and mobType(State.bossFight) or "nenhuma", State.coverGround and ("y " .. math.floor(State.coverGround)) or "?",
                State.coverHurts or 0)
        end)
    end
    do
        local c = card(pCombat, "Modo forte (tecla)")
        toggleP(c, "Ligar o modo nas missoes", "Aperta a tecla so com o modo desligado", "Buff.Enabled")
        input(c, "Tecla do modo", "Ex.: H", function() return CONFIG.Buff.Key end,
            function(t) t = string.upper(t or ""); if t ~= "" and Enum.KeyCode[t] then CONFIG.Buff.Key = t; markDirty() end end, "H")
        dropdownP(c, "Quando ligar", nil, "Buff.When", { "Combat", "Quest" }, { "Na luta (desliga fora)", "Com missao em andamento" })
        sliderP(c, "Desligar sem lutar ha", "Poupa o medidor do modo", "Buff.OffAfter", 1, 30, 1, " s")
        toggleP(c, "Usar a tecla se preciso", "So quando o jogo nao tem o modo conhecido", "Buff.UseKey")
        sliderP(c, "Tentar de novo (recarga)", "Modo conhecido que nao ligou", "Buff.Retry", 2, 60, 1, " s")
        info(c, function()
            return ("Modo: %s\nApertos: %d | ligou: %d | desligou: %d\nLeitura do estado: %s"):format(State.buffStatus or "-",
                State.buffPresses or 0, State.buffActivations or 0, State.buffOffs or 0,
                CONFIG.Buff.ActiveAttr and ("atributo " .. CONFIG.Buff.ActiveAttr) or (#Native.buffAttrs() > 0 and "dados do jogo" or "ainda nao aprendida"))
        end)
        button(c, "Esquecer o estado aprendido", function() CONFIG.Buff.ActiveAttr = nil; markDirty() end, "plain")
    end
    do
        local c = card(pCombat, "Skills")
        toggleP(c, "Usar skills", nil, "Skills.Enabled")
        listInputP(c, "Teclas das skills", "Ex.: Q, E, R", "Skills.Keys", "Q, E")
        delaySlider(c, "Tempo entre skills", "Media; varia sozinho", CONFIG.Skills.Cooldown, 1, 60, 0.5, " s")
        info(c, function()
            local parts = {}
            for i = 1, 4 do table.insert(parts, ("S%d %s"):format(i, Remotes.has("Skill" .. i) and "ok" or "-")) end
            return "Skills gravadas: " .. table.concat(parts, "  ")
        end)
    end

    ---------------- Aba Movimento ----------------
    local pMove = newTab("Movimento", "~")
    do
        local c = card(pMove, "Ir ate o mob")
        dropdownP(c, "Como ir", "Voar e Teleporte atravessam paredes", "Farm.MoveMode", { "Fly", "Teleport", "Walk" },
            { "Voar", "Teleporte", "Andar" })
        toggleP(c, "Atravessar paredes (noclip)", "Colisao desligada enquanto farma", "Move.Noclip")
        toggleP(c, "Ir pelo alto", "Barreira no caminho: sobe, atravessa por cima e desce", "Move.HighRoute")
        toggleP(c, "Explorar voando", "Mob da quest sumido: procura em espiral pelo alto", "Farm.ExploreWhenLost")
        info(c, function()
            local own = State.netOwner == false and "SERVIDOR (noclip nao vale agora)" or (State.netOwner and "voce" or "?")
            local blocked = {}
            for k, t in pairs(State.unreachable) do if t > os.clock() then table.insert(blocked, k) end end
            return ("Noclip: %s | fisica do personagem: %s\nPassagens por cima de barreira: %d | pontos explorados: %d%s"):format(
                State.noclipOn and "ligado" or "desligado", own, (State.overRoutes or 0) + (State.highRoutes or 0), State.explored or 0,
                #blocked > 0 and ("\nMobs atras de barreira (pulados 3 min): " .. table.concat(blocked, ", ")) or "")
        end)
        sliderP(c, "Teleporte: tamanho do salto", "0 = direto (mais arriscado)", "Move.TpStep", 0, 200, 5, " st")
        sliderP(c, "Teleporte: tempo entre saltos", nil, "Move.TpDelay", 0.05, 1, 0.05, " s")
        sliderP(c, "Velocidade do voo", "Andar normal = 16", "Farm.FlySpeed", 16, 150, 1, " st/s")
        sliderP(c, "Altura sobre o mob", "Fica em cima, fora do golpe dele", "Farm.FlyHeight", 0, 20, 0.5, " st")
        sliderP(c, "Deslocamento em cima", "0 = bem em cima", "Farm.FlyDistance", 0, 15, 0.5, " st")
        toggleP(c, "Altura automatica", "Sem dano desce; levando dano sobe", "Farm.AdaptiveHeight")
        sliderP(c, "Altura minima", nil, "Farm.FlyHeightMin", 0, 10, 0.5, " st")
        sliderP(c, "Altura maxima", nil, "Farm.FlyHeightMax", 5, 25, 0.5, " st")
        dropdownP(c, "Posicao de ataque", "Auto: em cima, depois embaixo, depois de lado", "Farm.Position",
            { "Auto", "Above", "Below", "Side" }, { "Auto", "Em cima", "Embaixo", "De lado (v4)" })
        sliderP(c, "Profundidade embaixo", "Modo embaixo (script publico usa 6,5)", "Farm.BelowDepth", 2, 12, 0.5, " st")
        toggleP(c, "Bater de lado se de cima falhar", "Volta ao jeito da v4 sozinho", "Farm.SideFallback")
        sliderP(c, "Distancia de lado", nil, "Farm.SideDistance", 1, 10, 0.5, " st")
        toggleP(c, "Inclinar o corpo para o mob", "Na v5 isso deitava o personagem", "Farm.LookDown")
        info(c, function()
            local parts = {}
            for k, v in pairs(State.heightFor) do table.insert(parts, ("%s %.1f"):format(k, v)) end
            table.sort(parts)
            local side = {}
            for k in pairs(State.sideFor) do table.insert(side, k) end
            table.sort(side)
            return "Altura aprendida: " .. (#parts > 0 and table.concat(parts, ", ") or "-")
                .. "\nDe lado: " .. (#side > 0 and table.concat(side, ", ") or "-")
        end)
        button(c, "Esquecer alturas e lados", function() table.clear(State.heightFor); table.clear(State.sideFor) end, "plain")
    end
    do
        local c = card(pMove, "Velocidade e montaria")
        sliderP(c, "Multiplicador de corrida", "1 = desligado", "Move.SpeedMultiplier", 1, 2, 0.05, "x")
        info(c, function() return ("Reversoes do jogo no ultimo minuto: %d"):format(#Speed.reverts) end)
        button(c, "Testar se o jogo reverte (5 s)", speedTest, "plain")
        toggleP(c, "Montar ao iniciar", "Precisa do Mount gravado", "Move.AutoMount")
    end

    ---------------- Aba Extras ----------------
    local pExtra = newTab("Extras", "*")
    do
        local c = card(pExtra, "Rolls (Race, Lineage, Blessing)")
        for _, kind in ipairs({ "Race", "Lineage", "Blessing" }) do
            listInputP(c, "Parar em " .. kind, nil, "Roll.Targets." .. kind, "ex.: Demon")
            local b = button(c, "", function()
                if State.rolling[kind] then State.rolling[kind] = false else rollLoop(kind) end
            end)
            table.insert(updaters, function()
                b.Text = (State.rolling[kind] and "Parar " or "Rolar ") .. kind .. "  (" .. bindingLine("Roll" .. kind) .. ")"
            end)
        end
        sliderP(c, "Maximo de spins por rodada", "Spins custam recurso", "Roll.MaxSpins", 1, 200, 1)
    end
    do
        local c = card(pExtra, "Codigos")
        info(c, function()
            local pending = 0
            for _, code in ipairs(CODES) do if not CONFIG.Codes.Redeemed[code] then pending += 1 end end
            return ("%d na lista, %d pendentes. Remote: %s"):format(#CODES, pending, bindingLine("RedeemCode"))
        end)
        local b = button(c, "", function() if State.redeeming then State.redeeming = false else redeemAll() end end)
        table.insert(updaters, function() b.Text = State.redeeming and "Parar resgate" or "Resgatar codigos pendentes" end)
        button(c, "Esquecer codigos ja tentados", function() CONFIG.Codes.Redeemed = {}; markDirty() end, "plain")
    end
    do
        local c = card(pExtra, "Crafting")
        sliderP(c, "Repeticoes", nil, "Craft.Count", 1, 200, 1)
        local b = button(c, "", function() if State.crafting then State.crafting = false else craftLoop() end end)
        table.insert(updaters, function() b.Text = (State.crafting and "Parar craft" or "Repetir craft gravado") end)
    end
    do
        local c = card(pExtra, "ESP")
        toggleP(c, "Mobs", nil, "ESP.Mobs")
        toggleP(c, "Bosses", nil, "ESP.Bosses")
        toggleP(c, "Drops", nil, "ESP.Loot")
        sliderP(c, "Distancia do ESP", nil, "ESP.MaxDistance", 50, 3000, 50, " st")
        sliderP(c, "Vida minima de boss", "Acima disso conta como boss", "ESP.BossHealth", 500, 100000, 500)
    end

    ---------------- Aba Aprender ----------------
    local pLearn = newTab("Aprender", "?")
    local logList, candList, candTitle
    do
        local c = card(pLearn, "Gravar remotes")
        toggle(c, "Spy de remotes", "So ligue para gravar", function() return Learn.enabled end, function(v)
            if v and not installSpy() then return end
            Learn.enabled = v
        end)
        dropdown(c, "Funcao", nil, FEATURES, FEATURES, function() return FEATURES[Learn.selected] end, function(v)
            Learn.selected = table.find(FEATURES, v) or 1
            Learn.dirty = true
        end)
        info(c, function() return "Gravado: " .. bindingLine(FEATURES[Learn.selected]) end)
        local arm = button(c, "", function()
            if not Learn.enabled then notify("Ligue o spy primeiro."); return end
            Learn.armed = { feature = FEATURES[Learn.selected], untilT = os.clock() + 15 }
            notify("Faca a acao de " .. FEATURES[Learn.selected] .. " no jogo nos proximos 15 s.")
        end)
        table.insert(updaters, function()
            local a = Learn.armed
            if a and os.clock() > a.untilT then Learn.armed = nil; a = nil end
            arm.Text = a and ("Gravando %s... %ds"):format(a.feature, math.ceil(a.untilT - os.clock())) or "Gravar proxima chamada (15 s)"
        end)
        button(c, "Apagar o gravado desta funcao", function()
            CONFIG.Bindings[FEATURES[Learn.selected]] = nil
            markDirty()
        end, "danger")
    end
    do
        local c = card(pLearn, "Chamadas recentes")
        local l = text(c, "Toque = ligar a funcao acima. Botao direito = argumentos no F9. [ruido] = dispara sozinho.", 11, C.dim)
        l.Size = UDim2.new(1, 0, 0, 28)
        l.LayoutOrder = nextIn(c)
        logList = Instance.new("Frame")
        logList.Size = UDim2.new(1, 0, 0, 0)
        logList.AutomaticSize = Enum.AutomaticSize.Y
        logList.BackgroundTransparency = 1
        logList.LayoutOrder = nextIn(c)
        logList.Parent = c
        local ll = Instance.new("UIListLayout")
        ll.Padding = UDim.new(0, 3)
        ll.Parent = logList
    end
    do
        local c = card(pLearn, "Descoberta")
        button(c, "Achar pasta de inimigos", findEnemyFolders, "plain")
        button(c, "Analisar drops (mate um mob antes)", analyzeDrops, "plain")
        button(c, "Escanear tudo (console F9)", scanAll, "plain")
        candTitle = text(c, "", 12, C.dim)
        candTitle.Size = UDim2.new(1, 0, 0, 0)
        candTitle.AutomaticSize = Enum.AutomaticSize.Y
        candTitle.LayoutOrder = nextIn(c)
        candList = Instance.new("Frame")
        candList.Size = UDim2.new(1, 0, 0, 0)
        candList.AutomaticSize = Enum.AutomaticSize.Y
        candList.BackgroundTransparency = 1
        candList.LayoutOrder = nextIn(c)
        candList.Parent = c
        local ll = Instance.new("UIListLayout")
        ll.Padding = UDim.new(0, 3)
        ll.Parent = candList
    end

    local function smallButton(parent, str, color)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 24)
        b.BackgroundColor3 = color
        b.Font = Enum.Font.Code
        b.TextSize = 11
        b.TextColor3 = C.text
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.TextTruncate = Enum.TextTruncate.AtEnd
        b.Text = "  " .. str
        b.Parent = parent
        corner(b, 6)
        return b
    end

    local function refreshLearnLists()
        for _, ch in ipairs(logList:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
        for i, e in ipairs(Learn.entries) do
            if i > 25 then break end
            local str = ("%s %s %s (%d args)%s%s"):format(e.time, e.method == "InvokeServer" and "Invoke" or "Fire",
                Codec.pathString(e.path), e.n, e.count > 1 and (" x" .. e.count) or "", e.noisy and " [ruido]" or "")
            local b = smallButton(logList, str, e.noisy and C.off or C.item)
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
        for _, ch in ipairs(candList:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
        candTitle.Text = Discovery.title
        for _, cand in ipairs(Discovery.candidates) do
            local b = smallButton(candList, cand.text, C.item)
            b.MouseButton1Click:Connect(cand.apply)
        end
    end

    ---------------- Aba Config ----------------
    local pCfg = newTab("Config", "=")
    local profileList
    local refreshProfiles
    do
        local c = card(pCfg, "Perfis")
        info(c, function()
            if not canSave then return "Seu executor nao tem writefile: os perfis NAO serao salvos." end
            return "Perfil atual: " .. CONFIG.Profile .. (configDirty and "  (salvando...)" or "  (salvo)")
        end)
        local pendingName = CONFIG.Profile
        input(c, "Nome do perfil", nil, function() return pendingName end,
            function(t) pendingName = cleanProfileName(t) end, "ex.: farm-slime")
        button(c, "Salvar como este nome", function()
            CONFIG.Profile = pendingName
            if saveConfig() then notify("Perfil salvo: " .. CONFIG.Profile) end
            refreshProfiles()
        end)
        button(c, "Carregar este nome", function()
            local ok, why = loadProfile(pendingName)
            notify(ok and ("Perfil carregado: " .. pendingName) or ("Nao carregou: " .. tostring(why)))
            if ok then State.toasts = CONFIG.UI.Notifications; Learn.dirty = true end
        end, "plain")
        button(c, "Restaurar padroes (mantem o gravado)", function()
            local keep, name = CONFIG.Bindings, CONFIG.Profile
            resetInPlace(CONFIG, DEFAULT_CONFIG)
            CONFIG.Bindings, CONFIG.Profile = keep, name
            markDirty()
            notify("Configuracoes voltaram ao padrao.")
        end, "plain")
        profileList = Instance.new("Frame")
        profileList.Size = UDim2.new(1, 0, 0, 0)
        profileList.AutomaticSize = Enum.AutomaticSize.Y
        profileList.BackgroundTransparency = 1
        profileList.LayoutOrder = nextIn(c)
        profileList.Parent = c
        local ll = Instance.new("UIListLayout")
        ll.Padding = UDim.new(0, 3)
        ll.Parent = profileList
        refreshProfiles = function()
            for _, ch in ipairs(profileList:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
            for _, name in ipairs(listProfiles()) do
                local b = smallButton(profileList, "Perfil: " .. name .. "  (toque para carregar)", C.item)
                b.MouseButton1Click:Connect(function()
                    local ok, why = loadProfile(name)
                    pendingName = name
                    notify(ok and ("Perfil carregado: " .. name) or ("Nao carregou: " .. tostring(why)))
                end)
            end
        end
    end
    do
        local c = card(pCfg, "Atalhos")
        keybind(c, "Liga/desliga farm", nil, "Keys.Toggle")
        keybind(c, "Minimizar/abrir", nil, "Keys.Minimize")
        keybind(c, "Panico (para tudo)", nil, "Keys.Panic")
        keybind(c, "Descarregar hub", nil, "Keys.Unload")
    end
    do
        local c = card(pCfg, "Comportamento humano")
        slider(c, "Pausa longa a cada (de)", nil, function() return CONFIG.Human.BreakEveryMin / 60 end, function(v)
            CONFIG.Human.BreakEveryMin = v * 60
            CONFIG.Human.BreakEveryMax = math.max(CONFIG.Human.BreakEveryMax, CONFIG.Human.BreakEveryMin)
        end, 1, 60, 1, " min")
        slider(c, "Pausa longa a cada (ate)", nil, function() return CONFIG.Human.BreakEveryMax / 60 end, function(v)
            CONFIG.Human.BreakEveryMax = math.max(v * 60, CONFIG.Human.BreakEveryMin)
        end, 1, 90, 1, " min")
        sliderP(c, "Duracao da pausa (de)", nil, "Human.BreakLengthMin", 5, 300, 5, " s")
        slider(c, "Duracao da pausa (ate)", nil, function() return CONFIG.Human.BreakLengthMax end, function(v)
            CONFIG.Human.BreakLengthMax = math.max(v, CONFIG.Human.BreakLengthMin)
        end, 5, 600, 5, " s")
        slider(c, "Chance de micro pausa", "Entre um mob e outro", function() return CONFIG.Human.MicroPause.chance * 100 end,
            function(v) CONFIG.Human.MicroPause.chance = v / 100 end, 0, 50, 1, "%")
    end
    do
        local c = card(pCfg, "Seguranca")
        sliderP(c, "Parar de lutar com vida abaixo de", nil, "Safety.LowHealthPercent", 0, 90, 1, "%")
        slider(c, "Voltar a lutar com vida em", nil, function() return CONFIG.Safety.ResumeHealthPercent end, function(v)
            CONFIG.Safety.ResumeHealthPercent = math.max(v, CONFIG.Safety.LowHealthPercent)
        end, 10, 100, 1, "%")
        sliderP(c, "Pausar se jogador chegar a", "0 = desligado", "Safety.PlayerNearPause", 0, 300, 5, " st")
        sliderP(c, "Limite de remotes por segundo", nil, "Safety.RemoteBudgetPerSec", 1, 20, 1)
        sliderP(c, "Parar o farm depois de", "0 = nunca", "Safety.StopAfterMin", 0, 600, 5, " min")
        sliderP(c, "Parar se morrer (em 5 min)", "0 = nunca", "Safety.MaxDeaths", 0, 10, 1, "x")
        sliderP(c, "Esperar vida voltar ate", "Depois segue, para nao travar", "Safety.RestTimeout", 20, 300, 10, " s")
        sliderP(c, "Anti-travamento", "Sem progresso por X s reinicia o farm. 0 = desliga", "Safety.Watchdog", 0, 600, 10, " s")
    end
    do
        local c = card(pCfg, "Desempenho")
        toggle(c, "Modo leve", "Desliga o 3D e limita o FPS (farm continua)", function() return CONFIG.Perf.LowGraphics end,
            function(v) CONFIG.Perf.LowGraphics = v; applyPerf() end)
        slider(c, "Limite de FPS no modo leve", "Precisa de setfpscap no executor", function() return CONFIG.Perf.FpsCap end,
            function(v) CONFIG.Perf.FpsCap = v; if CONFIG.Perf.LowGraphics then applyPerf() end end, 5, 60, 1)
    end
    do
        local c = card(pCfg, "Interface")
        sliderP(c, "Tamanho do hub", nil, "UI.Scale", 0.6, 1.5, 0.05, "x")
        dropdownP(c, "Cor de destaque", nil, "UI.Accent", ACCENT_NAMES, ACCENT_NAMES)
        toggle(c, "Notificacoes do Roblox", nil, function() return CONFIG.UI.Notifications end, function(v)
            CONFIG.UI.Notifications = v
            State.toasts = v
        end)
        toggleP(c, "Abrir ja minimizado", nil, "UI.StartMinimized")
        toggleP(c, "Barra de status no topo", "Status e veredito do golpe, sempre visivel", "UI.Hud")
    end
    local unloadBtn
    do
        local c = card(pCfg, "Gravacoes e hub")
        info(c, function()
            local lines = {}
            for _, f in ipairs(FEATURES) do table.insert(lines, ("%s: %s"):format(f, bindingLine(f))) end
            return table.concat(lines, "\n")
        end)
        button(c, "Apagar TODAS as gravacoes", function() CONFIG.Bindings = {}; markDirty(); Learn.dirty = true end, "danger")
        unloadBtn = button(c, "Descarregar hub", function() end, "danger")
        info(c, function() return table.concat(State.log, "\n") end)
    end

    for _, apply in ipairs(State.cardAppliers) do apply() end
    selectTab("Inicio")
    refreshProfiles()
    State.toasts = CONFIG.UI.Notifications
    if CONFIG.UI.StartMinimized then setMinimized(true) end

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
        pcall(Native.removeHook)
        stopTween()
        flyStop()
        if perfApplied or CONFIG.Perf.LowGraphics then applyPerf() end -- State.running=false -> religa o 3D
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

    local function keyFromName(name)
        local ok, key = pcall(function() return Enum.KeyCode[name] end)
        return ok and key or nil
    end

    connect(UserInputService.InputBegan, function(inputObj, processed)
        if capturingKey and inputObj.UserInputType == Enum.UserInputType.Keyboard then
            if inputObj.KeyCode ~= Enum.KeyCode.Escape then
                setPath(capturingKey.path, inputObj.KeyCode.Name)
            end
            capturingKey = nil
            return
        end
        if processed then return end
        local k = CONFIG.Keys
        local code = inputObj.KeyCode
        if code == keyFromName(k.Toggle) then
            setFarming(not State.farming)
        elseif code == keyFromName(k.Minimize) then
            setMinimized(window.Visible)
        elseif code == keyFromName(k.Panic) then
            panic()
        elseif code == keyFromName(k.Unload) then
            unload()
        end
    end)

    -- Noclip: a colisao precisa sair ANTES da fisica de cada quadro (Stepped). So no Heartbeat (como ate a v9)
    -- o Humanoid religava a colisao e o personagem batia em paredes.
    connect(RunService.Stepped, function()
        local want = CONFIG.Move.Noclip and (Fly.active or State.farming)
        local char = LocalPlayer.Character
        if want and char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    if Fly.savedCollide[p] == nil then Fly.savedCollide[p] = true end
                    p.CanCollide = false
                end
            end
            State.noclipOn = true
        elseif State.noclipOn and not Fly.active then
            State.noclipOn = false
            flyRestoreCollisions()
        end
    end)

    connect(RunService.Heartbeat, function(dt)
        local ok, err = pcall(flyStep, dt)
        if not ok then warnOnce("fly", "Erro no voo: " .. tostring(err)); flyStop() end
    end)

    -- Anti-AFK: responde ao Idled do proprio Roblox (dispara apos ~20 min sem entrada).
    connect(LocalPlayer.Idled, function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)

    connect(LocalPlayer.CharacterAdded, function()
        stopTween()
        flyStop()
        State.mountedChar = nil
    end)

    -- Atualizacao da UI e tarefas leves, no nosso proprio thread.
    local function uiTick()
        uiScale.Scale = CONFIG.UI.Scale
        local a = accent()
        for _, pair in ipairs(accentParts) do
            if pair[1].Parent then pair[1][pair[2]] = a end
        end
        for _, fn in ipairs(updaters) do
            local ok, err = pcall(fn)
            if not ok then warnOnce("ui" .. tostring(err), "Erro na UI: " .. tostring(err)) end
        end
        if Learn.dirty then
            Learn.dirty = false
            refreshLearnLists()
        end
    end

    task.spawn(function()
        local lastEsp, lastSave = 0, os.clock()
        while State.running do
            uiTick()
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

    env.__AscendiaHub = {
        Unload = unload, Config = CONFIG, State = State, Learn = Learn,
        -- usados pelos testes de simulacao (fora do jogo)
        _test = { registry = registry, window = window, bubble = bubble, setMinimized = setMinimized, uiTick = uiTick,
            panic = panic, setFarming = setFarming, QuestMachine = QuestMachine, AttackTune = AttackTune, Fly = Fly, Native = Native,
            tabs = tabs, tabButtons = tabButtons, travelLimit = Flow.travelLimit, Flow = Flow, goNear = goNear,
            minBtn = minBtn },
    }

    if not table.find(CONFIG.PlaceIds, game.PlaceId) then
        warn(("[Ascendia Hub] PlaceId %d nao esta em PlaceIds. Confira se esta no jogo certo."):format(game.PlaceId))
    end

    if CONFIG.Perf.LowGraphics then applyPerf() end
    task.spawn(function()
        local ok, err = pcall(Native.init)
        if not ok then Native.status = "erro ao ler modulos: " .. tostring(err) end
        if not State.running then return end
        pcall(Native.installHook)
        pcall(Native.installRequestWatch)
        notify("Sistemas do jogo: " .. Native.status)
        -- item novo na mochila ou nos dados do jogador: confere a melhor arma na hora
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if bp then connect(bp.ChildAdded, function() Native.weaponPoke = true end) end
        local pdata = LocalPlayer:FindFirstChild("Data")
        if pdata then connect(pdata.DescendantAdded, function() Native.weaponPoke = true end) end
        task.spawn(Native.buffLoop)
        Native.weaponLoop()
    end)
    notify("Ascendia Hub v17 carregado. Aperte INICIAR FARM.")
    Flow.startFarmThread()
    task.spawn(Flow.watchdogLoop)
end

runHub()
