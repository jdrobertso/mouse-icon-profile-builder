-- Mouse Icon Profile Builder - core
-- Profiles map a binding key (BUTTON4, MOUSEWHEELUP, F9, ...) to an icon from the library. Wherever that key is
-- bound on an action, pet or stance button, the keybind text is replaced by the icon (modifiers stay in front as
-- S+ / C+ / A+). When Blizzard turns a keybind red for "out of range", the icon is tinted red as well.
local ADDON, ns = ...

local MIB = {}
_G.MouseIconBuilder = MIB
ns.MIB = MIB

ns.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
local BASE_SIZE = 20

---------------------------------------------------------------------------------------------------
-- Icon library
---------------------------------------------------------------------------------------------------
ns.icons, ns.order, ns.groups = {}, {}, {}
local groupSet = {}

-- Public: other addons (or your own UI Tweaks addon) can add icons.
-- id: unique string, path: texture path without extension, name: tooltip text, group: library section.
function MIB.RegisterIcon(id, path, name, group)
	if type(id) ~= "string" or type(path) ~= "string" then
		return
	end
	group = group or "Other"
	local e = ns.icons[id]
	if e then
		e.path, e.name, e.group = path, name or e.name, group
	else
		e = { id = id, path = path, name = name or id, group = group }
		ns.icons[id] = e
		table.insert(ns.order, e)
	end
	if not groupSet[group] then
		groupSet[group] = true
		table.insert(ns.groups, group)
	end
	if ns.ready then
		ns.RefreshAll()
	end
end

---------------------------------------------------------------------------------------------------
-- Saved data
---------------------------------------------------------------------------------------------------
ns.DEFAULT_MAP = {
	BUTTON3 = "generic:middle",
	BUTTON4 = "generic:back",
	BUTTON5 = "generic:forward",
	MOUSEWHEELUP = "generic:wheelup",
	MOUSEWHEELDOWN = "generic:wheeldown",
}

local function CopyMap(src)
	local t = {}
	for k, v in pairs(src or {}) do
		t[k] = v
	end
	return t
end
ns.CopyMap = CopyMap

function ns.DB()
	local db = MouseIconBuilderDB
	if type(db) ~= "table" then
		db = {}
		MouseIconBuilderDB = db
	end
	db.profiles = type(db.profiles) == "table" and db.profiles or {}
	db.chars = type(db.chars) == "table" and db.chars or {}
	if db.size == nil then
		db.size = 1
	end
	if next(db.profiles) == nil then
		db.profiles.Default = { map = CopyMap(ns.DEFAULT_MAP) }
	end
	for _, p in pairs(db.profiles) do
		p.map = type(p.map) == "table" and p.map or {}
	end
	return db
end

function ns.CharKey()
	return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

function ns.ProfileNames()
	local names = {}
	for n in pairs(ns.DB().profiles) do
		table.insert(names, n)
	end
	table.sort(names)
	return names
end

function ns.ActiveProfileName()
	local db = ns.DB()
	local n = db.chars[ns.CharKey()]
	if n and db.profiles[n] then
		return n
	end
	if db.profiles.Default then
		return "Default"
	end
	return ns.ProfileNames()[1]
end

function ns.ActiveMap()
	return ns.DB().profiles[ns.ActiveProfileName()].map
end

function ns.SetActiveProfile(name)
	local db = ns.DB()
	if db.profiles[name] then
		db.chars[ns.CharKey()] = name
		ns.RefreshAll()
	end
end

-- Returns true, or false plus a reason.
function ns.CreateProfile(name, copyFrom)
	local db = ns.DB()
	name = name and strtrim(name) or ""
	if name == "" then
		return false, "Type a profile name first."
	end
	if db.profiles[name] then
		return false, "A profile called \"" .. name .. "\" already exists."
	end
	local src = copyFrom and db.profiles[copyFrom]
	db.profiles[name] = { map = src and CopyMap(src.map) or {} }
	ns.SetActiveProfile(name)
	return true
end

function ns.DeleteProfile(name)
	local db = ns.DB()
	if not db.profiles[name] then
		return false, "No such profile."
	end
	if #ns.ProfileNames() <= 1 then
		return false, "You can't delete your only profile."
	end
	db.profiles[name] = nil
	for char, p in pairs(db.chars) do
		if p == name then
			db.chars[char] = nil
		end
	end
	ns.RefreshAll()
	return true
end

function ns.SetIcon(key, iconId)
	ns.ActiveMap()[key] = iconId
	ns.RefreshAll()
end

---------------------------------------------------------------------------------------------------
-- Key text -> icon text
---------------------------------------------------------------------------------------------------
local MODIFIERS = { { "SHIFT%-", "S" }, { "CTRL%-", "C" }, { "ALT%-", "A" }, { "META%-", "M" } }

-- "ALT-SHIFT-BUTTON4" -> "BUTTON4", "A+S+"
function ns.SplitKey(key)
	local rest, prefix = key, ""
	local removed = true
	while removed do
		removed = false
		for _, m in ipairs(MODIFIERS) do
			local without, n = rest:gsub("^" .. m[1], "")
			if n > 0 then
				rest, prefix, removed = without, prefix .. m[2] .. "+", true
			end
		end
	end
	return rest, prefix
end

