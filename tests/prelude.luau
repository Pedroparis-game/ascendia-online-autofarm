--!nocheck
-- Ambiente Roblox simulado para testar o hub fora do jogo (mock minimo, nao e o Roblox real).
local realOs, realTypeof = os, typeof
local SIM = { time = 0, threads = {}, logs = {}, warns = {}, files = {}, clicks = {}, errors = {} }
local os = { clock = function() return SIM.time end, date = realOs.date, time = realOs.time }

local function mt(name) return { __type = name } end

---------------- tipos ----------------
local Vector3 = {}
local V3MT = { __type = "Vector3" }
function Vector3.new(x, y, z)
    local v = { X = x or 0, Y = y or 0, Z = z or 0 }
    v.Magnitude = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
    return setmetatable(v, V3MT)
end
V3MT.__index = function(v, k)
    if k == "Unit" then
        local m = v.Magnitude
        if m == 0 then return Vector3.new(0, 0, 0) end
        return Vector3.new(v.X / m, v.Y / m, v.Z / m)
    end
    return nil
end
V3MT.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3MT.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3MT.__mul = function(a, b)
    if type(a) == "number" then a, b = b, a end
    if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
    return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3MT.__div = function(a, b) return Vector3.new(a.X / b, a.Y / b, a.Z / b) end
V3MT.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
V3MT.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
Vector3.zero = Vector3.new(0, 0, 0)

local Vector2 = { new = function(x, y) return Vector3.new(x, y, 0) end }
Vector2.zero = Vector2.new(0, 0)

local CFrame = {}
local CFMT = { __type = "CFrame" }
CFMT.__index = CFMT
local function mkCF(pos, look, yaw)
    return setmetatable({ Position = pos, LookVector = look or Vector3.new(0, 0, -1), yaw = yaw or 0 }, CFMT)
end
function CFrame.new(a, b, ...)
    if type(a) == "number" then return mkCF(Vector3.new(a, b, (...))) end
    if a and b then return CFrame.lookAt(a, b) end
    return mkCF(a or Vector3.zero)
end
function CFrame.lookAt(pos, target)
    local d = target - pos
    return mkCF(pos, d.Magnitude > 0 and d.Unit or Vector3.new(0, 0, -1))
end
function CFrame.Angles(_, y, _) return mkCF(Vector3.zero, nil, y) end
function CFMT:VectorToWorldSpace(v)
    local c, s = math.cos(self.yaw), math.sin(self.yaw)
    return Vector3.new(v.X * c + v.Z * s, v.Y, -v.X * s + v.Z * c)
end
function CFMT:Lerp(other, _) return other end
function CFMT:GetComponents() local p = self.Position return p.X, p.Y, p.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1 end

local UDim = { new = function(s, o) return setmetatable({ Scale = s or 0, Offset = o or 0 }, mt("UDim")) end }
local UDim2 = {}
function UDim2.new(xs, xo, ys, yo) return setmetatable({ X = UDim.new(xs, xo), Y = UDim.new(ys, yo) }, mt("UDim2")) end
function UDim2.fromOffset(x, y) return UDim2.new(0, x, 0, y) end
function UDim2.fromScale(x, y) return UDim2.new(x, 0, y, 0) end

local Color3 = {
    fromRGB = function(r, g, b) return setmetatable({ R = r / 255, G = g / 255, B = b / 255 }, mt("Color3")) end,
    new = function(r, g, b) return setmetatable({ R = r, G = g, B = b }, mt("Color3")) end,
}

local RaycastParams = { new = function() return {} end }
local Enum = setmetatable({}, { __index = function(t, enumName)
    local items = setmetatable({}, { __index = function(it, itemName)
        local tok = setmetatable({ Name = itemName, EnumType = enumName }, { __type = "EnumItem", __tostring = function() return "Enum." .. enumName .. "." .. itemName end })
        rawset(it, itemName, tok)
        return tok
    end })
    rawset(t, enumName, items)
    return items
end })

