-- Kovak HUB v19 - techs
-- Runner de sequências de input. Estado de cada tech:
--   * DERIVADA DO NOME (LoopDash, Micro, Backdash, ShiftLockLoop): padrão
--     montado a partir do nome + parâmetros do CFG. NÃO confirmado no jogo.
--   * NÃO DEFINIDA (as outras 10): a sequência real não foi fornecida.
--     Grave a tech com S.startRecorder() / S.stopRecorder() (imprime e copia a
--     sequência) e cole em K.TECH_SEQ["Nome"] ou use S.setSequence(nome, seq).
-- Formato dos passos: ver K.runSequence em utils.lua.
-- Todos os tempos usam K.techWait (multiplicado por CFG.TechDelayMul).

local K = shared.Kovak
local S = {}
K.mods.techs = S

local CFG = K.CFG
local UIS = K.Services.UserInputService

local running = false

K.TECH_SEQ = K.TECH_SEQ or {
    Oreo = nil, King = nil, Supa = nil, Twisted = nil, Uppercut = nil,
    Kiba = nil, Humbled = nil, InstantLee = nil, InstantLethal = nil,
    TrueM1Reset = nil,
}

local TECH_NAMES = {
    "Oreo", "King", "Supa", "LoopDash", "Micro", "Backdash", "Twisted",
    "Uppercut", "Kiba", "Humbled", "InstantLee", "InstantLethal",
    "ShiftLockLoop", "TrueM1Reset",
}

-- Techs derivadas do nome: funções (usam K.dash/K.techWait/K.m1/K.fireQ)
local derived = {
    LoopDash = function()
        for _ = 1, CFG.LoopDashCount do
            if K.seqCancel then return end
            K.dash("fwd")
            K.techWait(CFG.LoopDashDelay)
        end
    end,
    Micro = function()
        K.dash("fwd")
        K.techWait(CFG.MicroDashDelay)
        K.dash("back")
        K.techWait(CFG.MicroDashDelay)
        K.dash("fwd")
    end,
    Backdash = function()
        K.m1()
        K.techWait(CFG.BackdashDelay)
        K.dash("back")
    end,
    ShiftLockLoop = function()
        for _ = 1, CFG.LoopDashCount do
            if K.seqCancel then return end
            K.key(Enum.KeyCode.LeftShift)
            K.techWait(CFG.LoopDashDelay / 2)
            K.fireQ("fwd")
            K.techWait(CFG.LoopDashDelay / 2)
        end
    end,
}

local function runTech(name)
    if running then return false end
    local fn = derived[name]
    local seq = K.TECH_SEQ[name]
    if not fn and not seq then
        K.notify("Techs", name .. ": sequência não definida. Use o gravador (startRecorder) ou K.TECH_SEQ." .. name .. ".", 6)
        return false
    end
    running = true
    K.seqCancel = false
    task.spawn(function()
        local ok, err = pcall(function()
            if fn then fn() else K.runSequence(seq) end
        end)
        if not ok then K.log("tech " .. name .. ": " .. tostring(err)) end
        running = false
    end)
    return true
end

function S.startOreo() return runTech("Oreo") end
function S.startKing() return runTech("King") end
function S.startSupa() return runTech("Supa") end
function S.startLoopDash() return runTech("LoopDash") end
function S.startMicro() return runTech("Micro") end
function S.startBackdash() return runTech("Backdash") end
function S.startTwisted() return runTech("Twisted") end
function S.startUppercut() return runTech("Uppercut") end
function S.startKiba() return runTech("Kiba") end
function S.startHumbled() return runTech("Humbled") end
function S.startInstantLee() return runTech("InstantLee") end
function S.startInstantLethal() return runTech("InstantLethal") end
function S.startShiftLockLoop() return runTech("ShiftLockLoop") end
function S.startTrueM1Reset() return runTech("TrueM1Reset") end

function S.cancel()
    K.seqCancel = true
end

function S.isRunning()
    return running
end

function S.setSequence(name, seq)
    if type(seq) ~= "table" then return false end
    K.TECH_SEQ[name] = seq
    return true
