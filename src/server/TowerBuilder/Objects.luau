--!nonstrict
-- Every climbable object. y = 0 is the surface you stand on.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shapes = require(ReplicatedStorage.Wax.Shapes)

local Objects = {}
local M = Enum.Material
local FLAT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders stand up

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local INK, WHITE, BLUSH = rgb(70, 48, 58), rgb(255, 252, 248), rgb(255, 150, 170)

---------------------------------------------------------------- shaped prisms
-- Shaped slabs are merged into one smooth part; if that ever fails, the raw wedges are used.
local templates: { [string]: any } = {}
local function template(name: string)
	if templates[name] then
		return templates[name]
	end
	local pts = Shapes.outlines[name]
	local parts: { BasePart } = {}
	for i, p in pts do
		local q = pts[i % #pts + 1]
		local s1, c1, s2, c2 = Shapes.triangle(Vector3.zero, Vector3.new(p.X, 0, p.Y), Vector3.new(q.X, 0, q.Y), 1)
		for _, sc in { { s1, c1 }, { s2, c2 } } do
			local w = Instance.new("WedgePart")
			w.Anchored = true
			w.Size = sc[1] :: Vector3
			w.CFrame = sc[2] :: CFrame
			table.insert(parts, w)
		end
	end
	local entry: any = { parts = parts }
	local ok, union = pcall(function()
		local hub = Instance.new("Part")
		hub.Anchored = true
		hub.Size = Vector3.new(0.6, 1, 0.6)
		hub.CFrame = CFrame.new()
		hub.Parent = workspace
		for _, p in parts do
			p.Parent = workspace
		end
		local u = (hub :: any):UnionAsync(parts, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise)
		hub:Destroy()
		return u
	end)
	for _, p in parts do
		p.Parent = nil
	end
	if ok and union then
		union.UsePartColor = true
		entry.union = union
	end
	templates[name] = entry
	return entry
end

---------------------------------------------------------------- builder
local Builder = {}
Builder.__index = Builder

function Objects.new(model: Model, pivot: CFrame, theme: any, scale: number, rng: Random)
	return setmetatable({
		model = model, pivot = pivot, theme = theme, k = scale, rng = rng,
		wax = {}, waxed = scale == 1, depth = 1.6,
	}, Builder)
end

function Builder:_finish(p: BasePart, color: Color3, o: any)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Color = color
	p.Material = M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if o then
		for key, v in o do
			if key ~= "rot" then
				(p :: any)[key] = v
			end
		end
	end
	p.Parent = self.model
	return p
end

function Builder:_at(x: number, y: number, z: number, o: any): CFrame
	local cf = self.pivot * CFrame.new(x * self.k, y * self.k, z * self.k)
	return if o and o.rot then cf * o.rot else cf
end

function Builder:box(x, y, z, sx, sy, sz, color, o)
	local p = Instance.new("Part")
	p.Size = Vector3.new(sx, sy, sz) * self.k
	p.CFrame = self:_at(x, y, z, o)
	return self:_finish(p, color, o)
end

function Builder:disc(x, y, z, h, d, color, o)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(h, d, d) * self.k
	p.CFrame = self:_at(x, y, z, o) * FLAT
	return self:_finish(p, color, o)
end

function Builder:ball(x, y, z, d, color, o)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * d * self.k
	p.CFrame = self:_at(x, y, z, o)
	return self:_finish(p, color, o)
end

-- stretched ball
function Builder:egg(x, y, z, sx, sy, sz, color, o)
	local p = Instance.new("Part")
	p.Size = Vector3.new(sx, sy, sz) * self.k
	p.CFrame = self:_at(x, y, z, o)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return self:_finish(p, color, o)
end

-- cylinder lying on its side, pointing along the climb
function Builder:roll(x, y, z, length, d, color, o)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(length, d, d) * self.k
	p.CFrame = self:_at(x, y, z, o) * CFrame.Angles(0, math.rad(90), 0)
	return self:_finish(p, color, o)
end

-- shaped slab: name is an outline from Shapes, s scales it
function Builder:poly(name: string, x, y, z, h, s, color, o)
	local t = template(name)
	local k = self.k
	local base = self:_at(x, y, z, o)
	if t.union then
		local u = t.union:Clone()
		u.Size = t.union.Size * Vector3.new(s * k, h * k, s * k)
		local off = t.union.CFrame.Position
		u.CFrame = base * CFrame.new(off.X * s * k, 0, off.Z * s * k)
		return self:_finish(u, color, o)
	end
	local last
	for _, w in t.parts do
		local c = w:Clone()
		c.Size = Vector3.new(h * k, w.Size.Y * s * k, w.Size.Z * s * k)
		c.CFrame = base * (w.CFrame.Rotation + Vector3.new(w.CFrame.X * s * k, 0, w.CFrame.Z * s * k))
		last = self:_finish(c, color, o)
	end
	return last
end

function Builder:_solid(spec: any)
	local p = Instance.new("Part")
	p.Name = "Solid"
	p.Anchored = true
	p.Transparency = 1
	p.CastShadow = false
	local x, y, z = spec.x, spec.y, spec.z
	local lift = 0.12
	if spec.s == "box" then
		p.Size = Vector3.new(spec.w, spec.h, spec.l)
		p.CFrame = self.pivot * CFrame.new(x, y - spec.h / 2 + lift, z)
	else
		p.Shape = Enum.PartType.Cylinder
		local d = spec.w
		local h = spec.h
		if spec.s == "dome" then
			d, h, lift = spec.w * 0.8, spec.h * 0.5, -0.3
		elseif spec.s == "poly" then
			d = spec.solid
		end
		p.Size = Vector3.new(h, d, d)
		p.CFrame = self.pivot * CFrame.new(x, y - h / 2 + lift, z) * FLAT
	end
	p.Parent = self.model
end

-- The main part of an object: coloured core, something to stand on, and its wax coat.
function Builder:body(spec: any)
	spec.x, spec.y, spec.z = spec.x or 0, spec.y or 0, spec.z or 0
	spec.h = spec.h or 1.6
	local x, y, z, h = spec.x, spec.y, spec.z, spec.h
	local color, o = spec.color, spec.o
	self.depth = math.max(self.depth, h - y)
	if spec.s == "box" then
		self:box(x, y - h / 2, z, spec.w, h, spec.l, color, o)
	elseif spec.s == "disc" then
		self:disc(x, y - h / 2, z, h, spec.w, color, o)
	elseif spec.s == "dome" then
		spec.l = spec.l or spec.w
		self:egg(x, y - h / 2, z, spec.w, h, spec.l, color, o)
	else
		spec.k = spec.k or 1
		spec.solid = spec.solid or 7.2
		self:poly(spec.n, x, y - h / 2, z, h, spec.k, color, o)
	end
	if not self.waxed then
		return
	end
	self:_solid(spec)

	local wax = self.theme.wax
	local coat = { Transparency = 0.24, Reflectance = 0.03, CastShadow = false, Name = "Cap" }
	local skirt = { Transparency = 0.34, CastShadow = false, Name = "Skirt" }
	if spec.s == "box" then
		self:box(x, y + 0.16, z, spec.w + 0.3, 0.3, spec.l + 0.3, wax, coat)
		self:box(x, y - h / 2 - 0.02, z, spec.w + 0.3, h, spec.l + 0.3, wax, skirt)
	elseif spec.s == "disc" then
		self:disc(x, y + 0.16, z, 0.3, spec.w + 0.3, wax, coat)
		self:disc(x, y - h / 2 - 0.02, z, h, spec.w + 0.3, wax, skirt)
	elseif spec.s == "dome" then
		self:egg(x, y - h / 2, z, spec.w + 0.4, h + 0.4, spec.l + 0.4, wax, coat)
	else
		self:poly(spec.n, x, y + 0.16, z, 0.3, spec.k * 1.04, wax, coat)
		self:poly(spec.n, x, y - h / 2 - 0.02, z, h, spec.k * 1.04, wax, skirt)
	end

	-- little candle drips running down the sides
	if spec.s ~= "dome" then
		local pts
		if spec.s == "box" then
			pts = {}
			for _, e in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
				for i = -1, 1 do
					local along = i * 0.3 + self.rng:NextNumber(-0.09, 0.09)
					table.insert(pts, Vector2.new(
						if e[1] ~= 0 then e[1] * spec.w / 2 else along * spec.w,
						if e[2] ~= 0 then e[2] * spec.l / 2 else along * spec.l
					))
				end
			end
		else
			local outline = if spec.s == "disc" then Shapes.circle(spec.w, 11) else Shapes.outlines[spec.n]
			pts = {}
			local every = if spec.s == "disc" then 1 else math.max(1, math.floor(#outline / 11))
			for i = 1, #outline, every do
				table.insert(pts, outline[i] * (spec.k or 1))
			end
		end
		for _, p in pts do
			local len = self.rng:NextNumber(0.6, math.min(1.7, h + 0.3))
			local out = if p.Magnitude > 0.1 then p.Unit * 0.12 else Vector2.zero
			self:egg(x + p.X + out.X, y - len / 2 + 0.25, z + p.Y + out.Y, 0.62, len, 0.62, wax, { Name = "Drip", CastShadow = false, Transparency = 0.12 })
		end
	end
	table.insert(self.wax, {
		s = spec.s, n = spec.n, k = if spec.s == "poly" then spec.k * 1.04 else nil,
		x = x, y = y, z = z, h = h,
		w = if spec.w then spec.w + 0.3 else nil,
		l = if spec.l then spec.l + 0.3 else nil,
	})
end

function Builder:save()
	self.model:SetAttribute("Wax", HttpService:JSONEncode(self.wax))
	self.model:SetAttribute("Depth", self.depth)
end

-- flat decorations pressed into the top
function Builder:dot(x, z, d, color, y, o)
	return self:disc(x, (y or 0) + 0.02, z, 0.14, d, color, o)
end
function Builder:strip(x, z, w, l, color, deg, y, o)
	o = o or {}
	o.rot = CFrame.Angles(0, math.rad(deg or 0), 0)
	return self:box(x, (y or 0) + 0.02, z, w, 0.12, l, color, o)
end

-- sleepy-cute face. mood: "happy" | "sleepy" | "wow"
function Builder:face(x, z, s, mood, eyes, y)
	y = y or 0
	local ink = eyes or INK
	for _, side in { -1, 1 } do
		local ex = x + side * 1.05 * s
		if mood == "smile" then
			-- eyes drawn elsewhere
		elseif mood == "sleepy" then
			self:strip(ex - 0.2 * s, z, 0.42 * s, 0.17 * s, ink, side * 0 - 24, y + 0.02)
			self:strip(ex + 0.2 * s, z, 0.42 * s, 0.17 * s, ink, 24, y + 0.02)
		else
			self:disc(ex, y + 0.05, z, 0.14, 0.72 * s, ink)
			self:disc(ex + 0.13 * s, y + 0.08, z - 0.15 * s, 0.14, 0.26 * s, WHITE)
		end
		self:egg(x + side * 1.8 * s, y + 0.04, z + 0.55 * s, 0.75 * s, 0.14, 0.45 * s, BLUSH)
	end
	if mood == "wow" then
		self:disc(x, y + 0.05, z + 0.65 * s, 0.14, 0.42 * s, rgb(200, 80, 100))
	else
		self:strip(x - 0.16 * s, z + 0.5 * s, 0.38 * s, 0.15 * s, ink, -32, y + 0.02)
		self:strip(x + 0.16 * s, z + 0.5 * s, 0.38 * s, 0.15 * s, ink, 32, y + 0.02)
	end
end

function Builder:sprinkles(count, radius, y)
	for i = 1, count do
		local a = i / count * math.pi * 2 + self.rng:NextNumber(-0.2, 0.2)
		local r = radius * self.rng:NextNumber(0.55, 1)
		self:strip(math.cos(a) * r, math.sin(a) * r, 0.62, 0.2, Color3.fromHSV(self.rng:NextNumber(), 0.45, 1), self.rng:NextNumber(0, 180), y)
	end
end

---------------------------------------------------------------- the objects
-- opts: soft (0-1 squishiness), move, sound, crumble, bounce
local List: { [string]: { make: (any) -> (), soft: number?, move: string?, sound: string?, crumble: boolean?, bounce: boolean? } } = {}
Objects.List = List

-- 1. candles
List.heart = { soft = 0.12, make = function(b)
	b:body({ s = "poly", n = "heart", color = rgb(255, 118, 150), solid = 6.6 })
	b:face(0, -0.7, 1)
end }
List.candles = { soft = 0.1, move = "bob", make = function(b)
	for i, p in { { -2.1, 1.6, 0 }, { 2.1, 1.6, 0 }, { 0, -1.9, 0 } } do
		local c = ({ rgb(255, 176, 196), rgb(214, 190, 255), rgb(255, 214, 150) })[i]
		b:body({ s = "disc", x = p[1], z = p[2], w = 3.7, h = 3 + i * 0.5, color = c })
		b:box(p[1], 0.65, p[2] - 0.9, 0.14, 0.9, 0.14, INK)
		b:egg(p[1], 1.45, p[2] - 0.9, 0.55, 0.95, 0.55, rgb(255, 190, 70), { Material = M.Neon, Name = "Flame" })
	end
end }
List.seal = { soft = 0.08, make = function(b)
	b:body({ s = "poly", n = "seal", color = rgb(190, 50, 84), solid = 7.4 })
	b:disc(0, 0, 0, 0.16, 5.2, rgb(160, 34, 68))
	b:poly("heart", 0, 0.04, 0, 0.18, 0.42, rgb(226, 90, 120))
end }
List.crayons = { soft = 0.06, move = "sway", make = function(b)
	b:body({ s = "box", w = 7.5, l = 7, h = 1.2, color = rgb(255, 235, 225) })
	for i = -2, 2 do
		local c = Color3.fromHSV((i + 2) / 5.5, 0.42, 1)
		b:strip(i * 1.5, 0, 1.4, 7, c)
		b:strip(i * 1.5, 1.8, 1.42, 0.35, INK, 0, 0.02)
		b:strip(i * 1.5, -1.8, 1.42, 0.35, INK, 0, 0.02)
		b:egg(i * 1.5, -0.5, -3.7, 1.1, 1.1, 1.7, c)
	end
end }
List.starCandle = { soft = 0.1, move = "spin", make = function(b)
	b:body({ s = "poly", n = "star", color = rgb(255, 214, 110), solid = 6.4 })
	b:face(0, 0, 0.95, "sleepy")
end }
List.tealight = { soft = 0.1, make = function(b)
	b:body({ s = "disc", w = 7, h = 1.4, color = rgb(255, 205, 216) })
	b:disc(0, -1, 0, 1.4, 7.7, rgb(214, 214, 226), { Reflectance = 0.2 })
	b:box(0, 0.6, -2.4, 0.16, 1, 0.16, INK)
	b:egg(0, 1.5, -2.4, 0.7, 1.2, 0.7, rgb(255, 180, 60), { Material = M.Neon, Name = "Flame" })
	b:face(0, 0.3, 1.1, "happy")
end }

-- 2. breakfast
List.butter = { soft = 0.24, sound = "butter", make = function(b)
	b:body({ s = "box", w = 5.4, l = 8.4, h = 2, color = rgb(255, 224, 110) })
	b:face(0, -1.6, 1, "sleepy")
	for i = 1, 3 do
		b:strip(0, 0.6 + i * 0.9, 4.4, 0.12, rgb(240, 196, 70))
	end
end }
List.pancakes = { soft = 0.26, sound = "butter", make = function(b)
	b:body({ s = "disc", w = 7, h = 0.8, color = rgb(238, 184, 104) })
	b:disc(0.25, -1, 0.1, 0.9, 7.5, rgb(214, 150, 80))
	b:disc(-0.2, -1.8, 0, 0.9, 7.8, rgb(228, 168, 92))
	b.depth = 2.3
	b:poly("egg", 0, 0.02, 0, 0.12, 0.72, rgb(196, 110, 40))
	b:box(0, 0.5, -1.4, 1.9, 0.6, 1.9, rgb(255, 236, 140))
	b:face(0, 1, 0.85, "happy", nil, 0.06)
end }
List.toast = { soft = 0.16, sound = "crack", make = function(b)
	b:body({ s = "poly", n = "toast", color = rgb(196, 128, 66), solid = 7 })
	b:poly("toast", 0, 0.02, 0, 0.12, 0.86, rgb(255, 226, 170))
	b:face(0, -0.2, 1.05, "happy", nil, 0.05)
end }
List.friedEgg = { soft = 0.24, sound = "butter", move = "sway", make = function(b)
	b:body({ s = "poly", n = "egg", h = 1.2, color = rgb(255, 253, 246), solid = 7.4 })
	b:disc(0, 0.04, 0, 0.2, 4.2, rgb(255, 196, 60))
	b:face(0, -0.1, 0.85, "sleepy", nil, 0.1)
end }
List.waffle = { soft = 0.12, sound = "crack", move = "spin", make = function(b)
	b:body({ s = "disc", w = 7.6, h = 1.4, color = rgb(222, 158, 82) })
	for i = -1, 1 do
		b:strip(i * 1.9, 0, 0.35, 6.9 - math.abs(i) * 1.1, rgb(190, 122, 54))
		b:strip(0, i * 1.9, 6.9 - math.abs(i) * 1.1, 0.35, rgb(190, 122, 54))
	end
	b:ball(1.9, 0.5, -2, 1.2, rgb(235, 60, 90))
	b:egg(-0.9, 0.3, -0.9, 1.7, 0.8, 1.7, WHITE)
end }

-- 3. spring
List.flower = { soft = 0.15, move = "spin", make = function(b)
	b:body({ s = "poly", n = "flower", color = rgb(255, 170, 200), solid = 7.4 })
	b:disc(0, 0.03, 0, 0.18, 4, rgb(255, 222, 110))
	b:face(0, -0.1, 0.8, "happy", nil, 0.08)
end }
List.ladybug = { soft = 0.12, make = function(b)
	b:body({ s = "disc", w = 7, h = 2, color = rgb(240, 74, 82) })
	b:egg(0, -0.7, -3.5, 4, 2.2, 2.6, INK)
	b:strip(0, 0.3, 0.25, 6.3, INK)
	for _, p in { { -1.8, -1.2, 1.3 }, { 1.8, -1.2, 1.3 }, { -1.9, 1.4, 1.5 }, { 1.9, 1.4, 1.5 } } do
		b:dot(p[1], p[2], p[3], INK)
	end
	for _, side in { -1, 1 } do
		b:ball(side * 0.9, 0.2, -4.1, 0.75, WHITE)
		b:ball(side * 0.9, 0.35, -4.35, 0.4, INK)
		b:ball(side * 1.1, 1.2, -4.6, 0.4, INK)
	end
end }
List.bunny = { soft = 0.28, sound = "squish", make = function(b)
	b:body({ s = "poly", n = "bunny", color = rgb(255, 250, 250), solid = 6.8 })
	for _, side in { -1, 1 } do
		b:egg(side * 1.7, 0.03, -3.7, 0.9, 0.14, 2.2, rgb(255, 186, 206))
	end
	b:face(0, 0.7, 1.05, "happy")
end }
List.butterfly = { soft = 0.12, move = "sway", make = function(b)
	b:body({ s = "poly", n = "butterfly", h = 1.3, color = rgb(170, 190, 255), solid = 7 })
	for _, side in { -1, 1 } do
		b:dot(side * 2.4, -1.8, 2.2, rgb(214, 180, 255))
		b:dot(side * 2.4, -1.8, 1.1, rgb(255, 214, 236), 0.03)
		b:dot(side * 2, 2, 1.6, rgb(255, 200, 226))
	end
	b:egg(0, 0.05, 0.1, 1, 0.3, 5, INK)
end }
List.umbrella = { soft = 0.1, move = "bob", make = function(b)
	b:body({ s = "disc", w = 7.6, h = 1, color = rgb(255, 246, 236) })
	for i = 0, 3 do
		local a = i * 45
		b:strip(0, 0, 1.5, 7.3, Color3.fromHSV(i / 4.5 + 0.05, 0.36, 1), a + 22, i * 0.012)
	end
	b:dot(0, 0, 1.4, rgb(255, 130, 160), 0.06)
	b:roll(0, -2.6, 0, 3.6, 0.35, rgb(196, 140, 100), { rot = CFrame.Angles(math.rad(90), 0, 0) })
end }
List.lilypad = { soft = 0.2, sound = "squish", move = "bob", make = function(b)
	b:body({ s = "disc", w = 7.6, h = 0.9, color = rgb(130, 200, 130) })
	for i = 0, 5 do
		b:strip(0, 0, 0.14, 6.6, rgb(104, 176, 108), i * 30)
	end
	b:poly("flower", 1.9, 0.35, -2, 0.4, 0.36, rgb(255, 176, 206))
	b:ball(1.9, 0.6, -2, 0.7, rgb(255, 224, 120))
	b:face(-0.6, 0.9, 0.9, "sleepy", nil, 0.03)
end }

-- 4. squishy friends
local function animal(shape: string, color: Color3, mood: string, extra: ((any) -> ())?, eyes: Color3?)
	return { soft = 0.34, sound = "squish", make = function(b: any)
		b:body({ s = "poly", n = shape, h = 2, color = color, solid = 7.4 })
		if extra then
			extra(b)
		end
		b:face(0, 0, 1.15, mood, eyes, 0.02)
	end }
end
List.cat = animal("cat", rgb(255, 214, 170), "happy", function(b)
	for _, side in { -1, 1 } do
		b:egg(side * 2.55, 0.02, -2.7, 1.1, 0.14, 1.2, rgb(255, 170, 180))
		b:strip(side * 2.9, 1.1, 1.3, 0.12, INK, side * 8)
		b:strip(side * 2.9, 1.6, 1.3, 0.12, INK, side * -8)
	end
	for i = -1, 1 do
		b:strip(i * 0.7, -2.4, 0.35, 1.3, rgb(236, 168, 110))
	end
end)
List.bear = animal("bear", rgb(214, 164, 124), "sleepy", function(b)
	for _, side in { -1, 1 } do
		b:dot(side * 2.9, -2.7, 1.5, rgb(255, 206, 186))
	end
	b:egg(0, 0.02, 0.75, 2.4, 0.14, 1.9, rgb(255, 232, 208))
end)
List.bear.move = "tilt"
List.panda = animal("bear", rgb(255, 255, 255), "happy", function(b)
	for _, side in { -1, 1 } do
		b:dot(side * 2.9, -2.7, 2.3, rgb(66, 60, 72))
		b:egg(side * 1.2, 0.02, 0, 1.5, 0.14, 1.7, rgb(66, 60, 72))
	end
end, rgb(20, 16, 24))
List.frog = animal("frog", rgb(158, 220, 140), "smile", function(b)
	for _, side in { -1, 1 } do
		b:dot(side * 2, -2.7, 1.8, WHITE)
		b:dot(side * 2, -2.6, 1.05, INK, 0.03)
	end
	b:egg(0, 0.01, 2.3, 3.8, 0.13, 1.8, rgb(206, 244, 180))
	for _, side in { -1, 1 } do
		b:dot(side * 2 + 0.2, -2.8, 0.4, WHITE, 0.06)
	end
end)
List.frog.bounce = true
List.piggy = { soft = 0.34, sound = "squish", move = "bob", make = function(b)
	b:body({ s = "disc", w = 7.4, h = 2.2, color = rgb(255, 190, 206) })
	for _, side in { -1, 1 } do
		b:egg(side * 2.5, 0, -3, 1.7, 1.3, 1.5, rgb(255, 160, 184))
	end
	b:face(0, -0.4, 1.15, "happy")
	b:egg(0, 0.06, 0.8, 2.1, 0.2, 1.4, rgb(255, 150, 176))
	b:dot(-0.42, 0.8, 0.4, rgb(214, 100, 130), 0.1)
	b:dot(0.42, 0.8, 0.4, rgb(214, 100, 130), 0.1)
end }
List.chick = { soft = 0.34, sound = "squish", bounce = true, make = function(b)
	b:body({ s = "disc", w = 7.2, h = 2.2, color = rgb(255, 230, 120) })
	b:face(0, -0.3, 1.15, "wow")
	b:egg(0, 0.08, 0.65, 1.2, 0.3, 0.8, rgb(255, 160, 70))
	for _, side in { -1, 1 } do
		b:egg(side * 3.7, -0.8, 0.6, 1, 1.4, 2.4, rgb(255, 212, 84))
	end
	for i = -1, 1 do
		b:egg(i * 0.5, 0.2, -3.5, 0.5, 1.1, 1, rgb(255, 212, 84))
	end
end }
List.cloud = { soft = 0.36, sound = "squish", move = "sway", make = function(b)
	b:body({ s = "poly", n = "cloud", h = 2, color = rgb(226, 238, 255), solid = 7 })
	b:face(0, 0.1, 1.15, "sleepy")
end }

-- 5. summer
List.watermelon = { soft = 0.1, make = function(b)
	b:body({ s = "disc", w = 7.6, h = 1.7, color = rgb(84, 176, 100) })
	b:disc(0, 0, 0, 0.13, 7, rgb(232, 250, 214))
	b:disc(0, 0.02, 0, 0.14, 6.4, rgb(255, 104, 116))
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2
		b:egg(math.cos(a) * 2.5, 0.09, math.sin(a) * 2.5, 0.3, 0.12, 0.5, INK, { rot = CFrame.Angles(0, -a + math.rad(90), 0) })
	end
	b:face(0, -0.2, 0.85, "happy", nil, 0.06)
end }
List.popsicle = { soft = 0.1, move = "tilt", make = function(b)
	b:body({ s = "poly", n = "popsicle", h = 1.5, color = rgb(255, 150, 176), solid = 6.2 })
	b:strip(0, 1.4, 5, 1.1, rgb(255, 214, 130))
	b:strip(0, 2.6, 5, 1.2, rgb(150, 220, 235))
	b:box(0, -0.75, 5.1, 1.3, 0.5, 2.6, rgb(236, 200, 150))
	b:face(0, -1.6, 1, "happy")
end }
List.beachBall = { soft = 0.22, sound = "squish", move = "bob", bounce = true, make = function(b)
	b:body({ s = "dome", w = 8, h = 5, color = WHITE })
	for i, c in { rgb(255, 110, 120), rgb(255, 214, 100), rgb(110, 196, 240) } do
		b:egg(0, -2.5, 0, 8.12, 5.06, 2.7, c, { rot = CFrame.Angles(0, math.rad(i * 60), 0) })
	end
	b:disc(0, 0, 0, 0.14, 2.4, WHITE)
	b:face(0, 0, 0.42, "happy", nil, 0.04)
end }
List.orange = { soft = 0.12, move = "spin", make = function(b)
	b:body({ s = "disc", w = 7.4, h = 1.4, color = rgb(255, 156, 60) })
	b:disc(0, 0, 0, 0.13, 6.7, rgb(255, 240, 210))
	for i = 0, 7 do
		local a = i * math.pi / 4
		b:egg(math.cos(a) * 1.75, 0.04, math.sin(a) * 1.75, 2.7, 0.16, 1.35, rgb(255, 186, 90), { rot = CFrame.Angles(0, -a, 0) })
	end
end }
List.shell = { soft = 0.08, make = function(b)
	b:body({ s = "poly", n = "shell", color = rgb(255, 200, 190), solid = 7 })
	for i = -2, 2 do
		b:strip(i * 0.95, -0.6, 0.18, 5.2 - math.abs(i) * 0.5, rgb(255, 160, 156), i * -20)
	end
	b:ball(0, 0.35, 1.9, 1.4, WHITE, { Reflectance = 0.15 })
end }
List.floatie = { soft = 0.26, sound = "squish", move = "orbit", make = function(b)
	b:body({ s = "disc", w = 7.8, h = 1.7, color = rgb(255, 170, 200) })
	b:disc(0, 0.01, 0, 0.13, 3, rgb(120, 206, 236))
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		b:egg(math.cos(a) * 2.7, 0.03, math.sin(a) * 2.7, 2.2, 0.15, 1.4, WHITE, { rot = CFrame.Angles(0, -a, 0) })
	end
	b:face(0, 0, 0.55, "happy", nil, 0.06)
end }

-- 6. fabrics
List.leather = { soft = 0.24, sound = "leather", make = function(b)
	b:body({ s = "box", w = 7.4, l = 7.4, h = 2, color = rgb(150, 88, 54), o = { Material = M.Leather } })
	for _, x in { -1.8, 1.8 } do
		for _, z in { -1.8, 1.8 } do
			b:dot(x, z, 0.8, rgb(236, 196, 120))
		end
	end
	for _, side in { -1, 1 } do
		b:strip(side * 3.4, 0, 0.12, 6.8, rgb(240, 208, 160))
		b:strip(0, side * 3.4, 6.8, 0.12, rgb(240, 208, 160))
	end
end }
List.suede = { soft = 0.26, sound = "fabric", move = "sway", make = function(b)
	for i, c in { rgb(214, 170, 130), rgb(236, 204, 168), rgb(196, 148, 110) } do
		b:body({ s = "box", x = (i - 2) * 2.7, w = 2.5, l = 7.6, h = 1.9, color = c, o = { Material = M.Fabric } })
	end
end }
List.velvet = { soft = 0.32, sound = "fabric", make = function(b)
	b:body({ s = "disc", w = 7.2, h = 1.8, color = rgb(150, 34, 92), o = { Material = M.Carpet } })
	b:disc(0, -0.9, 0, 0.55, 8, rgb(236, 192, 96))
	b:dot(0, 0, 1, rgb(240, 200, 110))
	for i = 0, 7 do
		b:strip(math.cos(i * math.pi / 4) * 1.9, math.sin(i * math.pi / 4) * 1.9, 2.5, 0.12, rgb(112, 20, 66), -i * 45)
	end
end }
List.button = { soft = 0.06, sound = "crack", move = "spin", make = function(b)
	b:body({ s = "disc", w = 7.4, h = 1.2, color = rgb(150, 206, 220) })
	b:disc(0, 0, 0, 0.13, 5.8, rgb(178, 226, 236))
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:dot(x, z, 1, rgb(84, 130, 150), 0.03)
		end
	end
	b:strip(0, 0, 0.35, 2.8, rgb(255, 246, 230), 45, 0.06)
	b:strip(0, 0, 0.35, 2.8, rgb(255, 246, 230), -45, 0.06)
end }
List.yarn = { soft = 0.3, sound = "fabric", move = "bob", make = function(b)
	b:body({ s = "dome", w = 7.8, h = 5.4, color = rgb(255, 160, 176), o = { Material = M.Fabric } })
	for i = 0, 4 do
		b:egg(0, -2.7, 0, 7.95, 5.5, 0.55, if i % 2 == 0 then rgb(255, 196, 206) else rgb(236, 128, 150), { rot = CFrame.Angles(0, math.rad(i * 36), 0), Material = M.Fabric })
	end
end }
List.quilt = { soft = 0.28, sound = "fabric", make = function(b)
	b:body({ s = "box", w = 7.6, l = 7.6, h = 1.5, color = rgb(255, 240, 226), o = { Material = M.Fabric } })
	local colors = { rgb(255, 186, 196), rgb(190, 214, 240), rgb(200, 226, 190), rgb(255, 224, 160), rgb(222, 200, 246) }
	local n = 0
	for x = -1, 1 do
		for z = -1, 1 do
			n += 1
			b:strip(x * 2.45, z * 2.45, 2.3, 2.3, colors[n % 5 + 1], 0, 0, { Material = M.Fabric })
		end
	end
	b:poly("heart", 0, 0.08, 0, 0.12, 0.24, rgb(255, 110, 140))
end }

-- 7. bakery
List.layerCake = { soft = 0.2, make = function(b)
	b:body({ s = "disc", w = 7, h = 1, color = rgb(255, 250, 244) })
	b:disc(0, -1.3, 0, 0.9, 7.2, rgb(250, 212, 156))
	b:disc(0, -1.9, 0, 0.5, 7.4, rgb(255, 140, 170))
	b:disc(0, -2.6, 0, 1, 7.2, rgb(250, 212, 156))
	b.depth = 3.1
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		b:ball(math.cos(a) * 2.9, 0.35, math.sin(a) * 2.9, 0.95, if i % 2 == 0 then rgb(226, 40, 70) else WHITE)
	end
	b:face(0, 0, 0.75, "happy")
end }
List.donut = { soft = 0.2, move = "spin", make = function(b)
	b:body({ s = "disc", w = 7.8, h = 1.8, color = rgb(224, 164, 98) })
	b:poly("seal", 0, 0.03, 0, 0.16, 0.86, rgb(255, 156, 196))
	b:disc(0, 0.06, 0, 0.18, 2.3, rgb(150, 96, 56))
	b:sprinkles(20, 3, 0.1)
end }
List.macaron = { soft = 0.18, make = function(b)
	local c = Color3.fromHSV(b.rng:NextNumber(), 0.26, 1)
	b:body({ s = "disc", w = 7.2, h = 1.1, color = c })
	b:disc(0, -1.35, 0, 0.7, 6.6, WHITE)
	b:disc(0, -2.2, 0, 1.1, 7.2, c)
	b.depth = 2.8
	b:face(0, 0, 1.05, "sleepy")
end }
List.cookie = { soft = 0.04, crumble = true, make = function(b)
	b:body({ s = "disc", w = 7.6, h = 1.2, color = rgb(222, 166, 104) })
	for _, p in { { -2.2, -1.9 }, { 2.3, -1.6 }, { -2.5, 1.5 }, { 2.1, 2 }, { 0.2, -2.8 }, { 0, 2.7 } } do
		b:egg(p[1], 0.05, p[2], 1.1, 0.35, 0.95, rgb(98, 58, 40))
	end
	b:face(0, 0, 0.9, "happy")
end }
List.chocolate = { soft = 0.04, move = "sway", make = function(b)
	b:body({ s = "box", w = 6.4, l = 8.6, h = 1.2, color = rgb(110, 66, 44) })
	for x = -1, 1, 2 do
		for z = -1, 1 do
			b:strip(x * 1.55, z * 2.75, 2.7, 2.4, rgb(142, 90, 60))
		end
	end
	b:poly("heart", -1.55, 0.08, 0, 0.12, 0.2, rgb(255, 190, 206))
	b:poly("heart", 1.55, 0.08, -2.75, 0.12, 0.2, rgb(255, 190, 206))
end }
List.cakeSlice = { soft = 0.22, make = function(b)
	b:body({ s = "poly", n = "slice", h = 0.8, color = rgb(255, 200, 214), solid = 6.4 })
	b:poly("slice", 0, -1.2, 0, 0.8, 0.97, rgb(255, 232, 180))
	b:poly("slice", 0, -1.8, 0, 0.4, 0.98, rgb(255, 130, 160))
	b:poly("slice", 0, -2.4, 0, 0.8, 0.97, rgb(255, 232, 180))
	b.depth = 2.8
	b:egg(0, 0.7, -2.6, 1.3, 1.5, 1.3, rgb(232, 46, 76))
	b:face(0, -0.7, 0.8, "sleepy")
end }

-- 8. jelly and soap
local GLASS = { Material = M.Glass, Transparency = 0.18 }
List.jellyCube = { soft = 0.4, bounce = true, make = function(b)
	b:body({ s = "box", w = 6.6, l = 6.6, h = 3.4, color = rgb(255, 150, 180), o = GLASS })
	b:ball(0, -1.8, 0, 2, rgb(255, 90, 120))
	b:face(0, 0, 1.15, "happy")
end }
List.jellyBean = { soft = 0.36, move = "tilt", make = function(b)
	b:body({ s = "poly", n = "bean", h = 2.6, color = rgb(160, 226, 170), solid = 5.6, o = GLASS })
	b:face(0, -0.4, 1, "sleepy")
end }
List.jellyStar = { soft = 0.38, move = "spin", make = function(b)
	b:body({ s = "poly", n = "star", h = 2.4, color = rgb(255, 214, 110), solid = 6.4, o = GLASS })
	b:face(0, 0, 0.95, "wow")
end }
List.gummyBear = { soft = 0.38, make = function(b)
	b:body({ s = "poly", n = "bear", h = 2.6, color = rgb(190, 150, 255), solid = 7.4, o = GLASS })
	b:face(0, 0, 1.1, "happy")
end }
List.soapBar = { soft = 0.08, sound = "soap", move = "sway", make = function(b)
	b:body({ s = "poly", n = "pill", h = 1.8, color = rgb(180, 226, 246), solid = 6 })
	b:poly("pill", 0, 0.01, 0, 0.12, 0.8, rgb(208, 240, 252))
	b:poly("heart", 0, 0.05, 0, 0.13, 0.42, rgb(255, 190, 214))
end }
List.galaxySoap = { soft = 0.06, sound = "soap", crumble = true, make = function(b)
	b:body({ s = "disc", w = 7.4, h = 1.8, color = rgb(92, 78, 170) })
	b:poly("cloud", 0.6, 0.01, -0.6, 0.12, 0.62, rgb(140, 110, 214))
	b:poly("cloud", -0.8, 0.03, 1, 0.12, 0.38, rgb(214, 150, 226))
	for i = 1, 9 do
		local a, r = i * 2.4, 0.9 + i * 0.25
		b:dot(math.cos(a) * r, math.sin(a) * r, 0.22 + (i % 3) * 0.13, rgb(255, 246, 200), 0.05, { Material = M.Neon })
	end
end }
List.bubbles = { soft = 0.3, sound = "squish", move = "orbit", make = function(b)
	b:body({ s = "dome", w = 7.4, h = 5.4, color = rgb(190, 226, 255), o = { Material = M.Glass, Transparency = 0.35, Reflectance = 0.1 } })
	b:ball(-3.4, -1.4, 2.2, 2.4, rgb(226, 206, 255), GLASS)
	b:ball(3.5, -2.2, 1, 3, rgb(200, 240, 240), GLASS)
	b:ball(2.8, -0.9, -2.9, 1.8, rgb(255, 214, 236), GLASS)
	b:egg(-1.2, -0.5, -1.2, 1.5, 0.5, 1, WHITE)
end }

-- 9. halloween
List.pumpkin = { soft = 0.12, move = "bob", make = function(b)
	b:body({ s = "dome", w = 8, h = 5, color = rgb(255, 146, 50) })
	for i = 0, 3 do
		b:egg(0, -2.5, 0, 8.14, 5.04, 2.5, if i % 2 == 0 then rgb(255, 160, 70) else rgb(246, 130, 40), { rot = CFrame.Angles(0, math.rad(i * 45), 0) })
	end
	b:box(0, 0.5, -2.4, 0.7, 1.7, 0.7, rgb(110, 150, 80), { rot = CFrame.Angles(math.rad(-14), 0, math.rad(8)) })
	b:egg(1, 0.15, -2.3, 1.7, 0.3, 1, rgb(140, 190, 100), { rot = CFrame.Angles(0, 0.5, -0.25) })
	b:face(0, 0.2, 0.95, "happy", nil, -0.02)
end }
List.ghost = { soft = 0.32, sound = "squish", move = "sway", make = function(b)
	b:body({ s = "poly", n = "ghost", h = 1.8, color = rgb(248, 244, 255), solid = 6.8 })
	b:face(0, -1.2, 1.15, "wow")
end }
List.candyCorn = { soft = 0.08, move = "tilt", make = function(b)
	b:body({ s = "poly", n = "candycorn", h = 1.6, color = rgb(255, 214, 80), solid = 5.8 })
	b:poly("corn_band", 0, 0.01, 0, 0.13, 1, rgb(255, 150, 60))
	b:poly("corn_tip", 0, 0.02, 0, 0.13, 1, WHITE)
	b:face(0, 1.9, 0.8, "happy")
end }
List.bat = { soft = 0.2, move = "bob", make = function(b)
	b:body({ s = "poly", n = "bat", h = 1.3, color = rgb(120, 92, 170), solid = 6.2 })
	for _, side in { -1, 1 } do
		b:strip(side * 3, 0, 0.14, 2.2, rgb(92, 66, 140), side * 16)
		b:strip(side * 0.35, 1.05, 0.22, 0.4, WHITE, 0, 0.05)
	end
	b:face(0, 0.1, 0.9, "happy")
end }
List.cauldron = { soft = 0.28, sound = "squish", make = function(b)
	b:body({ s = "disc", w = 6.8, h = 1, color = rgb(160, 230, 110) })
	b:egg(0, -2.7, 0, 8.4, 4.6, 8.4, rgb(66, 58, 78))
	b:disc(0, -0.45, 0, 0.8, 7.7, rgb(84, 74, 98))
	b.depth = 3.6
	for _, p in { { -2, -1.6, 1.3 }, { 2.2, -0.9, 1 }, { 1.5, 2, 1.4 }, { -1.7, 1.9, 0.8 } } do
		b:ball(p[1], 0.05, p[2], p[3], rgb(196, 250, 150))
	end
	b:face(0, 0, 0.8, "happy")
end }
List.blackCat = animal("cat", rgb(78, 66, 96), "happy", function(b)
	for _, side in { -1, 1 } do
		b:egg(side * 2.55, 0.02, -2.7, 1.1, 0.14, 1.2, rgb(214, 130, 170))
		b:dot(side * 1.2, 0, 1.4, rgb(210, 250, 130), 0.02)
	end
end)
List.wrappedCandy = { soft = 0.08, move = "spin", make = function(b)
	b:body({ s = "disc", w = 6.4, h = 1.8, color = rgb(190, 120, 230) })
	for i = 0, 2 do
		b:strip(0, 0, 1, 6.1, rgb(255, 170, 70), i * 60, i * 0.012)
	end
	b:dot(0, 0, 2, WHITE, 0.05)
	for _, side in { -1, 1 } do
		b:poly("heart", side * 4.3, -0.9, 0, 0.7, 0.36, rgb(255, 170, 70), { rot = CFrame.Angles(0, math.rad(side * -90), 0) })
	end
end }

-- 10. thanksgiving
List.pumpkinPie = { soft = 0.18, make = function(b)
	b:body({ s = "disc", w = 7, h = 1.4, color = rgb(226, 130, 58) })
	b:poly("seal", 0, -0.75, 0, 1.4, 1.04, rgb(232, 182, 116))
	b:poly("egg", 0, 0.22, -1.8, 0.35, 0.34, WHITE)
	b:face(0, 0.7, 1, "happy")
end }
List.leaf = { soft = 0.08, move = "tilt", crumble = true, make = function(b)
	b:body({ s = "poly", n = "leaf", h = 1.1, color = rgb(232, 104, 52), solid = 5.6 })
	b:strip(0, 0, 0.2, 7.4, rgb(255, 190, 110))
	for _, side in { -1, 1 } do
		b:strip(side * 1.3, -0.9, 0.16, 3.2, rgb(255, 190, 110), side * -58)
		b:strip(side * 1, 0.7, 0.16, 2.4, rgb(255, 190, 110), side * -75)
	end
end }
List.turkey = { soft = 0.22, sound = "squish", make = function(b)
	b:body({ s = "poly", n = "turkey", h = 1.7, color = rgb(214, 110, 60), solid = 6.8 })
	for i, p in { { -3.2, 0.4 }, { -2.9, -1.4 }, { -1.7, -2.8 }, { 0, -3.3 }, { 1.7, -2.8 }, { 2.9, -1.4 }, { 3.2, 0.4 } } do
		b:dot(p[1], p[2], 1.7, ({ rgb(255, 190, 90), rgb(240, 120, 90), rgb(255, 224, 150) })[i % 3 + 1])
	end
	b:dot(0, 1, 4.8, rgb(150, 92, 60), 0.02)
	b:face(0, 0.6, 0.95, "happy", rgb(40, 26, 26), 0.06)
	b:egg(0, 0.14, 1.3, 0.8, 0.3, 0.7, rgb(255, 180, 60))
	b:egg(0.45, 0.12, 2, 0.4, 0.25, 0.9, rgb(230, 60, 60))
end }
List.corn = { soft = 0.1, make = function(b)
	b:body({ s = "poly", n = "corncob", h = 1.9, color = rgb(255, 212, 84), solid = 5.6 })
	for z = -3, 2 do
		for x = -1, 1 do
			b:egg(x * 1.2, 0.02, z * 1.05, 1, 0.22, 0.85, if (x + z) % 2 == 0 then rgb(255, 230, 130) else rgb(250, 190, 60))
		end
	end
	for _, side in { -1, 1 } do
		b:egg(side * 2.5, -0.9, 1.6, 1.6, 1.3, 6.2, rgb(130, 180, 90), { rot = CFrame.Angles(0, math.rad(side * 14), 0) })
	end
end }
List.acorn = { soft = 0.1, move = "bob", make = function(b)
	b:body({ s = "poly", n = "acorn", h = 1.9, color = rgb(216, 154, 92), solid = 5.8 })
	b:egg(0, 0, -2.7, 5.6, 0.5, 3.6, rgb(140, 92, 62))
	b:box(0, 0.1, -5, 0.6, 0.6, 1.4, rgb(110, 72, 48))
	b:face(0, 0.7, 0.95, "sleepy")
end }
List.sunflower = { soft = 0.12, move = "spin", make = function(b)
	b:body({ s = "poly", n = "seal", color = rgb(255, 200, 60), solid = 7.4 })
	b:disc(0, 0.02, 0, 0.18, 4.7, rgb(130, 82, 52))
	b:face(0, -0.1, 0.9, "happy", rgb(50, 30, 26), 0.08)
end }

-- 11. christmas
List.gift = { soft = 0.12, make = function(b)
	b:body({ s = "box", w = 7, l = 7, h = 2.6, color = rgb(226, 60, 72) })
	b:strip(0, 0, 1.2, 7, rgb(255, 224, 140))
	b:strip(0, 0, 7, 1.2, rgb(255, 224, 140), 0, 0.01)
	for _, side in { -1, 1 } do
		b:egg(side * 0.95, 0.45, -2.6, 1.9, 0.9, 1.2, rgb(255, 214, 110), { rot = CFrame.Angles(0, math.rad(side * 24), 0) })
		b:box(side * 3.52, -1.3, 0, 0.06, 2.6, 1.2, rgb(255, 224, 140))
		b:box(0, -1.3, side * 3.52, 1.2, 2.6, 0.06, rgb(255, 224, 140))
	end
end }
List.gingerbread = { soft = 0.1, crumble = true, make = function(b)
	b:body({ s = "poly", n = "gingerbread", h = 1.4, color = rgb(200, 128, 74), solid = 6.2 })
	b:face(0, -3.1, 0.72, "happy")
	b:dot(0, -0.4, 0.6, rgb(240, 80, 90))
	b:dot(0, 0.9, 0.6, rgb(120, 200, 130))
	for _, side in { -1, 1 } do
		b:strip(side * 3.3, -0.6, 0.2, 1.6, WHITE)
		b:strip(side * 1.75, 3.7, 1.7, 0.2, WHITE)
	end
end }
List.ornament = { soft = 0.08, move = "swing", make = function(b)
	b:body({ s = "dome", w = 7.6, h = 5.6, color = rgb(70, 150, 110), o = { Reflectance = 0.12 } })
	b:egg(0, -2.8, 0, 7.75, 1.3, 7.75, rgb(255, 220, 130))
	b:egg(0, -1.7, 0, 7.2, 0.7, 7.2, rgb(230, 70, 80))
	b:poly("star", 0, -0.03, 0, 0.14, 0.34, rgb(255, 232, 150))
	for _, side in { -1, 1 } do
		b:box(side * 3.7, 5, 0, 0.14, 15, 0.14, rgb(255, 224, 140), { Name = "Rope" })
	end
end }
List.snowman = { soft = 0.24, sound = "squish", make = function(b)
	b:body({ s = "disc", w = 7.4, h = 2.2, color = rgb(248, 252, 255) })
	b:face(0, -0.5, 1.2, "happy")
	b:egg(0, 0.12, 0, 0.5, 0.35, 1.5, rgb(255, 150, 70))
	b:strip(0, 2.7, 4.6, 0.9, rgb(226, 70, 84))
	b:strip(1.5, 3.3, 0.9, 1.4, rgb(226, 70, 84), 12, 0.02)
	b:disc(0, 0.3, -3.5, 0.4, 4, rgb(70, 60, 74))
	b:disc(0, 1.1, -3.5, 1.7, 2.7, rgb(70, 60, 74))
end }
List.peppermint = { soft = 0.06, move = "spin", make = function(b)
	b:body({ s = "disc", w = 7.4, h = 1.5, color = WHITE })
	for i = 0, 5 do
		local a = i * math.pi / 3
		b:egg(math.cos(a) * 2.2, 0.03, math.sin(a) * 2.2, 3.1, 0.15, 1.3, rgb(236, 60, 76), { rot = CFrame.Angles(0, -a + 0.5, 0) })
	end
end }
List.tree = { soft = 0.12, move = "tilt", make = function(b)
	b:body({ s = "poly", n = "tree", h = 1.5, color = rgb(84, 164, 104), solid = 6.2 })
	b:poly("star", 0, 0.2, -4.4, 0.4, 0.3, rgb(255, 224, 110), { Material = M.Neon })
	for i, p in { { -0.8, -2.3 }, { 1.4, -0.2 }, { -1.6, 0.4 }, { 2.4, 2.9 }, { -2.6, 3 } } do
		b:dot(p[1], p[2], 0.7, ({ rgb(240, 80, 90), rgb(255, 214, 110), rgb(120, 190, 240) })[i % 3 + 1])
	end
	b:face(0, 1.5, 0.85, "happy")
end }
List.mitten = { soft = 0.3, sound = "fabric", make = function(b)
	b:body({ s = "poly", n = "mitten", h = 1.8, color = rgb(226, 80, 92), solid = 6.2, o = { Material = M.Fabric } })
	b:box(0.3, -0.7, 3.7, 5, 1.9, 1.5, WHITE, { Material = M.Fabric })
	b:poly("star", 0.4, 0.03, -0.6, 0.13, 0.42, WHITE)
end }
List.bell = { soft = 0.06, move = "tilt", make = function(b)
	b:body({ s = "poly", n = "bell", h = 1.7, color = rgb(255, 208, 90), solid = 6.4, o = { Reflectance = 0.1 } })
	b:strip(0, 1.9, 6, 0.35, rgb(226, 160, 50))
	b:ball(0, -0.6, 4.1, 1.6, rgb(226, 160, 50))
	b:poly("butterfly", 0, 0.25, -3.4, 0.5, 0.42, rgb(226, 60, 72))
	b:face(0, -0.4, 1, "happy")
end }

-- 12. new year
List.partyClock = { soft = 0.06, make = function(b)
	b:body({ s = "disc", w = 7.8, h = 1.5, color = rgb(255, 214, 100) })
	b:disc(0, 0, 0, 0.13, 6.8, rgb(255, 252, 240))
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		b:dot(math.sin(a) * 2.9, -math.cos(a) * 2.9, if i % 3 == 0 then 0.55 else 0.3, rgb(110, 84, 170), 0.03)
	end
	b:strip(-0.18, -1.2, 0.26, 2.5, INK, 8, 0.04) -- one minute to midnight
	b:strip(0, -0.8, 0.36, 1.7, rgb(230, 90, 130), 0, 0.05)
	b:dot(0, 0, 0.7, INK, 0.06)
	b:face(0, 1.1, 0.6, "wow", nil, 0.04)
end }
List.balloon = { soft = 0.3, sound = "squish", move = "bob", bounce = true, make = function(b)
	local c = Color3.fromHSV(b.rng:NextNumber(), 0.4, 1)
	b:body({ s = "dome", w = 7.6, h = 6.4, color = c, o = { Reflectance = 0.06 } })
	b:egg(-1.4, -0.75, -1.5, 1.7, 0.6, 1.1, WHITE)
	b:egg(0, -6.5, 0, 1, 0.8, 1, c)
	b:box(0, -9, 0, 0.1, 5, 0.1, WHITE)
end }
List.discoBall = { soft = 0.04, move = "spin", make = function(b)
	b:body({ s = "dome", w = 7.6, h = 6, color = rgb(200, 206, 236), o = { Reflectance = 0.35 } })
	for ringNo = 1, 4 do
		local th = math.rad(ringNo * 24)
		local count = 4 + ringNo * 3
		for i = 1, count do
			local a = i / count * math.pi * 2
			b:box(math.sin(th) * math.cos(a) * 3.8, (math.cos(th) - 1) * 3, math.sin(th) * math.sin(a) * 3.8, 0.85, 0.12, 0.85,
				Color3.fromHSV((i / count + ringNo * 0.2) % 1, 0.28, 1),
				{ rot = CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -th), Reflectance = 0.25 })
		end
	end
end }
List.rocket = { soft = 0.06, move = "sway", make = function(b)
	b:body({ s = "poly", n = "rocket", h = 1.7, color = rgb(120, 190, 250), solid = 5.6 })
	b:strip(0, 1.2, 4.7, 0.6, WHITE)
	b:strip(0, 2.7, 4.7, 0.6, rgb(255, 214, 100))
	for _, side in { -1, 1 } do
		b:box(side * 2.6, -0.8, 3.2, 1.2, 1.2, 2, rgb(255, 120, 140), { rot = CFrame.Angles(0, math.rad(side * -22), 0) })
	end
	b:egg(0, -0.8, 5.1, 1.7, 1.2, 2.6, rgb(255, 190, 80), { Material = M.Neon, Name = "Flame" })
	b:face(0, -1.1, 0.85, "happy")
end }
List.yearSign = { soft = 0.06, move = "bob", make = function(b)
	b:body({ s = "box", w = 9.4, l = 5.4, h = 1.4, color = rgb(70, 56, 130) })
	-- chunky digits spelling 2027
	local segs = { ["2"] = { 1, 2, 7, 5, 4 }, ["0"] = { 1, 2, 3, 4, 5, 6 }, ["7"] = { 1, 2, 3 } }
	local place = { { 0, -1.5, true }, { 0.72, -0.75, false }, { 0.72, 0.75, false }, { 0, 1.5, true }, { -0.72, 0.75, false }, { -0.72, -0.75, false }, { 0, 0, true } }
	for i, digit in { "2", "0", "2", "7" } do
		local cx = (i - 2.5) * 2.2
		for _, s in segs[digit] do
			local p = place[s] :: any
			b:strip(cx + p[1], p[2], if p[3] then 1.8 else 0.4, if p[3] then 0.4 else 1.8, Color3.fromHSV(0.1 + i * 0.03, 0.55, 1), 0, 0.02, { Material = M.Neon })
		end
	end
end }
List.goldStar = { soft = 0.08, move = "spin", make = function(b)
	b:body({ s = "poly", n = "star", h = 1.7, color = rgb(255, 210, 80), solid = 6.4, o = { Reflectance = 0.15 } })
	b:face(0, 0, 0.95, "wow")
end }

return Objects
