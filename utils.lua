-- Kovak HUB v19 - utils
-- Base compartilhada: serviços, CFG, classes, helpers, mensagens.
--
-- VALORES DE JOGO NÃO CONFIRMADOS (nil/vazio = "não definido", nunca zero):
--   K.UPPERCUT_ANIMS, K.LETHAL_ANIMS, K.DASH_ANIM, K.REMOTE_ARGS.Q/M1,
--   K.KEYS.Counter, K.KEYS.Awakening, K.SECRET_CFRAME, K.DISCORD_INVITE,
--   K.ULT_READY_FN, K.AWAKENING_READY_FN, K.SEQ.*  (use K.reportUnset())

local previous = shared.Kovak
if type(previous) == "table" and type(previous.destroyAll) == "function" then
    pcall(previous.destroyAll)
end

local K = {}
K.VERSION = "v19"
K.BASE_URL = shared.KovakBaseUrl or "https://raw.githubusercontent.com/ShadowTheTrueAura/kovak-hub/main/"
K.mods = {}
K._conns = {}

local function svc(name)
    local ok, s = pcall(game.GetService, game, name)
    if ok then return s end
    return nil
end

K.Services = {
    Players = svc("Players"),
    RunService = svc("RunService"),
    Workspace = svc("Workspace"),
    UserInputService = svc("UserInputService"),
    Lighting = svc("Lighting"),
    TweenService = svc("TweenService"),
    VirtualUser = svc("VirtualUser"),
    VirtualInputManager = svc("VirtualInputManager"),
    StarterGui = svc("StarterGui"),
    TeleportService = svc("TeleportService"),
    GuiService = svc("GuiService"),
    CoreGui = svc("CoreGui"),
    ReplicatedStorage = svc("ReplicatedStorage"),
    HttpService = svc("HttpService"),
    SoundService = svc("SoundService"),
    ContentProvider = svc("ContentProvider"),
    Debris = svc("Debris"),
    TextChatService = svc("TextChatService"),
}

local Players = K.Services.Players
local RS = K.Services.RunService
local WS = K.Services.Workspace
local UIS = K.Services.UserInputService
local VIM = K.Services.VirtualInputManager
local RepStorage = K.Services.ReplicatedStorage
local LP = Players.LocalPlayer
K.LP = LP

-- ===================== Classes =====================

K.ClassOrder = {FREE = 1, PREMIUM = 2, VIP = 3, ADMIN = 4, EXECUTOR = 5}
K.ClassColors = {
    FREE = Color3.fromRGB(120, 120, 140),
    PREMIUM = Color3.fromRGB(180, 100, 255),
    VIP = Color3.fromRGB(255, 200, 50),
    ADMIN = Color3.fromRGB(255, 80, 80),
    EXECUTOR = Color3.fromRGB(0, 255, 200),
}
K.KEY_CLASS = nil
K.SIMULATED_CLASS = nil
K.CLASS_KEYS = {
    ["Luffy777"] = "EXECUTOR",
    ["Luffy123"] = "ADMIN",
    ["KovakHUBpremium1979"] = "PREMIUM",
    ["ElHero"] = "FREE",
}
K.KEY_FILE = "KovakHUB_Key.txt"
K.SIMULATE_FILE = "KovakHUB_Simulate.txt"
K.CONFIG_FILE = "KovakHUB_Config.json"
K.DETECTED_TIERS = {}

function K.canUse(required)
    return (K.ClassOrder[K.KEY_CLASS] or 0) >= (K.ClassOrder[required] or 99)
end

function K.getUIClass()
    return K.SIMULATED_CLASS or K.KEY_CLASS
end

function K.canUseUI(required)
    return (K.ClassOrder[K.getUIClass()] or 0) >= (K.ClassOrder[required] or 99)
end

-- ===================== Constantes de jogo (ver cabeçalho) =====================

K.UPPERCUT_ANIMS = {}   -- NÃO DEFINIDO: mapa {["<animId>"] = true}
K.LETHAL_ANIMS = {}     -- NÃO DEFINIDO
K.DASH_ANIM = nil       -- NÃO DEFINIDO
K.REMOTE_ARGS = {Q = nil, M1 = nil} -- NÃO DEFINIDO: tabela de args ou function(dir) -> tabela
K.DISCORD_INVITE = nil  -- NÃO DEFINIDO
K.SECRET_CFRAME = nil   -- NÃO DEFINIDO
K.ULT_READY_FN = nil    -- NÃO DEFINIDO: function() -> boolean
K.AWAKENING_READY_FN = nil
K.SEQ = {}              -- sequências de input: ver runSequence (Downslam, AerialUppercut)