local Random = { new = function()
    return {
        NextNumber = function(_, a, b) local r = math.random() if a then return a + r * (b - a) end return r end,
        NextInteger = function(_, a, b) return math.random(a, b) end,
    }
end }

local function typeof(v)
    if type(v) == "table" then
        local m = getmetatable(v)
        if m and m.__type then return m.__type end
    end
    return realTypeof(v)
end

---------------- agendador (task) ----------------
local function report(err)
    table.insert(SIM.errors, tostring(err))
end
local task = {}
function task.spawn(f, ...)
    local co = type(f) == "thread" and f or coroutine.create(f)
    local ok, err = coroutine.resume(co, ...)
    if not ok then report(err .. "\n" .. debug.traceback(co)) end
    return co
end
function task.wait(t)
    local co = coroutine.running()
    local start = SIM.time
    table.insert(SIM.threads, { co = co, wake = SIM.time + (t or 0.03) })
    coroutine.yield()
    return SIM.time - start
end
function task.cancel(co)
    for i = #SIM.threads, 1, -1 do if SIM.threads[i].co == co then table.remove(SIM.threads, i) end end
    if coroutine.status(co) == "suspended" then coroutine.close(co) end
    SIM.cancelled = (SIM.cancelled or 0) + 1
end
function task.delay(t, f, ...)
    local args = table.pack(...)
    task.spawn(function() task.wait(t); f(table.unpack(args, 1, args.n)) end)
end

---------------- sinais ----------------
local function Signal()
    local s = { conns = {} }
    function s:Connect(fn)
        local c = { Function = fn, Connected = true }
        function c:Disconnect() self.Connected = false end
        table.insert(s.conns, c)
        return c
    end
    function s:Fire(...)
        for _, c in ipairs(s.conns) do
            if c.Connected then task.spawn(c.Function, ...) end
        end
    end
    return setmetatable(s, mt("RBXScriptSignal"))
end

---------------- Instance ----------------
local PARENTS = {
    Part = "BasePart", MeshPart = "BasePart", BasePart = "PVInstance", Model = "PVInstance", PVInstance = "Instance",
    Workspace = "Model", TextButton = "GuiButton", ImageButton = "GuiButton", GuiButton = "GuiObject",
    TextLabel = "GuiObject", TextBox = "GuiObject", Frame = "GuiObject", ScrollingFrame = "GuiObject", ImageLabel = "GuiObject",
    GuiObject = "GuiBase2d", ScreenGui = "LayerCollector", BillboardGui = "LayerCollector", LayerCollector = "GuiBase2d",
    GuiBase2d = "Instance", ModuleScript = "LuaSourceContainer", LuaSourceContainer = "Instance", Vector3Value = "ValueBase", IntValue = "ValueBase", NumberValue = "ValueBase", StringValue = "ValueBase", ValueBase = "Instance",
}
local EVENTS = {
    MouseButton1Click = true, MouseButton2Click = true, MouseButton1Down = true, MouseButton1Up = true, Activated = true,
    InputBegan = true, InputChanged = true, InputEnded = true, FocusLost = true, DescendantAdded = true, ChildAdded = true,
    DescendantRemoving = true, Heartbeat = true, Stepped = true, Idled = true, CharacterAdded = true, Completed = true, Changed = true, Died = true,
}
local DEFAULTS = { Visible = true, Enabled = true, Health = 100, MaxHealth = 100, WalkSpeed = 16, CanCollide = true,
    MaxActivationDistance = 10, HoldDuration = 0, ActionText = "", ObjectText = "", Text = "",
    AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = Vector2.new(100, 10), Transparency = 0 }

local Instance = {}
local INST = {}
local IMT = { __type = "Instance" }

local function isA(cls, want)
    local c = cls
    while c do
        if c == want then return true end
        c = PARENTS[c]
    end
    return want == "Instance"
