------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WS = workspace
local LocalPlayer = Players.LocalPlayer
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local VIM = game:GetService("VirtualInputManager")
local ydAlive = true
local function ydConnect(signal, fn)
    return signal:Connect(fn)
end

local S = {
    toggles = { team_check = true, wall_check = true, hitmarker = true },
    choices = {
        aim_target_part = 1,
        crosshair_size = 160,
        gun_sound_selection = 1,
        laser_color = 1,
        custom_bullet_color_choice = 1,
    },
}
if typeof(shared.y0ungDareAimBind) ~= "EnumItem" then
    shared.y0ungDareAimBind = Enum.UserInputType.MouseButton2
end
if tonumber(shared.y0ungDareAimFov) == nil then shared.y0ungDareAimFov = 10 end
if tonumber(shared.y0ungDareAimSmooth) == nil then shared.y0ungDareAimSmooth = 1 end
if tonumber(shared.y0ungDareAimMaxDistance) == nil then shared.y0ungDareAimMaxDistance = 1000 end
if typeof(shared.y0ungDareMenuToggleKey) ~= "EnumItem" then shared.y0ungDareMenuToggleKey = Enum.KeyCode.F end

-- HTTP GET helper: original y0ungDare code (game:HttpGet, then request fallbacks).
local function ydHttpGet(url)
    local errors = {}
    local function attempt(name, fn)
        local ok, result = pcall(fn)
        if ok and type(result) == "string" and #result > 0 then return result end
        errors[#errors + 1] = name .. ": " .. tostring(result)
    end

    local result = attempt("game:HttpGet", function() return game:HttpGet(url) end)
    if result then return result end

    local env = (getgenv and getgenv()) or _G
    local requestFn = request
        or http_request
        or (env and (env.request or env.http_request))
        or (syn and (syn.request or syn.http_request))
        or (http and (http.request or http.http_request))
    if type(requestFn) == "function" then
        result = attempt("request", function()
            local response = requestFn({Url = url, Method = "GET"})
            if type(response) == "string" then return response end
            if type(response) == "table" then
                local status = tonumber(response.StatusCode or response.Status or response.status_code)
                local body = response.Body or response.body
                if status and (status < 200 or status >= 300) then
                    error("HTTP " .. tostring(status))
                end
                return body
            end
            error("unsupported response")
        end)
        if result then return result end
    end

    error("HTTP GET unavailable/failed: " .. table.concat(errors, " | "), 2)
end

local featureToggle, featureChoice, featureClick

-- A brand new ScreenGui for the new window (Sibling ZIndex so every child draws).
local oldMenu = playerGui:FindFirstChild("Arsenic Menu")
if oldMenu then pcall(function() oldMenu:Destroy() end) end
local ARSENIC_GUI = Instance.new("ScreenGui")
ARSENIC_GUI.Name = "Arsenic Menu"
ARSENIC_GUI.ResetOnSpawn = false
ARSENIC_GUI.IgnoreGuiInset = true
ARSENIC_GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ARSENIC_GUI.DisplayOrder = 500
ARSENIC_GUI.Parent = playerGui

-- Watermark: bottom-left corner, in its own ScreenGui. It stays on screen
-- when the menu window is closed.
local oldWatermark = playerGui:FindFirstChild("ErrorCode Watermark")
if oldWatermark then pcall(function() oldWatermark:Destroy() end) end
local WATERMARK_GUI = Instance.new("ScreenGui")
WATERMARK_GUI.Name = "ErrorCode Watermark"
WATERMARK_GUI.ResetOnSpawn = false
WATERMARK_GUI.IgnoreGuiInset = true
WATERMARK_GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
WATERMARK_GUI.DisplayOrder = 499
WATERMARK_GUI.Parent = playerGui
local watermark = Instance.new("ImageLabel")
watermark.Name = "Watermark"
watermark.BackgroundTransparency = 1
watermark.BorderSizePixel = 0
watermark.AnchorPoint = Vector2.new(0, 1)
watermark.Position = UDim2.new(0, 12, 1, -12)
watermark.Size = UDim2.fromOffset(64, 64)
watermark.Image = "rbxassetid://120781648436672"
watermark.ScaleType = Enum.ScaleType.Fit
watermark.ZIndex = 2
watermark.Parent = WATERMARK_GUI

-- ============================================================================
-- ARSENIC MENU - brand new standalone script.
-- New GUI. Native features from the Aimbot Settings, Weapons and Visuals pages.
-- No old y0ungDare UI, no old sounds, no old code.
-- ============================================================================
do
    local buildOk, buildErr = xpcall(function()
        local UIS = game:GetService("UserInputService")
        local HttpService = game:GetService("HttpService")
        local LocalPlayer = game:GetService("Players").LocalPlayer
        local gui = ARSENIC_GUI

        local W, H = 444, 300
        local PAGE_H = H - 42 - 16
        local COL1, COL2, COL_W, PANEL_GAP = 8, 226, 210, 6
        local ROW_H, ROW_STEP = 16, 19
        local ROW_W = COL_W - 16
        local LABEL_X = 130
        local FIELD_W = 128
        local VALUE_W = 112
        local ARROW_W = 16
        local POP_W = 136
        local MAX_LIST_ROWS = 8

        local C = {
            window     = Color3.fromRGB(19, 21, 28),
            title      = Color3.fromRGB(24, 26, 35),
            panel      = Color3.fromRGB(21, 23, 32),
            panelLine  = Color3.fromRGB(42, 46, 62),
            divider    = Color3.fromRGB(78, 66, 128),
            text       = Color3.fromRGB(232, 234, 242),
            textDim    = Color3.fromRGB(128, 133, 150),
            textFaint  = Color3.fromRGB(80, 85, 104),
            accent     = Color3.fromRGB(139, 108, 255),
            boxOff     = Color3.fromRGB(38, 41, 56),
            field      = Color3.fromRGB(28, 31, 43),
            fieldHover = Color3.fromRGB(38, 42, 57),
            fieldLine  = Color3.fromRGB(42, 46, 63),
            arrow      = Color3.fromRGB(35, 38, 52),
            arrowHover = Color3.fromRGB(50, 54, 72),
            hover      = Color3.fromRGB(30, 33, 46),
            popup      = Color3.fromRGB(24, 26, 36),
            popupLine  = Color3.fromRGB(50, 54, 74),
            selected   = Color3.fromRGB(42, 46, 64),
            scrollbar  = Color3.fromRGB(78, 83, 106),
        }
        local F_REG = Enum.Font.Gotham

        local function new(class, props, parent)
            local obj = Instance.new(class)
            for k, v in pairs(props or {}) do obj[k] = v end
            if parent then obj.Parent = parent end
            return obj
        end

        local function corner(obj, radius)
            local c = Instance.new("UICorner")
            c.CornerRadius = UDim.new(0, radius or 3)
            c.Parent = obj
            return c
        end

        local function stroke(obj, color, thickness)
            local s = Instance.new("UIStroke")
            s.Color = color
            s.Thickness = thickness or 1
            s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            s.Parent = obj
            return s
        end

        -- ------------------------------------------------------------------
        -- Switch and choice access for this window.
        -- ------------------------------------------------------------------
        local function fireToggle(id)
            local now = not (S.toggles[id] == true)
            S.toggles[id] = now
            if featureToggle then
                local ok, err = pcall(featureToggle, id, now)
                if not ok then warn("[Arsenic] " .. tostring(id) .. ": " .. tostring(err)) end
            end
            return true
        end

        local function readToggle(id)
            return S.toggles[id] == true
        end

        local function choiceGet(id)
            return S.choices[id]
        end

        local function choiceSet(id, value)
            S.choices[id] = value
            if featureChoice then
                local ok, err = pcall(featureChoice, id, value)
                if not ok then warn("[Arsenic] " .. tostring(id) .. ": " .. tostring(err)) end
            end
            return true
        end

        -- ------------------------------------------------------------------
        -- Shared state for the window.
        -- ------------------------------------------------------------------
        local syncers = {}
        local dropdownClosers = {}
        local statusLabel
        local capturingBind = nil
        local activeTab = "aim"
        local uiToggleIds = {}

        -- Aim values used by the aimbot and the Save / Load file.
        if typeof(shared.y0ungDareAimBind) ~= "EnumItem" then
            shared.y0ungDareAimBind = Enum.UserInputType.MouseButton2
        end
        if tonumber(shared.y0ungDareAimFov) == nil then shared.y0ungDareAimFov = 10 end
        if tonumber(shared.y0ungDareAimSmooth) == nil then shared.y0ungDareAimSmooth = 1 end
        if tonumber(shared.y0ungDareAimMaxDistance) == nil then shared.y0ungDareAimMaxDistance = 1000 end

        local function addSyncer(fn)
            table.insert(syncers, fn)
            return fn
        end

        local function syncAll()
            for _, fn in ipairs(syncers) do pcall(fn) end
        end
        -- Lets a feature refresh the window switches when it changes S.toggles.
        S.syncUI = syncAll

        local function closeAllDropdowns()
            for _, close in ipairs(dropdownClosers) do pcall(close) end
        end

        local function setStatus(text)
            if statusLabel then statusLabel.Text = tostring(text or "") end
        end

        -- ------------------------------------------------------------------
        -- Save / Load (config tab): one JSON file per Roblox account.
        -- ------------------------------------------------------------------
        local presetBusy = false
        -- Only choices that are visible in this window are saved and loaded.
        local PRESET_CHOICES = {
            aim_target_part = true,
            crosshair_size = true,
            gun_sound_selection = true,
            laser_color = true,
            custom_bullet_color_choice = true,
        }
        local function presetPath()
            return "Arsenic_" .. tostring(LocalPlayer.UserId) .. ".json"
        end

        local function savePreset()
            if presetBusy then return end
            if type(writefile) ~= "function" then
                setStatus("Save failed: this executor has no writefile.")
                return
            end
            presetBusy = true
            local ok, err = pcall(function()
                local data = { version = 1, toggles = {}, choices = {}, aim = {} }
                for id in pairs(uiToggleIds) do data.toggles[id] = S.toggles[id] == true end
                for id in pairs(PRESET_CHOICES) do if S.choices[id] ~= nil then data.choices[id] = S.choices[id] end end
                data.aim.fov = tonumber(shared.y0ungDareAimFov)
                data.aim.smooth = tonumber(shared.y0ungDareAimSmooth)
                data.aim.maxDistance = tonumber(shared.y0ungDareAimMaxDistance)
                local bind = shared.y0ungDareAimBind
                if typeof(bind) == "EnumItem" then
                    data.aim.bindKind = (bind.EnumType == Enum.UserInputType) and "mouse" or "key"
                    data.aim.bindName = tostring(bind.Name)
                end
                local menuKey = shared.y0ungDareMenuToggleKey
                if typeof(menuKey) == "EnumItem" then
                    data.aim.menuKeyKind = (menuKey.EnumType == Enum.UserInputType) and "mouse" or "key"
                    data.aim.menuKeyName = tostring(menuKey.Name)
                end
                writefile(presetPath(), HttpService:JSONEncode(data))
                setStatus("Settings saved.")
            end)
            presetBusy = false
            if not ok then setStatus("Save failed: " .. tostring(err)) end
        end

        local function loadPreset()
            if presetBusy then return end
            if type(readfile) ~= "function" then
                setStatus("Load failed: this executor has no readfile.")
                return
            end
            presetBusy = true
            local ok, err = pcall(function()
                if type(isfile) == "function" and not isfile(presetPath()) then error("no saved file yet") end
                local raw = readfile(presetPath())
                if type(raw) ~= "string" or raw == "" then error("saved file is empty") end
                local data = HttpService:JSONDecode(raw)
                if type(data) ~= "table" or type(data.toggles) ~= "table" then error("saved file is not valid") end
                setStatus("Loading settings...")
                for id, wanted in pairs(data.toggles) do
                    if type(id) == "string" and uiToggleIds[id] and type(wanted) == "boolean" and (S.toggles[id] == true) ~= wanted then
                        S.toggles[id] = wanted
                        if featureToggle then pcall(featureToggle, id, wanted) end
                    end
                end
                for id, value in pairs(data.choices or {}) do
                    if PRESET_CHOICES[id] and type(value) == "number" then choiceSet(id, value) end
                end
                local aim = data.aim
                if type(aim) == "table" then
                    if type(aim.fov) == "number" then shared.y0ungDareAimFov = math.clamp(aim.fov, 1, 90) end
                    if type(aim.smooth) == "number" then shared.y0ungDareAimSmooth = math.clamp(aim.smooth, 1, 10) end
                    if type(aim.maxDistance) == "number" then shared.y0ungDareAimMaxDistance = math.clamp(aim.maxDistance, 50, 2000) end
                    if type(aim.bindName) == "string" then
                        local okB, item = pcall(function()
                            if aim.bindKind == "mouse" then return Enum.UserInputType[aim.bindName] end
                            return Enum.KeyCode[aim.bindName]
                        end)
                        if okB and typeof(item) == "EnumItem" then shared.y0ungDareAimBind = item end
                    end
                    if type(aim.menuKeyName) == "string" then
                        local okM, item = pcall(function()
                            if aim.menuKeyKind == "mouse" then return Enum.UserInputType[aim.menuKeyName] end
                            return Enum.KeyCode[aim.menuKeyName]
                        end)
                        if okM and typeof(item) == "EnumItem" then shared.y0ungDareMenuToggleKey = item end
                    end
                end
                syncAll()
                setStatus("Settings loaded.")
            end)
            presetBusy = false
            if not ok then setStatus("Load failed: " .. tostring(err)) end
        end

        -- ------------------------------------------------------------------
        -- Window, title bar and tabs.
        -- ------------------------------------------------------------------
        local win = new("Frame", {
            Name = "ArsenicUI",
            BackgroundColor3 = C.window,
            BorderSizePixel = 0,
            Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
            Size = UDim2.fromOffset(W, H),
            ClipsDescendants = true,
            Visible = false,
            ZIndex = 400,
        }, gui)
        corner(win, 4)
        stroke(win, C.panelLine, 1)

        local titleBar = new("Frame", {
            Name = "TitleBar",
            BackgroundColor3 = C.title,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, 22),
            ZIndex = 2,
        }, win)
        new("TextLabel", {
            Name = "Title",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            Font = F_REG,
            Text = "ErrorCode201012 Menu",
            TextColor3 = C.text,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            ZIndex = 3,
        }, titleBar)
        new("Frame", {
            Name = "TitleLine",
            BackgroundColor3 = C.panelLine,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 22),
            Size = UDim2.new(1, 0, 0, 1),
            ZIndex = 3,
        }, win)

        -- Drag by the title bar.
        local dragging, dragStartPos, dragStartMouse = false, nil, nil
        titleBar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStartPos = win.Position
                dragStartMouse = input.Position
            end
        end)
        ydConnect(UIS.InputChanged, function(input)
            if not dragging then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                local delta = input.Position - dragStartMouse
                win.Position = UDim2.new(
                    dragStartPos.X.Scale, dragStartPos.X.Offset + delta.X,
                    dragStartPos.Y.Scale, dragStartPos.Y.Offset + delta.Y
                )
            end
        end)
        ydConnect(UIS.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)

        local TABS = {
            { key = "aim", title = "aim", width = 20 },
            { key = "visuals", title = "visuals", width = 36 },
            { key = "misc", title = "misc", width = 24 },
            { key = "exploits", title = "exploits", width = 40 },
            { key = "config", title = "config", width = 32 },
        }
        local tabX = 12
        local tabButtons, tabUnderlines, pages = {}, {}, {}
        local selectTab

        new("Frame", {
            Name = "TabLine",
            BackgroundColor3 = C.panelLine,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 41),
            Size = UDim2.new(1, 0, 0, 1),
            ZIndex = 3,
        }, win)

        local content = new("Frame", {
            Name = "Content",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 42),
            Size = UDim2.new(1, 0, 1, -42),
            ClipsDescendants = false,
            ZIndex = 4,
        }, win)

        for _, tab in ipairs(TABS) do
            local btn = new("TextButton", {
                Name = "Tab_" .. tab.key,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Position = UDim2.fromOffset(tabX, 24),
                Size = UDim2.fromOffset(tab.width, 16),
                Font = F_REG,
                Text = tab.title,
                TextSize = 11,
                TextColor3 = C.textDim,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextYAlignment = Enum.TextYAlignment.Center,
                ZIndex = 5,
            }, win)
            local line = new("Frame", {
                Name = "Underline",
                BackgroundColor3 = C.text,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 2, 1, -2),
                Size = UDim2.new(1, -4, 0, 2),
                Visible = false,
                ZIndex = 6,
            }, btn)
            local page = new("Frame", {
                Name = "Page_" .. tab.key,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.new(1, 0, 1, 0),
                Visible = false,
                ZIndex = 5,
            }, content)
            tabButtons[tab.key] = btn
            tabUnderlines[tab.key] = line
            pages[tab.key] = page
            btn.MouseButton1Click:Connect(function()
                if selectTab then selectTab(tab.key) end
            end)
            btn.MouseEnter:Connect(function()
                if activeTab ~= tab.key then btn.TextColor3 = C.text end
            end)
            btn.MouseLeave:Connect(function()
                if activeTab ~= tab.key then btn.TextColor3 = C.textDim end
            end)
            tabX = tabX + tab.width + 10
        end

        -- ------------------------------------------------------------------
        -- Panel and row builders.
        -- ------------------------------------------------------------------
        local function makePanel(page, x, y, w, titleText)
            local p = new("Frame", {
                Name = "Panel_" .. titleText,
                BackgroundColor3 = C.panel,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(x, y),
                Size = UDim2.fromOffset(w, 40),
                ZIndex = 2,
            }, page)
            corner(p, 3)
            stroke(p, C.panelLine, 1)
            new("TextLabel", {
                Name = "Heading",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(8, 4),
                Size = UDim2.new(1, -16, 0, 14),
                Font = F_REG,
                Text = titleText,
                TextColor3 = C.text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                ZIndex = 3,
            }, p)
            new("Frame", {
                Name = "Divider",
                BackgroundColor3 = C.divider,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(8, 20),
                Size = UDim2.new(1, -16, 0, 1),
                ZIndex = 3,
            }, p)
            return { page = page, panel = p, x = x, y = y, w = w, rowY = 23 }
        end

        local function closePanel(layout)
            layout.panel.Size = UDim2.fromOffset(layout.w, layout.rowY + 5)
            return layout.panel
        end

        local function rowBase(layout, name)
            local y = layout.rowY
            layout.rowY = layout.rowY + ROW_STEP
            local row = new("TextButton", {
                Name = name,
                BackgroundColor3 = C.hover,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Position = UDim2.fromOffset(8, y),
                Size = UDim2.new(1, -16, 0, ROW_H),
                Text = "",
                TextSize = 1,
                ZIndex = 3,
            }, layout.panel)
            corner(row, 3)
            return row
        end

        local function rowLabel(row, text, x)
            local l = new("TextLabel", {
                Name = "Label",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(x or 8, 0),
                Size = UDim2.new(1, -(x or 8) - 4, 1, 0),
                Font = F_REG,
                Text = text,
                TextColor3 = C.text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                ZIndex = 4,
            }, row)
            return l
        end

        -- Name of the setting at the right side of a value row.
        local function sideLabel(row, text)
            return new("TextLabel", {
                Name = "Label",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(LABEL_X, 0),
                Size = UDim2.new(1, -LABEL_X - 2, 1, 0),
                Font = F_REG,
                Text = text,
                TextColor3 = C.text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                ZIndex = 5,
            }, row)
        end

        local function toggleRow(layout, id, text)
            uiToggleIds[id] = true
            local row = rowBase(layout, "Row_" .. id)
            local box = new("Frame", {
                Name = "Box",
                BackgroundColor3 = C.boxOff,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(4, 3),
                Size = UDim2.fromOffset(10, 10),
                ZIndex = 5,
            }, row)
            corner(box, 2)
            local boxStroke = stroke(box, C.fieldLine, 1)
            local lbl = rowLabel(row, text, 18)
            local function sync()
                local state = readToggle(id)
                if state == true then
                    box.BackgroundColor3 = C.accent
                    boxStroke.Transparency = 1
                    lbl.TextColor3 = C.text
                elseif state == false then
                    box.BackgroundColor3 = C.boxOff
                    boxStroke.Transparency = 0
                    lbl.TextColor3 = C.text
                else
                    box.BackgroundColor3 = C.field
                    boxStroke.Transparency = 0.5
                    lbl.TextColor3 = C.textDim
                end
            end
            row.MouseButton1Click:Connect(function()
                if fireToggle(id) then sync() end
            end)
            addSyncer(sync)
            sync()
            return row
        end

        -- Target selector / dropdown: value box on the left with a square
        -- arrow button, setting name on the right, and a scrollable list that
        -- opens below the row (as in the reference recording).
        local function selectorRow(layout, opts)
            local row = rowBase(layout, "Row_" .. opts.choice)
            local field = new("Frame", {
                Name = "Field",
                BackgroundColor3 = C.field,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(0, 1),
                Size = UDim2.fromOffset(VALUE_W, ROW_H - 2),
                ZIndex = 4,
            }, row)
            corner(field, 3)
            stroke(field, C.fieldLine, 1)
            local val = new("TextLabel", {
                Name = "Value",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(6, 0),
                Size = UDim2.new(1, -12, 1, 0),
                Font = F_REG,
                Text = "",
                TextColor3 = C.text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                ZIndex = 5,
            }, field)
            local arrow = new("Frame", {
                Name = "Arrow",
                BackgroundColor3 = C.arrow,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(VALUE_W, 1),
                Size = UDim2.fromOffset(ARROW_W, ROW_H - 2),
                ZIndex = 4,
            }, row)
            corner(arrow, 3)
            stroke(arrow, C.fieldLine, 1)
            new("TextLabel", {
                Name = "ArrowGlyph",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.new(1, 0, 1, 0),
                Font = F_REG,
                Text = "\u{25BC}",
                TextColor3 = C.text,
                TextSize = 8,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextYAlignment = Enum.TextYAlignment.Center,
                ZIndex = 5,
            }, arrow)
            sideLabel(row, opts.label)

            local popup
            local function close()
                if popup then
                    popup:Destroy()
                    popup = nil
                end
            end
            table.insert(dropdownClosers, close)

            local function current()
                local value = choiceGet(opts.choice)
                local name = nil
                if type(value) == "number" then name = opts.options[value] end
                return value, name
            end

            local function sync()
                local _, name = current()
                if name ~= nil then
                    val.Text = tostring(name)
                    val.TextColor3 = C.text
                else
                    val.Text = "\u{2014}"
                    val.TextColor3 = C.textFaint
                end
            end

            local function open()
                closeAllDropdowns()
                local value = current()
                local contentH = #opts.options * ROW_H + 6
                local listH = math.min(contentH, MAX_LIST_ROWS * ROW_H + 6)
                local px = layout.x + 8
                local py = layout.y + row.Position.Y.Offset + ROW_H + 1
                if py + listH > PAGE_H then
                    py = layout.y + row.Position.Y.Offset - listH - 1
                end
                if py < 2 then py = 2 end
                popup = new("ScrollingFrame", {
                    Name = "Dropdown_" .. opts.choice,
                    BackgroundColor3 = C.popup,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(px, py),
                    Size = UDim2.fromOffset(POP_W, listH),
                    CanvasSize = UDim2.fromOffset(0, contentH),
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    ScrollBarThickness = 5,
                    ScrollBarImageColor3 = C.scrollbar,
                    ClipsDescendants = true,
                    ZIndex = 60,
                }, layout.page)
                corner(popup, 4)
                stroke(popup, C.popupLine, 1)
                for i, option in ipairs(opts.options) do
                    local selected = (i == value)
                    local ob = new("TextButton", {
                        Name = "Option_" .. i,
                        BackgroundColor3 = selected and C.selected or C.hover,
                        BackgroundTransparency = selected and 0 or 1,
                        BorderSizePixel = 0,
                        AutoButtonColor = false,
                        Position = UDim2.fromOffset(3, 2 + (i - 1) * ROW_H),
                        Size = UDim2.new(1, -6, 0, ROW_H),
                        Font = F_REG,
                        Text = " " .. tostring(option),
                        TextColor3 = C.text,
                        TextSize = 11,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextYAlignment = Enum.TextYAlignment.Center,
                        ZIndex = 61,
                    }, popup)
                    corner(ob, 2)
                    ob.MouseEnter:Connect(function()
                        if not selected then ob.BackgroundTransparency = 0 end
                    end)
                    ob.MouseLeave:Connect(function()
                        if not selected then ob.BackgroundTransparency = 1 end
                    end)
                    ob.MouseButton1Click:Connect(function()
                        choiceSet(opts.choice, i)
                        close()
                        sync()
                        setStatus(opts.label .. ": " .. tostring(option))
                    end)
                end
            end

            row.MouseButton1Click:Connect(function()
                if popup then close() else open() end
            end)
            row.MouseEnter:Connect(function()
                field.BackgroundColor3 = C.fieldHover
                arrow.BackgroundColor3 = C.arrowHover
            end)
            row.MouseLeave:Connect(function()
                field.BackgroundColor3 = C.field
                arrow.BackgroundColor3 = C.arrow
            end)
            addSyncer(sync)
            sync()
            return row
        end

        -- Slider: purple handle box, centred value with 3 decimals, name on
        -- the right. Drag on the row to change the value.
        local function sliderRow(layout, opts)
            local row = rowBase(layout, "Row_" .. opts.name)
            local field = new("Frame", {
                Name = "Field",
                BackgroundColor3 = C.field,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(0, 1),
                Size = UDim2.fromOffset(FIELD_W, ROW_H - 2),
                ZIndex = 4,
            }, row)
            corner(field, 3)
            stroke(field, C.fieldLine, 1)
            local knob = new("Frame", {
                Name = "Knob",
                BackgroundColor3 = C.accent,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(3, 2),
                Size = UDim2.fromOffset(10, 10),
                ZIndex = 5,
            }, field)
            corner(knob, 2)
            local val = new("TextLabel", {
                Name = "Value",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.new(1, 0, 1, 0),
                Font = F_REG,
                Text = "",
                TextColor3 = C.text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextYAlignment = Enum.TextYAlignment.Center,
                ZIndex = 5,
            }, field)
            if opts.label and opts.label ~= "" then sideLabel(row, opts.label) end

            -- The knob stays inside the field: left edge at the minimum, right
            -- edge at the maximum.
            local KNOB_W = 10
            local KNOB_PAD = 3
            local KNOB_TRAVEL = math.max(1, FIELD_W - KNOB_W - KNOB_PAD * 2)
            local function placeKnob(v)
                local alpha = 0
                if opts.max > opts.min then
                    alpha = math.clamp((v - opts.min) / (opts.max - opts.min), 0, 1)
                end
                knob.Position = UDim2.fromOffset(KNOB_PAD + math.floor(alpha * KNOB_TRAVEL + 0.5), 2)
            end

            local function sync()
                local v = opts.get()
                if type(v) ~= "number" then
                    val.Text = "\u{2014}"
                    val.TextColor3 = C.textFaint
                    knob.Position = UDim2.fromOffset(KNOB_PAD, 2)
                    return
                end
                val.Text = string.format("%.3f", v)
                val.TextColor3 = C.text
                placeKnob(v)
            end

            local dragging = false
            local function apply(x)
                local alpha = math.clamp((x - field.AbsolutePosition.X) / math.max(1, field.AbsoluteSize.X), 0, 1)
                local raw = opts.min + (opts.max - opts.min) * alpha
                local v = math.floor(raw / opts.step + 0.5) * opts.step
                v = math.clamp(v, opts.min, opts.max)
                v = tonumber(string.format("%.3f", v))
                opts.set(v)
                sync()
            end

            row.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    apply(input.Position.X)
                end
            end)
            ydConnect(UIS.InputChanged, function(input)
                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    apply(input.Position.X)
                end
            end)
            ydConnect(UIS.InputEnded, function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                end
            end)
            row.MouseEnter:Connect(function() field.BackgroundColor3 = C.fieldHover end)
            row.MouseLeave:Connect(function() field.BackgroundColor3 = C.field end)
            addSyncer(sync)
            sync()
            return row
        end

        local function bindName(bind, fallback)
            if typeof(bind) ~= "EnumItem" then return fallback or "RMB" end
            local name = tostring(bind.Name)
            if name == "MouseButton1" then return "LMB" end
            if name == "MouseButton2" then return "RMB" end
            if name == "MouseButton3" then return "MMB" end
            return name
        end

        -- Key bind row: click the row, then press any key or mouse button.
        -- opts: key (shared value name), capture (id used while waiting),
        -- rowName (row id), label (name on the right), fallback (default text).
        local function keybindRow(layout, opts)
            local row = rowBase(layout, "Row_" .. opts.rowName)
            local field = new("Frame", {
                Name = "Field",
                BackgroundColor3 = C.field,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(0, 1),
                Size = UDim2.fromOffset(FIELD_W, ROW_H - 2),
                ZIndex = 4,
            }, row)
            corner(field, 3)
            stroke(field, C.fieldLine, 1)
            local val = new("TextLabel", {
                Name = "Value",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.new(1, -8, 1, 0),
                Font = F_REG,
                Text = "",
                TextColor3 = C.text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextYAlignment = Enum.TextYAlignment.Center,
                ZIndex = 5,
            }, field)
            sideLabel(row, opts.label)
            local function sync()
                if capturingBind == opts.capture then
                    val.Text = "press a key"
                    val.TextColor3 = C.accent
                else
                    val.Text = bindName(shared[opts.key], opts.fallback)
                    val.TextColor3 = C.text
                end
            end
            row.MouseButton1Click:Connect(function()
                if capturingBind == opts.capture then
                    capturingBind = nil
                    setStatus(opts.label .. ": cancelled.")
                else
                    capturingBind = opts.capture
                    setStatus(opts.label .. ": press a key. Esc cancels.")
                end
                syncAll()
            end)
            row.MouseEnter:Connect(function() field.BackgroundColor3 = C.fieldHover end)
            row.MouseLeave:Connect(function() field.BackgroundColor3 = C.field end)
            addSyncer(sync)
            sync()
            return row
        end

        local function actionRow(layout, name, text, handler)
            local row = rowBase(layout, "Row_" .. name)
            local label = rowLabel(row, text, 8)
            row.MouseEnter:Connect(function() row.BackgroundTransparency = 0 end)
            row.MouseLeave:Connect(function() row.BackgroundTransparency = 1 end)
            row.MouseButton1Click:Connect(function()
                local ok, err = pcall(handler, label)
                if not ok then
                    setStatus("Action failed: " .. tostring(err))
                    warn("[Arsenic UI] " .. tostring(name) .. ": " .. tostring(err))
                end
            end)
            return row
        end

        -- Value sources: window choices.
        local function choiceSetting(id)
            return {
                get = function() return choiceGet(id) end,
                set = function(v) choiceSet(id, v) end,
            }
        end
        local crosshairSize = choiceSetting("crosshair_size")

        -- ------------------------------------------------------------------
        -- AIM tab: General, Override, Accuracy, Targeting.
        -- ------------------------------------------------------------------
        local AIM = pages.aim
        local aimGeneral = makePanel(AIM, COL1, 6, COL_W, "General")
        toggleRow(aimGeneral, "aimbot", "Aimbot")
        toggleRow(aimGeneral, "silent_aimbot", "Silent Aimbot")
        selectorRow(aimGeneral, {
            choice = "aim_target_part",
            label = "Bone",
            options = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" },
        })
        toggleRow(aimGeneral, "auto_fire", "Auto fire")
        local aimGeneralH = closePanel(aimGeneral).Size.Y.Offset

        local aimOverride = makePanel(AIM, COL1, 6 + aimGeneralH + PANEL_GAP, COL_W, "Override")
        toggleRow(aimOverride, "wallbang", "Wallbang")
        toggleRow(aimOverride, "wallbang_V2", "Wallbang V2")
        toggleRow(aimOverride, "riot_wallbang", "Riot Shield Wallbang")
        toggleRow(aimOverride, "vehicle_wallbang", "Vehicle Wallbang")
        closePanel(aimOverride)

        local aimAccuracy = makePanel(AIM, COL2, 6, COL_W, "Accuracy")
        toggleRow(aimAccuracy, "spin_bot", "Spin Bot")
        local aimAccuracyH = closePanel(aimAccuracy).Size.Y.Offset

        local aimTargeting = makePanel(AIM, COL2, 6 + aimAccuracyH + PANEL_GAP, COL_W, "Targeting")
        toggleRow(aimTargeting, "team_check", "Team Check")
        toggleRow(aimTargeting, "wall_check", "Wall Check")
        toggleRow(aimTargeting, "ignore_HostileInmates", "Ignore Hostile Inmates")
        toggleRow(aimTargeting, "ignore_Guards", "Ignore Guards")
        toggleRow(aimTargeting, "ignore_Criminals", "Ignore Criminals")
        toggleRow(aimTargeting, "ignore_Inmates", "Ignore Inmates")
        closePanel(aimTargeting)

        -- ------------------------------------------------------------------
        -- VISUALS tab: Player, Misc, World ESP.
        -- ------------------------------------------------------------------
        local VIS = pages.visuals
        local vsPlayer = makePanel(VIS, COL1, 6, COL_W, "Player")
        toggleRow(vsPlayer, "name_esp", "Username ESP")
        toggleRow(vsPlayer, "nickname_esp", "Nickname ESP")
        toggleRow(vsPlayer, "weapon_esp", "Weapon ESP")
        toggleRow(vsPlayer, "skeleton_esp", "Skeleton ESP")
        toggleRow(vsPlayer, "priority_esp", "Priority ESP")
        local vsPlayerH = closePanel(vsPlayer).Size.Y.Offset

        local vsMisc = makePanel(VIS, COL1, 6 + vsPlayerH + PANEL_GAP, COL_W, "Misc")
        toggleRow(vsMisc, "gun_crosshair", "FOV Circle")
        sliderRow(vsMisc, { name = "crosshair_size", label = "", min = 30, max = 400, step = 1, get = crosshairSize.get, set = crosshairSize.set })
        toggleRow(vsMisc, "hitmarker", "Hitmarker")
        toggleRow(vsMisc, "mute_announcements", "Mute Announcements")
        closePanel(vsMisc)

        local vsWorld = makePanel(VIS, COL2, 6, COL_W, "World ESP")
        toggleRow(vsWorld, "c4_esp", "C4 ESP")
        toggleRow(vsWorld, "tracer_esp", "Tracer ESP")
        toggleRow(vsWorld, "forcefield_esp", "Forcefield ESP")
        closePanel(vsWorld)

        -- ------------------------------------------------------------------
        -- MISC tab: Weapons, General.
        -- ------------------------------------------------------------------
        local MIS = pages.misc
        local msWeapons = makePanel(MIS, COL1, 6, COL_W, "Weapons")
        actionRow(msWeapons, "get_all_guns", "Get All Guns", function(label)
            if featureClick then featureClick("get_all_guns", label) end
            setStatus("Get All Guns started.")
        end)
        toggleRow(msWeapons, "gun_sound", "Custom Gun Sound")
        selectorRow(msWeapons, {
            choice = "gun_sound_selection",
            label = "Gun Sound",
            options = {
                "AWP", "Desert Eagle", "Glock", "MP40", "Ray Gun", "DTIR", "Laser",
                "Anime Girl", "Galaga", "Barrett Cal", "Pindad SS2", "Revolver",
                "Dart Gun", "Death Machine",
            },
        })
        toggleRow(msWeapons, "laser_attachment", "Laser Attachment")
        selectorRow(msWeapons, {
            choice = "laser_color",
            label = "Laser Color",
            options = { "Purple", "Red", "Green", "Blue" },
        })
        toggleRow(msWeapons, "custom_bullet_color", "Custom Bullet Color")
        selectorRow(msWeapons, {
            choice = "custom_bullet_color_choice",
            label = "Bullet Color",
            options = { "Red", "Orange", "Yellow", "Green", "Cyan", "Blue", "Purple", "Pink", "White" },
        })
        local msWeaponsH = closePanel(msWeapons).Size.Y.Offset

        local msGeneral = makePanel(MIS, COL1, 6 + msWeaponsH + PANEL_GAP, COL_W, "General")
        toggleRow(msGeneral, "rapid_fire", "Rapid Fire")
        toggleRow(msGeneral, "fire_rate", "Fire Rate")
        toggleRow(msGeneral, "auto_reload", "Auto Reload")
        closePanel(msGeneral)

        local msStatus = makePanel(MIS, COL2, 6, COL_W, "Status")
        toggleRow(msStatus, "status", "FPS & Ping Status")
        actionRow(msStatus, "unlock_fps", "Unlock FPS", function()
            if featureClick then featureClick("unlock_fps") end
            setStatus("Unlock FPS.")
        end)
        local msStatusH = closePanel(msStatus).Size.Y.Offset

        local msMovement = makePanel(MIS, COL2, 6 + msStatusH + PANEL_GAP, COL_W, "Movement")
        toggleRow(msMovement, "auto_sprint", "Auto Sprint")
        toggleRow(msMovement, "speed_walk", "Speedwalk")
        toggleRow(msMovement, "infinite_jump", "Infinite Jump Stamina")
        closePanel(msMovement)

        -- ------------------------------------------------------------------
        -- EXPLOITS tab: original Anti-Kick codes.
        -- ------------------------------------------------------------------
        local EXP = pages.exploits
        local exAntiKick = makePanel(EXP, COL1, 6, COL_W, "Anti-Kick")
        toggleRow(exAntiKick, "anti_kick", "Anti-Kick V1")
        toggleRow(exAntiKick, "anti_kick_V2", "Anti-Kick V2")
        toggleRow(exAntiKick, "anti_kick_V3", "Anti-Kick V3")
        toggleRow(exAntiKick, "anti_kick_v4", "Anti-Kick V4")
        toggleRow(exAntiKick, "anti_force_kick", "Anti-Force Kick")
        toggleRow(exAntiKick, "anti_fling", "Anti-Fling")
        toggleRow(exAntiKick, "anti_sit", "Anti-Sit")
        closePanel(exAntiKick)

        -- ------------------------------------------------------------------
        -- CONFIG tab: Settings.
        -- ------------------------------------------------------------------
        local CFG = pages.config
        local cfSettings = makePanel(CFG, COL1, 6, COL_W, "Settings")
        keybindRow(cfSettings, { key = "y0ungDareMenuToggleKey", capture = "menu", rowName = "menukey", label = "Menu Key", fallback = "F" })
        actionRow(cfSettings, "save_settings", "Save Settings", savePreset)
        actionRow(cfSettings, "load_settings", "Load Settings", loadPreset)
        closePanel(cfSettings)

        local cfServer = makePanel(CFG, COL2, 6, COL_W, "Server")
        actionRow(cfServer, "rejoin_server", "Rejoin Server", function(label)
            if featureClick then featureClick("rejoin_server", label) end
        end)
        actionRow(cfServer, "find_new_server", "Find New Server", function(label)
            if featureClick then featureClick("find_new_server", label) end
        end)
        toggleRow(cfServer, "anti_afk", "Anti-AFK")
        closePanel(cfServer)

        -- Fit the window to its content. The window takes the size of the
        -- largest tab, so no tab has empty space under or beside its panels.
        do
            local maxRight, maxBottom = 0, 0
            for _, page in pairs(pages) do
                for _, child in ipairs(page:GetChildren()) do
                    if child:IsA("GuiObject") then
                        local right = child.Position.X.Offset + child.Size.X.Offset
                        local bottom = child.Position.Y.Offset + child.Size.Y.Offset
                        if right > maxRight then maxRight = right end
                        if bottom > maxBottom then maxBottom = bottom end
                    end
                end
            end
            W = math.max(maxRight + 8, 300)
            H = math.max(maxBottom + 42 + 16, 160)
            PAGE_H = H - 42 - 16
            win.Size = UDim2.fromOffset(W, H)
            win.Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2)
        end

        -- Footer hint line (last action result).
        statusLabel = new("TextLabel", {
            Name = "Footer",
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 8, 1, -14),
            Size = UDim2.new(1, -16, 0, 10),
            Font = F_REG,
            Text = "",
            TextColor3 = C.textDim,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextYAlignment = Enum.TextYAlignment.Center,
            ZIndex = 300,
        }, win)

        -- ------------------------------------------------------------------
        -- Tab switching.
        -- ------------------------------------------------------------------
        selectTab = function(key)
            if activeTab == key and pages[key] and pages[key].Visible then return end
            activeTab = key
            closeAllDropdowns()
            for k, page in pairs(pages) do
                page.Visible = (k == key)
                tabButtons[k].TextColor3 = (k == key) and C.text or C.textDim
                tabUnderlines[k].Visible = (k == key)
            end
            syncAll()
        end
        selectTab("aim")

        -- ------------------------------------------------------------------
        -- Menu key.
        -- ------------------------------------------------------------------
        local menuOpen = false
        local function setMenuVisible(show)
            menuOpen = show and true or false
            capturingBind = nil
            if not menuOpen then closeAllDropdowns() end
            win.Visible = menuOpen
            if menuOpen then syncAll() end
        end

        ydConnect(UIS.InputBegan, function(input, processed)
            if capturingBind then
                local capture = capturingBind
                if input.KeyCode == Enum.KeyCode.Escape and input.UserInputType == Enum.UserInputType.Keyboard then
                    capturingBind = nil
                    setStatus((capture == "menu" and "Menu key" or "Aim bind") .. ": cancelled.")
                    syncAll()
                    return
                end
                local bind
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.MouseButton2
                    or input.UserInputType == Enum.UserInputType.MouseButton3 then
                    bind = input.UserInputType
                elseif input.KeyCode ~= Enum.KeyCode.Unknown and UIS:GetFocusedTextBox() == nil then
                    bind = input.KeyCode
                end
                if bind ~= nil then
                    if capture == "menu" then
                        -- The menu key must be a keyboard key, so mouse buttons
                        -- stay free for aim and shooting.
                        if typeof(bind) ~= "EnumItem" or bind.EnumType ~= Enum.KeyCode then
                            setStatus("Menu key: press a keyboard key.")
                        elseif bind == shared.y0ungDareAimBind then
                            setStatus("Menu key: " .. bindName(bind) .. " is the aim bind. Pick another key.")
                        else
                            shared.y0ungDareMenuToggleKey = bind
                            capturingBind = nil
                            setStatus("Menu key set to " .. bindName(bind) .. ".")
                        end
                    else
                        local menuKey = shared.y0ungDareMenuToggleKey
                        if typeof(menuKey) == "EnumItem" and bind == menuKey then
                            setStatus("Aim bind: " .. bindName(bind) .. " is the menu key. Pick another key.")
                        else
                            shared.y0ungDareAimBind = bind
                            capturingBind = nil
                            setStatus("Aim bind set to " .. bindName(bind) .. ".")
                        end
                    end
                    syncAll()
                end
                return
            end
            if processed or UIS:GetFocusedTextBox() then return end
            local chosen = shared.y0ungDareMenuToggleKey
            if typeof(chosen) ~= "EnumItem" then chosen = Enum.KeyCode.F end
            if input.KeyCode ~= chosen and input.UserInputType ~= chosen then return end
            setMenuVisible(not menuOpen)
        end)

        -- ------------------------------------------------------------------
        -- Keep every control in sync while the menu is open.
        -- ------------------------------------------------------------------
        task.spawn(function()
            while ydAlive and win.Parent ~= nil do
                task.wait(0.2)
                if win.Visible then syncAll() end
            end
        end)
        syncAll()
    end, function(err)
        local ok, text = pcall(function() return debug.traceback(tostring(err), 2) end)
        return ok and text or tostring(err)
    end)
    if not buildOk then
        warn("[Arsenic UI] " .. tostring(buildErr))
        -- Show the error on screen too, so it can be reported.
        pcall(function()
            local pg = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if not pg then return end
            local box = Instance.new("ScreenGui")
            box.Name = "ArsenicUI Error"
            box.ResetOnSpawn = false
            box.DisplayOrder = 5000
            local txt = Instance.new("TextLabel")
            txt.Name = "ErrorText"
            txt.Size = UDim2.new(0, 700, 0, 180)
            txt.Position = UDim2.new(0.5, -350, 0, 50)
            txt.BackgroundColor3 = Color3.fromRGB(30, 10, 14)
            txt.BorderSizePixel = 0
            txt.TextColor3 = Color3.fromRGB(255, 190, 190)
            txt.TextWrapped = true
            txt.TextSize = 12
            txt.Font = Enum.Font.Code
            txt.Text = "Arsenic UI error (send this text):\n" .. tostring(buildErr):sub(1, 1400)
            txt.Parent = box
            box.Parent = pg
            task.delay(90, function() if box.Parent then box:Destroy() end end)
        end)
    end