-- Teclas: PADRÃO ASSUMIDO para TSB, confirmar no jogo. nil = não definido.
K.KEYS = {
    Block = Enum.KeyCode.F,
    Dash = Enum.KeyCode.Q,
    Ult = Enum.KeyCode.G,
    Skill1 = Enum.KeyCode.One,
    Skill2 = Enum.KeyCode.Two,
    Skill3 = Enum.KeyCode.Three,
    Skill4 = Enum.KeyCode.Four,
    Counter = nil,
    Awakening = nil,
}

-- ===================== CFG =====================

K.CFG = {
    -- Movimento
    Speed = 16, SpeedOn = false,
    JumpPower = 50, JumpOn = false,
    Gravity = 196.2, GravityOn = false,
    HipHeight = 0, HipOn = false,
    Fly = false, FlySpeed = 60,
    Noclip = false, Fullbright = false, InfJump = false,
    AutoJump = false, BunnyHop = false, AcrobaticJump = false,
    FPSBoost = false, Antilag = false, AFKSafeZone = false,
    AntiAFK = false, ClickTP = false, FOVOn = false, FOV = 70, AntiFling = false,
    ESP = false, ESPRange = 500,
    -- Combate
    KillAura = false, AuraRange = 12,
    AutoKill = false, Aimbot = false, AimRange = 80, AimFOV = 90, AimSmooth = 4, AimRequireHold = true,
    AutoParry = false, ParryRange = 14, ParryDelay = 0.05,
    AutoBlock = false, BlockHold = 0.45,
    AutoCounter = false, AutoEvade = false, AutoDodge = false, AntiCounter = false, AntiCounterHold = 0.8,
    Instinct = false, InstinctRange = 60,
    AutoCombo = false, ComboRange = 10, ComboGap = 0.22, ComboPause = 0.7,
    Hitbox = false, HitboxSize = 12, HitboxRange = 40, HitboxTransparency = 0.7,
    Desync = false, DesyncLag = 0.15,
    UnderEnemy = false, UnderEnemyDepth = 6, UnderEnemyRange = 60,
    Underground = false, UndergroundDepth = 20,
    AutoFarm = false, FarmRange = 500, FarmDistance = 4,
    DashTP = false, DashTPRange = 120, DashTPMin = 25,
    AutoUlt = false, AutoUltRange = 30,
    AutoAwakening = false,
    InstantDownslam = false, AerialUppercut = false,
    M1Punish = false, PunishHits = 3,
    M1Hold = false, AutoRotation = false,
    AutoSkill = false, SkillGap = 0.5,
    -- Troll
    FlingPower = 50000, OrbitRadius = 8, OrbitSpeed = 3,
    -- Techs (UNCALIBRATED: ajuste na prática)
    OreoStart = 0.1, OreoWait = 0.15, KingDelay = 0.12, SupaDelay = 0.12,
    TechDelayMul = 1, LoopDashCount = 5, LoopDashDelay = 0.25,
    MicroDashDelay = 0.06, BackdashDelay = 0.2,
    -- Executor
    SukunaM1 = true, SukunaVFX = true,
    WalkId = "rbxassetid://656117400",
    FlyId = "rbxassetid://616006778",
    IdleId = "rbxassetid://616006778",
}

-- ===================== Debug / log / notify =====================

local debugOn = false
local logBuffer = {}

