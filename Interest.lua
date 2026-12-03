-- Biggus items of interest: each guildie's list of items they're looking for (tradeable ones: not
-- bind on pickup, not quest items), with how many they need or "many". The lists are shared, shown on
-- the Items of Interest tab, and on an item's tooltip for every guildie with Biggus: "Wanted by Pelle (5)".
--
--  * Your list: shift-click an item into the box on the tab (or /biggus want [item] 5), right-click
--    one of yours on the tab to take it off (or /biggus unwant [item]).
--  * Each list goes around whole, with the time it was last changed; the newest one wins, so taking an
--    item off spreads like adding one. Lists unchanged for 180 days are dropped.
--
-- Message: Q list: "Q", time changed, owner, "itemID:amount,itemID:amount,..." (amount 0: many)

local ADDON, B = ...
local I = {}
B.Interest = I

local MAX_ITEMS = 20      -- per guildie: keeps a list inside one addon message
local MAX_AMOUNT = 999
local KEEP_DAYS = 180
local MANY = 0

local BIND_ON_PICKUP, BIND_QUEST = 1, 4

local function Lists()
    local g = B.Guild()
    if not g then return nil end
    g.interest = g.interest or {}
    return g.interest
end

local function Me()
    return B.UnitName("player")
end

local function AmountText(n)
    return n == MANY and "many" or tostring(n)
end

local function ItemIDOf(text)
    if type(text) == "number" then return text end
    if type(text) ~= "string" then return nil end
    return tonumber(text:match("item:(%d+)")) or tonumber(text:match("^%s*(%d+)%s*$"))
end

local function ItemText(id)
    local name, link = B.ItemInfo(id)
    if link then return link, name end
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return "item " .. id, nil
end

---------------------------------------------------------------------------------------------------
-- Sharing

local function ListMsg(who, l)
    local parts = {}
    for id, n in pairs(l.items) do table.insert(parts, id .. ":" .. n) end
    table.sort(parts)
    return table.concat({ "Q", l.at, who, table.concat(parts, ",") }, "\t")
end

function I.CatchUp(since, oldest)
    local msgs = {}
    for who, l in pairs(Lists() or {}) do
        if (l.u or 0) > since and l.at >= (oldest or 0) then table.insert(msgs, ListMsg(who, l)) end
    end
    return msgs
end

-- someone's list, passed on by anyone in the guild: the newest version wins
function I.Receive(f, from)
    if f[1] ~= "Q" or not from then return end
    local at, who = B.Time(f[2]), B.CleanName(f[3])
    if not at or not who or type(f[4]) ~= "string" or #f[4] > 240 then return end
    if not B.Sync.Rank(who) then return end -- only guild members' lists
    if who == Me() then return end -- your own list is yours to change
    local items, count = {}, 0
    if f[4] ~= "" then
        for _, part in ipairs({ strsplit(",", f[4]) }) do
            local id, n = part:match("^(%d+):(%d+)$")
            id, n = B.Num(id, 1, 10000000), B.Num(n, 0, MAX_AMOUNT)
            if not id or not n then return end -- a bad entry: the whole list is ignored
            if not items[id] then count = count + 1 end
            items[id] = n
        end
    end
    if count > MAX_ITEMS then return end
    local lists = Lists()
    local old = lists[who]
    if old and old.at >= at then return end
    lists[who] = { at = at, items = items, u = B.Now(), src = from }
    B.Refresh()
end

-- /biggus forget
function I.Forget(name)
    local lists = Lists()
    if not lists then return 0 end
    local n = 0
    for who, l in pairs(lists) do
        if l.src == name or who == name then
            lists[who] = nil
            n = n + 1
        end
    end
    return n
end

local function Prune()
    local lists = Lists()
    if not lists then return end
    local oldest = B.Now() - KEEP_DAYS * 86400
    for who, l in pairs(lists) do
        if l.at < oldest and who ~= Me() then lists[who] = nil end
    end
end

---------------------------------------------------------------------------------------------------
-- Your own list

local function MyList()
    local lists, me = Lists(), Me()
    if not lists or not me then return nil end
    lists[me] = lists[me] or { at = 0, items = {} }
    return lists[me], me
end

local function Changed(l, me)
    l.at, l.u = B.Now(), B.Now()
    B.Sync.Broadcast(ListMsg(me, l))
    B.Refresh()
end

