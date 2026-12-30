--[[
NativeUI API v1.0.0
单文件 Roblox 原生 GUI 框架。无第三方 UI 库、无网络请求、无 Remote 调用、无 print/warn。
用法：
  local UI = loadstring(game:HttpGet("https://example/loader.lua"))()
  local win = UI.Create({ Title = "示例", Width = 430, Height = 560 })
  local tab = win:Tab("主页")
  tab:Toggle("开关", false, function(value) end, { Key = "enabled" })
  tab:Slider("数值", 0, 100, 35, function(value) end, { Step = 1, Key = "value" })
  tab:Dropdown("枚举", { "A", "B" }, "A", function(value) end, { Key = "mode" })
  tab:Keybind("按键", Enum.KeyCode.Q, function(keyCode) end, { Key = "key" })
  tab:Button("按钮", function() end)
  win:Notify("已就绪")
]]

local NativeUI = {}
NativeUI.Version = "1.0.0"
NativeUI.Windows = {}
NativeUI.Capabilities = {
    gethui = false,
    writefile = false,
    httpGet = false,
}
NativeUI.ContainerKind = "unknown"

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local COLORS = {
    bg = Color3.fromRGB(17, 19, 27),
    panel = Color3.fromRGB(25, 28, 39),
    panel2 = Color3.fromRGB(31, 35, 49),
    border = Color3.fromRGB(52, 58, 78),
    text = Color3.fromRGB(232, 236, 248),
    muted = Color3.fromRGB(154, 163, 184),
    accent = Color3.fromRGB(91, 124, 255),
    accent2 = Color3.fromRGB(126, 154, 255),
    scroll = Color3.fromRGB(70, 78, 102),
}

local function safeCall(callback, ...)
    if type(callback) ~= "function" then return end
    local ok, err = pcall(callback, ...)
    if not ok then return false, err end
    return true
end

local function clamp(value, minimum, maximum)
    if value < minimum then return minimum
    elseif value > maximum then return maximum end
    return value
end

local function roundStep(value, step)
    if not step or step <= 0 then return value end
    return math.floor(value / step + 0.5) * step
end

local function randomSuffix()
    pcall(function() math.randomseed(os.time()) end)
    return tostring(math.random(100000, 999999)) .. tostring(math.random(100, 999))
end

local function keyName(keyCode)
    local name = string.match(tostring(keyCode), "%.([A-Za-z0-9_]+)$")
    return name or tostring(keyCode)
end

local function newInstance(className, properties, parent)
    local object = Instance.new(className)
    if properties then
        for key, value in pairs(properties) do
            pcall(function() object[key] = value end)
        end
    end
    if parent then object.Parent = parent end
    return object
end

