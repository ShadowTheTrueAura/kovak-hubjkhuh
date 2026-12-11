-- Kovak HUB v19 - combat
-- Cada feature: S.startX / S.stopX. Detecção de ataques inimigos por nome de
-- animação (punch/m1/attack/ultimate/counter) ou ID em UPPERCUT_ANIMS/LETHAL_ANIMS.
-- Tempos e distâncias padrão são UNCALIBRATED.

local K = shared.Kovak
local S = {}
K.mods.combat = S

local RS = K.Services.RunService
local UIS = K.Services.UserInputService
local WS = K.Services.Workspace
local CFG = K.CFG
local LP = K.LP

local ATTACK_WORDS = {"punch", "m1", "attack", "ultimate", "counter"}

local warned = {}
local function warnOnce(key, msg)
    if warned[key] then return end
    warned[key] = true
    K.notify("Kovak", msg, 6)
end

function S.isAttackTrack(track)
    if not track then return false end
    local names = {}
    pcall(function() table.insert(names, tostring(track.Name):lower()) end)
    pcall(function() table.insert(names, tostring(track.Animation.Name):lower()) end)
    for _, nm in ipairs(names) do
        for _, w in ipairs(ATTACK_WORDS) do
            if nm:find(w, 1, true) then return true end
        end
    end
    local id = K.animIdOf(track)
    if id and (K.UPPERCUT_ANIMS[id] or K.LETHAL_ANIMS[id]) then return true end
    return false
end

-- ===================== Observador de ataques inimigos =====================

local attackCbs = {}
local attackCbCount = 0
local watchEntries = {}
local playerAddedConn
local lastAttack = {}

local function onEnemyTrack(plr, track)
    if not S.isAttackTrack(track) then return end
    lastAttack[plr] = tick()
    local myRoot = K.getRoot()
    local root = K.getRoot(plr.Character)
    if not myRoot or not root then return end
    local dist = (root.Position - myRoot.Position).Magnitude
    for _, cb in pairs(attackCbs) do
        pcall(cb, plr, track, dist)
    end
end

local function hookPlayer(plr)
    if plr == LP or watchEntries[plr] then return end
    local entry = {}
    watchEntries[plr] = entry
    local function hookChar(char)
        if entry.track then entry.track:Disconnect() entry.track = nil end
        task.spawn(function()
            local hum = char:WaitForChild("Humanoid", 5)
            if not hum then return end
            local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
            if not animator then return end
            entry.track = animator.AnimationPlayed:Connect(function(t) onEnemyTrack(plr, t) end)
        end)
    end
    entry.char = plr.CharacterAdded:Connect(hookChar)
    if plr.Character then hookChar(plr.Character) end
end

local function registerAttackCb(name, fn)
    if attackCbs[name] == nil then attackCbCount = attackCbCount + 1 end
    attackCbs[name] = fn
    if attackCbCount == 1 then
        for _, plr in ipairs(K.Services.Players:GetPlayers()) do hookPlayer(plr) end
        playerAddedConn = K.Services.Players.PlayerAdded:Connect(hookPlayer)
    end
end

local function unregisterAttackCb(name)
    if attackCbs[name] == nil then return end
    attackCbs[name] = nil
    attackCbCount = attackCbCount - 1
    if attackCbCount <= 0 then
        attackCbCount = 0
        if playerAddedConn then playerAddedConn:Disconnect() playerAddedConn = nil end
        for plr, entry in pairs(watchEntries) do
            if entry.char then entry.char:Disconnect() end
            if entry.track then entry.track:Disconnect() end
            watchEntries[plr] = nil
        end
    end
end

-- ===================== Utilidades =====================

local function myRootHum()
    local char = LP.Character
    if not K.isAlive(char) then return nil end
    return K.getRoot(char), K.getHum(char)
end

local function faceHorizontal(root, targetPos)
    local flat = Vector3.new(targetPos.X - root.Position.X, 0, targetPos.Z - root.Position.Z)
    if flat.Magnitude < 0.05 then return end
    root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
end

