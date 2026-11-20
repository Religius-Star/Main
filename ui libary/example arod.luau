-- Load the library
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Religius-Star/Main/refs/heads/main/ui%20libary/arod.luau"))()

-- ============================================================
-- WINDOW 1 – WITH ICONS
-- ============================================================
local WindowWithIcon = Library:CreateWindow("arod UI", "shield")

WindowWithIcon:Section("─── With Icons ───")

-- Button with icon
WindowWithIcon:Button("Execute Script", function()
    print("Script executed!")
end, "play")

-- Toggle with icon
local toggleIcon = WindowWithIcon:Toggle("Auto Farm", false, function(v)
    print("Auto Farm:", v)
end, "zap")

-- Slider (does NOT support icons – icon would be ignored)
local speedSlider = WindowWithIcon:Slider("WalkSpeed", 16, 100, 16, function(v)
    local hum = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChild("Humanoid")
    if hum then hum.WalkSpeed = v end
end)

-- Single Dropdown with icon
WindowWithIcon:Dropdown(
    "Gamemode",
    {"Solo", "Duo", "Squad"},
    function(choice) print("Gamemode:", choice) end,
    "users"
)

-- Multi Dropdown with icon (max 2)
local multiDropIcon = WindowWithIcon:Dropdown(
    "Select Fruits (max 2)",
    {"Apple", "Banana", "Cherry", "Date"},
    function(list) print("Fruits:", table.concat(list, ", ")) end,
    "shopping-bag",  -- icon
    true,            -- multi
    2                -- maxPick
)

-- TextBox with icon (works on the window and inside a folder)
local nameBox = WindowWithIcon:TextBox("Player Name", "Guest", "Enter name...", function(v)
    print("Name:", v)
end, "user")

-- Keybind with icon (works on the window and inside a folder)
local keybind = WindowWithIcon:Keybind("Activate", Enum.KeyCode.RightControl, function(key)
    print("Key:", key and key.Name or "none")
end, "keyboard")

-- Extra buttons to interact with multi dropdown
WindowWithIcon:Button("Get Multi Selection", function()
    local current = multiDropIcon:Get()
    print("Current fruits:", table.concat(current, ", "))
end, "eye")

WindowWithIcon:Button("Clear Multi", function()
    multiDropIcon:Clear()
end, "x")

-- Folder with icon. Everything the window has also works inside a folder:
-- Label, Section, Button, Toggle, Slider, Dropdown (single or multi), TextBox, Keybind
local folderIcon = WindowWithIcon:CreateFolder("Advanced", "folder")
folderIcon:Label("Everything in here lives inside the folder")
folderIcon:Section("─── Controls ───")
folderIcon:Button("Folder Button", function() print("Folder btn") end, "play")
folderIcon:Toggle("Folder Toggle", false, function(v) print("Folder toggle:", v) end, "zap")
folderIcon:Slider("Folder Slider", 0, 10, 5, function(v) print("Folder slider:", v) end)
folderIcon:Dropdown("Folder Dropdown", {"A","B","C"}, function(v) print("Folder drop:", v) end, "list")

-- Multi Dropdown inside a folder (max 2) – same arguments as on the window
local folderMulti = folderIcon:Dropdown(
    "Folder Multi (max 2)",
    {"A", "B", "C", "D"},
    function(list) print("Folder multi:", table.concat(list, ", ")) end,
    "list",  -- icon
    true,    -- multi
    2        -- maxPick
)
folderIcon:Button("Clear Folder Multi", function() folderMulti:Clear() end, "x")

folderIcon:Section("─── Input ───")
folderIcon:TextBox("Folder TextBox", "", "Type here...", function(v) print("Folder text:", v) end, "user")
folderIcon:Keybind("Folder Keybind", Enum.KeyCode.G, function(key)
    print("Folder key:", key and key.Name or "none")
end, "keyboard")