end

local methods = {}
function methods:IsA(c) return isA(self.ClassName, c) end
function methods:GetChildren() local t = {} for _, c in ipairs(INST[self].children) do table.insert(t, c) end return t end
function methods:GetDescendants()
    local out = {}
    local function walk(o) for _, c in ipairs(INST[o].children) do table.insert(out, c); walk(c) end end
    walk(self)
    return out
end
function methods:FindFirstChild(name, rec)
    for _, c in ipairs(INST[self].children) do if c.Name == name then return c end end
    if rec then for _, c in ipairs(INST[self].children) do local r = c:FindFirstChild(name, true) if r then return r end end end
    return nil
end
function methods:FindFirstChildOfClass(cls)
    for _, c in ipairs(INST[self].children) do if c.ClassName == cls then return c end end
    return nil
end
function methods:FindFirstChildWhichIsA(cls, rec)
    for _, c in ipairs(INST[self].children) do if c:IsA(cls) then return c end end
    if rec then for _, c in ipairs(INST[self].children) do local r = c:FindFirstChildWhichIsA(cls, true) if r then return r end end end
    return nil
end
function methods:FindFirstAncestorOfClass(cls)
    local p = self.Parent
    while p do if p.ClassName == cls then return p end p = p.Parent end
    return nil
end
function methods:IsDescendantOf(anc)
    local p = self.Parent
    while p do if p == anc then return true end p = p.Parent end
    return false
end
function methods:Destroy()
    for _, c in ipairs(self:GetChildren()) do c:Destroy() end
    self.Parent = nil
    INST[self].destroyed = true
end
function methods:GetFullName()
    local parts, cur = {}, self
    while cur and cur.ClassName ~= "DataModel" do table.insert(parts, 1, cur.Name); cur = cur.Parent end
    return table.concat(parts, ".")
end
function methods:GetAttribute(k) return INST[self].attrs[k] end
function methods:SetAttribute(k, v) INST[self].attrs[k] = v end
function methods:GetAttributes() return INST[self].attrs end
function methods:GetPropertyChangedSignal(p)
    local d = INST[self]
    d.propSignals[p] = d.propSignals[p] or Signal()
    return d.propSignals[p]
end
function methods:WaitForChild(n) return self:FindFirstChild(n) end
function methods:IsFocused() return false end
function methods:GetPivot()
    local pp = self.PrimaryPart or self:FindFirstChild("HumanoidRootPart") or self:FindFirstChildWhichIsA("BasePart", true)
    return pp and pp.CFrame or CFrame.new(Vector3.zero)
end
function methods:EquipTool(tool) tool.Parent = self.Parent end
function methods:MoveTo(_) end
function methods:ChangeState(_) end
function methods:GetState() return Enum.HumanoidStateType.Running end
function methods:Activate() SIM.toolActivations = (SIM.toolActivations or 0) + 1 end
function methods:InputHoldBegin() end
function methods:InputHoldEnd() end
function methods:Play() local s = self s.Completed:Fire() end
function methods:Cancel() end

IMT.__index = function(o, k)
    local d = INST[o]
    local v = d.props[k]
    if v ~= nil then return v end
    if k == "Parent" then return nil end
    local m = methods[k] or d.extra[k]
    if m then return m end
    if EVENTS[k] then local s = Signal() d.props[k] = s return s end
    return DEFAULTS[k]
