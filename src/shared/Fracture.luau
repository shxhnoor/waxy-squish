--!nonstrict
-- Breaks a wax surface into jagged pieces.
local Shapes = require(script.Parent.Shapes)

export type Piece = { tris: { { Vector3 } }, center: Vector3 }
local Fracture = {}

local function delaunay(pts: { Vector2 }): { { number } }
	local n = #pts
	local all = table.clone(pts)
	table.insert(all, Vector2.new(-200, -190))
	table.insert(all, Vector2.new(210, -200))
	table.insert(all, Vector2.new(5, 220))
	local tris: { any } = {}
	local function make(i: number, j: number, k: number)
		local a, b, c = all[i], all[j], all[k]
		local d = 2 * (a.X * (b.Y - c.Y) + b.X * (c.Y - a.Y) + c.X * (a.Y - b.Y))
		if math.abs(d) < 1e-9 then
			return
		end
		local a2, b2, c2 = a.X ^ 2 + a.Y ^ 2, b.X ^ 2 + b.Y ^ 2, c.X ^ 2 + c.Y ^ 2
		local ux = (a2 * (b.Y - c.Y) + b2 * (c.Y - a.Y) + c2 * (a.Y - b.Y)) / d
		local uy = (a2 * (c.X - b.X) + b2 * (a.X - c.X) + c2 * (b.X - a.X)) / d
		table.insert(tris, { i, j, k, ux, uy, (a.X - ux) ^ 2 + (a.Y - uy) ^ 2 })
	end
	make(n + 1, n + 2, n + 3)
	for p = 1, n do
		local v = all[p]
		local edges: { [number]: { number } } = {}
		local keep = {}
		for _, t in tris do
			if (v.X - t[4]) ^ 2 + (v.Y - t[5]) ^ 2 < t[6] then
				for _, e in { { t[1], t[2] }, { t[2], t[3] }, { t[3], t[1] } } do
					local key = math.min(e[1], e[2]) * 4096 + math.max(e[1], e[2])
					if edges[key] then
						edges[key] = { 0, 0 } -- shared edge, drop it
					else
						edges[key] = e
					end
				end
			else
				table.insert(keep, t)
			end
		end
		tris = keep
		for _, e in edges do
			if e[1] ~= 0 then
				make(e[1], e[2], p)
			end
		end
	end
	local out = {}
	for _, t in tris do
		if t[1] <= n and t[2] <= n and t[3] <= n then
			table.insert(out, { t[1], t[2], t[3] })
		end
	end
	return out
end

-- spec: {s = "box"|"disc"|"poly"|"dome", x, y, z, w, l, h, n, k}
function Fracture.outline(spec: any): { Vector2 }
	if spec.s == "box" then
		return Shapes.rect(spec.w, spec.l)
	elseif spec.s == "poly" then
		local pts = {}
		for _, p in Shapes.outlines[spec.n] do
			table.insert(pts, p * spec.k)
		end
		return pts
	end
	return Shapes.circle(spec.w, 20)
end

function Fracture.shatter(spec: any, spacing: number, rng: Random): { Piece }
	local poly = Fracture.outline(spec)
	local pts: { Vector2 } = {}
	local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	for i, a in poly do
		local b = poly[i % #poly + 1]
		local steps = math.max(1, math.floor((b - a).Magnitude / spacing + 0.35))
		for s = 0, steps - 1 do
			local f = if s == 0 then 0 else (s + rng:NextNumber(-0.25, 0.25)) / steps
			local p = a:Lerp(b, f)
			local last = pts[#pts]
			-- thin out crowded corners, but always keep the first point of a shape
			if not last or (p - last).Magnitude > spacing * 0.42 or (#poly <= 24 and s == 0) then
				table.insert(pts, p)
			end
		end
		minX, maxX = math.min(minX, a.X), math.max(maxX, a.X)
		minY, maxY = math.min(minY, a.Y), math.max(maxY, a.Y)
	end
	local rim = #pts
	local row = 0
	for y = minY + spacing * 0.6, maxY, spacing * 0.9 do
		row += 1
		for x = minX + (if row % 2 == 0 then spacing else spacing / 2), maxX, spacing do
			local p = Vector2.new(x + rng:NextNumber(-0.4, 0.4) * spacing, y + rng:NextNumber(-0.4, 0.4) * spacing)
			if Shapes.contains(poly, p) then
				local ok = true
				for i = 1, rim do
					if (pts[i] - p).Magnitude < spacing * 0.5 then
						ok = false
						break
					end
				end
				if ok then
					table.insert(pts, p)
				end
			end
		end
	end

	-- flat wax sits on the top; dome wax wraps around an egg shape
	local offset = Vector3.new(spec.x or 0, spec.y or 0, spec.z or 0)
	local function lift(p: Vector2): Vector3
		if spec.s ~= "dome" then
			return offset + Vector3.new(p.X, 0.16, p.Y)
		end
		local r = p.Magnitude / (spec.w / 2)
		local theta = r * math.rad(150)
		local dir = if p.Magnitude > 0.001 then p.Unit else Vector2.new(1, 0)
		return offset
			+ Vector3.new(
				math.sin(theta) * dir.X * (spec.w / 2 + 0.06),
				(math.cos(theta) - 1) * spec.h / 2 + 0.22 * math.cos(theta),
				math.sin(theta) * dir.Y * (spec.l / 2 + 0.06)
			)
	end

	local tris = {}
	for _, t in delaunay(pts) do
		local a, b, c = pts[t[1]], pts[t[2]], pts[t[3]]
		local area = math.abs((b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X))
		if area > 0.03 and Shapes.contains(poly, (a + b + c) / 3) then
			local A, B, C = lift(a), lift(b), lift(c)
			table.insert(tris, { A, B, C, (A + B + C) / 3 })
		end
	end

	-- glue neighbouring triangles into chunky, uneven pieces
	local seeds = {}
	for _, t in tris do
		if rng:NextNumber() < 0.52 or #seeds == 0 then
			table.insert(seeds, { center = t[4], tris = {}, weight = rng:NextNumber(0.75, 1.25) })
		end
	end
	for _, t in tris do
		local best, bestD = seeds[1], math.huge
		for _, s in seeds do
			local d = (s.center - t[4]).Magnitude * s.weight
			if d < bestD then
				best, bestD = s, d
			end
		end
		table.insert(best.tris, { t[1], t[2], t[3] })
	end
	local pieces = {}
	for _, s in seeds do
		if #s.tris > 0 then
			local sum = Vector3.zero
			for _, t in s.tris do
				sum += (t[1] + t[2] + t[3]) / 3
			end
			table.insert(pieces, { tris = s.tris, center = sum / #s.tris })
		end
	end
	return pieces
end

return Fracture
