--!nonstrict
-- Everything you see move: cracking wax, squishing, moving platforms, weather, music and menus.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Wax = ReplicatedStorage:WaitForChild("Wax")
local Shapes = require(Wax:WaitForChild("Shapes")) :: any
local Fracture = require(Wax:WaitForChild("Fracture")) :: any
local Themes = require(Wax:WaitForChild("Themes")) :: { any }
local Audio = require(Wax:WaitForChild("Audio")) :: any
local remote = ReplicatedStorage:WaitForChild("WaxEvent") :: RemoteEvent

local rng = Random.new()
local function rand(a: number, b: number): number
	return rng:NextNumber(a, b)
end
local WHITE = Color3.new(1, 1, 1)
local PARK = CFrame.new(0, -220, 0)

---------------------------------------------------------------- menus
local gui = Instance.new("ScreenGui")
gui.Name = "WaxGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class: string, props: any, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
local function pill(props: any, parent: Instance): any
	local f = make("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, BorderSizePixel = 0 }, nil)
	for k, v in props do
		f[k] = v
	end
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	local stroke = make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(255, 160, 190) }, f)
	f.Parent = parent
	return f, stroke
end
local function label(props: any, parent: Instance): any
	local t = make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.fromRGB(120, 84, 104) }, nil)
	for k, v in props do
		t[k] = v
	end
	t.Parent = parent
	return t
end

local top, topStroke = pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(0.34, 60, 0, 44) }, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(420, 44) }, top)
local title = label({ Position = UDim2.new(0, 14, 0, 4), Size = UDim2.new(1, -28, 0, 20), Text = "" }, top)
local track = pill({ Position = UDim2.new(0, 18, 0, 28), Size = UDim2.new(1, -36, 0, 8), BackgroundColor3 = Color3.fromRGB(240, 226, 234), BackgroundTransparency = 0 }, top)
local trackStroke = track:FindFirstChildOfClass("UIStroke")
if trackStroke then
	trackStroke:Destroy()
end
local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(255, 150, 190) }, track)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)

local bottom = pill({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -14), Size = UDim2.fromOffset(150, 40) }, gui)
local crunchText = label({ Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(1, -24, 1, -16), Text = "✨ 0 crunches" }, bottom)
local crunchScale = make("UIScale", {}, bottom)

local musicButton = make("TextButton", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 172, 1, -14), Size = UDim2.fromOffset(40, 40), Text = "🎵",
	TextScaled = true, BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, AutoButtonColor = true, Font = Enum.Font.FredokaOne }, gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, musicButton)
make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(255, 160, 190), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, musicButton)
make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, musicButton)

local banner = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.new(0.8, 0, 0, 54), Text = "", TextColor3 = WHITE, TextTransparency = 1 }, gui)
local bannerStroke = make("UIStroke", { Thickness = 4, Color = Color3.fromRGB(240, 110, 160), Transparency = 1 }, banner)
local bannerScale = make("UIScale", {}, banner)
local bannerId = 0
local function announce(text: string, color: Color3, hold: number?)
	bannerId += 1
	local mine = bannerId
	banner.Text = text
	bannerStroke.Color = color
	bannerScale.Scale = 0.5
	TweenService:Create(bannerScale, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(banner, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	TweenService:Create(bannerStroke, TweenInfo.new(0.2), { Transparency = 0 }):Play()
	task.delay(hold or 1.8, function()
		if mine == bannerId then
			TweenService:Create(banner, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			TweenService:Create(bannerStroke, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
	end)
end
local curtain = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 236, 244), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 50 }, gui)
local curtainText = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.6, 0, 0, 44), Text = "🕯️ melting the wax... 🕯️", ZIndex = 51 }, curtain)
local logo = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, -34), Size = UDim2.new(0.8, 0, 0, 84), Text = "Waxy Squish", TextColor3 = Color3.fromRGB(255, 130, 175), ZIndex = 51 }, curtain)
make("UIStroke", { Thickness = 5, Color = WHITE }, logo)

---------------------------------------------------------------- sound
local sfx = make("SoundGroup", { Name = "Wax", Volume = 1 }, SoundService)
local musicGroup = make("SoundGroup", { Name = "WaxMusic", Volume = 1 }, SoundService)
local pools: { [string]: any } = {}
local function sound(id: number, pitch: number, volume: number, voices: number?): Sound
	local key = tostring(id)
	local pool = pools[key]
	if not pool then
		pool = { next = 0 }
		for i = 1, voices or 4 do
			pool[i] = make("Sound", { SoundId = "rbxassetid://" .. id, SoundGroup = sfx }, sfx)
		end
		pools[key] = pool
	end
	pool.next = pool.next % #pool + 1
	local s: Sound = pool[pool.next]
	s.PlaybackSpeed = pitch
	s.Volume = volume
	s.TimePosition = 0
	s:Play()
	return s
end

