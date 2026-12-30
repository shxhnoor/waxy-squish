--!nonstrict
-- Builds the tower, keeps track of checkpoints and puts players back where they belong.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Objects = require(script.Objects)
local Themes = require(ReplicatedStorage.Wax.Themes)

local PER_LEVEL = 10 -- 8 objects plus a checkpoint at the start and in the middle
local rng = Random.new(2027)

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local tower = folder("Tower", workspace)
local platforms = folder("Platforms", tower)
local pads = folder("Checkpoints", tower)
local scenery = folder("Scenery", tower)
local giants = folder("Giants", tower)

local remote = Instance.new("RemoteEvent")
remote.Name = "WaxEvent"
remote.Parent = ReplicatedStorage

local function part(parent: Instance, props: any): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

---------------------------------------------------------------- the path
-- A gentle spiral that breathes in and out so no two jumps feel the same.
local nodes: { CFrame } = {}
do
	local angle, y = 0, 6
	for n = 1, #Themes * PER_LEVEL + 1 do
		local radius = 35 + math.sin(n * 0.83) * 3.2
		local pos = Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)
		nodes[n] = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(angle), 0, math.cos(angle)))
		angle += math.rad(17.6 + math.sin(n * 1.7) * 1.2)
		y += 2.3 + math.sin(n * 1.27) * 0.8
	end
end
local function levelY(level: number): number
	return if level > #Themes then nodes[#nodes].Y + 14 else nodes[(level - 1) * PER_LEVEL + 1].Y - 5
end

---------------------------------------------------------------- checkpoints
local spawns: { CFrame } = {}
local function checkpoint(cf: CFrame, theme: any, title: string, final: boolean?)
	local index = #spawns + 1
	spawns[index] = cf
	local m = Instance.new("Model")
	m.Name = "Checkpoint" .. index
	m:SetAttribute("Index", index)
	m:SetAttribute("Pivot", cf)
	local b = Objects.new(m, cf, theme, 1.0001, rng) -- not exactly 1, so it gets no wax
	local d = if final then 16 else 8
	local rim = if final then 18 else 11
	b:disc(0, -0.75, 0, 1.5, d, Color3.fromRGB(255, 252, 250))
	b:disc(0, -0.72, 0, 1.52, d * 0.8, theme.accent:Lerp(Color3.new(1, 1, 1), 0.45), { Name = "Glow" })
	for i = 1, rim do
		local a = i / rim * math.pi * 2
		b:ball(math.cos(a) * d / 2, -0.75, math.sin(a) * d / 2, 1.7, if i % 2 == 0 then theme.accent else Color3.fromRGB(255, 252, 250))
	end
	b:poly("heart", 0, 0.02, 0, 0.16, if final then 0.9 else 0.45, theme.accent)
	-- flag at the back corner
	local fx, fz = d / 2 - 0.9, -d / 2 + 1.6
	b:box(fx, 2.6, fz, 0.3, 5.4, 0.3, Color3.fromRGB(255, 250, 245))
	b:ball(fx, 5.5, fz, 0.7, Color3.fromRGB(255, 220, 120))
	b:poly("heart", fx - 1.3, 4.2, fz, 0.4, 0.36, Color3.fromRGB(214, 210, 222), { Name = "Flag", rot = CFrame.Angles(math.rad(90), 0, 0) })

	local solid = part(m, { Name = "Solid", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, d + 0.8, d + 0.8),
		CFrame = cf * CFrame.new(0, -0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1, CastShadow = false })
	solid:SetAttribute("Index", index)
	m.Parent = pads
	if title ~= "" then
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(17, 3)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
		gui.MaxDistance = 130
		gui.LightInfluence = 0
		gui.Adornee = solid
		gui.Parent = solid
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Text = title
		t.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = theme.accent:Lerp(Color3.new(0, 0, 0), 0.25)
		stroke.Parent = t
	end
	return solid
end