function K.log(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
    local line = table.concat(parts, " ")
    table.insert(logBuffer, line)
    if #logBuffer > 200 then table.remove(logBuffer, 1) end
    print("[Kovak] " .. line)
end

function K.debugPrint(...)
    if debugOn then K.log("[dbg]", ...) end
end

function K.setDebug(on)
    debugOn = on and true or false
end

function K.notify(title, text, duration)
    duration = duration or 4
    if K.WindUI then
        local ok = pcall(function()
            K.WindUI:Notify({Title = tostring(title), Content = tostring(text), Duration = duration})
        end)
        if ok then return end
    end
    local ok = pcall(function()
        K.Services.StarterGui:SetCore("SendNotification", {
            Title = tostring(title), Text = tostring(text), Duration = duration,
        })
    end)
    if not ok then K.log(title, text) end
end

-- ===================== Matemática =====================

function K.clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

function K.round(v, dec)
    local m = 10 ^ (dec or 0)
    return math.floor(v * m + 0.5) / m
end

function K.lerp(a, b, t)
    return a + (b - a) * t
end

function K.lerpVec(a, b, t)
    return a:Lerp(b, t)
end

function K.distance(a, b)
    return (a - b).Magnitude
end

function K.normalizeSafe(v)
    if v.Magnitude < 1e-6 then return Vector3.zero end
    return v.Unit
end

local fpsValue = 60
local fpsConn = RS.Heartbeat:Connect(function(dt)
    if dt > 0 then fpsValue = fpsValue + ((1 / dt) - fpsValue) * 0.1 end
end)
table.insert(K._conns, fpsConn)

function K.getFPS()
    return fpsValue
end

function K.getPing()
    local ok, v = pcall(function()
        return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    if ok and type(v) == "number" then return v end
    return 0
end

-- Ângulo em graus entre dois vetores
function K.angleBetween(a, b)
    if a.Magnitude < 1e-6 or b.Magnitude < 1e-6 then return 0 end
    return math.deg(math.acos(K.clamp(a.Unit:Dot(b.Unit), -1, 1)))
end

-- Eixos: Y para cima, forward = -Z (convenção Roblox). yaw/pitch em graus.
function K.vectorFromAngle(yawDeg, pitchDeg)
    local y, p = math.rad(yawDeg), math.rad(pitchDeg)
    return Vector3.new(math.sin(y) * math.cos(p), math.sin(p), -math.cos(y) * math.cos(p))
end

function K.randomVector(mag)
    local v = Vector3.new(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1)
    return K.normalizeSafe(v) * (mag or 1)
end

function K.rotateVector(v, axis, deg)
    return CFrame.fromAxisAngle(K.normalizeSafe(axis), math.rad(deg)):VectorToWorldSpace(v)
end

function K.vectorToCFrame(pos, look)
    if look.Magnitude < 1e-6 then return CFrame.new(pos) end
    return CFrame.lookAt(pos, pos + look)
end

function K.cframeToVector(cf)
    return cf.Position, cf.LookVector
end

function K.lookAt(from, to)
    if (to - from).Magnitude < 1e-4 then return CFrame.new(from) end
    return CFrame.lookAt(from, to)
end

function K.noise(x, y, z)
    return math.noise(x or 0, y or 0, z or 0)
end

-- Retorna valor suavizado em [0,1]
function K.smoothNoise(t, freq)
    return (math.noise(t * (freq or 1), 0, 0) + 1) / 2
end

-- ===================== Personagem / inimigos =====================

function K.getRoot(char)
    char = char or LP.Character
    return char and char:FindFirstChild("HumanoidRootPart") or nil
end

function K.getHRP(plr)
    plr = plr or LP
    return K.getRoot(plr.Character)
end

function K.getHum(char)
    char = char or LP.Character
    return char and char:FindFirstChildOfClass("Humanoid") or nil
end

function K.isAlive(char)
    local hum = K.getHum(char)
    return hum ~= nil and hum.Health > 0 and K.getRoot(char) ~= nil
end

local function enemyInfo(plr, origin)
    local char = plr.Character
    if not K.isAlive(char) then return nil end
    local root = K.getRoot(char)
    local pos = root.Position
    if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then return nil end
    return {
        player = plr, char = char, root = root, hum = K.getHum(char),
        dist = (pos - origin).Magnitude,
    }
end

function K.getEnemiesInRange(range, origin)
    local myRoot = K.getRoot()
    if not myRoot then return {} end
    origin = origin or myRoot.Position
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local info = enemyInfo(plr, origin)
            if info and info.dist <= (range or math.huge) then table.insert(list, info) end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

function K.closestEnemy(range)
    return K.getEnemiesInRange(range)[1]
end

function K.getLowestHpEnemy(range)
    local best
    for _, e in ipairs(K.getEnemiesInRange(range)) do
        if not best or e.hum.Health < best.hum.Health then best = e end
    end
    return best
end

function K.getHighestHpEnemy(range)
    local best
    for _, e in ipairs(K.getEnemiesInRange(range)) do
        if not best or e.hum.Health > best.hum.Health then best = e end
    end
    return best
end

function K.getFarthestEnemy(range)
    local list = K.getEnemiesInRange(range)
    return list[#list]
end

-- minDot: cosseno mínimo entre o forward do jogador e a direção ao alvo
function K.getEnemiesInDirection(range, minDot)
    local myRoot = K.getRoot()
    if not myRoot then return {} end
    local out = {}
    for _, e in ipairs(K.getEnemiesInRange(range)) do
        local dir = K.normalizeSafe(e.root.Position - myRoot.Position)
        if dir:Dot(myRoot.CFrame.LookVector) >= (minDot or 0.5) then table.insert(out, e) end
    end
    return out
end

-- ===================== Input =====================

K.suppressM1Until = 0

local DIR_KEYS = {
    fwd = Enum.KeyCode.W, back = Enum.KeyCode.S,
    left = Enum.KeyCode.A, right = Enum.KeyCode.D,
}

function K.keyDown(kc)
    if not kc then return end
    pcall(VIM.SendKeyEvent, VIM, true, kc, false, game)
end

function K.keyUp(kc)
    if not kc then return end
    pcall(VIM.SendKeyEvent, VIM, false, kc, false, game)
end

function K.key(kc, hold)
    if not kc then return end
    K.keyDown(kc)
    if hold and hold > 0 then task.wait(hold) end
    K.keyUp(kc)
end

local function screenCenter()
    local cam = WS.CurrentCamera
    if cam then return cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2 end
    return 400, 300
end

function K.m1()
    if tick() < K.suppressM1Until then return end
    local x, y = screenCenter()
    pcall(VIM.SendMouseButtonEvent, VIM, x, y, 0, true, game, 0)
    pcall(VIM.SendMouseButtonEvent, VIM, x, y, 0, false, game, 0)
    local args = K.REMOTE_ARGS.M1
    if args then
        local r = K.getDashRemote()
        if r then
            pcall(function()
                local a = type(args) == "function" and args() or args
                r:FireServer(table.unpack(a))
            end)
        end
    end
end

local m1Held = false
function K.holdM1(on)
    local x, y = screenCenter()
    if on and not m1Held then
        m1Held = true
        pcall(VIM.SendMouseButtonEvent, VIM, x, y, 0, true, game, 0)
    elseif not on and m1Held then
        m1Held = false
        pcall(VIM.SendMouseButtonEvent, VIM, x, y, 0, false, game, 0)
    end
end

function K.dash(dir)
    K.fireQ(dir or "fwd")
end

function K.jump()
    local hum = K.getHum()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end

function K.techWait(t)
    task.wait((t or 0) * (K.CFG.TechDelayMul or 1))
end

-- Executa uma sequência de passos. Formatos de passo:
--   {"m1"} {"holdM1", true|false} {"dash","fwd|back|left|right"} {"q"} {"jump"}
--   {"key","KeyName",holdSeconds} {"wait", segundos | "ChaveDoCFG"}
-- Retorna false se cancelada via K.seqCancel = true.
K.seqCancel = false
function K.runSequence(seq)
    K.seqCancel = false
    for _, step in ipairs(seq) do
        if K.seqCancel then K.holdM1(false) return false end
        local op = step[1]
        if op == "m1" then
            K.m1()
        elseif op == "holdM1" then
            K.holdM1(step[2] and true or false)
        elseif op == "dash" then
            K.dash(step[2])
        elseif op == "q" then
            K.fireQ()
        elseif op == "jump" then
            K.jump()
        elseif op == "key" then
            local kc = Enum.KeyCode[step[2]]
            if kc then K.key(kc, step[3]) end
        elseif op == "wait" then
            local t = step[2]
            if type(t) == "string" then t = K.CFG[t] end
            K.techWait(tonumber(t) or 0)
        end
    end
    return true
end

-- ===================== Dash remote =====================

function K.getDashRemote()
    local char = LP.Character
    local r = char and char:FindFirstChild("Communicate")
    if r and r:IsA("RemoteEvent") then return r end
    r = RepStorage:FindFirstChild("Communicate", true)
    if r and r:IsA("RemoteEvent") then return r end
    return nil
end

-- RemoteEvent só se K.REMOTE_ARGS.Q estiver definido; teclado sempre.
function K.fireQ(dir)
    dir = dir or "fwd"
    local dk = DIR_KEYS[dir]
    if dk then K.keyDown(dk) end
    local args = K.REMOTE_ARGS.Q
    if args then
        local r = K.getDashRemote()
        if r then
            pcall(function()
                local a = type(args) == "function" and args(dir) or args
                r:FireServer(table.unpack(a))
            end)
        end
    end
    K.key(K.KEYS.Dash)
    if dk then task.delay(0.06, function() K.keyUp(dk) end) end
end

-- ===================== Hooks de animação =====================

function K.animIdOf(track)
    local ok, id = pcall(function() return track.Animation.AnimationId end)
    if not ok or type(id) ~= "string" then return nil end
    return id:match("%d+")
end

local animConn
function K.hookAnimations(char)
    if animConn then animConn:Disconnect() animConn = nil end
    char = char or LP.Character
    if not char then return end
    task.spawn(function()
        local hum = char:WaitForChild("Humanoid", 10)
        if not hum then return end
        local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 10)
        if not animator then return end
        animConn = animator.AnimationPlayed:Connect(function(track)
            local id = K.animIdOf(track)
            if not id then return end
            if K.UPPERCUT_ANIMS[id] then
                K.didUppercut = tick()
                K.fire("UPPERCUT", id)
            end
            if K.LETHAL_ANIMS[id] then K.fire("LETHAL", id) end
            if K.DASH_ANIM and id == tostring(K.DASH_ANIM) then K.fire("DASH", id) end
        end)
    end)
end

function K.initAnimHook()
    table.insert(K._conns, LP.CharacterAdded:Connect(function(c) K.hookAnimations(c) end))
    if LP.Character then K.hookAnimations(LP.Character) end
end

-- ===================== Config / waypoints =====================

K.Waypoints = {}

function K.saveConfig()
    local data = {Settings = {}, Waypoints = K.Waypoints}
    for k, v in pairs(K.CFG) do
        -- só números/strings persistem; toggles sempre iniciam desligados
        if type(v) == "number" or type(v) == "string" then data.Settings[k] = v end
    end
    local ok, json = pcall(function() return K.Services.HttpService:JSONEncode(data) end)
    if not ok then return false end
    return (pcall(writefile, K.CONFIG_FILE, json))
end

function K.loadConfig()
    local okF, exists = pcall(isfile, K.CONFIG_FILE)
    if not okF or not exists then return false end
    local okR, raw = pcall(readfile, K.CONFIG_FILE)
    if not okR then return false end
    local okD, data = pcall(function() return K.Services.HttpService:JSONDecode(raw) end)
    if not okD or type(data) ~= "table" then return false end
    for k, v in pairs(data.Settings or {}) do
        if type(K.CFG[k]) == type(v) then K.CFG[k] = v end
    end
    if type(data.Waypoints) == "table" then K.Waypoints = data.Waypoints end
    return true
end

function K.saveWaypoint(name)
    local root = K.getRoot()
    if not root or type(name) ~= "string" or name == "" then return false end
    local p = root.Position
    K.Waypoints[name] = {x = p.X, y = p.Y, z = p.Z}
    K.saveConfig()
    return true
end

function K.teleportWaypoint(name)
    local w = K.Waypoints[name]
    if not w then return false end
    K.safeTeleport(CFrame.new(w.x, w.y, w.z))
    return true
end

function K.listWaypoints()
    local names = {}
    for n in pairs(K.Waypoints) do table.insert(names, n) end
    table.sort(names)
    return names
end

function K.deleteWaypoint(name)
    if K.Waypoints[name] == nil then return false end
    K.Waypoints[name] = nil
    K.saveConfig()
    return true
end

-- ===================== Void (FallenPartsDestroyHeight) =====================

local voidRefs = 0
local voidOriginal = nil

local function setVoidHeight(v)
    local ok = pcall(function() WS.FallenPartsDestroyHeight = v end)
    if not ok and sethiddenproperty then
        pcall(sethiddenproperty, WS, "FallenPartsDestroyHeight", v)
    end
end

function K.disableVoid()
    if voidRefs == 0 then
        local ok, cur = pcall(function() return WS.FallenPartsDestroyHeight end)
        voidOriginal = ok and cur or nil
    end
    voidRefs = voidRefs + 1
    setVoidHeight(-1e9)
end

function K.enableVoid()
    voidRefs = math.max(0, voidRefs - 1)
    if voidRefs == 0 and voidOriginal ~= nil then
        setVoidHeight(voidOriginal)
        voidOriginal = nil
    end
end

function K.safeTeleport(target)
    local root = K.getRoot()
    if not root then return false end
    local cf = target
    if typeof(target) == "Vector3" then cf = CFrame.new(target) end
    if typeof(cf) ~= "CFrame" then return false end
    K.disableVoid()
    root.CFrame = cf
    root.AssemblyLinearVelocity = Vector3.zero
    task.delay(0.3, K.enableVoid)
    return true
end

function K.waitForCharacter(timeout)
    local t0 = tick()
    while tick() - t0 < (timeout or 10) do
        local c = LP.Character
        if c and c:FindFirstChild("HumanoidRootPart") and c:FindFirstChildOfClass("Humanoid") then return c end
        task.wait(0.1)
    end
    return nil
end

-- ===================== Mensagens =====================
-- Limitações (conhecidas):
--  * Roblox vai restringir leitura de chat de outros jogadores em 2027
--    (PlatformIntegratedChat); o canal de chat legado pode parar de funcionar.
--  * Se todos os canais de escuta falharem, DETECTED_TIERS fica vazio e o troll
--    trata todos como FREE.
--  * Depende do jogo retransmitir o FireServer via RemoteEvent ou do chat legado.
--  * O TIER é autodeclarado pelo remetente: qualquer cliente pode forjar a mensagem.

local handlers = {}
local lastSeen = {}
local listening = false
local hookedRemotes = {}

function K.on(kind, fn)
    handlers[kind] = handlers[kind] or {}
    table.insert(handlers[kind], fn)
end

function K.off(kind, fn)
    local list = handlers[kind]
    if not list then return end
    for i = #list, 1, -1 do
        if list[i] == fn then table.remove(list, i) end
    end
end

function K.fire(kind, ...)
    local list = handlers[kind]
    if not list then return end
    for _, fn in ipairs({table.unpack(list)}) do
        local ok, err = pcall(fn, ...)
        if not ok then K.debugPrint("handler", kind, err) end
    end
end

-- payload = "TIPO:DADOS"
function K.broadcastMessage(payload)
    local msg = "KOVAK_V19:" .. payload .. ":" .. LP.Name
    local remote = K.getDashRemote()
    if remote then pcall(remote.FireServer, remote, msg) end
    pcall(function()
        local ev = RepStorage:FindFirstChild("DefaultChatSystemChatEvents")
        local say = ev and ev:FindFirstChild("SayMessageRequest")
        if say then say:FireServer("/e " .. msg, "All") end
    end)
end

function K.broadcastTier()
    if not K.KEY_CLASS then return end
    K.broadcastMessage("TIER:" .. K.KEY_CLASS)
end

function K.parseMessage(msg)
    if type(msg) ~= "string" then return end
    msg = msg:gsub("^/e%s+", "")
    local kind, data, sender = msg:match("^KOVAK_V1[89]:(%w+):(.+):([%w_]+)$")
    if not kind or sender == LP.Name then return end
    local now = tick()
    if lastSeen[msg] and now - lastSeen[msg] < 0.1 then return end -- mesmo msg por vários canais
    lastSeen[msg] = now
    if kind == "TIER" then
        if K.ClassOrder[data] then K.DETECTED_TIERS[sender] = data end
    elseif kind == "SUKUNA" then
        K.fire("SUKUNA", sender, data)
    end
end

local function parseArgs(...)
    for _, a in ipairs({...}) do
        if type(a) == "string" then K.parseMessage(a) end
    end
end

local function hookRemote(r)
    if hookedRemotes[r] or not r:IsA("RemoteEvent") then return end
    hookedRemotes[r] = true
    local ok, conn = pcall(function() return r.OnClientEvent:Connect(parseArgs) end)
    if ok then table.insert(K._conns, conn) end
end

local function hookChatted(plr)
    local ok, conn = pcall(function()
        return plr.Chatted:Connect(function(m) K.parseMessage(m) end)
    end)
    if ok then table.insert(K._conns, conn) end
end

function K.startMessageListener()
    if listening then return end
    listening = true
    -- 1) remote "Communicate" do personagem (recria a cada respawn)
    local function hookDash()
        local r = K.getDashRemote()
        if r then hookRemote(r) end
    end
    hookDash()
    table.insert(K._conns, LP.CharacterAdded:Connect(function()
        task.wait(1)
        hookDash()
    end))
    -- 2) todos os RemoteEvent do ReplicatedStorage
    local n = 0
    for _, d in ipairs(RepStorage:GetDescendants()) do
        n = n + 1
        if n > 400 then break end
        if d:IsA("RemoteEvent") then hookRemote(d) end
    end
    table.insert(K._conns, RepStorage.DescendantAdded:Connect(function(d)
        if d:IsA("RemoteEvent") then hookRemote(d) end
    end))
    -- 3) chat legado
    for _, plr in ipairs(Players:GetPlayers()) do hookChatted(plr) end
    table.insert(K._conns, Players.PlayerAdded:Connect(function(plr)
        hookChatted(plr)
        task.delay(3, K.broadcastTier) -- apresenta a classe ao novo jogador
    end))
    -- 4) TextChatService
    pcall(function()
        local tcs = K.Services.TextChatService
        table.insert(K._conns, tcs.MessageReceived:Connect(function(m)
            K.parseMessage(m.Text)
        end))
    end)
