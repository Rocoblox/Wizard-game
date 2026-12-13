-- Breaking the arena (ARENA_PLAN.md §4, Phase 2). The server decides what breaks; players' computers only draw
-- the falling chunks (client/ArenaBreakClient.luau).
--
-- What can break: every Model in Workspace.Arena with the attribute Breakable = true.
--   * normally the whole model is one piece (a bush, a tree, a boulder, a pillar)
--   * PieceMode = "parts": only its parts with a Toughness attribute break, each on its own (stair step blocks)
-- What breaks it:
--   1. spells: every spell already tells all players "draw this effect here, this big" (Remotes.SpellFx).
--      We listen to those messages, so each spell breaks things inside its own area: a punch knocks out one step
--      block, a slam clears its whole radius, a wall rising breaks what it rises through, a dash/laser cuts a line.
--   2. bodies: a character flung fast sideways (wind push, knockback, ragdoll) breaks what it crashes into.
-- A hit's power (1-3) comes from its size; a piece breaks if power >= its Toughness. Broken pieces turn invisible
-- and non-solid, then grow back after 10-20 s (waiting while someone stands in the spot).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Remotes)

local CFG = Config.Arena.Break
local ArenaBreak = {}

local GRID = 16
local pieces = {} -- { parts, saved, toughness, center, radius, broken }
local grid = {} -- "gx,gz" -> { piece }
local ignore = {}
for _, k in CFG.IgnoreKinds do
	ignore[k] = true
end

local function key(gx, gz)
	return gx .. "," .. gz
end

local function addPiece(parts, toughness)
	if #parts == 0 then
		return
	end
	local minV, maxV = Vector3.one * math.huge, -Vector3.one * math.huge
	local saved = {}
	for _, p in parts do
		local h = p.Size / 2
		minV = minV:Min(p.Position - Vector3.one * h.Magnitude)
		maxV = maxV:Max(p.Position + Vector3.one * h.Magnitude)
		saved[p] = { p.Transparency, p.CanCollide, p.CanQuery }
	end
	local piece = {
		parts = parts,
		saved = saved,
		toughness = toughness or 1,
		center = (minV + maxV) / 2,
		radius = (maxV - minV).Magnitude / 2,
		broken = false,
	}
	table.insert(pieces, piece)
	for gx = math.floor(minV.X / GRID), math.floor(maxV.X / GRID) do
		for gz = math.floor(minV.Z / GRID), math.floor(maxV.Z / GRID) do
			local k = key(gx, gz)
			grid[k] = grid[k] or {}
			table.insert(grid[k], piece)
		end
	end
end

local function partsOf(root: Instance)
	local list = {}
	if root:IsA("BasePart") then
		table.insert(list, root)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

local function scan(arena: Instance)
	table.clear(pieces)
	table.clear(grid)
	for _, m in arena:GetDescendants() do
		if m:IsA("Model") and m:GetAttribute("Breakable") == true then
			if m:GetAttribute("PieceMode") == "parts" then
				for _, p in m:GetChildren() do
					if p:IsA("BasePart") and p:GetAttribute("Toughness") then
						addPiece(partsOf(p), p:GetAttribute("Toughness"))
					end
				end
			else
				-- a breakable model inside another breakable model is its own piece; skip nested ones here
				local parts = {}
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						local owner = d:FindFirstAncestorWhichIsA("Model")
						if owner == m then
							table.insert(parts, d)
						end
					end
				end
				addPiece(parts, m:GetAttribute("Toughness"))
			end
		end
	end
end

-- candidate pieces near a box from lo to hi (world)
local function near(lo: Vector3, hi: Vector3)
	local out, seen = {}, {}
	for gx = math.floor(lo.X / GRID), math.floor(hi.X / GRID) do
		for gz = math.floor(lo.Z / GRID), math.floor(hi.Z / GRID) do
			local list = grid[key(gx, gz)]
			if list then
				for _, pc in list do
					if not seen[pc] and not pc.broken then
						seen[pc] = true
						table.insert(out, pc)
					end
				end
			end
		end
	end
	return out