end

-- ============================================================================
-- FEATURES - new GUI wiring; aimbot, silent aimbot and ESP use the original code
-- ============================================================================
local onToggle, onChoice, onClick = {}, {}, {}
featureToggle = function(id, state)
    local h = onToggle[id]
    if h then
        local ok, err = pcall(h, state == true)
        if not ok then warn("[Arsenic] " .. tostring(id) .. ": " .. tostring(err)) end
    end
end
featureChoice = function(id, value)
    local h = onChoice[id]
    if h then pcall(h, value) end
end
featureClick = function(id, ...)
    local h = onClick[id]
    if h then
        local ok, err = pcall(h, ...)
        if not ok then warn("[Arsenic] " .. tostring(id) .. ": " .. tostring(err)) end
    end
end

local GUN_NAMES = {
    ["AK-47"] = true, ["Remington 870"] = true, ["M9"] = true, ["M700"] = true,
    ["M4A1"] = true, ["FAL"] = true, ["MP5"] = true, ["Revolver"] = true,
}
local function isGunTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if GUN_NAMES[tool.Name] then return true end
    local n = string.upper(tool.Name)
    return n:find("RIFLE", 1, true) ~= nil or n:find("PISTOL", 1, true) ~= nil
        or n:find("SHOTGUN", 1, true) ~= nil or n:find("GUN", 1, true) ~= nil