end

local tierBroadcastOn = false
function K.startTierBroadcast()
    if tierBroadcastOn then return end
    tierBroadcastOn = true
    task.spawn(function()
        while tierBroadcastOn do
            K.broadcastTier()
            task.wait(10)
        end
    end)
end

-- ===================== Cooldowns =====================

local cooldowns = {}

function K.addCooldown(name, seconds)
    cooldowns[name] = tick() + seconds
end

-- true se PRONTO (fora de cooldown)
function K.checkCooldown(name)
    return tick() >= (cooldowns[name] or 0)
end

function K.removeCooldown(name)
    cooldowns[name] = nil
end

function K.getCooldownRemaining(name)
    return math.max(0, (cooldowns[name] or 0) - tick())
end

-- ===================== Prioridade de alvo =====================

local priorities = {}

function K.setPriority(plr, level)
    priorities[plr.Name] = level
end

function K.getPriority(plr)
    return priorities[plr.Name] or 0
end

function K.getPriorityTarget(range)
    local best
    for _, e in ipairs(K.getEnemiesInRange(range)) do
        if not best or K.getPriority(e.player) > K.getPriority(best.player) then best = e end
    end
    return best
end

-- ===================== Predição / raycast =====================

function K.predictPosition(root, t)
    return root.Position + root.AssemblyLinearVelocity * (t or 0)