-- Adds or changes an item on your list. amount: a number, "many", or nil (1, or what it was).
-- Returns true, or false and why not.
function I.Set(item, amount)
    local l, me = MyList()
    if not l then return false, "you're not in a guild." end
    local id = ItemIDOf(item)
    if not id or id < 1 or id > 10000000 then return false, "that's not an item. Shift-click one in." end
    local name, link, _, _, _, _, _, _, _, _, _, _, _, bind = B.ItemInfo(id)
    if not name then
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        return false, "the game hasn't loaded that item yet. Try again in a moment."
    end
    if bind == BIND_ON_PICKUP or bind == BIND_QUEST then
        return false, link .. " binds when picked up: nobody can trade it to you."
    end
    local n
    if type(amount) == "string" and amount:lower():match("^%s*many%s*$") then
        n = MANY
    elseif amount ~= nil and amount ~= "" then
        n = B.Num(tonumber(amount), 1, MAX_AMOUNT)
        if not n then return false, "how many: a number from 1 to " .. MAX_AMOUNT .. ", or many." end
    else
        n = l.items[id] or 1
    end
    if not l.items[id] then
        local count = 0
        for _ in pairs(l.items) do count = count + 1 end
        if count >= MAX_ITEMS then return false, "your list is full (" .. MAX_ITEMS .. " items). Take one off first." end
    end
    l.items[id] = n
    Changed(l, me)
    return true, link, n
end

function I.Remove(item)
    local l, me = MyList()
    local id = ItemIDOf(item)
    if not l or not id or not l.items[id] then return false end
    l.items[id] = nil
    Changed(l, me)
    return true, (ItemText(id))
end

---------------------------------------------------------------------------------------------------
-- Who wants what

-- the guildies who want this item: { { who, n }, ... }, you first, then by name
function I.WantedBy(id)
    local out, me = {}, Me()
    for who, l in pairs(Lists() or {}) do
        local n = l.items[id]
        if n then table.insert(out, { who = who, n = n, at = l.at }) end
    end
    table.sort(out, function(a, b)
        if (a.who == me) ~= (b.who == me) then return a.who == me end
        return a.who < b.who
    end)
    return out
end

I.Columns = {
    { title = "#", width = 22, justify = "RIGHT" },
    { title = "Item", width = 230 },
    { title = "Wanted by", width = 130 },
    { title = "Needs", width = 50, justify = "RIGHT" },
    { title = "Updated", width = 80, justify = "RIGHT" },
}

-- one row per guildie and item, items by name, yours marked
function I.Rows()
    local entries, me = {}, Me()
    for who, l in pairs(Lists() or {}) do
        for id, n in pairs(l.items) do
            local link, name = ItemText(id)
            table.insert(entries, { id = id, who = who, n = n, at = l.at, link = link, name = name or ("~" .. id) })
        end
    end
    table.sort(entries, function(a, b)
        if a.name ~= b.name then return a.name < b.name end
        if (a.who == me) ~= (b.who == me) then return a.who == me end
        return a.who < b.who
    end)
    local rows = {}
    for i, e in ipairs(entries) do
        local mine = e.who == me
        rows[i] = {
            i .. ".", e.link, mine and "|cff33ff33you|r" or B.ShortName(e.who), AmountText(e.n),
            B.Ago(math.max(0, B.Now() - e.at)),
            actions = { [2] = { item = e.id, mine = mine } },
        }
    end
    return rows
end

function I.Info()
    local lists = Lists()
    if not lists then return "You're not in a guild." end
    local people, items, seen = 0, 0, {}
    for _, l in pairs(lists) do
        local any = false
        for id in pairs(l.items) do
            any = true
            if not seen[id] then seen[id], items = true, items + 1 end
        end
        if any then people = people + 1 end
    end
    return items .. " items wanted by " .. people .. (people == 1 and " guildie" or " guildies") .. " · " .. B.Sync.Status()
end

-- guild chat: each wanted item and who wants it, most wanted first
function I.Report()
    local byItem, order = {}, {}
    for who, l in pairs(Lists() or {}) do
        for id, n in pairs(l.items) do
            if not byItem[id] then
                byItem[id] = {}
                table.insert(order, id)
            end
            table.insert(byItem[id], B.ShortName(who) .. " (" .. AmountText(n) .. ")")
        end
    end
    if #order == 0 then
        B.Say("nobody has items of interest yet.")
        return
    end
    table.sort(order, function(a, b)
        if #byItem[a] ~= #byItem[b] then return #byItem[a] > #byItem[b] end
        return a < b
    end)
    local lines = { B.GuildName() .. " items of interest (spare one? whisper them):" }
    for i = 1, math.min(8, #order) do
        local id = order[i]
        table.sort(byItem[id])
        table.insert(lines, ItemText(id) .. ": " .. table.concat(byItem[id], ", "))
    end
    if #order > 8 then table.insert(lines, "...and " .. (#order - 8) .. " more on the Biggus Items of Interest tab.") end
    B.SendLines(lines)
end

---------------------------------------------------------------------------------------------------
-- Tooltips: on any item a guildie wants

local function AddLines(tooltip, id)
    if not id or not B.Opt("tooltip") then return end
    local wanted = I.WantedBy(id)
    if #wanted == 0 then return end
    local me, parts = Me(), {}
    for _, w in ipairs(wanted) do
        table.insert(parts, (w.who == me and "you" or B.ShortName(w.who)) .. " (" .. AmountText(w.n) .. ")")
    end
    tooltip:AddLine("|cffffd700Biggus|r wanted by " .. table.concat(parts, ", "), 0.4, 0.8, 1, true)
    tooltip:Show()
end

local function HookTooltips()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
        and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
            pcall(AddLines, tooltip, data and B.Plain(data.id))
        end)
        return
    end
    for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
        if tooltip and tooltip.HookScript then
            tooltip:HookScript("OnTooltipSetItem", function(self)
                local _, link = self:GetItem()
                pcall(AddLines, self, ItemIDOf(B.Plain(link)))
            end)
        end
    end
