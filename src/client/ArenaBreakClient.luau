-- Draws arena breaking (server: server/ArenaBreak.luau). Only looks: the server already made the piece invisible
-- and non-solid (and solid again when it grows back).
--
-- How a smash looks (owner 2026-12-12: "make it look like the block gets smashed", then "a wall just disappears,
-- make sure everything has proper detailed breaking"):
--   1. every part of the piece is cut into fragments that fill its own shape (boxes cut on uneven lines; round
--      parts like pillars keep only the fragments inside the round; sloped parts only those under the slope), same
--      colour and material, thin cracks between them, so for a split second you see it crack apart where it stood
--   2. no part ever just vanishes: a piece with many parts (a wall, a bamboo clump) gives each part fewer, bigger
--      fragments, and a tiny part falls as one chunk
--   3. the fragments burst away from the hit: near the impact they fly hard and spin, the far side crumbles and
--      drops; they tumble and bounce on the ground
--   4. dust and grit in the piece's colour, a sound that fits what broke (stone, wood, leaves), a small shake for
--      big pieces
--   5. after a few seconds the fragments sink and shrink away; when too many are lying around, the oldest go first,
--      so a new break always gets its fragments
-- When a piece grows back it fades in with a little dust.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Common = require(script.Parent.Fx.Common)

local CFG = Config.Arena.Break
local ArenaBreakClient = {}

local folder
local lying = {} -- live fragments, oldest first: { part, bornAt }
local recent = {} -- when each fragment of the last moment was made (os.clock), to size a big burst
local LIGHT = PhysicalProperties.new(0.35, 0.6, 0.15) -- light fragments: they bounce a little and never shove a player

-- which break sound each material uses (anything not listed sounds like stone)
local KIND = {
	[Enum.Material.Wood] = "PropBreakWood",
	[Enum.Material.WoodPlanks] = "PropBreakWood",
	[Enum.Material.Grass] = "PropBreakLeaf",
	[Enum.Material.LeafyGrass] = "PropBreakLeaf",
}

-- parts that are wood whatever their material (bamboo stalks are smooth plastic); a whole prop can also say
-- which sound it makes with a BreakSound attribute (the torii is painted wood built from smooth plastic)
local NAME_KIND = { Stalk = "PropBreakWood", Node = "PropBreakWood" }

-- a slam can break 30 pieces at once: only the first few break sounds of each kind (stone, wood, leaves) in a short
-- window play, so it is one loud crash and not 30 stacked ones, and a tree in the blast is still heard over the rocks
local soundTimes = {}
local function playBreakSound(name: string, at: Vector3)
	local now = os.clock()
	local times = soundTimes[name]
	if not times then
		times = {}
		soundTimes[name] = times
	end
	while times[1] and now - times[1] > CFG.BreakSoundWindow do
		table.remove(times, 1)
	end
	if #times >= CFG.MaxBreakSounds then
		return
	end
	table.insert(times, now)
	Common.sound(name, at)
end

local function rand(a, b)
	return a + math.random() * (b - a)
end

-- uneven cut lines across one side, so it does not look like a perfect grid
local function lines(n, len)
	local out = { -len / 2 }
	for i = 1, n - 1 do
		table.insert(out, -len / 2 + len * (i / n + rand(-0.12, 0.12) / n))
	end
	table.insert(out, len / 2)
	return out
end

-- does a point (in the part's own space) lie inside its real shape?
local function inside(src: BasePart, c: Vector3, s: Vector3): boolean
	if src:IsA("WedgePart") then
		-- tall at the back (+Z), sloping down to the front (-Z)
		return (c.Y + s.Y / 2) / s.Y <= (c.Z + s.Z / 2) / s.Z + 0.15
	elseif src:IsA("Part") then
		if src.Shape == Enum.PartType.Cylinder then
			local r = math.min(s.Y, s.Z) / 2
			return c.Y * c.Y + c.Z * c.Z <= r * r * 1.1
		elseif src.Shape == Enum.PartType.Ball then
			local r = math.min(s.X, s.Y, s.Z) / 2
			return c.Magnitude <= r * 1.1
		end
	end
	return true
end

-- cut one part into about `want` fragments that fill its shape; returns { { cf, size } }
local function fracture(src: BasePart, want: number)
	local s = src.Size
	local round = src:IsA("Part") and src.Shape ~= Enum.PartType.Block
	-- start from about one fragment per `frag` studs and grow the fragments until the count fits `want`
	local frag = math.clamp((s.X * s.Y * s.Z) ^ 0.33 * 0.5, 0.9, 3.2)
	local nx, ny, nz
	for _ = 1, 8 do
		nx = math.clamp(math.floor(s.X / frag + 0.5), 1, 4)
		ny = math.clamp(math.floor(s.Y / frag + 0.5), 1, 4)
		nz = math.clamp(math.floor(s.Z / frag + 0.5), 1, 4)
		if nx * ny * nz <= want then
			break
		end
		frag *= 1.35
	end
	if round then
		-- a round part needs at least 2 cuts across, or its only fragment would be a square box
		ny, nz = math.max(ny, 2), math.max(nz, 2)
	end
	local lx, ly, lz = lines(nx, s.X), lines(ny, s.Y), lines(nz, s.Z)
	local list = {}
	for i = 1, nx do
		for j = 1, ny do
			for k = 1, nz do
				local a = Vector3.new(lx[i], ly[j], lz[k])
				local b = Vector3.new(lx[i + 1], ly[j + 1], lz[k + 1])
				local c = (a + b) / 2
				local size = (b - a) - Vector3.one * 0.06 -- the crack between fragments
				if inside(src, c, s) and size.X > 0.1 and size.Y > 0.1 and size.Z > 0.1 then
					if round then
						size *= 0.92 -- a little smaller, so the corners don't poke outside the round
					end
					table.insert(list, { src.CFrame * CFrame.new(c), size })
				end
			end
		end
	end
	if #list == 0 then
		-- very thin or odd part: it falls as one chunk
		table.insert(list, { src.CFrame, s * 0.95 })
	end
	return list
end

local function fade(p: BasePart)
	if not p.Parent or p:GetAttribute("Fading") then
		return
	end
	p:SetAttribute("Fading", true)
	p.Anchored = true
	local t = rand(0.5, 0.8)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = p.Size * 0.25,
		CFrame = p.CFrame - Vector3.new(0, p.Size.Y * 0.4, 0),
		Transparency = 1,
	}):Play()
	task.delay(t + 0.05, function()
		p:Destroy()
	end)
