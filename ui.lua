-- Kovak HUB v19 - ui
-- Interface WindUI. TODA seção usa K.canUseUI (exibição); as permissões reais
-- (troll, executor) são impostas nos módulos com K.canUse.
-- A API do WindUI usada aqui (CreateWindow/Tab/Section/Toggle/Slider/Dropdown/
-- Button/Paragraph/Input, Notify, Popup) NÃO foi verificada contra a release
-- atual: se algum método mudou de nome, o erro aparece no console.

local K = shared.Kovak
local mods = K.mods
local CFG = K.CFG

-- ===================== Limpeza de UI anterior =====================

if K.UI and K.UI.destroy then pcall(K.UI.destroy) end

local WINDUI_URL = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
local okLoad, WindUI = pcall(function()
    return loadstring(game:HttpGet(WINDUI_URL))()
end)
if not okLoad or type(WindUI) ~= "table" then
    K.notify("Kovak HUB", "Falha ao carregar o WindUI: " .. tostring(WindUI), 8)
    K.log("WindUI não carregou: " .. tostring(WindUI))
    return
end
K.WindUI = WindUI

-- ===================== Key =====================

if not K.KEY_CLASS then
    local class = mods.preview.showKeyInput(WindUI)
    if not class then
        K.log("Key não informada: UI cancelada.")
        return
    end
    K.broadcastTier()
    if mods.sukuna and mods.sukuna.init then mods.sukuna.init() end
end

-- ===================== Helpers =====================

local function discordText()
    return K.DISCORD_INVITE or "(convite não configurado)"
end

local function copyDiscord()
    if not K.DISCORD_INVITE then
        K.notify("Kovak", "Convite do Discord não configurado (K.DISCORD_INVITE).", 5)
        return
    end
    if K.copyText(K.DISCORD_INVITE) then
        K.notify("Kovak", "Discord copiado.", 3)
    else
        K.notify("Kovak", "Sem setclipboard no executor. Link: " .. K.DISCORD_INVITE, 8)
    end
end

local function callModule(mod, fnName, ...)
    local f = mod and mod[fnName]
    if f then
        local ok, err = pcall(f, ...)
        if not ok then K.log(fnName .. ": " .. tostring(err)) end
    else
        K.log("função ausente: " .. tostring(fnName))
    end
end

local function addToggle(section, title, cfgKey, mod, name, desc, icon)
    section:Toggle({
        Title = title, Desc = desc, Icon = icon, Value = false,
        Callback = function(v)
            CFG[cfgKey] = v
            if v then callModule(mod, "start" .. name) else callModule(mod, "stop" .. name) end
        end,
    })
end

local function addSlider(section, title, cfgKey, min, max, step, apply)
    section:Slider({
        Title = title, Step = step,
        Value = {Min = min, Max = max, Default = CFG[cfgKey]},
        Callback = function(v)
            CFG[cfgKey] = v
            if apply then apply() end
        end,
    })
end

local function lockedSection(tab, title, tierLabel)
    local sec = tab:Section({Title = "🔒 " .. title .. " bloqueado", Opened = true})
    sec:Paragraph({Title = "Disponível em " .. tierLabel, Desc = "Entre no Discord: " .. discordText()})
    sec:Button({Title = "Copiar Discord", Icon = "copy", Callback = copyDiscord})
    return sec
end

-- ===================== Janela =====================

local Window = WindUI:CreateWindow({
    Title = "Kovak HUB " .. K.VERSION,
    Icon = "crown",
    Author = "Classe: " .. tostring(K.getUIClass()),
    Folder = "KovakHUB",
    Size = UDim2.fromOffset(600, 470),
    Theme = "Dark",
})
pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)

-- ===================== HUD =====================

local hudGui = Instance.new("ScreenGui")
hudGui.Name = "KovakHUD"
hudGui.ResetOnSpawn = false
hudGui.Parent = K.getGuiParent()

do
    local class = K.getUIClass()
    local frame = K.createFrame(hudGui, {
        Size = UDim2.fromOffset(190, 34),
        Position = UDim2.new(1, -200, 0, 10),
        BackgroundColor3 = Color3.fromRGB(20, 20, 28),
        BackgroundTransparency = 0.15,
    })
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke")
    stroke.Color = K.ClassColors[class] or Color3.new(1, 1, 1)
    stroke.Thickness = 1.5
    stroke.Parent = frame
    local text = "Kovak " .. tostring(class)
    if K.SIMULATED_CLASS then text = text .. " (preview)" end
    K.createLabel(frame, {
        Size = UDim2.fromScale(1, 1), Text = text, Font = Enum.Font.GothamBold,
        TextSize = 14, TextColor3 = K.ClassColors[class] or Color3.new(1, 1, 1),
    })
