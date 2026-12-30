--!nonstrict
-- 2D outlines used for shaped platforms and for the wax that covers them.
-- Points are Vector2(x, z). -Z points the way the player is climbing.
local Shapes = {}

local TAU = math.pi * 2

-- outline of overlapping circles, as seen from the centre
local function blob(circles: { { number } }, n: number): { Vector2 }
	local pts = {}
	for i = 0, n - 1 do
		local a = i / n * TAU
		local dx, dz = math.cos(a), math.sin(a)
		local best = 0.5
		for _, c in circles do
			local proj = c[1] * dx + c[2] * dz
			local off = c[1] * c[1] + c[2] * c[2] - proj * proj
			if c[3] * c[3] >= off then
				best = math.max(best, proj + math.sqrt(c[3] * c[3] - off))
			end
		end
		table.insert(pts, Vector2.new(dx * best, dz * best))
	end
	return pts
end

-- smooth convex outline wrapped around circles
local function hull(circles: { { number } }): { Vector2 }
	local all = {}
	for _, c in circles do
		for i = 0, 13 do
			local a = i / 14 * TAU
			table.insert(all, Vector2.new(c[1] + math.cos(a) * c[3], c[2] + math.sin(a) * c[3]))
		end
	end
	table.sort(all, function(p, q)
		return if p.X == q.X then p.Y < q.Y else p.X < q.X
	end)
	local function half(from: number, to: number, step: number)
		local h: { Vector2 } = {}
		for i = from, to, step do
			local p = all[i]
			while #h >= 2 do
				local a, b = h[#h - 1], h[#h]
				if (b.X - a.X) * (p.Y - a.Y) - (b.Y - a.Y) * (p.X - a.X) <= 1e-6 then
					table.remove(h)
				else
					break
				end
			end
			table.insert(h, p)
		end
		table.remove(h)
		return h
	end
	local lower, upper = half(1, #all, 1), half(#all, 1, -1)
	for _, p in upper do
		table.insert(lower, p)
	end
	return lower
end

local function star(points: number, outer: number, inner: number): { Vector2 }
	local pts = {}
	for i = 0, points * 2 - 1 do
		local a = i / (points * 2) * TAU - math.pi / 2
		local r = if i % 2 == 0 then outer else inner
		-- soften every corner with two nearby points
		for _, d in { -0.09, 0.09 } do
			local k = if i % 2 == 0 then 0.95 else 1.02
			table.insert(pts, Vector2.new(math.cos(a + d) * r * k, math.sin(a + d) * r * k))
		end
	end
	return pts
end

local function heart(s: number): { Vector2 }
	local pts = {}
	for i = 0, 29 do
		local t = i / 30 * TAU
		local x = 16 * math.sin(t) ^ 3
		local y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
		table.insert(pts, Vector2.new(x * s, -(y + 2) * s))
	end
	return pts
end

local function mirror(right: { { number } }): { Vector2 }
	local pts = {}
	for _, p in right do
		table.insert(pts, Vector2.new(p[1], p[2]))
	end
	for i = #right, 1, -1 do
		if right[i][1] > 0.01 then
			table.insert(pts, Vector2.new(-right[i][1], right[i][2]))
		end
	end
	return pts
end

local function ring(count: number, dist: number, r: number, extra: { { number } }?): { { number } }
	local c = {}
	for i = 0, count - 1 do
		local a = i / count * TAU - math.pi / 2
		table.insert(c, { math.cos(a) * dist, math.sin(a) * dist, r })
	end
	for _, e in extra or {} do
		table.insert(c, e)
	end
	return c
end

Shapes.outlines = {
	heart = heart(0.255),
	star = star(5, 4.7, 2.7),
	seal = blob(ring(9, 3, 1.15, { { 0, 0, 3 } }), 45),
	flower = blob(ring(6, 2.5, 1.75), 42),
	cloud = blob({ { -2.7, 0.7, 1.7 }, { 2.7, 0.7, 1.7 }, { -1.2, -0.9, 2.2 }, { 1.5, -0.7, 2 }, { 0, 1.2, 2 } }, 40),
	cat = blob({ { 0, 0.4, 3.7 }, { -2.5, -2.7, 1.25 }, { 2.5, -2.7, 1.25 }, { -2.9, -3.7, 0.5 }, { 2.9, -3.7, 0.5 } }, 44),
	bear = blob({ { 0, 0.4, 3.7 }, { -2.9, -2.7, 1.45 }, { 2.9, -2.7, 1.45 } }, 42),
	bunny = blob({ { 0, 0.9, 3.3 }, { -1.5, -2.6, 1.15 }, { 1.5, -2.6, 1.15 }, { -1.75, -4.1, 1.05 }, { 1.75, -4.1, 1.05 } }, 48),
	frog = blob({ { 0, 0.5, 3.5 }, { -2, -2.6, 1.4 }, { 2, -2.6, 1.4 }, { -1.6, 1, 2.6 }, { 1.6, 1, 2.6 } }, 42),
	butterfly = blob({ { -2.3, -1.7, 2.1 }, { 2.3, -1.7, 2.1 }, { -1.9, 1.9, 1.7 }, { 1.9, 1.9, 1.7 }, { 0, 0, 1.4 } }, 46),
	ghost = blob({ { 0, -1, 3.3 }, { -1.7, 1, 2 }, { 1.7, 1, 2 }, { -2.5, 3, 1.15 }, { 0, 3.3, 1.15 }, { 2.5, 3, 1.15 } }, 48),
	gingerbread = blob({
		{ 0, -2.9, 1.95 }, { 0, 0.2, 2 }, { -2.1, -0.3, 1.1 }, { 2.1, -0.3, 1.1 }, { -3.2, -0.6, 1.15 }, { 3.2, -0.6, 1.15 },
		{ -1.3, 2.1, 1.3 }, { 1.3, 2.1, 1.3 }, { -1.8, 3.5, 1.3 }, { 1.8, 3.5, 1.3 },
	}, 54),
	turkey = blob({
		{ -3.2, 0.4, 1.2 }, { -2.9, -1.4, 1.25 }, { -1.7, -2.8, 1.3 }, { 0, -3.3, 1.3 }, { 1.7, -2.8, 1.3 }, { 2.9, -1.4, 1.25 }, { 3.2, 0.4, 1.2 },
		{ 0, 1, 2.7 },
	}, 52),
	bat = blob({ { 0, 0.1, 2.1 }, { -0.95, -1.9, 0.65 }, { 0.95, -1.9, 0.65 }, { -2.4, 0, 1.6 }, { 2.4, 0, 1.6 }, { -3.9, -0.8, 1.2 }, { 3.9, -0.8, 1.2 }, { 0, 1.6, 1.3 }, { -2.2, 1.2, 1 }, { 2.2, 1.2, 1 } }, 52),
	mitten = blob({ { 0.3, -1.6, 2.4 }, { 0.3, 1.5, 2.4 }, { -2.7, 0.7, 1.15 }, { -2, 0.9, 1.2 } }, 40),
	bell = blob({ { 0, -1.6, 2.2 }, { 0, 0.6, 2.8 }, { -2.3, 2.1, 1.3 }, { 2.3, 2.1, 1.3 }, { 0, 2.3, 1.6 } }, 40),
	toast = blob({ { -1.7, -2, 1.9 }, { 1.7, -2, 1.9 }, { -2, 1.9, 1.6 }, { 2, 1.9, 1.6 }, { 0, 0, 3 }, { -1.6, 0, 1.8 }, { 1.6, 0, 1.8 }, { 0, 2.4, 1.1 } }, 40),
	egg = blob({ { -0.9, -0.8, 3 }, { 1.7, 0.6, 2.5 }, { -1.2, 1.7, 2.3 }, { 1.5, -1.9, 1.7 } }, 40),
	shell = blob({ { 0, 2.9, 1.2 }, { -3, 0, 1.2 }, { -2.2, -1.9, 1.2 }, { -0.8, -2.8, 1.2 }, { 0.8, -2.8, 1.2 }, { 2.2, -1.9, 1.2 }, { 3, 0, 1.2 }, { 0, 0.2, 2.9 } }, 48),
	tree = mirror({ { 0, -4.9 }, { 0.5, -4.5 }, { 2.2, -2.2 }, { 1.5, -1.9 }, { 3.2, 0.5 }, { 2.4, 0.9 }, { 4, 3.2 }, { 3.6, 3.8 }, { 1, 3.8 }, { 1, 4.7 } }),
	leaf = mirror({ { 0, -4.8 }, { 0.8, -3.1 }, { 1.7, -3.4 }, { 1.6, -1.6 }, { 3.4, -2.7 }, { 3.5, -1.6 }, { 4.6, -1.2 }, { 3.2, 0.5 }, { 3.6, 1.4 }, { 1.3, 1.9 }, { 0.5, 2.1 }, { 0.4, 4.4 } }),
	candycorn = hull({ { 0, -3.2, 0.9 }, { -2.4, 2.4, 1.3 }, { 2.4, 2.4, 1.3 } }),
	corn_tip = hull({ { 0, -3.2, 0.8 }, { -0.75, -1.7, 0.6 }, { 0.75, -1.7, 0.6 } }),
	corn_band = hull({ { -1.05, -0.6, 0.5 }, { 1.05, -0.6, 0.5 }, { -1.75, 1, 0.5 }, { 1.75, 1, 0.5 } }),
	acorn = hull({ { 0, -2.2, 2.6 }, { 0, 1.4, 2.4 }, { 0, 3.4, 0.6 } }),
	pill = hull({ { 0, -2.1, 2.7 }, { 0, 2.1, 2.7 } }),
	bean = hull({ { -0.5, -2.2, 2.4 }, { 0.5, 2.2, 2.4 } }),
	popsicle = hull({ { 0, -2, 2.7 }, { -1.8, 2.9, 0.9 }, { 1.8, 2.9, 0.9 } }),
	slice = hull({ { -3.4, -2.3, 0.7 }, { 3.4, -2.3, 0.7 }, { 0, 3.3, 0.7 }, { 0, -2.9, 0.7 } }),
	rocket = hull({ { 0, -4, 0.5 }, { -1.5, -1.2, 0.9 }, { 1.5, -1.2, 0.9 }, { -1.5, 3.2, 0.9 }, { 1.5, 3.2, 0.9 } }),
	corncob = hull({ { 0, -2.7, 1.7 }, { 0, 1.6, 2.4 } }),
} :: { [string]: { Vector2 } }

function Shapes.circle(d: number, n: number): { Vector2 }
	return blob({ { 0, 0, d / 2 } }, n)
end

function Shapes.rect(w: number, l: number): { Vector2 }
	return { Vector2.new(-w / 2, -l / 2), Vector2.new(w / 2, -l / 2), Vector2.new(w / 2, l / 2), Vector2.new(-w / 2, l / 2) }
end

function Shapes.contains(poly: { Vector2 }, p: Vector2): boolean
	local inside = false
	local j = #poly
	for i = 1, #poly do
		local a, b = poly[i], poly[j]
		if (a.Y > p.Y) ~= (b.Y > p.Y) and p.X < (b.X - a.X) * (p.Y - a.Y) / (b.Y - a.Y) + a.X then
			inside = not inside
		end
		j = i
	end
	return inside
end

-- Two wedges that together make the triangle a, b, c with the given thickness.
-- Returns size1, cframe1, size2, cframe2.
function Shapes.triangle(a: Vector3, b: Vector3, c: Vector3, t: number): (Vector3, CFrame, Vector3, CFrame)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.max(math.abs(ab:Dot(up)), 0.05)
	return Vector3.new(t, height, math.max(math.abs(ab:Dot(back)), 0.05)),
		CFrame.fromMatrix((a + b) / 2, right, up, back),
		Vector3.new(t, height, math.max(math.abs(ac:Dot(back)), 0.05)),
		CFrame.fromMatrix((a + c) / 2, -right, up, -back)
end

return Shapes
