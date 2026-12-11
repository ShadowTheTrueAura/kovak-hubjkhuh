-- Kovak HUB v19 - troll
-- Todas as ações exigem canTroll(target): classe real do usuário ESTRITAMENTE
-- maior que a classe detectada do alvo (K.DETECTED_TIERS[target.Name], senão FREE).
--
-- Importante: este módulo age no SEU cliente. Efeitos em personagens alheios
-- (anchor, CFrame, velocidade, partes locais) são locais, a menos que o jogo
-- dê ownership física a você. fling/sitOnHead usam o SEU personagem e
-- por isso podem afetar o alvo de verdade (resultado depende do jogo).

local K = shared.Kovak
local S = {}
K.mods.troll = S

local RS = K.Services.RunService
local WS = K.Services.Workspace
local Players = K.Services.Players
local CFG = K.CFG
local LP = K.LP

local function noPerm(action)
    K.notify("Troll", "Sem permissão para " .. action .. ": o alvo tem classe igual ou superior.", 4)
    return false
end

function S.canTroll(target)
    if typeof(target) ~= "Instance" then return false end
    local myTier = K.KEY_CLASS or "FREE"
    local targetTier = K.DETECTED_TIERS[target.Name] or "FREE" -- .Name, nunca o objeto
    local myLevel = K.ClassOrder[myTier] or 0
    local targetLevel = K.ClassOrder[targetTier] or 0
    return myLevel > targetLevel -- ESTRITO
end

function S.getTrollablePlayers()
    local out = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and S.canTroll(plr) and K.isAlive(plr.Character) then
            table.insert(out, plr)
        end
    end
    return out
end

local function targetRoot(target)
    return target and K.getRoot(target.Character)
end

-- Estado para limpeza
local cleanups = {}
local loops = {}

local function track(key, fn)
    if cleanups[key] then pcall(cleanups[key]) end
    cleanups[key] = fn
end

local function untrack(key)
    if cleanups[key] then pcall(cleanups[key]) cleanups[key] = nil end
end

-- ===================== Fling (usa seu personagem) =====================

local function flingCore(target, mode)
    local mine, tr = K.getRoot(), targetRoot(target)
    if not mine or not tr then return false end
    local home = mine.CFrame
    local power = CFG.FlingPower
    local conn
    local t0 = tick()
    K.disableVoid()
    local noclipParts = {}
    for _, p in ipairs(LP.Character:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            noclipParts[p] = true
            p.CanCollide = false
        end
    end
    local function finish()
        if conn then conn:Disconnect() conn = nil end
        for p in pairs(noclipParts) do
            if p.Parent then p.CanCollide = true end
        end
        local r = K.getRoot()
        if r then
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            r.CFrame = home
        end
        K.enableVoid()
    end
    track("fling", finish)
    conn = RS.Heartbeat:Connect(function()
        local r, t = K.getRoot(), targetRoot(target)
        if not r or not t or tick() - t0 > 1.4 then
            untrack("fling")
            return
        end
        r.CFrame = t.CFrame
        r.AssemblyAngularVelocity = Vector3.new(0, power, 0)
        if mode == "up" then
            r.AssemblyLinearVelocity = Vector3.new(0, power, 0)
        else
            r.AssemblyLinearVelocity = t.CFrame.LookVector * power
        end
    end)
    return true
end

function S.flingPlayer(target)
    if not S.canTroll(target) then return noPerm("fling") end
    return flingCore(target, "side")
end

-- "kill": fling para cima/vazio. Se mata ou não depende do jogo (não confirmado).
function S.killPlayer(target)
    if not S.canTroll(target) then return noPerm("kill") end
    return flingCore(target, "up")
end

-- ===================== Efeitos locais =====================

function S.explodePlayer(target)
    if not S.canTroll(target) then return noPerm("explode") end
    local tr = targetRoot(target)
    if not tr then return false end
    local ex = Instance.new("Explosion")
    ex.Position = tr.Position
    ex.BlastRadius = 12
    ex.BlastPressure = 0
    ex.DestroyJointRadiusPercent = 0
    ex.Parent = WS
    return true
end

function S.jumpscarePlayer(target)
    if not S.canTroll(target) then return noPerm("jumpscare") end
    local head = target.Character and target.Character:FindFirstChild("Head")
    if not head then return false end
    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.fromOffset(300, 300)
    gui.AlwaysOnTop = true
    gui.Adornee = head
    gui.Parent = head
    K.createLabel(gui, {
        Size = UDim2.fromScale(1, 1), Text = "BOO!", TextScaled = true,
        Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 0, 0),
    })
    K.Services.Debris:AddItem(gui, 1.5)
    return true