end

-- ===================== Tab Principal =====================

local Main = Window:Tab({Title = "Principal", Icon = "house"})

do
    local mv = mods.movement
    local sec = Main:Section({Title = "Movimento", Opened = true})
    sec:Toggle({Title = "Speed", Icon = "zap", Value = false, Callback = function(v)
        CFG.SpeedOn = v
        mv.applySpeed()
    end})
    addSlider(sec, "Velocidade", "Speed", 16, 200, 1, function() if CFG.SpeedOn then mv.applySpeed() end end)
    sec:Toggle({Title = "Jump Power", Value = false, Callback = function(v)
        CFG.JumpOn = v
        mv.applyJumpPower()
    end})
    addSlider(sec, "Força do pulo", "JumpPower", 50, 300, 1, function() if CFG.JumpOn then mv.applyJumpPower() end end)
    sec:Toggle({Title = "Gravidade", Value = false, Callback = function(v)
        CFG.GravityOn = v
        mv.applyGravity()
    end})
    addSlider(sec, "Valor da gravidade", "Gravity", 0, 400, 1, function() if CFG.GravityOn then mv.applyGravity() end end)
    sec:Toggle({Title = "Fly", Icon = "wind", Value = false, Callback = function(v)
        CFG.Fly = v
        if v then mv.startFly() else mv.stopFly() end
    end})
    addSlider(sec, "Velocidade do fly", "FlySpeed", 10, 300, 1)
    sec:Toggle({Title = "Noclip", Value = false, Callback = function(v) mv.toggleNoclip(v) end})
    sec:Toggle({Title = "Pulo infinito", Value = false, Callback = function(v) mv.toggleInfJump(v) end})
    sec:Toggle({Title = "Auto jump", Value = false, Callback = function(v) mv.toggleAutoJump(v) end})
    sec:Toggle({Title = "Bunny hop", Value = false, Callback = function(v) mv.toggleBunnyHop(v) end})
    sec:Toggle({Title = "Pulo acrobático", Value = false, Callback = function(v) mv.toggleAcrobaticJump(v) end})

    local vis = Main:Section({Title = "Visual e desempenho", Opened = false})
    vis:Toggle({Title = "Fullbright", Icon = "eye", Value = false, Callback = function(v) mv.toggleFullbright(v) end})
    vis:Toggle({Title = "FPS boost", Value = false, Callback = function(v) mv.toggleFPSBoost(v) end})
    vis:Toggle({Title = "Antilag", Value = false, Callback = function(v) mv.toggleAntilag(v) end})
    vis:Toggle({Title = "AFK safe zone", Icon = "shield", Value = false, Callback = function(v) mv.toggleAFKSafeZone(v) end})

    local tp = Main:Section({Title = "Teleporte e waypoints", Opened = false})
    tp:Button({Title = "TP secret", Icon = "map-pin", Callback = function() mv.tpSecret() end})
    local wpName = "ponto1"
    tp:Input({Title = "Nome do waypoint", Value = wpName, Callback = function(v) wpName = v end})
    tp:Button({Title = "Salvar waypoint", Icon = "check", Callback = function()
        if K.saveWaypoint(wpName) then K.notify("Waypoint", "Salvo: " .. wpName, 3) end
    end})
    tp:Button({Title = "Ir ao waypoint", Callback = function()
        if not K.teleportWaypoint(wpName) then K.notify("Waypoint", "Não existe: " .. wpName, 3) end
    end})
    tp:Button({Title = "Apagar waypoint", Icon = "trash-2", Callback = function() K.deleteWaypoint(wpName) end})
    tp:Button({Title = "Listar waypoints (console)", Callback = function()
        K.log("Waypoints: " .. table.concat(K.listWaypoints(), ", "))
    end})

    local extra = Main:Section({Title = "Extras", Opened = false})
    extra:Toggle({Title = "Anti-AFK", Icon = "shield", Value = false, Callback = function(v) mv.toggleAntiAFK(v) end})
    extra:Toggle({Title = "Anti Fling (limites não calibrados)", Value = false, Callback = function(v) mv.toggleAntiFling(v) end})
    extra:Toggle({Title = "Click TP (Ctrl + clique, só PC)", Icon = "map-pin", Value = false, Callback = function(v) mv.toggleClickTP(v) end})
    extra:Button({Title = "TP para onde a câmera mira", Icon = "map-pin", Callback = function()
        if not mv.tpToAim() then K.notify("TP", "Nada na mira.", 3) end
    end})
    extra:Toggle({Title = "Campo de visão (FOV)", Icon = "eye", Value = false, Callback = function(v) mv.toggleFOV(v) end})
    addSlider(extra, "Valor do FOV", "FOV", 30, 120, 1)

    local Players = game:GetService("Players")
    local specTarget
    local function playerNames()
        local out = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= K.LP then table.insert(out, p.Name) end
        end
        if #out == 0 then out = {"(ninguém)"} end
        return out
    end
    local specDrop = extra:Dropdown({
        Title = "Jogador para observar", Values = playerNames(),
        Callback = function(v) specTarget = Players:FindFirstChild(v) end,
    })
    extra:Button({Title = "Atualizar lista", Icon = "refresh-cw", Callback = function()
        pcall(function() specDrop:Refresh(playerNames()) end)
    end})
    extra:Button({Title = "Observar", Icon = "eye", Callback = function()
        if not specTarget or not mv.spectate(specTarget) then K.notify("Observar", "Selecione um jogador vivo.", 3) end
    end})
    extra:Button({Title = "Parar de observar", Icon = "undo", Callback = function() mv.stopSpectate() end})
    extra:Button({Title = "Rejoin (voltar ao servidor)", Icon = "refresh-cw", Callback = function() mv.rejoin() end})

    local misc = Main:Section({Title = "Diagnóstico", Opened = false})
    misc:Button({Title = "Valores não definidos (console)", Icon = "info", Callback = function() K.reportUnset() end})
    misc:Button({Title = "Salvar configurações", Callback = function()
        K.notify("Kovak", K.saveConfig() and "Config salva." or "Falha ao salvar (writefile).", 3)
    end})