local noclipSaved = {}
local function setCharNoclip(char, on)
    if not char then return end
    if on then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then
                noclipSaved[p] = true
                p.CanCollide = false
            end
        end
    else
        for p in pairs(noclipSaved) do
            if p.Parent then p.CanCollide = true end
            noclipSaved[p] = nil
        end
    end
end

-- ===================== Fábrica de features =====================
-- spec: flag (chave do CFG), step(dt), interval, onStart, onStop, attack(plr, track, dist)

local features = {}

local function defineFeature(name, spec)
    local conn
    local active = false
    local acc = 0
    local stop

    local function start()
        if active then stop() end
        active = true
        acc = 0
        if spec.onStart then
            local ok, err = pcall(spec.onStart)
            if not ok then K.log("erro ao iniciar " .. name .. ": " .. tostring(err)) end
        end
        if spec.attack then
            registerAttackCb(name, function(plr, track, dist)
                if CFG[spec.flag] then spec.attack(plr, track, dist) end
            end)
        end
        if spec.step then
            conn = RS.Heartbeat:Connect(function(dt)
                if not CFG[spec.flag] then return end
                acc = acc + dt
                if acc < (spec.interval or 0) then return end
                local d = acc
                acc = 0
                local ok, err = pcall(spec.step, d)
                if not ok then K.debugPrint(name, err) end
            end)
        end
    end

    stop = function()
        if conn then conn:Disconnect() conn = nil end
        if spec.attack then unregisterAttackCb(name) end
        if active and spec.onStop then pcall(spec.onStop) end
        active = false
    end

    S["start" .. name] = start
    S["stop" .. name] = stop
    features[name] = {stop = stop, flag = spec.flag}
end

-- ===================== KillAura =====================

defineFeature("KillAura", {
    flag = "KillAura", interval = 0.1,
    step = function()
        local root = myRootHum()
        if not root then return end
        local e = K.closestEnemy(CFG.AuraRange)
        if not e then return end
        faceHorizontal(root, e.root.Position)
        K.m1()
    end,
})

-- ===================== Aimbot =====================
-- FOV = cone total em graus. Só atua com botão direito segurado se AimRequireHold.

defineFeature("Aimbot", {
    flag = "Aimbot",
    step = function()
        local cam = WS.CurrentCamera
        if not cam or not UIS.WindowFocused then return end
        if CFG.AimRequireHold and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
        local camPos = cam.CFrame.Position
        local best, bestAngle
        for _, e in ipairs(K.getEnemiesInRange(CFG.AimRange)) do
            local aim = K.predictPosition(e.root, K.getPing() / 1000)
            local ang = K.angleBetween(cam.CFrame.LookVector, aim - camPos)
            if ang <= CFG.AimFOV / 2 and (not bestAngle or ang < bestAngle) then
                best, bestAngle = aim, ang
            end
        end
        if not best then return end
        local goal = K.lookAt(camPos, best)
        cam.CFrame = cam.CFrame:Lerp(goal, K.clamp(1 / math.max(CFG.AimSmooth, 1), 0.02, 1))
    end,
})

-- ===================== Defesa (reação a ataques) =====================

defineFeature("AutoParry", {
    flag = "AutoParry",
    attack = function(plr, track, dist)
        if dist > CFG.ParryRange or not K.checkCooldown("parry") then return end
        K.addCooldown("parry", 0.5)
        task.delay(CFG.ParryDelay, function()
            if CFG.AutoParry then K.key(K.KEYS.Block, 0.08) end
        end)
    end,
})

local blockReleaseAt = 0
local blocking = false
local blockConn

defineFeature("AutoBlock", {
    flag = "AutoBlock",
    onStart = function()
        blockConn = RS.Heartbeat:Connect(function()
            if blocking and tick() >= blockReleaseAt then
                blocking = false
                K.keyUp(K.KEYS.Block)
            end
        end)
    end,
    attack = function(plr, track, dist)
        if dist > CFG.ParryRange then return end
        blockReleaseAt = tick() + CFG.BlockHold
        if not blocking then
            blocking = true
            K.keyDown(K.KEYS.Block)
        end
    end,
    onStop = function()
        if blockConn then blockConn:Disconnect() blockConn = nil end
        if blocking then blocking = false K.keyUp(K.KEYS.Block) end
    end,
})