-- crackles are tiny random bites of a longer clip, so no two sound the same
local bites: { Sound } = {}
for _, id in Audio.crackle do
	for _ = 1, math.ceil(12 / #Audio.crackle) do
		table.insert(bites, make("Sound", { SoundId = "rbxassetid://" .. id, SoundGroup = sfx, PlaybackRegionsEnabled = true }, sfx))
	end
end
local lastBite = 0
local function crackle(strength: number)
	local now = os.clock()
	if now - lastBite < 0.035 then
		return
	end
	lastBite = now
	local s = bites[rng:NextInteger(1, #bites)]
	local length = if s.TimeLength > 0 then s.TimeLength else 1
	local from = rand(0, math.max(0, length - 0.22))
	s.PlaybackRegion = NumberRange.new(from, math.min(length, from + rand(0.07, 0.2)))
	s.PlaybackSpeed = rand(0.95, 1.7)
	s.Volume = strength * rand(0.55, 1)
	s:Play()
end
local function landSound(name: string, strength: number)
	local a = Audio.land[name] or Audio.land.crack
	sound(a.id, a.pitch * rand(0.93, 1.08), a.volume * math.clamp(strength, 0.4, 1))
end

local tracks: { Sound } = { make("Sound", { Looped = true, Volume = 0, SoundGroup = musicGroup }, musicGroup), make("Sound", { Looped = true, Volume = 0, SoundGroup = musicGroup }, musicGroup) }
local playing, playingId, musicOn = 1, 0, true
local MUSIC_VOLUME = 0.32
local function setMusic(name: string)
	local id = Audio.music[name] or 0
	if id == 0 or id == playingId then
		return
	end
	playingId = id
	TweenService:Create(tracks[playing], TweenInfo.new(2), { Volume = 0 }):Play()
	playing = 3 - playing
	local s = tracks[playing]
	s.SoundId = "rbxassetid://" .. id
	s.TimePosition = 0
	s:Play()
	TweenService:Create(s, TweenInfo.new(2.5), { Volume = MUSIC_VOLUME }):Play()
end
musicButton.Activated:Connect(function()
	musicOn = not musicOn
	musicGroup.Volume = if musicOn then 1 else 0
	musicButton.Text = if musicOn then "🎵" else "🔇"
end)

---------------------------------------------------------------- wait for the tower
local tower = workspace:WaitForChild("Tower")
while not tower:GetAttribute("Ready") do
	tower:GetAttributeChangedSignal("Ready"):Wait()
end
local platformFolder = tower:WaitForChild("Platforms")
while #platformFolder:GetChildren() < (tower:GetAttribute("PlatformCount") :: number) do
	task.wait(0.1)
end

local loose = make("Folder", { Name = "LooseWax" }, workspace)

---------------------------------------------------------------- sparkles
local puffs: { any } = {}
for i = 1, 6 do
	local p = make("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 1, Size = Vector3.new(3, 0.2, 3), CFrame = PARK }, loose)
	puffs[i] = {
		part = p,
		dust = make("ParticleEmitter", { Enabled = false, Texture = "rbxasset://textures/particles/smoke_main.dds", Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(70, 70), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.1) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }), LightEmission = 0.4 }, p),
		stars = make("ParticleEmitter", { Enabled = false, Texture = "rbxasset://textures/particles/sparkles_main.dds", Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(5, 12),
			SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -14, 0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) }),
			RotSpeed = NumberRange.new(-180, 180), LightEmission = 0.7 }, p),
	}
end
local puffNext = 0
local function puff(at: Vector3, dust: number, stars: number, color: Color3)
	puffNext = puffNext % #puffs + 1
	local p = puffs[puffNext]
	p.part.CFrame = CFrame.new(at)
	p.dust.Color = ColorSequence.new(color:Lerp(WHITE, 0.6))
	p.stars.Color = ColorSequence.new(color)
	if dust > 0 then
		p.dust:Emit(dust)
	end
	if stars > 0 then
		p.stars:Emit(stars)
	end
end

---------------------------------------------------------------- bits that fly
local spare: { WedgePart } = {}
local function takeWedge(): WedgePart
	local w = table.remove(spare)
	if w then
		return w
	end
	return make("WedgePart", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth, CFrame = PARK }, loose)
end
type Bit = { parts: { BasePart }, rels: { CFrame }, cf: CFrame, vel: Vector3, spin: Vector3, born: number, life: number, base: number, gravity: number, keep: boolean }
local bits: { Bit } = {}

