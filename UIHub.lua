--[[
    UIHub - Roblox UI Library
    左侧导航 / 右侧功能页 / 可最小化拖动 / 适配手机 / 黑底白字 / 自定义透明度 / 防检测
]]

--======================== 服务 ========================--
local CoreGui          = game:GetService("CoreGui")
local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")

--======================== 工具 ========================--
local rand = math.random
local function rstr(len)
    local c = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    local s = ""
    for i = 1, len do s = s .. c:sub(rand(1, #c), rand(1, #c)) end
    return s
end

local function new(class, props, parent)
    local inst = Instance.new(class)
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then inst[k] = v end
        end
    end
    if parent then inst.Parent = parent end
    return inst
end

-- 防检测: 取隐藏父级
local function getHiddenParent()
    if gethui then return gethui() end
    if syn and syn.protect_gui then return CoreGui end
    local ok, cg = pcall(function() return CoreGui end)
    if ok then return cg end
    return Players.LocalPlayer and Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- 防检测: 保护实例
local function protect(inst)
    pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(inst)
        elseif protect_gui then protect_gui(inst) end
    end)
end

--======================== 库 ========================--
local Library = {}
Library.__index = Library

-- 颜色 / 默认配置
local COL = {
    BG      = Color3.fromRGB(15, 15, 15),
    Sidebar = Color3.fromRGB(20, 20, 20),
    Title   = Color3.fromRGB(25, 25, 25),
    Accent  = Color3.fromRGB(80, 140, 255),
    Text    = Color3.fromRGB(255, 255, 255),
    Hover   = Color3.fromRGB(35, 35, 35),
    Active  = Color3.fromRGB(40, 40, 40),
    Divider  = Color3.fromRGB(45, 45, 45),
}

function Library.new(cfg)
    cfg = cfg or {}
    local self = setmetatable({}, Library)
    self.Name            = cfg.Name or "UI Hub"
    self.Tabs            = {}
    self.ActiveTab       = nil
    self.BgTransparency  = 0
    self._dragging       = {}
    self:_build()
    return self
end

-- 拖动 (PC + 手机通用)
function Library:_drag(target, handle)
    local dragging, startInput, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging   = true
            startInput = input.Position
            startPos   = target.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - startInput
            target.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- 响应式适配手机
function Library:_setupResponsive()
    local function update()
        local vp = workspace.CurrentCamera.ViewportSize
        local isMobile = UserInputService.TouchEnabled and vp.X < 700
        if isMobile then
            self.MainFrame.Size = UDim2.new(0.9, 0, 0.6, 0)
            self.MainFrame.Position = UDim2.new(0.05, 0, 0.2, 0)
        else
            self.MainFrame.Size = UDim2.new(0, 500, 0, 350)
            self.MainFrame.Position = UDim2.new(0.5, -250, 0.5, -175)
        end
    end
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
    update()
end

--======================== 构建 UI ========================--
function Library:_build()
    local sg = new("ScreenGui", {
        Name = rstr(8),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
    })
    protect(sg)
    sg.Parent = getHiddenParent()
    self.ScreenGui = sg

    -- 主窗口
    local main = new("Frame", {
        Name = rstr(8),
        BackgroundColor3 = COL.BG,
        BorderSizePixel = 0,
        Position = UDim2.new(0.5, -250, 0.5, -175),
        Size = UDim2.new(0, 500, 0, 350),
        Active = true,
        Parent = sg,
    })
    new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = main })
    self.MainFrame = main
    self._bgParts = { main }

    -- 标题栏
    local titleBar = new("Frame", {
        Name = rstr(8),
        BackgroundColor3 = COL.Title,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 36),
        Parent = main,
    })
    new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = titleBar })
    new("Frame", { -- 遮住底部圆角
        BackgroundColor3 = COL.Title, BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 1, -8), Size = UDim2.new(1, 0, 0, 8),
        Parent = titleBar,
    })
    table.insert(self._bgParts, titleBar)

    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 12, 0, 0),
        Size = UDim2.new(1, -90, 1, 0),
        Font = Enum.Font.GothamBold,
        Text = self.Name,
        TextColor3 = COL.Text,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = titleBar,
    })

    -- 关闭按钮
    local closeBtn = new("TextButton", {
        BackgroundColor3 = Color3.fromRGB(200, 50, 50),
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(1, -68, 0.5, -14),
        Text = "×", Font = Enum.Font.GothamBold,
        TextColor3 = COL.Text, TextSize = 18,
        Parent = titleBar,
    })
    new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = closeBtn })

    -- 最小化按钮
    local minBtn = new("TextButton", {
        BackgroundColor3 = Color3.fromRGB(50, 50, 50),
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(1, -34, 0.5, -14),
        Text = "—", Font = Enum.Font.GothamBold,
        TextColor3 = COL.Text, TextSize = 14,
        Parent = titleBar,
    })
    new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = minBtn })

    -- 内容区
    local content = new("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 36),
        Size = UDim2.new(1, 0, 1, -36),
        Parent = main,
    })

    -- 左侧导航
    local sidebar = new("Frame", {
        BackgroundColor3 = COL.Sidebar,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 140, 1, 0),
        Parent = content,
    })
    table.insert(self._bgParts, sidebar)
    new("Frame", {
        BackgroundColor3 = COL.Divider, BorderSizePixel = 0,
        Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0),
        Parent = sidebar,
    })
    local navList = new("ScrollingFrame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 8, 0, 8),
        Size = UDim2.new(1, -16, 1, -16),
        ScrollBarThickness = 2,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Parent = sidebar,
    })
    new("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = navList,
    })
    self.NavList = navList

    -- 右侧页面容器
    local pageContainer = new("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 140, 0, 0),
        Size = UDim2.new(1, -140, 1, 0),
        Parent = content,
    })
    self.PageContainer = pageContainer

    -- 最小化悬浮条 (可拖动)
    local mini = new("TextButton", {
        Name = rstr(8),
        BackgroundColor3 = COL.BG,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 20, 0, 20),
        Size = UDim2.new(0, 160, 0, 36),
        Visible = false,
        Text = self.Name,
        Font = Enum.Font.GothamBold,
        TextColor3 = COL.Text,
        TextSize = 14,
        Parent = sg,
    })
    new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = mini })
    self.MiniBar = mini

    -- 拖动绑定
    self:_drag(main, titleBar)
    self:_drag(mini, mini)

    -- 事件
    minBtn.MouseButton1Click:Connect(function() self:SetMinimized(true) end)
    mini.MouseButton1Click:Connect(function() self:SetMinimized(false) end)
    closeBtn.MouseButton1Click:Connect(function() self:Destroy() end)

    -- 切换 UI 显示键 (PC 用 RightShift)
    UserInputService.InputBegan:Connect(function(i, gpe)
        if gpe then return end
        if i.KeyCode == Enum.KeyCode.RightShift then
            self.MainFrame.Visible = not self.MainFrame.Visible
            self.MiniBar.Visible = (not self.MainFrame.Visible) and true or self.MiniBar.Visible
        end
    end)

    self:_setupResponsive()