end

-- ===================== Tab Combate =====================

local Combat = Window:Tab({Title = "Combate", Icon = "sword"})

do
    local cb = mods.combat
    local basic = Combat:Section({Title = "Básico (FREE)", Opened = true})
    addToggle(basic, "Kill Aura", "KillAura", cb, "KillAura", "Ataca o inimigo mais próximo", "sword")
    addSlider(basic, "Alcance da aura", "AuraRange", 4, 40, 1)
    addToggle(basic, "Aimbot", "Aimbot", cb, "Aimbot", "Segura botão direito para mirar", "eye")
    addSlider(basic, "FOV do aimbot", "AimFOV", 10, 180, 1)
    addSlider(basic, "Suavização", "AimSmooth", 1, 20, 1)
    addToggle(basic, "ESP (nome, vida, distância)", "ESP", cb, "ESP", "Só no seu cliente", "eye")
    addSlider(basic, "Alcance do ESP", "ESPRange", 50, 2000, 10)
    addToggle(basic, "Auto Parry", "AutoParry", cb, "AutoParry", nil, "shield")
    addToggle(basic, "Auto Block", "AutoBlock", cb, "AutoBlock")
    addToggle(basic, "Auto Counter", "AutoCounter", cb, "AutoCounter", "Requer K.KEYS.Counter")
    addToggle(basic, "Auto Evade", "AutoEvade", cb, "AutoEvade")
    addToggle(basic, "Auto Dodge", "AutoDodge", cb, "AutoDodge")
    addToggle(basic, "Anti Counter", "AntiCounter", cb, "AntiCounter")
    addToggle(basic, "Auto Combo", "AutoCombo", cb, "AutoCombo", nil, "hand-fist")
    addToggle(basic, "M1 Hold", "M1Hold", cb, "M1Hold")

    if K.canUseUI("PREMIUM") then
        local p = Combat:Section({Title = "PREMIUM+", Opened = false})
        addToggle(p, "Hitbox", "Hitbox", cb, "Hitbox", "Expande hitbox dos inimigos")
        addSlider(p, "Tamanho da hitbox", "HitboxSize", 4, 40, 1)
        addToggle(p, "Underground", "Underground", cb, "Underground", "Desativa void enquanto ativo")
        addToggle(p, "Under Enemy", "UnderEnemy", cb, "UnderEnemy")
        addToggle(p, "Desync", "Desync", cb, "Desync", "Efeito em jogo não confirmado")
    else
        lockedSection(Combat, "Hitbox, Underground, Under Enemy, Desync", "PREMIUM+")
    end

    if K.canUseUI("VIP") then
        local v = Combat:Section({Title = "VIP+", Opened = false})
        addToggle(v, "Instinct", "Instinct", cb, "Instinct", nil, "eye")
        addToggle(v, "Dash TP", "DashTP", cb, "DashTP")
        addToggle(v, "M1 Punish", "M1Punish", cb, "M1Punish")
        addToggle(v, "Auto Rotation", "AutoRotation", cb, "AutoRotation", nil, "rotate-cw")
        addToggle(v, "Aerial Uppercut", "AerialUppercut", cb, "AerialUppercut", "Requer K.SEQ.AerialUppercut", "arrow-up")
        addToggle(v, "Instant Downslam", "InstantDownslam", cb, "InstantDownslam", "Requer K.SEQ.Downslam")
    else
        lockedSection(Combat, "Instinct, Dash TP e mais", "VIP+")
    end

    if K.canUseUI("ADMIN") then
        local a = Combat:Section({Title = "ADMIN+", Opened = false})
        addToggle(a, "Auto Farm", "AutoFarm", cb, "AutoFarm")
        addToggle(a, "Auto Kill", "AutoKill", cb, "AutoKill", nil, "skull")
        addToggle(a, "Auto Ult", "AutoUlt", cb, "AutoUlt", "Requer K.ULT_READY_FN", "flame")
        addToggle(a, "Auto Awakening", "AutoAwakening", cb, "AutoAwakening", "Requer K.AWAKENING_READY_FN")
        addToggle(a, "Auto Skill", "AutoSkill", cb, "AutoSkill")
    else
        lockedSection(Combat, "Auto Farm, Auto Kill e mais", "ADMIN+")
    end

    local stopSec = Combat:Section({Title = "Controle", Opened = false})
    stopSec:Button({Title = "Parar tudo (combate)", Icon = "undo", Callback = function() cb.stopAll() end})
