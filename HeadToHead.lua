-- Biggus head to head: who rolls against whom. A grid of the guildies with contested rolls (Need
-- against Need, Greed against Greed, on blues and epics in guild runs), opened from the Loot tab's
-- Head to head button. Each cell is the row's record against the column: its left half Need, its right
-- half Greed; blue when the row wins more, red when it loses more, faint when there are few rolls.

local ADDON, B = ...
local T = {}
B.HeadToHead = T

local MAX_PLAYERS = 12
local CELL = 26
local LABEL = 110
local LEFT, TOP = 14, -76
local SURE = 6 -- rolls in a cell before its colour is at full strength

local panel
local focus          -- whose row is lit
local hours, label   -- the window's time range
local names, pairs_  -- what's showing

local function ShortName(name) return B.ShortName(name) end

---------------------------------------------------------------------------------------------------
-- Colours: red (the row loses) - grey - blue (the row wins)

local LOSE, EVEN, WIN = { 0.89, 0.29, 0.28 }, { 0.45, 0.45, 0.43 }, { 0.25, 0.56, 0.95 }
local EMPTY = { 0.16, 0.16, 0.18 }

local function Mix(a, b, t)
    return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

local function Paint(tex, won, lost)
    local n = won + lost
    if n == 0 then
        tex:SetColorTexture(EMPTY[1], EMPTY[2], EMPTY[3], 1)
        return
    end
    local p = won / n
    local r, g, b
    if p < 0.5 then r, g, b = Mix(LOSE, EVEN, p * 2) else r, g, b = Mix(EVEN, WIN, (p - 0.5) * 2) end
    tex:SetColorTexture(r, g, b, 0.4 + 0.6 * math.min(1, n / SURE))
end

local function Record(w, l)
    if w + l == 0 then return "|cff888888none|r" end
    local color = w > l and "|cff4090f2" or w < l and "|cffe34948" or "|cffcccccc"
    return ("%s%d - %d|r"):format(color, w, l)
end

local function Cell(a, b)
    return pairs_ and pairs_[a] and pairs_[a][b] or { needW = 0, needL = 0, greedW = 0, greedL = 0 }
end

---------------------------------------------------------------------------------------------------
-- The panel

local Fill

local function CellEnter(self)
    if not self.row or not names then return end
    local a, b = names[self.row], names[self.col]
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(ShortName(a) .. " vs " .. ShortName(b))
    if a == b then
        GameTooltip:AddLine("Rolling against yourself never ends well.", 0.6, 0.6, 0.6)
    else
        local c = Cell(a, b)
        GameTooltip:AddDoubleLine("Need", Record(c.needW, c.needL), 1, 0.82, 0)
        GameTooltip:AddDoubleLine("Greed", Record(c.greedW, c.greedL), 1, 0.82, 0)
        GameTooltip:AddLine("Won - lost, for " .. ShortName(a) .. ".", 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

local function MakeCell(parent, row, col)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(CELL, CELL)
    b:SetPoint("TOPLEFT", LEFT + LABEL + (col - 1) * CELL, TOP - 16 - (row - 1) * CELL)
    b.row, b.col = row, col
    b.need = b:CreateTexture(nil, "ARTWORK")
    b.need:SetPoint("TOPLEFT", 1, -1)
    b.need:SetSize(CELL / 2 - 1, CELL - 2)
    b.greed = b:CreateTexture(nil, "ARTWORK")
    b.greed:SetPoint("TOPRIGHT", -1, -1)
    b.greed:SetSize(CELL / 2 - 1, CELL - 2)
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(1, 1, 1, 0.15)
    b:SetScript("OnEnter", CellEnter)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnClick", function(self)
        focus = names and names[self.row]
        Fill()
    end)
    return b
end