end

function K.raycastFromCamera(dist, ignore)
    local cam = WS.CurrentCamera
    if not cam then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignore or {LP.Character}
    return WS:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * (dist or 500), params)
end

function K.raycastToTarget(from, to, ignore)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignore or {LP.Character}
    return WS:Raycast(from, to - from, params)
end

-- ===================== Som / partículas / highlight =====================

function K.playSound(id, parent, volume)
    local s = Instance.new("Sound")
    s.SoundId = tostring(id):find("rbxassetid") and tostring(id) or ("rbxassetid://" .. tostring(id))
    s.Volume = volume or 1
    s.Parent = parent or K.Services.SoundService
    s:Play()
    K.Services.Debris:AddItem(s, 10)
    return s
end

function K.createParticle(parent, props)
    local p = Instance.new("ParticleEmitter")
    for k, v in pairs(props or {}) do pcall(function() p[k] = v end) end
    p.Parent = parent
    return p
end

function K.removeParticle(p)
    if p and p.Parent then p:Destroy() end
end

local highlights = setmetatable({}, {__mode = "k"})

function K.createHighlight(char, fill, outline)
    if not char then return nil end
    local h = highlights[char]
    if not h or not h.Parent then
        h = Instance.new("Highlight")
        h.Name = "KovakHighlight"
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Adornee = char
        h.Parent = char
        highlights[char] = h
    end
    h.FillColor = fill or Color3.new(1, 1, 1)
    h.OutlineColor = outline or fill or Color3.new(1, 1, 1)
    return h
