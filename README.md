local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua"))()
local Opt = Library.Options
local lp = game.Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

local Win = Library:CreateWindow({Title = "辅助"})

local dead = false
local conns = {}
local dat = {}

local function tr(c)
	conns[#conns+1] = c
	return c
end

local function clear()
	dead = true
	for _,c in next, conns do pcall(function() c:Disconnect() end) end
	conns = {}
	if type(_G.__ncCleanup) == "function" then pcall(_G.__ncCleanup) end
	if type(_G.__wsCleanup) == "function" then pcall(_G.__wsCleanup) end
	if type(_G.__flyCleanup) == "function" then pcall(_G.__flyCleanup) end
	for npc,e in next, dat do
		if e.f and e.f.Parent then e.f:Destroy() end
		if e.b and e.b.Parent then e.b:Destroy() end
	end
	dat = {}
	local g = pg:FindFirstChild("ESP_GUI")
	if g then g:Destroy() end
end

if type(_G.__npcEspCleanup) == "function" then pcall(_G.__npcEspCleanup) end
_G.__npcEspCleanup = clear
Library:OnUnload(clear)

-- 传送
local OY = 2
local SPAWN = "interactive_present_xmas"
local TP_STEP = 40
local tpLast = 0

local function topCF(o)
	if not o or not o.Parent then return end
	if o:IsA("BasePart") then
		return CFrame.new(o.Position + Vector3.new(0, o.Size.Y/2 + OY, 0))
	end
	local ok,cf,sz = pcall(function() return o:GetBoundingBox() end)
	if ok and cf and sz then
		return CFrame.new(cf.Position + Vector3.new(0, sz.Y/2 + OY, 0))
	end
end

local function tp(o)
	local now = os.clock()
	if now - tpLast < 0.5 then return end
	tpLast = now

	local cf = topCF(o)
	if not cf then return end
	local ch = lp.Character
	if not ch then return end
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not root then
		ch:PivotTo(cf)
		return
	end

	local from = root.Position
	local to = cf.Position
	local dist = (to - from).Magnitude

	if dist < TP_STEP then
		ch:PivotTo(cf)
	else
		local dir = (to - from).Unit
		local steps = math.ceil(dist / TP_STEP)
		for i = 1, steps do
			if dead or not ch.Parent then return end
			local t = i / steps
			local mid = from:Lerp(to, t)
			ch:PivotTo(CFrame.new(mid, mid + dir))
			task.wait(0.05)
		end
		ch:PivotTo(cf)
	end

	task.delay(0.3, function()
		if dead or not ch.Parent then return end
		local r = ch:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - cf.Position).Magnitude > 5 then
			ch:PivotTo(cf)
		end
	end)
end

local Tab1 = Win:AddTab("圣诞节礼盒传送", "gift")
local G1 = Tab1:AddLeftGroupbox("礼盒列表")

local sMap = {}
local sSig = ""

local sDrop = G1:AddDropdown("SpawnTarget", {
	Values = {"等待礼盒..."},
	Default = 1,
	Multi = false,
	Searchable = true,
	Text = "选择礼盒",
})

G1:AddButton({
	Text = "传送到礼盒",
	Func = function()
		local k = Opt.SpawnTarget.Value
		if type(k) == "table" then for x in next, k do k = x break end end
		local o = sMap[k]
		if o and o.Parent then tp(o) end
	end,
})