end
IMT.__newindex = function(o, k, v)
    local d = INST[o]
    if k == "Parent" then
        local old = d.props.Parent
        if old == v then return end
        -- Como no Roblox: Descendant* dispara para o objeto e para cada descendente dele.
        local subtree = { o }
        for _, x in ipairs(o:GetDescendants()) do table.insert(subtree, x) end
        if old then
            local ch = INST[old].children
            for i, c in ipairs(ch) do if c == o then table.remove(ch, i) break end end
            local anc = old
            while anc do
                local ad = INST[anc]
                if ad.props.DescendantRemoving then for _, x in ipairs(subtree) do ad.props.DescendantRemoving:Fire(x) end end
                anc = ad.props.Parent
            end
        end
        d.props.Parent = v
        if v then
            table.insert(INST[v].children, o)
            if INST[v].props.ChildAdded then INST[v].props.ChildAdded:Fire(o) end
            local anc = v
            while anc do
                local ad = INST[anc]
                if ad.props.DescendantAdded then for _, x in ipairs(subtree) do ad.props.DescendantAdded:Fire(x) end end
                anc = ad.props.Parent
            end
        end
        return
    end
    if k == "CFrame" and v then d.props.Position = v.Position end
    if k == "Position" and isA(o.ClassName, "BasePart") and typeof(v) == "Vector3" then d.props.CFrame = CFrame.new(v) end
    local old = d.props[k]
    d.props[k] = v
    if old ~= v and d.propSignals[k] then d.propSignals[k]:Fire() end
    if k == "Health" and o.ClassName == "Humanoid" and (old or 100) > 0 and v <= 0 and d.props.Died then d.props.Died:Fire() end
end

function Instance.new(cls, parent)
    local o = setmetatable({}, IMT)
    INST[o] = { props = { ClassName = cls, Name = cls }, children = {}, attrs = {}, extra = {}, propSignals = {} }
    if cls == "Tween" then INST[o].props.Completed = Signal() end
    if parent then o.Parent = parent end
    return o
end

---------------- servicos ----------------
local game = Instance.new("DataModel")
game.Name = "Game"
game.PlaceId = 99739404483021
local services = {}
local function service(name)
    if not services[name] then
        local s = Instance.new(name)
        s.Name = name
        s.Parent = game
        services[name] = s
    end
    return services[name]
end
INST[game].extra.GetService = function(_, name) return service(name) end
local workspace = service("Workspace")
workspace.CurrentCamera = Instance.new("Camera")
workspace.CurrentCamera.ViewportSize = Vector2.new(1280, 720)
service("RunService").Heartbeat = Signal()
service("RunService").Stepped = Signal()
local UIS = service("UserInputService")
local Players = service("Players")
local HttpService = service("HttpService")
local StarterGui = service("StarterGui")
INST[StarterGui].extra.SetCore = function() end
INST[service("GuiService")].extra.GetGuiInset = function() return Vector2.new(0, 0) end
INST[service("VirtualInputManager")].extra.SendMouseButtonEvent = function(_, x, y, b, down)
    table.insert(SIM.clicks, { x = x, y = y, down = down })
    if #SIM.clicks > 200 then table.remove(SIM.clicks, 1) end
    if down and SIM.onMouseDown then SIM.onMouseDown(x, y) end
end
INST[service("VirtualInputManager")].extra.SendMouseMoveEvent = function() end
INST[service("VirtualInputManager")].extra.SendKeyEvent = function(_, down, key) if SIM.onKey then SIM.onKey(down, key and key.Name) end end
INST[service("VirtualUser")].extra.CaptureController = function() end
INST[service("VirtualUser")].extra.ClickButton2 = function() end
INST[service("ContextActionService")].extra.GetAllBoundActionInfo = function() return {} end
INST[service("TweenService")].extra.Create = function() return Instance.new("Tween") end
INST[service("PathfindingService")].extra.CreatePath = function()
    local p = Instance.new("Path")
    INST[p].extra.ComputeAsync = function() end
    INST[p].extra.GetWaypoints = function() return {} end
    p.Status = Enum.PathStatus.NoPath
    return p
end