local confettiSpare: { Part } = {}
local function confetti(at: Vector3, count: number, power: number, colors: { Color3 }?, neon: boolean?)
	for _ = 1, count do
		local p: Part = table.remove(confettiSpare)
			or make("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false }, loose)
		p.Size = if neon then Vector3.one * rand(0.3, 0.6) else Vector3.new(rand(0.25, 0.5), 0.08, rand(0.3, 0.6))
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color = if colors then colors[rng:NextInteger(1, #colors)] else Color3.fromHSV(rand(0, 1), 0.45, 1)
		p.Transparency = 0
		local dir = rng:NextUnitVector()
		local vel = if neon then dir * power * rand(0.7, 1) else Vector3.new(dir.X * power * 0.6, rand(0.5, 1.2) * power, dir.Z * power * 0.6)
		table.insert(bits, { parts = { p }, rels = { CFrame.identity }, cf = CFrame.new(at) * CFrame.Angles(rand(0, 6), rand(0, 6), 0), vel = vel,
			spin = rng:NextUnitVector() * rand(4, 14), born = os.clock(), life = rand(1.1, 2), base = 0, gravity = if neon then 9 else 24, keep = false })
	end
end

local function updateBits(dt: number, parts: { BasePart }, cfs: { CFrame })
	local now = os.clock()
	for i = #bits, 1, -1 do
		local b = bits[i]
		local age = (now - b.born) / b.life
		if age >= 1 then
			for _, p in b.parts do
				p.CFrame = PARK
				if p:IsA("WedgePart") then
					table.insert(spare, p)
				else
					table.insert(confettiSpare, p :: Part)
				end
			end
			bits[i] = bits[#bits]
			bits[#bits] = nil
		else
			b.vel += Vector3.new(0, -b.gravity * dt, 0)
			local turn = b.spin * dt
			b.cf = CFrame.new(b.cf.Position + b.vel * dt) * CFrame.fromEulerAnglesXYZ(turn.X, turn.Y, turn.Z) * b.cf.Rotation
			local fade = math.clamp((age - 0.6) / 0.4, 0, 1)
			for j, p in b.parts do
				table.insert(parts, p)
				table.insert(cfs, b.cf * b.rels[j])
				if fade > 0 then
					p.Transparency = b.base + (1 - b.base) * fade
				end
			end
		end
	end
end

---------------------------------------------------------------- platforms
local WAX_T = 0.24
local list: { any } = {}
local bySolid: { [BasePart]: any } = {}
for _, m in platformFolder:GetChildren() do
	local base = m:GetAttribute("Pivot") :: CFrame
	local p: any = {
		model = m, base = base, cf = base, prev = base, depth = m:GetAttribute("Depth"), soft = m:GetAttribute("Soft"), move = m:GetAttribute("Move"),
		sound = m:GetAttribute("Sound"), level = m:GetAttribute("Level"), order = m:GetAttribute("Order"), crumble = m:GetAttribute("Crumble"), bounce = m:GetAttribute("Bounce"),
		wax = HttpService:JSONDecode(m:GetAttribute("Wax") :: string), theme = Themes[m:GetAttribute("Level") :: number],
		parts = {}, solids = {}, coats = {}, caps = {}, flames = {}, squash = 0, speed = 0, lean = 0, touched = -100, stood = 0, broken = 0, total = 0,
		phase = (m:GetAttribute("Order") :: number) * 1.37,
	}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = base:ToObjectSpace(d.CFrame)
			if d.Name == "Solid" then
				table.insert(p.solids, { part = d, rel = rel })
				bySolid[d] = p
			else
				local r = rel.Rotation
				local ball = d:IsA("Part") and d.Shape == Enum.PartType.Ball and not d:FindFirstChildOfClass("SpecialMesh")
				local e = { part = d, rel = rel, rot = r, pos = rel.Position, size = d.Size, ball = ball,
					xy = r.XVector.Y ^ 2, yy = r.YVector.Y ^ 2, zy = r.ZVector.Y ^ 2 }
				table.insert(p.parts, e)
				if d.Name == "Cap" then
					table.insert(p.caps, d)
				elseif d.Name == "Skirt" or d.Name == "Drip" then
					table.insert(p.coats, { part = d, t = d.Transparency })
				elseif d.Name == "Flame" then
					table.insert(p.flames, e)
				end
			end
		end
	end
	table.insert(list, p)
end
table.sort(list, function(a, b)
	return a.order < b.order
end)

-- how each kind of platform drifts. Uses server time so everyone sees the same thing.
local function motion(p: any, t: number): CFrame
	local s = t + p.phase
	local move = p.move
	local rock = CFrame.Angles(math.sin(s * 0.9) * 0.018, 0, math.cos(s * 0.7) * 0.022)
	if move == "sway" then
		return CFrame.new(math.sin(s * 0.8) * 3, math.sin(s * 1.6) * 0.15, 0) * CFrame.Angles(0, 0, math.cos(s * 0.8) * -0.05)
	elseif move == "bob" then
		return CFrame.new(0, math.sin(s * 1.15) * 1.1, 0) * rock
	elseif move == "spin" then
		return CFrame.new(0, math.sin(s) * 0.18, 0) * CFrame.Angles(0, (s * 0.45) % (math.pi * 2), 0)
	elseif move == "orbit" then
		return CFrame.new(math.cos(s * 0.9) * 1.7, math.sin(s * 1.3) * 0.2, math.sin(s * 0.9) * 1.7) * rock
	elseif move == "tilt" then
		return CFrame.new(0, math.sin(s) * 0.15, 0) * CFrame.Angles(0, 0, math.sin(s * 1.2) * 0.1)
	elseif move == "swing" then
		return CFrame.new(0, 13, 0) * CFrame.Angles(0, 0, math.sin(s * 0.95) * 0.2) * CFrame.new(0, -13, 0)
	end
	return CFrame.new(0, math.sin(s * 1.1) * 0.2, 0) * rock
end

local function pose(p: any, t: number, dt: number, parts: { BasePart }, cfs: { CFrame })
	-- springy squash
	local rest = if p.standing then p.soft * 0.28 else 0
	p.speed += ((rest - p.squash) * 230 - p.speed * (13 - p.soft * 14)) * dt
	p.squash = math.clamp(p.squash + p.speed * dt, -0.22, 0.6)
	local squashing = math.abs(p.squash) > 0.003 or math.abs(p.speed) > 0.02

	local cf = p.base * motion(p, t)
	local now = os.clock()
	if p.falling then
		local f = now - p.falling
		if f < 0 then
			cf *= CFrame.new(rand(-0.08, 0.08), 0, rand(-0.08, 0.08)) * CFrame.Angles(0, 0, rand(-0.02, 0.02))
		elseif f < 1.3 then
			cf = CFrame.new(0, -45 * f * f, 0) * cf * CFrame.Angles(f * 0.5, 0, f * 0.7)
		elseif f < 3 then
			cf = CFrame.new(0, -120, 0) * cf
		else
			p.falling = nil
			p.speed = -3
		end
	end
	p.prev, p.cf = p.cf, cf

	local sy, sx = 1 - p.squash, 1 + p.squash * 0.42
	local depth = p.depth
	local drop = depth * (sy - 1)
	for _, s in p.solids do
		table.insert(parts, s.part)
		table.insert(cfs, cf * (s.rel + Vector3.new(0, drop, 0)))
	end
	if squashing then
		local sx2, sy2 = sx * sx, sy * sy
		for _, e in p.parts do
			local pos = e.pos
			table.insert(parts, e.part)
			table.insert(cfs, cf * (e.rot + Vector3.new(pos.X * sx, (pos.Y + depth) * sy - depth, pos.Z * sx)))
			if not e.ball then
				local z = e.size
				e.part.Size = Vector3.new(
					z.X * math.sqrt(sx2 * (1 - e.xy) + sy2 * e.xy),
					z.Y * math.sqrt(sx2 * (1 - e.yy) + sy2 * e.yy),
					z.Z * math.sqrt(sx2 * (1 - e.zy) + sy2 * e.zy)
				)
			end
		end
		p.resized = true
	else
		for _, e in p.parts do
			table.insert(parts, e.part)
			table.insert(cfs, cf * e.rel)
			if p.resized then
				e.part.Size = e.size
			end
		end
		p.resized = false
	end
	if p.pieces then
		local lift = cf * CFrame.new(0, drop, 0)
		for _, piece in p.pieces do
			if piece.state < 2 then
				local at = lift * CFrame.new(piece.center) * piece.tilt
				for j, w in piece.parts do
					table.insert(parts, w)
					table.insert(cfs, at * piece.rels[j])
				end
				piece.at0 = at
			end
		end
	end
	-- candle flames flicker
	for i, e in p.flames do
		local k = 1 + math.sin(t * 11 + i * 2) * 0.09 + math.sin(t * 17 + i) * 0.06
		e.part.Size = Vector3.new(e.size.X * (2 - k), e.size.Y * k, e.size.Z * (2 - k))
	end
end

---------------------------------------------------------------- cracking
local crunches, combo, comboAt = 0, 0, 0

local function fracture(p: any)
	p.pieces, p.broken, p.total, p.done = {}, 0, 0, false
	for _, spec in p.wax do
		local spacing = if spec.s == "dome" then 1.75 elseif (spec.w or 9) < 4.5 then 1.15 else 1.45
		for _, raw in Fracture.shatter(spec, spacing, rng) do
			local piece: any = { center = raw.center, state = 0, tilt = CFrame.identity, parts = {}, rels = {}, at0 = p.cf, under = spec.s == "dome" and raw.center.Y < -1.6 }
			for _, tri in raw.tris do
				local s1, c1, s2, c2 = Shapes.triangle(tri[1], tri[2], tri[3], 0.28)
				for _, w in { { s1, c1 }, { s2, c2 } } do
					local wedge = takeWedge()
					wedge.Size = w[1] :: Vector3
					wedge.Color = p.theme.wax
					wedge.Transparency = WAX_T
					table.insert(piece.parts, wedge)
					table.insert(piece.rels, CFrame.new(-raw.center) * (w[2] :: CFrame))
				end
			end
			table.insert(p.pieces, piece)
			p.total += 1
		end
	end
	for _, cap in p.caps do
		cap.Transparency = 1
	end
end

local function loosen(piece: any)
	piece.state = 1
	piece.tilt = CFrame.new(rand(-0.05, 0.05), rand(0.02, 0.1), rand(-0.05, 0.05)) * CFrame.Angles(rand(-0.06, 0.06), rand(-0.05, 0.05), rand(-0.06, 0.06))
end

local function pop(p: any, piece: any, from: Vector3)
	piece.state = 2
	p.broken += 1
	local pos = piece.at0.Position
	local away = Vector3.new(pos.X - from.X, 0, pos.Z - from.Z)
	away = if away.Magnitude > 0.05 then away.Unit else Vector3.zero
	local small = #piece.parts <= 2
	table.insert(bits, { parts = piece.parts, rels = piece.rels, cf = piece.at0, vel = away * rand(2, 6.5) + Vector3.new(rand(-1.5, 1.5), rand(6, if small then 15 else 11), rand(-1.5, 1.5)),
		spin = rng:NextUnitVector() * rand(3, if small then 13 else 8), born = os.clock(), life = rand(0.75, 1.25), base = WAX_T, gravity = 38, keep = false })
	piece.parts = {}
	crackle(0.9)
	if rng:NextNumber() < 0.4 then
		puff(pos, 1, 2, p.theme.wax)
	end
end

local function finish(p: any)
	p.done = true
	local now = os.clock()
	for _, piece in p.pieces do
		if piece.state < 2 and not piece.when then
			piece.when = now + piece.center.Magnitude * 0.05 + rand(0, 0.14)
		end
	end
	-- the coat on the sides drops off as well
	task.delay(0.28, function()
		if not p.pieces then
			return
		end
		for _, c in p.coats do
			c.part.Transparency = 1
			if c.part.Name == "Drip" and rng:NextNumber() < 0.75 then
				local at = c.part.CFrame
				local size = rand(0.7, 1.3)
				local s1, c1, s2, c2 = Shapes.triangle(Vector3.new(-size, 0, 0), Vector3.new(size * 0.8, 0, -size * 0.5), Vector3.new(size * 0.1, 0, size), 0.26)
				local out = at.Position - p.cf.Position
				local chunk: Bit = { parts = {}, rels = {}, cf = at * CFrame.Angles(math.rad(90), rand(0, 6), 0), vel = Vector3.new(out.X, 0, out.Z).Unit * rand(3, 7) + Vector3.new(0, rand(2, 6), 0),
					spin = rng:NextUnitVector() * rand(3, 9), born = os.clock(), life = rand(0.8, 1.3), base = WAX_T, gravity = 38, keep = false }
				for _, w in { { s1, c1 }, { s2, c2 } } do
					local wedge = takeWedge()
					wedge.Size = w[1] :: Vector3
					wedge.Color = p.theme.wax
					wedge.Transparency = WAX_T
					table.insert(chunk.parts, wedge)
					table.insert(chunk.rels, w[2] :: CFrame)
				end
				table.insert(bits, chunk)
			end
		end
		crackle(1)
		puff(p.cf.Position + Vector3.new(0, 0.6, 0), 8, 16, p.theme.accent)
		-- clearing several in a row climbs a little scale
		combo = if os.clock() - comboAt < 7 then math.min(combo + 1, 8) else 1
		comboAt = os.clock()
		sound(Audio.chime, 0.85 * 2 ^ (({ 0, 2, 4, 7, 9, 12, 14, 16 })[combo] / 12), 0.35, 5)
		crunches += 1
		crunchText.Text = "✨ " .. crunches .. (if crunches == 1 then " crunch" else " crunches")
		crunchScale.Scale = 1.2
		TweenService:Create(crunchScale, TweenInfo.new(0.45, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
		remote:FireServer("crunch")
	end)
end

local function step(p: any, foot: Vector3, impact: number)
	local now = os.clock()
	p.touched = now
	if p.healing then
		return
	end
	if not p.pieces then
		fracture(p)
		crackle(1)
	end
	local f = p.cf:PointToObjectSpace(foot)
	local reach = 1.25 + impact * 1.15
	for _, piece in p.pieces do
		if piece.state < 2 and not piece.when then
			local d = Vector2.new(piece.center.X - f.X, piece.center.Z - f.Z).Magnitude + (if piece.under then 5 else 0)
			if d < reach then
				piece.when = now + d * 0.04 + rand(0, 0.09)
			elseif d < reach + 2.1 then
				if piece.state == 0 then
					if rng:NextNumber() < 0.35 + impact then
						loosen(piece)
						crackle(0.35)
					end
				elseif rng:NextNumber() < 0.035 then
					piece.when = now + rand(0, 0.35)
				end
			end
		end
	end
end

local function heal(p: any)
	for _, piece in p.pieces do
		for _, w in piece.parts do
			w.CFrame = PARK
			table.insert(spare, w :: any)
		end
	end
	p.pieces = nil
	p.healing = true
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Sine)
	for _, cap in p.caps do
		TweenService:Create(cap, info, { Transparency = WAX_T }):Play()
	end
	for _, c in p.coats do
		TweenService:Create(c.part, info, { Transparency = c.t }):Play()
	end
	p.speed -= 1.2
	task.delay(0.9, function()
		p.healing = false
	end)
end

---------------------------------------------------------------- checkpoints
local pads: { any } = {}
for _, m in tower:WaitForChild("Checkpoints"):GetChildren() do
	local i = m:GetAttribute("Index") :: number
	pads[i] = { model = m, cf = m:GetAttribute("Pivot") :: CFrame, flag = {}, glow = m:FindFirstChild("Glow") }
	for _, d in m:GetChildren() do
		if d.Name == "Flag" then
			table.insert(pads[i].flag, { part = d, rel = (m:GetAttribute("Pivot") :: CFrame):ToObjectSpace((d :: BasePart).CFrame) })
		end
	end
end
local function themeOfPad(i: number): any
	return Themes[math.min(math.ceil(i / 2), #Themes)]
end
local function paintFlags(upTo: number)
	for i, pad in pads do
		for _, f in pad.flag do
			f.part.Color = if i <= upTo then themeOfPad(i).accent else Color3.fromRGB(214, 210, 222)
			f.part.Material = if i <= upTo then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

local stats = player:WaitForChild("leaderstats")
local stage = stats:WaitForChild("Checkpoint") :: IntValue
paintFlags(stage.Value)

local returning = false
local function goBack(text: string)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if returning or not character or not root then
		return
	end
	returning = true
	curtainText.Text = text
	TweenService:Create(curtain, TweenInfo.new(0.16), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(curtainText, TweenInfo.new(0.16), { TextTransparency = 0 }):Play()
	task.wait(0.2)
	if root.Parent then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(pads[math.clamp(stage.Value, 1, #pads)].cf * CFrame.new(0, 4.5, 0))
		local camera = workspace.CurrentCamera
		if camera then
			camera.CFrame = root.CFrame * CFrame.new(0, 6, 13) * CFrame.Angles(-0.3, 0, 0)
		end
	end
	task.wait(0.25)
	TweenService:Create(curtain, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(curtainText, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
	returning = false
end
local OOPS = { "oopsie! 🍮", "boing! back you go 🐰", "splat! 🍓", "almost! 💗", "wheee! 🎈" }

remote.OnClientEvent:Connect(function(what: string, index: number?)
	if what == "checkpoint" and index then
		paintFlags(index)
		local pad = pads[index]
		local theme = themeOfPad(index)
		confetti(pad.cf.Position + Vector3.new(0, 3, 0), if index == #pads then 90 else 34, 24, nil, false)
		sound(Audio.chime, 1, 0.7, 5)
		pad.cheer = os.clock()
		if index == #pads then
			announce("🎉 You climbed the whole year! 🎉", theme.accent, 5)
		elseif index % 2 == 0 then
			announce("💗 Checkpoint saved! 💗", theme.accent)
		else
			announce(theme.icon .. " " .. theme.name .. " " .. theme.icon, theme.accent, 2.4)
		end
	elseif what == "restart" then
		paintFlags(1)
		task.wait(0.1)
		goBack("once more from the bottom! 🕯️")
	end
end)

---------------------------------------------------------------- weather
local weather: { any } = {}
local weatherKind = ""
local LOOK: { [string]: any } = {
	petals = { colors = { Color3.fromRGB(255, 190, 212), Color3.fromRGB(255, 220, 232) }, size = Vector3.new(0.5, 0.06, 0.34), fall = 2.2, sway = 2, count = 34 },
	leaves = { colors = { Color3.fromRGB(236, 120, 60), Color3.fromRGB(250, 180, 80), Color3.fromRGB(200, 80, 50) }, size = Vector3.new(0.7, 0.06, 0.55), fall = 3, sway = 2.6, count = 30 },
	snow = { colors = { WHITE }, size = Vector3.one * 0.3, fall = 2.6, sway = 1, ball = true, count = 46 },
	confetti = { colors = { Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 130, 170), Color3.fromRGB(130, 200, 255), Color3.fromRGB(190, 160, 255) }, size = Vector3.new(0.35, 0.05, 0.5), fall = 3.4, sway = 1.4, count = 44 },
	sprinkles = { colors = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(255, 226, 140), Color3.fromRGB(170, 220, 240) }, size = Vector3.new(0.5, 0.15, 0.15), fall = 2.6, sway = 0.8, count = 30 },
	bubbles = { colors = { Color3.fromRGB(214, 236, 255), Color3.fromRGB(240, 220, 255) }, size = Vector3.one * 0.8, fall = -2, sway = 1.4, ball = true, glass = true, count = 26 },
	sparkles = { colors = { Color3.fromRGB(255, 236, 190), Color3.fromRGB(255, 210, 226) }, size = Vector3.one * 0.2, fall = 0.5, sway = 1.6, ball = true, neon = true, count = 34 },
	hearts = { emoji = { "💗", "💜", "⭐" }, fall = -1.2, sway = 1.4, count = 16 },
	bats = { emoji = { "🦇", "👻", "🦇" }, fall = 0, sway = 5, count = 14 },
}
local function setWeather(kind: string)
	if kind == weatherKind then
		return
	end
	weatherKind = kind
	for _, w in weather do
		w.part:Destroy()
	end
	table.clear(weather)
	local look = LOOK[kind]
	for i = 1, look.count do
		local p = make("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, CFrame = PARK }, nil)
		if look.emoji then
			p.Transparency = 1
			p.Size = Vector3.one * 0.2
			local board = make("BillboardGui", { Size = UDim2.fromScale(1.5, 1.5), LightInfluence = 0, MaxDistance = 90 }, p)
			make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextScaled = true, Text = look.emoji[i % #look.emoji + 1] }, board)
		else
			p.Shape = if look.ball then Enum.PartType.Ball else Enum.PartType.Block
			p.Size = look.size * rand(0.75, 1.3)
			p.Color = look.colors[i % #look.colors + 1]
			p.Material = if look.neon then Enum.Material.Neon elseif look.glass then Enum.Material.Glass else Enum.Material.SmoothPlastic
			p.Transparency = if look.glass then 0.55 else 0
		end
		p.Parent = loose
		table.insert(weather, { part = p, pos = Vector3.new(rand(-38, 38), rand(-16, 26), rand(-38, 38)), k = rand(0, 6.28), v = rand(0.7, 1.35), fresh = true })
	end
end

---------------------------------------------------------------- mood
local atmosphere = make("Atmosphere", { Density = 0.12, Offset = 0.1, Haze = 1, Glare = 0 }, Lighting)
local tint = make("ColorCorrectionEffect", { Saturation = 0.12, Contrast = 0.04 }, Lighting)
make("BloomEffect", { Intensity = 0.35, Size = 22, Threshold = 1.35 }, Lighting)
Lighting.Brightness = 1.55
Lighting.GlobalShadows = true
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.4

local walls: { { SurfaceGui } } = {}
for level = 1, #Themes do
	walls[level] = {}
	for _, d in tower:WaitForChild("Scenery"):WaitForChild("Level" .. level):GetDescendants() do
		if d:IsA("SurfaceGui") then
			table.insert(walls[level], d)
		end
	end
end
local level = 0
local function setLevel(n: number)
	if n == level then
		return
	end
	level = n
	local theme = Themes[n]
	title.Text = theme.icon .. " " .. theme.name
	local info = TweenInfo.new(1.6, Enum.EasingStyle.Sine)
	TweenService:Create(topStroke, info, { Color = theme.accent }):Play()
	TweenService:Create(fill, info, { BackgroundColor3 = theme.accent }):Play()
	-- step the clock the short way round
	local soft = theme.bottom:Lerp(WHITE, 0.78)
	TweenService:Create(Lighting, info, { ClockTime = theme.clock, Ambient = soft:Lerp(Color3.new(0, 0, 0), 0.27), OutdoorAmbient = soft:Lerp(Color3.new(0, 0, 0), 0.22) }):Play()
	TweenService:Create(atmosphere, info, { Color = theme.top:Lerp(WHITE, 0.75), Decay = theme.bottom:Lerp(WHITE, 0.6) }):Play()
	TweenService:Create(tint, info, { TintColor = theme.tint }):Play()
	setWeather(theme.weather)
	setMusic(theme.music)
	for l, guis in walls do
		for _, g in guis do
			g.Enabled = math.abs(l - n) <= 2
		end
	end
end

---------------------------------------------------------------- the loop
local giants: { any } = {}
for i, m in tower:WaitForChild("Giants"):GetChildren() do
	local pivot = m:GetAttribute("Pivot") :: CFrame
	local g: any = { base = pivot, phase = i * 1.9, parts = {} }
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(g.parts, { part = d, rel = pivot:ToObjectSpace(d.CFrame) })
		end
	end
	table.insert(giants, g)
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
do
	local solids: { Instance } = {}
	for solid in bySolid do
		table.insert(solids, solid)
	end
	for _, pad in pads do
		local s = pad.model:FindFirstChild("Solid")
		if s then
			table.insert(solids, s)
		end
	end
	ray.FilterDescendantsInstances = solids
end

local standing: any = nil
local grounded = false
local airSpeed = 0
local lastStep, lastBounce, frame, lastWall, lastFirework = 0, 0, 0, 0, 0

RunService.PreSimulation:Connect(function(dt: number)
	dt = math.min(dt, 0.05)
	frame += 1
	local now = os.clock()
	local t = workspace:GetServerTimeNow() % 100000
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local focus = if root then root.Position else pads[1].cf.Position
	local parts: { BasePart }, cfs: { CFrame } = {}, {}

	-- platforms: close ones every frame, far ones now and then
	for i, p in list do
		local dy = math.abs(p.base.Y - focus.Y)
		if dy < 60 then
			local near = (p.base.Position - focus).Magnitude < 34
			if near or p.pieces or p.falling or p.resized then
				pose(p, t, dt, parts, cfs)
			elseif (frame + i) % 3 == 0 then
				pose(p, t, dt * 3, parts, cfs)
			end
		end
		if p.pieces then
			local from = if standing == p then focus else p.cf.Position
			for _, piece in p.pieces do
				if piece.when and piece.state < 2 and now >= piece.when then
					pop(p, piece, from)
				end
			end
			if not p.done and p.broken >= p.total * 0.6 then
				finish(p)
			end
			if standing ~= p and now - p.touched > 6 and not p.falling then
				heal(p)
			end
		end
	end

	-- ride along with whatever we are standing on
	if root and humanoid and humanoid.Health > 0 then
		if standing and grounded then
			local moved = standing.cf * standing.prev:PointToObjectSpace(root.Position)
			local delta = moved - root.Position
			if delta.Magnitude > 0.0005 and delta.Magnitude < 2 then
				local a, b = standing.prev.LookVector, standing.cf.LookVector
				local turn = math.atan2(a.Z * b.X - a.X * b.Z, a.X * b.X + a.Z * b.Z)
				root.CFrame = CFrame.new(moved) * CFrame.Angles(0, turn, 0) * root.CFrame.Rotation
			end
		end

		local leg = (if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight) + root.Size.Y / 2
		local hit = workspace:Spherecast(root.Position, 0.8, Vector3.new(0, -(leg - 0.25), 0), ray)
		local on = hit and bySolid[hit.Instance :: BasePart]
		local down = hit ~= nil and root.AssemblyLinearVelocity.Y < 12
		if not down then
			airSpeed = math.max(airSpeed, -root.AssemblyLinearVelocity.Y)
		end
		if standing and (standing ~= on or not down) then
			standing.standing = false
			standing = nil
		end
		if down and on and hit then
			local foot = Vector3.new(root.Position.X, hit.Position.Y, root.Position.Z)
			if not grounded or standing ~= on then
				-- landing
				local impact = math.clamp(airSpeed / 55, 0.25, 1.3)
				standing = on
				on.standing = true
				on.stood = now
				on.speed += impact * on.soft * 15
				landSound(on.sound, impact)
				step(on, foot, impact)
				if on.soft > 0.25 then
					puff(foot, 3, 0, on.theme.accent)
				end
				if on.bounce and airSpeed > 18 and now - lastBounce > 1.6 then
					lastBounce = now
					task.delay(0.1, function()
						if root.Parent then
							local v = root.AssemblyLinearVelocity
							root.AssemblyLinearVelocity = Vector3.new(v.X, 54, v.Z)
							humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
							on.speed -= 4
						end
					end)
				end
			elseif now - lastStep > 0.07 then
				lastStep = now
				local walking = humanoid.MoveDirection.Magnitude > 0.1
				step(on, foot, if walking then 0.12 else 0)
				if walking and frame % 14 == 0 then
					on.speed += on.soft * 1.6
				end
				if on.crumble and not on.falling and now - on.stood > 2.6 then
					on.falling = now + 0.9
					crackle(1)
				end
			end
		end
		if down then
			airSpeed = 0
		end
		grounded = down

		-- fell off? float back to the last checkpoint
		local home = pads[math.clamp(stage.Value, 1, #pads)].cf.Position.Y
		if not returning and (root.Position.Y < home - 24 or root.Position.Y < -2.5) then
			task.spawn(goBack, OOPS[rng:NextInteger(1, #OOPS)])
		end

		-- which level is this?
		local n = 1
		for l = 1, #Themes do
			if root.Position.Y > pads[l * 2 - 1].cf.Y - 4 then
				n = l
			end
		end
		setLevel(n)
		local bottomY, topY = pads[1].cf.Y, pads[#pads].cf.Y
		fill.Size = UDim2.fromScale(math.clamp((root.Position.Y - bottomY) / (topY - bottomY), 0.02, 1), 1)
	end

	-- giants in the middle turn slowly
	for _, g in giants do
		if math.abs(g.base.Y - focus.Y) < 50 then
			local cf = g.base * CFrame.new(0, 0, math.sin(t * 0.7 + g.phase) * 1.2)
			cf = CFrame.new(cf.Position) * CFrame.Angles(0, t * 0.35 + g.phase, math.sin(t * 0.9 + g.phase) * 0.12) * g.base.Rotation
			for _, e in g.parts do
				table.insert(parts, e.part)
				table.insert(cfs, cf * e.rel)
			end
		end
	end

	-- flags wave, and spin when you reach them
	for i, pad in pads do
		if math.abs(pad.cf.Y - focus.Y) < 40 then
			local cheer = if pad.cheer then math.max(0, 1 - (now - pad.cheer) / 1.4) else 0
			for _, f in pad.flag do
				local hinge = CFrame.new(f.rel.Position + Vector3.new(1.3, 0, 0))
				local wave = CFrame.Angles(0, math.sin(t * 2.6 + i) * 0.35 + cheer * cheer * 18, 0)
				table.insert(parts, f.part)
				table.insert(cfs, pad.cf * hinge * wave * hinge:Inverse() * f.rel)
			end
		end
	end

	-- weather drifts around you
	local look = LOOK[weatherKind]
	if look then
		for _, w in weather do
			local pos = w.pos + Vector3.new(0, -look.fall * w.v * dt, 0)
			-- wrap around the player so it never runs out
			pos = Vector3.new((pos.X - focus.X + 38) % 76 - 38 + focus.X, (pos.Y - focus.Y + 16) % 42 - 16 + focus.Y, (pos.Z - focus.Z + 38) % 76 - 38 + focus.Z)
			w.pos = pos
			local s = t * w.v + w.k
			table.insert(parts, w.part)
			table.insert(cfs, CFrame.new(pos + Vector3.new(math.sin(s) * look.sway, if look.sway > 4 then math.sin(s * 2.3) * 2 else 0, math.cos(s * 0.8) * look.sway)) * CFrame.Angles(s * 1.3, s, s * 0.7))
		end
	end
	if weatherKind == "confetti" and now - lastFirework > 1.5 then
		lastFirework = now
		local a = rand(0, 6.28)
		local at = Vector3.new(math.cos(a) * 52, focus.Y + rand(4, 26), math.sin(a) * 52)
		local hue = rand(0, 1)
		confetti(at, 26, 17, { Color3.fromHSV(hue, 0.5, 1), Color3.fromHSV((hue + 0.12) % 1, 0.35, 1), WHITE }, true)
	end

	updateBits(dt, parts, cfs)
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)

	-- wallpaper sways and fairy lights twinkle
	if now - lastWall > 0.1 and level > 0 then
		lastWall = now
		for i, g in walls[level] do
			local pattern = g:FindFirstChild("Pattern") :: Frame?
			if pattern then
				pattern.Position = UDim2.fromOffset(math.sin(t * 0.6 + i) * 9, math.cos(t * 0.8 + i) * 7)
			end
		end
	end
end)

-- fairy lights
task.spawn(function()
	local on = false
	while true do
		on = not on
		for l = math.max(1, level - 1), math.min(#Themes, level + 1) do
			local f = tower.Scenery:FindFirstChild("Level" .. l)
			if f then
				local i = 0
				for _, d in f:GetChildren() do
					if d.Name == "Light" then
						i += 1;
						(d :: BasePart).Color = if (i % 2 == 0) == on then Themes[l].accent else Color3.fromRGB(255, 246, 214)
					end
				end
			end
		end
		task.wait(0.8)
	end
end)

-- lift the curtain once the player has landed
task.spawn(function()
	local character = player.Character or player.CharacterAdded:Wait()
	character:WaitForChild("HumanoidRootPart", 10)
	task.wait(0.8)
	TweenService:Create(curtain, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(curtainText, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
	logo:Destroy()
	task.wait(0.6)
	announce("step on the wax to crack it! 💗", Color3.fromRGB(255, 120, 160), 3)
end)
