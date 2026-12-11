-- Kovak HUB v19 - movement
-- Movimento e teleportes. Tudo que muda estado global guarda o original e restaura.

local K = shared.Kovak
local S = {}
K.mods.movement = S

local RS = K.Services.RunService
local UIS = K.Services.UserInputService
local WS = K.Services.Workspace
local Lighting = K.Services.Lighting
local CFG = K.CFG
local LP = K.LP

local conns = {}

local function disconnect(name)
    if conns[name] then
        conns[name]:Disconnect()
        conns[name] = nil
    end
end

local function hum()
    return K.getHum()
end

-- ===================== Valores simples =====================

function S.applySpeed()
    local h = hum()
    if h then h.WalkSpeed = CFG.SpeedOn and CFG.Speed or 16 end
end

function S.applyJumpPower()
    local h = hum()
    if not h then return end
    h.UseJumpPower = true
    h.JumpPower = CFG.JumpOn and CFG.JumpPower or 50
end

function S.applyGravity()
    WS.Gravity = CFG.GravityOn and CFG.Gravity or 196.2
end

function S.applyHipHeight()
    local h = hum()
    if h then h.HipHeight = CFG.HipOn and CFG.HipHeight or 0 end
end

-- ===================== Pulo infinito / auto jump / bunny hop =====================