local function addCorner(parent, radius)
    return newInstance("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, parent)
end

local function addStroke(parent, color, thickness, transparency)
    return newInstance("UIStroke", {
        Color = color or COLORS.border,
        Thickness = thickness or 1,
        Transparency = transparency == nil and 0.35 or transparency,
    }, parent)
end

local function addListLayout(parent, padding)
    return newInstance("UIListLayout", {
        Padding = UDim.new(0, padding or 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
    }, parent)
end

local function chooseContainer()
    local candidates = {}
    if type(gethui) == "function" then
        NativeUI.Capabilities.gethui = true
        local ok, container = pcall(gethui)
        if ok and container then table.insert(candidates, { instance = container, kind = "gethui" }) end
    end
    local coreOk, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if coreOk and coreGui then table.insert(candidates, { instance = coreGui, kind = "CoreGui" }) end
    local player = Players.LocalPlayer
    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
    if playerGui then table.insert(candidates, { instance = playerGui, kind = "PlayerGui" }) end

    for _, candidate in ipairs(candidates) do
        local probe = Instance.new("Folder")
        probe.Name = "NativeUI_WriteProbe"
        local writable = pcall(function() probe.Parent = candidate.instance end)
        if writable then
            pcall(function() probe:Destroy() end)
            NativeUI.ContainerKind = candidate.kind
            return candidate.instance, candidate.kind
        end
        pcall(function() probe:Destroy() end)
    end
    NativeUI.ContainerKind = "PlayerGui"
    return playerGui, "PlayerGui"
end

local function makeRow(parent)
    local row = newInstance("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, parent)
    local title = newInstance("TextLabel", {
        Size = UDim2.new(1, -178, 0, 0),
        Position = UDim2.fromOffset(0, 9),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        Font = Enum.Font.SourceSans,
        TextSize = 14,
        TextColor3 = COLORS.text,
    }, row)
    return row, title
end

local function makeControlBox(row, width, height)
    return newInstance("Frame", {
        Size = UDim2.fromOffset(width, height),
        Position = UDim2.new(1, -width, 0, 5),
        BackgroundTransparency = 1,
    }, row)
end

local function makeHost(window, parent)
    local host = {}

    function host:Label(text, options)
        options = options or {}
        local row = newInstance("Frame", {
            Size = UDim2.new(1, 0, 0, 20),
            BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.Y,
        }, parent)
        local label = newInstance("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = text or "",
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            Font = options.Font or Enum.Font.SourceSans,
            TextSize = options.TextSize or 13,
            TextColor3 = options.Color or COLORS.muted,
        }, row)
        return { Frame = row, SetText = function(_, value) label.Text = tostring(value) end, GetText = function() return label.Text end }
    end

    function host:Divider()
        return newInstance("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = COLORS.border,
            BackgroundTransparency = 0.55,
        }, parent)
    end

    function host:Section(title)
        local section = newInstance("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = COLORS.panel2,
            BorderSizePixel = 0,
        }, parent)
        addCorner(section, 8)
        addStroke(section, COLORS.border, 1, 0.55)
        newInstance("UIPadding", {
            PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9),
            PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
        }, section)
        newInstance("TextLabel", {
            Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
            Text = title or "", TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.SourceSansSemibold, TextSize = 13, TextColor3 = COLORS.accent2,
        }, section)
        local content = newInstance("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, section)
        addListLayout(content, 7)
        addListLayout(section, 8)
        return makeHost(window, content)
    end

    function host:Button(text, callback, options)
        options = options or {}
        local row = newInstance("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, parent)
        local button = newInstance("TextButton", {
            Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = options.Color or COLORS.accent,
            BorderSizePixel = 0, AutoButtonColor = true, Text = text or "Button",
            Font = Enum.Font.SourceSansSemibold, TextSize = 14,
            TextColor3 = Color3.fromRGB(255, 255, 255),
        }, row)
        addCorner(button, 7)
        window:connect(button.MouseButton1Click, function() safeCall(callback) end)
        return { Frame = row, Button = button, SetText = function(_, value) button.Text = tostring(value) end }
    end

    function host:Toggle(text, defaultValue, callback, options)
        options = options or {}
        local value = defaultValue == true
        local row, titleLabel = makeRow(parent)
        titleLabel.Text = text or "Toggle"
        local box = makeControlBox(row, 44, 22)
        local button = newInstance("TextButton", {
            Size = UDim2.fromOffset(44, 22), BackgroundColor3 = COLORS.border,
            BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        }, box)
        addCorner(button, 11)
        local knob = newInstance("Frame", {
            Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3),
            BackgroundColor3 = Color3.fromRGB(238, 241, 250), BorderSizePixel = 0,
        }, button)
        addCorner(knob, 8)
        local function update(newValue)
            value = newValue == true
            button.BackgroundColor3 = value and COLORS.accent or COLORS.border
            knob.Position = value and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3)
        end
        update(value)
        if options.Key then
            window:Bind(options.Key, update)
            if type(callback) == "function" then window:On(options.Key, callback) end
            if window.State[options.Key] ~= nil then update(window.State[options.Key]) end
        end
        window:connect(button.MouseButton1Click, function()
            local nextValue = not value
            if options.Key then window:Set(options.Key, nextValue)
            else update(nextValue); safeCall(callback, nextValue) end
        end)
        return { Frame = row, Get = function() return value end, Set = function(_, v) window:Set(options.Key, v) end }
    end

    function host:Slider(text, minimum, maximum, defaultValue, callback, options)
        options = options or {}
        minimum = tonumber(minimum) or 0
        maximum = tonumber(maximum) or 100
        local value = tonumber(defaultValue) or minimum
        local step = options.Step
        local row, titleLabel = makeRow(parent)
        titleLabel.Text = text or "Slider"
        local box = makeControlBox(row, 154, 24)
        local valueLabel = newInstance("TextLabel", {
            Size = UDim2.fromOffset(42, 18), Position = UDim2.fromOffset(0, 1),
            BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Right,
            Font = Enum.Font.SourceSans, TextSize = 12, TextColor3 = COLORS.muted,
            Text = tostring(value),
        }, box)
        local track = newInstance("Frame", {
            Size = UDim2.new(0, 96, 0, 4), Position = UDim2.fromOffset(50, 10),
            BackgroundColor3 = COLORS.border, BorderSizePixel = 0,
        }, box)
        addCorner(track, 2)
        local fill = newInstance("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = COLORS.accent, BorderSizePixel = 0 }, track)
        addCorner(fill, 2)
        local knob = newInstance("Frame", {
            Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(0, -4),
            BackgroundColor3 = Color3.fromRGB(245, 247, 255), BorderSizePixel = 0,
        }, track)
        addCorner(knob, 6)
        local function formatNumber(number)
            if step and step >= 1 then return tostring(math.floor(number + 0.5)) end
            return string.format("%.2f", number)
        end
        local function update(newValue)
            value = clamp(tonumber(newValue) or minimum, minimum, maximum)
            if step then value = roundStep(value, step) end
            local ratio = maximum == minimum and 0 or (value - minimum) / (maximum - minimum)
            fill.Size = UDim2.new(ratio, 0, 1, 0)
            knob.Position = UDim2.new(ratio, -6, 0, -4)
            valueLabel.Text = formatNumber(value)
        end
        update(value)
        local dragging = false
        local function setFromX(x)
            local absolute = track.AbsolutePosition
            local width = math.max(1, track.AbsoluteSize.X)
            local ratio = clamp((x - absolute.X) / width, 0, 1)
            local nextValue = minimum + (maximum - minimum) * ratio
            if options.Key then window:Set(options.Key, nextValue)
            else update(nextValue); safeCall(callback, nextValue) end
        end
        window:connect(track.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; setFromX(input.Position.X) end
        end)
        window:connect(UserInputService.InputChanged, function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then setFromX(input.Position.X) end
        end)
        window:connect(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
        end)
        if options.Key then
            window:Bind(options.Key, update)
            if type(callback) == "function" then window:On(options.Key, callback) end
            if window.State[options.Key] ~= nil then update(window.State[options.Key]) end
        end
        return { Frame = row, Get = function() return value end, Set = function(_, v) window:Set(options.Key, v) end }
    end

    function host:Dropdown(text, items, defaultValue, callback, options)
        options = options or {}
        local normalized = {}
        for index, item in ipairs(items or {}) do
            if type(item) == "table" then
                normalized[index] = { Text = item.Text or item.Name or tostring(item.Value), Value = item.Value or item.Text or item.Name }
            else
                normalized[index] = { Text = tostring(item), Value = item }
            end
        end
        local selected = defaultValue
        local selectedText = "未选择"
        for _, item in ipairs(normalized) do
            if item.Value == selected or item.Text == selected then selected = item.Value; selectedText = item.Text; break end
        end
        local row, titleLabel = makeRow(parent)
        titleLabel.Text = text or "Dropdown"
        local box = makeControlBox(row, 154, 28)
        local button = newInstance("TextButton", {
            Size = UDim2.fromOffset(154, 28), BackgroundColor3 = COLORS.panel2,
            BorderSizePixel = 0, AutoButtonColor = true, Text = selectedText .. "  ▾",
            Font = Enum.Font.SourceSans, TextSize = 13, TextColor3 = COLORS.text,
        }, box)
        addCorner(button, 6)
        addStroke(button, COLORS.border, 1, 0.35)
        local list = newInstance("Frame", {
            Size = UDim2.fromOffset(154, 0), Position = UDim2.fromOffset(0, 32),
            BackgroundColor3 = COLORS.panel, BorderSizePixel = 0, Visible = false,
            AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 50,
        }, row)
        addCorner(list, 6)
        addStroke(list, COLORS.border, 1, 0.25)
        addListLayout(list, 2)
        newInstance("UIPadding", { PaddingTop = UDim.new(0,4), PaddingBottom = UDim.new(0,4), PaddingLeft = UDim.new(0,4), PaddingRight = UDim.new(0,4) }, list)
        local function update(value)
            selected = value
            for _, item in ipairs(normalized) do
                if item.Value == value or item.Text == value then selectedText = item.Text; break end
            end
            button.Text = selectedText .. "  ▾"
        end
        local function setOpen(open)
            list.Visible = open
            row.ZIndex = open and 100 or 1
        end
        for _, item in ipairs(normalized) do
            local option = newInstance("TextButton", {
                Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = COLORS.panel2,
                BorderSizePixel = 0, AutoButtonColor = true, Text = item.Text,
                Font = Enum.Font.SourceSans, TextSize = 13, TextColor3 = COLORS.text, ZIndex = 51,
            }, list)
            addCorner(option, 5)
            window:connect(option.MouseButton1Click, function()
                setOpen(false)
                if options.Key then window:Set(options.Key, item.Value)
                else update(item.Value); safeCall(callback, item.Value) end
            end)
        end
        window:connect(button.MouseButton1Click, function() setOpen(not list.Visible) end)
        if options.Key then
            window:Bind(options.Key, update)
            if type(callback) == "function" then window:On(options.Key, callback) end
            if window.State[options.Key] ~= nil then update(window.State[options.Key]) end
        end
        return { Frame = row, Get = function() return selected end, Set = function(_, v) window:Set(options.Key, v) end }
    end

    function host:Keybind(text, defaultKeyCode, callback, options)
        options = options or {}
        local current = defaultKeyCode
        local listening = false
        local listenerConnection = nil
        local row, titleLabel = makeRow(parent)
        titleLabel.Text = text or "Keybind"
        local box = makeControlBox(row, 154, 28)
        local button = newInstance("TextButton", {
            Size = UDim2.fromOffset(154, 28), BackgroundColor3 = COLORS.panel2,
            BorderSizePixel = 0, AutoButtonColor = true,
            Text = current and keyName(current) or "未绑定",
            Font = Enum.Font.SourceSans, TextSize = 13, TextColor3 = COLORS.text,
        }, box)
        addCorner(button, 6)
        addStroke(button, COLORS.border, 1, 0.35)
        local function update(value)
            current = value
            button.Text = value and keyName(value) or "未绑定"
        end
        local function cancelListen()
            listening = false
            button.Text = current and keyName(current) or "未绑定"
            if listenerConnection then listenerConnection:Disconnect(); listenerConnection = nil end
        end
        window:connect(button.MouseButton1Click, function()
            if listening then cancelListen(); return end
            listening = true
            button.Text = "按下按键…"
            listenerConnection = window:connect(UserInputService.InputBegan, function(input)
                if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                local focusedBox = nil
                pcall(function() focusedBox = UserInputService:GetFocusedTextBox() end)
                if focusedBox then return end
                if input.KeyCode == Enum.KeyCode.Escape then cancelListen(); return end
                local nextKey = input.KeyCode
                if options.Key then window:Set(options.Key, nextKey)
                else update(nextKey); safeCall(callback, nextKey) end
                cancelListen()
            end)
        end)
        if options.Key then
            window:Bind(options.Key, update)
            if type(callback) == "function" then window:On(options.Key, callback) end
            if window.State[options.Key] ~= nil then update(window.State[options.Key]) end
        end
        return { Frame = row, Get = function() return current end, Set = function(_, v) window:Set(options.Key, v) end }
    end

    return host
end

local Window = {}
Window.__index = Window

function Window:connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(self.connections, connection)
    return connection
end

function Window:Bind(key, update)
    if not key then return end
    self.bindings[key] = self.bindings[key] or {}
    table.insert(self.bindings[key], update)
end

function Window:On(key, callback)
    if type(callback) ~= "function" then return end
    self.listeners[key] = self.listeners[key] or {}
    table.insert(self.listeners[key], callback)
end

function Window:Set(key, value, options)
    options = options or {}
    self.State[key] = value
    for _, update in ipairs(self.bindings[key] or {}) do safeCall(update, value) end
    if not options.silent then
        for _, callback in ipairs(self.listeners[key] or {}) do safeCall(callback, value) end
    end
    return self
end

function Window:Get(key, defaultValue)
    if self.State[key] ~= nil then return self.State[key] end
    return defaultValue
end

function Window:Export() return table.clone(self.State) end

function Window:Import(data, silent)
    for key, value in pairs(data or {}) do self:Set(key, value, { silent = silent == true }) end
    return self
end

function Window:SetVisible(visible)
    self.main.Visible = visible ~= false
    return self
end

function Window:Notify(text, duration)
    local layer = self.notificationLayer
    local count = #self.notifications + 1
    local notification = newInstance("Frame", {
        Size = UDim2.fromOffset(270, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(1, -282, 0, 12 + (count - 1) * 54),
        BackgroundColor3 = COLORS.panel, BorderSizePixel = 0, ZIndex = 200,
    }, layer)
    addCorner(notification, 8)
    addStroke(notification, COLORS.accent, 1, 0.45)
    newInstance("UIPadding", { PaddingTop = UDim.new(0,9), PaddingBottom = UDim.new(0,9), PaddingLeft = UDim.new(0,11), PaddingRight = UDim.new(0,11) }, notification)
    newInstance("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, Text = tostring(text or ""),
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true, Font = Enum.Font.SourceSans, TextSize = 13,
        TextColor3 = COLORS.text, ZIndex = 201,
    }, notification)
    table.insert(self.notifications, notification)
    task.delay(duration or 2.6, function()
        if self.destroyed then return end
        pcall(function() notification:Destroy() end)
        for index, item in ipairs(self.notifications) do
            if item == notification then table.remove(self.notifications, index); break end
        end
        for index, item in ipairs(self.notifications) do
            item.Position = UDim2.new(1, -282, 0, 12 + (index - 1) * 54)
        end
    end)
    return notification
end

function Window:Tab(name)
    local page = newInstance("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = COLORS.scroll,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
    }, self.content)
    addListLayout(page, 8)
    local button = newInstance("TextButton", {
        Size = UDim2.new(0, 92, 1, 0), BackgroundColor3 = COLORS.panel, BorderSizePixel = 0,
        AutoButtonColor = true, Text = name or "Tab", Font = Enum.Font.SourceSansSemibold,
        TextSize = 13, TextColor3 = COLORS.muted,
    }, self.tabBar)
    addCorner(button, 7)
    local tab = { Name = name, Page = page, Button = button }
    table.insert(self.tabs, tab)
    self:connect(button.MouseButton1Click, function() self:SelectTab(tab) end)
    if not self.activeTab then self:SelectTab(tab) end
    return makeHost(self, page)