end

function K.removeHighlight(char)
    local h = highlights[char]
    if h then h:Destroy() end
    highlights[char] = nil
end

-- ===================== Helpers de UI (Instance pura) =====================

local function applyProps(inst, props)
    for k, v in pairs(props or {}) do pcall(function() inst[k] = v end) end
end

function K.createFrame(parent, props)
    local f = Instance.new("Frame")
    f.BorderSizePixel = 0
    applyProps(f, props)
    f.Parent = parent
    return f
end

function K.createLabel(parent, props)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.Gotham
    l.TextSize = 14
    l.TextColor3 = Color3.new(1, 1, 1)
    applyProps(l, props)
    l.Parent = parent
    return l
end

function K.createButton(parent, props)
    local b = Instance.new("TextButton")
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.TextColor3 = Color3.new(1, 1, 1)
    b.AutoButtonColor = true
    applyProps(b, props)
    b.Parent = parent
    return b
end

function K.createImage(parent, props)
    local i = Instance.new("ImageLabel")
    i.BackgroundTransparency = 1
    applyProps(i, props)
    i.Parent = parent
    return i
end

function K.getGuiParent()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    local okC = pcall(function() return K.Services.CoreGui.Name end)
    if okC then return K.Services.CoreGui end
    return LP:WaitForChild("PlayerGui")
