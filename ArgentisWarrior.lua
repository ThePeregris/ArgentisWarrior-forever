-- [[ Argentis |cff32CD32Warrior|r ]]
-- Author:  ThePeregris
-- Version: 2.1-forever (port do 2.0 para o cliente do WoW Forever)
-- Target:  WoW Forever (UI da familia Mainline, Lua 5.1, Interface 16001)
-- Requires: ArgentisCore 1.13-forever+
--
-- POR QUE A ARQUITETURA MUDOU
-- No Vanilla 1.12 um addon podia chamar CastSpellByName() de dentro de um slash
-- command e decidir a rotacao lendo rage, cooldowns e debuffs. No cliente do
-- Forever (familia Mainline) o lancamento de feiticos so pode partir de codigo
-- SEGURO (macros e botoes seguros), e os dados de combate (aura, vida, poder,
-- cooldown) podem chegar como valores "secret" que o addon nao consegue ler.
--
-- A nova versao gera MACROS com condicionais nativos e as entrega a botoes
-- seguros (SecureActionButtonTemplate, type="macro"). Voce chama cada atalho com
--     /click ArgentisWarriorTank        (Shortcut 1)
--     /click ArgentisWarriorArms        (Shortcut 2)
--     /click ArgentisWarriorFury        (Shortcut 3)
--     /click ArgentisWarriorUtil        (utilidades)
-- A prioridade da rotacao e a ordem das linhas; o que nao esta pronto falha em
-- silencio e o clique cai na proxima linha. Tudo o que dependia de ler rage,
-- buff/debuff, swing timer ou HP% do alvo agora e' feito por modificadores
-- (Shift/Ctrl/Alt) ou deixado a cargo do proprio cooldown/uso do feitico.

Argentis = Argentis or {}
Argentis.Warrior = Argentis.Warrior or {}

local Warrior = Argentis.Warrior
local Core = Argentis.Core
local UI = Argentis.UI

local MACRO_LIMIT = 1000 -- margem de seguranca para o atributo macrotext

-- ==========================================
-- [0] CONFIGURAÇÃO PADRÃO
-- ==========================================
local DEFAULTS = {
    Enabled = true,
    UseItemRack = false,
    Tank = { Enabled = true },
    Arms = { Enabled = true, UseSlam = false },
    Fury = { Enabled = true, AutoWhirlwind = true },
}

local function DB()
    return ArgentisWarDB
end

-- ==========================================
-- [1] GERADOR DE MACROS
-- ==========================================
-- Somente feiticos CONHECIDOS entram na macro: poupa caracteres e evita ruido
-- (ex.: habilidades que ainda nao foram aprendidas ou que nao existem no Forever).
local function Known(spellName)
    return Core.FindSpellId(spellName) ~= nil
end

