# NativeUI API

单文件 Roblox 原生 GUI 框架。使用 `ScreenGui` / `Frame` / `TextButton` 等原生实例，不依赖第三方 UI 库；默认挂载到 `gethui()`，写入失败时回退 `CoreGui` / `PlayerGui`。

## 直接加载

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Klua-svgrob/xmytheff/main/loader.lua"))()
```

加载后会打开「API 自检」窗口。自检面板可测试 Toggle、Slider、Dropdown、Keybind、通知和工作区报告写入。

## 基础用法

```lua
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Klua-svgrob/xmytheff/main/loader.lua"))()

local window = UI.Create({
    Title = "My Script",
    Width = 430,
    Height = 560,
})

local main = window:Tab("主页")

main:Section("功能"):Toggle("开关", false, function(value)
    -- 业务回调由你的脚本决定；UI 框架自身不输出日志
end, { Key = "enabled" })

main:Slider("数值", 0, 100, 35, function(value)
    -- value: number
end, { Step = 1, Key = "value" })

main:Dropdown("模式", { "A", "B", "C" }, "A", function(value)
    -- value: string
end, { Key = "mode" })

main:Keybind("快捷键", Enum.KeyCode.Q, function(keyCode)
    -- keyCode: Enum.KeyCode
end, { Key = "key" })

main:Button("执行", function()
    window:Notify("已点击")
end)
```

## 状态 API

```lua
window:Set("enabled", true)
local enabled = window:Get("enabled", false)

window:On("enabled", function(value)
    -- 外部 Set 或控件变化都会触发
end)

local state = window:Export()
window:Import(state, true) -- silent=true 时不触发回调

window:SetVisible(false)
window:Notify("提示")
window:Destroy()
```

也可以在其他脚本中访问：

```lua
local NativeUI = _G.NativeUI or getgenv().NativeUI
```

## 自检报告

点击「写入执行器工作区报告」后，若执行器支持 `writefile`，会在执行器工作区生成 `NativeUI_SelfTest_*.txt`，记录容器类型、`gethui` / `writefile` 能力和触发次数。

## 限制

- 本库只负责界面和本地状态，不包含网络请求、Remote 调用、函数 Hook 或反检测保证。
- 未在真实 Roblox / 执行器中完成实测；离线 Luau 语法解析通过。
- `gethui`、`CoreGui`、`PlayerGui` 的可写性由运行时探测；不同执行器和线程身份可能产生不同容器。