-- JSON minimo (para perfis)
local function jsonEncode(v)
    local t = type(v)
    if t == "nil" then return "null" end
    if t == "boolean" then return tostring(v) end
    if t == "number" then return string.format("%.14g", v) end
    if t == "string" then
        return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", string.byte(c)) end) .. '"'
    end
    if t == "table" then
        local n, count = #v, 0
        for _ in pairs(v) do count += 1 end
        if count == n then
            local parts = {}
            for i = 1, n do parts[i] = jsonEncode(v[i]) end
            return "[" .. table.concat(parts, ",") .. "]"
        end
        local parts = {}
        for k, x in pairs(v) do
            if type(k) ~= "string" then error("JSON: chave nao string") end
            table.insert(parts, jsonEncode(k) .. ":" .. jsonEncode(x))
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    error("JSON: tipo " .. t)
end
local function jsonDecode(str)
    local i = 1
    local function ws() i = string.find(str, "[^%s]", i) or #str + 1 end
    local value
    local function strv()
        i += 1
        local out = {}
        while true do
            local c = string.sub(str, i, i)
            if c == '"' then i += 1 break end
            if c == "\\" then
                local n = string.sub(str, i + 1, i + 1)
                if n == "u" then table.insert(out, string.char(tonumber(string.sub(str, i + 2, i + 5), 16))) i += 6
                else table.insert(out, n) i += 2 end
            else table.insert(out, c) i += 1 end
        end
        return table.concat(out)
    end
    function value()
        ws()
        local c = string.sub(str, i, i)
        if c == "{" then
            i += 1
            local o = {}
            ws()
            if string.sub(str, i, i) == "}" then i += 1 return o end
            while true do
                ws()
                local k = strv()
                ws(); i += 1
                o[k] = value()
                ws()
                local d = string.sub(str, i, i); i += 1
                if d == "}" then break end
            end
            return o
        elseif c == "[" then
            i += 1
            local a = {}
            ws()
            if string.sub(str, i, i) == "]" then i += 1 return a end
            while true do
                table.insert(a, value())
                ws()
                local d = string.sub(str, i, i); i += 1
                if d == "]" then break end
            end
            return a
        elseif c == '"' then return strv()
        elseif string.sub(str, i, i + 3) == "true" then i += 4 return true
        elseif string.sub(str, i, i + 4) == "false" then i += 5 return false
        elseif string.sub(str, i, i + 3) == "null" then i += 4 return nil
        else
            local num = string.match(str, "^-?[%d%.eE%+%-]+", i)
            i += #num
            return tonumber(num)
        end
    end
    return value()
end
INST[HttpService].extra.JSONEncode = function(_, v) return jsonEncode(v) end
INST[HttpService].extra.JSONDecode = function(_, s) return jsonDecode(s) end

-- sistema de arquivos em memoria (writefile etc. do executor)
local function writefile(p, c) SIM.files[p] = c end
local function readfile(p) return SIM.files[p] end
local function isfile(p) return SIM.files[p] ~= nil end
local folders = {}
local function makefolder(p) folders[p] = true end
local function isfolder(p) return folders[p] == true end
local function listfiles(dir)
    local out = {}
    for p in pairs(SIM.files) do
        if string.sub(p, 1, #dir + 1) == dir .. "/" then table.insert(out, p) end
    end
    return out
end
local function getconnections(sig)
    return sig and sig.conns or {}
end
local function fireproximityprompt(p)
    SIM.promptsFired = (SIM.promptsFired or 0) + 1
    if SIM.onPrompt then SIM.onPrompt(p) end
end
local genv = {}
local function getgenv() return genv end

local _G = genv
local realPrint = print
local print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
    table.insert(SIM.logs, table.concat(parts, " "))
end
local warn = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
    table.insert(SIM.warns, table.concat(parts, " "))
end

-- ModuleScripts do jogo simulado: require devolve a tabela guardada em extra.__module
local function require(m)
    local d = INST[m]
    if not d or d.props.ClassName ~= "ModuleScript" then error("require de algo que nao e ModuleScript") end
    return d.extra.__module
end
function methods:GetServerTimeNow() return 1000000 + SIM.time end