-- alts = { {condicoes, feitico}, ... }  ->  "/cast [c1] A; [c2] B"
local function CastAlt(lines, alts)
    local parts = {}
    for i = 1, #alts do
        local cond, spell = alts[i][1], alts[i][2]
        if Known(spell) then
            if cond and cond ~= "" then
                parts[#parts + 1] = "[" .. cond .. "] " .. spell
            else
                parts[#parts + 1] = spell
            end
        end
    end
    if #parts > 0 then
        lines[#lines + 1] = "/cast " .. table.concat(parts, "; ")
    end
end

local function Cast(lines, cond, spell)
    CastAlt(lines, { { cond, spell } })
end

-- Charge (fora de combate, alvo hostil): Battle Stance -> Charge.
local function AddOpener(lines)
    CastAlt(lines, {
        { "nocombat,harm,nodead,stance:1", "Charge" },
        { "nocombat,harm,nodead,nostance:1", "Battle Stance" },
    })
end

-- CTRL em combate = Intercept tatico (vai para Berserker Stance se preciso).
local function AddIntercept(lines)
    CastAlt(lines, {
        { "combat,mod:ctrl,harm,nodead,stance:3", "Intercept" },
        { "combat,mod:ctrl,nostance:3", "Berserker Stance" },
    })
end

-- ALT = AoE (Sweeping Strikes + Thunder Clap em Battle; Whirlwind + Cleave em Berserker).
local function AddAoE(lines)
    Cast(lines, "mod:alt,stance:1", "Sweeping Strikes")
    Cast(lines, "mod:alt,stance:1", "Thunder Clap")
    Cast(lines, "mod:alt,stance:1", "Berserker Stance")
    Cast(lines, "mod:alt,stance:3", "Whirlwind")
    Cast(lines, "mod:alt,stance:3", "Cleave")
end

local Builders = {}

-- Shortcut 1 - Tank
-- Shift = Taunt | Alt = Heroic Strike (dump de rage, sob demanda) | Ctrl = Intercept
function Builders.Tank()
    local lines = { "#showtooltip", "/startattack" }
    AddOpener(lines)
    AddIntercept(lines)
    Cast(lines, "combat,nomod:ctrl,nostance:2", "Defensive Stance")
    Cast(lines, "combat", "Bloodrage")
    Cast(lines, "mod:shift", "Taunt")
    Cast(lines, nil, "Shield Slam")
    Cast(lines, nil, "Revenge")
    Cast(lines, nil, "Concussion Blow")
    Cast(lines, nil, "Victory Rush")
    Cast(lines, nil, "Sunder Armor")
    Cast(lines, "mod:alt", "Heroic Strike")
    return table.concat(lines, "\n")
end

-- Shortcut 2 - Arms
-- Shift = Rend + Heroic Strike | Alt = AoE | Ctrl = Intercept
function Builders.Arms()
    local db = DB()
    local lines = { "#showtooltip", "/startattack" }
    AddOpener(lines)
    AddIntercept(lines)
    Cast(lines, "combat,nomod:ctrl,nomod:alt,nostance:1", "Battle Stance")
    Cast(lines, "combat", "Bloodrage")
    Cast(lines, nil, "Victory Rush")
    AddAoE(lines)
    Cast(lines, "nomod:alt", "Execute")
    Cast(lines, "nomod:alt", "Overpower")
    Cast(lines, "nomod:alt", "Mortal Strike")
    Cast(lines, "nomod:alt", "Bloodthirst")
    Cast(lines, "nomod:alt", "Master Strike")
    if db and db.Arms and db.Arms.UseSlam then
        Cast(lines, "nomod:alt", "Slam")
    end
    Cast(lines, "mod:shift", "Rend")
    Cast(lines, "mod:shift", "Heroic Strike")
    return table.concat(lines, "\n")
end

-- Shortcut 3 - Fury
-- Shift = Heroic Strike | Alt = AoE | Ctrl = Intercept
function Builders.Fury()
    local db = DB()
    local lines = { "#showtooltip", "/startattack" }
    AddOpener(lines)
    AddIntercept(lines)
    Cast(lines, "combat,nomod:ctrl,nostance:3", "Berserker Stance")
    Cast(lines, "combat", "Bloodrage")
    Cast(lines, "combat", "Berserker Rage")
    Cast(lines, nil, "Victory Rush")
    AddAoE(lines)
    Cast(lines, "nomod:alt", "Execute")
    Cast(lines, "nomod:alt", "Bloodthirst")
    Cast(lines, "nomod:alt", "Mortal Strike")
    Cast(lines, "nomod:alt", "Master Strike")
    if db and db.Fury and db.Fury.AutoWhirlwind then
        Cast(lines, "nomod:alt", "Whirlwind")
    end
    Cast(lines, "mod:shift", "Heroic Strike")
    return table.concat(lines, "\n")
end

-- Utilidades (substitui as checagens de buff/debuff do 2.0, que nao existem em macro):
-- sem modificador = Battle Shout | Shift = Shield Block | Ctrl = Demoralizing Shout | Alt = Thunder Clap
function Builders.Util()
    local lines = { "#showtooltip" }
    CastAlt(lines, {
        { "mod:shift", "Shield Block" },
        { "mod:ctrl", "Demoralizing Shout" },
        { "mod:alt", "Thunder Clap" },
        { nil, "Battle Shout" },
    })
    return table.concat(lines, "\n")
end

-- ==========================================
-- [2] BOTÕES SEGUROS
-- ==========================================
local ButtonNames = {
    Tank = "ArgentisWarriorTank",
    Arms = "ArgentisWarriorArms",
    Fury = "ArgentisWarriorFury",
    Util = "ArgentisWarriorUtil",
}

local Buttons = {}
local pendingRebuild = false

local function EnsureButton(key)
    if Buttons[key] then return Buttons[key] end
    local btn = CreateFrame("Button", ButtonNames[key], UIParent, "SecureActionButtonTemplate")
    btn:SetSize(1, 1)
    btn:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", -10, -10)
    btn:RegisterForClicks("AnyUp") -- /click usa o clique "up" por padrão
    btn:SetAttribute("type", "macro")
    Buttons[key] = btn
    return btn
end

local function ModuleEnabled(key)
    local db = DB()
    if not db or not db.Enabled then return false end
    if key == "Util" then return true end
    return db[key] and db[key].Enabled
end

Warrior.MacroText = {}

-- Atributos de botoes seguros so podem ser alterados FORA de combate.
function Warrior.RebuildMacros()
    if not DB() then return end
    if InCombatLockdown() then
        pendingRebuild = true
        return
    end
    pendingRebuild = false
    for key, builder in pairs(Builders) do
        local text = builder()
        if #text > MACRO_LIMIT then
            DEFAULT_CHAT_FRAME:AddMessage("|cff355E3B[Argentis Warrior]|r Macro " .. key ..
                " ficou grande demais (" .. #text .. " caracteres); desative opções para reduzi-la.")
        end
        Warrior.MacroText[key] = text
        local btn = EnsureButton(key)
        if ModuleEnabled(key) then
            btn:SetAttribute("macrotext", text)
        else
            btn:SetAttribute("macrotext", "")
        end
    end
end

-- ==========================================
-- [3] ITEMRACK (OPCIONAL) - TROCA DE SET AO MUDAR DE STANCE
-- ==========================================
-- Antes a troca de set acontecia dentro da rotacao. Agora ela segue a stance
-- ativa, fora de combate: Battle = TH, Defensive = WS, Berserker = DW.
local StanceSets = { [1] = "TH", [2] = "WS", [3] = "DW" }

local function Warrior_GetStance()
    for i = 1, 3 do
        local _, isActive = GetShapeshiftFormInfo(i)
        if isActive then return i end
    end
    return nil
end

local function Warrior_EquipSet(setName)
    local db = DB()
    if not db or not db.UseItemRack or not setName then return end
    if InCombatLockdown() or UnitAffectingCombat("player") then return end

    local EquipFunc = nil
    if ItemRack and type(ItemRack.EquipSet) == "function" then
        EquipFunc = ItemRack.EquipSet
    elseif type(ItemRack_EquipSet) == "function" then
        EquipFunc = ItemRack_EquipSet
    end
    if not EquipFunc then return end
    pcall(EquipFunc, setName)
end

-- ==========================================
-- [4] ALERTA PERSISTENTE - SUNDER 4/5 STACKS (SOMENTE LEITURA)
-- ==========================================
local SunderAlert = CreateFrame("Frame", "ArgentisWarrior_SunderAlert", UIParent)
SunderAlert:SetSize(320, 24)
SunderAlert:SetPoint("TOP", UIParent, "TOP", 0, -150)
SunderAlert:Hide()

local SunderAlertText = SunderAlert:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
SunderAlertText:SetAllPoints(SunderAlert)
SunderAlertText:SetText("|cffffcc00Sunder 4/5 - considere trocar de rotação!|r")

-- O alerta so informa; nao lanca nada. Em contextos restritos o Core devolve 0 e o alerta some.
local function UpdateSunderAlert()
    local db = DB()
    if not db or not db.Enabled or not db.Tank or not db.Tank.Enabled then
        SunderAlert:Hide()
        return
    end
    if Warrior_GetStance() == 2 and UnitExists("target") and Core.GetDebuffStacks("target", "Sunder Armor") == 4 then
        SunderAlert:Show()
    else
        SunderAlert:Hide()
    end
end

-- ==========================================
-- [5] SLASH COMMANDS
-- ==========================================
local ShortcutByCommand = {
    agwar1 = "Tank", agwar2 = "Arms", agwar3 = "Fury",
}

local function PrintClickHelp(key)
    DEFAULT_CHAT_FRAME:AddMessage("|cff355E3B[Argentis Warrior]|r Crie uma macro com: |cffffffff/click " .. ButtonNames[key] .. "|r")
end

-- /agwar1..3 foram descontinuados: um slash command de addon nao pode lancar feiticos no Forever.
SLASH_AGWART1 = "/agwar1"; SlashCmdList["AGWART"] = function() PrintClickHelp("Tank") end
SLASH_AGWARA1 = "/agwar2"; SlashCmdList["AGWARA"] = function() PrintClickHelp("Arms") end
SLASH_AGWARF1 = "/agwar3"; SlashCmdList["AGWARF"] = function() PrintClickHelp("Fury") end

-- /agwar [tank|arms|fury|util] imprime a macro gerada no chat (para copiar).
SLASH_AGWAR1 = "/agwar"
SlashCmdList["AGWAR"] = function(msg)
    msg = string.lower(msg or "")
    local map = { tank = "Tank", arms = "Arms", fury = "Fury", util = "Util" }
    local key = map[msg]
    if not key then
        DEFAULT_CHAT_FRAME:AddMessage("|cff355E3B[Argentis Warrior]|r Uso: /agwar tank | arms | fury | util")
        return
    end
    Warrior.RebuildMacros()
    PrintClickHelp(key)
    for line in string.gmatch((Warrior.MacroText[key] or "") .. "\n", "([^\n]*)\n") do
        DEFAULT_CHAT_FRAME:AddMessage("  " .. line)
    end
end

-- ==========================================
-- [6] PAINEL DE CONFIGURAÇÃO ("/ag warrior")
-- ==========================================
local function MacroPreview(content, key, y)
    local box = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box:SetPoint("TOPLEFT", content, "TOPLEFT", 4, y)
    box:SetWidth(380)
    box:SetJustifyH("LEFT")
    box:SetText("|cffffcc00Macro gerada|r  (|cffffffff/click " .. ButtonNames[key] .. "|r)\n|cffffffff/agwar " ..
        string.lower(key) .. "|r imprime o texto no chat.")
    return box
end

local function BuildGeneralTab(content, db)
    UI.CreateToggle(content, "ArgentisWarrior_EnabledCheck", "Módulo Ativo", 4, -4,
        function() return db.Enabled end,
        function(v) db.Enabled = v; Warrior.RebuildMacros(); UpdateSunderAlert() end)

    UI.CreateToggle(content, "ArgentisWarrior_ItemRackCheck", "Usar ItemRack (troca por stance, fora de combate)", 4, -28,
        function() return db.UseItemRack end,
        function(v) db.UseItemRack = v end)

    local rackInfo = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rackInfo:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -52)
    rackInfo:SetWidth(380)
    rackInfo:SetJustifyH("LEFT")
    rackInfo:SetText(
        "Os sets no ItemRack precisam ter esses nomes exatos:\n" ..
        "|cffffffffTH|r = Two-Hand (Battle Stance)\n" ..
        "|cffffffffDW|r = Dual Wield (Berserker Stance)\n" ..
        "|cffffffffWS|r = Weapon + Shield (Defensive Stance)"
    )

    local info = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    info:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -124)
    info:SetWidth(380)
    info:SetJustifyH("LEFT")
    info:SetText(
        "|cffffcc00Como usar|r\nCrie uma macro por atalho e coloque-a na barra:\n" ..
        "|cffffffff/click ArgentisWarriorTank|r  (Shortcut 1)\n" ..
        "|cffffffff/click ArgentisWarriorArms|r  (Shortcut 2)\n" ..
        "|cffffffff/click ArgentisWarriorFury|r  (Shortcut 3)\n" ..
        "|cffffffff/click ArgentisWarriorUtil|r  (Battle Shout / Shield Block / Demo Shout / Thunder Clap)\n\n" ..
        "CTRL em combate = Intercept tático. ALT = AoE (Arms/Fury)."
    )
end

local function BuildShortcut1Tab(content, db)
    UI.CreateToggle(content, "ArgentisWarrior_TankEnabledCheck", "Ativo", 4, -4,
        function() return db.Tank.Enabled end,
        function(v) db.Tank.Enabled = v; Warrior.RebuildMacros(); UpdateSunderAlert() end)

    MacroPreview(content, "Tank", -34)

    local rotation = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rotation:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -80)
    rotation:SetWidth(380)
    rotation:SetJustifyH("LEFT")
    rotation:SetText(
        "|cffffcc00Prioridade (Tank)|r\n" ..
        "Charge (fora de combate) > Intercept (CTRL) > Defensive Stance > Bloodrage > " ..
        "Taunt (SHIFT) > Shield Slam > Revenge > Concussion Blow > Victory Rush > " ..
        "Sunder Armor > Heroic Strike (ALT).\n\n" ..
        "Rage mínima, Taunt automático e Shield Block/Demoralizing Shout por buff não " ..
        "existem mais: use a macro Util. Alerta de Sunder 4/5 continua ativo."
    )
end

local function BuildShortcut2Tab(content, db)
    UI.CreateToggle(content, "ArgentisWarrior_ArmsEnabledCheck", "Ativo", 4, -4,
        function() return db.Arms.Enabled end,
        function(v) db.Arms.Enabled = v; Warrior.RebuildMacros() end)

    UI.CreateToggle(content, "ArgentisWarrior_ArmsSlamCheck", "Incluir Slam na rotação", 4, -28,
        function() return db.Arms.UseSlam end,
        function(v) db.Arms.UseSlam = v; Warrior.RebuildMacros() end)

    MacroPreview(content, "Arms", -60)

    local rotation = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rotation:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -104)
    rotation:SetWidth(380)
    rotation:SetJustifyH("LEFT")
    rotation:SetText(
        "|cffffcc00Prioridade (Arms)|r\n" ..
        "Charge > Intercept (CTRL) > Battle Stance > Victory Rush > Execute > Overpower > " ..
        "Mortal Strike/Bloodthirst > Master Strike (> Slam, se ativo).\n" ..
        "SHIFT = Rend + Heroic Strike | ALT = AoE (Sweeping Strikes + Thunder Clap).\n\n" ..
        "Execute e Overpower só saem quando estão disponíveis, então o limite de HP% e o " ..
        "timing de dodge não precisam mais de configuração. Slam sem swing timer pode " ..
        "atrasar seus golpes (por isso vem desligado)."
    )