-- ============================================================
-- CONFIGS – create, load, rename, delete, refresh
-- ============================================================
-- CreateConfig(folder name, the config that Save()/Load() use at first)
local Config = Library:CreateConfig("arodUI_Configs", "default")

-- What gets saved: key, element, default value
Config:Register("autoFarm",    toggleIcon,    false)
Config:Register("walkSpeed",   speedSlider,   16)
Config:Register("fruits",      multiDropIcon, {})
Config:Register("playerName",  nameBox,       "Guest")
Config:Register("activateKey", keybind,       Enum.KeyCode.RightControl)

-- THEME: a dropdown that switches the colors of every window. Registered in the config, the chosen
-- theme is saved and loaded with it. From code: Library:SetTheme("Ocean"); Library:Themes() lists them
-- (Crimson, Ocean, Emerald, Violet, Sunset, Rose, Colorful, Rainbow).
--   Colorful tints the whole window (indigo surfaces, pink accent).
--   Rainbow is the one that moves: while it is picked, the accent goes round the colors. One trip takes 12
--   seconds; Library:SetRainbowSpeed(30) makes it 30 (anything from 2 to 120), Library:GetRainbowSpeed()
--   says what it is. Picking another theme stops it.
-- Your own theme:
--   Library:AddTheme("Teal", { ACCENT = Color3.fromRGB(13, 148, 136), ACCENT_DIM = Color3.fromRGB(8, 66, 60) })
-- Colors you leave out are Crimson's, and every color has to be different. Pick an ACCENT that the light
-- text stays readable on (not a pale one). Call AddTheme BEFORE the picker is made: the picker lists the
-- themes that exist at that moment.
-- The picker also works straight on a window: WindowNoIcon:ThemePicker().
local ConfigsFolder = WindowWithIcon:CreateFolder("Configs", "save")
local themePicker   = ConfigsFolder:ThemePicker("Theme", "palette")
Config:Register("theme", themePicker, "Crimson")

-- The whole config UI in one call (here inside a folder, it also works straight on a window):
--   a name box + "Create config", the config list, "Load selected" and "Save to selected", and an
--   "Auto load config" toggle.
--   In the list: click a row to select it, pencil = rename, X = delete (press twice), arrows = refresh.
--   Selecting a row only selects it – "Load selected" is what applies it.
--   Auto load config: while it is on, the config you last loaded, saved or created is remembered, and the
--   next time you run this script it starts with that config. The Config:Load() below is what applies it.
--   From code: Config:GetAutoLoad() and Config:SetAutoLoad(true / false).
Config:CreateManager(ConfigsFolder)

-- Put the saved config on the controls: the one auto load remembers, otherwise "default" (the defaults
-- above are used if there is no file). Load changes the controls; it does not run their callbacks.
Config:Load()


-- ============================================================
-- WINDOW 2 – WITHOUT ICONS
-- ============================================================
local WindowNoIcon = Library:CreateWindow("arod UI Non icon")   -- no window icon

WindowNoIcon:Section("─── Without Icons ───")

-- Button NO icon
WindowNoIcon:Button("Execute Script", function()
    print("Script executed (no icon)!")
end)

-- Toggle NO icon
local toggleNoIcon = WindowNoIcon:Toggle("Auto Farm", false, function(v)
    print("Auto Farm (no icon):", v)
end)

-- Slider (no icon anyway)
WindowNoIcon:Slider("WalkSpeed", 16, 100, 16, function(v)
    local hum = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChild("Humanoid")
    if hum then hum.WalkSpeed = v end
end)

-- Single Dropdown NO icon
WindowNoIcon:Dropdown(
    "Gamemode",
    {"Solo", "Duo", "Squad"},
    function(choice) print("Gamemode (no icon):", choice) end
)

-- Multi Dropdown NO icon (max 3)
local multiDropNoIcon = WindowNoIcon:Dropdown(
    "Select Colors (max 3)",
    {"Red", "Green", "Blue", "Yellow", "Purple"},
    function(list) print("Colors:", table.concat(list, ", ")) end,
    nil,   -- no icon
    true,  -- multi
    3      -- maxPick
)