defineFeature("AutoCounter", {
    flag = "AutoCounter",
    onStart = function()
        if not K.KEYS.Counter then
            warnOnce("counter", "AutoCounter: K.KEYS.Counter não definido, a feature não faz nada.")
        end
    end,
    attack = function(plr, track, dist)
        if not K.KEYS.Counter or dist > CFG.ParryRange or not K.checkCooldown("counter") then return end
        K.addCooldown("counter", 1)
        K.key(K.KEYS.Counter)
    end,
})

defineFeature("AutoEvade", {
    flag = "AutoEvade",
    attack = function(plr, track, dist)
        if dist > CFG.ParryRange or not K.checkCooldown("evade") then return end
        K.addCooldown("evade", 0.8)
        K.dash("back")
    end,
})

defineFeature("AutoDodge", {
    flag = "AutoDodge",
    attack = function(plr, track, dist)
        if dist > CFG.ParryRange or not K.checkCooldown("dodge") then return end
        K.addCooldown("dodge", 0.8)
        K.jump()
        K.dash(math.random() < 0.5 and "left" or "right")
    end,
})

defineFeature("AntiCounter", {
    flag = "AntiCounter",
    attack = function(plr, track, dist)
        local nm = tostring(track.Name):lower()
        if nm:find("counter", 1, true) and dist <= CFG.AuraRange + 10 then
            K.suppressM1Until = tick() + CFG.AntiCounterHold
        end
    end,
    onStop = function() K.suppressM1Until = 0 end,
})

-- ===================== Instinct (realce visual de inimigos) =====================

local instinctMarked = {}

defineFeature("Instinct", {
    flag = "Instinct", interval = 0.1,
    attack = function() end, -- só para manter o observador de ataques ativo
    step = function()
        local seen = {}
        for _, e in ipairs(K.getEnemiesInRange(CFG.InstinctRange)) do
            seen[e.char] = true
            local attacking = tick() - (lastAttack[e.player] or 0) < 0.6
            local color = attacking and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(255, 255, 255)
            K.createHighlight(e.char, color, color)
            instinctMarked[e.char] = true
        end
        for char in pairs(instinctMarked) do
            if not seen[char] then
                K.removeHighlight(char)
                instinctMarked[char] = nil
            end
        end
    end,
    onStop = function()
        for char in pairs(instinctMarked) do
            K.removeHighlight(char)
            instinctMarked[char] = nil
        end
    end,
})

-- ===================== Ofensivo =====================

local comboCount = 0
local comboNext = 0

defineFeature("AutoCombo", {
    flag = "AutoCombo",
    onStart = function() comboCount = 0 comboNext = 0 end,
    step = function()
        local root = myRootHum()
        if not root then return end
        local e = K.closestEnemy(CFG.ComboRange)
        if not e then comboCount = 0 return end
        if tick() < comboNext then return end
        faceHorizontal(root, e.root.Position)
        K.m1()
        comboCount = comboCount + 1
        if comboCount >= 4 then
            comboCount = 0
            comboNext = tick() + CFG.ComboPause
        else
            comboNext = tick() + CFG.ComboGap
        end
    end,
})

-- Hitbox: salva {Size, Transparency, CanCollide} e restaura ao sair do alcance/parar
local hbSaved = {}

local function restoreHitbox(part)
    local s = hbSaved[part]
    if not s then return end
    if part.Parent then
        part.Size = s.Size
        part.Transparency = s.Transparency
        part.CanCollide = s.CanCollide
    end
    hbSaved[part] = nil
end

defineFeature("Hitbox", {
    flag = "Hitbox", interval = 0.1,
    step = function()
        local current = {}
        local size = Vector3.new(CFG.HitboxSize, CFG.HitboxSize, CFG.HitboxSize)
        for _, e in ipairs(K.getEnemiesInRange(CFG.HitboxRange)) do
            local part = e.root
            current[part] = true
            if not hbSaved[part] then
                hbSaved[part] = {Size = part.Size, Transparency = part.Transparency, CanCollide = part.CanCollide}
            end
            part.Size = size
            part.Transparency = CFG.HitboxTransparency
            part.CanCollide = false
        end
        for part in pairs(hbSaved) do
            if not current[part] then restoreHitbox(part) end
        end
    end,
    onStop = function()
        for part in pairs(hbSaved) do restoreHitbox(part) end
    end,
})