end

--======================== 最小化 / 透明度 ========================--
function Library:SetMinimized(state)
    if state then
        self.MainFrame.Visible = false
        self.MiniBar.Visible = true
    else
        self.MainFrame.Visible = true
        self.MiniBar.Visible = false
    end
end

function Library:SetBackgroundTransparency(val)
    self.BgTransparency = val
    if self._bgParts then
        for _, p in ipairs(self._bgParts) do
            p.BackgroundTransparency = val
        end
    end
    if self.MiniBar then self.MiniBar.BackgroundTransparency = val end
end

--======================== Tab 系统 ========================--
function Library:CreateTab(name, icon)
    local tab = {}
    tab.Name = name
    tab._page = nil
    tab._navBtn = nil

    -- 导航按钮
    local navBtn = new("TextButton", {
        BackgroundColor3 = COL.Sidebar,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 32),
        Text = "", AutoButtonColor = false,
        Parent = self.NavList,
    })
    new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = navBtn })
    new("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(1, -10, 1, 0),
        Font = Enum.Font.Gotham,
        Text = name,
        TextColor3 = COL.Text,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = navBtn,
    })

    -- 页面 (滚动)
    local page = new("ScrollingFrame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 10),
        Size = UDim2.new(1, -20, 1, -20),
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = self.PageContainer,
    })
    new("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = page,
    })
    tab._page = page
    tab._navBtn = navBtn

    -- 选中切换
    local function selectTab()
        for _, t in ipairs(self.Tabs) do
            t._page.Visible = false
            t._navBtn.BackgroundColor3 = COL.Sidebar
        end
        page.Visible = true
        navBtn.BackgroundColor3 = COL.Active
        self.ActiveTab = tab
    end
    navBtn.MouseButton1Click:Connect(selectTab)
    navBtn.MouseEnter:Connect(function()
        if not page.Visible then navBtn.BackgroundColor3 = COL.Hover end
    end)
    navBtn.MouseLeave:Connect(function()
        if not page.Visible then navBtn.BackgroundColor3 = COL.Sidebar end
    end)

    -- 组件方法
    function tab:CreateButton(text, callback)
        local b = new("TextButton", {
            BackgroundColor3 = COL.Active,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 34),
            Text = text, Font = Enum.Font.Gotham,
            TextColor3 = COL.Text, TextSize = 13,
            Parent = page,
        })
        new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = b })
        b.MouseButton1Click:Connect(function()
            if callback then callback() end
            -- 点击反馈
            local o = b.BackgroundColor3
            b.BackgroundColor3 = COL.Accent
            task.wait(0.12)
            b.BackgroundColor3 = o
        end)
        return b
    end

    function tab:CreateToggle(text, default, callback)
        local state = default or false
        local h = new("Frame", {
            BackgroundColor3 = COL.Active,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 34),
            Parent = page,
        })
        new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = h })
        new("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 10, 0, 0),
            Size = UDim2.new(1, -50, 1, 0),
            Font = Enum.Font.Gotham,
            Text = text,
            TextColor3 = COL.Text,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = h,
        })
        local knob = new("Frame", {
            BackgroundColor3 = state and COL.Accent or Color3.fromRGB(60, 60, 60),
            Size = UDim2.new(0, 36, 0, 18),
            Position = UDim2.new(1, -46, 0.5, -9),
            Parent = h,
        })
        new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = knob })
        local dot = new("Frame", {
            BackgroundColor3 = COL.Text,
            Size = UDim2.new(0, 14, 0, 14),
            Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
            Parent = knob,
        })
        new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = dot })
        local hit = new("TextButton", {
            BackgroundTransparency = 1, Text = "",
            Size = UDim2.new(1, 0, 1, 0), Parent = h,
        })
        hit.MouseButton1Click:Connect(function()
            state = not state
            knob.BackgroundColor3 = state and COL.Accent or Color3.fromRGB(60, 60, 60)
            dot.Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
            if callback then callback(state) end
        end)
        return h
    end

    function tab:CreateSlider(text, min, max, default, callback)
        local val = default or min
        local h = new("Frame", {
            BackgroundColor3 = COL.Active,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 48),
            Parent = page,
        })
        new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = h })
        new("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 10, 0, 4),
            Size = UDim2.new(1, -20, 0, 16),
            Font = Enum.Font.Gotham,
            Text = text,
            TextColor3 = COL.Text,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = h,
        })
        local valLbl = new("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -60, 0, 4),
            Size = UDim2.new(0, 50, 0, 16),
            Font = Enum.Font.GothamBold,
            Text = tostring(val),
            TextColor3 = COL.Accent,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
            Parent = h,
        })
        local track = new("Frame", {
            BackgroundColor3 = Color3.fromRGB(50, 50, 50),
            Size = UDim2.new(1, -20, 0, 6),
            Position = UDim2.new(0, 10, 1, -16),
            Parent = h,
        })
        new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = track })
        local fill = new("Frame", {
            BackgroundColor3 = COL.Accent,
            Size = UDim2.new((val - min) / (max - min), 0, 1, 0),
            Parent = track,
        })
        new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = fill })
        local knob2 = new("Frame", {
            BackgroundColor3 = COL.Text,
            Size = UDim2.new(0, 14, 0, 14),
            Position = UDim2.new((val - min) / (max - min), -7, 0.5, -7),
            Parent = track,
        })
        new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = knob2 })

        local dragging = false
        local function setFromInput(x)
            local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            val = min + (max - min) * rel
            fill.Size = UDim2.new(rel, 0, 1, 0)
            knob2.Position = UDim2.new(rel, -7, 0.5, -7)
            valLbl.Text = tostring(math.floor(val * 100) / 100)
            if callback then callback(val) end
        end
        track.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                setFromInput(i.Position.X)
            end
        end)
        track.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        UserInputService.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
            or i.UserInputType == Enum.UserInputType.Touch) then
                setFromInput(i.Position.X)
            end
        end)
        return h
    end

    function tab:CreateLabel(text)
        local l = new("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            Font = Enum.Font.Gotham,
            Text = text,
            TextColor3 = Color3.fromRGB(180, 180, 180),
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = page,
        })
        return l
    end

    function tab:CreateInput(placeholder, callback)
        local box = new("TextBox", {
            BackgroundColor3 = COL.Active,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 34),
            PlaceholderText = placeholder or "",
            Text = "",
            Font = Enum.Font.Gotham,
            TextColor3 = COL.Text,
            PlaceholderColor3 = Color3.fromRGB(150, 150, 150),
            TextSize = 13,
            ClearTextOnFocus = false,
            Parent = page,
        })
        new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = box })
        new("UITextSizeConstraint", { MaxTextSize = 13, Parent = box })
        box.FocusLost:Connect(function(enter)
            if callback then callback(box.Text, enter) end
        end)
        return box
    end

    table.insert(self.Tabs, tab)
    if #self.Tabs == 1 then selectTab() end
    return tab
end

--======================== 内置设置页 ========================--
function Library:_addSettingsPage()
    local s = self:CreateTab("设置")
    s:CreateLabel("背景透明度 (0 = 不透明, 1 = 全透明)")
    s:CreateSlider("透明度", 0, 1, 0, function(v)
        self:SetBackgroundTransparency(v)
    end)
    s:CreateButton("重置位置", function()
        self.MainFrame.Position = UDim2.new(0.5, -250, 0.5, -175)
        self.MiniBar.Position = UDim2.new(0, 20, 0, 20)
    end)
    s:CreateToggle("显示切换键提示 (RightShift)", false, function(state)
        -- 仅记录偏好, 不做强制
    end)
    return s
end

--======================== 销毁 ========================--
function Library:Destroy()
    if self.ScreenGui then
        self.ScreenGui:Destroy()
    end
end

--======================== 导出 ========================--
function Library:Init()
    if not self._settingsAdded then
        self:_addSettingsPage()
        self._settingsAdded = true
    end
    return self
end

return Library
