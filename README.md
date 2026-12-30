# Aster NativeUI

单文件 Roblox 原生 GUI 框架。不依赖第三方 UI 库，使用原生 `ScreenGui`、`Frame`、`TextButton`、`TextBox`、`ScrollingFrame`、`UIListLayout`、`UIStroke`、`UICorner` 构建。

## 直接加载

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Klua-svgrob/xmytheff/main/loader.lua"))()
```

直接执行后会自动打开默认名为 **Aster** 的演示窗口（默认 640×700），并返回 `AsterUI` API 表。

```lua
local Aster = loadstring(game:HttpGet("https://raw.githubusercontent.com/Klua-svgrob/xmytheff/main/loader.lua"))()
-- 当前自动打开的演示窗口：Aster.Window
```

如需只加载库而不自动打开演示窗口：

```lua
getgenv().ASTER_NO_AUTORUN = true
local Aster = loadstring(game:HttpGet("https://raw.githubusercontent.com/Klua-svgrob/xmytheff/main/loader.lua"))()
getgenv().ASTER_NO_AUTORUN = nil
```

## 外观与布局

- **配色**：浅黑色背景（`34,34,38` 等），交互强调、标题、边框、图标和分类标题使用橙黄色（`255,184,46`）。可通过 `Theme` 覆盖。
- **顶端高度**：Header 固定占整个主面板高度的 **1/7**，内容区占剩余 6/7。
- **左上角**：名称默认为 `Aster`；旁边是 `Default  V` 配置下拉控件。
- **右上角**：从右到左依次为 `X`（关闭销毁）、`—`（折叠/展开）、放大镜图标（搜索）。
- **搜索**：点击放大镜弹出带文本框的搜索面板，按功能名称、分类名或 Tab 名实时过滤；点击结果自动跳到对应 Tab 并滚动到该控件。
- **配置下拉**：默认显示 `Default` 与 `+ Config`（新建配置后也会出现在列表中）。点击 `+ Config` 打开完整覆盖主面板的模态面板，包含文本框、取消、确定按钮。
- **中上 Tab 栏**：固定 `< Tab1 Tab2 Tab3 >` 样式。可创建任意数量的 Tab，但默认只显示 3 个；点击 `<` / `>` 切换前后 Tab 并自动移动可见窗口，也可直接点击可见 Tab 切换。
- **内容区**：每个 Tab 固定分为 `LeftColumn`（左列）和 `RightColumn`（右列），内部以分类卡片分组。
  - `tab:Section("标题", "Left")` 或 `tab:Category("标题", "Right")` 指定分类所在列。
  - 直接调用 `tab:Button` / `tab:Toggle` / `tab:Slider` 时，可通过 `{ Category = "分类", Side = "Left" }` 指定；不指定则自动分配到左右两列的“常规”分类。

## API 示例

```lua
local Aster = loadstring(game:HttpGet("https://raw.githubusercontent.com/Klua-svgrob/xmytheff/main/loader.lua"))()

local window = Aster.Create({
    Name = "Aster",
    Width = 640,
    Height = 700,
    OnConfigChange = function(configName)
    end,
})

local main = window:Tab("Tab1")
local leftGroup = main:Section("基础功能", "Left")
leftGroup:Toggle("启用功能", false, function(value)
end, { Key = "enabled" })
leftGroup:Button("执行一次", function()
    window:Notify("已触发")
end)

local rightGroup = main:Section("参数设置", "Right")
rightGroup:Slider("速度", 0, 100, 30, function(value)
end, { Step = 1, Key = "speed" })
rightGroup:Dropdown("模式", { "A", "B", "C" }, "A", function(value)
end, { Key = "mode" })
rightGroup:Keybind("快捷键", Enum.KeyCode.Q, function(keyCode)
end, { Key = "hotkey" })
rightGroup:TextBox("文本输入", "", nil, { Key = "textValue" })
```

## 控件与窗口方法

控件返回对象支持：

- `control:Set(value)` / `control:Get()`
- `control.Frame`：对应原生行实例

窗口状态与配置：

- `window:Set(key, value)` / `window:Get(key, default)`
- `window:On(key, callback)`
- `window:Export()` / `window:Import(table, silent)`
- `window:OpenConfigMenu()` / `window:OpenConfigModal()` / `window:SelectConfig(name)` / `window:SaveConfig(name)`
- `window:OpenSearch()` / `window:Search(query)`

Tab 与窗口管理：

- `window:Tab("名称")` / `window:SelectTab("名称或索引")` / `window:NextTab()` / `window:PrevTab()`
- `window:SetName("新标题")` / `window:SetCollapsed(bool)` / `window:SetVisible(bool)`
- `window:Notify("消息")` / `window:Destroy()` / `Aster.DestroyAll()`

API 同时挂载到 `_G.AsterUI` 与 `getgenv().AsterUI`（若执行器支持），`NativeUI` 保留为同一别名。

## 离线验证

- `luau-compile --only-parse` 通过。
- 离线 Roblox GUI 模拟环境 **46 项行为断言全部通过**。
- 尚未在真实 Roblox / 执行器中实测渲染与交互，不承诺任何反检测效果。
