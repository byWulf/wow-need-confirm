-- Need Confirm: asks "are you sure?" before a Need roll on group loot.
-- Optionally (off by default) it also skips Blizzard's bind-on-pickup question
-- for Greed rolls, see the end of the file.
--
-- Instead of hooking a specific loot frame, the global RollOnLoot is wrapped.
-- That catches the Blizzard group loot frame as well as any other roll UI,
-- no matter how the frame is built. RollOnLoot is not protected, so
-- replacing it does not block anything.

local ADDON_NAME = ...

local ROLL_NEED = 1
local ROLL_GREED = 2
local POPUP = "NEEDCONFIRM_ROLL"

-- {need} is replaced with the client's own word for Need (global NEED),
-- %s with the item link.
local TEXTS = {
    enUS = "Really roll {need} on\n%s?",
    deDE = "Wirklich auf {need} würfeln für\n%s?",
    frFR = "Voulez-vous vraiment choisir {need} pour\n%s ?",
    esES = "¿Seguro que quieres tirar {need} por\n%s?",
    esMX = "¿Seguro que quieres tirar {need} por\n%s?",
    itIT = "Vuoi davvero tirare {need} per\n%s?",
    ptBR = "Quer mesmo rolar {need} para\n%s?",
    ruRU = "Точно выбрать «{need}» для\n%s?",
    koKR = "%s\n정말 {need}을(를) 선택하시겠습니까?",
    zhCN = "确定要对\n%s\n选择{need}吗？",
    zhTW = "確定要對\n%s\n選擇{need}嗎？",
}

-- Only used if the client has no global NEED string.
local NEED_WORDS = {
    enUS = "Need",
    deDE = "Bedarf",
    frFR = "Besoin",
    esES = "Necesidad",
    esMX = "Necesidad",
    itIT = "Necessità",
    ptBR = "Necessidade",
    ruRU = "Мне это нужно",
    koKR = "입찰",
    zhCN = "需求",
    zhTW = "需求",
}

-- Options page: label and tooltip of the Greed option. {greed} is replaced with
-- the client's own word for Greed (global GREED).
local GREED_OPTION = {
    enUS = {
        "Skip the confirmation for {greed}",
        "Rolling {greed} on an item that binds when picked up no longer asks whether you are sure. All other rolls still ask.",
    },
    deDE = {
        "Bestätigung bei {greed} überspringen",
        "Beim Würfeln auf {greed} kommt für Gegenstände, die beim Aufheben gebunden werden, keine Nachfrage mehr. Bei allen anderen Würfen wird weiterhin gefragt.",
    },
    frFR = {
        "Ignorer la confirmation pour {greed}",
        "Choisir {greed} pour un objet lié quand ramassé ne demande plus de confirmation. Tous les autres jets la demandent toujours.",
    },
    esES = {
        "Omitir la confirmación para {greed}",
        "Al elegir {greed} por un objeto que se liga al recogerlo ya no se pide confirmación. Las demás tiradas la siguen pidiendo.",
    },
    itIT = {
        "Salta la conferma per {greed}",
        "Scegliendo {greed} per un oggetto che si vincola alla raccolta non viene più chiesta conferma. Per tutti gli altri tiri viene ancora chiesta.",
    },
    ptBR = {
        "Pular a confirmação para {greed}",
        "Ao escolher {greed} para um item que se vincula ao ser coletado, a confirmação não é mais pedida. As outras rolagens continuam pedindo.",
    },
    ruRU = {
        "Не запрашивать подтверждение для «{greed}»",
        "При выборе «{greed}» для предмета, который становится персональным при получении, подтверждение больше не запрашивается. Для остальных бросков оно остаётся.",
    },
    koKR = {
        "{greed} 선택 시 확인 생략",
        "획득 시 귀속되는 아이템에 {greed}을(를) 선택할 때 더 이상 확인을 요청하지 않습니다. 다른 선택은 계속 확인합니다.",
    },
    zhCN = {
        "选择{greed}时跳过确认",
        "对拾取后绑定的物品选择{greed}时不再弹出确认。其他选择仍会确认。",
    },
    zhTW = {
        "選擇{greed}時略過確認",
        "對拾取後綁定的物品選擇{greed}時不再跳出確認。其他選擇仍會確認。",
    },
}
GREED_OPTION.esMX = GREED_OPTION.esES

-- Only used if the client has no global GREED string.
local GREED_WORDS = {
    enUS = "Greed",
    deDE = "Gier",
    frFR = "Cupidité",
    esES = "Codicia",
    esMX = "Codicia",
    itIT = "Bramosia",
    ptBR = "Ganância",
    ruRU = "Не откажусь",
    koKR = "차비",
    zhCN = "贪婪",
    zhTW = "貪婪",
}