end

local function BuildShortcut3Tab(content, db)
    UI.CreateToggle(content, "ArgentisWarrior_FuryEnabledCheck", "Ativo", 4, -4,
        function() return db.Fury.Enabled end,
        function(v) db.Fury.Enabled = v; Warrior.RebuildMacros() end)

    UI.CreateToggle(content, "ArgentisWarrior_FuryWhirlwindCheck", "Usar Whirlwind na rotação", 4, -28,
        function() return db.Fury.AutoWhirlwind end,
        function(v) db.Fury.AutoWhirlwind = v; Warrior.RebuildMacros() end)

    MacroPreview(content, "Fury", -60)

    local rotation = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    rotation:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -104)
    rotation:SetWidth(380)
    rotation:SetJustifyH("LEFT")
    rotation:SetText(
        "|cffffcc00Prioridade (Fury)|r\n" ..
        "Charge > Intercept (CTRL) > Berserker Stance > Bloodrage > Berserker Rage > " ..
        "Victory Rush > Execute > Bloodthirst/Mortal Strike > Master Strike > Whirlwind.\n" ..
        "SHIFT = Heroic Strike | ALT = AoE (Whirlwind + Cleave).\n\n" ..
        "O dump de rage por limite foi trocado pelo SHIFT: uma macro não consegue ler a rage."
    )
