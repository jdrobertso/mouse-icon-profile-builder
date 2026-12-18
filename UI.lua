-- Mouse Icon Profile Builder - the builder window (/mib)
-- Left: the keys in the active profile (add any key or mouse button with "Add key..."). Right: the icon library.
-- Select a key, then click an icon to link them. Profiles are shared by the account; each character picks one.
local _, ns = ...

local frame
local rows, cells = {}, {}
local selectedKey
local keyOffset, groupIndex, page = 0, 0, 1
local ROWS, COLS, GRID_ROWS = 12, 8, 6
local PER_PAGE = COLS * GRID_ROWS
local ORANGE = { 1, 0.65, 0.02 }

local function Status(msg, r, g, b)
	if frame then
		frame.status:SetText(msg or "")
		frame.status:SetTextColor(r or 1, g or 0.82, b or 0)
	end
end

local function KeyLabel(key)
	local t = GetBindingText and GetBindingText(key)
	return (type(t) == "string" and t ~= "") and t or key
end

local function SortedKeys()
	local keys = {}
	for k in pairs(ns.ActiveMap()) do
		keys[#keys + 1] = k
	end
	local function rank(k)
		local n = k:match("^BUTTON(%d+)$")
		if n then
			return 0, tonumber(n)
		elseif k == "MOUSEWHEELUP" then
			return 1, 0
		elseif k == "MOUSEWHEELDOWN" then
			return 1, 1
		end
		return 2, 0
	end
	table.sort(keys, function(a, b)
		local ra, na = rank(a)
		local rb, nb = rank(b)
		if ra ~= rb then
			return ra < rb
		elseif na ~= nb then
			return na < nb
		end
		return a < b
	end)
	return keys
end

local function FilteredIcons()
	local g = groupIndex > 0 and ns.groups[groupIndex]
	local list = {}
	for _, e in ipairs(ns.order) do
		if not g or e.group == g then
			list[#list + 1] = e
		end
	end
	return list
end

local function Btn(parent, text, w)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w or 60, 22)
	b:SetText(text)
	return b
end

local function Text(parent, template, text)
	local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
	if text then
		fs:SetText(text)
	end
	return fs
end

---------------------------------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------------------------------
function ns.UIRefresh()
	if not frame or not frame:IsShown() then
		return
	end
	local map = ns.ActiveMap()
	frame.profileName:SetText(ns.ActiveProfileName())

	local keys = SortedKeys()
	if selectedKey and map[selectedKey] == nil then
		selectedKey = nil
	end
	keyOffset = math.max(0, math.min(keyOffset, #keys - ROWS))
	for i, r in ipairs(rows) do
		local k = keys[i + keyOffset]
		if k then
			r.key = k
			local e = ns.icons[map[k] or ""]
			if e then
				r.icon:SetTexture(e.path)
				r.icon:Show()
				r.text:SetText(KeyLabel(k))
			else
				r.icon:Hide()
				r.text:SetText(KeyLabel(k) .. " |cff888888(no icon yet)|r")
			end
			r.hl:SetShown(k == selectedKey)
			r:Show()
		else
			r.key = nil
			r:Hide()
		end
	end
	frame.emptyKeys:SetShown(#keys == 0)
	frame.keyScroll:SetText(#keys > ROWS and ("%d-%d of %d (scroll)"):format(keyOffset + 1, math.min(#keys, keyOffset + ROWS), #keys) or "")

	frame.groupName:SetText(groupIndex == 0 and "All icons" or ns.groups[groupIndex])
	local list = FilteredIcons()
	local pages = math.max(1, math.ceil(#list / PER_PAGE))
	page = math.max(1, math.min(page, pages))
	local current = selectedKey and map[selectedKey]
	for i, c in ipairs(cells) do
		local e = list[(page - 1) * PER_PAGE + i]
		c.entry = e
		if e then
			c.tex:SetTexture(e.path)
			c.sel:SetShown(current == e.id)
			c:Show()
		else
			c:Hide()
		end
	end
	frame.pageText:SetText(("Page %d / %d"):format(page, pages))
	frame.prevPage:SetEnabled(page > 1)
	frame.nextPage:SetEnabled(page < pages)

	frame.sizeText:SetText(("Icon size: %d%%"):format(math.floor((ns.DB().size or 1) * 100 + 0.5)))
	frame.hint:SetText(selectedKey and ("Click an icon for |cffffffff%s|r"):format(KeyLabel(selectedKey))
		or "1. Select or add a key   2. Click an icon")
end

---------------------------------------------------------------------------------------------------
-- Key capture
---------------------------------------------------------------------------------------------------
local IGNORE = {
	LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
	LMETA = true, RMETA = true, UNKNOWN = true,
}
local MOUSE = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3" }

local function StopCapture()
	if frame and frame.capture and frame.capture:IsShown() then
		frame.capture:EnableKeyboard(false)
		frame.capture:Hide()
	end
end

local function FinishCapture(key)
	StopCapture()
	local map = ns.ActiveMap()
	if map[key] == nil then
		map[key] = "" -- listed, waiting for an icon
	end
	selectedKey = key
	local keys = SortedKeys()
	for i, k in ipairs(keys) do
		if k == key then
			if i <= keyOffset or i > keyOffset + ROWS then
				keyOffset = i - 1
			end
			break
		end
	end
	Status(("Added %s. Now click an icon."):format(KeyLabel(key)))
	ns.UIRefresh()
end

local function StartCapture()
	frame.capture:Show()
	frame.capture:EnableKeyboard(true)
	Status("")
end

---------------------------------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------------------------------
local function CycleProfile(d)
	local names = ns.ProfileNames()
	local active = ns.ActiveProfileName()
	local idx = 1
	for i, n in ipairs(names) do
		if n == active then
			idx = i
		end
	end
	idx = ((idx - 1 + d) % #names) + 1
	selectedKey, keyOffset = nil, 0
	ns.SetActiveProfile(names[idx])
	Status("This character now uses \"" .. names[idx] .. "\".")
end

local function Build()
	local ok, f = pcall(CreateFrame, "Frame", "MouseIconBuilderFrame", UIParent, "BasicFrameTemplateWithInset")
	if not ok then
		f = CreateFrame("Frame", "MouseIconBuilderFrame", UIParent)
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0.06, 0.06, 0.08, 0.95)
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 0, 0)
	end
	frame = f
	f:SetSize(640, 480)
	f:SetPoint("CENTER")
	f:SetFrameStrata("FULLSCREEN_DIALOG") -- above the game's Options window when opened from there
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:SetScript("OnShow", ns.UIRefresh)
	f:SetScript("OnHide", StopCapture)
	f:Hide()
	table.insert(UISpecialFrames, "MouseIconBuilderFrame")

	local title = f.TitleText or f.title or Text(f, "GameFontHighlight")
	if not (f.TitleText or f.title) then
		title:SetPoint("TOP", 0, -6)
	end
	title:SetText("Mouse Icon Profile Builder")

	-- Profile row
	local lbl = Text(f, "GameFontNormal", "Profile:")
	lbl:SetPoint("TOPLEFT", 16, -36)
	local prev = Btn(f, "<", 24)
	prev:SetPoint("LEFT", lbl, "RIGHT", 6, 0)
	prev:SetScript("OnClick", function()
		CycleProfile(-1)
	end)
	f.profileName = Text(f, "GameFontHighlight")
	f.profileName:SetWidth(130)
	f.profileName:SetPoint("LEFT", prev, "RIGHT", 4, 0)
	local nxt = Btn(f, ">", 24)
	nxt:SetPoint("LEFT", f.profileName, "RIGHT", 4, 0)
	nxt:SetScript("OnClick", function()
		CycleProfile(1)
	end)

	local box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
	box:SetSize(120, 20)
	box:SetAutoFocus(false)
	box:SetPoint("LEFT", nxt, "RIGHT", 24, 0)
	box:SetScript("OnEscapePressed", box.ClearFocus)
	box:SetScript("OnEnterPressed", box.ClearFocus)
	local ph = Text(box, "GameFontDisableSmall", "new profile name")
	ph:SetPoint("LEFT", 2, 0)
	box:SetScript("OnTextChanged", function(self)
		ph:SetShown(self:GetText() == "")
	end)

	local new = Btn(f, "New", 52)
	new:SetPoint("LEFT", box, "RIGHT", 6, 0)
	new:SetScript("OnClick", function()
		local good, err = ns.CreateProfile(box:GetText())
		if good then
			Status("Created an empty profile \"" .. strtrim(box:GetText()) .. "\".")
			box:SetText("")
			selectedKey, keyOffset = nil, 0
		else
			Status(err, 1, 0.3, 0.3)
		end
	end)
	local copy = Btn(f, "Copy", 52)
	copy:SetPoint("LEFT", new, "RIGHT", 2, 0)
	copy:SetScript("OnClick", function()
		local from = ns.ActiveProfileName()
		local good, err = ns.CreateProfile(box:GetText(), from)
		if good then
			Status("Copied \"" .. from .. "\" to \"" .. strtrim(box:GetText()) .. "\".")
			box:SetText("")
		else
			Status(err, 1, 0.3, 0.3)
		end
	end)
	local del = Btn(f, "Delete", 60)
	del:SetPoint("LEFT", copy, "RIGHT", 2, 0)
	local confirmName, confirmTime
	del:SetScript("OnClick", function()
		local name = ns.ActiveProfileName()
		if confirmName == name and GetTime() - confirmTime < 4 then
			confirmName = nil
			local good, err = ns.DeleteProfile(name)
			if good then
				selectedKey, keyOffset = nil, 0
				Status("Deleted \"" .. name .. "\".")
			else
				Status(err, 1, 0.3, 0.3)
			end
		else
			confirmName, confirmTime = name, GetTime()
			Status("Click Delete again to delete \"" .. name .. "\".", 1, 0.3, 0.3)
		end
	end)

	-- Keys
	local keysTitle = Text(f, "GameFontNormal", "Keys")
	keysTitle:SetPoint("TOPLEFT", 16, -70)
	f.keyScroll = Text(f, "GameFontDisableSmall")
	f.keyScroll:SetPoint("LEFT", keysTitle, "RIGHT", 8, 0)
	local area = CreateFrame("Frame", nil, f)
	area:SetPoint("TOPLEFT", 12, -86)
	area:SetSize(236, ROWS * 26)
	area:EnableMouseWheel(true)
	area:SetScript("OnMouseWheel", function(_, d)
		keyOffset = keyOffset - d
		ns.UIRefresh()
	end)
	f.emptyKeys = Text(area, "GameFontDisableSmall", "No keys yet. Use \"Add key...\" below.")
	f.emptyKeys:SetPoint("TOPLEFT", 6, -6)
	for i = 1, ROWS do
		local r = CreateFrame("Button", nil, area)
		r:SetSize(236, 24)
		r:SetPoint("TOPLEFT", 0, -(i - 1) * 26)
		r.hl = r:CreateTexture(nil, "BACKGROUND")
		r.hl:SetAllPoints()
		r.hl:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 0.25)
		local hover = r:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetColorTexture(1, 1, 1, 0.08)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(22, 22)
		r.icon:SetPoint("LEFT", 2, 0)
		r.text = Text(r, "GameFontHighlightSmall")
		r.text:SetPoint("LEFT", 30, 0)
		r.text:SetWidth(176)
		r.text:SetJustifyH("LEFT")
		r.del = CreateFrame("Button", nil, r, "UIPanelCloseButton")
		r.del:SetSize(22, 22)
		r.del:SetPoint("RIGHT", 0, 0)
		r.del:SetScript("OnClick", function()
			if r.key then
				local label = KeyLabel(r.key)
				ns.ActiveMap()[r.key] = nil
				ns.RefreshAll()
				Status("Removed " .. label .. ".")
			end
		end)
		r:SetScript("OnClick", function(self)
			selectedKey = self.key
			ns.UIRefresh()
		end)
		rows[i] = r
	end
	local addKey = Btn(f, "Add key...", 110)
	addKey:SetPoint("TOPLEFT", area, "BOTTOMLEFT", 2, -8)
	addKey:SetScript("OnClick", StartCapture)

	-- Capture overlay
	local cap = CreateFrame("Button", nil, f)
	cap:SetAllPoints(f)
	cap:SetFrameLevel(f:GetFrameLevel() + 50)
	local shade = cap:CreateTexture(nil, "BACKGROUND")
	shade:SetAllPoints()
	shade:SetColorTexture(0, 0, 0, 0.8)
	local capText = Text(cap, "GameFontNormalLarge",
		"Press the key or mouse button to add\n(scroll the wheel for wheel up/down)\n\n|cffaaaaaaEsc cancels|r")
	capText:SetPoint("CENTER")
	cap:RegisterForClicks("AnyUp")
	cap:EnableMouseWheel(true)
	cap:SetScript("OnKeyDown", function(_, key)
		if key == "ESCAPE" then
			StopCapture()
		elseif not IGNORE[key] then
			FinishCapture(key)
		end
	end)
	cap:SetScript("OnMouseDown", function(_, button)
		local n = MOUSE[button] or (button and button:match("^Button(%d+)$") and "BUTTON" .. button:match("^Button(%d+)$"))
		if n then
			FinishCapture(n)
		end
	end)
	cap:SetScript("OnMouseWheel", function(_, d)
		FinishCapture(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
	end)
	cap:Hide()
	f.capture = cap

	-- Library
	local libX = 268
	local gPrev = Btn(f, "<", 24)
	gPrev:SetPoint("TOPLEFT", libX, -66)
	f.groupName = Text(f, "GameFontNormal")
	f.groupName:SetWidth(200)
	f.groupName:SetPoint("LEFT", gPrev, "RIGHT", 4, 0)
	local gNext = Btn(f, ">", 24)
	gNext:SetPoint("LEFT", f.groupName, "RIGHT", 4, 0)
	local function CycleGroup(d)
		groupIndex = (groupIndex + d) % (#ns.groups + 1)
		page = 1
		ns.UIRefresh()
	end
	gPrev:SetScript("OnClick", function()
		CycleGroup(-1)
	end)
	gNext:SetScript("OnClick", function()
		CycleGroup(1)
	end)

	for i = 1, PER_PAGE do
		local c = CreateFrame("Button", nil, f)
		c:SetSize(38, 38)
		c:SetPoint("TOPLEFT", libX + ((i - 1) % COLS) * 44, -96 - math.floor((i - 1) / COLS) * 44)
		c.sel = c:CreateTexture(nil, "BACKGROUND")
		c.sel:SetAllPoints()
		c.sel:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 0.9)
		c.tex = c:CreateTexture(nil, "ARTWORK")
		c.tex:SetSize(32, 32)
		c.tex:SetPoint("CENTER")
		local hover = c:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetColorTexture(1, 1, 1, 0.15)
		c:SetScript("OnEnter", function(self)
			if self.entry then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(self.entry.name, 1, 1, 1)
				GameTooltip:AddLine(self.entry.group, 0.7, 0.7, 0.7)
				GameTooltip:Show()
			end
		end)
		c:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)
		c:SetScript("OnClick", function(self)
			if not self.entry then
				return
			end
			if not selectedKey then
				Status("Select a key on the left first (or use Add key...).", 1, 0.3, 0.3)
				return
			end
			ns.SetIcon(selectedKey, self.entry.id)
			Status(("%s now shows \"%s\"."):format(KeyLabel(selectedKey), self.entry.name))
		end)
		cells[i] = c
	end

	f.prevPage = Btn(f, "Prev", 56)
	f.prevPage:SetPoint("TOPLEFT", libX, -96 - GRID_ROWS * 44 - 4)
	f.prevPage:SetScript("OnClick", function()
		page = page - 1
		ns.UIRefresh()
	end)
	f.pageText = Text(f, "GameFontHighlightSmall")
	f.pageText:SetPoint("LEFT", f.prevPage, "RIGHT", 10, 0)
	f.nextPage = Btn(f, "Next", 56)
	f.nextPage:SetPoint("LEFT", f.pageText, "RIGHT", 10, 0)
	f.nextPage:SetScript("OnClick", function()
		page = page + 1
		ns.UIRefresh()
	end)

	f.hint = Text(f, "GameFontHighlightSmall")
	f.hint:SetPoint("TOPLEFT", libX, -96 - GRID_ROWS * 44 - 34)

	-- Bottom: icon size + status
	f.sizeText = Text(f, "GameFontHighlightSmall")
	f.sizeText:SetPoint("BOTTOMLEFT", 18, 20)
	local minus = Btn(f, "-", 24)
	minus:SetPoint("LEFT", f.sizeText, "RIGHT", 8, 0)
	local plus = Btn(f, "+", 24)
	plus:SetPoint("LEFT", minus, "RIGHT", 2, 0)
	local function Size(d)
		local db = ns.DB()
		db.size = math.max(0.6, math.min(1.6, math.floor(((db.size or 1) + d) * 10 + 0.5) / 10))
		ns.RefreshAll()
	end
	minus:SetScript("OnClick", function()
		Size(-0.1)
	end)
	plus:SetScript("OnClick", function()
		Size(0.1)
	end)
	f.status = Text(f, "GameFontNormalSmall")
	f.status:SetPoint("BOTTOMRIGHT", -18, 20)
	f.status:SetWidth(380)
	f.status:SetJustifyH("RIGHT")
end

function ns.ShowBuilder()
	if not frame then
		Build()
	end
	frame:Show()
end

function MouseIconBuilder_Toggle()
	if frame and frame:IsShown() then
		frame:Hide()
	else
		ns.ShowBuilder()
	end
end

---------------------------------------------------------------------------------------------------
-- Entry in Options > AddOns
---------------------------------------------------------------------------------------------------
local function RegisterSettings()
	local panel = CreateFrame("Frame")
	panel.name = "Mouse Icon Profile Builder"
	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText("Mouse Icon Profile Builder")
	local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
	desc:SetWidth(560)
	desc:SetJustifyH("LEFT")
	desc:SetText("Link an icon to any mouse button or key. Wherever that key is bound on your action, pet or "
		.. "stance bars, the keybind text is replaced by the icon.\n\nYou can also open the builder by typing /mib.")
	local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	open:SetSize(200, 26)
	open:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
	open:SetText("Open the builder")
	open:SetScript("OnClick", ns.ShowBuilder)

	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
		Settings.RegisterAddOnCategory(category)
	elseif InterfaceOptions_AddCategory then
		InterfaceOptions_AddCategory(panel)
	end
end
RegisterSettings()

SLASH_MOUSEICONBUILDER1 = "/mib"
SLASH_MOUSEICONBUILDER2 = "/mouseicons"
SlashCmdList.MOUSEICONBUILDER = MouseIconBuilder_Toggle