end

-- Local: o servidor/cliente dono do alvo sobrescreve a posição.
function S.bringPlayer(target)
    if not S.canTroll(target) then return noPerm("bring") end
    local mine, tr = K.getRoot(), targetRoot(target)
    if not mine or not tr then return false end
    tr.CFrame = mine.CFrame * CFrame.new(0, 0, -5)
    return true
end

local frozen = {}

function S.freezePlayer(target)
    if not S.canTroll(target) then return noPerm("freeze") end
    local tr = targetRoot(target)
    if not tr then return false end
    if frozen[target] then
        if frozen[target].Parent then frozen[target].Anchored = false end
        frozen[target] = nil
    else
        tr.Anchored = true
        frozen[target] = tr
    end
    return true
end

function S.orbitPlayer(target)
    if not S.canTroll(target) then return noPerm("orbit") end
    if loops["orbit"] then untrack("orbit") loops["orbit"] = nil return true end
    local angle = 0
    local conn = RS.Heartbeat:Connect(function(dt)
        local mine, tr = K.getRoot(), targetRoot(target)
        if not mine or not tr then untrack("orbit") return end
        angle = angle + dt * CFG.OrbitSpeed
        local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * CFG.OrbitRadius
        mine.CFrame = K.lookAt(tr.Position + offset, tr.Position)
        mine.AssemblyLinearVelocity = Vector3.zero
    end)
    loops["orbit"] = true
    track("orbit", function()
        conn:Disconnect()
        loops["orbit"] = nil
    end)
    return true
end

function S.trashcanPlayer(target)
    if not S.canTroll(target) then return noPerm("trashcan") end
    local tr = targetRoot(target)
    if not tr then return false end
    local can = Instance.new("Part")
    can.Shape = Enum.PartType.Cylinder
    can.Size = Vector3.new(5, 4.5, 4.5)
    can.Color = Color3.fromRGB(90, 90, 95)
    can.Material = Enum.Material.Metal
    can.CanCollide = false
    can.CanQuery = false
    can.CFrame = tr.CFrame * CFrame.Angles(0, 0, math.rad(90))
    can.Parent = WS
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = tr
    weld.Part1 = can
    weld.Parent = can
    K.Services.Debris:AddItem(can, 8)
    return true
end

function S.rainbowPlayer(target)
    if not S.canTroll(target) then return noPerm("rainbow") end
    local char = target.Character
    if not char then return false end
    local t0 = tick()
    local conn
    conn = RS.Heartbeat:Connect(function()
        if not char.Parent or tick() - t0 > 8 then
            conn:Disconnect()
            K.removeHighlight(char)
            return
        end
        local c = Color3.fromHSV((tick() * 0.8) % 1, 1, 1)
        K.createHighlight(char, c, c)
    end)
    return true
end

function S.spinbotPlayer(target)
    if not S.canTroll(target) then return noPerm("spinbot") end
    local tr = targetRoot(target)
    if not tr then return false end
    local av = Instance.new("BodyAngularVelocity")
    av.MaxTorque = Vector3.new(0, 1e7, 0)
    av.AngularVelocity = Vector3.new(0, 40, 0)
    av.Parent = tr
    K.Services.Debris:AddItem(av, 6)
    return true
end

function S.sitOnHead(target)
    if not S.canTroll(target) then return noPerm("sitOnHead") end
    if loops["sit"] then untrack("sit") loops["sit"] = nil return true end
    local head = target.Character and target.Character:FindFirstChild("Head")
    local mine = K.getRoot()
    if not head or not mine then return false end
    K.safeTeleport(head.CFrame * CFrame.new(0, 2, 0))
    local weld = Instance.new("Weld")
    weld.Part0 = head
    weld.Part1 = mine
    weld.C0 = CFrame.new(0, 2, 0)
    weld.Parent = head
    loops["sit"] = true
    track("sit", function()
        weld:Destroy()
        loops["sit"] = nil
    end)
    return true
end

function S.stopAll()
    for key in pairs(cleanups) do untrack(key) end
    for target, part in pairs(frozen) do
        if part.Parent then part.Anchored = false end
        frozen[target] = nil
    end
end

return S