end

function Window:SelectTab(tab)
    self.activeTab = tab
    for _, item in ipairs(self.tabs) do
        local active = item == tab
        item.Page.Visible = active
        item.Button.BackgroundColor3 = active and COLORS.accent or COLORS.panel
        item.Button.TextColor3 = active and Color3.fromRGB(255,255,255) or COLORS.muted
    end
    return self
end

function Window:Destroy()
    if self.destroyed then return end
    self.destroyed = true
    for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end
    self.connections = {}
    if self.screen then pcall(function() self.screen:Destroy() end) end
    for index, window in ipairs(NativeUI.Windows) do
        if window == self then table.remove(NativeUI.Windows, index); break end
    end
end

function NativeUI.Create(options)
    options = options or {}
    local container, containerKind = chooseContainer()
    if not container then error("NativeUI: no writable GUI container") end
    local window = setmetatable({
        State = options.State or {}, bindings = {}, listeners = {}, connections = {},
        tabs = {}, notifications = {}, activeTab = nil, destroyed = false,
        container = container, containerKind = containerKind,
    }, Window)
    window.screen = newInstance("ScreenGui", {
        Name = "NativeUI_" .. randomSuffix(), ResetOnSpawn = false,
        DisplayOrder = options.DisplayOrder or 999999, IgnoreGuiInset = true,
    }, container)
    local width = options.Width or 430
    local height = options.Height or 560
    window.main = newInstance("Frame", {
        Size = UDim2.fromOffset(width, height),
        Position = UDim2.new(0.5, -width / 2, 0.5, -height / 2),
        BackgroundColor3 = COLORS.bg, BorderSizePixel = 0, ClipsDescendants = true,
    }, window.screen)
    addCorner(window.main, 10)
    addStroke(window.main, COLORS.border, 1, 0.25)
    local topBar = newInstance("Frame", { Size = UDim2.new(1,0,0,40), BackgroundColor3 = COLORS.panel, BorderSizePixel = 0 }, window.main)
    addCorner(topBar, 10)
    newInstance("TextLabel", {
        Size = UDim2.new(1, -92, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left, Text = options.Title or "Native UI",
        Font = Enum.Font.SourceSansSemibold, TextSize = 16, TextColor3 = COLORS.text,
    }, topBar)
    local closeButton = newInstance("TextButton", {
        Size = UDim2.fromOffset(30,28), Position = UDim2.new(1,-38,0,6), BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0, AutoButtonColor = true, Text = "×", Font = Enum.Font.SourceSansBold,
        TextSize = 20, TextColor3 = COLORS.muted,
    }, topBar)
    addCorner(closeButton, 7)
    local minimizeButton = newInstance("TextButton", {
        Size = UDim2.fromOffset(30,28), Position = UDim2.new(1,-72,0,6), BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0, AutoButtonColor = true, Text = "—", Font = Enum.Font.SourceSansBold,
        TextSize = 18, TextColor3 = COLORS.muted,
    }, topBar)
    addCorner(minimizeButton, 7)
    window.tabBar = newInstance("Frame", {
        Size = UDim2.new(1,-20,0,36), Position = UDim2.fromOffset(10,48), BackgroundTransparency = 1,
    }, window.main)
    addListLayout(window.tabBar, 6)
    window.content = newInstance("Frame", {
        Size = UDim2.new(1,-20,1,-92), Position = UDim2.fromOffset(10,90),
        BackgroundTransparency = 1, ClipsDescendants = true,
    }, window.main)
    window.notificationLayer = newInstance("Frame", {
        Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, ZIndex = 200,
    }, window.screen)
    local dragging = false
    local dragStart, startPosition
    window:connect(topBar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; dragStart = input.Position; startPosition = window.main.Position
        end
    end)
    window:connect(UserInputService.InputChanged, function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            window.main.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)
    window:connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    window:connect(closeButton.MouseButton1Click, function() window:Destroy() end)
    window:connect(minimizeButton.MouseButton1Click, function() window:SetVisible(not window.main.Visible) end)
    table.insert(NativeUI.Windows, window)
    if options.AutoTab ~= false then window:Tab(options.DefaultTab or "主页") end
    return window
end

function NativeUI.DestroyAll()
    for _, window in ipairs(NativeUI.Windows) do window:Destroy() end
end

function NativeUI.WriteReport(lines)
    NativeUI.Capabilities.writefile = type(writefile) == "function"
    if not NativeUI.Capabilities.writefile then return nil end
    local path = "NativeUI_SelfTest_" .. randomSuffix() .. ".txt"
    local ok = pcall(function() writefile(path, table.concat(lines or {}, "\n")) end)
    return ok and path or nil
end

function NativeUI.Demo(options)
    local window = NativeUI.Create(options)
    local tab = window:Tab("API 自检")
    local status = tab:Label("状态：等待操作")
    local checks = 0
    local function mark(name)
        checks += 1
        status:SetText(("已触发 %d 项：%s"):format(checks, name))
    end
    tab:Section("基础控件"):Toggle("布尔状态", false, function(value) mark("Toggle=" .. tostring(value)) end, { Key = "demoToggle" })
    tab:Section("数值与枚举"):Slider("数值状态", 0, 100, 35, function(value) mark("Slider=" .. tostring(value)) end, { Step = 1, Key = "demoSlider" })
    tab:Dropdown("枚举状态", { "A", "B", "C" }, "A", function(value) mark("Dropdown=" .. tostring(value)) end, { Key = "demoDropdown" })
    tab:Keybind("按键状态", Enum.KeyCode.Q, function(keyCode) mark("Keybind=" .. keyName(keyCode)) end, { Key = "demoKey" })
    local feedback = tab:Section("反馈与报告")
    feedback:Button("发送通知", function() window:Notify("NativeUI 通知链路正常") end)
    feedback:Button("写入执行器工作区报告", function()
        local path = NativeUI.WriteReport({
            "NativeUI self-test", "version=" .. NativeUI.Version,
            "container=" .. tostring(NativeUI.ContainerKind),
            "gethui=" .. tostring(NativeUI.Capabilities.gethui),
            "writefile=" .. tostring(NativeUI.Capabilities.writefile),
            "controls_triggered=" .. tostring(checks), "clock=" .. tostring(os.clock()),
        })
        if path then status:SetText("报告已写入：" .. path); window:Notify("报告已保存到执行器工作区")
        else status:SetText("当前执行器不支持 writefile，仅界面自检可用"); window:Notify("writefile 不可用") end
    end)
    local info = "容器：" .. NativeUI.ContainerKind .. "；API 已挂载到 _G.NativeUI / getgenv().NativeUI。"
    tab:Label(info)
    window:Notify("NativeUI 已加载")
    return window
end

NativeUI.Capabilities.writefile = type(writefile) == "function"
NativeUI.Capabilities.httpGet = type(game and game.HttpGet) == "function" or type(http_get) == "function"
if type(getgenv) == "function" then pcall(function() getgenv().NativeUI = NativeUI end) end
if type(_G) == "table" then _G.NativeUI = NativeUI end

NativeUI.DestroyAll()
return NativeUI.Demo({ Title = "Native UI API", Width = 430, Height = 560, AutoTab = false })