end

---------------------------------------------------------------------------------------------------
-- The add row on the tab: shift-click an item into the box, say how many, Add

local row

local function Add()
    local ok, what, n = I.Set(row.item:GetText(), row.amount:GetText())
    if ok then
        B.Say("added " .. what .. " (" .. AmountText(n) .. ") to your items of interest.")
        row.item:SetText("")
        row.amount:SetText("")
        row.item:ClearFocus()
        row.amount:ClearFocus()
    else
        B.Say(what)
    end
end

-- a shift-clicked item goes into the box when it has the focus
local function OnInsertLink(link)
    if row and row:IsShown() and type(link) == "string" and link:find("|Hitem:") then
        if row.item:HasFocus() or row.amount:HasFocus() then
            row.item:SetText(link)
            row.amount:SetFocus()
        end
    end
end

local function MakeRow(win)
    row = CreateFrame("Frame", nil, win)
    row:SetPoint("TOPLEFT", 14, -72)
    row:SetPoint("TOPRIGHT", -14, -72)
    row:SetHeight(24)

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetText("Add an item:")

    row.item = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    row.item:SetSize(250, 20)
    row.item:SetPoint("LEFT", label, "RIGHT", 10, 0)
    row.item:SetAutoFocus(false)
    row.item:SetScript("OnEnterPressed", function() row.amount:SetFocus() end)
    row.item:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local how = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    how:SetPoint("LEFT", row.item, "RIGHT", 10, 0)
    how:SetText("How many:")

    row.amount = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    row.amount:SetSize(50, 20)
    row.amount:SetPoint("LEFT", how, "RIGHT", 8, 0)
    row.amount:SetAutoFocus(false)
    row.amount:SetMaxLetters(4)
    row.amount:SetScript("OnEnterPressed", Add)
    row.amount:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local add = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    add:SetSize(60, 22)
    add:SetPoint("LEFT", row.amount, "RIGHT", 8, 0)
    add:SetText("Add")
    add:SetScript("OnClick", Add)

    local hint = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", add, "RIGHT", 10, 0)
    hint:SetPoint("RIGHT", 0, 0)
    hint:SetJustifyH("LEFT")
    hint:SetText("Shift-click an item into the box. Empty: 1. Or: many")

    for _, name in ipairs({ "ChatEdit_InsertLink" }) do
        if type(_G[name]) == "function" then pcall(hooksecurefunc, name, OnInsertLink) end
    end
    if ChatFrameUtil and type(ChatFrameUtil.InsertLink) == "function" then
        pcall(hooksecurefunc, ChatFrameUtil, "InsertLink", OnInsertLink)
    end
end

-- the window was redrawn (Biggus.lua): the add row only shows on this tab
function I.OnRefresh(active)
    local win = _G.BiggusFrame
    if not win then return end
    if active and not row then MakeRow(win) end
    if row then row:SetShown(active and true or false) end
end

-- for /biggus want: an item and how many from "[link] 5", "[link] many", "12345 3"
function I.Command(rest)
    local text = rest or ""
    local link = text:match("|c.-|Hitem:.-|h.-|h|r") or text:match("|Hitem:[^|]*")
    local item = link or text:match("^%s*(%d+)")
    local amount = link and text:match("|h|r%s*(%S+)%s*$") or (not link and text:match("^%s*%d+%s+(%S+)%s*$"))
    local ok, what, n = I.Set(item, amount or nil)
    if ok then
        B.Say("added " .. what .. " (" .. AmountText(n) .. ") to your items of interest.")
    else
        B.Say(what)
    end
end

function I.Unwant(rest)
    local ok, what = I.Remove(rest)
    B.Say(ok and ("took " .. what .. " off your items of interest.") or "that item isn't on your list.")
end

---------------------------------------------------------------------------------------------------

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    pcall(HookTooltips)
    pcall(Prune)
end)
