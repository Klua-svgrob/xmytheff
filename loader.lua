local AsterUI = {
Version = "2.0.0",
Windows = {},
ContainerKind = "unknown",
Theme = {
Bg = Color3.fromRGB(34, 34, 38),
Panel = Color3.fromRGB(43, 43, 48),
PanelAlt = Color3.fromRGB(52, 51, 54),
Stroke = Color3.fromRGB(118, 86, 34),
Accent = Color3.fromRGB(255, 184, 46),
AccentSoft = Color3.fromRGB(224, 158, 48),
Muted = Color3.fromRGB(190, 145, 67),
Text = Color3.fromRGB(255, 194, 72),
TextDark = Color3.fromRGB(34, 34, 38),
Scroll = Color3.fromRGB(145, 103, 34),
},
}
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local function safeCall(fn, ...)
if type(fn) ~= "function" then
return true
end
local ok, result = pcall(fn, ...)
if not ok then
return false, result
end
return true, result
end
local function clamp(value, minimum, maximum)
if value < minimum then
return minimum
elseif value > maximum then
return maximum
end
return value
end
local function trim(text)
return (tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end
local function keyName(keyCode)
if not keyCode then
return "未绑定"
end
local name = string.match(tostring(keyCode), "%.([%w_]+)$")
return name or tostring(keyCode)
end
local function randomId()
local seed = (os.clock() * 100000) % 1000000
return tostring(math.floor(seed)) .. "_" .. tostring(math.floor(os.time() % 100000))
end
local function make(className, properties, parent)
local object = Instance.new(className)
for key, value in pairs(properties or {}) do
pcall(function()
object[key] = value
end)
end
if parent then
object.Parent = parent
end
return object
end
local function corner(parent, radius)
return make("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, parent)
end
local function stroke(parent, color, thickness, transparency)
return make("UIStroke", {
Color = color or AsterUI.Theme.Stroke,
Thickness = thickness or 1,
Transparency = transparency == nil and 0.2 or transparency,
}, parent)
end
local function listLayout(parent, padding)
return make("UIListLayout", {
Padding = UDim.new(0, padding or 6),
FillDirection = Enum.FillDirection.Vertical,
SortOrder = Enum.SortOrder.LayoutOrder,
HorizontalAlignment = Enum.HorizontalAlignment.Left,
VerticalAlignment = Enum.VerticalAlignment.Top,
}, parent)
end
local function padding(parent, left, right, top, bottom)
return make("UIPadding", {
PaddingLeft = UDim.new(0, left or 0),
PaddingRight = UDim.new(0, right or 0),
PaddingTop = UDim.new(0, top or 0),
PaddingBottom = UDim.new(0, bottom or 0),
}, parent)
end
local function chooseContainer()
local candidates = {}
if type(gethui) == "function" then
local ok, container = pcall(gethui)
if ok and container then
table.insert(candidates, { Instance = container, Kind = "gethui" })
end
end
local okCore, coreGui = pcall(function()
return game:GetService("CoreGui")
end)
if okCore and coreGui then
table.insert(candidates, { Instance = coreGui, Kind = "CoreGui" })
end
local player = Players.LocalPlayer
local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
if playerGui then
table.insert(candidates, { Instance = playerGui, Kind = "PlayerGui" })
end
for _, candidate in ipairs(candidates) do
local probe = Instance.new("Folder")
probe.Name = "AsterContainerProbe"
local writable = pcall(function()
probe.Parent = candidate.Instance
end)
pcall(function()
probe:Destroy()
end)
if writable then
AsterUI.ContainerKind = candidate.Kind
return candidate.Instance, candidate.Kind
end
end
AsterUI.ContainerKind = "PlayerGui"
return playerGui, "PlayerGui"
end
local function normalizeSide(value, fallback)
local side = type(value) == "string" and string.lower(value) or ""
if side == "left" or side == "l" or value == "左" or value == "左列" then
return "Left"
elseif side == "right" or side == "r" or value == "右" or value == "右列" then
return "Right"
end
return fallback or "Left"
end
local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab
local function sectionHost(window, tab, category)
local host = { _Category = category, _Tab = tab, _Window = window }
function host:Button(text, callback, options)
return window:_BuildButton(category, text, callback, options)
end
function host:Toggle(text, defaultValue, callback, options)
return window:_BuildToggle(category, text, defaultValue, callback, options)
end
function host:Slider(text, minimum, maximum, defaultValue, callback, options)
return window:_BuildSlider(category, text, minimum, maximum, defaultValue, callback, options)
end
function host:Dropdown(text, items, defaultValue, callback, options)
return window:_BuildDropdown(category, text, items, defaultValue, callback, options)
end
function host:Keybind(text, defaultKeyCode, callback, options)
return window:_BuildKeybind(category, text, defaultKeyCode, callback, options)
end
function host:TextBox(text, defaultText, callback, options)
return window:_BuildTextBox(category, text, defaultText, callback, options)
end
host.Input = host.TextBox
function host:Label(text, options)
return window:_BuildLabel(category, text, options)
end
function host:Divider()
return make("Frame", {
Size = UDim2.new(1, 0, 0, 1),
BackgroundColor3 = window.Theme.Stroke,
BackgroundTransparency = 0.35,
BorderSizePixel = 0,
}, category.Content)
end
function host:Category(title, sideOrOptions)
return tab:Category(title, sideOrOptions)
end
host.Section = host.Category
return host
end
function Window:Connect(signal, callback)
local connection = signal:Connect(callback)
table.insert(self.Connections, connection)
return connection
end
function Window:_NotifyState(key, value, silent)
self.State[key] = value
for _, update in ipairs(self.Bindings[key] or {}) do
safeCall(update, value)
end
if not silent then
for _, callback in ipairs(self.Listeners[key] or {}) do
safeCall(callback, value)
end
end
end
function Window:Set(key, value, options)
options = options or {}
local transformer = self.Transformers[key]
if transformer then
value = transformer(value)
end
self:_NotifyState(key, value, options.Silent == true or options.silent == true)
return self
end
function Window:Get(key, defaultValue)
local value = self.State[key]
if value ~= nil then
return value
end
return defaultValue
end
function Window:Bind(key, update)
self.Bindings[key] = self.Bindings[key] or {}
table.insert(self.Bindings[key], update)
return self
end
function Window:On(key, callback)
if type(callback) == "function" then
self.Listeners[key] = self.Listeners[key] or {}
table.insert(self.Listeners[key], callback)
end
return self
end
function Window:Export()
return table.clone(self.State)
end
function Window:Import(data, silent)
for key, value in pairs(data or {}) do
self:Set(key, value, { Silent = silent == true })
end
return self
end
function Window:_RegisterControl(category, label, kind, row)
local entry = {
Label = tostring(label or ""),
Tab = category.TabName,
Category = category.Title,
Side = category.Side,
Kind = kind,
Row = row,
}
table.insert(self.SearchIndex, entry)
return entry
end
function Window:_NewControlKey(options, prefix)
self.ControlSerial = self.ControlSerial + 1
local key = options and options.Key
if key == nil then
key = (prefix or "Control") .. "_" .. tostring(self.ControlSerial)
end
return key
end
function Window:_Row(category, height, labelText)
local row = make("Frame", {
Size = UDim2.new(1, 0, 0, height or 36),
BackgroundTransparency = 1,
BorderSizePixel = 0,
}, category.Content)
local label = make("TextLabel", {
Size = UDim2.new(1, -8, 0, 0),
Position = UDim2.fromOffset(0, 7),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundTransparency = 1,
Text = labelText or "",
TextXAlignment = Enum.TextXAlignment.Left,
TextYAlignment = Enum.TextYAlignment.Top,
TextWrapped = true,
Font = Enum.Font.SourceSans,
TextSize = 13,
TextColor3 = self.Theme.Text,
}, row)
return row, label
end
function Window:_BuildButton(category, text, callback, options)
options = options or {}
local key = self:_NewControlKey(options, "Button")
local row = make("Frame", {
Size = UDim2.new(1, 0, 0, 34),
BackgroundTransparency = 1,
}, category.Content)
local button = make("TextButton", {
Size = UDim2.fromScale(1, 1),
BackgroundColor3 = options.Color or self.Theme.PanelAlt,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = text or "Button",
Font = Enum.Font.SourceSansSemibold,
TextSize = 13,
TextColor3 = self.Theme.Accent,
}, row)
corner(button, 6)
stroke(button, self.Theme.Stroke, 1, 0.15)
self:Connect(button.MouseButton1Click, function()
safeCall(callback)
end)
local control = {
Key = key,
Kind = "Button",
Frame = row,
Button = button,
SetText = function(_, value)
button.Text = tostring(value)
end,
Set = function(_, value)
button.Text = tostring(value)
end,
Get = function()
return button.Text
end,
}
self.Controls[key] = control
self:_RegisterControl(category, text, "Button", row)
return control
end
function Window:_BuildToggle(category, text, defaultValue, callback, options)
options = options or {}
local key = self:_NewControlKey(options, "Toggle")
local value = defaultValue == true
local row, label = self:_Row(category, 36, text)
label.Size = UDim2.new(1, -58, 0, 0)
local track = make("TextButton", {
Size = UDim2.fromOffset(44, 22),
Position = UDim2.new(1, -44, 0, 7),
BackgroundColor3 = self.Theme.PanelAlt,
BorderSizePixel = 0,
AutoButtonColor = false,
Text = "",
}, row)
corner(track, 11)
local trackStroke = stroke(track, self.Theme.Stroke, 1, 0.1)
local knob = make("Frame", {
Size = UDim2.fromOffset(16, 16),
Position = UDim2.fromOffset(3, 3),
BackgroundColor3 = self.Theme.AccentSoft,
BorderSizePixel = 0,
}, track)
corner(knob, 8)
local function update(nextValue)
value = nextValue == true
track.BackgroundColor3 = value and self.Theme.Accent or self.Theme.PanelAlt
trackStroke.Color = value and self.Theme.Accent or self.Theme.Stroke
knob.BackgroundColor3 = value and self.Theme.TextDark or self.Theme.AccentSoft
knob.Position = value and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3)
end
self:Bind(key, update)
if type(callback) == "function" then
self:On(key, callback)
end
local initial = self.State[key]
if initial == nil then initial = value end
self.Configs.Default[key] = value
self:Set(key, initial, { Silent = true })
self:Connect(track.MouseButton1Click, function()
self:Set(key, not value)
end)
local control = {
Key = key,
Kind = "Toggle",
Frame = row,
Get = function()
return value
end,
Set = function(_, newValue)
self:Set(key, newValue)
end,
}
self.Controls[key] = control
self:_RegisterControl(category, text, "Toggle", row)
return control
end
function Window:_BuildSlider(category, text, minimum, maximum, defaultValue, callback, options)
options = options or {}
local key = self:_NewControlKey(options, "Slider")
minimum = tonumber(minimum) or 0
maximum = tonumber(maximum) or 100
local step = tonumber(options.Step)
local value = clamp(tonumber(defaultValue) or minimum, minimum, maximum)
local row, label = self:_Row(category, 50, text)
label.Size = UDim2.new(1, -52, 0, 20)
label.Position = UDim2.fromOffset(0, 0)
local valueLabel = make("TextLabel", {
Size = UDim2.fromOffset(48, 20),
Position = UDim2.new(1, -48, 0, 0),
BackgroundTransparency = 1,
TextXAlignment = Enum.TextXAlignment.Right,
Font = Enum.Font.SourceSans,
TextSize = 12,
TextColor3 = self.Theme.AccentSoft,
Text = tostring(value),
}, row)
local track = make("Frame", {
Size = UDim2.new(1, 0, 0, 5),
Position = UDim2.fromOffset(0, 32),
BackgroundColor3 = self.Theme.PanelAlt,
BorderSizePixel = 0,
}, row)
corner(track, 3)
local fill = make("Frame", {
Size = UDim2.fromScale(0, 1),
BackgroundColor3 = self.Theme.Accent,
BorderSizePixel = 0,
}, track)
corner(fill, 3)
local knob = make("Frame", {
Size = UDim2.fromOffset(13, 13),
Position = UDim2.fromOffset(0, -4),
BackgroundColor3 = self.Theme.Accent,
BorderSizePixel = 0,
}, track)
corner(knob, 7)
local hit = make("TextButton", {
Size = UDim2.new(1, 0, 0, 24),
Position = UDim2.fromOffset(0, -10),
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Text = "",
}, track)
local function update(newValue)
value = newValue
local ratio = maximum == minimum and 0 or (value - minimum) / (maximum - minimum)
fill.Size = UDim2.fromScale(ratio, 1)
knob.Position = UDim2.new(ratio, -6, 0, -4)
valueLabel.Text = (step and step >= 1) and tostring(math.floor(value + 0.5)) or string.format("%.1f", value)
end
self.Transformers[key] = function(newValue)
local normalized = clamp(tonumber(newValue) or minimum, minimum, maximum)
if step and step > 0 then
normalized = math.floor(normalized / step + 0.5) * step
end
return normalized
end
self:Bind(key, update)
if type(callback) == "function" then
self:On(key, callback)
end
local initial = self.State[key]
if initial == nil then initial = value end
self.Configs.Default[key] = value
self:Set(key, initial, { Silent = true })
local dragging = false
local function dragTo(x)
local width = math.max(1, track.AbsoluteSize.X)
local ratio = clamp((x - track.AbsolutePosition.X) / width, 0, 1)
self:Set(key, minimum + (maximum - minimum) * ratio)
end
self:Connect(hit.InputBegan, function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 then
dragging = true
dragTo(input.Position.X)
end
end)
self:Connect(UserInputService.InputChanged, function(input)
if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
dragTo(input.Position.X)
end
end)
self:Connect(UserInputService.InputEnded, function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 then
dragging = false
end
end)
local control = {
Key = key,
Kind = "Slider",
Frame = row,
Track = track,
Get = function()
return value
end,
Set = function(_, newValue)
self:Set(key, newValue)
end,
}
self.Controls[key] = control
self:_RegisterControl(category, text, "Slider", row)
return control
end
function Window:_CloseDropdownPopup()
if self.DropdownPopup then
self.DropdownPopup.Visible = false
self.DropdownOwner = nil
end
end
function Window:_OpenDropdownPopup(owner, button, items, onPick)
local popup = self.DropdownPopup
for _, child in ipairs(popup:GetChildren()) do
if child:IsA("GuiObject") then
child:Destroy()
end
end
local positionX = button.AbsolutePosition.X - self.Main.AbsolutePosition.X
local positionY = button.AbsolutePosition.Y - self.Main.AbsolutePosition.Y + button.AbsoluteSize.Y + 4
popup.Position = UDim2.fromOffset(positionX, positionY)
popup.Size = UDim2.fromOffset(math.max(118, button.AbsoluteSize.X), math.min(204, #items * 32 + 10))
popup.Visible = true
self.DropdownOwner = owner
for _, item in ipairs(items) do
local option = make("TextButton", {
Size = UDim2.new(1, -8, 0, 28),
BackgroundColor3 = self.Theme.PanelAlt,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = item.Text,
Font = Enum.Font.SourceSans,
TextSize = 12,
TextColor3 = self.Theme.Text,
ZIndex = 181,
}, popup)
corner(option, 5)
self:Connect(option.MouseButton1Click, function()
self:_CloseDropdownPopup()
onPick(item)
end)
end
end
function Window:_BuildDropdown(category, text, items, defaultValue, callback, options)
options = options or {}
local key = self:_NewControlKey(options, "Dropdown")
local normalized = {}
for index, item in ipairs(items or {}) do
if type(item) == "table" then
normalized[index] = {
Text = tostring(item.Text or item.Name or item.Value),
Value = item.Value ~= nil and item.Value or item.Text,
}
else
normalized[index] = { Text = tostring(item), Value = item }
end
end
local selected = defaultValue
local selectedText = normalized[1] and normalized[1].Text or "未选择"
for _, item in ipairs(normalized) do
if item.Value == defaultValue or item.Text == defaultValue then
selected = item.Value
selectedText = item.Text
break
end
end
local row, label = self:_Row(category, 36, text)
label.Size = UDim2.new(1, -122, 0, 0)
local button = make("TextButton", {
Size = UDim2.fromOffset(114, 28),
Position = UDim2.new(1, -114, 0, 4),
BackgroundColor3 = self.Theme.PanelAlt,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = selectedText .. "  V",
Font = Enum.Font.SourceSans,
TextSize = 12,
TextColor3 = self.Theme.Text,
}, row)
corner(button, 5)
stroke(button, self.Theme.Stroke, 1, 0.15)
local function update(value)
selected = value
for _, item in ipairs(normalized) do
if item.Value == value or item.Text == value then
selectedText = item.Text
break
end
end
button.Text = selectedText .. "  V"
end
self:Bind(key, update)
if type(callback) == "function" then
self:On(key, callback)
end
local initial = self.State[key]
if initial == nil then initial = selected end
self.Configs.Default[key] = selected
self:Set(key, initial, { Silent = true })
self:Connect(button.MouseButton1Click, function()
if self.DropdownOwner == button and self.DropdownPopup.Visible then
self:_CloseDropdownPopup()
return
end
self:_OpenDropdownPopup(button, button, normalized, function(item)
self:Set(key, item.Value)
end)
end)
local control = {
Key = key,
Kind = "Dropdown",
Frame = row,
Button = button,
Get = function()
return selected
end,
Set = function(_, value)
self:Set(key, value)
end,
SetItems = function(_, newItems)
normalized = newItems or {}
end,
}
self.Controls[key] = control
self:_RegisterControl(category, text, "Dropdown", row)
return control
end
function Window:_BuildKeybind(category, text, defaultKeyCode, callback, options)
options = options or {}
local key = self:_NewControlKey(options, "Keybind")
local current = defaultKeyCode
local listening = false
local listenConnection = nil
local row, label = self:_Row(category, 36, text)
label.Size = UDim2.new(1, -122, 0, 0)
local button = make("TextButton", {
Size = UDim2.fromOffset(114, 28),
Position = UDim2.new(1, -114, 0, 4),
BackgroundColor3 = self.Theme.PanelAlt,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = keyName(current),
Font = Enum.Font.SourceSans,
TextSize = 12,
TextColor3 = self.Theme.Text,
}, row)
corner(button, 5)
stroke(button, self.Theme.Stroke, 1, 0.15)
local function update(value)
current = value
button.Text = keyName(value)
end
local function stopListen()
listening = false
if listenConnection then
listenConnection:Disconnect()
listenConnection = nil
end
button.Text = keyName(current)
end
self:Bind(key, update)
if type(callback) == "function" then
self:On(key, callback)
end
local initial = self.State[key]
if initial == nil then initial = current end
self.Configs.Default[key] = current
self:Set(key, initial, { Silent = true })
self:Connect(button.MouseButton1Click, function()
if listening then
stopListen()
return
end
listening = true
button.Text = "按下按键..."
listenConnection = self:Connect(UserInputService.InputBegan, function(input)
if input.UserInputType ~= Enum.UserInputType.Keyboard then
return
end
local focused = nil
pcall(function()
focused = UserInputService:GetFocusedTextBox()
end)
if focused then
return
end
if input.KeyCode == Enum.KeyCode.Escape then
stopListen()
return
end
self:Set(key, input.KeyCode)
stopListen()
end)
end)
local control = {
Key = key,
Kind = "Keybind",
Frame = row,
Button = button,
Get = function()
return current
end,
Set = function(_, value)
self:Set(key, value)
end,
}
self.Controls[key] = control
self:_RegisterControl(category, text, "Keybind", row)
return control
end
function Window:_BuildTextBox(category, text, defaultText, callback, options)
options = options or {}
local key = self:_NewControlKey(options, "TextBox")
local row, label = self:_Row(category, 36, text)
label.Size = UDim2.new(1, -134, 0, 0)
local box = make("TextBox", {
Size = UDim2.fromOffset(126, 28),
Position = UDim2.new(1, -126, 0, 4),
BackgroundColor3 = self.Theme.PanelAlt,
BorderSizePixel = 0,
ClearTextOnFocus = false,
Text = tostring(defaultText or ""),
PlaceholderText = options.Placeholder or "",
Font = Enum.Font.SourceSans,
TextSize = 12,
TextColor3 = self.Theme.Text,
PlaceholderColor3 = self.Theme.Muted,
}, row)
corner(box, 5)
stroke(box, self.Theme.Stroke, 1, 0.15)
local function update(value)
local textValue = tostring(value or "")
if box.Text ~= textValue then
box.Text = textValue
end
end
self:Bind(key, update)
if type(callback) == "function" then
self:On(key, callback)
end
local initial = self.State[key]
if initial == nil then initial = (defaultText or '') end
self.Configs.Default[key] = (defaultText or '')
self:Set(key, initial, { Silent = true })
self:Connect(box:GetPropertyChangedSignal("Text"), function()
if box.Text ~= tostring(self.State[key] or "") then
self:Set(key, box.Text)
end
end)
local control = {
Key = key,
Kind = "TextBox",
Frame = row,
Box = box,
Get = function()
return box.Text
end,
Set = function(_, value)
self:Set(key, value)
end,
}
self.Controls[key] = control
self:_RegisterControl(category, text, "TextBox", row)
return control
end
function Window:_BuildLabel(category, text, options)
options = options or {}
local row = make("Frame", {
Size = UDim2.new(1, 0, 0, 22),
BackgroundTransparency = 1,
}, category.Content)
local label = make("TextLabel", {
Size = UDim2.fromScale(1, 1),
BackgroundTransparency = 1,
Text = tostring(text or ""),
TextXAlignment = Enum.TextXAlignment.Left,
TextYAlignment = Enum.TextYAlignment.Top,
TextWrapped = true,
Font = options.Font or Enum.Font.SourceSans,
TextSize = options.TextSize or 12,
TextColor3 = options.Color or self.Theme.Muted,
}, row)
return {
Frame = row,
Label = label,
SetText = function(_, value)
label.Text = tostring(value)
end,
GetText = function()
return label.Text
end,
}
end
function Tab:_EnsureDirectCategory(options)
options = options or {}
if options.Category then
return self:Category(options.Category, options.Side)
end
local side = options.Side
if not side then
self.DirectCounter = self.DirectCounter + 1
side = self.DirectCounter % 2 == 1 and "Left" or "Right"
end
return self:Category("常规", side)
end
function Tab:Category(name, sideOrOptions)
local options = type(sideOrOptions) == "table" and sideOrOptions or {}
local requestedSide = type(sideOrOptions) == "string" and sideOrOptions or options.Side
local fallbackSide = self.ColumnCounts.Left <= self.ColumnCounts.Right and "Left" or "Right"
local side = normalizeSide(requestedSide, fallbackSide)
local title = tostring(name or "分类")
local mapKey = side .. ":" .. title
local existing = self.CategoryMap[mapKey]
if existing and options.Reuse ~= false then
return sectionHost(self.Window, self, existing)
end
local column = side == "Left" and self.LeftColumn or self.RightColumn
local card = make("Frame", {
Name = "Category_" .. title,
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundColor3 = self.Window.Theme.Panel,
BorderSizePixel = 0,
}, column)
corner(card, 8)
local cardStroke = stroke(card, self.Window.Theme.Stroke, 1, 0.15)
local header = make("Frame", {
Size = UDim2.new(1, 0, 0, 32),
BackgroundTransparency = 1,
BorderSizePixel = 0,
LayoutOrder = 0,
}, card)
make("Frame", {
Size = UDim2.fromOffset(4, 14),
Position = UDim2.fromOffset(10, 9),
BackgroundColor3 = self.Window.Theme.Accent,
BorderSizePixel = 0,
}, header)
local headerLabel = make("TextLabel", {
Size = UDim2.new(1, -28, 1, 0),
Position = UDim2.fromOffset(22, 0),
BackgroundTransparency = 1,
Text = title,
TextXAlignment = Enum.TextXAlignment.Left,
Font = Enum.Font.SourceSansSemibold,
TextSize = 13,
TextColor3 = self.Window.Theme.Accent,
}, header)
local content = make("Frame", {
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundTransparency = 1,
BorderSizePixel = 0,
LayoutOrder = 1,
}, card)
padding(content, 10, 10, 0, 10)
listLayout(content, 6)
listLayout(card, 4)
local category = {
Title = title,
Side = side,
TabName = self.Name,
Card = card,
Content = content,
HeaderLabel = headerLabel,
Stroke = cardStroke,
}
self.CategoryMap[mapKey] = category
table.insert(self.Categories, category)
self.ColumnCounts[side] = self.ColumnCounts[side] + 1
return sectionHost(self.Window, self, category)
end
Tab.Section = Tab.Category
Tab.Group = Tab.Category
function Tab:Button(text, callback, options)
return self:_EnsureDirectCategory(options):Button(text, callback, options)
end
function Tab:Toggle(text, defaultValue, callback, options)
return self:_EnsureDirectCategory(options):Toggle(text, defaultValue, callback, options)
end
function Tab:Slider(text, minimum, maximum, defaultValue, callback, options)
return self:_EnsureDirectCategory(options):Slider(text, minimum, maximum, defaultValue, callback, options)
end
function Tab:Dropdown(text, items, defaultValue, callback, options)
return self:_EnsureDirectCategory(options):Dropdown(text, items, defaultValue, callback, options)
end
function Tab:Keybind(text, defaultKeyCode, callback, options)
return self:_EnsureDirectCategory(options):Keybind(text, defaultKeyCode, callback, options)
end
function Tab:TextBox(text, defaultText, callback, options)
return self:_EnsureDirectCategory(options):TextBox(text, defaultText, callback, options)
end
Tab.Input = Tab.TextBox
function Tab:Label(text, options)
return self:_EnsureDirectCategory(options):Label(text, options)
end
function Tab:Remove()
local window = self.Window
for index, item in ipairs(window.Tabs) do
if item == self then
table.remove(window.Tabs, index)
break
end
end
if self.Page then
self.Page:Destroy()
end
if window.ActiveTab == self then
window.ActiveTab = window.Tabs[math.min(window.ActiveTabIndex, #window.Tabs)] or window.Tabs[1]
window.ActiveTabIndex = window.ActiveTab and table.find(window.Tabs, window.ActiveTab) or 0
end
window:_RefreshTabBar()
if window.ActiveTab then
window:SelectTab(window.ActiveTab)
end
end
function Window:Tab(name)
local page = make("Frame", {
Name = "TabPage_" .. tostring(name),
Size = UDim2.fromScale(1, 1),
BackgroundTransparency = 1,
BorderSizePixel = 0,
Visible = false,
}, self.ContentHost)
local left = make("ScrollingFrame", {
Name = "LeftColumn",
Size = UDim2.new(0.5, -15, 1, -18),
Position = UDim2.fromOffset(10, 9),
BackgroundTransparency = 1,
BorderSizePixel = 0,
ScrollBarThickness = 3,
ScrollBarImageColor3 = self.Theme.Scroll,
CanvasSize = UDim2.new(),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ScrollingDirection = Enum.ScrollingDirection.Y,
}, page)
padding(left, 0, 4, 0, 4)
listLayout(left, 8)
local right = make("ScrollingFrame", {
Name = "RightColumn",
Size = UDim2.new(0.5, -15, 1, -18),
Position = UDim2.new(0.5, 5, 0, 9),
BackgroundTransparency = 1,
BorderSizePixel = 0,
ScrollBarThickness = 3,
ScrollBarImageColor3 = self.Theme.Scroll,
CanvasSize = UDim2.new(),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ScrollingDirection = Enum.ScrollingDirection.Y,
}, page)
padding(right, 4, 0, 0, 4)
listLayout(right, 8)
local tab = setmetatable({
Name = tostring(name or "Tab"),
Window = self,
Page = page,
LeftColumn = left,
RightColumn = right,
Categories = {},
CategoryMap = {},
ColumnCounts = { Left = 0, Right = 0 },
DirectCounter = 0,
}, Tab)
table.insert(self.Tabs, tab)
self:_RefreshTabBar()
if not self.ActiveTab then
self:SelectTab(tab)
end
return tab
end
function Window:_RefreshTabBar()
local count = #self.Tabs
local maxStart = math.max(1, count - 2)
self.TabStart = clamp(self.TabStart or 1, 1, maxStart)
if self.ActiveTab then
local activeIndex = table.find(self.Tabs, self.ActiveTab) or 1
if activeIndex < self.TabStart then
self.TabStart = activeIndex
elseif activeIndex >= self.TabStart + 3 then
self.TabStart = activeIndex - 2
end
self.TabStart = clamp(self.TabStart, 1, maxStart)
end
for slot = 1, 3 do
local button = self.TabButtons[slot]
local index = self.TabStart + slot - 1
local tab = self.Tabs[index]
button.Visible = tab ~= nil and self.TabBar.Visible
if tab then
local active = tab == self.ActiveTab
button.Text = tab.Name
button.BackgroundColor3 = active and self.Theme.Accent or self.Theme.PanelAlt
button.TextColor3 = active and self.Theme.TextDark or self.Theme.Text
end
end
self.PrevButton.Visible = self.TabBar.Visible and count > 0
self.NextButton.Visible = self.TabBar.Visible and count > 0
end
function Window:SelectTab(target)
local selected = nil
local index = nil
if type(target) == "number" then
index = target
selected = self.Tabs[index]
elseif type(target) == "string" then
for i, tab in ipairs(self.Tabs) do
if tab.Name == target then
selected = tab
index = i
break
end
end
else
selected = target
index = selected and table.find(self.Tabs, selected) or nil
end
if not selected then
return self
end
for i, tab in ipairs(self.Tabs) do
tab.Page.Visible = tab == selected
if tab == selected then
index = i
end
end
self.ActiveTab = selected
self.ActiveTabIndex = index or 1
self:_RefreshTabBar()
return self
end
function Window:NextTab()
if #self.Tabs == 0 then
return self
end
local index = self.ActiveTab and (table.find(self.Tabs, self.ActiveTab) or 0) or 0
local nextIndex = index >= #self.Tabs and 1 or index + 1
self:SelectTab(self.Tabs[nextIndex])
return self
end
function Window:PrevTab()
if #self.Tabs == 0 then
return self
end
local index = self.ActiveTab and (table.find(self.Tabs, self.ActiveTab) or 0) or 1
local prevIndex = index <= 1 and #self.Tabs or index - 1
self:SelectTab(self.Tabs[prevIndex])
return self
end
function Window:VisibleTabNames()
local names = {}
local count = #self.Tabs
local maxStart = math.max(1, count - 2)
local startIndex = clamp(self.TabStart or 1, 1, maxStart)
for i = startIndex, math.min(count, startIndex + 2) do
table.insert(names, self.Tabs[i].Name)
end
return names
end
function Window:SetName(name)
self.Name = tostring(name or "Aster")
self.TitleLabel.Text = self.Name
return self
end
function Window:Search(query)
local needle = string.lower(trim(query))
local matches = {}
for _, entry in ipairs(self.SearchIndex) do
local haystack = string.lower(entry.Label .. " " .. entry.Category .. " " .. entry.Tab .. " " .. entry.Kind)
if needle == "" or string.find(haystack, needle, 1, true) then
table.insert(matches, entry)
end
end
return matches
end
function Window:_RefreshSearchResults()
for _, child in ipairs(self.SearchResultsFrame:GetChildren()) do
if child:IsA("GuiObject") then
child:Destroy()
end
end
local query = self.SearchBox.Text
local matches = self:Search(query)
local limit = math.min(#matches, 8)
if limit == 0 then
make("TextLabel", {
Size = UDim2.new(1, 0, 0, 28),
BackgroundTransparency = 1,
Text = "没有匹配的功能",
Font = Enum.Font.SourceSans,
TextSize = 12,
TextColor3 = self.Theme.Muted,
ZIndex = 162,
}, self.SearchResultsFrame)
return
end
for index = 1, limit do
local entry = matches[index]
local button = make("TextButton", {
Size = UDim2.new(1, 0, 0, 29),
BackgroundColor3 = self.Theme.PanelAlt,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = string.format("%s  /  %s", entry.Tab, entry.Label),
Font = Enum.Font.SourceSans,
TextSize = 12,
TextColor3 = self.Theme.Text,
TextXAlignment = Enum.TextXAlignment.Left,
ZIndex = 162,
}, self.SearchResultsFrame)
corner(button, 5)
padding(button, 8, 8, 0, 0)
self:Connect(button.MouseButton1Click, function()
self:JumpToSearchResult(entry)
end)
end
end
function Window:OpenSearch()
self.ConfigMenu.Visible = false
self.SearchPopup.Visible = true
self:_RefreshSearchResults()
pcall(function()
self.SearchBox:CaptureFocus()
end)
return self
end
function Window:CloseSearch()
self.SearchPopup.Visible = false
pcall(function()
self.SearchBox:ReleaseFocus()
end)
return self
end
function Window:ToggleSearch()
if self.SearchPopup.Visible then
self:CloseSearch()
else
self:OpenSearch()
end
return self
end
function Window:JumpToSearchResult(entry)
local targetTab = nil
for _, tab in ipairs(self.Tabs) do
if tab.Name == entry.Tab then
targetTab = tab
break
end
end
if not targetTab then
return false
end
self:SelectTab(targetTab)
self:CloseSearch()
local column = entry.Side == "Left" and targetTab.LeftColumn or targetTab.RightColumn
local function reveal()
local ok = pcall(function()
local offsetY = entry.Row.AbsolutePosition.Y - column.AbsolutePosition.Y + column.CanvasPosition.Y
column.CanvasPosition = Vector2.new(0, math.max(0, offsetY - 8))
end)
return ok
end
reveal()
task.defer(function()
if not self.Destroyed then
reveal()
end
end)
local flash = stroke(entry.Row, self.Theme.Accent, 2, 0)
corner(entry.Row, 5)
task.delay(1.2, function()
pcall(function()
flash:Destroy()
end)
end)
return true
end
function Window:_ConfigItems()
local items = { { Name = "Default", IsDefault = true } }
for _, name in ipairs(self.ConfigOrder) do
if name ~= "Default" and self.Configs[name] ~= nil then
table.insert(items, { Name = name })
end
end
table.insert(items, { Name = "+ Config", IsCreate = true })
return items
end
function Window:RefreshConfigMenu()
for _, child in ipairs(self.ConfigMenuList:GetChildren()) do
if child:IsA("GuiObject") then
child:Destroy()
end
end
local items = self:_ConfigItems()
for index, item in ipairs(items) do
local button = make("TextButton", {
Size = UDim2.new(1, -10, 0, 30),
LayoutOrder = index,
BackgroundColor3 = item.IsCreate and self.Theme.PanelAlt or self.Theme.Panel,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = item.IsDefault and "Default" or item.Name,
Font = item.IsCreate and Enum.Font.SourceSansSemibold or Enum.Font.SourceSans,
TextSize = 13,
TextColor3 = item.IsCreate and self.Theme.Accent or self.Theme.Text,
ZIndex = 192,
}, self.ConfigMenuList)
corner(button, 5)
self:Connect(button.MouseButton1Click, function()
self.ConfigMenu.Visible = false
if item.IsDefault then
self:SelectConfig("Default")
elseif item.IsCreate then
self:OpenConfigModal()
else
self:SelectConfig(item.Name)
end
end)
end
self.ConfigMenuList.Size = UDim2.new(1, 0, 0, #items * 35 + 6)
self.ConfigMenu.Size = UDim2.fromOffset(164, #items * 35 + 12)
end
function Window:OpenConfigMenu()
self:CloseSearch()
self:_CloseDropdownPopup()
self:RefreshConfigMenu()
local buttonPos = self.ConfigButton.AbsolutePosition
local buttonSize = self.ConfigButton.AbsoluteSize
self.ConfigMenu.Position = UDim2.fromOffset(
buttonPos.X - self.Main.AbsolutePosition.X,
buttonPos.Y - self.Main.AbsolutePosition.Y + buttonSize.Y + 4
)
self.ConfigMenu.Visible = true
return self
end
function Window:CloseConfigMenu()
self.ConfigMenu.Visible = false
return self
end
function Window:ToggleConfigMenu()
if self.ConfigMenu.Visible then
self:CloseConfigMenu()
else
self:OpenConfigMenu()
end
return self
end
function Window:OpenConfigModal()
self:CloseConfigMenu()
self:CloseSearch()
self:_CloseDropdownPopup()
self.ConfigInput.Text = ""
self.ConfigModal.Visible = true
pcall(function()
self.ConfigInput:CaptureFocus()
end)
return self
end
function Window:CloseConfigModal()
self.ConfigModal.Visible = false
pcall(function()
self.ConfigInput:ReleaseFocus()
end)
return self
end
function Window:SaveConfig(name)
local cleanName = trim(name)
if cleanName ~= "" then
self.Configs[cleanName] = self:Export()
if cleanName ~= "Default" and not table.find(self.ConfigOrder, cleanName) then
table.insert(self.ConfigOrder, cleanName)
end
end
return self
end
function Window:SelectConfig(name)
local cleanName = trim(name)
if cleanName == "" then
return self
end
if self.CurrentConfig and self.CurrentConfig ~= "Default" and self.Configs[self.CurrentConfig] then
self:SaveConfig(self.CurrentConfig)
end
if self.Configs[cleanName] then
self:Import(self.Configs[cleanName], true)
end
self.CurrentConfig = cleanName
self.ConfigButton.Text = cleanName .. "  V"
safeCall(self.OnConfigChange, cleanName, self.Configs[cleanName])
return self
end
function Window:ConfirmNewConfig()
local name = trim(self.ConfigInput.Text)
if name == "" then
return false
end
self:SaveConfig(name)
self:SelectConfig(name)
self:CloseConfigModal()
return true
end
function Window:SetVisible(visible)
self.Main.Visible = visible ~= false
return self
end
function Window:SetCollapsed(collapsed)
self.Collapsed = collapsed == true
self.Body.Visible = not self.Collapsed
self.ConfigMenu.Visible = false
self.SearchPopup.Visible = false
self:_CloseDropdownPopup()
if self.Collapsed then
self.Main.Size = UDim2.fromOffset(self.FullSize.X.Offset, math.floor(self.FullSize.Y.Offset / 7))
self.Header.Size = UDim2.fromScale(1, 1)
else
self.Main.Size = self.FullSize
self.Header.Size = UDim2.new(1, 0, 1 / 7, 0)
end
return self
end
function Window:Notify(text, duration)
local item = make("Frame", {
Size = UDim2.fromOffset(250, 38),
Position = UDim2.new(1, -262, 0, 14 + (#self.Notifications * 44)),
BackgroundColor3 = self.Theme.Panel,
BorderSizePixel = 0,
ZIndex = 400,
}, self.Screen)
corner(item, 7)
stroke(item, self.Theme.Accent, 1, 0)
make("TextLabel", {
Size = UDim2.fromScale(1, 1),
BackgroundTransparency = 1,
Text = tostring(text or ""),
Font = Enum.Font.SourceSans,
TextSize = 13,
TextColor3 = self.Theme.Accent,
TextWrapped = true,
ZIndex = 401,
}, item)
table.insert(self.Notifications, item)
task.delay(duration or 2.5, function()
pcall(function()
item:Destroy()
end)
for index, existing in ipairs(self.Notifications) do
if existing == item then
table.remove(self.Notifications, index)
break
end
end
for index, existing in ipairs(self.Notifications) do
existing.Position = UDim2.new(1, -262, 0, 14 + (index - 1) * 44)
end
end)
return item
end
function Window:Destroy()
if self.Destroyed then
return
end
self.Destroyed = true
for _, connection in ipairs(self.Connections) do
pcall(function()
connection:Disconnect()
end)
end
self.Connections = {}
if self.Screen then
pcall(function()
self.Screen:Destroy()
end)
end
for index, item in ipairs(AsterUI.Windows) do
if item == self then
table.remove(AsterUI.Windows, index)
break
end
end
end
local function buildMagnifierIcon(button, theme)
local ring = make("Frame", {
Size = UDim2.fromOffset(14, 14),
Position = UDim2.fromOffset(7, 6),
BackgroundTransparency = 1,
BorderSizePixel = 0,
}, button)
corner(ring, 10)
stroke(ring, theme.Accent, 2, 0)
make("Frame", {
Size = UDim2.fromOffset(8, 2),
Position = UDim2.fromOffset(18, 19),
Rotation = 45,
BackgroundColor3 = theme.Accent,
BorderSizePixel = 0,
}, button)
end
local selfConnectSlot
function AsterUI.Create(options)
options = options or {}
local theme = options.Theme or AsterUI.Theme
local container = chooseContainer()
if not container then
error("AsterUI: no writable GUI container")
end
local width = options.Width or 640
local height = options.Height or 700
local window = setmetatable({
Theme = theme,
Name = options.Name or options.Title or "Aster",
State = options.State or {},
InitialState = table.clone(options.State or {}),
Bindings = {},
Transformers = {},
Listeners = {},
Connections = {},
Tabs = {},
TabStart = 1,
ActiveTab = nil,
ActiveTabIndex = 0,
Controls = {},
ControlSerial = 0,
Collapsed = false,
SearchIndex = {},
Notifications = {},
Configs = { Default = table.clone(options.State or {}) },
ConfigOrder = {},
CurrentConfig = "Default",
OnConfigChange = options.OnConfigChange,
Destroyed = false,
FullSize = UDim2.fromOffset(width, height),
}, Window)
window.Screen = make("ScreenGui", {
Name = "AsterUI_" .. randomId(),
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = options.DisplayOrder or 999999,
ZIndexBehavior = Enum.ZIndexBehavior.Global,
}, container)
window.Main = make("Frame", {
Name = "Main",
Size = window.FullSize,
Position = UDim2.new(0.5, -width / 2, 0.5, -height / 2),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
ClipsDescendants = false,
}, window.Screen)
corner(window.Main, 10)
stroke(window.Main, theme.Stroke, 1, 0.05)
window.Header = make("Frame", {
Name = "Header",
Size = UDim2.new(1, 0, 1 / 7, 0),
Position = UDim2.fromOffset(0, 0),
BackgroundColor3 = theme.Panel,
BorderSizePixel = 0,
ClipsDescendants = false,
}, window.Main)
corner(window.Header, 10)
make("Frame", {
Name = "HeaderDivider",
Size = UDim2.new(1, -20, 0, 1),
Position = UDim2.new(0, 10, 1, -1),
BackgroundColor3 = theme.Stroke,
BackgroundTransparency = 0.2,
BorderSizePixel = 0,
}, window.Header)
local topRow = make("Frame", {
Name = "TopRow",
Size = UDim2.new(1, -24, 0, 44),
Position = UDim2.fromOffset(12, 5),
BackgroundTransparency = 1,
}, window.Header)
window.TitleLabel = make("TextLabel", {
Name = "Title",
Size = UDim2.fromOffset(126, 32),
Position = UDim2.fromOffset(2, 6),
BackgroundTransparency = 1,
Text = window.Name,
TextXAlignment = Enum.TextXAlignment.Left,
Font = Enum.Font.GothamBold,
TextSize = 20,
TextColor3 = theme.Accent,
}, topRow)
window.ConfigButton = make("TextButton", {
Name = "ConfigDropdownButton",
Size = UDim2.fromOffset(112, 30),
Position = UDim2.fromOffset(128, 7),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = "Default  V",
Font = Enum.Font.SourceSansSemibold,
TextSize = 13,
TextColor3 = theme.Text,
}, topRow)
corner(window.ConfigButton, 6)
stroke(window.ConfigButton, theme.Stroke, 1, 0.1)
window.CloseButton = make("TextButton", {
Name = "CloseButton",
AnchorPoint = Vector2.new(1, 0),
Size = UDim2.fromOffset(32, 32),
Position = UDim2.new(1, -2, 0, 6),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = "X",
Font = Enum.Font.GothamBold,
TextSize = 15,
TextColor3 = theme.Accent,
}, topRow)
corner(window.CloseButton, 7)
stroke(window.CloseButton, theme.Stroke, 1, 0.2)
window.MinimizeButton = make("TextButton", {
Name = "MinimizeButton",
AnchorPoint = Vector2.new(1, 0),
Size = UDim2.fromOffset(32, 32),
Position = UDim2.new(1, -40, 0, 6),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = "—",
Font = Enum.Font.GothamBold,
TextSize = 16,
TextColor3 = theme.Accent,
}, topRow)
corner(window.MinimizeButton, 7)
stroke(window.MinimizeButton, theme.Stroke, 1, 0.2)
window.SearchButton = make("TextButton", {
Name = "SearchButton",
AnchorPoint = Vector2.new(1, 0),
Size = UDim2.fromOffset(32, 32),
Position = UDim2.new(1, -78, 0, 6),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = "",
}, topRow)
corner(window.SearchButton, 7)
stroke(window.SearchButton, theme.Stroke, 1, 0.2)
buildMagnifierIcon(window.SearchButton, theme)
local tabStripWidth = 32 + 6 + (110 + 6) * 3 + 32
window.TabBar = make("Frame", {
Name = "TabBar",
AnchorPoint = Vector2.new(0.5, 0),
Size = UDim2.fromOffset(tabStripWidth, 36),
Position = UDim2.new(0.5, 0, 0, 52),
BackgroundTransparency = 1,
}, window.Header)
window.PrevButton = make("TextButton", {
Name = "PrevTabButton",
Size = UDim2.fromOffset(32, 34),
Position = UDim2.fromOffset(0, 1),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = "<",
Font = Enum.Font.GothamBold,
TextSize = 15,
TextColor3 = theme.Accent,
}, window.TabBar)
corner(window.PrevButton, 7)
stroke(window.PrevButton, theme.Stroke, 1, 0.2)
window.TabButtons = {}
for slot = 1, 3 do
local tabButton = make("TextButton", {
Name = "TabSlot" .. tostring(slot),
Size = UDim2.fromOffset(110, 34),
Position = UDim2.fromOffset(38 + (slot - 1) * 116, 1),
BackgroundColor3 = theme.PanelAlt,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = "Tab" .. tostring(slot),
Font = Enum.Font.SourceSansSemibold,
TextSize = 13,
TextColor3 = theme.Text,
}, window.TabBar)
corner(tabButton, 7)
stroke(tabButton, theme.Stroke, 1, 0.2)
selfConnectSlot(window, slot, tabButton)
table.insert(window.TabButtons, tabButton)
end
window.NextButton = make("TextButton", {
Name = "NextTabButton",
Size = UDim2.fromOffset(32, 34),
Position = UDim2.fromOffset(tabStripWidth - 32, 1),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = ">",
Font = Enum.Font.GothamBold,
TextSize = 15,
TextColor3 = theme.Accent,
}, window.TabBar)
corner(window.NextButton, 7)
stroke(window.NextButton, theme.Stroke, 1, 0.2)
window.Body = make("Frame", {
Name = "Body",
Size = UDim2.new(1, 0, 6 / 7, 0),
Position = UDim2.new(0, 0, 1 / 7, 0),
BackgroundTransparency = 1,
ClipsDescendants = true,
}, window.Main)
window.ContentHost = make("Frame", {
Name = "ContentHost",
Size = UDim2.fromScale(1, 1),
BackgroundTransparency = 1,
ClipsDescendants = true,
}, window.Body)
window.DropdownPopup = make("Frame", {
Name = "DropdownPopup",
Size = UDim2.fromOffset(130, 100),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
Visible = false,
ZIndex = 180,
}, window.Main)
corner(window.DropdownPopup, 7)
stroke(window.DropdownPopup, theme.AccentSoft, 1, 0.2)
padding(window.DropdownPopup, 4, 4, 5, 5)
listLayout(window.DropdownPopup, 3)
window.ConfigMenu = make("Frame", {
Name = "ConfigMenu",
Size = UDim2.fromOffset(164, 84),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
Visible = false,
ZIndex = 190,
}, window.Main)
corner(window.ConfigMenu, 8)
stroke(window.ConfigMenu, theme.AccentSoft, 1, 0.1)
window.ConfigMenuList = make("Frame", {
Name = "ConfigMenuList",
Size = UDim2.new(1, 0, 0, 0),
Position = UDim2.fromOffset(0, 6),
BackgroundTransparency = 1,
ZIndex = 191,
}, window.ConfigMenu)
padding(window.ConfigMenuList, 5, 5, 0, 0)
listLayout(window.ConfigMenuList, 5)
window.SearchPopup = make("Frame", {
Name = "SearchPopup",
Size = UDim2.fromOffset(292, 246),
Position = UDim2.new(1, -302, 1 / 7, 6),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
Visible = false,
ZIndex = 160,
}, window.Main)
corner(window.SearchPopup, 8)
stroke(window.SearchPopup, theme.Accent, 1, 0.05)
window.SearchBox = make("TextBox", {
Name = "SearchTextBox",
Size = UDim2.new(1, -20, 0, 34),
Position = UDim2.fromOffset(10, 10),
BackgroundColor3 = theme.PanelAlt,
BorderSizePixel = 0,
ClearTextOnFocus = false,
Text = "",
PlaceholderText = "搜索功能名称、分类或 Tab...",
Font = Enum.Font.SourceSans,
TextSize = 13,
TextColor3 = theme.Text,
PlaceholderColor3 = theme.Muted,
ZIndex = 161,
}, window.SearchPopup)
corner(window.SearchBox, 6)
stroke(window.SearchBox, theme.Stroke, 1, 0.1)
window.SearchResultsFrame = make("ScrollingFrame", {
Name = "SearchResults",
Size = UDim2.new(1, -20, 1, -56),
Position = UDim2.fromOffset(10, 50),
BackgroundTransparency = 1,
BorderSizePixel = 0,
ScrollBarThickness = 3,
ScrollBarImageColor3 = theme.Scroll,
CanvasSize = UDim2.new(),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ZIndex = 161,
}, window.SearchPopup)
listLayout(window.SearchResultsFrame, 4)
window.ConfigModal = make("Frame", {
Name = "ConfigModalOverlay",
Size = UDim2.fromScale(1, 1),
Position = UDim2.fromOffset(0, 0),
BackgroundColor3 = theme.Bg,
BackgroundTransparency = 0.06,
BorderSizePixel = 0,
Visible = false,
ZIndex = 300,
}, window.Main)
corner(window.ConfigModal, 10)
local modalCard = make("Frame", {
Name = "ConfigModalCard",
AnchorPoint = Vector2.new(0.5, 0.5),
Size = UDim2.fromOffset(368, 212),
Position = UDim2.fromScale(0.5, 0.5),
BackgroundColor3 = theme.Panel,
BorderSizePixel = 0,
ZIndex = 301,
}, window.ConfigModal)
corner(modalCard, 9)
stroke(modalCard, theme.Accent, 1, 0.1)
make("TextLabel", {
Size = UDim2.new(1, -32, 0, 34),
Position = UDim2.fromOffset(16, 12),
BackgroundTransparency = 1,
Text = "+ Config",
TextXAlignment = Enum.TextXAlignment.Left,
Font = Enum.Font.GothamBold,
TextSize = 18,
TextColor3 = theme.Accent,
ZIndex = 302,
}, modalCard)
make("TextLabel", {
Size = UDim2.new(1, -32, 0, 24),
Position = UDim2.fromOffset(16, 48),
BackgroundTransparency = 1,
Text = "输入配置名称",
TextXAlignment = Enum.TextXAlignment.Left,
Font = Enum.Font.SourceSans,
TextSize = 13,
TextColor3 = theme.Text,
ZIndex = 302,
}, modalCard)
window.ConfigInput = make("TextBox", {
Name = "ConfigNameInput",
Size = UDim2.new(1, -32, 0, 38),
Position = UDim2.fromOffset(16, 78),
BackgroundColor3 = theme.Bg,
BorderSizePixel = 0,
ClearTextOnFocus = false,
Text = "",
PlaceholderText = "Default",
Font = Enum.Font.SourceSans,
TextSize = 14,
TextColor3 = theme.Text,
PlaceholderColor3 = theme.Muted,
ZIndex = 302,
}, modalCard)
corner(window.ConfigInput, 6)
stroke(window.ConfigInput, theme.AccentSoft, 1, 0.15)
local cancelButton = make("TextButton", {
Name = "CancelButton",
Size = UDim2.fromOffset(158, 36),
Position = UDim2.fromOffset(16, 160),
BackgroundColor3 = theme.PanelAlt,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = "取消",
Font = Enum.Font.SourceSansSemibold,
TextSize = 14,
TextColor3 = theme.Text,
ZIndex = 302,
}, modalCard)
corner(cancelButton, 6)
stroke(cancelButton, theme.Stroke, 1, 0.15)
local confirmButton = make("TextButton", {
Name = "ConfirmButton",
Size = UDim2.fromOffset(158, 36),
Position = UDim2.new(1, -174, 0, 160),
BackgroundColor3 = theme.Accent,
BorderSizePixel = 0,
AutoButtonColor = true,
Text = "确定",
Font = Enum.Font.SourceSansSemibold,
TextSize = 14,
TextColor3 = theme.TextDark,
ZIndex = 302,
}, modalCard)
corner(confirmButton, 6)
window.CancelConfigButton = cancelButton
window.ConfirmConfigButton = confirmButton
window:Connect(window.ConfigButton.MouseButton1Click, function()
window:ToggleConfigMenu()
end)
window:Connect(window.SearchButton.MouseButton1Click, function()
window:ToggleSearch()
end)
window:Connect(window.SearchBox:GetPropertyChangedSignal("Text"), function()
if window.SearchPopup.Visible then
window:_RefreshSearchResults()
end
end)
window:Connect(window.SearchBox.FocusLost, function(enterPressed)
if enterPressed then
local matches = window:Search(window.SearchBox.Text)
if matches[1] then
window:JumpToSearchResult(matches[1])
end
end
end)
window:Connect(window.CancelConfigButton.MouseButton1Click, function()
window:CloseConfigModal()
end)
window:Connect(window.ConfirmConfigButton.MouseButton1Click, function()
window:ConfirmNewConfig()
end)
window:Connect(window.ConfigInput.FocusLost, function(enterPressed)
if enterPressed and window.ConfigModal.Visible then
window:ConfirmNewConfig()
end
end)
window:Connect(window.PrevButton.MouseButton1Click, function()
window:PrevTab()
end)
window:Connect(window.NextButton.MouseButton1Click, function()
window:NextTab()
end)
window:Connect(window.CloseButton.MouseButton1Click, function()
window:Destroy()
end)
window:Connect(window.MinimizeButton.MouseButton1Click, function()
window:SetCollapsed(not window.Collapsed)
end)
window:Connect(UserInputService.InputBegan, function(input)
if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
window:CloseSearch()
window:CloseConfigMenu()
window:_CloseDropdownPopup()
window:CloseConfigModal()
end
end)
local dragging = false
local dragStart = nil
local startPosition = nil
window:Connect(topRow.InputBegan, function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 then
local position = input.Position
local screenPos = input.Position
if screenPos.X >= window.ConfigButton.AbsolutePosition.X and screenPos.X <= window.ConfigButton.AbsolutePosition.X + window.ConfigButton.AbsoluteSize.X then
return
end
dragging = true
dragStart = position
startPosition = window.Main.Position
end
end)
window:Connect(UserInputService.InputChanged, function(input)
if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
local delta = input.Position - dragStart
window.Main.Position = UDim2.new(
startPosition.X.Scale,
startPosition.X.Offset + delta.X,
startPosition.Y.Scale,
startPosition.Y.Offset + delta.Y
)
end
end)
window:Connect(UserInputService.InputEnded, function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 then
dragging = false
end
end)
table.insert(AsterUI.Windows, window)
return window
end
function selfConnectSlot(window, slot, button)
window:Connect(button.MouseButton1Click, function()
local index = window.TabStart + slot - 1
local tab = window.Tabs[index]
if tab then
window:SelectTab(tab)
end
end)
end
function AsterUI.DestroyAll()
for _, window in ipairs(table.clone(AsterUI.Windows)) do
window:Destroy()
end
end
function AsterUI.WriteReport(lines)
if type(writefile) ~= "function" then
return nil
end
local path = "AsterUI_SelfTest_" .. tostring(math.floor(os.clock() * 1000)) .. ".txt"
local ok = pcall(function()
writefile(path, table.concat(lines or {}, "\n"))
end)
return ok and path or nil
end
function AsterUI.Demo(options)
options = options or {}
local window = AsterUI.Create({
Name = options.Name or "Aster",
Width = options.Width or 640,
Height = options.Height or 700,
OnConfigChange = options.OnConfigChange,
})
local tab1 = window:Tab("Tab1")
local leftMain = tab1:Section("基础控制", "Left")
leftMain:Toggle("总开关", false, nil, { Key = "demoEnabled" })
leftMain:Toggle("自动模式", true, nil, { Key = "demoAuto" })
leftMain:Button("执行动作", function()
window:Notify("Button callback OK")
end)
local rightMain = tab1:Section("参数调节", "Right")
rightMain:Slider("速度", 0, 100, 35, nil, { Step = 1, Key = "demoSpeed" })
rightMain:Dropdown("模式", { "Default", "Fast", "Smooth" }, "Default", nil, { Key = "demoMode" })
rightMain:Keybind("触发按键", Enum.KeyCode.Q, nil, { Key = "demoKey" })
local leftExtra = tab1:Section("搜索与输入", "Left")
leftExtra:TextBox("自定义文本", "", nil, { Key = "demoText", Placeholder = "输入内容" })
leftExtra:Label("左右两列自动排列，每个交互控件归入分类卡片。")
local tab2 = window:Tab("Tab2")
tab2:Section("视觉设置", "Left"):Toggle("显示 ESP", false, nil, { Key = "demoEsp" })
tab2:Section("视觉设置", "Left"):Slider("透明度", 0, 100, 50, nil, { Key = "demoAlpha" })
tab2:Section("颜色与射线", "Right"):Toggle("显示弹道", false, nil, { Key = "demoRay" })
tab2:Section("颜色与射线", "Right"):Dropdown("配色", { "Orange", "Gold", "Amber" }, "Orange", nil, { Key = "demoColor" })
local tab3 = window:Tab("Tab3")
tab3:Section("战斗设置", "Left"):Toggle("自动扳机", false, nil, { Key = "demoTrigger" })
tab3:Section("战斗设置", "Right"):Slider("距离", 0, 500, 120, nil, { Key = "demoRange" })
tab3:Button("测试分类左侧", function()
window:Notify("左侧分类按钮")
end, { Category = "附加分类", Side = "Left" })
tab3:Button("测试分类右侧", function()
window:Notify("右侧分类按钮")
end, { Category = "附加分类", Side = "Right" })
local tab4 = window:Tab("Tab4")
tab4:Section("扩展分类 A", "Left"):Toggle("Tab4 开关", false, nil, { Key = "tab4Flag" })
tab4:Section("扩展分类 B", "Right"):Slider("Tab4 数值", 0, 10, 5, nil, { Key = "tab4Value" })
local tab5 = window:Tab("Tab5")
tab5:Section("扩展分类", "Left"):Button("Tab5 按钮", function()
window:Notify("已切换到 Tab5")
end)
return window
end
AsterUI.Window = nil
if type(getgenv) == "function" then
pcall(function()
getgenv().AsterUI = AsterUI
getgenv().NativeUI = AsterUI
end)
end
if type(_G) == "table" then
pcall(function()
_G.AsterUI = AsterUI
_G.NativeUI = AsterUI
end)
end
local noAutoRun = false
if type(getgenv) == "function" then
pcall(function()
noAutoRun = getgenv().ASTER_NO_AUTORUN == true
end)
end
if rawget(_G, "ASTER_NO_AUTORUN") == true then
noAutoRun = true
end
if not noAutoRun then
AsterUI.DestroyAll()
AsterUI.Window = AsterUI.Demo({ Name = "Aster", Width = 640, Height = 700 })
AsterUI.Window:Notify("Aster 已加载")
end
return AsterUI