end

-- keep room: when too many fragments lie around, the oldest ones sink away now. Fragments younger than
-- CFG.FragmentMinAge are never cleared, so a big slam never removes its own rubble the moment it lands
local function makeRoom(n: number)
	local now = os.clock()
	local keep = {}
	for _, e in lying do
		if e[1].Parent and not e[1]:GetAttribute("Fading") then
			table.insert(keep, e)
		end
	end
	lying = keep
	while #lying > 0 and #lying + n > CFG.MaxDebris and now - lying[1][2] >= CFG.FragmentMinAge do
		fade(table.remove(lying, 1)[1])
	end
end

-- how much of the fragment budget a new break gets: full when nothing else is breaking, less (bigger chunks)
-- when a slam is breaking a lot at once, so one huge blast stays about MaxDebris fragments in total
local function burstFactor(): number
	local now = os.clock()
	while recent[1] and now - recent[1] > CFG.FragmentMinAge do
		table.remove(recent, 1)
	end
	return math.clamp(1 - #recent / CFG.MaxDebris, CFG.MinBurstShare, 1)
end

local function smashPart(src: BasePart, from: Vector3, want: number, power: number)
	local frags = fracture(src, want)
	makeRoom(#frags)
	local made = {}
	local leafy = src.Material == Enum.Material.Grass or src.Material == Enum.Material.LeafyGrass
	for _, f in frags do
		local p = Instance.new("Part")
		p.Name = "Fragment"
		p.Anchored = true
		p.CFrame = f[1]
		p.Size = f[2]
		p.Color = src.Color
		p.Material = src.Material
		p.MaterialVariant = src.MaterialVariant
		p.Reflectance = src.Reflectance
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = f[2].Magnitude > 1.5
		p.CustomPhysicalProperties = LIGHT
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = folder
		table.insert(lying, { p, os.clock() })
		table.insert(recent, os.clock())
		table.insert(made, p)
	end
	-- a beat where the piece stands cracked, then it bursts
	task.delay(0.05, function()
		for _, p in made do
			if p.Parent and not p:GetAttribute("Fading") then
				local off = p.Position - from
				local d = off.Magnitude
				local dir = if d > 0.05 then off / d else Vector3.yAxis
				-- close to the hit: thrown hard; far side: mostly crumbles and drops
				local near = math.clamp(1 - d / (src.Size.Magnitude + 2), 0.15, 1)
				local speed = (6 + 22 * near) * (0.7 + 0.25 * power) * rand(0.75, 1.25)
				if leafy then
					speed *= 0.6
				end
				p.Anchored = false
				p.AssemblyLinearVelocity = dir * speed + Vector3.new(rand(-3, 3), rand(4, 10) * near + 2, rand(-3, 3))
				p.AssemblyAngularVelocity = Vector3.new(rand(-1, 1), rand(-1, 1), rand(-1, 1)) * (6 + 14 * near)
				task.delay(CFG.DebrisLife + rand(0, 1.2), fade, p)
			end
		end
	end)
end

local function onBreak(parts, from: Vector3)
	if type(parts) ~= "table" then
		return
	end
	local visible = {}
	local volume = 0
	for _, p in parts do
		if typeof(p) == "Instance" and p:IsA("BasePart") and p.Size.Magnitude > 0.4 then
			table.insert(visible, p)
			volume += p.Size.X * p.Size.Y * p.Size.Z
		end
	end
	if #visible == 0 then
		return
	end
	table.sort(visible, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	-- share the fragment budget by size, but every part gets at least one (a chunk), so nothing just vanishes
	local power = math.clamp(volume ^ 0.33 / 3, 1, 3)
	local budget = math.max(CFG.FragmentsPerBreak * burstFactor(), #visible)
	for _, p in visible do
		local v = p.Size.X * p.Size.Y * p.Size.Z
		local want = math.clamp(math.floor(budget * v / volume + 0.5), 1, CFG.MaxFragmentsPerPart)
		smashPart(p, from, want, power)
	end
	-- dust and grit at the piece, coloured like it
	local big = visible[1]
	local centre = big.Position
	local _, att = Common.anchor(CFrame.lookAt(centre, centre + (centre - from).Unit), 2.5)
	local dust = big.Color:Lerp(Color3.fromRGB(205, 198, 186), 0.55)
	Common.smoke(att, math.clamp(#visible * 2, 4, 14), dust, {
		Size = Common.nseq({ { 0, 1.2 }, { 1, 4 + power * 1.5 } }),
		Speed = NumberRange.new(3, 9),
		Lifetime = NumberRange.new(0.7, 1.4),
	})
	Common.rocks(att, math.clamp(math.floor(volume ^ 0.33 * 3), 4, 16), big.Color, {
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0.3 } }),
		Speed = NumberRange.new(12, 26),
		SpreadAngle = Vector2.new(70, 70),
	})
	-- the sound fits what broke: the biggest share of stone, wood or leaves plays, and a second kind joins in when
	-- it is a real part of the piece (a tree: wood snap + leaf crunch; a mossy rock: just rock). Leaf crowns are big
	-- airy boxes, so they count for less than their size
	local share = { PropBreak = 0, PropBreakWood = 0, PropBreakLeaf = 0 }
	local total = 0
	for _, p in visible do
		local owner = p:FindFirstAncestorWhichIsA("Model")
		local kind = (owner and owner:GetAttribute("BreakSound"))
			or NAME_KIND[p.Name]
			or KIND[p.Material]
			or "PropBreak"
		local v = p.Size.X * p.Size.Y * p.Size.Z * (kind == "PropBreakLeaf" and CFG.LeafSoundWeight or 1)
		share[kind] += v
		total += v
	end
	local order = { "PropBreak", "PropBreakWood", "PropBreakLeaf" }
	table.sort(order, function(a, b)
		return share[a] > share[b]
	end)
	playBreakSound(order[1], centre)
	if share[order[2]] >= total * CFG.SecondSoundShare then
		playBreakSound(order[2], centre)
	end
	-- a big stone piece (a wall, a boulder, a pillar) also rumbles as its rubble falls
	if share.PropBreak >= CFG.RubbleVolume then
		playBreakSound("PropBreakRubble", centre)
	end
	if volume > 80 then
		Common.shake(0.25 * math.min(volume / 200, 1.5), 0.25, centre, 45)
	end
end

local function onRegrow(parts)
	if type(parts) ~= "table" then
		return
	end
	local first
	for _, p in parts do
		if typeof(p) == "Instance" and p:IsA("BasePart") then
			first = first or p
			p.LocalTransparencyModifier = 1
			TweenService:Create(p, TweenInfo.new(CFG.RegrowTime), { LocalTransparencyModifier = 0 }):Play()
		end
	end
	if first then
		local _, att = Common.anchor(CFrame.new(first.Position), 1.5)
		Common.smoke(att, 3, first.Color:Lerp(Color3.new(1, 1, 1), 0.5), { Speed = NumberRange.new(1, 3) })
	end
end

function ArenaBreakClient.start()
	folder = Instance.new("Folder")
	folder.Name = "ArenaDebris"
	folder.Parent = workspace
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ArenaBreak")
	remote.OnClientEvent:Connect(function(what, parts, from)
		if what == "break" then
			onBreak(parts, if typeof(from) == "Vector3" then from else Vector3.zero)
		elseif what == "regrow" then
			onRegrow(parts)
		end
	end)
end

return ArenaBreakClient
