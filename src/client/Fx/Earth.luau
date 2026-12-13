-- Earth: the shared look of every Earth spell (Phase C, Docs/VfxReference/PHASE_C_BRIEF.md), and the Rock Pillar
-- entry points the dispatcher calls (Fx/init.luau: PillarCast -> Earth.warn, PillarRise -> Earth.rise; the look
-- itself is in Fx/RockPillar.luau).
--
-- Earth's colour language (look rules, VFX_OVERHAUL_PLAN.md section 1): heavy real rock in the ground's own colour
-- (the dark neighbour), with a warm molten energy in its cracks as the bright core: white-hot -> gold -> amber ->
-- a dark ember red-brown -> cold. Dust is a pale warm grey, lit by nothing (self-lit, so it reads under the world
-- dim and on dark floors).
--
-- Building blocks (all on Kit.every, the kit's one shared frame loop):
--   Earth.cool(parts, el, opts)          Neon parts cool white -> gold -> amber -> ember (molten seams, cracks)
--   Earth.rockWithCore(name, coreName, cf, size, look, el, opts)  a Blender rock + its molten core (same box)
--   Earth.debris(pos, normal, n, opts)   real rocks thrown out that fall, BOUNCE, roll to a stop, then sink
--   Earth.drop(part, vel, opts)          the same for a part that already exists (a crumbling arm, a lump)
--   Earth.crackRun(from, dir, len, el, opts) / Earth.cracksOut(...)  sharp glowing crack lines racing out
--   Earth.dustRoll(pos, normal, radius, opts)  DustBurst rolling out low along the ground to a radius
--   Earth.dustColumn(pos, normal, size, opts)  a DustBurst kick thrown up
--   Earth.struck(center, radius, caster, el, race)  hit overlay on the bodies in an area as the shock reaches them
--   Earth.sink(part, delay, time)        leftovers sink back into the ground

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Earth = {}

local WHITE = Color3.new(1, 1, 1)
Earth.EMBER = Color3.fromRGB(92, 40, 16) -- a crack that has nearly cooled: a dim ember (no longer Neon by then)
Earth.ASH = Color3.fromRGB(34, 26, 22) -- a cold crack: dark, almost the groove's colour
Earth.DUST = Color3.fromRGB(196, 182, 160) -- pale warm dust
Earth.SOIL = Color3.fromRGB(74, 58, 44)
Earth.ROCK = Color3.fromRGB(146, 132, 114) -- warm sandy-grey stone: reads on dark floors and in the dimmed world
Earth.ROCK_LOOK = { color = Earth.ROCK, material = Enum.Material.Rock }

local ROCKS = { "Rock1", "Rock2", "Rock3", "Rock4" }
local CHUNKS = { "BoulderChunk1", "BoulderChunk2", "BoulderChunk3" }

-- ===== Rock Pillar (called by Fx/init.luau) =====

-- Pillar-Form spells with their own look (Phase E Rares): spell id -> module in Fx with warn(data) and rise(data).
-- Every other Pillar spell draws as Rock Pillar.
local PillarOwn: { [string]: string } = {
	Sinkhole = "Sinkhole",
	Crystal = "Crystal",
	Eclipse = "Eclipse",
	HealingSpring = "HealingSpring",
	Glacier = "Glacier", -- Rare: Frost + Earth
}

function Earth.warn(data)
	require(script.Parent[PillarOwn[data.spell] or "RockPillar"]).warn(data)
end

function Earth.rise(data)
	require(script.Parent[PillarOwn[data.spell] or "RockPillar"]).rise(data)
end

-- ===== helpers =====

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end
Earth.randomUnit = randomUnit

local function flatUnit(v: Vector3, fallback: Vector3?): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else (fallback or Vector3.zAxis)
end
Earth.flat = flatUnit

-- The ground under a point (skips bodies and effects), or nil.
function Earth.ground(pos: Vector3, reach: number?)
	return Kit.findGround(pos, Vector3.yAxis, reach or 8)
end

-- The rock that comes out of this ground: its material and colour (grass and sand give their rock underneath).
function Earth.rockLook(look): (Enum.Material, Color3)
	local mat = Enum.Material.Rock
	local m = look and look.material
	if m == Enum.Material.Sand or m == Enum.Material.Sandstone then
		mat = Enum.Material.Sandstone
	elseif m == Enum.Material.Basalt or m == Enum.Material.Granite or m == Enum.Material.Slate then
		mat = m
	end
	-- the ground's colour only tints it, and only a natural one (not a dark or saturated arena floor): the rock
	-- must read as heavy pale stone with the gold glowing out of it (Phase C review: dark rock vanished)
	local col = Earth.ROCK
	local c: Color3? = look and look.color
	if c then
		local _, sat, val = c:ToHSV()
		if sat < 0.35 and val > 0.3 then
			col = Earth.ROCK:Lerp(c, 0.35)
		end
	end
	return mat, col
end

-- The colour of a molten crack `k` of the way through its cooling (0 = just opened, 1 = cold).
function Earth.coolColor(el, k: number, dark: Color3?): Color3
	if k < 0.08 then
		return WHITE:Lerp(el.Core, k / 0.08)
	elseif k < 0.28 then
		return el.Core:Lerp(el.Secondary, (k - 0.08) / 0.2)
	elseif k < 0.5 then
		return el.Secondary:Lerp(el.Light, (k - 0.28) / 0.22)
	elseif k < 0.7 then
		return el.Light:Lerp(Earth.EMBER, (k - 0.5) / 0.2)
	end
	return Earth.EMBER:Lerp(dark or Earth.ASH, (k - 0.7) / 0.3)
end

-- Neon parts cooling white -> gold -> amber -> ember over opts.time (default 1.6) after opts.hold (default 0.05).
-- opts.follow: a part whose CFrame and Size they copy every frame (a molten core inside a moving rock).
-- opts.dark: the colour they end at (default Earth.ASH; they stay at it until destroyed). Past 60 % of the cooling
-- they stop being Neon (a Neon ember reads as a red laser), and a core inside a rock (follow) hides once cold.
-- Returns a handle: reheat() flashes them white-hot again and restarts the cooling; stop().
function Earth.cool(parts: { BasePart }, el, opts: any?)
	local o = opts or {}
	local time = o.time or 1.6
	local hold = o.hold or 0.05
	local t0 = os.clock()
	local stopped = false
	local handle = {}
	function handle.reheat(newTime: number?)
		t0 = os.clock()
		hold = 0.04
		time = newTime or time
	end
	function handle.stop()
		stopped = true
	end
	for _, p in ipairs(parts) do
		p.Material = Enum.Material.Neon
		p.Color = WHITE
	end
	Kit.every(function()
		if stopped then
			return false
		end
		local alive = false
		local k = math.clamp((os.clock() - t0 - hold) / time, 0, 1)
		local c = Earth.coolColor(el, k, o.dark)
		local mat = if k < 0.6 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local f: BasePart? = o.follow
		for _, p in ipairs(parts) do
			if p.Parent then
				alive = true
				p.Color = c
				if p.Material ~= mat then
					p.Material = mat
				end
				if f then
					if not f.Parent then
						p:Destroy()
					else
						p.CFrame = f.CFrame
						p.Size = f.Size * (o.inset or 1)
						p.Transparency = if k >= 1 then 1 else f.Transparency
					end
				end
			end
		end
		return alive
	end)
	return handle
end

local INSET = 0.94 -- core size / rock size

-- A Blender rock with its molten core inside (meshes from Tools/VfxMeshes/vfxkit_c_earth.py: both have the same
-- box, so both get the same CFrame and Size). look: Ground.find result (rock colour / material). Returns
-- rock, core, cooling handle; rock may be a plain block if the kit is missing; core may be nil.
function Earth.rockWithCore(name: string, coreName: string, cf: CFrame, size: Vector3, look, el, opts: any?)
	local mat, col = Earth.rockLook(look)
	local rock = Mesh.clone(name, { Material = mat, Color = col, CFrame = cf })
	if rock then
		rock.Size = size
	else
		rock = Common.part({ Size = size, CFrame = cf, Material = mat, Color = col }) :: any
	end
	rock.CastShadow = true
	local core = Mesh.clone(coreName, { Material = Enum.Material.Neon, Color = WHITE, CFrame = cf })
	local handle = nil
	if core then
		-- a touch smaller than the rock, so the glow shows only in the seams (not as a white box over it)
		core.Size = size * INSET
		handle = Earth.cool({ core }, el, {
			follow = rock,
			inset = INSET,
			time = (opts and opts.cool) or 1.8,
			hold = 0.03,
		})
	end
	return rock, core, handle
end

-- ===== flying debris that bounces and settles =====

local function groundParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list: { Instance } = { Common.Folder }
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(list, plr.Character)
		end
	end
	params.FilterDescendantsInstances = list
	return params
end

local G = 110

-- Simulate one part: flies, falls, bounces (up to 3 times, losing speed), rolls to a stop on the ground, lies
-- there `rest` seconds, then sinks into the ground and is destroyed. opts: rest (default 1.2), spin (Vector3
-- rad/s), gravity, bounce (0..1, default 0.38), sink (seconds, default 0.6), hot (an el: it cools from molten).
function Earth.drop(part: BasePart, vel: Vector3, opts: any?)
	local o = opts or {}
	local params = groundParams()
	local spin: Vector3 = o.spin or randomUnit() * (6 + math.random() * 8)
	local gravity = o.gravity or G
	local rest = o.rest or 1.2
	local bounce = o.bounce or 0.38
	local sinkTime = o.sink or 0.6
	local half = math.min(part.Size.X, part.Size.Y, part.Size.Z) * 0.45
	local pos = part.Position
	local rot = part.CFrame.Rotation
	local bounces = 0
	local settledAt: number? = nil
	local sinkFrom: CFrame? = nil
	local age = 0
	if o.hot then
		Earth.cool({ part }, o.hot, { time = o.coolTime or 1.4 })
	end
	Kit.every(function(dt: number)
		if not part.Parent then
			return false
		end
		age += dt
		if settledAt then
			local t = age - settledAt
			if t < rest then
				return true
			end
			sinkFrom = sinkFrom or part.CFrame
			local k = math.clamp((t - rest) / sinkTime, 0, 1)
			part.CFrame = (sinkFrom :: CFrame) - Vector3.new(0, half * 2.4 * k * k, 0)
			if k >= 1 then
				part:Destroy()
				return false
			end
			return true
		end
		vel -= Vector3.new(0, gravity * dt, 0)
		local step = vel * dt
		if vel.Y < 0 then
			local hit = workspace:Raycast(pos, step + Vector3.new(0, -half, 0), params)
			if hit then
				pos = hit.Position + hit.Normal * half
				bounces += 1
				if bounces >= 3 or math.abs(vel.Y) < 12 then
					-- it rolls a little, then lies still
					settledAt = age
					local roll = flatUnit(vel, Vector3.xAxis)
					part.CFrame = CFrame.new(pos + roll * 0.25) * rot
					return true
				end
				vel = Vector3.new(vel.X * 0.55, -vel.Y * bounce, vel.Z * 0.55)
				spin *= 0.6
				if o.onBounce and bounces == 1 then
					o.onBounce(hit.Position, hit.Normal)
				end
				return true
			end
		end
		pos += step
		rot = rot * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
		part.CFrame = CFrame.new(pos) * rot
		if age > 6 then
			part:Destroy()
			return false
		end
		return true
	end)
end

-- Throw n real rocks out of the ground at pos. opts:
--   look (ground look: colour / material), size { min, max } studs (default {0.5, 1.2}), chunks (true: big
--   BoulderChunk pieces), dir (Vector3: thrown mostly this way), speed { min, max } (sideways, default {8, 22}),
--   up { min, max } (default {22, 40}), hot (n of them are molten EmberChunks cooling, default 0), el (for hot),
--   rest (seconds lying on the ground, default 1.1), dust (true: a small dust kick where each first lands), budget
function Earth.debris(pos: Vector3, normal: Vector3, n: number, opts: any?)
	local o = opts or {}
	local lod = if o.budget then o.budget.lod else Kit.budget.lod(pos)
	local count = math.max(1, math.floor(n * lod + 0.5))
	local mat, col = Earth.rockLook(o.look)
	local smin, smax = (o.size and o.size[1]) or 0.5, (o.size and o.size[2]) or 1.2
	local vmin, vmax = (o.speed and o.speed[1]) or 8, (o.speed and o.speed[2]) or 22
	local umin, umax = (o.up and o.up[1]) or 22, (o.up and o.up[2]) or 40
	local hotN = math.min(o.hot or 0, count)
	for i = 1, count do
		local hot = i <= hotN
		local name = if hot
			then "EmberChunk"
			elseif o.chunks then CHUNKS[math.random(1, #CHUNKS)]
			else ROCKS[math.random(1, #ROCKS)]
		local p = Mesh.clone(name, { Material = mat, Color = col:Lerp(Color3.new(0, 0, 0), math.random() * 0.2) })
		if p then
			local s = smin + math.random() * (smax - smin)
			if hot then
				s *= 0.6
			end
			p.Size = p.Size * (s / math.max(p.Size.X, p.Size.Y, p.Size.Z))
			p.CastShadow = not hot
			p.CFrame = CFrame.new(pos + normal * (0.4 + s * 0.5)) * Mesh.randomTurn()
			local out = if o.dir
				then (o.dir + randomUnit() * 0.6)
				else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			out = flatUnit(out, Vector3.xAxis)
			local vel = out * (vmin + math.random() * (vmax - vmin)) + normal * (umin + math.random() * (umax - umin))
			Earth.drop(p, vel, {
				rest = (o.rest or 1.1) + math.random() * 0.5,
				hot = if hot then o.el else nil,
				onBounce = if o.dust and i % 2 == 0
					then function(at: Vector3, nn: Vector3)
						Kit.flipBurst(at + nn * 0.3, "DustBurst", 1, {
							Color = ColorSequence.new(Earth.DUST),
							Size = Common.nseq({ { 0, s * 1.2 }, { 1, s * 3 } }),
							Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
							Speed = NumberRange.new(0.5, 2),
							Lifetime = NumberRange.new(0.6, 0.9),
							LightInfluence = 0,
						}, { lod = lod })
					end
					else nil,
			})
		end
	end
end

-- ===== sharp crack lines racing out =====

-- One jagged glowing crack from `from` along `dir` (flattened onto the ground), `len` studs long, drawn in
-- `time` seconds: a razor-thin molten line (white-hot, cooling gold -> amber -> ember) in a dark groove a little
-- wider, following the ground. It cools over opts.cool (default 1.4), then thins out; the groove stays opts.life
-- (default 2.6) and fades. opts: width (default 0.18), twigs (chance per step of a short side branch, default
-- 0.35), depth (internal), budget.
function Earth.crackRun(from: Vector3, dir: Vector3, len: number, el, opts: any?)
	local o = opts or {}
	local fwd = flatUnit(dir, Vector3.zAxis)
	local side = fwd:Cross(Vector3.yAxis)
	local steps = math.max(2, math.floor(len / 1.4 + 0.5))
	local segLen = len / steps
	local width = o.width or 0.18
	local time = o.time or 0.25
	local prev = from
	local wobble = 0
	local twigs = o.twigs or 0.35
	local depth = o.depth or 0
	for s = 1, steps do
		wobble = math.clamp(wobble + (math.random() - 0.5) * 0.9, -0.8, 0.8)
		local q = from + fwd * segLen * s + side * wobble * segLen * 0.6
		local g = Earth.ground(q + Vector3.new(0, 1.5, 0), 5)
		if g then
			q = g.position
		end
		local a, b = prev, q
		prev = q
		local thin = 1 - 0.55 * (s / steps) -- thinner toward its tip
		task.delay(time * (s - 1) / steps, function()
			local d = b - a
			if d.Magnitude < 0.05 then
				return
			end
			local mid = (a + b) / 2
			local cf = CFrame.lookAt(mid, mid + d)
			local grooveCol = if g then g.color:Lerp(Color3.new(0, 0, 0), 0.72) else Earth.SOIL
			local groove = Common.part({
				Size = Vector3.new(width * 3 * thin, 0.05, d.Magnitude + width),
				CFrame = cf + Vector3.new(0, 0.03, 0),
				Material = Enum.Material.SmoothPlastic,
				Color = grooveCol,
			})
			local line = Common.part({
				Size = Vector3.new(width * thin, 0.07, d.Magnitude + width * 0.5),
				CFrame = cf + Vector3.new(0, 0.05, 0),
				Color = WHITE,
			})
			-- white -> gold -> dim ember -> dark, thinning as it cools (never a lingering red line)
			local cool = o.cool or 1.4
			Earth.cool({ line }, el, { time = cool })
			Kit.fade(line, cool * 0.6, { delay = cool * 0.45, thin = "X" })
			Kit.fade(groove, 0.6, { delay = o.life or 2.6, thin = "X" })
		end)
		if depth == 0 and s < steps and math.random() < twigs then
			local tdir = (fwd + side * (if math.random() < 0.5 then -1 else 1) * (0.7 + math.random() * 0.6)).Unit
			task.delay(time * s / steps, function()
				Earth.crackRun(q, tdir, segLen * (1 + math.random()), el, {
					width = width * 0.6,
					time = time * 0.4,
					cool = o.cool,
					life = o.life,
					depth = 1,
				})
			end)
		end
	end
end

-- `arms` cracks racing out from `center` to `radius` in `time` seconds (evenly spread, a little random).
function Earth.cracksOut(center: Vector3, radius: number, arms: number, el, time: number, opts: any?)
	local turn = math.random() * math.pi * 2
	for i = 1, arms do
		local a = turn + (i / arms) * math.pi * 2 + (math.random() - 0.5) * 0.5
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local len = radius * (0.75 + math.random() * 0.3)
		local o = table.clone(opts or {})
		o.time = time * len / radius
		Earth.crackRun(center + dir * ((opts and opts.start) or 0.6), dir, len, el, o)
	end
end

-- ===== dust =====

local function dustProps(props)
	local p = Kit.flip("DustBurst", {
		Color = ColorSequence.new(Earth.DUST),
		LightEmission = 0,
		LightInfluence = 0, -- self-lit: lit dust vanishes under the world dim and on dark floors
	})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end
Earth.dustProps = dustProps

-- Dust rolling out low along the ground from pos to about `radius`: jets all round (spread over frames).
-- opts: color, jets (default 12), size (start size, default radius * 0.25), life, budget.
function Earth.dustRoll(pos: Vector3, normal: Vector3, radius: number, opts: any?)
	local o = opts or {}
	local jets = o.jets or 12
	local s = o.size or math.clamp(radius * 0.22, 1.2, 4)
	local life = o.life or 1.4
	local props = dustProps({
		Color = ColorSequence.new(o.color or Earth.DUST),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(14, 4),
		Speed = NumberRange.new(radius * 1.6, radius * 2.2),
		Drag = 3.2,
		Acceleration = Vector3.new(0, 0.8, 0),
		Size = Common.nseq({ { 0, s }, { 1, s * 2.6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.08, 0.3 }, { 0.6, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(life * 0.8, life),
	})
	local list = {}
	local turn = math.random() * math.pi * 2
	local lift = pos + normal * 0.6
	for i = 1, jets do
		local a = turn + (i / jets) * math.pi * 2
		local out = Vector3.new(math.cos(a), 0.04, math.sin(a))
		table.insert(list, { at = CFrame.lookAt(lift, lift + out), n = 2 })
	end
	Kit.emitMany(props, list, { lanes = 3, budget = o.budget })
end

-- A dust kick thrown up (the DustBurst sheet has a flat bottom: it sits on the floor).
function Earth.dustColumn(pos: Vector3, normal: Vector3, size: number, opts: any?)
	local o = opts or {}
	local _, att = Common.anchor(CFrame.lookAt(pos + normal * 0.4, pos + normal * 2), 2.2)
	Kit.flipBurst(
		att,
		"DustBurst",
		o.count or 8,
		dustProps({
			Color = ColorSequence.new(o.color or Earth.DUST),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(o.spread or 40, o.spread or 40),
			Speed = NumberRange.new(size * 1.2, size * 2.6),
			Drag = 3,
			Acceleration = Vector3.new(0, 1.2, 0),
			Size = Common.nseq({ { 0, size * 0.8 }, { 1, size * 2.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.08, 0.25 }, { 0.6, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1.1, 1.6),
		}),
		{ budget = o.budget }
	)
end

-- ===== bodies =====

-- Every body (not the caster) within `radius` of center flashes the earth's gold as the shock reaches it.
-- race: seconds the shock takes to reach the edge.
function Earth.struck(center: Vector3, radius: number, caster: Instance?, el, race: number?)
	for _, victim in ipairs(Targets.all()) do
		local vr = Targets.root(victim)
		if victim ~= caster and vr then
			local d = (Vector3.new(vr.Position.X, center.Y, vr.Position.Z) - center).Magnitude
			if d <= radius + 1.5 and math.abs(vr.Position.Y - center.Y) < radius + 4 then
				task.delay(0.02 + (race or 0) * d / math.max(radius, 1), function()
					Kit.hitOverlay(victim, el.Secondary, 0.45)
				end)
			end
		end
	end
end

-- ===== the ground charge (Ground / Feet sources: Rock Pillar, Stone Wall, Burrow) =====

-- While the caster winds up, the ground under their feet answers: molten cracks creep out from under the foot,
-- stones lift off the floor and hang trembling round the legs, dust curls along the ground, gold specks rise
-- out of the cracks, and a small warm light grows on the floor. Release: a small 2-frame star at the foot and the
-- lifted stones drop (or are flung outward). Cancel: the cracks go dark and the stones fall.
-- opts: stones (default 6), reach (crack length, default 3.5), ring (stone ring radius, default 2.4).
-- Returns { stop(cancelled) } for Fx/Charge.luau, or nil without ground.
function Earth.groundCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local g = Earth.ground(root.Position, 8)
	if not g then
		return nil
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(g.position, mine)
	local feet: Vector3 = g.position
	local n: Vector3 = g.normal

	-- molten cracks creeping out from under the foot
	local reach = o.reach or 3.5
	Earth.cracksOut(feet, reach, if budget.lod >= 1 then 4 else 2, el, windUp * 0.8, {
		cool = windUp + 0.5,
		life = windUp + 1.6,
		width = 0.14,
		twigs = 0.2,
		start = 0.3,
	})
	-- stones lifting off the floor
	local mat, col = Earth.rockLook(g)
	local stones = {}
	local count = math.max(2, math.floor((o.stones or 6) * budget.lod))
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + math.random() * 0.5
		local r = (o.ring or 2.4) * (0.7 + math.random() * 0.5)
		local p = Mesh.clone(ROCKS[math.random(1, #ROCKS)], { Material = mat, Color = col })
		if p then
			local s = 0.35 + math.random() * 0.35
			p.Size = p.Size * (s / math.max(p.Size.X, p.Size.Y, p.Size.Z))
			p.CastShadow = true
			local base = feet + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			p.CFrame = CFrame.new(base) * Mesh.randomTurn()
			table.insert(stones, {
				part = p,
				base = base,
				h = 0.8 + math.random() * 1.6,
				delay = math.random() * windUp * 0.4,
				spin = randomUnit() * 2,
			})
		end
	end
	-- dust curling low round the feet, gold specks rising out of the cracks
	local holder = Common.anchor(CFrame.lookAt(feet + n * 0.2, feet + n * 2), windUp + 2)
	holder.Size = Vector3.new(5, 0.2, 5)
	local emitters = {}
	if budget:take("emitters", 2) >= 2 then
		table.insert(
			emitters,
			Common.emitter(
				holder,
				dustProps({
					Rate = 9 * budget.lod,
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(60, 60),
					Speed = NumberRange.new(1, 3),
					Size = Common.nseq({ { 0, 1 }, { 1, 2.8 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.7, 1),
				})
			)
		)
		local specks = Kit.flip("EmberSpecks", {
			Rate = 22 * budget.lod,
			Color = Common.seq(el.Core, el.Secondary, el.Light),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(2, 5),
			Acceleration = Vector3.new(0, 3, 0),
			Lifetime = NumberRange.new(0.5, 0.9),
		})
		if not Kit.hasFlip("EmberSpecks") then
			specks.FlipbookLayout = Enum.ParticleFlipbookLayout.None
			specks.FlipbookMode = nil
		end
		table.insert(emitters, Common.emitter(holder, specks))
	end
	local light = Kit.floorLight(feet, el.Light, 9, 1.4, 0.35, { budget = budget, grow = windUp })
	Common.sound("PillarWarn", feet)
	Common.shake(0.1, windUp, feet, 25)

	local t0 = os.clock()
	local done = false
	Kit.every(function()
		if done then
			return false
		end
		local t = os.clock() - t0
		for _, s in ipairs(stones) do
			if s.part.Parent then
				local k = math.clamp((t - s.delay) / math.max(windUp - s.delay, 0.1), 0, 1)
				local e = 1 - (1 - k) ^ 2
				local shiver = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.06
				s.part.CFrame = CFrame.new(s.base + n * (0.2 + s.h * e) + shiver)
					* s.part.CFrame.Rotation
					* CFrame.Angles(s.spin.X * 0.016, s.spin.Y * 0.016, s.spin.Z * 0.016)
			end
		end
		return t < windUp + 1
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		Kit.popLight(light, cancelled)
		for _, s in ipairs(stones) do
			if s.part.Parent then
				local out = flatUnit(s.part.Position - feet, Vector3.xAxis)
				local vel = if cancelled
					then Vector3.new(0, -2, 0)
					else out * (6 + math.random() * 8) + Vector3.new(0, 10 + math.random() * 10, 0)
				Earth.drop(s.part, vel, { rest = 0.5 + math.random() * 0.4, sink = 0.4 })
			end
		end
		if not cancelled then
			Kit.starFlash(feet + n * 0.6, el.Secondary, 3, 2, { pop = false, streak = false })
			Earth.dustColumn(feet, n, 1.2, { count = 4, spread = 70, budget = budget })
		else
			Common.sound("CastFizzle", feet)
		end
		Common.cleanup(holder, 1.2)
	end
	return handle
end

-- ===== the hand charge (RightHand / RightFist sources: Stone Fist, Spike Line) =====

-- Molten gold gathers in the hand: a glowing ball that swells and trembles, gold specks pulled in, stone chips
-- torn off the floor flying onto the hand. Release: the glow is simply gone (the spell's muzzle takes over).
-- Cancel: sparks drop, chips fall. Returns { stop(cancelled) } for Fx/Charge.luau.
function Earth.handCharge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hand = Common.castPoint(char, data.spell)
	if not root or not hand then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local look = Earth.ground(root.Position, 8)
	local done = false
	local glow = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.3,
		CFrame = CFrame.new(hand),
		Color = el.Secondary,
		Transparency = 0.2,
	})
	local att = Instance.new("Attachment")
	att.Parent = glow
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Rate = 30 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-11, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.16),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Kit.starFlash(hand, el.Secondary, 1.6, 2, { pop = false, streak = false })
	local nextChip = 0
	Kit.every(function(dt: number, t: number)
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell) or hand
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local shiver = randomUnit() * 0.05 * k
		glow.CFrame = CFrame.new(p + shiver)
		glow.Size = Vector3.one * (0.3 + 0.7 * k)
		glow.Color = el.Secondary:Lerp(WHITE, k * 0.6)
		nextChip -= dt
		if nextChip <= 0 and t < windUp * 0.85 then
			nextChip = 0.045 / math.max(lod, 0.5)
			local a = math.random() * math.pi * 2
			local floorY = if look then look.position.Y else p.Y - 3
			local from = Vector3.new(p.X + math.cos(a) * 2.2, floorY + 0.2, p.Z + math.sin(a) * 2.2)
			local flight = 0.14
			Mesh.rock(ROCKS[math.random(1, #ROCKS)], {
				cf = CFrame.new(from) * Mesh.randomTurn(),
				scale = 0.14 + math.random() * 0.1,
				vel = (p - from) / flight,
				spin = Vector3.new(8, 6, 4),
				time = flight,
				hold = 0.9,
			}, look)
		end
		return true
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		pull.Enabled = false
		if cancelled then
			Kit.sparks(glow.Position, 10, { el = el, speed = { 6, 14 }, gravity = 50, life = { 0.2, 0.4 }, lod = lod })
			Earth.debris(glow.Position, Vector3.yAxis, 3, {
				look = look,
				size = { 0.3, 0.5 },
				up = { 2, 6 },
				speed = { 2, 5 },
				rest = 0.4,
			})
			Common.sound("CastFizzle", glow.Position)
		end
		glow:Destroy()
	end
	return handle
end

-- For Fx/Charge.luau: a spell whose own module already draws its whole charge (Earthquake, through Fx/Slam).
Earth.NoCharge = {
	charge = function()
		return nil
	end,
}

-- ===== leftovers =====

-- Sink a part back into the ground (straight down by its own height) after `delay`, over `time`, then remove it.
function Earth.sink(part: BasePart, delay: number, time: number?, depth: number?)
	local dur = time or 0.6
	task.delay(delay, function()
		if not part.Parent then
			return
		end
		local cf0 = part.CFrame
		local down = depth or math.max(part.Size.X, part.Size.Y, part.Size.Z)
		Kit.every(function(_dt: number, t: number)
			if not part.Parent then
				return false
			end
			local k = math.clamp(t / dur, 0, 1)
			part.CFrame = cf0 - Vector3.new(0, down * k * k, 0)
			if k >= 1 then
				part:Destroy()
				return false
			end
			return true
		end)
	end)
end

return Earth