-- Desync: atraso de replicação de entrada (settings().Network). Efeito em jogo NÃO confirmado.
local desyncOriginal = nil

defineFeature("Desync", {
    flag = "Desync",
    onStart = function()
        pcall(function()
            local net = settings().Network
            desyncOriginal = net.IncomingReplicationLag
            net.IncomingReplicationLag = CFG.DesyncLag
        end)
    end,
    onStop = function()
        if desyncOriginal ~= nil then
            pcall(function() settings().Network.IncomingReplicationLag = desyncOriginal end)
            desyncOriginal = nil
        end
    end,
})

-- UnderEnemy: BodyPosition/BodyGyro abaixo do alvo
local ueBP, ueBG

local function clearUnderEnemy()
    if ueBP then ueBP:Destroy() ueBP = nil end
    if ueBG then ueBG:Destroy() ueBG = nil end
    setCharNoclip(LP.Character, false)
end

defineFeature("UnderEnemy", {
    flag = "UnderEnemy",
    step = function()
        local root = myRootHum()
        if not root then return end
        local e = K.closestEnemy(CFG.UnderEnemyRange)
        if not e then
            clearUnderEnemy()
            return
        end
        if not ueBP or ueBP.Parent ~= root then
            clearUnderEnemy()
            ueBP = Instance.new("BodyPosition")
            ueBP.MaxForce = Vector3.new(1e8, 1e8, 1e8)
            ueBP.P = 30000
            ueBP.D = 1500
            ueBP.Parent = root
            ueBG = Instance.new("BodyGyro")
            ueBG.MaxTorque = Vector3.new(1e8, 1e8, 1e8)
            ueBG.P = 30000
            ueBG.Parent = root
        end
        setCharNoclip(LP.Character, true)
        ueBP.Position = e.root.Position - Vector3.new(0, CFG.UnderEnemyDepth, 0)
        ueBG.CFrame = K.lookAt(root.Position, e.root.Position)
    end,
    onStop = clearUnderEnemy,
})

-- Underground: desce com BodyPosition; void desligado enquanto ativo
local ugBP, ugReturn, ugVoidOff = nil, nil, false

defineFeature("Underground", {
    flag = "Underground",
    onStart = function()
        local root = myRootHum()
        if not root then return end
        ugReturn = root.CFrame
        K.disableVoid()
        ugVoidOff = true
        ugBP = Instance.new("BodyPosition")
        ugBP.MaxForce = Vector3.new(1e8, 1e8, 1e8)
        ugBP.P = 20000
        ugBP.D = 1500
        ugBP.Position = root.Position - Vector3.new(0, CFG.UndergroundDepth, 0)
        ugBP.Parent = root
    end,
    step = function()
        local root = myRootHum()
        if not root or not ugBP or ugBP.Parent ~= root or not ugReturn then return end
        local baseY = ugReturn.Position.Y - CFG.UndergroundDepth
        ugBP.Position = Vector3.new(root.Position.X, baseY, root.Position.Z)
        setCharNoclip(LP.Character, true)
    end,
    onStop = function()
        if ugBP then ugBP:Destroy() ugBP = nil end
        setCharNoclip(LP.Character, false)
        local root = K.getRoot()
        if root and ugReturn then
            K.safeTeleport(CFrame.new(root.Position.X, ugReturn.Position.Y + 3, root.Position.Z))
        end
        if ugVoidOff then
            ugVoidOff = false
            K.enableVoid()
        end
        ugReturn = nil
    end,
})

-- AutoFarm: reescolhe o inimigo mais próximo e vai atrás dele
defineFeature("AutoFarm", {
    flag = "AutoFarm", interval = 0.2,
    step = function()
        local root = myRootHum()
        if not root then return end
        local e = K.closestEnemy(CFG.FarmRange)
        if not e then return end
        if e.dist > CFG.FarmDistance + 4 then
            K.safeTeleport(e.root.CFrame * CFrame.new(0, 0, CFG.FarmDistance))
        end
        faceHorizontal(root, e.root.Position)
        K.m1()
    end,
})