end

-- ---------------------------------------------------------------------------
-- Aimbot: original y0ungDare aimbot code.
-- Turn the switch on, hold right mouse button (or the aim bind), and the
-- camera locks on the player closest to your cursor.
-- ---------------------------------------------------------------------------
do
    local RS = RunService
    local player = LocalPlayer
    local mouse = player:GetMouse()
    local enabled = false
    local holdingRight = false
    local aimBindKey, aimBindUIT = nil, nil
    local targetParts = {"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart"}
    local modeIndex = tonumber(S.choices.aim_target_part) or 1
    if targetParts[modeIndex] == nil then modeIndex = 1 end

    local function resolveTargetPart(character)
        local name = targetParts[modeIndex]
        local aliases = {
            ["Torso"] = {"Torso", "UpperTorso", "LowerTorso"},
            ["Left Arm"] = {"Left Arm", "LeftUpperArm", "LeftLowerArm", "LeftHand"},
            ["Right Arm"] = {"Right Arm", "RightUpperArm", "RightLowerArm", "RightHand"},
            ["Left Leg"] = {"Left Leg", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot"},
            ["Right Leg"] = {"Right Leg", "RightUpperLeg", "RightLowerLeg", "RightFoot"},
        }
        for _, partName in ipairs(aliases[name] or {name}) do
            local part = character:FindFirstChild(partName)
            if part and part:IsA("BasePart") then return part end
        end
        return nil
    end

    local function isHostileInmate(plr)
        local theirTeam = plr.Team
        if not theirTeam or theirTeam.Name ~= "Inmates" then return false end
        local character = plr.Character
        return character ~= nil and character:GetAttribute("Hostile") == true
    end

    local function isTarget(plr)
        if plr == player then return false end
        local hostile = isHostileInmate(plr)
        -- The original hostile detection takes priority when Ignore Hostile
        -- Inmates is OFF, independent of the local player's team and Team Check.
        if hostile then return not S.toggles.ignore_HostileInmates end
        local teamName = plr.Team and plr.Team.Name:lower() or ""
        local inmate = teamName:find("inmate", 1, true) ~= nil or teamName:find("prisoner", 1, true) ~= nil
        if inmate and S.toggles.ignore_Inmates then return false end
        if S.toggles.ignore_Guards and (teamName:find("guard", 1, true) or teamName:find("police", 1, true) or teamName:find("cop", 1, true)) then return false end
        if S.toggles.ignore_Criminals and (teamName:find("crim", 1, true) or teamName:find("mafia", 1, true)) then return false end
        if S.toggles.team_check and not player.Neutral and not plr.Neutral and player.Team == plr.Team then return false end
        return true
    end

    local function isAimBind(input)
        local bind = shared.y0ungDareAimBind
        if typeof(bind) ~= "EnumItem" then return input.UserInputType == Enum.UserInputType.MouseButton2 end
        return input.KeyCode == bind or input.UserInputType == bind
    end

    onToggle.aimbot = function(state)
        enabled = state == true
        if not enabled then holdingRight = false end
    end

    onChoice.aim_target_part = function(value)
        local index = tonumber(value)
        if type(index) == "number" and index % 1 == 0 and targetParts[index] then
            modeIndex = index
        end
    end

    UIS.InputBegan:Connect(function(input, processed)
        if not enabled then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            if UIS:GetFocusedTextBox() then return end
        elseif processed then
            return
        end
        if isAimBind(input) then
            holdingRight = true
            aimBindKey, aimBindUIT = input.KeyCode, input.UserInputType
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if holdingRight and input.KeyCode == aimBindKey and input.UserInputType == aimBindUIT then
            holdingRight = false
            aimBindKey, aimBindUIT = nil, nil
        end
    end)

    RS.RenderStepped:Connect(function(dt)
        if not enabled or not holdingRight then return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local target, nearest = nil, math.huge
        local bestPriority = -1
        for _, plr in ipairs(Players:GetPlayers()) do
            if isTarget(plr) then
                local character = plr.Character
                if character then
                    local humanoid = character:FindFirstChildOfClass("Humanoid")
                    local head = resolveTargetPart(character)
                    if head and humanoid and humanoid.Health > 0 then
                        local pos, onScreen = camera:WorldToViewportPoint(head.Position)
                        if onScreen then
                            local origin = camera.CFrame.Position
                            local direction = head.Position - origin
                            local params = RaycastParams.new()
                            params.FilterType = Enum.RaycastFilterType.Exclude
                            params.FilterDescendantsInstances = player.Character and {player.Character} or {}
                            local hit = S.toggles.wall_check and workspace:Raycast(origin, direction, params) or nil
                            if not hit or hit.Instance:IsDescendantOf(character) then
                                local distance = (Vector2.new(mouse.X, mouse.Y) - Vector2.new(pos.X, pos.Y)).Magnitude
                                local priority = (not S.toggles.ignore_HostileInmates and isHostileInmate(plr)) and 1 or 0
                                if priority > bestPriority or (priority == bestPriority and distance < nearest) then
                                    bestPriority = priority
                                    nearest = distance
                                    target = head
                                end
                            end
                        end
                    end
                end
            end
        end
        if target then
            camera.CFrame = CFrame.lookAt(camera.CFrame.Position, target.Position)
        end
    end)
end

-- ---------------------------------------------------------------------------
-- Spin Bot: spins your character quickly (keeps working after respawn).
-- ---------------------------------------------------------------------------
do
    local spinningHumanoid, savedAutoRotate, conn
    local function stopSpin()
        if conn then conn:Disconnect(); conn = nil end
        if spinningHumanoid and spinningHumanoid.Parent and savedAutoRotate ~= nil then
            pcall(function() spinningHumanoid.AutoRotate = savedAutoRotate end)
        end
        spinningHumanoid, savedAutoRotate = nil, nil
    end
    local function startSpin(character)
        stopSpin()
        if not S.toggles.spin_bot then return end
        character = character or LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not root or humanoid.Health <= 0 then return end
        spinningHumanoid = humanoid
        savedAutoRotate = humanoid.AutoRotate
        humanoid.AutoRotate = false
        conn = RunService.RenderStepped:Connect(function(dt)
            if not S.toggles.spin_bot or character ~= LocalPlayer.Character or not root.Parent or humanoid.Health <= 0 then
                stopSpin()
                return
            end
            root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(360 * 12) * dt, 0)
        end)
    end
    onToggle.spin_bot = function(state)
        if state then task.spawn(startSpin, LocalPlayer.Character) else stopSpin() end
    end
    LocalPlayer.CharacterRemoving:Connect(stopSpin)
    LocalPlayer.CharacterAdded:Connect(function(character)
        if S.toggles.spin_bot then task.spawn(startSpin, character) end
    end)
end

-- ---------------------------------------------------------------------------
-- Gun attribute modifiers: Rapid Fire and Fire Rate.
-- ---------------------------------------------------------------------------
local function makeAttrSetter(values, filter)
    local originals = setmetatable({}, { __mode = "k" })
    local MISSING = {} -- marks an attribute that did not exist before
    local on = false
    local function apply(tool)
        if not tool or not tool:IsA("Tool") or not filter(tool) then return end
        if not originals[tool] then
            local orig = {}
            for k in pairs(values) do
                local v = tool:GetAttribute(k)
                orig[k] = v == nil and MISSING or v
            end
            originals[tool] = orig
        end
        for k, v in pairs(values) do
            if tool:GetAttribute(k) ~= v then pcall(function() tool:SetAttribute(k, v) end) end
        end
    end
    task.spawn(function()
        while ydAlive do
            task.wait(0.2)
            if on then
                local c = LocalPlayer.Character
                if c then for _, t in ipairs(c:GetChildren()) do apply(t) end end
                local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
                if bp then for _, t in ipairs(bp:GetChildren()) do apply(t) end end
            elseif next(originals) then
                for tool, orig in pairs(originals) do
                    pcall(function()
                        for k, v in pairs(orig) do
                            if v == MISSING then tool:SetAttribute(k, nil) else tool:SetAttribute(k, v) end
                        end
                    end)
                end
                table.clear(originals)
            end
        end
    end)
    return function(state) on = state == true end
end

do
    local setRapid = makeAttrSetter({
        GunModEnabled = true, FastFirerateEnabled = true, AutoFire = true,
        FireRate = 100 / 1000, FireRateSlider = 100,
    }, function(tool) return GUN_NAMES[tool.Name] == true end)
    local setRate = makeAttrSetter({
        AutoFire = true, FireRate = 0.035, SpreadRadius = 0,
    }, function(tool)
        return tool:GetAttribute("ToolType") == "Gun" or tool:GetAttribute("FireRate") ~= nil
    end)
    onToggle.rapid_fire = function(state)
        if state then
            setRate(false)
            S.toggles.fire_rate = false
        end
        setRapid(state)
        pcall(function() LocalPlayer:SetAttribute("SpentGunModEnabled", state) end)
    end
    onToggle.fire_rate = function(state)
        if state then
            setRapid(false)
            S.toggles.rapid_fire = false
            pcall(function() LocalPlayer:SetAttribute("SpentGunModEnabled", false) end)
        end
        setRate(state)
    end
end

-- ---------------------------------------------------------------------------
-- Auto Fire: fires while a player is under your crosshair (Team Check used).
-- ---------------------------------------------------------------------------
do
    local lastShot = 0
    local interval = 0.045
    local function isTargetUnderCrosshair(camera, character)
        local viewport = camera.ViewportSize
        local aimPoint
        if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
            aimPoint = Vector2.new(viewport.X / 2, viewport.Y / 2)
        else
            aimPoint = UIS:GetMouseLocation()
        end
        local candidates, owners = {}, {}
        for _, other in ipairs(Players:GetPlayers()) do
            local model = other.Character
            local hum = model and model:FindFirstChildOfClass("Humanoid")
            if other ~= LocalPlayer and model and model ~= character and hum and hum.Health > 0 then
                table.insert(candidates, model)
                owners[model] = other
            end
        end
        if #candidates == 0 then return false end
        local ray = camera:ViewportPointToRay(aimPoint.X, aimPoint.Y)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances = candidates
        local hit = WS:Raycast(ray.Origin, ray.Direction * 1500, params)
        if not hit then return false end
        local model = hit.Instance
        while model and not owners[model] do model = model.Parent end
        local target = model and owners[model]
        if not target or target.Character ~= model then return false end
        if S.toggles.team_check and LocalPlayer.Team and target.Team == LocalPlayer.Team
            and not LocalPlayer.Neutral and not target.Neutral then
            return false
        end
        return true
    end
    RunService.Heartbeat:Connect(function()
        if not S.toggles.auto_fire then return end
        local camera = WS.CurrentCamera
        local character = LocalPlayer.Character
        local tool = character and character:FindFirstChildOfClass("Tool")
        if not camera or not tool or not tool.Enabled then return end
        if os.clock() - lastShot < interval then return end
        if not isTargetUnderCrosshair(camera, character) then return end
        lastShot = os.clock()
        if type(mouse1press) == "function" and type(mouse1release) == "function" then
            local pressed = pcall(mouse1press)
            if pressed then
                task.delay(0.012, function() pcall(mouse1release) end)
                return
            end
        end
        pcall(function() tool:Activate() end)
    end)
end

-- ---------------------------------------------------------------------------
-- Auto Reload: sends the reload key (R) when your gun stops shooting.
-- ---------------------------------------------------------------------------
do
    local lastTool, lastReload = nil, 0
    local shotStarted, shotCount, lastShotAt, sequenceId = false, 0, 0, 0
    local cons = {}
    local function disconnectTool()
        for _, c in ipairs(cons) do c:Disconnect() end
        table.clear(cons)
        shotStarted, shotCount = false, 0
        sequenceId += 1
    end
    local function getTool()
        local character = LocalPlayer.Character
        return character and character:FindFirstChildOfClass("Tool")
    end
    local function requestReload()
        if not S.toggles.auto_reload or os.clock() - lastReload < 1.2 then return end
        lastReload = os.clock()
        task.spawn(function()
            pcall(function()
                VIM:SendKeyEvent(true, Enum.KeyCode.R, false, game)
                task.wait(0.07)
                VIM:SendKeyEvent(false, Enum.KeyCode.R, false, game)
            end)
        end)
    end
    local function isSemiAuto(tool)
        local name = tool.Name:lower():gsub("[^%w]", "")
        return name:find("m9", 1, true) ~= nil or name:find("revolver", 1, true) ~= nil
    end
    local function bindTool(tool)
        disconnectTool()
        lastTool = tool
        if not tool then return end
        local semi = isSemiAuto(tool)
        table.insert(cons, tool.Activated:Connect(function()
            if not S.toggles.auto_reload then return end
            shotStarted = true
            shotCount += 1
            lastShotAt = os.clock()
            sequenceId += 1
            if semi then
                local thisSequence = sequenceId
                task.delay(1.0, function()
                    if not S.toggles.auto_reload or lastTool ~= tool or not tool.Parent then return end
                    if sequenceId ~= thisSequence or os.clock() - lastShotAt < 0.95 then return end
                    if shotCount >= 2 then requestReload() end
                    shotStarted, shotCount = false, 0
                end)
            end
        end))
        table.insert(cons, tool.Deactivated:Connect(function()
            if not S.toggles.auto_reload or semi then return end
            if shotStarted then
                shotStarted, shotCount = false, 0
                requestReload()
            end
        end))
    end
    onToggle.auto_reload = function(state)
        if state then bindTool(getTool()) else disconnectTool() end
    end
    task.spawn(function()
        while ydAlive do
            task.wait(0.15)
            if S.toggles.auto_reload then
                local tool = getTool()
                if tool ~= lastTool then bindTool(tool) end
            end
        end
    end)
end