end

function S.listUnsetTechs()
    local out = {}
    for _, n in ipairs(TECH_NAMES) do
        if not derived[n] and not K.TECH_SEQ[n] then table.insert(out, n) end
    end
    return out
end

-- ===================== Auto-tech: uppercut dispara Oreo =====================
-- Depende de K.UPPERCUT_ANIMS (não definido por padrão): sem IDs, nunca dispara.

local autoHandler

function S.startAutoUppercutTech()
    if autoHandler then K.off("UPPERCUT", autoHandler) end
    if next(K.UPPERCUT_ANIMS) == nil then
        K.notify("Techs", "AutoUppercutTech: K.UPPERCUT_ANIMS vazio, nunca vai disparar.", 6)
    end
    autoHandler = function()
        K.techWait(CFG.OreoStart)
        runTech("Oreo")
    end
    K.on("UPPERCUT", autoHandler)
end

function S.stopAutoUppercutTech()
    if autoHandler then K.off("UPPERCUT", autoHandler) autoHandler = nil end
end

-- ===================== Configs =====================

function S.setOreoStart(v) CFG.OreoStart = tonumber(v) or CFG.OreoStart end
function S.setOreoWait(v) CFG.OreoWait = tonumber(v) or CFG.OreoWait end
function S.setKingDelay(v) CFG.KingDelay = tonumber(v) or CFG.KingDelay end
function S.setSupaDelay(v) CFG.SupaDelay = tonumber(v) or CFG.SupaDelay end
function S.setTechDelayMul(v) CFG.TechDelayMul = K.clamp(tonumber(v) or 1, 0.1, 5) end
function S.setLoopDashCount(v) CFG.LoopDashCount = K.clamp(math.floor(tonumber(v) or 5), 1, 50) end
function S.setLoopDashDelay(v) CFG.LoopDashDelay = tonumber(v) or CFG.LoopDashDelay end
function S.setMicroDashDelay(v) CFG.MicroDashDelay = tonumber(v) or CFG.MicroDashDelay end
function S.setBackdashDelay(v) CFG.BackdashDelay = tonumber(v) or CFG.BackdashDelay end

-- ===================== Gravador de sequência =====================
-- Grave a tech uma vez no jogo; o resultado é uma tabela Lua pronta para colar.

local recording, recLast, recSteps, recConn

local KEY_NAMES = {}
for _, k in ipairs({"Q", "W", "A", "S", "D", "F", "G", "R", "E", "Space", "LeftShift",
    "One", "Two", "Three", "Four"}) do
    KEY_NAMES[Enum.KeyCode[k]] = k
end

local function recPush(step)
    local now = tick()
    if recLast and #recSteps > 0 then
        table.insert(recSteps, {"wait", K.round(now - recLast, 3)})
    end
    recLast = now
    table.insert(recSteps, step)
end

function S.startRecorder()
    if recording then return end
    recording, recLast, recSteps = true, nil, {}
    recConn = UIS.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            recPush({"m1"})
        elseif input.UserInputType == Enum.UserInputType.Keyboard then
            local n = KEY_NAMES[input.KeyCode]
            if n then recPush({"key", n}) end
        end
    end)
    K.notify("Techs", "Gravando inputs... chame stopRecorder() ao terminar.", 4)
end

function S.stopRecorder()
    if not recording then return nil end
    recording = false
    if recConn then recConn:Disconnect() recConn = nil end
    local parts = {}
    for _, st in ipairs(recSteps) do
        local items = {}
        for _, v in ipairs(st) do
            table.insert(items, type(v) == "string" and string.format("%q", v) or tostring(v))
        end
        table.insert(parts, "{" .. table.concat(items, ",") .. "}")
    end
    local text = "{" .. table.concat(parts, ",") .. "}"
    K.copyText(text)
    K.log("Sequência gravada: " .. text)
    return text
end

function S.stopAll()
    S.cancel()
    S.stopAutoUppercutTech()
    if recording then S.stopRecorder() end
    running = false
end

return S