end

function K.copyText(text)
    local fn = setclipboard or toclipboard
    if not fn then return false end
    return (pcall(fn, text))
end

-- ===================== Contadores / fila =====================

local counters = {}
local queues = {}

function K.incrementCounter(name, by)
    counters[name] = (counters[name] or 0) + (by or 1)
    return counters[name]
end

function K.getCounter(name)
    return counters[name] or 0
end

function K.resetCounter(name)
    counters[name] = 0
end

function K.enqueue(name, item)
    queues[name] = queues[name] or {}
    table.insert(queues[name], item)
end

function K.dequeue(name)
    local q = queues[name]
    if not q or #q == 0 then return nil end
    return table.remove(q, 1)
end

function K.queueSize(name)
    return queues[name] and #queues[name] or 0
end

-- ===================== Chave de classe =====================

function K.setKey(key)
    if type(key) ~= "string" then return nil end
    key = key:gsub("^%s+", ""):gsub("%s+$", "")
    local class = K.CLASS_KEYS[key]
    if not class then return nil end
    K.KEY_CLASS = class
    pcall(writefile, K.KEY_FILE, key)
    return class
end

function K.loadKey()
    local okF, exists = pcall(isfile, K.KEY_FILE)
    if okF and exists then
        local okR, raw = pcall(readfile, K.KEY_FILE)
        if okR and type(raw) == "string" then
            raw = raw:gsub("^%s+", ""):gsub("%s+$", "")
            K.KEY_CLASS = K.CLASS_KEYS[raw]
        end
    end
    -- simulação só vale para EXECUTOR real e só afeta a UI
    if K.KEY_CLASS == "EXECUTOR" then
        local okS, ex = pcall(isfile, K.SIMULATE_FILE)
        if okS and ex then
            local okR, raw = pcall(readfile, K.SIMULATE_FILE)
            raw = okR and type(raw) == "string" and raw:gsub("%s+", "") or ""
            if K.ClassOrder[raw] and raw ~= "EXECUTOR" then K.SIMULATED_CLASS = raw end
        end
    end