-- ---------------------------------------------------------------------------
-- Silent Aimbot + Wallbang + Wallbang V2: original SilentAim + Wallbang module.
-- Needs executor functions: hookfunction, getconnections, debug.getupvalue,
-- debug.getstack, debug.setstack.
-- ---------------------------------------------------------------------------
do
    local inputService = UIS
    local runService = RunService
    local teams = Teams
    local lplr = LocalPlayer
    local run = function(f) f() end
    local silentAimEnabled, wallbangEnabled, wallbangV2Enabled, alive = false, false, false, true
    local v2Scan, v2ManualTarget, v2Update, v2Reset
    local function botForcedTargetId()
        return nil
    end
    local function active()
        return silentAimEnabled or wallbangEnabled or wallbangV2Enabled or botForcedTargetId() ~= nil
    end
    local pl = {}
    local old, hookedBullet
    local rand = Random.new()
    local SETTINGS = {Range = 150, HitChance = 85, HeadshotChance = 65, TeamCheck = true}

    local function checkPoint(pos, params)
        for _, part in WS:GetPartBoundsInRadius(pos, 0, params) do
            if part.CanCollide and (part:GetClosestPointOnSurface(pos) - pos).Magnitude <= 0.0001 then
                return false
            end
        end
        return true
    end

    local OriginScanner = {Cache = {}, Offset = 0}
    run(function()
        local rayParams = RaycastParams.new()
        local overlapParams = OverlapParams.new()
        pcall(function() rayParams.CollisionGroup = "ClientBullet" end)
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        pcall(function() overlapParams.CollisionGroup = "ClientBullet" end)
        overlapParams.FilterType = Enum.RaycastFilterType.Exclude
        OriginScanner.Ray = rayParams

        local positions = {
            Vector3.new(0, 1, 0),
            Vector3.new(1, 0, 0),
            Vector3.new(0.7, -0.5, -0.5),
            Vector3.new(-0.1, -0.8, -0.8),
            Vector3.new(-0.8, -0.5, -0.5),
            Vector3.new(-1, 0, 0),
            Vector3.new(-0.8, 0.4, 0.4),
            Vector3.new(0, 0.7, 0.7),
            Vector3.new(0.7, 0.5, 0.5),
            Vector3.new(1, 0, 0),
            Vector3.new(0.7, 0, -0.8),
            Vector3.new(-0.1, 0, -1),
            Vector3.new(-0.8, 0, -0.8),
            Vector3.new(-1, 0, 0),
            Vector3.new(-0.8, 0, 0.7),
            Vector3.new(0, 0, 1),
            Vector3.new(0.7, 0, 0.7),
            Vector3.new(1, 0, 0),
            Vector3.new(0.7, 0.4, -0.5),
            Vector3.new(-0.1, 0.7, -0.8),
            Vector3.new(-0.8, 0.4, -0.5),
            Vector3.new(-1, -0.1, 0),
            Vector3.new(-0.8, -0.5, 0.4),
            Vector3.new(0, -0.8, 0.7),
            Vector3.new(0.7, -0.6, 0.5),
            Vector3.new(0, -1, 0)
        }

        function OriginScanner:Scan(origin, target, extra, part, entity, exactTarget)
            if not exactTarget and self.Cache[part] then
                return table.unpack(self.Cache[part])
            end

            local hitboxPositions = {}
            if checkPoint(target, overlapParams) then
                if extra and (origin - extra).Magnitude < 7.5 then
                    if not exactTarget then self.Cache[part] = {extra} end
                    return extra
                end

                table.insert(hitboxPositions, target)
            end

            local scanPositions = {origin}
            local diff = CFrame.lookAt(origin * Vector3.new(1, 0, 1), target * Vector3.new(1, 0, 1)).LookVector
            for _, normal in Enum.NormalId:GetEnumItems() do
                local offset = Vector3.fromNormalId(normal)

                if not exactTarget and (offset * Vector3.new(1, 0, 1)):Dot(-diff) > -0.5 then
                    local pos = entity.RootPart.Position + offset * 7.4

                    if checkPoint(pos, overlapParams) then
                        table.insert(hitboxPositions, pos)
                    end
                end
            end

            for _, offset in positions do
                if (offset * Vector3.new(1, 0, 1)):Dot(diff) > -0.5 then
                    local pos = origin + offset * (7 - math.min(self.Offset, 1))

                    if checkPoint(pos, overlapParams) then
                        table.insert(scanPositions, pos)
                    end
                end
            end

            for _, hitbox in hitboxPositions do
                for _, pos in scanPositions do
                    local ray = WS:Raycast(hitbox, (pos - hitbox), rayParams)

                    if not ray then
                        if not exactTarget then self.Cache[part] = {pos, hitbox ~= target and hitbox or nil} end
                        return pos, hitbox
                    end
                end
            end
        end

        function OriginScanner:UpdateIgnore(ignoreList)
            rayParams.FilterDescendantsInstances = ignoreList
            overlapParams.FilterDescendantsInstances = ignoreList
        end
    end)

    -- Standalone replacement for the original Vape entity lookup.
    local entitylib = {List = {}}
    local localPositions = {}
    local function updateEntities()
        local character = lplr.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        entitylib.isAlive = root ~= nil and hum ~= nil and hum.Health > 0
        entitylib.character = entitylib.isAlive and {RootPart = root, Humanoid = hum, Character = character} or nil
        local list, ignore = {}, {}
        for _, player in ipairs(Players:GetPlayers()) do
            local char = player.Character
            if char then
                table.insert(ignore, char)
                if player ~= lplr then
                    local head = char:FindFirstChild("Head")
                    local targetRoot = char:FindFirstChild("HumanoidRootPart")
                    local h = char:FindFirstChildOfClass("Humanoid")
                    if head and targetRoot and h then
                        table.insert(list, {Player = player, Character = char, Head = head, RootPart = targetRoot, Humanoid = h})
                    end
                end
            end
        end
        entitylib.List = list
        OriginScanner:UpdateIgnore(ignore)
    end
    local function vulnerable(entity, attackCheck)
        local player, char, hum = entity.Player, entity.Character, entity.Humanoid
        if hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead or char:FindFirstChildWhichIsA("ForceField") then return false end
        if SETTINGS.TeamCheck and (player.Team == lplr.Team or player.Team == teams:FindFirstChild("Neutral")) then return false end
        if player.Team == teams:FindFirstChild("Inmates") then
            if attackCheck and lplr.Team == teams:FindFirstChild("Guards") and not char:GetAttribute("Hostile") then return false end
            if not char:GetAttribute("Hostile") and not char:GetAttribute("Trespassing") then return false end
        end
        return true
    end
    local function getMousePosition(camera)
        if inputService.TouchEnabled then return camera.ViewportSize / 2 end
        return inputService:GetMouseLocation()
    end
    local function wallcheck(origin, position, checkPosition, part, entity)
        local ray = WS:Raycast(position, origin - position, OriginScanner.Ray)
        if ray or WS:Raycast(origin, position - origin, OriginScanner.Ray) then
            return not checkPosition or not OriginScanner:Scan(checkPosition, position, ray and ray.Position + ray.Normal * 0.01 or nil, part, entity)
        end
        return false
    end
    local function getTarget(origin, limit, attackCheck)
        if not entitylib.isAlive then return end
        local forcedId = botForcedTargetId()
        if forcedId then
            for _, entity in ipairs(entitylib.List) do
                if entity.Player.UserId == forcedId and entity.Humanoid.Health > 0 then
                    local forcedPart = entity.Head or entity.RootPart
                    if forcedPart and (forcedPart.Position - origin).Magnitude <= limit then
                        return entity, forcedPart
                    end
                end
            end
            return
        end
        if rand:NextNumber(0, 100) > SETTINGS.HitChance then return end
        local camera = WS.CurrentCamera
        if not camera then return end
        local partName = rand:NextNumber(0, 100) < SETTINGS.HeadshotChance and "Head" or "RootPart"
        local mouse, candidates = getMousePosition(camera), {}
        for _, entity in ipairs(entitylib.List) do
            local part = entity[partName]
            local pos, visible = camera:WorldToViewportPoint(part.Position)
            if visible and vulnerable(entity, attackCheck) and (part.Position - origin).Magnitude <= limit then
                local distance = (mouse - Vector2.new(pos.X, pos.Y)).Magnitude
                if distance <= SETTINGS.Range then
                    table.insert(candidates, {Entity = entity, Part = part, Magnitude = distance})
                end
            end
        end
        table.sort(candidates, function(a, b) return a.Magnitude < b.Magnitude end)
        for _, candidate in ipairs(candidates) do
            local blocked = wallcheck(origin, candidate.Part.Position, wallbangEnabled and entitylib.character.RootPart.Position or nil, candidate.Part, candidate.Entity)
            if blocked and wallbangV2Enabled and attackCheck and v2Scan then
                local newOrigin, _, v2Blocked = v2Scan(origin, candidate.Part.Position, candidate.Part, candidate.Entity)
                blocked = v2Blocked and not newOrigin
            end
            if not blocked then return candidate.Entity, candidate.Part end
        end
    end

    local manualRay = RaycastParams.new()
    manualRay.FilterType = Enum.RaycastFilterType.Include
    manualRay.RespectCanCollide = false
    local mouse = lplr:GetMouse()

    local function getManualTarget(origin, aimPoint, limit, attackCheck)
        if typeof(aimPoint) ~= "Vector3" or limit <= 0 then return end
        local characters = {}
        for _, entity in ipairs(entitylib.List) do
            if vulnerable(entity, attackCheck) then
                table.insert(characters, entity.Character)
            end
        end
        if #characters == 0 then return end
        manualRay.FilterDescendantsInstances = characters

        local function cast(rayOrigin, rayDirection)
            if rayDirection.Magnitude < 0.001 then return end
            local result = WS:Raycast(rayOrigin, rayDirection.Unit * limit, manualRay)
            if not result then return end
            if (result.Position - origin).Magnitude > limit then return end
            for _, entity in ipairs(entitylib.List) do
                if result.Instance:IsDescendantOf(entity.Character) and vulnerable(entity, attackCheck) then
                    return entity, result.Instance, result.Position
                end
            end
        end

        local entity, part, point = cast(origin, aimPoint - origin)
        if entity then return entity, part, point end

        local camera = WS.CurrentCamera
        if not camera then return end
        local ray
        if inputService.TouchEnabled or inputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
            local center = camera.ViewportSize / 2
            ray = camera:ViewportPointToRay(center.X, center.Y)
        else
            ray = mouse.UnitRay
        end
        return cast(ray.Origin, ray.Direction)
    end

    -- Silent Aimbot and either Wallbang mode share one hook; independent aim state.
    local function Hook(...)
        if not active() then return old(...) end
        local origin, direction = ...
        if typeof(origin) ~= "Vector3" or not entitylib.isAlive then return old(...) end
        local gundata = debug.getupvalue(pl.Shoot, 10)
        if type(gundata) ~= "table" then gundata = nil end
        local tool = lplr.Character and lplr.Character:FindFirstChildWhichIsA("Tool")
        local limit = gundata and tonumber(gundata.Range) or (tool and tonumber(tool:GetAttribute("Range"))) or 1000
        local attackCheck = (not gundata or gundata.Behavior ~= "Taser") and (not tool or tool.Name ~= "Taser")
        local entity, targetPart, targetPoint
        local manual = false
        local forcedBotTarget = botForcedTargetId() ~= nil
        if silentAimEnabled or forcedBotTarget then
            entity, targetPart = getTarget(origin, limit, attackCheck)
            targetPoint = targetPart and targetPart.Position
        end
        if not entity and wallbangEnabled then
            entity, targetPart, targetPoint = getManualTarget(origin, direction, limit, attackCheck)
            manual = true
        end
        if not entity and wallbangV2Enabled and attackCheck and v2ManualTarget then
            entity, targetPart, targetPoint = v2ManualTarget(origin, direction, limit)
            manual = true
        end
        if not entity then return old(...) end

        local args = table.pack(...)
        if not manual then args[2] = targetPoint end

        if (wallbangV2Enabled or forcedBotTarget) and attackCheck and v2Scan then
            local newOrigin, hit, blocked = v2Scan(origin, targetPoint, targetPart, entity)
            if blocked then
                if not newOrigin then return old(...) end
                local changed = false
                for index, value in debug.getstack(3) do
                    if value == origin then debug.setstack(3, index, newOrigin); changed = true end
                end
                if not changed then return old(...) end
                args[1], args[2] = newOrigin, targetPoint
                if hit then return targetPart, hit end
            elseif manual then
                return old(...)
            end
        elseif wallbangEnabled then
            local ray = WS:Raycast(targetPoint, origin - targetPoint, OriginScanner.Ray)
            if (not manual and OriginScanner.Cache[targetPart]) or ray
                or WS:Raycast(origin, targetPoint - origin, OriginScanner.Ray) then
                local newOrigin, hit = OriginScanner:Scan(
                    entitylib.character.RootPart.Position, targetPoint,
                    ray and ray.Position + ray.Normal * 0.01 or nil,
                    targetPart, entity, manual
                )
                -- If the exact manual impact cannot be reached, use the original
                -- scanner for the SAME manually selected character, not SilentAim.
                if manual and not newOrigin then
                    OriginScanner.Cache[targetPart] = nil
                    newOrigin, hit = OriginScanner:Scan(
                        entitylib.character.RootPart.Position, targetPoint,
                        ray and ray.Position + ray.Normal * 0.01 or nil,
                        targetPart, entity, false
                    )
                    OriginScanner.Cache[targetPart] = nil
                end
                if newOrigin then
                    for index, value in debug.getstack(3) do
                        if value == origin then debug.setstack(3, index, newOrigin) end
                    end
                    args[1] = newOrigin
                    args[2] = targetPoint
                    if hit then return targetPart, hit end
                elseif manual then
                    return old(...)
                end
            elseif manual then
                return old(...)
            end
        end
        return old(table.unpack(args, 1, args.n))
    end

    local function findBullet()
        if type(getconnections) ~= "function" or type(debug.getupvalue) ~= "function" then return nil end
        local home = playerGui:FindFirstChild("Home")
        local hud = home and home:FindFirstChild("hud")
        local action = hud and hud:FindFirstChild("ActionArea")
        if not action then return nil end
        for _, connection in getconnections(action.InputBegan) do
            if type(connection.Function) == "function" then
                local ok, shoot, bullet = pcall(function()
                    local shoot = debug.getupvalue(connection.Function, 2)
                    if type(shoot) == "function" then
                        return shoot, debug.getupvalue(shoot, 16)
                    end
                end)
                if ok and type(shoot) == "function" and type(bullet) == "function" then
                    return shoot, bullet
                end
            end
        end
    end
    local function detach()
        if hookedBullet and old then
            local ok = false
            if type(restorefunction) == "function" then ok = pcall(restorefunction, hookedBullet) end
            if not ok then ok = pcall(hookfunction, hookedBullet, old) end
            if not ok then return false end
        end
        hookedBullet, old = nil, nil
        return true
    end
    local function attach(shoot, bullet)
        if hookedBullet == bullet and old then pl.Shoot = shoot; return true end
        if not detach() then return false end
        pl.Shoot = shoot
        old = hookfunction(bullet, function(...) return Hook(...) end)
        hookedBullet = bullet
        return type(old) == "function"
    end

    local frameConnection
    local function stop()
        silentAimEnabled, wallbangEnabled, wallbangV2Enabled = false, false, false
        if frameConnection then frameConnection:Disconnect(); frameConnection = nil end
        local restored = detach()
        if not restored then warn("[SilentAim/Wallbang] Could not restore original hook; disabled redirect.") end
        table.clear(localPositions)
        table.clear(OriginScanner.Cache)
        OriginScanner.Offset = 0
        if v2Reset then v2Reset() end
        return restored
    end
    local function hasSilentAPIs()
        return type(hookfunction) == "function" and type(getconnections) == "function"
            and type(debug.getupvalue) == "function" and type(debug.getstack) == "function"
            and type(debug.setstack) == "function"
    end
    local nextDiscovery = 0
    local function start(quiet)
        if frameConnection then return true end
        if not hasSilentAPIs() then
            warn("[SilentAim/Wallbang] Required original executor APIs are unavailable.")
            return false
        end
        local ok, result = pcall(function()
            local shoot, bullet = findBullet()
            if not bullet then return false end
            updateEntities()
            if wallbangV2Enabled and v2Update then v2Update() end
            return attach(shoot, bullet)
        end)
        if not ok or not result then
            stop()
            if not quiet then
                warn("[SilentAim/Wallbang] Original gun controller unavailable: " .. tostring(result))
            end
            return false
        end
        nextDiscovery = 0
        frameConnection = runService.RenderStepped:Connect(function()
            if not active() or not alive then return end
            local success, err = pcall(function()
                table.clear(OriginScanner.Cache)
                updateEntities()
                local now = os.clock()
                if wallbangV2Enabled and v2Update then v2Update() end
                if entitylib.isAlive and wallbangEnabled then
                    while localPositions[1] and now - localPositions[1][2] > 0.1 do table.remove(localPositions, 1) end
                    local pos = entitylib.character.RootPart.Position
                    table.insert(localPositions, {pos, now})
                    OriginScanner.Offset = (pos - localPositions[1][1]).Magnitude
                else
                    table.clear(localPositions)
                    OriginScanner.Offset = 0
                end
                if now >= nextDiscovery then
                    nextDiscovery = now + 1
                    local shoot, bullet = findBullet()
                    if bullet and bullet ~= hookedBullet then
                        if not attach(shoot, bullet) then error("Could not update gun controller hook") end
                    elseif bullet then
                        pl.Shoot = shoot
                    end
                end
            end)
            if not success then stop(); warn("[SilentAim/Wallbang] " .. tostring(err)) end
        end)
        return true
    end

    local function applyToggleState(quiet)
        if wallbangV2Enabled and v2Update then v2Update() elseif v2Reset then v2Reset() end
        table.clear(OriginScanner.Cache)
        if not wallbangEnabled then
            table.clear(localPositions)
            OriginScanner.Offset = 0
        end
        if active() then
            if not frameConnection then
                if not start(quiet) and not hasSilentAPIs() then
                    -- This executor does not have the needed functions. Turn the
                    -- switches back off so the window shows the real state.
                    silentAimEnabled, wallbangEnabled, wallbangV2Enabled = false, false, false
                    S.toggles.silent_aimbot, S.toggles.wallbang, S.toggles.wallbang_V2 = false, false, false
                    if S.syncUI then pcall(S.syncUI) end
                end
            end
        else
            stop()
        end
    end
    -- The window switches in S.toggles are the source of truth. Keep the
    -- original module flags equal to them.
    local function syncFromUI(quiet)
        local wantSilent = S.toggles.silent_aimbot == true
        local wantWallbang = S.toggles.wallbang == true
        local wantV2 = S.toggles.wallbang_V2 == true
        if wantWallbang and wantV2 then wantV2 = false end
        if silentAimEnabled ~= wantSilent or wallbangEnabled ~= wantWallbang or wallbangV2Enabled ~= wantV2 then
            silentAimEnabled, wallbangEnabled, wallbangV2Enabled = wantSilent, wantWallbang, wantV2
            applyToggleState(quiet)
        elseif (wantSilent or wantWallbang or wantV2) and not frameConnection then
            applyToggleState(true)
        end
    end
    onToggle.silent_aimbot = function(state)
        S.toggles.silent_aimbot = state == true
        syncFromUI(false)
    end
    onToggle.wallbang = function(state)
        S.toggles.wallbang = state == true
        if S.toggles.wallbang then S.toggles.wallbang_V2 = false end
        if S.syncUI then pcall(S.syncUI) end
        syncFromUI(false)
    end
    onToggle.wallbang_V2 = function(state)
        S.toggles.wallbang_V2 = state == true
        if S.toggles.wallbang_V2 then S.toggles.wallbang = false end
        if S.syncUI then pcall(S.syncUI) end
        syncFromUI(false)
    end
    -- If the gun controller is not ready yet when a switch is turned on
    -- (for example, no gun in hand), try again about once a second.
    task.spawn(function()
        while ydAlive do
            task.wait(1)
            local want = S.toggles.silent_aimbot == true or S.toggles.wallbang == true or S.toggles.wallbang_V2 == true
            if want and not frameConnection and hasSilentAPIs() then
                syncFromUI(true)
            end
        end
    end)

    -- Wallbang v2: original scanner, driven by the shared shooting hook above.
    do
        local mouse2 = lplr:GetMouse()
        local function checkPoint2(pos, params)
            for _, part in WS:GetPartBoundsInRadius(pos, 0, params) do
                if part.CanCollide and (part:GetClosestPointOnSurface(pos) - pos).Magnitude <= 0.0001 then
                    return false
                end
            end
            return true
        end

        local OriginScanner = {Offset = 0}
        run(function()
            local rayParams = RaycastParams.new()
            local overlapParams = OverlapParams.new()
            pcall(function() rayParams.CollisionGroup = "ClientBullet" end)
            rayParams.FilterType = Enum.RaycastFilterType.Exclude
            pcall(function() overlapParams.CollisionGroup = "ClientBullet" end)
            overlapParams.FilterType = Enum.RaycastFilterType.Exclude
            OriginScanner.Ray = rayParams

            local positions = {
                Vector3.new(0, 1, 0),
                Vector3.new(1, 0, 0),
                Vector3.new(0.7, -0.5, -0.5),
                Vector3.new(-0.1, -0.8, -0.8),
                Vector3.new(-0.8, -0.5, -0.5),
                Vector3.new(-1, 0, 0),
                Vector3.new(-0.8, 0.4, 0.4),
                Vector3.new(0, 0.7, 0.7),
                Vector3.new(0.7, 0.5, 0.5),
                Vector3.new(1, 0, 0),
                Vector3.new(0.7, 0, -0.8),
                Vector3.new(-0.1, 0, -1),
                Vector3.new(-0.8, 0, -0.8),
                Vector3.new(-1, 0, 0),
                Vector3.new(-0.8, 0, 0.7),
                Vector3.new(0, 0, 1),
                Vector3.new(0.7, 0, 0.7),
                Vector3.new(1, 0, 0),
                Vector3.new(0.7, 0.4, -0.5),
                Vector3.new(-0.1, 0.7, -0.8),
                Vector3.new(-0.8, 0.4, -0.5),
                Vector3.new(-1, -0.1, 0),
                Vector3.new(-0.8, -0.5, 0.4),
                Vector3.new(0, -0.8, 0.7),
                Vector3.new(0.7, -0.6, 0.5),
                Vector3.new(0, -1, 0)
            }

            function OriginScanner:Scan(origin, target, extra, part, entity)
                -- Do not reuse a cached hit from a previous manual shot.

                local hitboxPositions = {}
                if checkPoint2(target, overlapParams) then
                    if extra and (origin - extra).Magnitude < 7.5 then
                        return extra
                    end

                    table.insert(hitboxPositions, target)
                end

                local scanPositions = {origin}
                local horizontal = (target - origin) * Vector3.new(1, 0, 1)
                local diff = horizontal.Magnitude > 0.0001 and horizontal.Unit or Vector3.zero
                for _, normal in Enum.NormalId:GetEnumItems() do
                    local offset = Vector3.fromNormalId(normal)

                    if (offset * Vector3.new(1, 0, 1)):Dot(-diff) > -0.5 then
                        local pos = entity.RootPart.Position + offset * 7.4

                        if checkPoint2(pos, overlapParams) then
                            table.insert(hitboxPositions, pos)
                        end
                    end
                end

                for _, offset in positions do
                    if (offset * Vector3.new(1, 0, 1)):Dot(diff) > -0.5 then
                        local pos = origin + offset * (7 - math.min(self.Offset, 1))

                        if checkPoint2(pos, overlapParams) then
                            table.insert(scanPositions, pos)
                        end
                    end
                end

                for _, hitbox in hitboxPositions do
                    for _, pos in scanPositions do
                        local ray = WS:Raycast(hitbox, (pos - hitbox), rayParams)

                        if not ray then
                            return pos, hitbox
                        end
                    end
                end
            end

            function OriginScanner:UpdateIgnore(ignoreList)
                rayParams.FilterDescendantsInstances = ignoreList
                overlapParams.FilterDescendantsInstances = ignoreList
            end
        end)

        -- Only consider geometry intersected by the player's actual shot ray.
        local localPositions = {}
        local manualRay = RaycastParams.new()
        manualRay.FilterType = Enum.RaycastFilterType.Include
        manualRay.RespectCanCollide = false
        -- Keep the manual character-selection ray independent of the bullet collision group.
        local localRoot
        local function updateEntities()
            local character = lplr.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local hum = character and character:FindFirstChildOfClass("Humanoid")
            localRoot = root and hum and hum.Health > 0 and root or nil
            local targets, ignore = {}, {}
            for _, player in ipairs(Players:GetPlayers()) do
                local char = player.Character
                if char then
                    table.insert(ignore, char)
                    if player ~= lplr then
                        local h = char:FindFirstChildOfClass("Humanoid")
                        if h and h.Health > 0 then table.insert(targets, char) end
                    end
                end
            end
            manualRay.FilterDescendantsInstances = targets
            OriginScanner:UpdateIgnore(ignore)
        end

        local function manualHit(origin, aimPosition, limit)
            local function cast(start, direction)
                if direction.Magnitude < 0.0001 then return nil end
                local hit = WS:Raycast(start, direction.Unit * limit, manualRay)
                if hit and (hit.Position - origin).Magnitude <= limit then return hit end
            end
            local hit = cast(origin, aimPosition - origin)
            if hit then return hit end
            local camera = WS.CurrentCamera
            if not camera then return nil end
            local ray
            if inputService.TouchEnabled or inputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
                local center = camera.ViewportSize / 2
                ray = camera:ViewportPointToRay(center.X, center.Y)
            else
                ray = mouse2.UnitRay
            end
            return cast(ray.Origin, ray.Direction)
        end

        v2ManualTarget = function(origin, aimPosition, limit)
            if typeof(aimPosition) ~= "Vector3" or limit <= 0 or not localRoot or not localRoot.Parent then return end
            local tool = lplr.Character and lplr.Character:FindFirstChildWhichIsA("Tool")
            if tool and tool.Name == "Taser" then return end
            local hit = manualHit(origin, aimPosition, limit)
            if not hit or hit.Instance.Name == "RiotShieldPart" then return end
            local char = hit.Instance.Parent
            while char and not (char:IsA("Model") and Players:GetPlayerFromCharacter(char)) do char = char.Parent end
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root or char:FindFirstChildWhichIsA("ForceField") then return end
            return {RootPart = root, Character = char}, hit.Instance, hit.Position
        end
        v2Scan = function(origin, target, part, entity)
            if not localRoot or not localRoot.Parent then return nil, nil, true end
            local reverse = WS:Raycast(target, origin - target, OriginScanner.Ray)
            if not reverse and not WS:Raycast(origin, target - origin, OriginScanner.Ray) then return nil, nil, false end
            local newOrigin, alternate = OriginScanner:Scan(localRoot.Position, target,
                reverse and reverse.Position + reverse.Normal * 0.01 or nil, part, entity)
            return newOrigin, alternate, true
        end
        v2Reset = function()
            table.clear(localPositions)
            OriginScanner.Offset = 0
            localRoot = nil
        end
        v2Update = function()
            updateEntities()
            local now = os.clock()
            if localRoot then
                while localPositions[1] and now - localPositions[1][2] > 0.1 do table.remove(localPositions, 1) end
                local pos = localRoot.Position
                table.insert(localPositions, {pos, now})
                OriginScanner.Offset = (pos - localPositions[1][1]).Magnitude
            else
                v2Reset()
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Riot Shield Wallbang: other players' riot shields stop blocking your shots.
-- ---------------------------------------------------------------------------
do
    local original = setmetatable({}, { __mode = "k" })
    local token = 0
    local function restoreAll()
        for shield, canQuery in pairs(original) do
            pcall(function() shield.CanQuery = canQuery end)
        end
        table.clear(original)
    end
    local function apply()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local character = plr.Character
                local shield = character and character:FindFirstChild("RiotShieldPart")
                if shield and shield:IsA("BasePart") then
                    if original[shield] == nil then original[shield] = shield.CanQuery end
                    shield.CanQuery = false
                end
            end
        end
    end
    onToggle.riot_wallbang = function(state)
        token += 1
        if not state then restoreAll(); return end
        local myToken = token
        task.spawn(function()
            while token == myToken and S.toggles.riot_wallbang do
                pcall(apply)
                task.wait(0.05)
            end
        end)
    end
end

-- ---------------------------------------------------------------------------
-- Vehicle Wallbang: your bullets pass through cars.
-- ---------------------------------------------------------------------------
do
    local enabled = false
    local activeParams, addedContainer = nil, nil
    local function findShootParams()
        if type(getconnections) ~= "function" or type(debug.getupvalue) ~= "function" then return nil end
        for _, c in getconnections(LocalPlayer.CharacterAdded) do
            if type(c.Function) == "function" then
                local ok, params = pcall(function()
                    if not debug.info(c.Function, "s"):find("GunController", 1, true) then return end
                    return debug.getupvalue(c.Function, 2)
                end)
                if ok and typeof(params) == "RaycastParams"
                    and params.FilterType == Enum.RaycastFilterType.Exclude then
                    return params
                end
            end
        end
    end
    local function restore()
        local params, car = activeParams, addedContainer
        activeParams, addedContainer = nil, nil
        if params and car then
            pcall(function()
                local list = params.FilterDescendantsInstances
                for i = #list, 1, -1 do
                    if list[i] == car then table.remove(list, i) end
                end
                params.FilterDescendantsInstances = list
            end)
        end
    end
    local function apply()
        local params = findShootParams()
        local car = WS:FindFirstChild("CarContainer")
        if not params or not car then return false end
        if activeParams ~= params or (addedContainer and addedContainer ~= car) then
            restore()
            activeParams = params
        end
        local list = params.FilterDescendantsInstances
        if not table.find(list, car) then
            table.insert(list, car)
            params.FilterDescendantsInstances = list
            addedContainer = car
        end
        return true
    end
    onToggle.vehicle_wallbang = function(state)
        if not state then enabled = false; restore(); return end
        local ok, result = pcall(apply)
        if not ok or not result then
            restore()
            S.toggles.vehicle_wallbang = false
            warn("[Arsenic] Vehicle Wallbang: car data not ready. Try again in game.")
            return
        end
        enabled = true
        task.spawn(function()
            while enabled and S.toggles.vehicle_wallbang do
                task.wait(0.25)
                if not enabled or not S.toggles.vehicle_wallbang then break end
                pcall(apply)
            end
        end)
    end
    LocalPlayer.CharacterAdded:Connect(function()
        task.defer(function()
            if enabled and S.toggles.vehicle_wallbang then pcall(apply) end
        end)
    end)
end

