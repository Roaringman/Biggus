-- Biggus details: the panel beside the window with one guild member's loot in depth (hover a name on
-- the Loot tab; click it to keep the panel open), and item tooltips for items in the window.

local ADDON, B = ...
local T = {}
B.Details = T

local WIDTH = 300
local MAX_WINS = 10
local DICE_AVERAGE = 50.5 -- what a fair 1-100 roll averages

local panel
local shown, pinned   -- whose details are showing, and whose are pinned (stay after the mouse leaves)
local hours, label    -- the window's time range

---------------------------------------------------------------------------------------------------
-- Items: their tooltip on hover, their link in chat on shift-click

local function ItemTooltip(owner, id, extra)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if not pcall(GameTooltip.SetItemByID, GameTooltip, id) then
        pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. id)
    end
    if extra then GameTooltip:AddLine(extra, 1, 0.82, 0, true) end
    GameTooltip:Show()
end

local function LinkInChat(id)
    local _, link = B.ItemInfo(id)
    if not link or not (IsModifiedClick and IsModifiedClick("CHATLINK")) then return end
    if ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
end

---------------------------------------------------------------------------------------------------
-- The panel

local function Average(sum, n)
    if n == 0 then return "|cff888888no rolls yet|r" end
    return ("%.1f |cff888888(%d %s)|r"):format(sum / n, n, n == 1 and "roll" or "rolls")
end

-- how far their rolls are from a fair die's, with a verdict
local function Luck(p)
    local n = p.needRolls + p.greedRolls
    if n < 5 then return "|cff888888too few rolls to tell|r" end
    local diff = (p.needSum + p.greedSum) / n - DICE_AVERAGE
    local text = ("%+.1f"):format(diff)
    if diff >= 5 then return "|cff33ff33" .. text .. "|r Blessed dice" end
    if diff <= -5 then return "|cffff4444" .. text .. "|r Cursed dice" end
    return text .. " Honest dice"
end

local function KindText(kind)
    return kind == "need" and "Need" or "Greed"
end

local function MakeLine(parent, y)
    local left = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    left:SetPoint("TOPLEFT", 14, y)
    left:SetJustifyH("LEFT")
    local right = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    right:SetPoint("TOPRIGHT", -14, y)
    right:SetWidth(WIDTH - 130 - 14)
    right:SetJustifyH("RIGHT")
    right:SetWordWrap(false)
    return { left = left, right = right }
end

local STAT_LINES = { "Runs", "Drops looted", "Rolls won", "Won epics / blues", "Average Need roll",
                     "Average Greed roll", "Luck" }