end

-- distance from a world point to the nearest point of a part's box
local function distToPart(p: BasePart, at: Vector3): number
	local lp = p.CFrame:PointToObjectSpace(at)
	local h = p.Size / 2
	local c = Vector3.new(math.clamp(lp.X, -h.X, h.X), math.clamp(lp.Y, -h.Y, h.Y), math.clamp(lp.Z, -h.Z, h.Z))
	return (lp - c).Magnitude
end

local function powerOf(radius: number): number
	if radius < CFG.SmallRadius then
		return 1
	elseif radius < CFG.BigRadius then
		return 2
	end
	return 3
end

---------------------------------------------------------------------------------------------------
-- breaking and growing back
---------------------------------------------------------------------------------------------------
local function occupied(pc): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = Targets.all()
	for _, p in pc.parts do
		if pc.saved[p][2] and #workspace:GetPartsInPart(p, params) > 0 then
			return true
		end
	end
	return false
end

local function restore(pc)
	if occupied(pc) then
		task.delay(CFG.RetryEvery, restore, pc)
		return
	end
	pc.broken = false
	for p, s in pc.saved do
		if p.Parent then
			p.Transparency, p.CanCollide, p.CanQuery = s[1], s[2], s[3]
			for _, d in p:GetChildren() do
				if d:IsA("Light") or d:IsA("ParticleEmitter") then
					d.Enabled = true
				end
			end
		end
	end
	Remotes.ArenaBreak:FireAllClients("regrow", pc.parts)
end

local function breakPiece(pc, from: Vector3?)
	if pc.broken then
		return
	end
	pc.broken = true
	-- tell players which of its parts were visible, so their computers can smash exactly those
	local shown = {}
	for _, p in pc.parts do
		if pc.saved[p][1] < 1 then
			table.insert(shown, p)
		end
	end
	Remotes.ArenaBreak:FireAllClients("break", shown, from or pc.center)
	for p in pc.saved do
		p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
		for _, d in p:GetChildren() do
			if d:IsA("Light") or d:IsA("ParticleEmitter") then
				d.Enabled = false
			end
		end
	end
	task.delay(CFG.RespawnMin + math.random() * (CFG.RespawnMax - CFG.RespawnMin), restore, pc)
end

-- break every piece touched by a sphere
function ArenaBreak.sphere(center: Vector3, radius: number, power: number?)
	power = power or powerOf(radius)
	local reach = Vector3.one * (radius + 1)
	for _, pc in near(center - reach, center + reach) do
		if pc.toughness <= power and (pc.center - center).Magnitude <= radius + pc.radius then
			for _, p in pc.parts do
				if pc.saved[p][1] < 1 and distToPart(p, center) <= radius then
					breakPiece(pc, center)
					break
				end
			end
		end
	end
end

-- break every piece touched by a box (a wall rising, a crashing wall)
function ArenaBreak.box(cf: CFrame, size: Vector3, power: number?)
	power = power or powerOf(math.min(size.X, size.Y, size.Z) / 2 + math.max(size.X, size.Z) / 4)
	local r = size.Magnitude / 2
	local reach = Vector3.one * (r + 1)
	local half = size / 2
	for _, pc in near(cf.Position - reach, cf.Position + reach) do
		if pc.toughness <= power then
			for _, p in pc.parts do
				local lp = cf:PointToObjectSpace(p.Position)
				local ph = p.Size / 2
				local m = math.min(ph.X, ph.Y, ph.Z)
				if math.abs(lp.X) <= half.X + m and math.abs(lp.Y) <= half.Y + m and math.abs(lp.Z) <= half.Z + m then
					breakPiece(pc, cf.Position)
					break
				end
			end
		end
	end
end