end

local warriorPanel = nil
local function ToggleWarriorPanel()
    if not warriorPanel then
        warriorPanel = UI.CreatePanel("Argentis Warrior", ArgentisWarDB, {
            { title = "Geral",      build = BuildGeneralTab },
            { title = "Shortcut 1", build = BuildShortcut1Tab },
            { title = "Shortcut 2", build = BuildShortcut2Tab },
            { title = "Shortcut 3", build = BuildShortcut3Tab }
        })
    end
    UI.TogglePanel(warriorPanel)
end

-- ==========================================
-- [7] INIT
-- ==========================================
local loadFrame = CreateFrame("Frame")
loadFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
loadFrame:RegisterEvent("SPELLS_CHANGED")
loadFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
loadFrame:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
loadFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
loadFrame:RegisterEvent("UNIT_AURA")

loadFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_ENTERING_WORLD" then
        ArgentisWarDB = ArgentisWarDB or {}
        Core.ApplyDefaults(ArgentisWarDB, DEFAULTS)

        Core.RegisterPanelCommand("warrior", ToggleWarriorPanel)
        Core.RegisterModuleCommand("ArgentisWarrior", "/ag warrior")

        local _, class = UnitClass("player")
        if class ~= "WARRIOR" then
            DEFAULT_CHAT_FRAME:AddMessage("|cff355E3B[Argentis Warrior]|r Este personagem não é Warrior; os botões não foram criados.")
            return
        end

        Warrior.RebuildMacros()
        DEFAULT_CHAT_FRAME:AddMessage("|cff355E3B[Argentis Warrior]|r v2.1-forever Loaded.")
        DEFAULT_CHAT_FRAME:AddMessage("|cff355E3B[Argentis Warrior]|r Configuração: |cffffffff/ag warrior|r  Uso: |cffffffff/click ArgentisWarriorArms|r")

    elseif not DB() then
        return

    elseif event == "SPELLS_CHANGED" then
        local _, class = UnitClass("player")
        if class == "WARRIOR" then Warrior.RebuildMacros() end

    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingRebuild then Warrior.RebuildMacros() end
        UpdateSunderAlert()

    elseif event == "UPDATE_SHAPESHIFT_FORM" then
        local stance = Warrior_GetStance()
        if stance then Warrior_EquipSet(StanceSets[stance]) end
        UpdateSunderAlert()

    elseif event == "PLAYER_TARGET_CHANGED" then
        UpdateSunderAlert()

    elseif event == "UNIT_AURA" then
        local unit = ...
        if unit == "target" then UpdateSunderAlert() end
    end
end)