local function MakePanel()
    local win = _G.BiggusFrame
    panel = CreateFrame("Frame", "BiggusDetailFrame", win, "BasicFrameTemplateWithInset")
    panel:SetSize(WIDTH, 300)
    panel:SetPoint("TOPLEFT", win, "TOPRIGHT", 2, 0)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(win:GetFrameLevel() + 20)
    panel:EnableMouse(true)
    panel:SetClampedToScreen(true)

    local background = panel:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetPoint("TOPLEFT", 4, -24)
    background:SetPoint("BOTTOMRIGHT", -4, 4)
    background:SetColorTexture(0.06, 0.06, 0.08, 0.97)

    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    panel.title:SetPoint("TOPLEFT", 30, -5)
    panel.title:SetPoint("TOPRIGHT", -30, -5)
    panel.title:SetWordWrap(false)

    panel.lootTitle = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.lootTitle:SetPoint("TOP", 0, -32)

    panel.range = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.range:SetPoint("TOP", 0, -50)

    panel.lines = {}
    local y = -70
    for i, name in ipairs(STAT_LINES) do
        local line = MakeLine(panel, y)
        line.left:SetText(name)
        panel.lines[i] = line
        y = y - 16
    end

    y = y - 8
    panel.winsHeader = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.winsHeader:SetPoint("TOPLEFT", 14, y)
    panel.winsHeader:SetText("Last " .. MAX_WINS .. " items won")
    y = y - 20
    panel.winsTop = y

    -- one button per item: hover for its tooltip, shift-click to link it
    panel.wins = {}
    for i = 1, MAX_WINS do
        local b = CreateFrame("Button", nil, panel)
        b:SetPoint("TOPLEFT", 10, y - (i - 1) * 16)
        b:SetSize(WIDTH - 20, 16)
        b:RegisterForClicks("LeftButtonUp")
        local glow = b:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.12)
        b.item = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.item:SetPoint("LEFT", 4, 0)
        b.item:SetWidth(158)
        b.item:SetJustifyH("LEFT")
        b.item:SetWordWrap(false)
        b.info = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        b.info:SetPoint("RIGHT", -4, 0)
        b.info:SetWidth(112)
        b.info:SetJustifyH("RIGHT")
        b.info:SetWordWrap(false)
        b:SetScript("OnEnter", function(self) ItemTooltip(self, self.id, self.extra) end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        b:SetScript("OnClick", function(self) LinkInChat(self.id) end)
        panel.wins[i] = b
    end

    panel.noWins = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.noWins:SetPoint("TOPLEFT", 14, y - 2)
    panel.noWins:SetText("No blue or epic roll wins yet.")

    panel.hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.hint:SetPoint("BOTTOM", 0, 10)

    panel:SetScript("OnHide", function()
        shown, pinned = nil, nil
        GameTooltip_Hide()
    end)
    panel:Hide()
end

-- fills the panel with name's details; false when they have none in this range
local function Fill(name)
    local p, lootTitle, wins = B.Dungeons.Detail(name, hours)
    if not p then return false end
    panel.title:SetText("|cffffd700" .. B.ShortName(p.name) .. "|r")
    panel.lootTitle:SetText(lootTitle)
    panel.range:SetText(label or "")

    local values = {
        tostring(p.runs),
        p.epics .. " epics, " .. p.rares .. " blues",
        p.needWins .. " Need, " .. p.greedWins .. " Greed",
        p.wonEpics .. " / " .. p.wonBlues,
        Average(p.needSum, p.needRolls),
        Average(p.greedSum, p.greedRolls),
        Luck(p),
    }
    for i, line in ipairs(panel.lines) do line.right:SetText(values[i]) end

    for i, b in ipairs(panel.wins) do
        local w = wins[i]
        if w then
            b.id = w.id
            b.item:SetText(B.Dungeons.ItemText(w.id) .. (w.n > 1 and (" x" .. w.n) or ""))
            local ago = B.Ago(math.max(0, B.Now() - w.t))
            b.info:SetText(KindText(w.kind) .. (w.roll and (" " .. w.roll) or "") .. " · " .. ago)
            b.extra = "Won on " .. KindText(w.kind) .. (w.roll and (" (rolled " .. w.roll .. ")") or "")
                .. " in " .. (w.zone or "?") .. ", " .. ago
            b:Show()
        else
            b:Hide()
        end
    end
    panel.noWins:SetShown(#wins == 0)

    local rowsShown = math.max(1, #wins)
    panel.hint:SetText(pinned == name and "Pinned. Click the name again to close."
        or "Click the name to keep this open.")
    panel:SetHeight(-panel.winsTop + rowsShown * 16 + 34)
    return true
end

local function Show(name)
    if not _G.BiggusFrame then return end
    if not panel then MakePanel() end
    if not name or not Fill(name) then
        panel:Hide()
        return
    end
    shown = name
    panel:Show()
end

---------------------------------------------------------------------------------------------------
-- Called by the window's cells (Biggus.lua): action is { person = name } or { item = itemID }

function T.Enter(cell, action)
    if action.tip then -- a cell with more than fits: { title, line, line, ... }
        GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
        GameTooltip:SetText(action.tip[1])
        for i = 2, #action.tip do GameTooltip:AddLine(action.tip[i], 1, 1, 1, true) end
        GameTooltip:Show()
    elseif action.item then
        ItemTooltip(cell, action.item)
    elseif action.person then
        Show(action.person) -- someone else while one is pinned: theirs until the mouse leaves
    end
end

function T.Leave(cell, action)
    if action.item or action.tip then
        GameTooltip_Hide()
    elseif action.person and panel then
        if pinned then
            if shown ~= pinned then Show(pinned) end
        else
            panel:Hide()
        end
    end
end

function T.Click(cell, action, mouse)
    if action.item then
        if mouse == "RightButton" then
            -- your own item of interest: off your list
            if action.mine and B.Interest then B.Interest.Unwant(action.item) end
            return
        end
        LinkInChat(action.item)
    elseif action.person then
        if pinned == action.person then
            panel:Hide() -- unpins too
        else
            pinned = action.person
            Show(action.person)
        end
    end
end

-- the window was redrawn: new data or another range, or another tab (the panel only goes with Loot)
function T.OnRefresh(active, newHours, newLabel)
    hours, label = newHours, newLabel
    if not panel or not panel:IsShown() then return end
    if not active then
        panel:Hide()
        return
    end
    if not Fill(shown) then panel:Hide() end
end