end

-- ===================== Tab Techs =====================

local TechTab = Window:Tab({Title = "Techs", Icon = "zap"})

if K.canUseUI("PREMIUM") then
    local tc = mods.techs
    local ts = TechTab:Section({Title = "Techs (PREMIUM+)", Opened = true})
    local list = {
        {"Oreo", "startOreo"}, {"King", "startKing"}, {"Supa", "startSupa"},
        {"Loop Dash", "startLoopDash"}, {"Micro", "startMicro"}, {"Backdash", "startBackdash"},
        {"Twisted", "startTwisted"}, {"Uppercut", "startUppercut"}, {"Kiba", "startKiba"},
        {"Humbled", "startHumbled"}, {"Instant Lee", "startInstantLee"},
        {"Instant Lethal", "startInstantLethal"}, {"ShiftLock Loop", "startShiftLockLoop"},
        {"True M1 Reset", "startTrueM1Reset"},
    }
    for _, t in ipairs(list) do
        ts:Button({Title = t[1], Icon = "zap", Callback = function() callModule(tc, t[2]) end})
    end
    ts:Button({Title = "Cancelar tech", Icon = "undo", Callback = function() tc.cancel() end})
    ts:Toggle({Title = "Auto tech no uppercut", Value = false, Callback = function(v)
        if v then tc.startAutoUppercutTech() else tc.stopAutoUppercutTech() end
    end})

    local cfgSec = TechTab:Section({Title = "Tempos (UNCALIBRATED)", Opened = false})
    local function techSlider(title, key, setter, min, max, step)
        cfgSec:Slider({Title = title, Step = step, Value = {Min = min, Max = max, Default = CFG[key]},
            Callback = function(v) tc[setter](v) end})
    end
    techSlider("Multiplicador de delay", "TechDelayMul", "setTechDelayMul", 0.1, 3, 0.05)
    techSlider("Oreo start", "OreoStart", "setOreoStart", 0, 1, 0.01)
    techSlider("Oreo wait", "OreoWait", "setOreoWait", 0, 1, 0.01)
    techSlider("King delay", "KingDelay", "setKingDelay", 0, 1, 0.01)
    techSlider("Supa delay", "SupaDelay", "setSupaDelay", 0, 1, 0.01)
    techSlider("Loop dash: quantidade", "LoopDashCount", "setLoopDashCount", 1, 20, 1)
    techSlider("Loop dash: delay", "LoopDashDelay", "setLoopDashDelay", 0.05, 1, 0.01)
    techSlider("Micro dash delay", "MicroDashDelay", "setMicroDashDelay", 0.01, 0.5, 0.01)
    techSlider("Backdash delay", "BackdashDelay", "setBackdashDelay", 0.05, 1, 0.01)

    local rec = TechTab:Section({Title = "Gravador de sequência", Opened = false})
    rec:Paragraph({Title = "Como usar", Desc = "Inicie, faça a tech no jogo, pare. A sequência é copiada e impressa no console. Cole em K.TECH_SEQ[nome]."})
    rec:Button({Title = "Iniciar gravação", Icon = "repeat", Callback = function() tc.startRecorder() end})
    rec:Button({Title = "Parar e copiar", Icon = "copy", Callback = function() tc.stopRecorder() end})