end

-- ===================== Relatório e limpeza =====================

function K.reportUnset()
    local missing = {}
    local function need(cond, name) if not cond then table.insert(missing, name) end end
    need(next(K.UPPERCUT_ANIMS) ~= nil, "UPPERCUT_ANIMS")
    need(next(K.LETHAL_ANIMS) ~= nil, "LETHAL_ANIMS")
    need(K.DASH_ANIM ~= nil, "DASH_ANIM")
    need(K.REMOTE_ARGS.Q ~= nil, "REMOTE_ARGS.Q (dash só por teclado)")
    need(K.REMOTE_ARGS.M1 ~= nil, "REMOTE_ARGS.M1 (M1 só por mouse virtual)")
    need(K.KEYS.Counter ~= nil, "KEYS.Counter (AutoCounter)")
    need(K.KEYS.Awakening ~= nil, "KEYS.Awakening (AutoAwakening)")
    need(K.ULT_READY_FN ~= nil, "ULT_READY_FN (AutoUlt)")
    need(K.AWAKENING_READY_FN ~= nil, "AWAKENING_READY_FN (AutoAwakening)")
    need(K.SEQ.Downslam ~= nil, "SEQ.Downslam (InstantDownslam)")
    need(K.SEQ.AerialUppercut ~= nil, "SEQ.AerialUppercut (AerialUppercut)")
    need(K.SECRET_CFRAME ~= nil, "SECRET_CFRAME (tpSecret)")
    need(K.DISCORD_INVITE ~= nil, "DISCORD_INVITE")
    local techs = K.mods.techs
    if techs and techs.listUnsetTechs then
        for _, n in ipairs(techs.listUnsetTechs()) do table.insert(missing, "TECH_SEQ." .. n) end
    end
    K.log("Não definidos (" .. #missing .. "): " .. table.concat(missing, ", "))
    return missing
end

function K.destroyAll()
    for _, mod in pairs(K.mods) do
        if type(mod) == "table" and type(mod.stopAll) == "function" then pcall(mod.stopAll) end
    end
    if K.UI and K.UI.destroy then pcall(K.UI.destroy) end
    tierBroadcastOn = false
    for _, c in ipairs(K._conns) do pcall(function() c:Disconnect() end) end
    K._conns = {}
    K.holdM1(false)
end

-- ===================== Init =====================
-- Ordem: carregar chave/config, hooks, listener PRIMEIRO, broadcast DEPOIS.

if not UIS.KeyboardEnabled then
    -- Mobile: as teclas (block, dash, skills) e o M1 são enviados por VirtualInputManager,
    -- que muitos executores mobile ignoram. Não há como confirmar sem testar no jogo.
    K.log("Teclado não detectado (mobile?): input virtual pode não chegar ao jogo.")
end

K.loadKey()
K.loadConfig()
K.initAnimHook()
K.startMessageListener()
K.startTierBroadcast()
shared.Kovak = K
return K