function ns.IconTag(path, size, color)
	if color then
		return ("|T%s:%d:%d:0:0:32:32:0:32:0:32:%d:%d:%d|t"):format(path, size, size,
			math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5), math.floor(color[3] * 255 + 0.5))
	end
	return ("|T%s:%d:%d|t"):format(path, size, size)
end

-- Text to show for a binding key, or nil if the active profile has no icon for it.
function ns.TextFor(key, color)
	if type(key) ~= "string" or key == "" then
		return nil
	end
	local base, prefix = ns.SplitKey(key)
	local e = ns.icons[ns.ActiveMap()[base] or ""]
	if not e then
		return nil
	end
	local size = math.floor(BASE_SIZE * (ns.DB().size or 1) + 0.5)
	return prefix .. ns.IconTag(e.path, size, color)
end

---------------------------------------------------------------------------------------------------
-- Action / pet / stance buttons
---------------------------------------------------------------------------------------------------
local BARS = {
	{ "ActionButton", "ACTIONBUTTON", 12 },
	{ "MultiBarBottomLeftButton", "MULTIACTIONBAR1BUTTON", 12 },
	{ "MultiBarBottomRightButton", "MULTIACTIONBAR2BUTTON", 12 },
	{ "MultiBarRightButton", "MULTIACTIONBAR3BUTTON", 12 },
	{ "MultiBarLeftButton", "MULTIACTIONBAR4BUTTON", 12 },
	{ "MultiBar5Button", "MULTIACTIONBAR5BUTTON", 12 },
	{ "MultiBar6Button", "MULTIACTIONBAR6BUTTON", 12 },
	{ "MultiBar7Button", "MULTIACTIONBAR7BUTTON", 12 },
	{ "PetActionButton", "BONUSACTIONBUTTON", 10 },
	{ "StanceButton", "SHAPESHIFTBUTTON", 10 },
	{ "ShapeshiftButton", "SHAPESHIFTBUTTON", 10 }, -- older clients
}

local buttons = {} -- hotkey fontstring -> { button =, name =, command = }
local tint = {}    -- hotkey -> {r,g,b} while out of range
local painted = {} -- hotkey -> true while it shows our icon
local busy = {}    -- re-entrancy guard

local function KeyFor(info)
	local b = info.button
	local key
	if type(b.bindingAction) == "string" then
		key = GetBindingKey(b.bindingAction)
	end
	key = key or GetBindingKey(info.command) or GetBindingKey("CLICK " .. info.name .. ":LeftButton")
	return key
end

local function SetHotkeyText(hk, text)
	busy[hk] = true
	hk:SetText(text)
	busy[hk] = nil
end

local function Paint(hk)
	local info = buttons[hk]
	if not info then
		return
	end
	local key = KeyFor(info)
	local text = ns.TextFor(key, tint[hk])
	if text then
		if hk:GetText() ~= text then
			SetHotkeyText(hk, text)
		end
		painted[hk] = true
		hk:Show()
	elseif painted[hk] then
		-- the icon was removed or the profile changed: hand the text back to Blizzard
		painted[hk] = nil
		local b = info.button
		if b.UpdateHotkeys then
			b:UpdateHotkeys(b.buttonType)
		elseif key then
			---@diagnostic disable-next-line: param-type-mismatch
			SetHotkeyText(hk, GetBindingText(key, true))
		else
			SetHotkeyText(hk, "")
		end
	end
end

local function IsSecret(v)
	return issecretvalue and issecretvalue(v)
end

local function Hook(hk, info)
	buttons[hk] = info
	local function OnColor(self, r, g, b)
		if IsSecret(r) or IsSecret(g) or IsSecret(b) then
			return
		end
		local red = type(r) == "number" and type(g) == "number" and type(b) == "number"
			and r > 0.8 and g < 0.5 and b < 0.5
		tint[self] = red and { r, g, b } or nil
		Paint(self)
	end
	hooksecurefunc(hk, "SetVertexColor", OnColor)
	if hk.SetTextColor then
		hooksecurefunc(hk, "SetTextColor", OnColor)
	end
	hooksecurefunc(hk, "SetText", function(self)
		if not busy[self] then
			Paint(self)
		end
	end)
end

local function HookAll()
	for _, bar in ipairs(BARS) do
		for i = 1, bar[3] do
			local name = bar[1] .. i
			local b = _G[name]
			local hk = b and (b.HotKey or _G[name .. "HotKey"])
			if hk and not buttons[hk] then
				Hook(hk, { button = b, name = name, command = bar[2] .. i })
			end
		end
	end
end

function ns.RefreshAll()
	HookAll()
	for hk in pairs(buttons) do
		Paint(hk)
	end
	if ns.UIRefresh then
		ns.UIRefresh()
	end
end

---------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("UPDATE_BINDINGS")
f:RegisterEvent("PET_BAR_UPDATE")
f:RegisterEvent("UNIT_PET")
f:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
f:SetScript("OnEvent", function(_, event, unit)
	if event == "UNIT_PET" and unit ~= "player" then
		return
	end
	if event == "PLAYER_LOGIN" then
		ns.DB()
		ns.ready = true
		local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
		if loaded and (loaded("IconosRaton") or loaded("IconosRaton_Extras")) then
			print("|cffffa604Mouse Icon Builder:|r IconosRaton is also enabled. Disable it (and IconosRaton_Extras) so the two don't fight over your keybind icons.")
		end
	end
	-- after Blizzard has repainted this frame
	C_Timer.After(0, ns.RefreshAll)
end)