else
    lockedSection(TechTab, "Techs", "PREMIUM+")
end

-- ===================== Tab Troll =====================

local TrollTab = Window:Tab({Title = "Troll", Icon = "skull"})

if K.canUseUI("PREMIUM") then
    local tr = mods.troll
    local TS = TrollTab:Section({Title = "Controle (PREMIUM+)", Opened = true})
    local selected
    local dropdown
    local function names()
        local out = {}
        for _, p in ipairs(tr.getTrollablePlayers()) do table.insert(out, p.Name) end
        if #out == 0 then out = {"(nenhum alvo permitido)"} end
        return out
    end
    dropdown = TS:Dropdown({
        Title = "Alvo", Values = names(), Value = nil,
        Callback = function(v) selected = game:GetService("Players"):FindFirstChild(v) end,
    })
    TS:Button({Title = "Atualizar lista", Icon = "refresh-cw", Callback = function()
        pcall(function() dropdown:Refresh(names()) end)
    end})
    local actions = {
        {"Fling", "flingPlayer", "tornado"}, {"Kill (fling p/ cima)", "killPlayer", "skull"},
        {"Explodir (local)", "explodePlayer", "bomb"}, {"Jumpscare (local)", "jumpscarePlayer", "ghost"},
        {"Bring (local)", "bringPlayer", "magnet"}, {"Freeze (local)", "freezePlayer", "snowflake"},
        {"Orbitar", "orbitPlayer", "rotate-cw"}, {"Lixeira (local)", "trashcanPlayer", "trash-2"},
        {"Rainbow (local)", "rainbowPlayer", "palette"}, {"Spinbot (local)", "spinbotPlayer", "sparkles"},
        {"Sentar na cabeça", "sitOnHead", "arrow-up"},
    }
    for _, a in ipairs(actions) do
        TS:Button({Title = a[1], Icon = a[3], Callback = function()
            if not selected then K.notify("Troll", "Selecione um alvo.", 3) return end
            callModule(tr, a[2], selected)
        end})
    end
    TS:Button({Title = "Parar tudo (troll)", Icon = "undo", Callback = function() tr.stopAll() end})
    TS:Paragraph({Title = "Alcance dos alvos", Desc = "Você só age sobre jogadores de classe estritamente menor que a sua (detectada por mensagem; sem detecção = FREE)."})
else
    lockedSection(TrollTab, "Troll", "PREMIUM+")
end

-- ===================== Tab Executor =====================

local ExecTab = Window:Tab({Title = "Executor", Icon = "crown"})

