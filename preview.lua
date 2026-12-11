-- Kovak HUB v19 - preview
-- Tab "Premium Preview" (só para FREE), popup de feature bloqueada e tela de key.
-- Os popups/key são ScreenGui próprios (não dependem da API do WindUI).
-- Distribuição de features por tier é decisão deste projeto (a spec não lista cada uma).

local K = shared.Kovak
local S = {}
K.mods.preview = S

local TweenService = K.Services.TweenService

S.LOCKED_FEATURES = {
    {name = "Hitbox Expander", desc = "Aumenta a hitbox dos inimigos próximos.", tier = "PREMIUM"},
    {name = "Underground", desc = "Fica abaixo do mapa com void desativado.", tier = "PREMIUM"},
    {name = "Under Enemy", desc = "Gruda abaixo do inimigo mais próximo.", tier = "PREMIUM"},
    {name = "Desync", desc = "Atraso de replicação de entrada.", tier = "PREMIUM"},
    {name = "Dash Techs", desc = "Tab de techs (14 techs + gravador).", tier = "PREMIUM"},
    {name = "Troll (alvos FREE)", desc = "Ações contra jogadores de classe menor.", tier = "PREMIUM"},
    {name = "Instinct", desc = "Realce visual dos inimigos e ataques.", tier = "VIP"},
    {name = "Dash TP", desc = "Dash automático até o inimigo distante.", tier = "VIP"},
    {name = "M1 Punish", desc = "M1 após o fim do ataque inimigo.", tier = "VIP"},
    {name = "Auto Rotation", desc = "Gira para o inimigo mais próximo.", tier = "VIP"},
    {name = "Aerial Uppercut", desc = "Sequência aérea automática.", tier = "VIP"},
    {name = "Instant Downslam", desc = "Sequência de downslam automática.", tier = "VIP"},
    {name = "Auto Farm", desc = "Persegue e ataca inimigos.", tier = "ADMIN"},
    {name = "Auto Kill", desc = "Trava no inimigo de menor vida.", tier = "ADMIN"},
    {name = "Auto Ult", desc = "Usa a ultimate quando pronta.", tier = "ADMIN"},
    {name = "Auto Awakening", desc = "Ativa o awakening quando pronto.", tier = "ADMIN"},
    {name = "Auto Skill", desc = "Rotaciona as skills 1 a 4.", tier = "ADMIN"},
    {name = "Executor Tab", desc = "Animações, aura, trail, invis, Sukuna.", tier = "EXECUTOR"},
}

local function newGui(name)
    local gui = Instance.new("ScreenGui")
    gui.Name = name
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 1000
    gui.Parent = K.getGuiParent()
    return gui
end

local function panel(gui, w, h)
    local f = K.createFrame(gui, {
        Size = UDim2.fromOffset(w, h),
        Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2),
        BackgroundColor3 = Color3.fromRGB(24, 24, 32),
    })
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
    return f
end

local function styledButton(parent, text, pos, size, color)
    local b = K.createButton(parent, {
        Text = text, Position = pos, Size = size, BackgroundColor3 = color,
    })
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local function copyDiscord()
    if not K.DISCORD_INVITE then
        K.notify("Kovak", "Convite do Discord não configurado (K.DISCORD_INVITE).", 5)
        return
    end
    if K.copyText(K.DISCORD_INVITE) then
        K.notify("Kovak", "Discord copiado.", 3)
    else
        K.notify("Kovak", "Seu executor não tem setclipboard. Link: " .. K.DISCORD_INVITE, 8)
    end
end