-- AutoKill: trava no inimigo de menor vida até ele morrer ou sair do alcance
local killTarget

defineFeature("AutoKill", {
    flag = "AutoKill", interval = 0.15,
    onStart = function() killTarget = nil end,
    step = function()
        local root = myRootHum()
        if not root then return end
        if not killTarget or not K.isAlive(killTarget.Character) then
            local e = K.getLowestHpEnemy(CFG.FarmRange)
            killTarget = e and e.player or nil
        end
        if not killTarget then return end
        local tr = K.getRoot(killTarget.Character)
        if not tr then killTarget = nil return end
        if (tr.Position - root.Position).Magnitude > CFG.FarmDistance + 4 then
            K.safeTeleport(tr.CFrame * CFrame.new(0, 0, CFG.FarmDistance))
        end
        faceHorizontal(root, tr.Position)
        K.m1()
    end,
    onStop = function() killTarget = nil end,
})

defineFeature("DashTP", {
    flag = "DashTP", interval = 0.1,
    step = function()
        local root = myRootHum()
        if not root then return end
        local e = K.closestEnemy(CFG.DashTPRange)
        if not e or e.dist < CFG.DashTPMin or not K.checkCooldown("dashtp") then return end
        K.addCooldown("dashtp", 1)
        faceHorizontal(root, e.root.Position)
        K.dash("fwd")
    end,
})

-- ===================== Dependentes de dados de jogo =====================

defineFeature("AutoUlt", {
    flag = "AutoUlt", interval = 0.25,
    onStart = function()
        if not K.ULT_READY_FN then
            warnOnce("ult", "AutoUlt: K.ULT_READY_FN não definido (como detectar ult pronta), a feature não faz nada.")
        end
    end,
    step = function()
        if not K.ULT_READY_FN or not K.KEYS.Ult or not K.checkCooldown("ult") then return end
        if not K.closestEnemy(CFG.AutoUltRange) then return end
        local ok, ready = pcall(K.ULT_READY_FN)
        if ok and ready then
            K.addCooldown("ult", 3)
            K.key(K.KEYS.Ult)
        end
    end,
})

defineFeature("AutoAwakening", {
    flag = "AutoAwakening", interval = 0.5,
    onStart = function()
        if not K.AWAKENING_READY_FN or not K.KEYS.Awakening then
            warnOnce("awake", "AutoAwakening: K.AWAKENING_READY_FN e K.KEYS.Awakening não definidos, a feature não faz nada.")
        end
    end,
    step = function()
        if not K.AWAKENING_READY_FN or not K.KEYS.Awakening or not K.checkCooldown("awake") then return end
        local ok, ready = pcall(K.AWAKENING_READY_FN)
        if ok and ready then
            K.addCooldown("awake", 5)
            K.key(K.KEYS.Awakening)
        end
    end,
})

local function sequenceFeature(name, seqKey, label)
    defineFeature(name, {
        flag = name, interval = 0.2,
        onStart = function()
            if not K.SEQ[seqKey] then
                warnOnce(name, label .. ": K.SEQ." .. seqKey .. " não definida (use o gravador de techs), a feature não faz nada.")
            end
        end,
        step = function()
            local seq = K.SEQ[seqKey]
            if not seq or not K.checkCooldown(name) then return end
            local e = K.closestEnemy(CFG.ComboRange + 6)
            if not e then return end
            K.addCooldown(name, 1.5)
            task.spawn(K.runSequence, seq)
        end,
    })
end

sequenceFeature("InstantDownslam", "Downslam", "InstantDownslam")
sequenceFeature("AerialUppercut", "AerialUppercut", "AerialUppercut")

-- M1Punish: após o ataque inimigo terminar, castiga com M1
defineFeature("M1Punish", {
    flag = "M1Punish",
    attack = function(plr, track, dist)
        if dist > CFG.AuraRange + 6 then return end
        task.spawn(function()
            local t0 = tick()
            while track.IsPlaying and tick() - t0 < 3 do task.wait(0.03) end
            if not CFG.M1Punish then return end
            local root = K.getRoot(plr.Character)
            local mine = K.getRoot()
            if root and mine then faceHorizontal(mine, root.Position) end
            for _ = 1, CFG.PunishHits do
                if not CFG.M1Punish then break end
                K.m1()
                task.wait(0.12)
            end
        end)
    end,
})