if K.canUseUI("EXECUTOR") then
    local ex = mods.executor
    local es = ExecTab:Section({Title = "Executor", Opened = true})
    es:Toggle({Title = "Animações próprias", Icon = "wind", Value = false, Callback = function(v)
        if v then ex.startExecutorAnims() else ex.stopExecutorAnims() end
    end})
    es:Input({Title = "Walk ID", Value = CFG.WalkId, Callback = function(v) ex.setWalkId(v) end})
    es:Input({Title = "Fly ID", Value = CFG.FlyId, Callback = function(v) ex.setFlyId(v) end})
    es:Input({Title = "Idle ID", Value = CFG.IdleId, Callback = function(v) ex.setIdleId(v) end})
    es:Toggle({Title = "Aura", Icon = "sparkles", Value = false, Callback = function(v) ex.createAura(v) end})
    es:Toggle({Title = "Trail", Value = false, Callback = function(v) ex.createTrail(v) end})
    es:Toggle({Title = "Invisibilidade real", Icon = "eye-off", Value = false, Callback = function(v) ex.startRealInvis(v) end})
    es:Button({Title = "Instinct permanente", Icon = "eye", Callback = function() ex.enablePermanentInstinct() end})
    es:Toggle({Title = "Cortes Sukuna nos M1", Icon = "flame", Value = CFG.SukunaM1, Callback = function(v)
        CFG.SukunaM1 = v
        if v then mods.sukuna.startBroadcast() else mods.sukuna.stopBroadcast() end
    end})
    es:Toggle({Title = "Ver VFX de outros", Value = CFG.SukunaVFX, Callback = function(v) CFG.SukunaVFX = v end})
else
    lockedSection(ExecTab, "Executor", "EXECUTOR")
end

-- ===================== Tab Discord =====================

local DiscordTab = Window:Tab({Title = "Discord", Icon = "message-circle"})
do
    local ds = DiscordTab:Section({Title = "Comunidade", Opened = true})
    ds:Paragraph({Title = "Discord", Desc = discordText()})
    ds:Button({Title = "Copiar Discord", Icon = "copy", Callback = copyDiscord})
end

-- ===================== Preview (FREE) =====================

if K.getUIClass() == "FREE" then
    mods.preview.createPreviewTab(Window, WindUI)
end

-- ===================== Class Preview (só EXECUTOR real) =====================

local function reloadUI()
    local src
    local ok = pcall(function() src = game:HttpGet(K.BASE_URL .. "ui.lua?t=" .. os.time()) end)
    if not ok or type(src) ~= "string" then
        K.notify("Kovak", "Falha ao baixar ui.lua.", 5)
        return
    end
    task.defer(function()
        local fn, err = loadstring(src, "=ui")
        if fn then
            local okRun, runErr = pcall(fn)
            if not okRun then K.log("reload ui: " .. tostring(runErr)) end
        else
            K.log("reload ui: " .. tostring(err))
        end
    end)
end
K.reloadUI = reloadUI

local function destroyUI()
    pcall(function() Window:Destroy() end)
    pcall(function() hudGui:Destroy() end)
    K.WindUI = nil
end

K.UI = {destroy = destroyUI}

if K.KEY_CLASS == "EXECUTOR" then
    local PrevTab = Window:Tab({Title = "Class Preview", Icon = "palette"})
    local ps = PrevTab:Section({Title = "Simular classe (só visual)", Opened = true})
    ps:Paragraph({Title = "Aviso", Desc = "Muda apenas o que a UI mostra. Permissões reais continuam as da sua key."})
    local choice = K.getUIClass()
    ps:Dropdown({
        Title = "Classe", Values = {"FREE", "PREMIUM", "VIP", "ADMIN", "EXECUTOR"}, Value = choice,
        Callback = function(v) choice = v end,
    })
    ps:Button({Title = "Aplicar", Icon = "check", Callback = function()
        if choice == "EXECUTOR" then
            pcall(writefile, K.SIMULATE_FILE, "")
            K.SIMULATED_CLASS = nil
        else
            pcall(writefile, K.SIMULATE_FILE, choice)
            K.SIMULATED_CLASS = choice
        end
        destroyUI()
        reloadUI()
    end})
    ps:Button({Title = "Resetar", Icon = "undo", Callback = function()
        pcall(writefile, K.SIMULATE_FILE, "")
        K.SIMULATED_CLASS = nil
        destroyUI()
        reloadUI()
    end})
end

-- ===================== Boas-vindas =====================
-- Imagem de boas-vindas: não fornecida (K.WELCOME_IMAGE nil = sem imagem).

pcall(function()
    local buttons = {{Title = "Copiar Discord", Callback = copyDiscord}, {Title = "Fechar"}}
    WindUI:Popup({
        Title = "Kovak HUB " .. K.VERSION,
        Icon = "crown",
        Content = "Classe atual: " .. tostring(K.getUIClass()) .. "\nDiscord: " .. discordText(),
        Buttons = buttons,
    })
end)

K.notify("Kovak HUB", "Carregado como " .. tostring(K.getUIClass()), 4)