-- TextBox NO icon
WindowNoIcon:TextBox("Player Name", "Guest", "Enter name...", function(v)
    print("Name (no icon):", v)
end)

-- Keybind NO icon
WindowNoIcon:Keybind("Activate", Enum.KeyCode.F, function(key)
    print("Key (no icon):", key and key.Name or "none")
end)

-- Extra buttons for multi dropdown
WindowNoIcon:Button("Get Multi (no icon)", function()
    local current = multiDropNoIcon:Get()
    print("Current colors:", table.concat(current, ", "))
end)

WindowNoIcon:Button("Set to Red & Blue (no icon)", function()
    multiDropNoIcon:Set({"Red", "Blue"})
end)

-- Folder WITHOUT icon (same elements as the window, no icons)
local folderNoIcon = WindowNoIcon:CreateFolder("Advanced")   -- no folder icon
folderNoIcon:Label("Everything in here lives inside the folder")
folderNoIcon:Section("─── Controls ───")
folderNoIcon:Button("Folder Button", function() print("Folder btn (no icon)") end)
folderNoIcon:Toggle("Folder Toggle", false, function(v) print("Folder toggle (no icon):", v) end)
folderNoIcon:Slider("Folder Slider", 0, 10, 5, function(v) print("Folder slider (no icon):", v) end)
folderNoIcon:Dropdown("Folder Dropdown", {"A","B","C"}, function(v) print("Folder drop (no icon):", v) end)
folderNoIcon:Dropdown(
    "Folder Multi (max 3)",
    {"A", "B", "C", "D", "E"},
    function(list) print("Folder multi (no icon):", table.concat(list, ", ")) end,
    nil,   -- no icon
    true,  -- multi
    3      -- maxPick
)
folderNoIcon:TextBox("Folder TextBox", "", "Type here...", function(v) print("Folder text (no icon):", v) end)
folderNoIcon:Keybind("Folder Keybind", Enum.KeyCode.H, function(key)
    print("Folder key (no icon):", key and key.Name or "none")
end)

-- Theme picker straight on the window, no icon (it stays in step with the one in the first window)
WindowNoIcon:ThemePicker()

-- Config UI straight on the window, without icons
local ConfigNoIcon = Library:CreateConfig("arodUI_Configs_NoIcon", "default")
ConfigNoIcon:Register("autoFarm", toggleNoIcon,    false)
ConfigNoIcon:Register("colors",   multiDropNoIcon, {})
ConfigNoIcon:CreateManager(WindowNoIcon, { icons = false })


-- ============================================================
-- SEARCH WINDOW
-- ============================================================
-- A window with a search box. Type a word and it lists every button, toggle, slider, dropdown, input, keybind,
-- folder and window that has it in its name, each with where it is ("Window › Folder"), best match first.
-- Tapping a result jumps to it: its window comes to the front (and opens if it was collapsed), its folder opens,
-- the list scrolls to the row and the row flashes. It does not press anything.
-- It finds what is made before and after this line. There is one search window: calling CreateSearch again gives
-- the same one (until it is closed). Everything is optional: title, icon, and the hint inside the box:
--   Library:CreateSearch("Find", "search", "Type a name...")
-- The same box also works inside any window of yours: WindowNoIcon:SearchBox("Find...")
Library:CreateSearch()


-- ============================================================
-- START THE WINDOWS
-- ============================================================
-- Start places the windows by itself, you never give a position. They sit side by side, spread over the
-- screen. When the screen is too narrow for all of them at full width (a phone), they all get narrower, down
-- to 160 px. With more windows than fit even then, they stack like a staircase: every window shows its left
-- part, and pressing a window (its title is the sure place) brings it to the front.
-- The layout runs again when a window is created or closed and when the screen width changes (turning the
-- phone). A window you moved by hand goes back to its place then.
Library:Start()