defineFeature("M1Hold", {
    flag = "M1Hold", interval = 0.1,
    step = function()
        K.holdM1(K.closestEnemy(CFG.AuraRange) ~= nil)
    end,
    onStop = function() K.holdM1(false) end,
})

local rotationPrev

defineFeature("AutoRotation", {
    flag = "AutoRotation",
    onStart = function()
        local _, hum = myRootHum()
        if hum then rotationPrev = hum.AutoRotate end
    end,
    step = function()
        local root, hum = myRootHum()
        if not root then return end
        local e = K.closestEnemy(CFG.AuraRange + 20)
        if not e then
            hum.AutoRotate = rotationPrev ~= false
            return
        end
        hum.AutoRotate = false
        faceHorizontal(root, e.root.Position)
    end,
    onStop = function()
        local hum = K.getHum()
        if hum and rotationPrev ~= nil then hum.AutoRotate = rotationPrev end
        rotationPrev = nil
    end,
})

local skillIndex = 0
local skillNames = {"Skill1", "Skill2", "Skill3", "Skill4"}

defineFeature("AutoSkill", {
    flag = "AutoSkill",
    onStart = function() skillIndex = 0 end,
    step = function()
        if not K.checkCooldown("autoskill") then return end
        if not K.closestEnemy(CFG.AuraRange + 8) then return end
        K.addCooldown("autoskill", CFG.SkillGap)
        skillIndex = skillIndex % #skillNames + 1
        K.key(K.KEYS[skillNames[skillIndex]])
    end,
})

-- ===================== ESP (nome, vida, distância) =====================
-- Billboard + Highlight por inimigo, só no seu cliente. Vida em gradiente vermelho -> verde.

local espObjs = {}

local function destroyEsp(char)
    local o = espObjs[char]
    if not o then return end
    if o.gui then o.gui:Destroy() end
    if o.hl then o.hl:Destroy() end
    espObjs[char] = nil
end

defineFeature("ESP", {
    flag = "ESP", interval = 0.1,
    step = function()
        local seen = {}
        for _, e in ipairs(K.getEnemiesInRange(CFG.ESPRange)) do
            local char = e.char
            seen[char] = true
            local o = espObjs[char]
            if not o or not o.gui.Parent then
                destroyEsp(char)
                local gui = Instance.new("BillboardGui")
                gui.Name = "KovakESP"
                gui.Size = UDim2.fromOffset(180, 36)
                gui.StudsOffset = Vector3.new(0, 3.6, 0)
                gui.AlwaysOnTop = true
                gui.Adornee = e.root
                gui.Parent = K.getGuiParent()
                local label = K.createLabel(gui, {
                    Size = UDim2.fromScale(1, 1), TextSize = 13,
                    Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.4,
                })
                local hl = Instance.new("Highlight")
                hl.Name = "KovakESPHighlight"
                hl.FillTransparency = 0.8
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Adornee = char
                hl.Parent = char
                o = {gui = gui, label = label, hl = hl}
                espObjs[char] = o
            end
            local frac = K.clamp(e.hum.Health / math.max(e.hum.MaxHealth, 1), 0, 1)
            local color = Color3.fromRGB(255, 70, 70):Lerp(Color3.fromRGB(80, 255, 120), frac)
            o.label.Text = string.format("%s  %d/%d  %dm", e.player.Name,
                math.floor(e.hum.Health), math.floor(e.hum.MaxHealth), math.floor(e.dist))
            o.label.TextColor3 = color
            o.hl.FillColor = color
            o.hl.OutlineColor = color
        end
        for char in pairs(espObjs) do
            if not seen[char] then destroyEsp(char) end
        end
    end,
    onStop = function()
        for char in pairs(espObjs) do destroyEsp(char) end
    end,
})

-- ===================== Parar tudo =====================

function S.stopAll()
    for _, f in pairs(features) do
        CFG[f.flag] = false
        pcall(f.stop)
    end
    K.holdM1(false)
    K.suppressM1Until = 0
end

return S