-- Tela de key. Sem onDone: bloqueia até validar/cancelar e retorna a classe (ou nil).
function S.showKeyInput(windui, onDone)
    local done = Instance.new("BindableEvent")
    local gui = newGui("KovakKeyInput")
    local f = panel(gui, 380, 210)
    K.createLabel(f, {
        Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 10),
        Text = "Kovak HUB: insira sua key", Font = Enum.Font.GothamBold, TextSize = 18,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -20, 0, 38)
    box.Position = UDim2.fromOffset(10, 55)
    box.BackgroundColor3 = Color3.fromRGB(38, 38, 50)
    box.TextColor3 = Color3.new(1, 1, 1)
    box.PlaceholderText = "Key"
    box.Text = ""
    box.ClearTextOnFocus = false
    box.Font = Enum.Font.Gotham
    box.TextSize = 15
    box.Parent = f
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
    local status = K.createLabel(f, {
        Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 100),
        Text = "", TextSize = 13, TextColor3 = Color3.fromRGB(255, 90, 90),
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    local ok = styledButton(f, "Confirmar", UDim2.fromOffset(10, 135), UDim2.fromOffset(170, 36), Color3.fromRGB(60, 140, 90))
    local cancel = styledButton(f, "Cancelar", UDim2.fromOffset(200, 135), UDim2.fromOffset(170, 36), Color3.fromRGB(110, 110, 125))
    local discord = styledButton(f, "Copiar Discord", UDim2.fromOffset(10, 175), UDim2.fromOffset(360, 26), Color3.fromRGB(80, 90, 200))

    local result
    local function finish(class)
        result = class
        gui:Destroy()
        done:Fire()
    end

    ok.MouseButton1Click:Connect(function()
        local class = K.setKey(box.Text)
        if class then
            finish(class)
        else
            status.Text = "Key inválida."
            local base = f.Position
            for i = 1, 6 do
                local dx = (i % 2 == 0) and 8 or -8
                TweenService:Create(f, TweenInfo.new(0.04), {
                    Position = UDim2.new(base.X.Scale, base.X.Offset + dx, base.Y.Scale, base.Y.Offset),
                }):Play()
                task.wait(0.045)
            end
            f.Position = base
        end
    end)
    cancel.MouseButton1Click:Connect(function() finish(nil) end)
    discord.MouseButton1Click:Connect(copyDiscord)

    if onDone then
        task.spawn(function()
            done.Event:Wait()
            onDone(result)
        end)
        return nil
    end
    done.Event:Wait()
    return result
end

function S.showLockedPopup(featureName, requiredTier, windui)
    local gui = newGui("KovakLockedPopup")
    local f = panel(gui, 360, 200)
    local color = K.ClassColors[requiredTier] or Color3.new(1, 1, 1)
    K.createLabel(f, {
        Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 10),
        Text = featureName .. " (bloqueado)", Font = Enum.Font.GothamBold, TextSize = 18,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    K.createLabel(f, {
        Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 45),
        Text = "Disponível a partir da classe " .. requiredTier .. ".", TextColor3 = color,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    })
    local b1 = styledButton(f, "Copiar Discord", UDim2.fromOffset(10, 100), UDim2.fromOffset(340, 32), Color3.fromRGB(80, 90, 200))
    local b2 = styledButton(f, "Redeem Key", UDim2.fromOffset(10, 140), UDim2.fromOffset(165, 32), Color3.fromRGB(60, 140, 90))
    local b3 = styledButton(f, "Fechar", UDim2.fromOffset(185, 140), UDim2.fromOffset(165, 32), Color3.fromRGB(110, 110, 125))
    b1.MouseButton1Click:Connect(copyDiscord)
    b2.MouseButton1Click:Connect(function()
        gui:Destroy()
        S.showKeyInput(windui, function(class)
            if class then
                K.broadcastTier()
                K.notify("Kovak", "Classe atual: " .. class, 4)
                if K.reloadUI then K.reloadUI() end
            end
        end)
    end)
    b3.MouseButton1Click:Connect(function() gui:Destroy() end)
end

-- Só existe para FREE. Retorna a tab ou nil.
function S.createPreviewTab(window, windui)
    if K.getUIClass() ~= "FREE" then return nil end
    local tab = window:Tab({Title = "Premium Preview", Icon = "star"})
    for _, tier in ipairs({"PREMIUM", "VIP", "ADMIN", "EXECUTOR"}) do
        local sec = tab:Section({Title = "Classe " .. tier, Opened = tier == "PREMIUM"})
        for _, feat in ipairs(S.LOCKED_FEATURES) do
            if feat.tier == tier then
                sec:Button({
                    Title = feat.name, Desc = feat.desc, Icon = "lock",
                    Callback = function() S.showLockedPopup(feat.name, feat.tier, windui) end,
                })
            end
        end
    end
    return tab
end

function S.stopAll()
    local parent = K.getGuiParent()
    for _, n in ipairs({"KovakKeyInput", "KovakLockedPopup"}) do
        local g = parent:FindFirstChild(n)
        if g then g:Destroy() end
    end
end

return S