local function refSpawn()
	local g = workspace:FindFirstChild("Game")
	local c = g and g:FindFirstChild("Current")
	local s = c and c:FindFirstChild("Spawned")
	local list = {}
	if s then
		for _,o in ipairs(s:GetDescendants()) do
			if (o:IsA("BasePart") or o:IsA("Model")) and o.Name == SPAWN then
				local skip = false
				for _,p in ipairs(list) do
					if o:IsDescendantOf(p) then skip = true break end
				end
				if not skip then list[#list+1] = o end
			end
		end
	end

	local m = {}
	local d = {}
	for _,o in ipairs(list) do
		local k = o.Name
		local i = 1
		while m[k] do i = i + 1 k = o.Name.." ("..i..")" end
		m[k] = o
		d[#d+1] = k
	end
	if #d == 0 then d = {"等待礼盒..."} end

	local sig = table.concat(d, "|")
	if sig ~= sSig then
		sSig = sig
		sMap = m
		pcall(function() sDrop:SetValues(d) end)
		local cur = Opt.SpawnTarget.Value
		local ok = false
		for _,v in ipairs(d) do if v == cur then ok = true break end end
		if not ok then pcall(function() Opt.SpawnTarget:SetValue(d[1]) end) end
	end
end

refSpawn()
task.spawn(function()
	while not dead do
		task.wait(2)
		if dead then break end
		pcall(refSpawn)
	end
end)

-- 透视
local Tab2 = Win:AddTab("NPC透视", "eye")
local G2 = Tab2:AddLeftGroupbox("透视设置")

local on = true
local CLEN = 10
local TH = 1.5

local RED = Color3.fromRGB(255,70,70)
local YEL = Color3.fromRGB(255,210,60)
local GRN = Color3.fromRGB(80,255,120)

local function hcol(r)
	r = math.clamp(r, 0, 1)
	if r < 0.5 then return YEL:Lerp(RED, 1 - r*2) end
	return GRN:Lerp(YEL, (1 - r)*2)
end

local function espGui()
	local g = pg:FindFirstChild("ESP_GUI")
	if not g then
		g = Instance.new("ScreenGui")
		g.Name = "ESP_GUI"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.DisplayOrder = 999
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		g.Parent = pg
	end
	return g
end

local function corners(parent, e)
	for _,a in ipairs({{0,0},{1,0},{0,1},{1,1}}) do
		local ax, ay = a[1], a[2]
		local h = Instance.new("Frame")
		h.AnchorPoint = Vector2.new(ax, ay)
		h.Position = UDim2.fromScale(ax, ay)
		h.Size = UDim2.fromOffset(CLEN, TH)
		h.BackgroundColor3 = GRN
		h.BorderSizePixel = 0
		h.ZIndex = 10
		h.Parent = parent
		e.bars[#e.bars+1] = h
		local v = Instance.new("Frame")
		v.AnchorPoint = Vector2.new(ax, ay)
		v.Position = UDim2.fromScale(ax, ay)
		v.Size = UDim2.fromOffset(TH, CLEN)
		v.BackgroundColor3 = GRN
		v.BorderSizePixel = 0
		v.ZIndex = 10
		v.Parent = parent
		e.bars[#e.bars+1] = v
	end
end

local function mkESP(npc)
	local e = {bars = {}}
	local f = Instance.new("Frame")
	f.Name = "ESP_FRAME"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Visible = on
	f.ZIndex = 10
	f.Parent = espGui()
	e.f = f
	corners(f, e)

	local anc = npc:FindFirstChild("HumanoidRootPart", true) or npc:FindFirstChild("Head", true)
	if anc then
		local b = Instance.new("BillboardGui")
		b.Name = "ESP_BB"
		b.Adornee = anc
		b.Size = UDim2.new(0, 220, 0, 22)
		b.StudsOffset = Vector3.new(0, 3, 0)
		b.AlwaysOnTop = true
		b.LightInfluence = 0
		b.MaxDistance = 500
		b.Enabled = on
		local l = Instance.new("TextLabel")
		l.Name = "Name"
		l.Size = UDim2.fromScale(1,1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextSize = 13
		l.TextColor3 = Color3.new(1,1,1)
		l.TextStrokeTransparency = 0.4
		l.RichText = true
		l.Text = npc.Name
		l.Parent = b
		b.Parent = pg
		e.b = b
		e.l = l
		e.a = anc
	end

	dat[npc] = e
	tr(npc.Destroying:Connect(function()
		local x = dat[npc]
		if not x then return end
		if x.f and x.f.Parent then x.f:Destroy() end
		if x.b and x.b.Parent then x.b:Destroy() end
		dat[npc] = nil
	end))
	return e
end

G2:AddToggle("ESPEnabled", {
	Text = "启用透视",
	Default = true,
	Callback = function(v)
		on = v
		for _,e in next, dat do
			if e.f and e.f.Parent then e.f.Visible = v end
			if e.b and e.b.Parent then e.b.Enabled = v end
		end
	end,
})

local function bounds(cf, sz)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local nx, ny = 1/0, 1/0
	local xx, xy = -1/0, -1/0
	local seen = false
	for _,x in ipairs({-0.5, 0.5}) do
		for _,y in ipairs({-0.5, 0.5}) do
			for _,z in ipairs({-0.5, 0.5}) do
				local w = (cf * CFrame.new(x*sz.X, y*sz.Y, z*sz.Z)).Position
				local p, ok = cam:WorldToViewportPoint(w)
				if ok and p.Z > 0 then
					seen = true
					if p.X < nx then nx = p.X end
					if p.Y < ny then ny = p.Y end
					if p.X > xx then xx = p.X end
					if p.Y > xy then xy = p.Y end
				end
			end
		end
	end
	if not seen then return end
	if xx - nx < 2 or xy - ny < 2 then return end
	return nx, ny, xx, xy
end

local function update()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local ch = lp.Character
	local rt = ch and ch:FindFirstChild("HumanoidRootPart")

	local rm = {}
	for npc,e in next, dat do
		if not npc.Parent then rm[#rm+1] = npc end
	end
	for _,npc in ipairs(rm) do
		local e = dat[npc]
		if e then
			if e.f and e.f.Parent then e.f:Destroy() end
			if e.b and e.b.Parent then e.b:Destroy() end
		end
		dat[npc] = nil
	end

	if not on then return end

	for npc,e in next, dat do
		if not npc.Parent then continue end

		if not e.f or not e.f.Parent then
			local ne = mkESP(npc)
			e.f = ne.f
			e.bars = ne.bars
			e.b = ne.b
			e.l = ne.l
			e.a = ne.a
		end

		local h = npc:FindFirstChildOfClass("Humanoid") or npc:FindFirstChild("Humanoid", true)
		local col = GRN
		if h then col = hcol(h.Health / math.max(h.MaxHealth, 1)) end
		for _,bar in ipairs(e.bars) do
			if bar and bar.Parent then bar.BackgroundColor3 = col end
		end

		local ok, cf, sz = pcall(function() return npc:GetBoundingBox() end)
		if ok and cf and sz then
			local nx, ny, xx, xy = bounds(cf, sz)
			if nx then
				e.f.Visible = true
				e.f.Position = UDim2.fromOffset(math.floor(nx), math.floor(ny))
				e.f.Size = UDim2.fromOffset(math.floor(xx-nx), math.floor(xy-ny))
			else
				e.f.Visible = false
			end
		else
			e.f.Visible = false
		end

		if rt and e.a and e.a:IsA("BasePart") and e.l and e.l.Parent then
			local d = (e.a.Position - rt.Position).Magnitude
			e.l.Text = string.format('<b>%s</b>  <font color="#aaaaaa">[%dm]</font>', npc.Name, math.floor(d))
		end
	end
end

tr(RS.RenderStepped:Connect(function()
	if dead then return end
	pcall(update)
end))

task.spawn(function()
	while not dead do
		task.wait(1)
		if dead then break end
		local g = workspace:FindFirstChild("Game")
		local c = g and g:FindFirstChild("Current")
		local s = c and c:FindFirstChild("Spawned")
		local n = s and s:FindFirstChild("NPCs")
		local en = n and n:FindFirstChild("enemies")
		if en then
			for _,ch in ipairs(en:GetChildren()) do
				if ch:IsA("Model") and not dat[ch] then mkESP(ch) end
			end
		end
	end
end)

-- 击杀
local Tab3 = Win:AddTab("全图击杀", "sword")
local G3 = Tab3:AddLeftGroupbox("击杀设置")
local killOn = false
local killCD = {}
local KILL_CD = 0.5
local KILL_MAX_DIST = 100
local killLastClean = 0

G3:AddToggle("KillAuraEnabled", {
	Text = "启用全图击杀",
	Default = false,
	Callback = function(v) killOn = v end,
})

task.spawn(function()
	while not dead do
		task.wait(0.1)
		if dead then break end
		if not killOn then continue end

		local ch = lp.Character
		if not ch then continue end
		local root = ch:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		local t = ch:FindFirstChildOfClass("Tool")
		if not t then continue end
		local se = t:FindFirstChild("ServerEvents")
		if not se then continue end
		local fi = se:FindFirstChild("Fired")
		local rh = se:FindFirstChild("RegisterHit")
		if not fi or not rh then continue end

		local g = workspace:FindFirstChild("Game")
		local c = g and g:FindFirstChild("Current")
		local s = c and c:FindFirstChild("Spawned")
		local n = s and s:FindFirstChild("NPCs")
		local en = n and n:FindFirstChild("enemies")
		if not en then continue end

		local now = os.clock()

		for _,npc in ipairs(en:GetChildren()) do
			if not npc:IsA("Model") then continue end
			local hd = npc:FindFirstChild("Head")
			local h = npc:FindFirstChildOfClass("Humanoid")
			if not hd or not h or h.Health <= 0 then continue end

			local d = (hd.Position - root.Position).Magnitude
			if d > KILL_MAX_DIST then continue end

			if killCD[npc] and now - killCD[npc] < KILL_CD then continue end
			killCD[npc] = now

			local dmg = math.max(h.Health, 1)

			pcall(function()
				fi:FireServer()
				rh:FireServer(
					{{amount = dmg, target = npc, is_friendly = false, part = hd, cast_results = nil}},
					{{normal = Vector3.new(0,0,0), part = hd, distance = 0, material = Enum.Material.Plastic, pos = hd.Position}}
				)
			end)
		end

		if now - killLastClean > 10 then
			killLastClean = now
			for npc in next, killCD do
				if not npc.Parent then killCD[npc] = nil end
			end
		end
	end
end)

-- 穿墙
local Tab4 = Win:AddTab("穿墙", "shield")
local G4 = Tab4:AddLeftGroupbox("穿墙设置")

local ncOn = false
local saved = {}
local charConns = {}
local ncRefY = nil

local function clearCharConns()
	for _,c in ipairs(charConns) do pcall(function() c:Disconnect() end) end
	charConns = {}
end

local function isFloor(p)
	if not p then return true end
	local n = p.Name:lower()
	if n:find("floor") or n:find("ground") or n:find("base") or n:find("plate") then
		return true
	end
	return false
end

local function setPart(p)
	if p and p:IsA("BasePart") and not isFloor(p) then
		if saved[p] == nil then saved[p] = p.CanCollide end
		if p.CanCollide then p.CanCollide = false end
	end
end

local function applyAll()
	local ch = lp.Character
	if not ch then return end
	for _,p in ipairs(ch:GetDescendants()) do
		setPart(p)
	end
end

local function restoreAll()
	for p, v in next, saved do
		if p and p.Parent and p:IsA("BasePart") then
			p.CanCollide = v
		end
	end
	saved = {}
end

local function recoverFromFall()
	if not ncRefY then return end
	local ch = lp.Character
	if not ch then return end
	local root = ch:FindFirstChild("HumanoidRootPart")
	if root and root.Position.Y < ncRefY - 50 then
		ch:PivotTo(CFrame.new(root.Position.X, ncRefY, root.Position.Z))
	end
end

_G.__ncCleanup = function()
	clearCharConns()
	restoreAll()
	ncOn = false
	ncRefY = nil
end

local function watchPart(p)
	if p:IsA("BasePart") and not isFloor(p) then
		table.insert(charConns, p:GetPropertyChangedSignal("CanCollide"):Connect(function()
			if ncOn and p.CanCollide then
				if saved[p] == nil then saved[p] = p.CanCollide end
				p.CanCollide = false
			end
		end))
	end
end

local function bindChar(ch)
	clearCharConns()
	if not ch then return end

	local function onAdd(p)
		if p:IsA("BasePart") and not isFloor(p) then
			watchPart(p)
			if ncOn then setPart(p) end
		end
	end

	table.insert(charConns, ch.DescendantAdded:Connect(onAdd))

	for _,p in ipairs(ch:GetDescendants()) do
		if not isFloor(p) then watchPart(p) end
	end
end

G4:AddToggle("NoclipEnabled", {
	Text = "启用穿墙",
	Default = false,
	Callback = function(v)
		ncOn = v
		if v then
			local ch = lp.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root then ncRefY = root.Position.Y end
			pcall(applyAll)
		else
			pcall(restoreAll)
			ncRefY = nil
		end
	end,
})

tr(lp.CharacterAdded:Connect(function(ch)
	saved = {}
	ncRefY = nil
	if ncOn then
		task.wait(0.3)
		if ncOn and not dead then
			local root = ch:FindFirstChild("HumanoidRootPart")
			if root then ncRefY = root.Position.Y end
			pcall(applyAll)
		end
	end
	bindChar(ch)
end))

if lp.Character then
	bindChar(lp.Character)
	if ncOn then pcall(applyAll) end
end

tr(RS.Stepped:Connect(function()
	if dead or not ncOn then return end
	local ch = lp.Character
	if not ch then return end
	for _,p in ipairs(ch:GetDescendants()) do
		if p:IsA("BasePart") and p.CanCollide and not isFloor(p) then
			if saved[p] == nil then saved[p] = p.CanCollide end
			p.CanCollide = false
		end
	end
end))

tr(RS.Heartbeat:Connect(function()
	if dead or not ncOn then return end
	pcall(recoverFromFall)
end))

-- 速度
local Tab5 = Win:AddTab("移动速度", "zap")
local G5 = Tab5:AddLeftGroupbox("速度设置")

local wsOn = false
local wsVal = 16
local wsSaved = nil
local MAX_WS = 100

local function getHum()
	local ch = lp.Character
	if not ch then return end
	return ch:FindFirstChildOfClass("Humanoid") or ch:FindFirstChild("Humanoid", true)
end

local function applyWS()
	local h = getHum()
	if not h then return end
	if wsSaved == nil then wsSaved = h.WalkSpeed end
	h.WalkSpeed = math.min(wsVal, MAX_WS)
end

local function restoreWS()
	local h = getHum()
	if h and wsSaved ~= nil then
		h.WalkSpeed = wsSaved
	end
	wsSaved = nil
end

_G.__wsCleanup = function()
	restoreWS()
	wsOn = false
end

G5:AddToggle("SpeedEnabled", {
	Text = "启用移动速度",
	Default = false,
	Callback = function(v)
		wsOn = v
		if v then
			pcall(applyWS)
		else
			pcall(restoreWS)
		end
	end,
})

G5:AddSlider("SpeedValue", {
	Text = "速度",
	Default = 16,
	Min = 8,
	Max = 200,
	Rounding = 1,
	Suffix = "",
	Callback = function(v)
		wsVal = v
		if wsOn then pcall(applyWS) end
	end,
})

G5:AddLabel("实际生效上限 100")

tr(lp.CharacterAdded:Connect(function(ch)
	wsSaved = nil
	if wsOn then
		task.wait(0.3)
		if wsOn and not dead then pcall(applyWS) end
	end
end))

task.spawn(function()
	while not dead do
		task.wait(0.3)
		if dead then break end
		if wsOn then
			local h = getHum()
			if h and h.WalkSpeed ~= math.min(wsVal, MAX_WS) then
				if wsSaved == nil then wsSaved = h.WalkSpeed end
				h.WalkSpeed = math.min(wsVal, MAX_WS)
			end
		end
	end
end)

-- 飞行
local Tab6 = Win:AddTab("飞行", "plane")
local G6 = Tab6:AddLeftGroupbox("飞行设置")

local flyOn = false
local flyVal = 50
local flyKeys = {}
local flyBody = nil
local MAX_FLY_H = 150
local MAX_FLY_V = 80

local function startFly()
	local ch = lp.Character
	if not ch then return end
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if not flyBody or flyBody.Parent ~= root then
		if flyBody then flyBody:Destroy() end
		flyBody = Instance.new("BodyVelocity")
		flyBody.Name = "FlyBody"
		flyBody.MaxForce = Vector3.new(1e9, 1e9, 1e9)
		flyBody.Velocity = Vector3.zero
		flyBody.Parent = root
	end
end

local function stopFly()
	if flyBody then
		flyBody:Destroy()
		flyBody = nil
	end
end

_G.__flyCleanup = function()
	stopFly()
	flyOn = false
end

G6:AddToggle("FlyEnabled", {
	Text = "启用飞行",
	Default = false,
	Callback = function(v)
		flyOn = v
		if v then
			pcall(startFly)
		else
			pcall(stopFly)
		end
	end,
})

G6:AddSlider("FlySpeed", {
	Text = "飞行速度",
	Default = 50,
	Min = 10,
	Max = 300,
	Rounding = 1,
	Suffix = "",
	Callback = function(v)
		flyVal = v
	end,
})

G6:AddLabel("WASD 移动 · Space 上升 · Ctrl 下降")

tr(UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		flyKeys[input.KeyCode] = true
	end
end))

tr(UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard then
		flyKeys[input.KeyCode] = false
	end
end))

tr(RS.RenderStepped:Connect(function()
	if dead or not flyOn then return end

	local ch = lp.Character
	if not ch then return end
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not root then return end

	if not flyBody or flyBody.Parent ~= root then
		if flyBody then flyBody:Destroy() end
		flyBody = Instance.new("BodyVelocity")
		flyBody.Name = "FlyBody"
		flyBody.MaxForce = Vector3.new(1e9, 1e9, 1e9)
		flyBody.Parent = root
	end

	local cam = workspace.CurrentCamera
	if not cam then return end
	local camCF = cam.CFrame
	local fwd = camCF.LookVector
	local right = camCF.RightVector

	local dir = Vector3.zero
	if flyKeys[Enum.KeyCode.W] then dir = dir + fwd end
	if flyKeys[Enum.KeyCode.S] then dir = dir - fwd end
	if flyKeys[Enum.KeyCode.D] then dir = dir + right end
	if flyKeys[Enum.KeyCode.A] then dir = dir - right end
	if flyKeys[Enum.KeyCode.Space] then dir = dir + Vector3.new(0, 1, 0) end
	if flyKeys[Enum.KeyCode.LeftControl] then dir = dir - Vector3.new(0, 1, 0) end

	local spd = math.min(flyVal, MAX_FLY_V)
	if dir.Magnitude > 0 then
		dir = dir.Unit * spd
	end

	if root.Position.Y > MAX_FLY_H then
		dir = Vector3.new(dir.X, -spd, dir.Z)
	end

	flyBody.Velocity = dir
end))

tr(lp.CharacterAdded:Connect(function(ch)
	if flyBody then
		flyBody:Destroy()
		flyBody = nil
	end
	if flyOn and not dead then
		task.wait(0.3)
		if flyOn and not dead then pcall(startFly) end
	end
end))

-- 自动拾取
local Tab7 = Win:AddTab("自动拾取", "hand")
local G7 = Tab7:AddLeftGroupbox("拾取设置")

local pickOn = false
local pickRange = 30
local prompts = {}
local pickCD = {}
local PICK_CD = 2
local MAX_PICK_DIST = 20
local pickLastClean = 0

G7:AddToggle("PickEnabled", {
	Text = "启用自动拾取",
	Default = false,
	Callback = function(v) pickOn = v end,
})

G7:AddSlider("PickRange", {
	Text = "范围",
	Default = 30,
	Min = 5,
	Max = 100,
	Rounding = 1,
	Suffix = "",
	Callback = function(v) pickRange = v end,
})

G7:AddLabel("实际生效上限 20")

local function triggerPrompt(p)
	if fireproximityprompt then
		pcall(fireproximityprompt, p)
	else
		task.spawn(function()
			pcall(function()
				p:InputHoldBegin()
				if p.HoldDuration and p.HoldDuration > 0 then
					task.wait(p.HoldDuration + 0.05)
				end
				p:InputHoldEnd()
			end)
		end)
	end
end

task.spawn(function()
	while not dead do
		task.wait(1)
		if dead then break end
		local list = {}
		for _,obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("ProximityPrompt") then
				list[#list+1] = obj
			end
		end
		prompts = list
	end
end)

task.spawn(function()
	while not dead do
		task.wait(0.1)
		if dead then break end
		if not pickOn then continue end

		local ch = lp.Character
		if not ch then continue end
		local root = ch:FindFirstChild("HumanoidRootPart")
		if not root then continue end

		local now = os.clock()

		for _,p in ipairs(prompts) do
			if p.Parent and p.Enabled and p:IsDescendantOf(workspace) then
				if pickCD[p] and now - pickCD[p] < PICK_CD then continue end

				local anc = p.Parent
				local pos
				if anc:IsA("BasePart") then
					pos = anc.Position
				elseif anc:IsA("Model") then
					local base = anc.PrimaryPart or anc:FindFirstChildWhichIsA("BasePart")
					if base then pos = base.Position end
				end
				if pos and (pos - root.Position).Magnitude <= math.min(pickRange, MAX_PICK_DIST) then
					pickCD[p] = now
					triggerPrompt(p)
				end
			end
		end

		if now - pickLastClean > 10 then
			pickLastClean = now
			for p in next, pickCD do
				if not p.Parent then pickCD[p] = nil end
			end
		end
	end
end)