-- ---------------------------------------------------------------------------
-- Get All Guns: original y0ungDare code. Teleports to each gun pickup, touches
-- it, then puts you back. Needs the executor function firetouchinterest.
-- ---------------------------------------------------------------------------
do
    local guardGuns = {
        ["MP5"] = Vector3.new(814, 104, 2230),
        ["Remington 870"] = Vector3.new(821, 104, 2230),
        ["M700"] = Vector3.new(836, 103, 2230),
        ["M4A1"] = Vector3.new(848, 103, 2229),
    }
    local crimGuns = {
        ["Remington 870"] = Vector3.new(-938, 98, 2040),
        ["AK-47"] = Vector3.new(-931.78, 94.37, 2039.39),
        ["M700"] = Vector3.new(836.15, 100.80, 2229.57),
        ["FAL"] = Vector3.new(-903, 100, 2048),
    }
    local PICKUP_DELAY = 0.15
    local ARRIVAL_DELAY = 0.1
    local busy = false

    local function grabGun(pos)
        local c = LocalPlayer.Character
        if not c then return end
        local hrp = c:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local old = hrp.CFrame
        hrp.CFrame = CFrame.new(pos)
        task.wait(ARRIVAL_DELAY)
        if type(firetouchinterest) == "function" then
            pcall(function()
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("TouchTransmitter") and obj.Parent and obj.Parent:IsA("BasePart") then
                        if (obj.Parent.Position - pos).Magnitude < 5 then
                            firetouchinterest(hrp, obj.Parent, 0)
                            firetouchinterest(hrp, obj.Parent, 1)
                        end
                    end
                end
            end)
        else
            warn("[Arsenic] Get All Guns: firetouchinterest is unavailable; pickup is not guaranteed.")
        end
        task.wait(PICKUP_DELAY)
        if hrp.Parent then hrp.CFrame = old end
    end

    onClick.get_all_guns = function(label)
        if busy then return end
        busy = true
        if label and label.Parent then label.Text = "Collecting..." end
        local collectedNames = {}
        for name, pos in pairs(crimGuns) do
            if not collectedNames[name] then
                collectedNames[name] = true
                grabGun(pos)
            end
        end
        for name, pos in pairs(guardGuns) do
            if not collectedNames[name] then
                collectedNames[name] = true
                grabGun(pos)
            end
        end
        if label and label.Parent then label.Text = "Teleport To All Guns" end
        busy = false
    end
end