function S.toggleInfJump(on)
    CFG.InfJump = on
    disconnect("infjump")
    if on then
        conns.infjump = UIS.JumpRequest:Connect(function()
            local h = hum()
            if h and CFG.InfJump then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
    end
end

function S.toggleAutoJump(on)
    CFG.AutoJump = on
    disconnect("autojump")
    if on then
        conns.autojump = RS.Heartbeat:Connect(function()
            local h = hum()
            if h and CFG.AutoJump and h.FloorMaterial ~= Enum.Material.Air then h.Jump = true end
        end)
    end
end

function S.toggleBunnyHop(on)
    CFG.BunnyHop = on
    disconnect("bhop")
    if on then
        conns.bhop = RS.Heartbeat:Connect(function()
            local h = hum()
            if h and CFG.BunnyHop and UIS:IsKeyDown(Enum.KeyCode.Space)
                and h.FloorMaterial ~= Enum.Material.Air then
                h.Jump = true
            end
        end)
    end
end

-- Giro de 360° no ar a cada pulo
function S.toggleAcrobaticJump(on)
    CFG.AcrobaticJump = on
    disconnect("acro")
    if on then
        local spinning = false
        conns.acro = UIS.JumpRequest:Connect(function()
            local h, root = hum(), K.getRoot()
            if not h or not root or spinning or not CFG.AcrobaticJump then return end
            spinning = true
            task.spawn(function()
                local steps = 18
                for _ = 1, steps do
                    local r = K.getRoot()
                    if not r or not CFG.AcrobaticJump then break end
                    r.CFrame = r.CFrame * CFrame.Angles(math.rad(-360 / steps), 0, 0)
                    task.wait(0.025)
                end
                spinning = false
            end)
        end)
    end
end

-- ===================== Fly =====================

local flyBV, flyBG

local function clearFlyObjects()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local h = hum()
    if h then h.PlatformStand = false end
end

function S.stopFly()
    CFG.Fly = false
    disconnect("fly")
    clearFlyObjects()
end

function S.startFly()
    disconnect("fly")
    clearFlyObjects()
    CFG.Fly = true
    conns.fly = RS.RenderStepped:Connect(function()
        if not CFG.Fly then return end
        local root, hm, cam = K.getRoot(), hum(), WS.CurrentCamera
        if not root or not hm or not cam then return end
        if not flyBV or flyBV.Parent ~= root then
            clearFlyObjects()
            flyBV = Instance.new("BodyVelocity")
            flyBV.MaxForce = Vector3.new(1e8, 1e8, 1e8)
            flyBV.Velocity = Vector3.zero
            flyBV.Parent = root
            flyBG = Instance.new("BodyGyro")
            flyBG.MaxTorque = Vector3.new(1e8, 1e8, 1e8)
            flyBG.P = 20000
            flyBG.Parent = root
        end
        hm.PlatformStand = true
        local cl = cam.CFrame:VectorToObjectSpace(hm.MoveDirection)
        local fw = -cl.Z
        local st = cl.X
        local tv = Vector3.zero
        if math.abs(fw) > 0.05 or math.abs(st) > 0.05 then
            tv = K.normalizeSafe(cam.CFrame.LookVector * fw + cam.CFrame.RightVector * st)
                * CFG.FlySpeed * math.min(hm.MoveDirection.Magnitude, 1)
        end
        flyBV.Velocity = flyBV.Velocity:Lerp(tv, 0.25)
        flyBG.CFrame = cam.CFrame
    end)
end

-- ===================== Noclip =====================

local noclipSaved = {}

function S.toggleNoclip(on)
    CFG.Noclip = on
    disconnect("noclip")
    if on then
        conns.noclip = RS.Stepped:Connect(function()
            local char = LP.Character
            if not char or not CFG.Noclip then return end
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    noclipSaved[p] = true
                    p.CanCollide = false
                end
            end
        end)
    else
        for p in pairs(noclipSaved) do
            if p.Parent then p.CanCollide = true end
            noclipSaved[p] = nil
        end
    end
end

-- ===================== Fullbright =====================

local lightSaved

function S.toggleFullbright(on)
    CFG.Fullbright = on
    disconnect("fullbright")
    if on then
        if not lightSaved then
            lightSaved = {
                Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
                FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows,
                Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
            }
        end
        conns.fullbright = RS.RenderStepped:Connect(function()
            if not CFG.Fullbright then return end
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.FogEnd = 1e6
            Lighting.GlobalShadows = false
            Lighting.Ambient = Color3.new(1, 1, 1)
            Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
        end)
    elseif lightSaved then
        for k, v in pairs(lightSaved) do Lighting[k] = v end
        lightSaved = nil
    end
end

-- ===================== FPS boost / antilag (reversíveis) =====================

local fpsSaved

function S.toggleFPSBoost(on)
    CFG.FPSBoost = on
    if on and not fpsSaved then
        fpsSaved = {
            Quality = nil, GlobalShadows = Lighting.GlobalShadows, FogEnd = Lighting.FogEnd,
            Particles = {},
        }
        pcall(function()
            fpsSaved.Quality = settings().Rendering.QualityLevel
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e6
        for _, d in ipairs(WS:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") then
                if d.Enabled then
                    fpsSaved.Particles[d] = true
                    d.Enabled = false
                end
            end
        end
    elseif not on and fpsSaved then
        pcall(function()
            if fpsSaved.Quality then settings().Rendering.QualityLevel = fpsSaved.Quality end
        end)
        Lighting.GlobalShadows = fpsSaved.GlobalShadows
        Lighting.FogEnd = fpsSaved.FogEnd
        for d in pairs(fpsSaved.Particles) do
            if d.Parent then d.Enabled = true end
        end
        fpsSaved = nil
    end
end

local lagSaved

function S.toggleAntilag(on)
    CFG.Antilag = on
    if on and not lagSaved then
        lagSaved = {}
        for _, d in ipairs(WS:GetDescendants()) do
            if d:IsA("Decal") or d:IsA("Texture") then
                if d.Transparency < 1 then
                    lagSaved[d] = d.Transparency
                    d.Transparency = 1
                end
            elseif d:IsA("BasePart") and d.Material ~= Enum.Material.SmoothPlastic and d.Reflectance > 0 then
                lagSaved[d] = {Reflectance = d.Reflectance}
                d.Reflectance = 0
            end
        end
    elseif not on and lagSaved then
        for d, v in pairs(lagSaved) do
            if d.Parent then
                if type(v) == "number" then d.Transparency = v else d.Reflectance = v.Reflectance end
            end
        end
        lagSaved = nil
    end
end

-- ===================== Teleportes =====================

function S.tpSecret()
    if not K.SECRET_CFRAME then
        K.notify("Kovak", "tpSecret: K.SECRET_CFRAME não definido (coordenada do local secreto).", 6)
        return false
    end
    return K.safeTeleport(K.SECRET_CFRAME)
end

function S.tpToPlayer(plr)
    local root = plr and K.getRoot(plr.Character)
    if not root then return false end
    return K.safeTeleport(root.CFrame * CFrame.new(0, 0, 4))
end

function S.saveWaypoint(name) return K.saveWaypoint(name) end
function S.teleportWaypoint(name) return K.teleportWaypoint(name) end
function S.listWaypoints() return K.listWaypoints() end
function S.deleteWaypoint(name) return K.deleteWaypoint(name) end

-- ===================== Dashes =====================

function S.dashFwd() K.dash("fwd") end
function S.dashBack() K.dash("back") end
function S.dashSide(dir) K.dash(dir == "left" and "left" or "right") end

-- ===================== AFK safe zone =====================
-- Plataforma própria no alto do mapa (não depende de coordenadas do jogo).

local afkPlatform, afkReturn

function S.toggleAFKSafeZone(on)
    CFG.AFKSafeZone = on
    if on then
        local root = K.getRoot()
        if not root or afkPlatform then return end
        afkReturn = root.CFrame
        afkPlatform = Instance.new("Part")
        afkPlatform.Name = "KovakAFKPlatform"
        afkPlatform.Size = Vector3.new(60, 2, 60)
        afkPlatform.Anchored = true
        afkPlatform.Transparency = 0.6
        afkPlatform.Position = Vector3.new(root.Position.X, root.Position.Y + 3000, root.Position.Z)
        afkPlatform.Parent = WS
        K.safeTeleport(afkPlatform.CFrame * CFrame.new(0, 4, 0))
    else
        if afkReturn then K.safeTeleport(afkReturn) end
        if afkPlatform then afkPlatform:Destroy() end
        afkPlatform, afkReturn = nil, nil
    end
end

-- ===================== Extras =====================

-- Anti-AFK: simula clique quando o Roblox dispara Idled
function S.toggleAntiAFK(on)
    CFG.AntiAFK = on
    disconnect("antiafk")
    if on then
        conns.antiafk = LP.Idled:Connect(function()
            pcall(function()
                local vu = K.Services.VirtualUser
                vu:CaptureController()
                vu:ClickButton2(Vector2.new(0, 0))
            end)
        end)
    end
end

-- Ctrl + clique teleporta ao ponto clicado (só PC; no celular use tpToAim)
function S.toggleClickTP(on)
    CFG.ClickTP = on
    disconnect("clicktp")
    if on then
        conns.clicktp = UIS.InputBegan:Connect(function(input, processed)
            if processed or not CFG.ClickTP then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1
                and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
                local hit = LP:GetMouse().Hit
                if hit then K.safeTeleport(hit.Position + Vector3.new(0, 3, 0)) end
            end
        end)
    end
end

-- Teleporta para onde o centro da câmera está mirando (funciona no celular)
function S.tpToAim()
    local res = K.raycastFromCamera(1000)
    if not res then return false end
    return K.safeTeleport(res.Position + Vector3.new(0, 3, 0))
end

local fovOriginal

function S.toggleFOV(on)
    CFG.FOVOn = on
    disconnect("fov")
    local cam = WS.CurrentCamera
    if on then
        if cam and not fovOriginal then fovOriginal = cam.FieldOfView end
        conns.fov = RS.RenderStepped:Connect(function()
            local c = WS.CurrentCamera
            if c and CFG.FOVOn then c.FieldOfView = CFG.FOV end
        end)
    else
        if cam and fovOriginal then cam.FieldOfView = fovOriginal end
        fovOriginal = nil
    end
end

function S.spectate(plr)
    local cam = WS.CurrentCamera
    local hm = plr and plr.Character and K.getHum(plr.Character)
    if not cam or not hm then return false end
    cam.CameraSubject = hm
    return true
end

function S.stopSpectate()
    local cam = WS.CurrentCamera
    local mine = hum()
    if cam and mine then cam.CameraSubject = mine end
end

-- Zera giro/velocidade absurdos no seu personagem. Limites UNCALIBRATED:
-- se travar dash ou habilidade do jogo, aumente os números.
function S.toggleAntiFling(on)
    CFG.AntiFling = on
    disconnect("antifling")
    if on then
        conns.antifling = RS.Heartbeat:Connect(function()
            local root = K.getRoot()
            if not root or CFG.Fly then return end
            if root.AssemblyAngularVelocity.Magnitude > 60
                or root.AssemblyLinearVelocity.Magnitude > 300 then
                root.AssemblyAngularVelocity = Vector3.zero
                root.AssemblyLinearVelocity = Vector3.zero
            end
        end)
    end
end

function S.rejoin()
    local TS = K.Services.TeleportService
    local ok, err = pcall(function()
        if #K.Services.Players:GetPlayers() <= 1 then
            TS:Teleport(game.PlaceId, LP)
        else
            TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
        end
    end)
    if not ok then K.notify("Kovak", "Rejoin falhou: " .. tostring(err), 5) end
    return ok
end

-- ===================== Parar tudo / respawn =====================

function S.stopAll()
    S.toggleAntiAFK(false)
    S.toggleClickTP(false)
    S.toggleFOV(false)
    S.stopSpectate()
    S.toggleAntiFling(false)
    CFG.SpeedOn = false
    S.applySpeed()
    S.toggleInfJump(false)
    S.stopFly()
    S.toggleNoclip(false)
    S.toggleFullbright(false)
    S.toggleAutoJump(false)
    S.toggleBunnyHop(false)
    S.toggleAcrobaticJump(false)
    S.toggleFPSBoost(false)
    S.toggleAntilag(false)
    if CFG.AFKSafeZone then S.toggleAFKSafeZone(false) end
    CFG.JumpOn, CFG.GravityOn, CFG.HipOn = false, false, false
    S.applyJumpPower()
    S.applyGravity()
    S.applyHipHeight()
end

table.insert(K._conns, LP.CharacterAdded:Connect(function()
    K.waitForCharacter(10)
    task.wait(0.5)
    if CFG.SpeedOn then S.applySpeed() end
    if CFG.JumpOn then S.applyJumpPower() end
    if CFG.HipOn then S.applyHipHeight() end
    if CFG.InfJump then S.toggleInfJump(true) end
    if CFG.Fly then S.startFly() end
    if CFG.Noclip then S.toggleNoclip(true) end
    if CFG.AutoJump then S.toggleAutoJump(true) end
    if CFG.BunnyHop then S.toggleBunnyHop(true) end
    if CFG.AcrobaticJump then S.toggleAcrobaticJump(true) end
end))

return S