local function MakePanel()
    local win = _G.BiggusFrame
    panel = CreateFrame("Frame", "BiggusHeadToHeadFrame", win, "BasicFrameTemplateWithInset")
    panel:SetPoint("TOPRIGHT", win, "TOPLEFT", -2, 0)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(win:GetFrameLevel() + 20)
    panel:EnableMouse(true)
    panel:SetClampedToScreen(true)

    local background = panel:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetPoint("TOPLEFT", 4, -24)
    background:SetPoint("BOTTOMRIGHT", -4, 4)
    background:SetColorTexture(0.06, 0.06, 0.08, 0.97)

    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    panel.title:SetPoint("TOP", 0, -5)
    panel.title:SetText("|cffffd700Head to head|r - who rolls against whom")

    panel.range = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.range:SetPoint("TOPLEFT", 14, -32)

    -- legend: a sample cell, then what the halves and colours mean
    local sample = CreateFrame("Frame", nil, panel)
    sample:SetSize(CELL, CELL)
    sample:SetPoint("TOPLEFT", 14, -44)
    local sn = sample:CreateTexture(nil, "ARTWORK")
    sn:SetPoint("TOPLEFT", 1, -1)
    sn:SetSize(CELL / 2 - 1, CELL - 2)
    sn:SetColorTexture(WIN[1], WIN[2], WIN[3], 1)
    local sg = sample:CreateTexture(nil, "ARTWORK")
    sg:SetPoint("TOPRIGHT", -1, -1)
    sg:SetSize(CELL / 2 - 1, CELL - 2)
    sg:SetColorTexture(LOSE[1], LOSE[2], LOSE[3], 1)
    panel.legend = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.legend:SetPoint("LEFT", sample, "RIGHT", 6, 0)
    panel.legend:SetJustifyH("LEFT")
    panel.legend:SetText("Left half |cffffd200Need|r, right half |cffffd200Greed|r: the row's record vs the column.\n"
        .. "|cff4090f2Blue|r: the row wins more, |cffe34948red|r: loses more. Faint: few rolls.")

    -- lit row behind the focused player
    panel.lit = panel:CreateTexture(nil, "BACKGROUND")
    panel.lit:SetColorTexture(1, 0.82, 0, 0.12)

    panel.colHeads, panel.rowHeads, panel.cells = {}, {}, {}
    for i = 1, MAX_PLAYERS do
        local h = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        h:SetPoint("TOP", panel, "TOPLEFT", LEFT + LABEL + (i - 0.5) * CELL, TOP)
        h:SetText(i)
        panel.colHeads[i] = h

        local rh = CreateFrame("Button", nil, panel)
        rh:SetSize(LABEL - 4, CELL)
        rh:SetPoint("TOPLEFT", LEFT, TOP - 16 - (i - 1) * CELL)
        rh.text = rh:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rh.text:SetPoint("LEFT", 2, 0)
        rh.text:SetWidth(LABEL - 8)
        rh.text:SetJustifyH("LEFT")
        rh.text:SetWordWrap(false)
        local glow = rh:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.1)
        rh:SetScript("OnClick", function(self)
            focus = names and names[self.i]
            Fill()
        end)
        rh.i = i
        panel.rowHeads[i] = rh

        panel.cells[i] = {}
        for j = 1, MAX_PLAYERS do panel.cells[i][j] = MakeCell(panel, i, j) end
    end

    panel.summary = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.summary:SetJustifyH("LEFT")
    panel.summary:SetSpacing(3)

    panel.empty = panel:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    panel.empty:SetPoint("TOPLEFT", 14, TOP - 10)
    panel.empty:SetWidth(380)
    panel.empty:SetJustifyH("LEFT")
    panel.empty:SetText("No head-to-head rolls yet. When guildies in a run both pick Need (or both Greed) on a "
        .. "blue or epic, the winner beats the others here. Counted from Biggus 1.2.0 on.")

    panel.hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.hint:SetPoint("BOTTOMLEFT", 14, 10)
    panel.hint:SetText("Click a name to light their row. Hover a cell for the record.")

    panel:SetScript("OnHide", GameTooltip_Hide)
    panel:Hide()
end