-- break every piece touched by a fat line (dash trail, laser, beam)
function ArenaBreak.line(a: Vector3, b: Vector3, radius: number, power: number?)
	power = power or powerOf(radius)
	local lo = a:Min(b) - Vector3.one * (radius + 1)
	local hi = a:Max(b) + Vector3.one * (radius + 1)
	local ab = b - a
	local len2 = math.max(ab:Dot(ab), 1e-6)
	for _, pc in near(lo, hi) do
		if pc.toughness <= power then
			for _, p in pc.parts do
				local t = math.clamp((p.Position - a):Dot(ab) / len2, 0, 1)
				if distToPart(p, a + ab * t) <= radius then
					breakPiece(pc, a + ab * t)
					break
				end
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- 1. spells: read the effect messages the server sends anyway
---------------------------------------------------------------------------------------------------
local origin = Config.Arena.Origin
local bMin, bMax = origin + Config.Arena.Bounds.Min, origin + Config.Arena.Bounds.Max
local function inArena(v: Vector3?): boolean
	return typeof(v) == "Vector3"
		and v.X >= bMin.X
		and v.X <= bMax.X
		and v.Y >= bMin.Y
		and v.Y <= bMax.Y
		and v.Z >= bMin.Z
		and v.Z <= bMax.Z
end

local function spellRadius(spellId): number
	local spell = spellId and Config.Spells.List[spellId]
	if type(spell) == "table" then
		if type(spell.Explode) == "table" and spell.Explode.Radius then
			return spell.Explode.Radius
		end
		if type(spell.HitRadius) == "number" then
			return math.max(spell.HitRadius + 0.5, CFG.PointRadius)
		end
	end
	return CFG.PointRadius
end

local function onFx(kind, data)
	if type(data) ~= "table" or ignore[kind] or data.warning then
		return
	end
	if type(kind) == "string" and (kind:sub(-4) == "Cast" or kind:sub(-6) == "Charge") then
		return
	end
	if typeof(data.cframe) == "CFrame" and typeof(data.size) == "Vector3" then
		if inArena(data.cframe.Position) then
			ArenaBreak.box(data.cframe, data.size)
		end
	elseif typeof(data.point) == "Vector3" then
		if inArena(data.point) then
			local r = if type(data.radius) == "number" then data.radius else spellRadius(data.spell)
			ArenaBreak.sphere(data.point, r)
		end
	elseif typeof(data.from) == "Vector3" and typeof(data.to) == "Vector3" then
		if inArena(data.from) or inArena(data.to) then
			ArenaBreak.line(
				data.from,
				data.to,
				if type(data.width) == "number" then data.width / 2 + 1 else CFG.LineRadius
			)
		end
	end
end

local function wrapSpellFx()
	local real = Remotes.SpellFx
	if type(real) == "table" then
		return -- already wrapped
	end
	Remotes.SpellFx = setmetatable({
		FireAllClients = function(_, kind, data, ...)
			local ok, err = pcall(onFx, kind, data)
			if not ok then
				warn("[ArenaBreak] " .. tostring(err))
			end
			real:FireAllClients(kind, data, ...)
		end,
		FireClient = function(_, ...)
			real:FireClient(...)
		end,
	}, {
		__index = real,
	})
end

---------------------------------------------------------------------------------------------------
-- 2. bodies flung into things
---------------------------------------------------------------------------------------------------
local function watchBodies()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.06 then
			return
		end
		acc = 0
		for _, char in Targets.all() do
			local root = Targets.root(char)
			if root and inArena(root.Position) then
				local v = root.AssemblyLinearVelocity
				local flat = Vector3.new(v.X, 0, v.Z).Magnitude
				if flat >= CFG.BodySpeed1 then
					local power = if flat >= CFG.BodySpeed3 then 3 elseif flat >= CFG.BodySpeed2 then 2 else 1
					-- look a little ahead along the way the body is flying
					ArenaBreak.sphere(root.Position + v.Unit * 1.5, CFG.BodyRadius, power)
				end
			end
		end
	end)
end

function ArenaBreak.rescan()
	local arena = workspace:FindFirstChild("Arena")
	if arena then
		scan(arena)
	end
	return #pieces
end

function ArenaBreak.start()
	wrapSpellFx()
	task.spawn(function()
		local arena = workspace:WaitForChild("Arena", 30)
		if arena then
			scan(arena)
		end
	end)
	watchBodies()
end

return ArenaBreak