-- ---------------------------------------------------------------------------
-- Gun Sound: original y0ungDare gun sound changer for your own guns.
-- The 0.25 second loop runs all the time, like the original, so the sound
-- goes back to normal when you turn the switch off.
-- ---------------------------------------------------------------------------
do
    local ok, err = pcall(function()
        local sounds = {
            {"AWP", "132602247378058"}, {"Desert Eagle", "82286818216627"}, {"Glock", "6581933860"},
            {"MP40", "103807799095792"}, {"Ray Gun", "131179973"}, {"DTIR", "139587187673667"},
            {"Laser", "94084778213749"}, {"Anime Girl", "104321578550512"}, {"Galaga", "3038719943"},
            {"Barrett Cal", "3383318550"}, {"Pindad SS2", "18620503407"}, {"Revolver", "120771468205926"},
            {"Dart Gun", "5924183835"}, {"Death Machine", "119003065336638"},
        }
        local selected = tonumber(S.choices.gun_sound_selection) or 1
        if sounds[selected] == nil then selected = 1 end
        local enabled = false
        local defaults = setmetatable({}, {__mode = "k"})
        local toolDefaults = {} -- Keep the real original sound across re-equips.

        local function updateSounds()
            local character = LocalPlayer.Character
            local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
            for _, container in ipairs({character, backpack}) do
                if container then
                    for _, tool in ipairs(container:GetChildren()) do
                        if tool:IsA("Tool") then
                            for _, obj in ipairs(tool:GetDescendants()) do
                                if obj:IsA("Sound") and obj.Name == "ShootSound" then
                                    -- Store originals by weapon name as well as instance, so
                                    -- new Sound instances cannot mistake our replacement for default.
                                    local original = defaults[obj]
                                    if not original then
                                        original = toolDefaults[tool.Name]
                                        if not original then
                                            original = {id = obj.SoundId, volume = obj.Volume}
                                            toolDefaults[tool.Name] = original
                                        end
                                        defaults[obj] = original
                                    end
                                    if enabled then
                                        local targetId = "rbxassetid://" .. sounds[selected][2]
                                        if obj.SoundId ~= targetId then obj.SoundId = targetId end
                                        obj.Volume = 1
                                    else
                                        if obj.SoundId ~= original.id then obj.SoundId = original.id end
                                        if obj.Volume ~= original.volume then obj.Volume = original.volume end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        -- Capture the original weapon sounds before enabling the changer.
        updateSounds()
        onToggle.gun_sound = function(state)
            enabled = state == true
            S.toggles.gun_sound = enabled
            updateSounds() -- Restore immediately when switched OFF.
        end
        onChoice.gun_sound_selection = function(value)
            selected = tonumber(value) or 1
            if sounds[selected] == nil then selected = 1 end
            S.choices.gun_sound_selection = selected
            updateSounds()
        end
        task.spawn(function()
            while ydAlive do
                task.wait(0.25)
                pcall(updateSounds)
            end
        end)
    end)
    if not ok then warn("[Arsenic] Gun Sound: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- Laser Attachment: original y0ungDare laser sight (client-side visual).
-- Attaches to the equipped gun and points at your cursor.
-- ---------------------------------------------------------------------------
do
    local ok, err = pcall(function()
        local player = LocalPlayer
        local mouse = player:GetMouse()
        local laserPalette = {
            Purple = Color3.fromRGB(178, 45, 255),
            Red = Color3.fromRGB(255, 35, 45),
            Green = Color3.fromRGB(30, 255, 85),
            Blue = Color3.fromRGB(35, 115, 255),
        }
        local laserColorNames = {"Purple", "Red", "Green", "Blue"}
        local function laserColor()
            local name = laserColorNames[tonumber(S.choices.laser_color) or 1] or "Purple"
            return laserPalette[name] or laserPalette.Purple
        end
        local knownGuns = {
            ["AK-47"] = true, ["M4A1"] = true, ["M9"] = true,
            ["MP5"] = true, ["Remington 870"] = true,
            ["Revolver"] = true, ["FAL"] = true, ["M700"] = true,
        }
        local gunFolder = ReplicatedStorage:FindFirstChild("Tools")
        gunFolder = gunFolder and gunFolder:FindFirstChild("Guns")
        if gunFolder then
            for _, item in ipairs(gunFolder:GetChildren()) do
                if item:IsA("Tool") then knownGuns[item.Name] = true end
            end
        end

        local currentTool, originAttachment, endPart, beam, glow
        local function clearLaser()
            if originAttachment then originAttachment:Destroy() end
            if endPart then endPart:Destroy() end
            currentTool, originAttachment, endPart, beam, glow = nil, nil, nil, nil, nil
        end

        local function attachLaser(tool)
            if currentTool == tool then return end
            clearLaser()
            if not S.toggles.laser_attachment or not tool or not knownGuns[tool.Name] then return end
            local handle = tool:FindFirstChild("Handle")
            if not handle or not handle:IsA("BasePart") then return end
            currentTool = tool

            -- Laser starts slightly in front of the weapon handle.
            originAttachment = Instance.new("Attachment")
            originAttachment.Name = "y0ungDarePurpleLaserMuzzle"
            originAttachment.Position = Vector3.new(0, 0, -math.max(handle.Size.Z * 0.5, 0.15))
            originAttachment.Parent = handle

            endPart = Instance.new("Part")
            endPart.Name = "y0ungDarePurpleLaserEndpoint"
            endPart.Size = Vector3.new(0.05, 0.05, 0.05)
            endPart.Transparency = 1
            endPart.Anchored = true
            endPart.CanCollide = false
            endPart.CanTouch = false
            endPart.CanQuery = false
            endPart.Parent = workspace
            local endAttachment = Instance.new("Attachment")
            endAttachment.Parent = endPart

            beam = Instance.new("Beam")
            beam.Name = "y0ungDarePurpleLaser"
            beam.Attachment0 = originAttachment
            beam.Attachment1 = endAttachment
            beam.FaceCamera = true
            beam.Width0 = 0.09
            beam.Width1 = 0.055
            beam.LightEmission = 1
            beam.LightInfluence = 0
            beam.Color = ColorSequence.new(laserColor())
            beam.Transparency = NumberSequence.new(0.08)
            beam.Parent = originAttachment

            glow = Instance.new("PointLight")
            glow.Name = "PurpleLaserGlow"
            glow.Color = laserColor()
            glow.Brightness = 1.5
            glow.Range = 5
            glow.Parent = originAttachment
        end

        local function equippedGun()
            local character = player.Character
            if not character then return nil end
            for _, child in ipairs(character:GetChildren()) do
                if child:IsA("Tool") and knownGuns[child.Name] and child:FindFirstChild("Handle") then
                    return child
                end
            end
            return nil
        end

        local connection
        connection = ydConnect(RunService.RenderStepped, function(dt)
            if not ydAlive then
                clearLaser()
                connection:Disconnect()
                return
            end
            local tool = S.toggles.laser_attachment and equippedGun() or nil
            if beam and glow then
                local currentColor = laserColor()
                beam.Color = ColorSequence.new(currentColor)
                glow.Color = currentColor
            end
            if currentTool and (not originAttachment or not originAttachment.Parent or not endPart or not endPart.Parent) then
                clearLaser()
            end
            if tool ~= currentTool then
                attachLaser(tool)
            end
            if not currentTool or not originAttachment or not endPart then return end
            if not originAttachment.Parent or not currentTool.Parent then
                clearLaser()
                return
            end
            -- Mouse.Hit follows the aiming cursor; cast from the muzzle so the
            -- laser stops on nearby walls instead of passing through them.
            local origin = originAttachment.WorldPosition
            local aim = mouse.Hit.Position
            local direction = aim - origin
            if direction.Magnitude < 0.1 then
                direction = originAttachment.WorldCFrame.LookVector * 1000
            end
            direction = direction.Unit * 1000
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {player.Character, endPart}
            local hit = workspace:Raycast(origin, direction, params)
            endPart.Position = hit and hit.Position or (origin + direction)
        end)
        onToggle.laser_attachment = function(state)
            if not state then clearLaser() end
        end
    end)
    if not ok then warn("[Arsenic] Laser Attachment: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- Custom Bullet Color: original y0ungDare bullet and tracer recolor code.
-- ---------------------------------------------------------------------------
do
    local ok, err = pcall(function()
        local COLORS = {
            { 255, 0, 0 },     -- Red
            { 255, 125, 0 },   -- Orange
            { 255, 235, 0 },   -- Yellow
            { 0, 255, 90 },    -- Green
            { 0, 255, 255 },   -- Cyan
            { 0, 120, 255 },   -- Blue
            { 175, 85, 255 },  -- Purple
            { 255, 70, 190 },  -- Pink
            { 255, 255, 255 }, -- White
        }
        local function bulletColor()
            local c = COLORS[tonumber(S.choices.custom_bullet_color_choice) or 1] or COLORS[1]
            return Color3.fromRGB(c[1], c[2], c[3])
        end

        local function colorizeBullet(inst)
            if not S.toggles.custom_bullet_color or not inst then return end
            local col = bulletColor()
            if inst:IsA("BasePart") then
                pcall(function()
                    inst.Color = col
                    inst.Material = Enum.Material.Neon
                end)
            end
            if inst:IsA("Trail") then
                pcall(function() inst.Color = ColorSequence.new(col) end)
            end
            if inst:IsA("Beam") then
                pcall(function() inst.Color = ColorSequence.new(col) end)
            end
            if inst:IsA("ParticleEmitter") then
                pcall(function() inst.Color = ColorSequence.new(col) end)
            end
            if inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
                pcall(function() inst.Color = col end)
            end
        end

        local function hookBulletDescendant(d)
            if not S.toggles.custom_bullet_color then return end
            local n = (d.Name or ""):lower()
            if n:find("bullet") or n:find("tracer") or n:find("ray") or n:find("laser") then
                colorizeBullet(d)
                for _, c in ipairs(d:GetDescendants()) do
                    colorizeBullet(c)
                end
            end
        end

        ydConnect(WS.DescendantAdded, function(d)
            if not S.toggles.custom_bullet_color then return end
            task.defer(hookBulletDescendant, d)
        end)
        onChoice.custom_bullet_color_choice = function(value)
            S.choices.custom_bullet_color_choice = tonumber(value) or 1
        end
    end)
    if not ok then warn("[Arsenic] Custom Bullet Color: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- Anti-Kick protection: original y0ungDare Anti-Kick, Anti-Kick V2, V3, V4
-- and Anti-Force Kick codes. Each block is protected, so one failing feature
-- cannot stop the other ones.
-- ---------------------------------------------------------------------------

-- 1. Anti-Kick: stops the fast vehicle-seat fling that force kicks you.
do
    local ok, err = pcall(function()
        local enabled = false
        local generation = 0
        local safeCFrame = nil
        local heartbeatConnection = nil
        local characterConnection = nil
        local seatedConnection = nil

        local function disconnect(connection)
            if connection then
                pcall(function() connection:Disconnect() end)
            end
        end

        local function stopConnections()
            disconnect(heartbeatConnection)
            disconnect(characterConnection)
            disconnect(seatedConnection)
            heartbeatConnection = nil
            characterConnection = nil
            seatedConnection = nil
        end

        local function watchCharacter(character)
            disconnect(seatedConnection)
            seatedConnection = nil
            local humanoid = character and character:WaitForChild("Humanoid", 8)
            local root = character and character:WaitForChild("HumanoidRootPart", 8)
            if not humanoid or not root or not enabled then return end

            safeCFrame = root.CFrame
            seatedConnection = humanoid.Seated:Connect(function(active)
                if enabled and not active and root.Parent then
                    safeCFrame = root.CFrame
                end
            end)
        end

        local function startProtection()
            generation += 1
            local myGeneration = generation
            stopConnections()

            if LocalPlayer.Character then
                watchCharacter(LocalPlayer.Character)
            end

            characterConnection = LocalPlayer.CharacterAdded:Connect(function(character)
                if not enabled or generation ~= myGeneration then return end
                task.wait(0.15)
                if enabled and generation == myGeneration then
                    watchCharacter(character)
                end
            end)

            heartbeatConnection = RunService.Heartbeat:Connect(function()
                if not enabled or generation ~= myGeneration then return end

                local character = LocalPlayer.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local root = character and character:FindFirstChild("HumanoidRootPart")
                if not humanoid or not root or humanoid.Health <= 0 then return end

                if not humanoid.Sit then
                    safeCFrame = root.CFrame
                    return
                end

                local seat = humanoid.SeatPart
                if not seat then return end

                local suspicious = seat.AssemblyLinearVelocity.Magnitude > 350
                    or seat.AssemblyAngularVelocity.Magnitude > 150

                if suspicious then
                    humanoid.Sit = false
                    pcall(function()
                        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
                    end)
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                    if safeCFrame then
                        root.CFrame = safeCFrame + Vector3.new(0, 3, 0)
                    end
                end
            end)
        end

        onToggle.anti_kick = function(state)
            enabled = state == true
            if enabled then
                startProtection()
            else
                generation += 1
                stopConnections()
                safeCFrame = nil
            end
        end
    end)
    if not ok then warn("[Arsenic] Anti-Kick: " .. tostring(err)) end
end

-- 2. Anti-Kick V2: original Anti-Kick V2 (keeps the simulation radius at 0).
do
    local ok, err = pcall(function()
        local HttpService = game:GetService("HttpService")
        local player = LocalPlayer
        local MOK_PRESENCE_FILE = "mok_presence.json"
        local mokUsers = {}
        local enabled = false
        local destroyed = false

        local function writeMokPresence()
            if type(isfile) ~= "function" or type(readfile) ~= "function" or type(writefile) ~= "function" then
                return
            end
            local data = {}
            local okExists, exists = pcall(isfile, MOK_PRESENCE_FILE)
            if okExists and exists then
                local okRead, raw = pcall(readfile, MOK_PRESENCE_FILE)
                if okRead and type(raw) == "string" and raw ~= "" then
                    local okDec, parsed = pcall(HttpService.JSONDecode, HttpService, raw)
                    if okDec and type(parsed) == "table" then data = parsed end
                end
            end
            local now = os.time()
            for k, v in pairs(data) do
                if type(v) ~= "table" or (now - (tonumber(v.ts) or 0)) > 20 then data[k] = nil end
            end
            if player then
                data[tostring(player.UserId)] = {ts = now, antiKick = _G.loop == true}
            end
            for k, v in pairs(data) do
                local uid = tonumber(k)
                if uid and type(v) == "table" then
                    mokUsers[uid] = {ts = tonumber(v.ts) or now, antiKick = v.antiKick == true}
                end
            end
            local okEnc, encoded = pcall(HttpService.JSONEncode, HttpService, data)
            if okEnc and type(encoded) == "string" then pcall(writefile, MOK_PRESENCE_FILE, encoded) end
        end

        local function setEnabled(val)
            enabled = val == true
            _G.loop = enabled
            writeMokPresence()
            if enabled then
                task.spawn(function()
                    while _G.loop and enabled and not destroyed do
                        if type(setsimulationradius) == "function" then pcall(setsimulationradius, 0) end
                        task.wait()
                    end
                end)
            end
        end
        onToggle.anti_kick_V2 = function(state)
            setEnabled(state)
        end
    end)
    if not ok then warn("[Arsenic] Anti-Kick V2: " .. tostring(err)) end
end

-- 3. Anti-Kick V3: original Anti-Kick V3 (simulation radius 0 and no replication focus).
do
    local ok, err = pcall(function()
        local function getEnv()
            if type(getgenv) == "function" then
                local okEnv, env = pcall(getgenv)
                if okEnv and type(env) == "table" then return env end
            end
            return shared
        end
        local antiKickV3Enabled = false
        local antiKickV3Connection
        local function stopAntiKickV3()
            if antiKickV3Connection then antiKickV3Connection:Disconnect(); antiKickV3Connection = nil end
        end
        local function setAntiKickV3(value)
            antiKickV3Enabled = value == true
            getEnv().ReplicationDisabled = antiKickV3Enabled
            stopAntiKickV3()
            if antiKickV3Enabled then
                antiKickV3Connection = RunService.Stepped:Connect(function()
                    if getEnv().ReplicationDisabled then
                        if type(setsimulationradius) == "function" then
                            pcall(setsimulationradius, 0)
                            if type(getsimulationradius) == "function" and getsimulationradius() ~= 0 then
                                error("Anti-Kick V3 simulation radius check failed", 0)
                            end
                        end
                        LocalPlayer.ReplicationFocus = nil
                    end
                end)
            else
                if type(setsimulationradius) == "function" then
                    pcall(setsimulationradius, 1000)
                    if type(getsimulationradius) == "function" and getsimulationradius() ~= 1000 then
                        error("Anti-Kick V3 simulation radius restore failed", 0)
                    end
                end
                LocalPlayer.ReplicationFocus = WS
            end
        end
        onToggle.anti_kick_V3 = setAntiKickV3
    end)
    if not ok then warn("[Arsenic] Anti-Kick V3: " .. tostring(err)) end
end

-- 4. Anti-Kick V4: original Anti-Kick V4 (continuous simulation radius loop).
do
    local ok, err = pcall(function()
        local function getEnv()
            if type(getgenv) == "function" then
                local okEnv, env = pcall(getgenv)
                if okEnv and type(env) == "table" then return env end
            end
            return shared
        end
        local antiKickV4Enabled = false
        local antiKickV4Generation = 0
        local function setAntiKickV4(value)
            antiKickV4Enabled = value == true
            antiKickV4Generation += 1
            local generation = antiKickV4Generation
            getEnv().ReplicationDisabled = antiKickV4Enabled
            if antiKickV4Enabled then
                task.spawn(function()
                    while antiKickV4Enabled and generation == antiKickV4Generation do
                        task.wait()
                        if type(setsimulationradius) == "function" then
                            pcall(setsimulationradius, getEnv().ReplicationDisabled and 0 or 1000)
                        end
                    end
                end)
            elseif type(setsimulationradius) == "function" then
                pcall(setsimulationradius, 1000)
            end
        end
        onToggle.anti_kick_v4 = setAntiKickV4
    end)
    if not ok then warn("[Arsenic] Anti-Kick V4: " .. tostring(err)) end
end

-- 5. Anti-Force Kick: original anti-fling + anti-force-kick code.
do
    local ok, err = pcall(function()
        local function getEnv()
            if type(getgenv) == "function" then
                local okEnv, env = pcall(getgenv)
                if okEnv and type(env) == "table" then return env end
            end
            return shared
        end
        local antiForceKickEnabled = false
        local antiForceKickCleanup

        local function stopAntiForceKick()
            if antiForceKickCleanup then
                local cleanup = antiForceKickCleanup
                antiForceKickCleanup = nil
                cleanup()
            end
        end

        local function startAntiForceKick()
            stopAntiForceKick()
            local env = getEnv()
            local player = LocalPlayer
            local cars = WS:FindFirstChild("CarContainer") or WS:WaitForChild("CarContainer", 10)
            if not cars then
                antiForceKickEnabled = false
                S.toggles.anti_force_kick = false
                if S.syncUI then pcall(S.syncUI) end
                warn("[Arsenic] Anti-Force Kick: CarContainer not found. Try again in game.")
                return
            end
            local modified, prompts, connections = {}, {}, {}
            local running = true
            env.ReplicationDisabled = true

            local function getHumanoid()
                local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                return h and h.Health > 0 and h or nil
            end
            local function connect(signal, fn)
                table.insert(connections, signal:Connect(fn))
            end
            local function modify(part)
                if not part:IsA("BasePart") or part.CollisionGroup == "Wheels" then return end
                modified[part] = modified[part] or {part.CanCollide, part.CanTouch}
                part.CanCollide, part.CanTouch = false, false
                if not (part:IsA("Seat") or part:IsA("VehicleSeat")) or part.Name ~= part.ClassName or prompts[part] then return end
                local prompt = Instance.new("ProximityPrompt")
                prompt.ActionText, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = "Enter", 10, false
                prompt.Enabled = false
                prompt.Parent = part
                prompts[part] = prompt
                prompt.Triggered:Connect(function()
                    local h = getHumanoid()
                    if h then part:Sit(h) end
                end)
            end

            connect(cars.DescendantAdded, modify)
            for _, part in cars:GetDescendants() do
                if part:IsA("BasePart") then modify(part) end
            end

            task.spawn(function()
                while running do
                    local h = getHumanoid()
                    for seat, prompt in pairs(prompts) do
                        if seat.Parent and prompt.Parent then
                            prompt.Enabled = not seat.Occupant and not (h and h.SeatPart)
                        end
                    end
                    if type(setsimulationradius) == "function" then
                        pcall(setsimulationradius, env.ReplicationDisabled and 0 or math.huge)
                    end
                    task.wait()
                end
            end)

            antiForceKickCleanup = function()
                running = false
                env.ReplicationDisabled = false
                for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
                for part, v in pairs(modified) do
                    if part.Parent then
                        pcall(function()
                            part.CanCollide, part.CanTouch = v[1], v[2]
                        end)
                    end
                end
                for _, prompt in pairs(prompts) do
                    pcall(function() prompt:Destroy() end)
                end
                if type(setsimulationradius) == "function" then pcall(setsimulationradius, math.huge) end
            end
        end

        local function setAntiForceKick(value)
            antiForceKickEnabled = value == true
            if antiForceKickEnabled then startAntiForceKick() else stopAntiForceKick() end
        end
        onToggle.anti_force_kick = setAntiForceKick
    end)
    if not ok then warn("[Arsenic] Anti-Force Kick: " .. tostring(err)) end
end


-- 6. Anti-Fling: original y0ungDare Anti-Fling (stops other players flinging you).
do
    local ok, err = pcall(function()
        local enabled = false
        local generation = 0
        local running = false
        local originalProperties = setmetatable({}, {__mode = "k"})
        local temporaryProperties = PhysicalProperties.new(0.01, 0, 0)

        local function applyToPlayer(player)
            local character = player.Character
            if not character then return end
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    if originalProperties[part] == nil then
                        originalProperties[part] = {
                            canCollide = part.CanCollide,
                            physical = part.CustomPhysicalProperties
                        }
                    end
                    part.CanCollide = false
                    part.CustomPhysicalProperties = temporaryProperties
                end
            end
        end

        local function restoreParts()
            for part, previous in pairs(originalProperties) do
                if part.Parent then
                    pcall(function()
                        part.CanCollide = previous.canCollide
                        part.CustomPhysicalProperties = previous.physical
                    end)
                end
                originalProperties[part] = nil
            end
        end

        local function runAntiFling()
            if not enabled or running then return end
            running = true
            local thisGeneration = generation
            task.spawn(function()
                while enabled and generation == thisGeneration and ydAlive do
                    RunService.Stepped:Wait()
                    if not enabled or generation ~= thisGeneration then break end
                    for _, player in ipairs(Players:GetPlayers()) do
                        if player ~= LocalPlayer then
                            applyToPlayer(player)
                        end
                    end
                end
                running = false
            end)
        end

        onToggle.anti_fling = function(state)
            enabled = state == true
            generation += 1
            if enabled then
                runAntiFling()
            else
                restoreParts()
            end
        end
    end)
    if not ok then warn("[Arsenic] Anti-Fling: " .. tostring(err)) end
end

-- 7. Anti-Sit: original y0ungDare ANTI-SIT (keeps you out of seats).
do
    local ok, err = pcall(function()
        local player = LocalPlayer
        local enabled = false
        local function updateHumanoid(humanoid)
            if not humanoid then return end
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, not enabled)
            if enabled and (humanoid.Sit or humanoid.SeatPart) then
                humanoid.Sit = false
                humanoid:ChangeState(Enum.HumanoidStateType.Running)
            end
        end
        onToggle.anti_sit = function(state)
            enabled = state == true
            local character = player.Character
            updateHumanoid(character and character:FindFirstChildOfClass("Humanoid"))
        end
        ydConnect(RunService.Heartbeat, function()
            if not ydAlive then return end
            if not enabled then return end
            local character = player.Character
            updateHumanoid(character and character:FindFirstChildOfClass("Humanoid"))
        end)
    end)
    if not ok then warn("[Arsenic] Anti-Sit: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- FPS & Ping Status: original y0ungDare Fps, Ping, Wi-Fi and XYZ HUD code.
-- It lives in its own screen layer, so it shows while the menu is closed.
-- ---------------------------------------------------------------------------
do
    local ok, err = pcall(function()
        local old = playerGui:FindFirstChild("ErrorCode Status HUD")
        if old then old:Destroy() end
        local hud = Instance.new("ScreenGui")
        hud.Name = "ErrorCode Status HUD"
        hud.ResetOnSpawn = false
        hud.IgnoreGuiInset = false
        hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        hud.DisplayOrder = 498
        hud.Parent = playerGui

        local Fps = Instance.new("TextLabel")
        Fps.Name = "Fps"
        Fps.Parent = hud
        Fps.AnchorPoint = Vector2.new(0, 0)
        Fps.BackgroundColor3 = Color3.fromRGB(5, 7, 12)
        Fps.BackgroundTransparency = 0.22
        Fps.BorderSizePixel = 0
        Fps.Position = UDim2.new(0, 16, 0, 12)
        Fps.Size = UDim2.new(0, 230, 0, 26)
        Fps.Visible = false
        Fps.Font = Enum.Font.Code
        Fps.Text = "FPS: 60.00"
        Fps.TextColor3 = Color3.fromRGB(248, 248, 255)
        Fps.TextSize = 23
        Fps.TextScaled = false
        Fps.TextWrapped = false
        Fps.TextXAlignment = Enum.TextXAlignment.Left
        Fps.TextYAlignment = Enum.TextYAlignment.Center
        Fps.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        Fps.TextStrokeTransparency = 0.05
        Fps.ZIndex = 20

        local Ping = Instance.new("TextLabel")
        Ping.Name = "Ping"
        Ping.Parent = hud
        Ping.AnchorPoint = Vector2.new(0, 0)
        Ping.BackgroundColor3 = Color3.fromRGB(5, 7, 12)
        Ping.BackgroundTransparency = 0.22
        Ping.BorderSizePixel = 0
        Ping.Position = UDim2.new(0, 16, 0, 39)
        Ping.Size = UDim2.new(0, 230, 0, 26)
        Ping.Visible = false
        Ping.Font = Enum.Font.Code
        Ping.Text = "PING: ... ms"
        Ping.TextColor3 = Color3.fromRGB(248, 248, 255)
        Ping.TextSize = 23
        Ping.TextScaled = false
        Ping.TextWrapped = false
        Ping.TextXAlignment = Enum.TextXAlignment.Left
        Ping.TextYAlignment = Enum.TextYAlignment.Center
        Ping.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        Ping.TextStrokeTransparency = 0.05
        Ping.ZIndex = 20

        -- Live player coordinates, styled like the FPS / Ping HUD.
        local PositionHUD = Instance.new("TextLabel")
        PositionHUD.Name = "LivePositionHUD"
        PositionHUD.Parent = hud
        PositionHUD.Position = UDim2.fromOffset(16, 70)
        PositionHUD.Size = UDim2.fromOffset(290, 27)
        PositionHUD.BackgroundColor3 = Color3.fromRGB(5, 7, 12)
        PositionHUD.BackgroundTransparency = 0.22
        PositionHUD.BorderSizePixel = 0
        PositionHUD.Font = Enum.Font.Code
        PositionHUD.TextSize = 20
        PositionHUD.TextColor3 = Color3.fromRGB(248, 248, 255)
        PositionHUD.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        PositionHUD.TextStrokeTransparency = 0.05
        PositionHUD.TextXAlignment = Enum.TextXAlignment.Left
        PositionHUD.TextYAlignment = Enum.TextYAlignment.Center
        PositionHUD.Text = "XYZ: --, --, --"
        PositionHUD.ZIndex = 20
        PositionHUD.Visible = false

        -- Wi-Fi indicator: three curved bands and a round dot.
        local WifiIndicator = Instance.new("Frame")
        WifiIndicator.Name = "WifiConnectionIndicator"
        WifiIndicator.Parent = hud
        WifiIndicator.Position = UDim2.fromOffset(252, 12)
        WifiIndicator.Size = UDim2.fromOffset(54, 53)
        WifiIndicator.BackgroundColor3 = Color3.fromRGB(5, 7, 12)
        WifiIndicator.BackgroundTransparency = 0.22
        WifiIndicator.BorderSizePixel = 0
        WifiIndicator.Visible = false
        WifiIndicator.ZIndex = 20

        local wifiParts = {}
        local function addWifiArc(name, radius, thickness)
            local centerX, centerY = 27, 42
            local segments = 25
            for i = 0, segments - 1 do
                local angle = math.rad(30 + (120 * i / (segments - 1)))
                local x = centerX + radius * math.cos(angle)
                local y = centerY - radius * math.sin(angle)
                local segment = Instance.new("Frame")
                segment.Name = name .. tostring(i + 1)
                segment.AnchorPoint = Vector2.new(0.5, 0.5)
                segment.Position = UDim2.fromOffset(x, y)
                segment.Size = UDim2.fromOffset(thickness + 1, thickness + 1)
                segment.BackgroundColor3 = Color3.fromRGB(255, 55, 55)
                segment.BorderSizePixel = 0
                segment.ZIndex = 21
                segment.Parent = WifiIndicator
                local round = Instance.new("UICorner")
                round.CornerRadius = UDim.new(1, 0)
                round.Parent = segment
                table.insert(wifiParts, segment)
            end
        end
        addWifiArc("OuterArc", 24, 4)
        addWifiArc("MiddleArc", 16, 4)
        addWifiArc("InnerArc", 8, 4)
        local wifiDot = Instance.new("Frame")
        wifiDot.Name = "SignalDot"
        wifiDot.AnchorPoint = Vector2.new(0.5, 0.5)
        wifiDot.Position = UDim2.fromOffset(27, 44)
        wifiDot.Size = UDim2.fromOffset(7, 7)
        wifiDot.BackgroundColor3 = Color3.fromRGB(255, 55, 55)
        wifiDot.BorderSizePixel = 0
        wifiDot.ZIndex = 21
        wifiDot.Parent = WifiIndicator
        local dotCorner = Instance.new("UICorner")
        dotCorner.CornerRadius = UDim.new(1, 0)
        dotCorner.Parent = wifiDot
        table.insert(wifiParts, wifiDot)

        local wifiLastPing = nil
        local wifiLastFps = nil
        local function updateWifiColor()
            if not WifiIndicator.Parent then return end
            local pingMs = wifiLastPing
            local fps = wifiLastFps
            local color
            if not pingMs or pingMs >= 180 or (fps and fps < 25) then
                color = Color3.fromRGB(255, 55, 55) -- red: weak
            elseif pingMs >= 100 or (fps and fps < 45) then
                color = Color3.fromRGB(255, 203, 40) -- yellow: fair
            else
                color = Color3.fromRGB(55, 235, 92) -- green: strong
            end
            for _, part in ipairs(wifiParts) do
                part.BackgroundColor3 = color
            end
        end

        -- Original FPS counter.
        ydConnect(RunService.RenderStepped, function(frame)
            wifiLastFps = 1 / math.max(frame, 0.0001)
            Fps.Text = string.format("FPS: %.2f", wifiLastFps)
        end)
        -- Original ping counter.
        ydConnect(RunService.RenderStepped, function(ping)
            local okPing, pingMs = pcall(function()
                return LocalPlayer:GetNetworkPing() * 1000
            end)
            if okPing then
                wifiLastPing = pingMs
                Ping.Text = string.format("PING: %.0f ms", pingMs)
            else
                wifiLastPing = nil
                Ping.Text = "PING: -- ms"
            end
        end)
        task.spawn(function()
            while ydAlive and WifiIndicator.Parent do
                updateWifiColor()
                task.wait(0.5)
            end
        end)
        -- Original live XYZ position HUD.
        local elapsed = 0
        ydConnect(RunService.Heartbeat, function(dt)
            if not PositionHUD.Parent then return end
            if not PositionHUD.Visible then return end
            elapsed = elapsed + dt
            if elapsed < 0.1 then return end
            elapsed = 0
            local character = LocalPlayer.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if root then
                local p = root.Position
                PositionHUD.Text = string.format("XYZ: %.2f, %.2f, %.2f", p.X, p.Y, p.Z)
            else
                PositionHUD.Text = "XYZ: --, --, --"
            end
        end)

        onToggle.status = function(state)
            local on = state == true
            Fps.Visible = on
            Ping.Visible = on
            WifiIndicator.Visible = on
            PositionHUD.Visible = on
        end
    end)
    if not ok then warn("[Arsenic] FPS & Ping Status: " .. tostring(err)) end
end

-- Unlock FPS: original one-click action.
onClick.unlock_fps = function()
    if type(setfpscap) == "function" then
        pcall(setfpscap, 999)
    else
        warn("[Unlock FPS] setfpscap is unavailable")
    end
end

-- ---------------------------------------------------------------------------
-- Rejoin Server / Find New Server: original y0ungDare Menu Settings code.
-- ---------------------------------------------------------------------------
do
    local HttpService = game:GetService("HttpService")
    local TeleportService = game:GetService("TeleportService")
    local StarterGui = game:GetService("StarterGui")
    local hopBusy = false
    local rejoinBusy = false
    local rejoinFailedHandler = nil

    local function hopNotify(message)
        pcall(function()
            StarterGui:SetCore("SendNotification", {Title = "Server Hop", Text = message, Duration = 3})
        end)
    end

    -- Original TeleportInitFailed handler for the Rejoin button.
    ydConnect(TeleportService.TeleportInitFailed, function(p)
        if p == LocalPlayer and rejoinBusy and rejoinFailedHandler then
            rejoinFailedHandler()
        end
    end)

    -- Find New Server: original Server Hop.
    onClick.find_new_server = function(label)
        if hopBusy or rejoinBusy or (game.PlaceId ~= 155615604 and game.PlaceId ~= 135564683255158) then return end
        hopBusy = true
        if label then label.Text = "Finding Server..." end
        hopNotify("Searching for another server...")
        task.spawn(function()
            local ok, err = pcall(function()
                local placeId, currentJob = game.PlaceId, game.JobId
                local response = ydHttpGet("https://games.roblox.com/v1/games/" .. placeId .. "/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true")
                local body = HttpService:JSONDecode(response)
                local candidates = {}
                if type(body) == "table" and type(body.data) == "table" then
                    for _, server in ipairs(body.data) do
                        if type(server) == "table" and type(server.id) == "string"
                            and tonumber(server.playing) and tonumber(server.maxPlayers)
                            and server.playing < server.maxPlayers and server.id ~= currentJob then
                            table.insert(candidates, server.id)
                        end
                    end
                end
                if #candidates == 0 then
                    hopNotify("No other available servers found.")
                    return
                end
                TeleportService:TeleportToPlaceInstance(placeId, candidates[math.random(1, #candidates)], LocalPlayer)
            end)
            if not ok then
                warn("[Server Hop] Failed:", err)
                hopNotify("Server hop failed. Check console.")
            end
            if label and label.Parent then label.Text = "Find New Server" end
            hopBusy = false
        end)
    end

    -- Rejoin Server: original code, rejoins the current server instance.
    onClick.rejoin_server = function(label)
        if rejoinBusy or hopBusy then return end
        rejoinBusy = true
        if label then label.Text = "Rejoining..." end
        local function rejoinFailed()
            if label then label.Text = "Rejoin Failed" end
            task.delay(2, function()
                if label and label.Parent then label.Text = "Rejoin Server" end
                rejoinBusy = false
            end)
        end
        rejoinFailedHandler = rejoinFailed
        local ok, err = pcall(function()
            assert(game.JobId ~= "", "No current server instance")
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end)
        if not ok then
            warn("[Rejoin Server] Failed:", err)
            rejoinFailed()
        end
    end
end

-- ---------------------------------------------------------------------------
-- Anti-AFK: original y0ungDare code (VirtualUser click on the Idled event).
-- ---------------------------------------------------------------------------
do
    local ok, err = pcall(function()
        local VirtualUser = game:GetService("VirtualUser")
        local idleConnection = nil

        local function stop()
            if idleConnection then
                idleConnection:Disconnect()
                idleConnection = nil
            end
        end

        onToggle.anti_afk = function(state)
            stop()
            if state then
                idleConnection = LocalPlayer.Idled:Connect(function()
                    pcall(function()
                        VirtualUser:CaptureController()
                        VirtualUser:ClickButton2(Vector2.new())
                    end)
                end)
            end
        end
    end)
    if not ok then warn("[Arsenic] Anti-AFK: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- Auto Sprint: original y0ungDare code (Heartbeat loop sets WalkSpeed to 25).
-- ---------------------------------------------------------------------------
do
    local ok, err = pcall(function()
        local autoSprintEnabled = false
        local autoSprintSpeeds = setmetatable({}, {__mode = "k"})

        local function stopAutoSprint()
            autoSprintEnabled = false
            for humanoid, previousSpeed in pairs(autoSprintSpeeds) do
                if humanoid.Parent then
                    pcall(function() humanoid.WalkSpeed = previousSpeed end)
                end
                autoSprintSpeeds[humanoid] = nil
            end
        end

        onToggle.auto_sprint = function(state)
            if state then
                autoSprintEnabled = true
            else
                stopAutoSprint()
            end
        end

        ydConnect(RunService.Heartbeat, function()
            if not autoSprintEnabled then return end
            local character = LocalPlayer.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 then
                if autoSprintSpeeds[humanoid] == nil then
                    autoSprintSpeeds[humanoid] = humanoid.WalkSpeed
                end
                if humanoid.WalkSpeed ~= 25 then
                    humanoid.WalkSpeed = 25
                end
            end
        end)
    end)
    if not ok then warn("[Arsenic] Auto Sprint: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- Speedwalk: original y0ungDare code (SpeedRun.SpeedController).
-- ---------------------------------------------------------------------------
do
    local ok, err = pcall(function()
        local FAST_SPEED = 50
        local enabled = false
        local humanoid
        local normalSpeed
        local speedConnection

        local function applySpeed()
            if not humanoid or not humanoid.Parent then return end
            if enabled then
                if humanoid.WalkSpeed ~= FAST_SPEED then
                    humanoid.WalkSpeed = FAST_SPEED
                end
            elseif normalSpeed then
                humanoid.WalkSpeed = normalSpeed
            end
        end

        local function onCharacterAdded(character)
            if speedConnection then
                speedConnection:Disconnect()
                speedConnection = nil
            end
            humanoid = character:WaitForChild("Humanoid")
            normalSpeed = humanoid.WalkSpeed
            speedConnection = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
                if enabled then
                    applySpeed()
                else
                    normalSpeed = humanoid.WalkSpeed
                end
            end)
            if enabled then applySpeed() end
        end

        ydConnect(LocalPlayer.CharacterAdded, onCharacterAdded)
        if LocalPlayer.Character then
            task.spawn(onCharacterAdded, LocalPlayer.Character)
        end

        onToggle.speed_walk = function(state)
            if state then
                if humanoid and humanoid.Parent then
                    normalSpeed = humanoid.WalkSpeed
                end
                enabled = true
            else
                enabled = false
            end
            applySpeed()
        end
    end)
    if not ok then warn("[Arsenic] Speedwalk: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- Infinite Jump Stamina: original y0ungDare NoJumpCooldown code.
-- Needs the getconnections API from the executor.
-- ---------------------------------------------------------------------------
do
    local ok, err = pcall(function()
        local enabled = false
        local generation = 0
        local old
        local characterConnection

        local function restore()
            if not old then return true end
            local okRestore, errRestore = pcall(function() old:Enable() end)
            if okRestore then
                old = nil
            else
                warn("[NoJumpCooldown] Could not restore connection: " .. tostring(errRestore))
            end
            return okRestore
        end

        local function stop()
            enabled = false
            generation += 1
            if characterConnection then
                characterConnection:Disconnect()
                characterConnection = nil
            end
            restore()
        end

        local function bindCharacter(character)
            generation += 1
            local token = generation
            if not restore() then
                stop()
                return
            end
            task.spawn(function()
                local function valid()
                    return ydAlive and enabled and token == generation
                        and LocalPlayer.Character == character
                end
                while valid() do
                    local humanoid = character:FindFirstChildOfClass("Humanoid")
                    if humanoid and humanoid.Health > 0 then
                        -- Same first Jump-property connection used by the original.
                        local okConn, connection = pcall(function()
                            return getconnections(humanoid:GetPropertyChangedSignal("Jump"))[1]
                        end)
                        if not valid() then return end
                        if not okConn then
                            warn("[NoJumpCooldown] Connection lookup failed: " .. tostring(connection))
                            stop()
                            return
                        end
                        if connection then
                            local success, errDisable = pcall(function()
                                if connection.Enabled ~= false then
                                    connection:Disable()
                                    old = connection
                                end
                            end)
                            if not success then
                                warn("[NoJumpCooldown] " .. tostring(errDisable))
                                stop()
                            end
                            return
                        end
                    end
                    task.wait()
                end
            end)
        end

        onToggle.infinite_jump = function(state)
            if not ydAlive then return end
            if not state then
                stop()
                return
            end
            if type(getconnections) ~= "function" then
                warn("[NoJumpCooldown] Required getconnections API is unavailable.")
                S.toggles.infinite_jump = false
                if S.syncUI then pcall(S.syncUI) end
                return
            end
            if enabled then return end
            enabled = true
            characterConnection = LocalPlayer.CharacterAdded:Connect(bindCharacter)
            if LocalPlayer.Character then bindCharacter(LocalPlayer.Character) end
        end
    end)
    if not ok then warn("[Arsenic] Infinite Jump Stamina: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- ESP group: original y0ungDare ESP code.
-- Username ESP, Nickname ESP, Skeleton ESP, Weapon ESP, C4 ESP, Tracer ESP,
-- Priority ESP, Forcefield ESP. Each block is protected, so one failing
-- feature cannot stop the other ones.
-- ---------------------------------------------------------------------------

-- 1. Wall ESP (skeleton box, username, nickname, priority symbol inline).
do
    local ok, err = pcall(function()
        local localPlayer = LocalPlayer
        local WHITE = Color3.fromRGB(255,255,255)
        local RED = Color3.fromRGB(255,0,0)
        local GREEN = Color3.fromRGB(0,255,70)
        local enabled = false
        local usernameEnabled = false
        local nicknameEnabled = false
        local namesEnabled = false -- either name toggle uses the same renderer
        local function escapeName(value)
            return (tostring(value):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
        end
        local priorityTeams = Teams
        local function prioritySymbol(other, character)
            local team = other.Team
            if team and team == priorityTeams:FindFirstChild("Inmates") then
                if character:GetAttribute("Hostile") then return "💢" end
                if character:GetAttribute("Trespassing") then return "🔗" end
            elseif team and team == priorityTeams:FindFirstChild("Guards") then
                if (other:GetAttribute("InnocentKills") or 0) > 0 then return "👮🏼" end
            end
            return nil
        end
        local tracked = {}
        local characterConnections = {}

        local old = playerGui:FindFirstChild("Arsenic ESP Boxes")
        if old then old:Destroy() end
        local gui = Instance.new("ScreenGui")
        gui.Name = "Arsenic ESP Boxes"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.DisplayOrder = 50
        gui.Parent = playerGui

        local R15_BONES = {
            {"Head","UpperTorso"}, {"UpperTorso","LowerTorso"},
            {"UpperTorso","LeftUpperArm"}, {"LeftUpperArm","LeftLowerArm"}, {"LeftLowerArm","LeftHand"},
            {"UpperTorso","RightUpperArm"}, {"RightUpperArm","RightLowerArm"}, {"RightLowerArm","RightHand"},
            {"LowerTorso","LeftUpperLeg"}, {"LeftUpperLeg","LeftLowerLeg"}, {"LeftLowerLeg","LeftFoot"},
            {"LowerTorso","RightUpperLeg"}, {"RightUpperLeg","RightLowerLeg"}, {"RightLowerLeg","RightFoot"},
        }

        local function lineFrame(parent)
            local line = Instance.new("Frame")
            line.Name = "SkeletonBone"
            line.AnchorPoint = Vector2.new(0.5,0.5)
            line.BackgroundColor3 = WHITE
            line.BorderSizePixel = 0
            line.Visible = false
            line.ZIndex = 4
            line.Parent = parent
            return line
        end

        local function clear(other)
            local entry = tracked[other]
            if not entry then return end
            if entry.highlight then entry.highlight:Destroy() end
            if entry.frame then entry.frame:Destroy() end
            if entry.skeleton then entry.skeleton:Destroy() end
            if entry.username then entry.username:Destroy() end
            if entry.humanoid and entry.humanoid.Parent and entry.originalDisplayDistanceType then
                entry.humanoid.DisplayDistanceType = entry.originalDisplayDistanceType
            end
            tracked[other] = nil
        end

        local function make(other)
            if other == localPlayer then return end
            clear(other)
            if not enabled and not namesEnabled then return end
            local character = other.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if not humanoid then return end
            local originalDisplayDistanceType = humanoid.DisplayDistanceType
            if namesEnabled then humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end

            local highlight = Instance.new("Highlight")
            highlight.Name = "WallESP_Local"
            highlight.Adornee = character
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.FillColor = WHITE
            highlight.FillTransparency = 1
            highlight.OutlineColor = WHITE
            highlight.OutlineTransparency = 1
            highlight.Parent = character

            local frame = Instance.new("Frame")
            frame.Name = "ESP_" .. other.UserId
            frame.BackgroundTransparency = 1
            frame.BorderSizePixel = 0
            frame.Visible = false
            frame.Parent = gui
            local stroke = Instance.new("UIStroke")
            stroke.Color = WHITE
            stroke.Thickness = 1.5
            stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            stroke.Parent = frame

            local barBack = Instance.new("Frame")
            barBack.Name = "HealthBackground"
            barBack.AnchorPoint = Vector2.new(1,0)
            barBack.Position = UDim2.fromOffset(-5,0)
            barBack.Size = UDim2.new(0,4,1,0)
            barBack.BackgroundColor3 = Color3.fromRGB(15,15,15)
            barBack.BorderSizePixel = 0
            barBack.Parent = frame

            local barFill = Instance.new("Frame")
            barFill.Name = "HealthFill"
            barFill.AnchorPoint = Vector2.new(0,1)
            barFill.Position = UDim2.fromScale(0,1)
            barFill.Size = UDim2.fromScale(1,1)
            barFill.BackgroundColor3 = GREEN
            barFill.BorderSizePixel = 0
            barFill.Parent = barBack

            local username = Instance.new("TextLabel")
            username.Name = "TeamColoredUsername"
            username.BackgroundTransparency = 1
            username.BorderSizePixel = 0
            username.AnchorPoint = Vector2.new(0.5, 1)
            username.Size = UDim2.fromOffset(180, 14)
            username.Font = Enum.Font.GothamMedium
            username.TextSize = 10
            username.TextStrokeColor3 = Color3.new(0, 0, 0)
            username.TextStrokeTransparency = 0.15
            username.Text = other.Name
            username.RichText = true
            username.TextColor3 = other.TeamColor.Color
            username.Visible = false
            username.ZIndex = 8
            username.Parent = gui

            local skeleton = Instance.new("Frame")
            skeleton.Name = "Skeleton_" .. other.UserId
            skeleton.Size = UDim2.fromScale(1,1)
            skeleton.BackgroundTransparency = 1
            skeleton.BorderSizePixel = 0
            skeleton.Visible = false
            skeleton.Parent = gui
            local bones = {}
            local count = humanoid.RigType == Enum.HumanoidRigType.R15 and #R15_BONES or 10
            for i = 1,count do bones[i] = lineFrame(skeleton) end

            tracked[other] = {
                highlight = highlight, frame = frame, fill = barFill,
                humanoid = humanoid, character = character,
                skeleton = skeleton, bones = bones, username = username,
                originalDisplayDistanceType = originalDisplayDistanceType
            }
        end

        local function watch(other)
            if other == localPlayer then return end
            if characterConnections[other] then characterConnections[other]:Disconnect() end
            characterConnections[other] = other.CharacterAdded:Connect(function(character)
                character:WaitForChild("Humanoid",10)
                if (enabled or namesEnabled) and other.Character == character then make(other) end
            end)
            make(other)
        end

        for _,other in ipairs(Players:GetPlayers()) do watch(other) end
        Players.PlayerAdded:Connect(watch)
        Players.PlayerRemoving:Connect(function(other)
            clear(other)
            if characterConnections[other] then
                characterConnections[other]:Disconnect()
                characterConnections[other] = nil
            end
        end)

        -- Exact body-part corners, not HumanoidRootPart or accessories.
        local function getBodyBounds(character,camera)
            local minX,minY = math.huge,math.huge
            local maxX,maxY = -math.huge,-math.huge
            local count = 0
            local root = character:FindFirstChild("HumanoidRootPart")
            if not root then return nil end
            local rootPoint = camera:WorldToViewportPoint(root.Position)
            if rootPoint.Z <= 0 then return nil end
            for _,part in ipairs(character:GetChildren()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
                    local half = part.Size * 0.5
                    for x=-1,1,2 do
                        for y=-1,1,2 do
                            for z=-1,1,2 do
                                local point = part.CFrame:PointToWorldSpace(Vector3.new(x*half.X,y*half.Y,z*half.Z))
                                local projected = camera:WorldToViewportPoint(point)
                                if projected.Z <= 0 then return nil end
                                minX = math.min(minX,projected.X)
                                minY = math.min(minY,projected.Y)
                                maxX = math.max(maxX,projected.X)
                                maxY = math.max(maxY,projected.Y)
                                count += 1
                            end
                        end
                    end
                end
            end
            if count == 0 then return nil end
            return minX,minY,maxX,maxY,rootPoint
        end

        local function r6Point(character,partName,position)
            local part = character:FindFirstChild(partName)
            if not part then return nil end
            if position == "center" then return part.Position end
            local halfHeight = math.max(0,part.Size.Y/2-0.2)
            return (part.CFrame * CFrame.new(0,position == "top" and halfHeight or -halfHeight,0)).Position
        end

        local function skeletonSegments(character,humanoid)
            local segments = {}
            if humanoid.RigType == Enum.HumanoidRigType.R15 then
                for _,pair in ipairs(R15_BONES) do
                    local a = character:FindFirstChild(pair[1])
                    local b = character:FindFirstChild(pair[2])
                    table.insert(segments,{a and a.Position,b and b.Position})
                end
            else
                local head = r6Point(character,"Head","center")
                local top = r6Point(character,"Torso","top")
                local bottom = r6Point(character,"Torso","bottom")
                local laTop,laBottom = r6Point(character,"Left Arm","top"),r6Point(character,"Left Arm","bottom")
                local raTop,raBottom = r6Point(character,"Right Arm","top"),r6Point(character,"Right Arm","bottom")
                local llTop,llBottom = r6Point(character,"Left Leg","top"),r6Point(character,"Left Leg","bottom")
                local rlTop,rlBottom = r6Point(character,"Right Leg","top"),r6Point(character,"Right Leg","bottom")
                segments = {
                    {head,top},{top,bottom},
                    {laTop,laBottom},{top,laTop},
                    {raTop,raBottom},{top,raTop},
                    {llTop,llBottom},{bottom,llTop},
                    {rlTop,rlBottom},{bottom,rlTop},
                }
            end
            return segments
        end

        local function setBone(line,from,to,color)
            local delta = to-from
            local length = delta.Magnitude
            if length < 0.5 then line.Visible = false return end
            local midpoint = (from + to) * 0.5
            line.Position = UDim2.fromOffset(midpoint.X,midpoint.Y)
            line.Size = UDim2.fromOffset(length,1)
            line.Rotation = math.deg(math.atan2(delta.Y,delta.X))
            line.BackgroundColor3 = color
            line.Visible = true
        end

        local function updateSkeleton(entry,camera,color)
            local segments = skeletonSegments(entry.character,entry.humanoid)
            for i,line in ipairs(entry.bones) do
                local pair = segments[i]
                if pair and pair[1] and pair[2] then
                    local a = camera:WorldToViewportPoint(pair[1])
                    local b = camera:WorldToViewportPoint(pair[2])
                    if a.Z > 0 and b.Z > 0 then
                        setBone(line,Vector2.new(a.X,a.Y),Vector2.new(b.X,b.Y),color)
                    else
                        line.Visible = false
                    end
                else
                    line.Visible = false
                end
            end
        end

        -- Match viewport-space ESP geometry to the real gun cursor, including shift lock.
        local aimRayParams = RaycastParams.new()
        aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
        local function getAimPoint(camera)
            if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
                return camera.ViewportSize * 0.5
            end
            return UIS:GetMouseLocation()
        end
        local function getCursorPlayer(camera, point)
            local character = localPlayer.Character
            aimRayParams.FilterDescendantsInstances = character and {character} or {}
            local ray = camera:ViewportPointToRay(point.X, point.Y)
            local hit = WS:Raycast(ray.Origin, ray.Direction * 1500, aimRayParams)
            local object = hit and hit.Instance
            while object and object ~= WS do
                if object:IsA("Model") then
                    local other = Players:GetPlayerFromCharacter(object)
                    local entry = other and tracked[other]
                    if entry and entry.character == object and entry.humanoid.Health > 0 then
                        return other
                    end
                end
                object = object.Parent
            end
            return nil
        end

        RunService.RenderStepped:Connect(function()
            if not enabled and not namesEnabled then return end
            local camera = WS.CurrentCamera
            if not camera then return end
            local viewport = camera.ViewportSize
            local inlinePriority = namesEnabled and S.toggles.priority_esp == true
            local aimPoint = getAimPoint(camera)
            local directTarget = enabled and getCursorPlayer(camera, aimPoint) or nil
            local aimedPlayer,closestDistance,closestDepth = nil,35,math.huge
            local bounds = {}
            for other,entry in pairs(tracked) do
                local humanoid,character,frame = entry.humanoid,entry.character,entry.frame
                if not frame.Parent or not character.Parent or humanoid.Health <= 0 then
                    frame.Visible = false
                    entry.skeleton.Visible = false
                    entry.username.Visible = false
                    entry.highlight.Enabled = false
                else
                    local x1,y1,x2,y2,rootPoint = getBodyBounds(character,camera)
                    if x1 and x2 > 0 and y2 > 0 and x1 < viewport.X and y1 < viewport.Y then
                        bounds[other] = {x1,y1,x2,y2}
                        local inside = aimPoint.X >= x1 and aimPoint.X <= x2 and aimPoint.Y >= y1 and aimPoint.Y <= y2
                        local distance = inside and 0 or (Vector2.new(rootPoint.X,rootPoint.Y)-aimPoint).Magnitude
                        if distance < closestDistance or (aimedPlayer and distance == closestDistance and rootPoint.Z < closestDepth) then
                            closestDistance = distance
                            closestDepth = rootPoint.Z
                            aimedPlayer = other
                        end
                    else
                        frame.Visible = false
                        entry.skeleton.Visible = false
                        entry.username.Visible = false
                        entry.highlight.Enabled = true
                    end
                end
            end
            if directTarget and bounds[directTarget] then aimedPlayer = directTarget end
            for other,entry in pairs(tracked) do
                local b = bounds[other]
                local color = other == aimedPlayer and RED or WHITE
                entry.highlight.FillColor = color
                entry.highlight.OutlineColor = color
                local stroke = entry.frame:FindFirstChildOfClass("UIStroke")
                if stroke then stroke.Color = color end
                if b then
                    local x1,y1,x2,y2 = unpack(b)
                    entry.highlight.Enabled = true
                    entry.frame.Position = UDim2.fromOffset(x1,y1)
                    entry.frame.Size = UDim2.fromOffset(math.max(1,x2-x1),math.max(1,y2-y1))
                    entry.frame.Visible = enabled
                    local symbol = inlinePriority and prioritySymbol(other, entry.character)
                    local username = escapeName(other.Name)
                    local nickname = escapeName(other.DisplayName)
                    local nameText = usernameEnabled and username or nickname
                    local secondLine = usernameEnabled and nicknameEnabled and nickname ~= username
                    if symbol then nameText = nameText .. ' <font color="#FFFFFF">' .. symbol .. '</font>' end
                    if secondLine then nameText = nameText .. "\n" .. nickname end
                    if entry.username.Text ~= nameText then entry.username.Text = nameText end
                    entry.username.TextColor3 = other.TeamColor.Color
                    local nameSize = math.clamp(math.floor(10 + (y2 - y1) * 0.025 + 0.5), 10, 14)
                    entry.username.TextSize = nameSize
                    entry.username.Size = UDim2.fromOffset(symbol and 240 or 180, (nameSize + 4) * (secondLine and 2 or 1))
                    entry.username.Position = UDim2.fromOffset((x1 + x2) * 0.5, y1 - 4)
                    entry.username.Visible = namesEnabled
                    local ratio = math.clamp(entry.humanoid.Health/math.max(entry.humanoid.MaxHealth,1),0,1)
                    entry.fill.Size = UDim2.fromScale(1,ratio)
                    entry.fill.BackgroundColor3 = GREEN
                    entry.skeleton.Visible = enabled
                    if enabled then updateSkeleton(entry,camera,color) end
                end
            end
        end)

        local function rebuildAll()
            for _,other in ipairs(Players:GetPlayers()) do
                if other ~= localPlayer then
                    if enabled or namesEnabled then make(other) else clear(other) end
                end
            end
        end

        local function syncNameModes()
            usernameEnabled = S.toggles.name_esp == true
            nicknameEnabled = S.toggles.nickname_esp == true
            local wasEnabled = namesEnabled
            namesEnabled = usernameEnabled or nicknameEnabled
            if wasEnabled == namesEnabled then return end
            rebuildAll()
        end

        onToggle.skeleton_esp = function(state)
            enabled = state == true
            rebuildAll()
        end
        onToggle.name_esp = function(state)
            S.toggles.name_esp = state == true
            syncNameModes()
        end
        onToggle.nickname_esp = function(state)
            S.toggles.nickname_esp = state == true
            syncNameModes()
        end
        syncNameModes()
    end)
    if not ok then warn("[Arsenic] ESP (names/skeleton): " .. tostring(err)) end
end

-- 2. C4 ESP (original code).
do
    local ok, err = pcall(function()
        local LocalPlayer = LocalPlayer
        local cfg = {
            c4esp = false,
            c4espcolor = Color3.fromRGB(80, 255, 80),
            c4espmaxdist = 0, -- unlimited distance
            c4espshowdist = true,
        }

        local oldGui = playerGui:FindFirstChild("Arsenic C4 ESP")
        if oldGui then oldGui:Destroy() end
        local container = Instance.new("ScreenGui")
        container.Name = "Arsenic C4 ESP"
        container.ResetOnSpawn = false
        container.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        container.DisplayOrder = 49
        container.Parent = playerGui
        local visuals = {container = container}
        local c4espCache = {}
        local trackedC4s = {}

        local function c4EspLabel(part)
            local partName = part.Name:lower()
            local parentName = part.Parent and part.Parent.Name:lower() or ""
            if partName:find("detonator", 1, true) or parentName:find("detonator", 1, true) or partName == "handle" then
                return "C4 Detonator"
            end
            return "C4"
        end

        local function makeC4Esp(c4Part)
            if c4espCache[c4Part] then return c4espCache[c4Part] end

            local esp = Instance.new("BillboardGui")
            esp.Name = "C4ESP"
            esp.AlwaysOnTop = true
            esp.MaxDistance = 0
            esp.Size = UDim2.fromOffset(120, 34)
            esp.StudsOffset = Vector3.new(0, 1, 0)
            esp.LightInfluence = 0

            local label = Instance.new("TextLabel")
            label.Name = "Label"
            label.BackgroundTransparency = 1
            label.Size = UDim2.new(1, 0, 0, 18)
            label.Position = UDim2.new(0, 0, 0, 0)
            label.Font = Enum.Font.GothamBold
            label.TextSize = 14
            label.TextColor3 = cfg.c4espcolor
            label.TextStrokeTransparency = 0.25
            label.TextStrokeColor3 = Color3.new(0, 0, 0)
            label.Text = c4EspLabel(c4Part)
            label.Parent = esp

            local distLabel = Instance.new("TextLabel")
            distLabel.Name = "DistLabel"
            distLabel.BackgroundTransparency = 1
            distLabel.Size = UDim2.new(1, 0, 0, 14)
            distLabel.Position = UDim2.new(0, 0, 0, 17)
            distLabel.Font = Enum.Font.GothamBold
            distLabel.TextSize = 10
            distLabel.TextColor3 = cfg.c4espcolor
            distLabel.TextStrokeTransparency = 0.35
            distLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
            distLabel.Text = ""
            distLabel.Parent = esp

            c4espCache[c4Part] = esp
            return esp
        end

        local function isC4Part(part)
            if not part or not part:IsA("BasePart") then return false end
            local name = part.Name:lower()
            local parentName = part.Parent and part.Parent.Name:lower() or ""
            return name == "explosive" or name == "c4" or name == "clientc4"
                or parentName:find("c4", 1, true) ~= nil
                or name:find("c4", 1, true) ~= nil
        end

        local function onDescendantAdded(desc)
            if isC4Part(desc) then
                trackedC4s[desc] = true
            end
        end

        local function onDescendantRemoving(desc)
            trackedC4s[desc] = nil
            local esp = c4espCache[desc]
            if esp then
                esp:Destroy()
                c4espCache[desc] = nil
            end
        end

        for _, desc in ipairs(WS:GetDescendants()) do
            if isC4Part(desc) then
                trackedC4s[desc] = true
            end
        end
        WS.DescendantAdded:Connect(onDescendantAdded)
        WS.DescendantRemoving:Connect(onDescendantRemoving)

        local function c4IsHeld(part)
            local model = part:FindFirstAncestorOfClass("Model")
            while model do
                if model:FindFirstChildOfClass("Humanoid") then return true end
                model = model:FindFirstAncestorOfClass("Model")
            end
            return false
        end

        local function updateC4Esp()
            if not cfg.c4esp then
                for _, esp in pairs(c4espCache) do
                    esp.Enabled = false
                end
                return
            end

            local character = LocalPlayer.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")

            for part in pairs(trackedC4s) do
                if part and part:IsDescendantOf(WS) then
                    local distance = root and (part.Position - root.Position).Magnitude or 0
                    local maxDistance = tonumber(cfg.c4espmaxdist) or 0

                    local hideC4 = c4EspLabel(part) == "C4" and c4IsHeld(part)
                    if (not hideC4) and (maxDistance <= 0 or distance <= maxDistance) then
                        local esp = makeC4Esp(part)
                        esp.Adornee = part
                        esp.Parent = visuals.container
                        esp.Enabled = true

                        local distanceLabel = esp:FindFirstChild("DistLabel")
                        if distanceLabel then
                            if cfg.c4espshowdist and root then
                                distanceLabel.Text = tostring(math.floor(distance)) .. "m"
                            else
                                distanceLabel.Text = ""
                            end
                        end
                    else
                        local esp = c4espCache[part]
                        if esp then esp.Enabled = false end
                    end
                else
                    trackedC4s[part] = nil
                    local esp = c4espCache[part]
                    if esp then
                        esp:Destroy()
                        c4espCache[part] = nil
                    end
                end
            end
        end

        RunService.PreRender:Connect(updateC4Esp)

        onToggle.c4_esp = function(state)
            cfg.c4esp = state == true
            updateC4Esp()
        end
    end)
    if not ok then warn("[Arsenic] C4 ESP: " .. tostring(err)) end
end

-- 3. Weapon ESP (original code).
do
    local ok, err = pcall(function()
        local players = Players
        local runService = RunService
        local enabled = false
        local labels = {}
        local oldOverlay = playerGui:FindFirstChild("Arsenic Weapon ESP")
        if oldOverlay then oldOverlay:Destroy() end
        local overlay = Instance.new("ScreenGui")
        overlay.Name = "Arsenic Weapon ESP"
        overlay.IgnoreGuiInset = true
        overlay.ResetOnSpawn = false
        overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        overlay.DisplayOrder = 51
        overlay.Parent = playerGui
        local function bodyBounds(char, camera)
            local left, right, bottom, top = math.huge, -math.huge, -math.huge, math.huge
            for _, part in ipairs(char:GetChildren()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
                    local half = part.Size * 0.5
                    for x = -1, 1, 2 do
                        for y = -1, 1, 2 do
                            for z = -1, 1, 2 do
                                local point = camera:WorldToViewportPoint(part.CFrame:PointToWorldSpace(Vector3.new(x*half.X,y*half.Y,z*half.Z)))
                                if point.Z <= 0 then return nil end
                                left = math.min(left, point.X)
                                right = math.max(right, point.X)
                                top = math.min(top, point.Y)
                                bottom = math.max(bottom, point.Y)
                            end
                        end
                    end
                end
            end
            if left == math.huge then return nil end
            return (left+right)*0.5, bottom, bottom-top
        end
        local function removeLabel(player)
            if labels[player] then
                labels[player]:Destroy()
                labels[player] = nil
            end
        end
        local function updateWeapons()
            if not enabled then return end

            for player in pairs(labels) do
                if not player or player.Parent ~= players then
                    removeLabel(player)
                end
            end

            local camera = WS.CurrentCamera
            if not camera then
                for _, label in pairs(labels) do
                    if label then label.Visible = false end
                end
                return
            end

            for _, player in ipairs(players:GetPlayers()) do
                if player ~= players.LocalPlayer then
                    local char = player.Character
                    local head = char and char:FindFirstChild("Head")
                    local gun
                    if char then
                        for _, tool in ipairs(char:GetChildren()) do
                            if tool:IsA("Tool") and (tool:GetAttribute("ToolType") == "Gun" or tool:FindFirstChild("Muzzle")) then
                                gun = tool
                                break
                            end
                        end
                    end
                    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                    if head and gun and humanoid and humanoid.Health > 0 then
                        local label = labels[player]
                        if not label then
                            label = Instance.new("TextLabel")
                            label.Name = "WeaponName"
                            label.AnchorPoint = Vector2.new(0.5, 0)
                            label.BackgroundTransparency = 1
                            label.Font = Enum.Font.GothamMedium
                            label.TextColor3 = Color3.fromRGB(255, 255, 255)
                            label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                            label.TextStrokeTransparency = 0.2
                            label.Parent = overlay
                            labels[player] = label
                        end
                        local x, bottom, height = bodyBounds(char, camera)
                        label.Visible = x ~= nil and x >= 0 and x <= camera.ViewportSize.X and bottom >= 0 and bottom <= camera.ViewportSize.Y
                        if label.Visible then
                            local size = math.clamp(math.floor(10 + height * 0.025 + 0.5), 10, 14)
                            label.TextSize = size
                            label.Size = UDim2.fromOffset(180, size + 4)
                            label.Position = UDim2.fromOffset(x, bottom + 4)
                            label.Text = gun.Name
                        end
                    else
                        local staleLabel = labels[player]
                        if staleLabel then staleLabel.Visible = false end
                        removeLabel(player)
                    end
                end
            end
        end
        players.PlayerRemoving:Connect(removeLabel)
        runService.RenderStepped:Connect(updateWeapons)
        onToggle.weapon_esp = function(state)
            enabled = state == true
            if enabled then
                updateWeapons()
            else
                for player in pairs(labels) do removeLabel(player) end
            end
        end
    end)
    if not ok then warn("[Arsenic] Weapon ESP: " .. tostring(err)) end
end

-- 4. Tracer ESP (original 3D beam code).
do
    local ok, err = pcall(function()
        local LocalPlayer = LocalPlayer
        local Enabled = false
        local Tracers = {}
        local OriginPart = nil
        local OriginAttachment = nil

        local function getBodyPart(character, isLocal)
            if not character then return nil end
            if isLocal then
                return character:FindFirstChild("UpperTorso")
                    or character:FindFirstChild("Torso")
                    or character:FindFirstChild("HumanoidRootPart")
            end
            return character:FindFirstChild("Head")
                or character:FindFirstChild("UpperTorso")
                or character:FindFirstChild("Torso")
                or character:FindFirstChild("HumanoidRootPart")
        end

        local function removeTracer(player)
            local data = Tracers[player]
            if not data then return end
            pcall(function() data.Beam:Destroy() end)
            pcall(function() data.Attachment:Destroy() end)
            Tracers[player] = nil
        end

        local function clearAll()
            for player in pairs(Tracers) do
                removeTracer(player)
            end
            if OriginAttachment then
                OriginAttachment:Destroy()
                OriginAttachment = nil
            end
            OriginPart = nil
        end

        local function setupOrigin()
            local character = LocalPlayer.Character
            local bodyPart = getBodyPart(character, true)
            if not bodyPart then
                clearAll()
                return false
            end
            if OriginPart == bodyPart and OriginAttachment and OriginAttachment.Parent == bodyPart then
                return true
            end
            clearAll()
            OriginPart = bodyPart
            OriginAttachment = Instance.new("Attachment")
            OriginAttachment.Name = "SpentTraceOrigin"
            OriginAttachment.Position = Vector3.zero
            OriginAttachment.Parent = OriginPart
            return true
        end

        local function createTracer(player, targetPart, character)
            if not OriginAttachment or not OriginPart then return end
            local targetAttachment = Instance.new("Attachment")
            targetAttachment.Name = "SpentTraceTarget"
            targetAttachment.Position = Vector3.zero
            targetAttachment.Parent = targetPart

            local beam = Instance.new("Beam")
            beam.Name = "SpentWhiteTrace"
            beam.Attachment0 = OriginAttachment
            beam.Attachment1 = targetAttachment
            beam.FaceCamera = true
            beam.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
            beam.Width0 = 0.025
            beam.Width1 = 0.025
            beam.Transparency = NumberSequence.new(0)
            beam.LightEmission = 0
            beam.LightInfluence = 0
            beam.Segments = 1
            beam.Enabled = true
            beam.Parent = OriginPart

            Tracers[player] = {
                Beam = beam,
                Attachment = targetAttachment,
                Character = character,
                TargetPart = targetPart,
            }
        end

        local function updateTracers()
            if not Enabled then return end
            if not setupOrigin() then
                return
            end
            for _, player in ipairs(Players:GetPlayers()) do
                if player == LocalPlayer then
                    continue
                end
                local character = player.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local targetPart = getBodyPart(character, false)
                if not character or not humanoid or humanoid.Health <= 0 or not targetPart then
                    removeTracer(player)
                    continue
                end
                local existing = Tracers[player]
                if existing
                    and existing.Character == character
                    and existing.TargetPart == targetPart
                    and existing.Beam.Parent
                    and existing.Attachment.Parent == targetPart then
                    continue
                end
                removeTracer(player)
                createTracer(player, targetPart, character)
            end
            for player in pairs(Tracers) do
                if player.Parent ~= Players then
                    removeTracer(player)
                end
            end
        end

        onToggle.tracer_esp = function(state)
            Enabled = state == true
            if Enabled then
                updateTracers()
            else
                clearAll()
            end
        end
        local elapsed = 0
        RunService.Heartbeat:Connect(function(dt)
            if not Enabled then return end
            elapsed = elapsed + dt
            if elapsed >= 0.35 then
                elapsed = 0
                updateTracers()
            end
        end)
        Players.PlayerRemoving:Connect(removeTracer)
        LocalPlayer.CharacterRemoving:Connect(clearAll)
        LocalPlayer.CharacterAdded:Connect(function()
            if Enabled then
                clearAll()
                elapsed = 0.35
            end
        end)
    end)
    if not ok then warn("[Arsenic] Tracer ESP: " .. tostring(err)) end
end

-- 5. Priority ESP (original symbol status tags).
do
    local ok, err = pcall(function()
        local localPlayer = LocalPlayer
        local oldHolder = playerGui:FindFirstChild("Arsenic Priority ESP")
        if oldHolder then oldHolder:Destroy() end
        local tagGui = Instance.new("ScreenGui")
        tagGui.Name = "Arsenic Priority ESP"
        tagGui.ResetOnSpawn = false
        tagGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        tagGui.DisplayOrder = 52
        tagGui.Parent = playerGui
        local holder = Instance.new("Folder")
        holder.Name = "PriorityESPStatusTags"
        holder.Parent = tagGui

        local enabled, destroyed = false, false
        local records, globalConnections = {}, {}

        local function disconnectAll(list)
            for _, connection in ipairs(list) do connection:Disconnect() end
            table.clear(list)
        end

        local function escape(text)
            return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;"))
        end

        local function colorText(value, color)
            return string.format('<font color="#%02X%02X%02X">%s</font>',
                math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255), escape(value))
        end

        local function getTags(plr, character)
            local tags = {}
            if plr.Team == Teams:FindFirstChild("Inmates") and plr.Team ~= nil then
                if character:GetAttribute("Hostile") then
                    table.insert(tags, {text = "💢"})
                elseif character:GetAttribute("Trespassing") then
                    table.insert(tags, {text = "🔗"})
                end
            elseif plr.Team == Teams:FindFirstChild("Guards") and plr.Team ~= nil then
                local count = plr:GetAttribute("InnocentKills") or 0
                if count > 0 then
                    table.insert(tags, {text = "👮🏼"})
                end
            end
            return tags
        end

        local function removeTag(record)
            if record.billboard then record.billboard:Destroy(); record.billboard = nil; record.label = nil end
        end

        local function refreshTag(plr, record)
            if not enabled or destroyed or records[plr] ~= record then return end
            -- Either name mode renders the symbol inline; avoid duplicate overhead billboards.
            if S.toggles.name_esp == true or S.toggles.nickname_esp == true then
                removeTag(record)
                return
            end
            local character = record.character
            local head = character and character:FindFirstChild("Head")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if not character or character ~= plr.Character or not head or not head:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
                removeTag(record)
                return
            end
            local tags = getTags(plr, character)
            if #tags == 0 then
                removeTag(record)
                return
            end
            if not record.billboard then
                local billboard = Instance.new("BillboardGui")
                billboard.Name = "StatusName_" .. plr.UserId
                billboard.AlwaysOnTop = true
                billboard.Size = UDim2.fromOffset(280, 26)
                billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
                billboard.Adornee = head
                local label = Instance.new("TextLabel")
                label.Size = UDim2.fromScale(1, 1)
                label.BackgroundTransparency = 1
                label.Font = Enum.Font.GothamSemibold
                label.TextSize = 15
                label.TextColor3 = Color3.new(1, 1, 1)
                label.TextStrokeColor3 = Color3.new(0, 0, 0)
                label.TextStrokeTransparency = 0.25
                label.RichText = true
                label.Parent = billboard
                billboard.Parent = holder
                record.billboard, record.label = billboard, label
            end
            record.billboard.Adornee = head
            local parts = {}
            for _, tag in ipairs(tags) do
                table.insert(parts, tag.color and colorText(tag.text, tag.color) or escape(tag.text))
            end
            record.label.Text = table.concat(parts, " ")
        end

        local function bindCharacter(plr, record, character)
            disconnectAll(record.characterConnections)
            if record.healthConnection then record.healthConnection:Disconnect(); record.healthConnection = nil end
            removeTag(record)
            record.character = character
            if not character then return end
            local function update() refreshTag(plr, record) end
            local function bindHealth()
                if record.healthConnection then record.healthConnection:Disconnect(); record.healthConnection = nil end
                local hum = character:FindFirstChildOfClass("Humanoid")
                if hum then record.healthConnection = hum:GetPropertyChangedSignal("Health"):Connect(update) end
            end
            for _, attr in ipairs({"Hostile", "Trespassing"}) do
                table.insert(record.characterConnections, character:GetAttributeChangedSignal(attr):Connect(update))
            end
            local function childChanged(child)
                if child:IsA("Humanoid") or child.Name == "Head" then
                    task.defer(function()
                        if enabled and records[plr] == record and record.character == character then
                            bindHealth()
                            update()
                        end
                    end)
                end
            end
            table.insert(record.characterConnections, character.ChildAdded:Connect(childChanged))
            table.insert(record.characterConnections, character.ChildRemoved:Connect(childChanged))
            bindHealth()
            update()
        end

        local function untrack(plr)
            local record = records[plr]
            if not record then return end
            records[plr] = nil
            disconnectAll(record.connections)
            disconnectAll(record.characterConnections)
            if record.healthConnection then record.healthConnection:Disconnect() end
            removeTag(record)
        end

        local function track(plr)
            if not enabled or plr == localPlayer or records[plr] then return end
            local record = {connections = {}, characterConnections = {}}
            records[plr] = record
            local function update() refreshTag(plr, record) end
            for _, property in ipairs({"Team"}) do
                table.insert(record.connections, plr:GetPropertyChangedSignal(property):Connect(update))
            end
            table.insert(record.connections, plr:GetAttributeChangedSignal("InnocentKills"):Connect(update))
            table.insert(record.connections, plr.CharacterAdded:Connect(function(character)
                if enabled and records[plr] == record then bindCharacter(plr, record, character) end
            end))
            table.insert(record.connections, plr.CharacterRemoving:Connect(function(character)
                if records[plr] == record and record.character == character then bindCharacter(plr, record, nil) end
            end))
            bindCharacter(plr, record, plr.Character)
        end

        local function stop()
            enabled = false
            disconnectAll(globalConnections)
            while next(records) do untrack(next(records)) end
        end

        onToggle.priority_esp = function(state)
            if destroyed then return end
            if not state then
                stop()
                return
            end
            if enabled then return end
            enabled = true
            table.insert(globalConnections, Players.PlayerAdded:Connect(track))
            table.insert(globalConnections, Players.PlayerRemoving:Connect(untrack))
            for _, plr in ipairs(Players:GetPlayers()) do track(plr) end
        end
        -- When a name mode changes, refresh the status tags too.
        task.spawn(function()
            local lastName, lastNick = S.toggles.name_esp == true, S.toggles.nickname_esp == true
            while not destroyed do
                task.wait(0.2)
                local n, k = S.toggles.name_esp == true, S.toggles.nickname_esp == true
                if n ~= lastName or k ~= lastNick then
                    lastName, lastNick = n, k
                    for plr, record in pairs(records) do refreshTag(plr, record) end
                end
            end
        end)
    end)
    if not ok then warn("[Arsenic] Priority ESP: " .. tostring(err)) end
end

-- 6. Forcefield ESP (original code).
do
    local ok, err = pcall(function()
        local player = LocalPlayer
        local enabled, destroyed = false, false
        local heartbeat, removing
        local tags = {}
        local oldHolder = playerGui:FindFirstChild("Arsenic Forcefield ESP")
        if oldHolder then oldHolder:Destroy() end
        local holderGui = Instance.new("ScreenGui")
        holderGui.Name = "Arsenic Forcefield ESP"
        holderGui.ResetOnSpawn = false
        holderGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        holderGui.DisplayOrder = 53
        holderGui.Parent = playerGui
        local holder = Instance.new("Folder")
        holder.Name = "ForcefieldESPStatusTags"
        holder.Parent = holderGui

        local function removeTag(plr)
            local tag = tags[plr]
            if tag then
                tags[plr] = nil
                tag:Destroy()
            end
        end

        local function update()
            if not enabled or destroyed then return end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= player then
                    local character = plr.Character
                    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                    local head = character and character:FindFirstChild("Head")
                    local forcefield = character and character:FindFirstChildWhichIsA("ForceField", true)
                    if character and character.Parent and humanoid and humanoid.Health > 0
                        and head and head:IsA("BasePart") and forcefield then
                        local tag = tags[plr]
                        if not tag then
                            tag = Instance.new("BillboardGui")
                            tag.Name = "Forcefield_" .. plr.UserId
                            tag.AlwaysOnTop = true
                            tag.LightInfluence = 0
                            tag.MaxDistance = 0
                            tag.Size = UDim2.fromOffset(180, 23)
                            tag.StudsOffsetWorldSpace = Vector3.new(0, 3.8, 0)
                            tag.Adornee = head
                            local label = Instance.new("TextLabel")
                            label.Name = "ForcefieldStatus"
                            label.Size = UDim2.fromScale(1, 1)
                            label.BackgroundTransparency = 1
                            label.Font = Enum.Font.GothamBold
                            label.TextSize = 14
                            label.TextColor3 = Color3.fromRGB(0, 235, 255)
                            label.TextStrokeColor3 = Color3.new(0, 0, 0)
                            label.TextStrokeTransparency = 0.15
                            label.Text = "FORCEFIELD"
                            label.Parent = tag
                            tag.Parent = holder
                            tags[plr] = tag
                        elseif tag.Adornee ~= head then
                            tag.Adornee = head
                        end
                    else
                        removeTag(plr)
                    end
                end
            end
        end

        local function stop()
            enabled = false
            if heartbeat then heartbeat:Disconnect(); heartbeat = nil end
            if removing then removing:Disconnect(); removing = nil end
            while next(tags) do removeTag(next(tags)) end
        end

        onToggle.forcefield_esp = function(state)
            if destroyed then return end
            if not state then
                stop()
                return
            end
            if enabled then return end
            enabled = true
            local elapsed = 0
            removing = Players.PlayerRemoving:Connect(removeTag)
            heartbeat = RunService.Heartbeat:Connect(function(dt)
                elapsed += dt
                if elapsed >= 0.15 then
                    elapsed = 0
                    update()
                end
            end)
            update()
        end
    end)
    if not ok then warn("[Arsenic] Forcefield ESP: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- FOV Circle: white circle at the mouse while a gun is equipped.
-- ---------------------------------------------------------------------------
do
    local user = LocalPlayer
    local crossGui = Instance.new("ScreenGui")
    crossGui.Name = "Arsenic Crosshair"
    crossGui.ResetOnSpawn = false
    crossGui.IgnoreGuiInset = true
    crossGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    crossGui.DisplayOrder = 10001
    crossGui.Parent = playerGui
    local oldCross = playerGui:FindFirstChild("Arsenic Crosshair")
    if oldCross and oldCross ~= crossGui then oldCross:Destroy() end
    local circle = Instance.new("Frame")
    circle.Name = "Circle"
    circle.AnchorPoint = Vector2.new(0.5, 0.5)
    circle.BackgroundTransparency = 1
    circle.BorderSizePixel = 0
    circle.Visible = false
    circle.ZIndex = 2
    local ring = Instance.new("UIStroke")
    ring.Color = Color3.fromRGB(255, 255, 255)
    ring.Thickness = 3
    ring.Parent = circle
    circle.Parent = crossGui
    local mouse = user:GetMouse()
    local savedIcon = mouse.Icon
    local iconHidden = false
    local function setSize()
        local size = math.clamp(tonumber(S.choices.crosshair_size) or 160, 30, 400)
        circle.Size = UDim2.fromOffset(size, size)
        local rr = Instance.new("UICorner")
        rr.CornerRadius = UDim.new(1, 0)
        rr.Parent = circle
    end
    setSize()
    onChoice.crosshair_size = function(value)
        S.choices.crosshair_size = math.clamp(tonumber(value) or 160, 30, 400)
        setSize()
    end
    local function hideIcon(hide)
        if hide == iconHidden then return end
        iconHidden = hide
        pcall(function()
            UIS.MouseIconEnabled = not hide
            mouse.Icon = hide and "" or savedIcon
        end)
    end
    RunService.RenderStepped:Connect(function()
        local character = user.Character
        local tool = character and character:FindFirstChildOfClass("Tool")
        local active = S.toggles.gun_crosshair and isGunTool(tool)
        if not active then
            circle.Visible = false
            hideIcon(false)
            return
        end
        local pos = UIS:GetMouseLocation()
        circle.Position = UDim2.fromOffset(pos.X, pos.Y)
        circle.Visible = true
        hideIcon(true)
    end)
end

-- ---------------------------------------------------------------------------
-- Hitmarker: shows when your shot hits another player.
-- ---------------------------------------------------------------------------
do
    local user = LocalPlayer
    local hitGui = Instance.new("ScreenGui")
    hitGui.Name = "Arsenic Hitmarker"
    hitGui.ResetOnSpawn = false
    hitGui.IgnoreGuiInset = true
    hitGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    hitGui.DisplayOrder = 10002
    hitGui.Parent = playerGui
    local oldHit = playerGui:FindFirstChild("Arsenic Hitmarker")
    if oldHit and oldHit ~= hitGui then oldHit:Destroy() end
    local mark = Instance.new("Frame")
    mark.AnchorPoint = Vector2.new(0.5, 0.5)
    mark.BackgroundTransparency = 1
    mark.Size = UDim2.fromOffset(26, 26)
    mark.Visible = false
    mark.Parent = hitGui
    for _, rotation in ipairs({ 45, -45 }) do
        local tick = Instance.new("Frame")
        tick.AnchorPoint = Vector2.new(0.5, 0.5)
        tick.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        tick.BorderSizePixel = 0
        tick.Size = UDim2.fromOffset(2, 26)
        tick.Position = UDim2.fromScale(0.5, 0.5)
        tick.Rotation = rotation
        tick.Parent = mark
    end
    local hitSound = Instance.new("Sound")
    hitSound.SoundId = "rbxassetid://121351852050830"
    hitSound.Volume = 1
    hitSound.Parent = hitGui
    local lastClick = 0
    local lastHealth = setmetatable({}, { __mode = "k" })
    local token = 0
    UIS.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then lastClick = os.clock() end
    end)
    local function showMark()
        local pos = UIS:GetMouseLocation()
        mark.Position = UDim2.fromOffset(pos.X, pos.Y)
        mark.Visible = true
        pcall(function() hitSound:Play() end)
        token += 1
        local myToken = token
        task.delay(0.18, function()
            if token == myToken then mark.Visible = false end
        end)
    end
    task.spawn(function()
        while ydAlive do
            task.wait(0.05)
            if S.toggles.hitmarker then
                local character = user.Character
                local tool = character and character:FindFirstChildOfClass("Tool")
                for _, player in ipairs(Players:GetPlayers()) do
                    if player ~= user then
                        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                        local current = hum and hum.Health or 0
                        local previous = lastHealth[player]
                        if previous ~= nil and current < previous and tool and isGunTool(tool) and os.clock() - lastClick <= 0.8 then
                            showMark()
                        end
                        lastHealth[player] = current
                    end
                end
            else
                mark.Visible = false
            end
        end
    end)
end

-- ---------------------------------------------------------------------------
-- Mute Announcements: hides the Home announcement frame.
-- ---------------------------------------------------------------------------
do
    local user = LocalPlayer
    local muted = false
    local frame = nil
    local hooked = {}
    local function collectToHide()
        local found = {}
        local home = playerGui:FindFirstChild("Home")
        local hud = home and home:FindFirstChild("hud")
        local direct = hud and hud:FindFirstChild("AnnouncementsFrame")
        if direct then table.insert(found, direct) end
        local scanRoots = { playerGui, WS }
        for _, root in ipairs(scanRoots) do
            for _, d in ipairs(root:GetDescendants()) do
                local n = d.Name
                if n == "AnnouncementsFrame" or n == "Announcement" or n == "AnnouncementFrame" or n == "Announcements" then
                    if d:IsA("GuiObject") or d:IsA("Folder") then table.insert(found, d) end
                end
            end
        end
        return found
    end
    local hookSignal
    hookSignal = function(signal)
        if not signal or hooked[signal] then return end
        hooked[signal] = true
        pcall(function()
            signal:Connect(function()
                if muted then
                    for _, f in ipairs(collectToHide()) do pcall(function() f.Visible = false end) end
                end
            end)
        end)
    end
    local function applyHide()
        local home = playerGui:FindFirstChild("Home")
        local hud = home and home:FindFirstChild("hud")
        local direct = hud and hud:FindFirstChild("AnnouncementsFrame")
        if direct then frame = direct end
        for _, f in ipairs(collectToHide()) do
            pcall(function() f.Visible = false end)
            if f:IsA("GuiObject") and not hooked[f] then
                hooked[f] = true
                pcall(function()
                    f:GetPropertyChangedSignal("Visible"):Connect(function()
                        if muted and f.Visible then f.Visible = false end
                    end)
                end)
            end
        end
        if hud then
            for _, child in ipairs(hud:GetChildren()) do
                if child.Name:find("Announce", 1, true) then
                    pcall(function() child.Visible = false end)
                end
            end
        end
    end
    onToggle.mute_announcements = function(state)
        muted = state == true
        if muted then
            applyHide()
        elseif frame then
            pcall(function() frame.Visible = true end)
        end
    end
    task.spawn(function()
        while ydAlive do
            task.wait(0.2)
            if muted then pcall(applyHide) end
        end
    end)
    playerGui.DescendantAdded:Connect(function()
        if muted then task.defer(applyHide) end
    end)
    LocalPlayer.CharacterAdded:Connect(function()
        if muted then task.delay(0.5, applyHide) end
    end)
end