-- the focused player's totals, their nemesis and their favourite victim
local function Summary()
    if not focus then return "" end
    local nw, nl, gw, gl = 0, 0, 0, 0
    local nemesis, nemesisN, victim, victimN = nil, 0, nil, 0
    for _, other in ipairs(names) do
        if other ~= focus then
            local c = Cell(focus, other)
            nw, nl, gw, gl = nw + c.needW, nl + c.needL, gw + c.greedW, gl + c.greedL
            local lost, won = c.needL + c.greedL, c.needW + c.greedW
            if lost > nemesisN then nemesis, nemesisN = other, lost end
            if won > victimN then victim, victimN = other, won end
        end
    end
    local lines = {
        "|cffffd700" .. ShortName(focus) .. "|r   Need " .. Record(nw, nl) .. "   Greed " .. Record(gw, gl),
    }
    if nemesis then
        table.insert(lines, "|cffe34948Nemesis|r: " .. ShortName(nemesis) .. ", beat " .. ShortName(focus) .. " "
            .. nemesisN .. (nemesisN == 1 and " time" or " times"))
    end
    if victim then
        table.insert(lines, "|cff4090f2Favourite victim|r: " .. ShortName(victim) .. ", beaten by "
            .. ShortName(focus) .. " " .. victimN .. (victimN == 1 and " time" or " times"))
    end
    return table.concat(lines, "\n")
end

function Fill()
    if not panel then return end
    names, pairs_ = B.Dungeons.Contests(hours, MAX_PLAYERS)
    local n = #names
    panel.range:SetText(label or "")

    local found = false
    for _, name in ipairs(names) do
        if name == focus then found = true end
    end
    if not found then
        local me = B.UnitName("player")
        focus = names[1]
        for _, name in ipairs(names) do
            if me and (name == me or ShortName(name) == ShortName(me)) then focus = name end
        end
    end

    local focusIndex
    for i = 1, MAX_PLAYERS do
        local name = names[i]
        panel.colHeads[i]:SetShown(name ~= nil)
        local rh = panel.rowHeads[i]
        rh:SetShown(name ~= nil)
        if name then
            local lit = name == focus
            if lit then focusIndex = i end
            rh.text:SetText(i .. ". " .. (lit and "|cffffd700" or "") .. ShortName(name) .. (lit and "|r" or ""))
        end
        for j = 1, MAX_PLAYERS do
            local cell = panel.cells[i][j]
            local other = names[j]
            if name and other then
                if i == j then
                    cell.need:SetColorTexture(0.3, 0.3, 0.3, 0.35)
                    cell.greed:SetColorTexture(0.3, 0.3, 0.3, 0.35)
                else
                    local c = Cell(name, other)
                    Paint(cell.need, c.needW, c.needL)
                    Paint(cell.greed, c.greedW, c.greedL)
                end
                cell:SetAlpha((name == focus or other == focus) and 1 or 0.45)
                cell:Show()
            else
                cell:Hide()
            end
        end
    end

    panel.lit:SetShown(focusIndex ~= nil)
    if focusIndex then
        panel.lit:ClearAllPoints()
        panel.lit:SetPoint("TOPLEFT", LEFT - 2, TOP - 16 - (focusIndex - 1) * CELL)
        panel.lit:SetSize(LABEL + math.max(n, 1) * CELL + 4, CELL)
    end

    panel.empty:SetShown(n == 0)
    panel.summary:SetShown(n > 0)
    local gridBottom = TOP - 16 - math.max(n, 2) * CELL
    panel.summary:ClearAllPoints()
    panel.summary:SetPoint("TOPLEFT", 14, gridBottom - 12)
    panel.summary:SetText(n > 0 and Summary() or "")

    local width = math.max(410, LEFT + LABEL + n * CELL + 14)
    panel.summary:SetWidth(width - 28)
    panel:SetSize(width, -gridBottom + (n > 0 and 84 or 40))
end

---------------------------------------------------------------------------------------------------
-- Called by the window (Biggus.lua)

function T.Toggle()
    if not _G.BiggusFrame then return end
    if not panel then MakePanel() end
    if panel:IsShown() then
        panel:Hide()
    else
        panel:Show()
        Fill()
    end
end

function T.IsShown()
    return panel and panel:IsShown() or false
end

-- the window was redrawn: new data, another range, or another tab (the panel only goes with Loot)
function T.OnRefresh(active, newHours, newLabel)
    hours, label = newHours, newLabel
    if not panel or not panel:IsShown() then return end
    if not active then
        panel:Hide()
        return
    end
    Fill()
end