---------------------------------------------------------------- walls
local function wallpaper(level: number, theme: any)
	local y0, y1 = levelY(level), levelY(level + 1)
	local height, mid = y1 - y0, (y0 + y1) / 2
	local f = folder("Level" .. level, scenery)
	for w = 0, 11 do
		local a = w * math.pi / 6
		local pos = Vector3.new(math.cos(a) * 74, mid, math.sin(a) * 74)
		local wall = part(f, { Name = "Wall", Size = Vector3.new(40.5, height, 1), CFrame = CFrame.lookAt(pos, Vector3.new(0, mid, 0)),
			Color = theme.top:Lerp(theme.bottom, 0.5), CastShadow = false })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.LightInfluence = 0
		gui.Brightness = 1
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 12
		gui.ClipsDescendants = true
		gui.Parent = wall
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BorderSizePixel = 0
		bg.BackgroundColor3 = Color3.new(1, 1, 1)
		bg.Parent = gui
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(theme.top, theme.bottom)
		grad.Rotation = 90
		grad.Parent = bg
		local pattern = Instance.new("Frame")
		pattern.Name = "Pattern"
		pattern.Size = UDim2.fromScale(1, 1)
		pattern.BackgroundTransparency = 1
		pattern.Parent = gui
		for row = 0, 2 do
			for col = 0, 4 do
				local t = Instance.new("TextLabel")
				t.BackgroundTransparency = 1
				t.AnchorPoint = Vector2.new(0.5, 0.5)
				t.Position = UDim2.fromScale((col + (if row % 2 == 0 then 0.3 else 0.75)) / 5, (row + 0.5) / 3)
				local size = 46 + (row * 7 + col * 5) % 3 * 13
				t.Size = UDim2.fromOffset(size, size)
				t.TextScaled = true
				t.Rotation = (col * 37 + row * 23) % 40 - 20
				t.TextTransparency = 0.12
				t.Text = theme.pattern[(row + col + w) % #theme.pattern + 1]
				t.Parent = pattern
			end
		end
	end
	-- fairy lights where two levels meet
	for i = 0, 59 do
		local a = i / 60 * math.pi * 2
		local sag = math.abs(math.sin(i / 60 * math.pi * 12)) * 1.8
		part(f, { Name = "Light", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.5, Position = Vector3.new(math.cos(a) * 70, y0 - sag, math.sin(a) * 70),
			Color = if i % 2 == 0 then theme.accent else Color3.fromRGB(255, 246, 214), Material = Enum.Material.Neon, CastShadow = false, CanCollide = false, CanTouch = false, CanQuery = false })
	end
end

---------------------------------------------------------------- build it all
-- cloudy floor: touching it sends you back to your checkpoint
part(tower, { Name = "Floor", Size = Vector3.new(170, 2, 170), Position = Vector3.new(0, -8, 0), Color = Color3.fromRGB(255, 244, 250) })
for i = 1, 70 do
	local a, r = i * 2.4, 9 * math.sqrt(i)
	local c = part(scenery, { Size = Vector3.new(rng:NextNumber(12, 20), rng:NextNumber(5, 9), rng:NextNumber(12, 20)),
		Position = Vector3.new(math.cos(a) * r, -7.5, math.sin(a) * r), Color = Color3.fromRGB(255, 250, 253), CanCollide = false, CanTouch = false, CanQuery = false })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = c
end

local solids: { BasePart } = {}
for level, theme in Themes :: { any } do
	local first = (level - 1) * PER_LEVEL
	table.insert(solids, checkpoint(nodes[first + 1], theme, theme.icon .. " Level " .. level .. ": " .. theme.name .. " " .. theme.icon))
	table.insert(solids, checkpoint(nodes[first + 6], theme, ""))
	for i, name in theme.objects do
		local n = first + i + (if i > 4 then 2 else 1)
		local def = Objects.List[name]
		local m = Instance.new("Model")
		m.Name = name
		local b = Objects.new(m, nodes[n], theme, 1, rng)
		def.make(b)
		b:save()
		m:SetAttribute("Pivot", nodes[n])
		m:SetAttribute("Level", level)
		m:SetAttribute("Order", n)
		m:SetAttribute("Soft", def.soft or 0.1)
		m:SetAttribute("Move", def.move or "idle")
		m:SetAttribute("Sound", def.sound or theme.sound)
		m:SetAttribute("Crumble", def.crumble == true)
		m:SetAttribute("Bounce", def.bounce == true)
		m.Parent = platforms
	end
	wallpaper(level, theme)
	-- giant floating versions in the middle of the tower
	for g = 1, 2 do
		local y = nodes[first + (if g == 1 then 3 else 8)].Y + 3
		local a = level * 2.1 + g * math.pi
		local m = Instance.new("Model")
		m.Name = "Giant"
		local cf = CFrame.new(math.cos(a) * 7, y, math.sin(a) * 7) * CFrame.Angles(math.rad(62), 0, 0)
		local b = Objects.new(m, cf, theme, 1.7, rng)
		Objects.List[theme.objects[if g == 1 then 1 else 3]].make(b)
		m:SetAttribute("Pivot", cf)
		m.Parent = giants
	end
end
table.insert(solids, checkpoint(nodes[#nodes], Themes[#Themes], "🎉 You reached the top! 🎉", true))

-- a pad on the finish that starts the climb again
local restarted: { [Player]: number } = {}
do
	local cf = nodes[#nodes] * CFrame.new(-4.5, 0.4, -3.5)
	local again = part(tower, { Name = "Restart", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 4, 4), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(150, 230, 180), Material = Enum.Material.Neon })
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(7, 1.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.MaxDistance = 60
	gui.Parent = again
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.5
	t.Text = "Climb again"
	t.Parent = gui
	again.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent :: Model)
		local stats = player and player:FindFirstChild("leaderstats")
		if player and stats and (stats :: any).Checkpoint.Value ~= 1 then
			restarted[player] = os.clock();
			(stats :: any).Checkpoint.Value = 1
			remote:FireClient(player, "restart")
		end
	end)
end

---------------------------------------------------------------- players
for index, solid in solids do
	solid.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent :: Model)
		local stats = player and player:FindFirstChild("leaderstats")
		if player and stats and (stats :: any).Checkpoint.Value < index and os.clock() - (restarted[player] or -9) > 2 then
			(stats :: any).Checkpoint.Value = index
			remote:FireClient(player, "checkpoint", index)
		end
	end)
end

local lastCrunch: { [Player]: number } = {}
remote.OnServerEvent:Connect(function(player, what)
	local stats = player:FindFirstChild("leaderstats")
	if what == "crunch" and stats and os.clock() - (lastCrunch[player] or 0) > 0.25 then
		lastCrunch[player] = os.clock();
		(stats :: any).Crunches.Value += 1
	end
end)
Players.PlayerRemoving:Connect(function(player)
	lastCrunch[player] = nil
	restarted[player] = nil
end)

local function setup(player: Player)
	local stats = folder("leaderstats", player)
	local stage = Instance.new("IntValue")
	stage.Name = "Checkpoint"
	stage.Value = 1
	stage.Parent = stats
	local crunches = Instance.new("IntValue")
	crunches.Name = "Crunches"
	crunches.Parent = stats
	local function place(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root then
			task.wait(0.1)
			character:PivotTo(spawns[stage.Value] * CFrame.new(0, 4.5, 0))
		end
	end
	player.CharacterAdded:Connect(place)
	if player.Character then
		task.spawn(place, player.Character)
	end
end
Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
	task.spawn(setup, player)
end

tower:SetAttribute("Checkpoints", #spawns)
tower:SetAttribute("PlatformCount", #platforms:GetChildren())
tower:SetAttribute("Ready", true)