local locale = GetLocale()
if locale == "enGB" then
    locale = "enUS"
end
local needWord = (type(NEED) == "string" and NEED ~= "") and NEED or NEED_WORDS[locale] or NEED_WORDS.enUS
local text = (TEXTS[locale] or TEXTS.enUS):gsub("{need}", function()
    return "|cffffd100" .. needWord .. "|r"
end)

local greedWord = (type(GREED) == "string" and GREED ~= "") and GREED or GREED_WORDS[locale] or GREED_WORDS.enUS
local function GreedText(index)
    return ((GREED_OPTION[locale] or GREED_OPTION.enUS)[index]:gsub("{greed}", function()
        return greedWord
    end))
end

local originalRollOnLoot = RollOnLoot

StaticPopupDialogs[POPUP] = {
    text = text,
    button1 = YES,
    button2 = NO,
    OnAccept = function(_, rollID)
        originalRollOnLoot(rollID, ROLL_NEED)
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    showAlert = true,
    preferredIndex = 3,
}

-- Leatrix Plus option "Disable loot warnings" (saved on logout or /reload).
local function LeatrixConfirms()
    return type(LeaPlusDB) == "table" and LeaPlusDB["NoConfirmLoot"] == "On"
end

-- Bind-on-pickup items already get Blizzard's own confirmation ("will bind to
-- you"), so a second question would be redundant. Leatrix Plus can switch that
-- Blizzard dialog off ("Disable loot warnings"); then we ask ourselves.
local function BlizzardAsksAnyway(rollID)
    local _, _, _, _, bindOnPickUp = GetLootRollItemInfo(rollID)
    if not bindOnPickUp then
        return false
    end
    return not LeatrixConfirms()
end

RollOnLoot = function(rollID, rollType, ...)
    if rollType == ROLL_NEED and not IsShiftKeyDown() and not BlizzardAsksAnyway(rollID) then
        local link = GetLootRollItemLink(rollID) or UNKNOWN
        StaticPopup_Hide(POPUP)
        StaticPopup_Show(POPUP, link, nil, rollID)
        return
    end
    return originalRollOnLoot(rollID, rollType, ...)
end

-- Options (Options > AddOns > Need Confirm, or /needconfirm).
local DEFAULTS = { skipGreedConfirm = false }
local db = DEFAULTS
local settingsCategory

local function InitOptions()
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting) then
        return
    end
    local category = Settings.RegisterVerticalLayoutCategory("Need Confirm")
    local setting = Settings.RegisterAddOnSetting(category, "NeedConfirm_skipGreedConfirm", "skipGreedConfirm", db,
        Settings.VarType.Boolean, GreedText(1), DEFAULTS.skipGreedConfirm)
    Settings.CreateCheckbox(category, setting, GreedText(2))
    Settings.RegisterAddOnCategory(category)
    settingsCategory = category
end

SLASH_NEEDCONFIRM1 = "/needconfirm"
SlashCmdList.NEEDCONFIRM = function()
    if settingsCategory then
        Settings.OpenToCategory(settingsCategory:GetID())
    end
end

local events = {}

function events.ADDON_LOADED(name)
    if name ~= ADDON_NAME then
        return
    end
    if type(NeedConfirmDB) ~= "table" then
        NeedConfirmDB = {}
    end
    db = NeedConfirmDB
    for key, value in pairs(DEFAULTS) do
        if db[key] == nil then
            db[key] = value
        end
    end
    InitOptions()
end

-- Close the question when the roll ends (timeout, or rolled elsewhere).
function events.CANCEL_LOOT_ROLL(rollID)
    StaticPopup_Hide(POPUP, rollID)
end

-- Blizzard's "will bind to you" question. Only Greed is answered here; Need and
-- every other roll type keep it. Disenchant has its own event.
function events.CONFIRM_LOOT_ROLL(rollID, rollType)
    if rollType ~= ROLL_GREED or not db.skipGreedConfirm or LeatrixConfirms() then
        return
    end
    ConfirmLootRoll(rollID, rollType)
    StaticPopup_Hide("CONFIRM_LOOT_ROLL", rollID)
    -- In case Blizzard's handler runs after this one and opens the dialog late.
    C_Timer.After(0, function()
        StaticPopup_Hide("CONFIRM_LOOT_ROLL", rollID)
    end)
end

local frame = CreateFrame("Frame")
for event in pairs(events) do
    frame:RegisterEvent(event)
end
frame:SetScript("OnEvent", function(_, event, ...)
    events[event](...)
end)
