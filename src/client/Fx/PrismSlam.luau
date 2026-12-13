-- Prism Slam look (Epic wave 4, Frost + Light + Slam: "ground pound around you, made of Prism"; Slow, Heal).
-- Server: Forms/Slam.luau + option Split (Forms/PrismSplit.luau spokes: a crystal over the slam throws beams out level
-- all round, turning like a lighthouse; SpellStep "spokes" at the start, "spokeHit" for each body a beam hits).
-- Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Prism's palette and recipe (Fx/PrismKit.luau), its own
-- shape: a ring of ice and light bursting over the floor, then a crystal crown of turning beams. Nothing huge and
-- bright stays on the caster: the crystal hangs well over his head and is small; the beams are thin.
--
-- In plain words, phase by phase:
--   charge   (pose "PrismSlam": a hop, both palms raised, then slapped flat on the floor) light gathers in frost at
--            points round the feet, glints rising off them; a thin pale ring marks the reach.
--   impact   a small white star at the feet, a short world dim (0.15 s, world only); a ring of white light races out
--            over the floor to the reach with a frost ring and short ice shards snapping up behind it; glints.
--   crown    a clear crystal (PrismCrystal, real ice) flashes in over the caster's head, light pulled into it.
--   spokes   (the new behaviour) it throws 4 thin beams out level all round (cyan, white, gold...: the fan's colours,
--            faint fringes), turning a quarter turn like a lighthouse; where each meets the ground or a wall a small
--            star and sparks travel along; a body caught in one flashes ice blue with a star. Then the beams thin
--            out and the crystal shatters into chips and lit motes.
--   hit      the body flashes ice blue (once a second), a white star, glints and ice chips.
--
-- Interface: charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the same
-- handle), impact(data) (Fx/Slam.luau Own), spokes / spokeHit (SpellStep), hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local PK = require(script.Parent.PrismKit)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local PrismSlam = {}

local CROWN = 7 -- studs over the floor, the crystal
local CRYSTAL = 2.2 -- studs long

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function PrismSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local inner = PK.groundCharge(data, wu, {
		points = function()
			local pts = {}
			local a0 = math.random() * math.pi * 2
			for i = 1, 6 do
				local a = a0 + i / 6 * math.pi * 2
				table.insert(pts, feet + Vector3.new(math.cos(a), 0, math.sin(a)) * (2.2 + math.random()))
			end
			return pts
		end,
		light = feet + Vector3.new(0, 0.5, 0),
	})
	local ring = g and Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.7 })
	if ring and g then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * spell.Radius, s.Y * 2, s.Z * spell.Radius)
		ring.CFrame = Mesh.up(g.position + g.normal * 0.08, g.normal)
		Common.cleanup(ring, wu + 1)
	end
	local handle = { t0 = os.clock() }
	local done = false
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == handle then
			active[char] = nil
		end
		if inner then
			inner.stop(cancelled)
		end
		if ring then
			Kit.fade(ring, if cancelled then 0.3 else 0.08, { thin = "XZ" })
		end
	end
	active[char] = handle
	return handle
end

-- ===== impact: the ring of ice and light =====

function PrismSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(center, mine)
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end
	Kit.starFlash(center + n * 0.8, PK.WHITE, 4, 2)
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, world = 0.2, tint = el.Light })
	Kit.floorLight(center, el.Light, r * 0.9, 1.6, 0.8, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("ShardImpact", center)
	Common.shake(0.45, 0.3, center, 50)
	-- the ring of white light racing out over the floor, a frost ring behind it
	Radiance.halo(Mesh.up(center + n * 0.15, n), 1.5, r, 0.32, el, { color = PK.WHITE })
	Mesh.play("RingThin", {
		cf = Mesh.up(center + n * 0.1, n),
		scale = Vector3.new(1, 0.6, 1),
		grow = Vector3.new(r * 0.95, 0.3, r * 0.95),
		time = 0.4,
		hold = 0.1,
		color = PK.ICE,
		alpha = { 0.3, 1 },
	})
	-- short ice shards snapping up in rings behind it, frost
	local shards = {}
	for k = 1, 3 do
		local dist = r * (0.3 + 0.3 * k)
		task.delay(0.32 * dist / r, function()
			local count = if budget.lod >= 0.5 then 6 + k * 2 else 4
			for i = 1, count do
				local a = (i / count + k * 0.13) * math.pi * 2 + (math.random() - 0.5) * 0.3
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local g = Ground.find(center + out * dist + n * 3, n, 6)
				if g then
					if i % 2 == 0 then
						local c = PK.crystal(
							Mesh.along(g.position - g.normal * 0.2, (g.normal * 1.8 + out).Unit, a),
							0.9 + math.random() * 0.7,
							0.9
						)
						if c then
							c.shell.Transparency = 1
							c.shell.Parent = nil
							PK.show(c)
							table.insert(shards, c)
						end
					end
				end
			end
			local a = math.random() * math.pi * 2
			Kit.groundMark("frost", center + Vector3.new(math.cos(a), 0, math.sin(a)) * dist, n, 4 + dist * 0.25, {
				el = el,
				life = 2.4,
				budget = budget,
			})
		end)
	end
	Radiance.glints(center + n * 1, 10, el, { budget = budget, speed = { 10, 22 } })
	task.delay(2.4, function()
		Frost.popInOrder(shards, 0.02, el, Kit.budget.new(center, mine))
	end)
end

-- ===== the crown of turning beams (Forms/PrismSplit.luau spokes, SpellStep) =====

-- data: caster, spell, center, from (where the beams run, chest height), angle, turn, time, beams, range
function PrismSlam.spokes(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local from: Vector3 = data.from
	local n: number = data.beams or 4
	local range: number = data.range or 26
	local time: number = data.time or 1.2
	local a0: number = data.angle or 0
	local turn: number = data.turn or math.pi / 2
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(center, mine)
	local top = center + Vector3.new(0, CROWN, 0)
	-- the crystal flashes in over the caster's head, light pulled into it
	local c = PK.crystal(Mesh.along(top - Vector3.yAxis * CRYSTAL * 0.5, Vector3.yAxis, 0), CRYSTAL, 1)
	PK.show(c)
	Kit.starFlash(top, el.Secondary, 3, 2, { pop = false })
	local light = Kit.floorLight(center, el.Light, range * 0.6, 1.2, time + 0.3, { budget = budget })
	-- the beams: from the crystal, sloping down to chest height out where they meet something
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder, table.unpack(Targets.all()) }
	local rays = {}
	for i = 1, n do
		local col = PK.fanColor(i, n)
		rays[i] = PK.ray(top, top, col, { width = 0.24, halo = 3.4, time = time + 0.05, fadeTime = 0.18 })
	end
	Common.sound("BeamFire", top)
	local nextSpark = 0
	Kit.every(function(dt, t)
		if t > time then
			if c and c.part.Parent then
				PK.shatter(top, 5, 0.6, el, budget)
				c.part:Destroy()
			end
			return false
		end
		local k = t / time
		local a = a0 + turn * k
		if c and c.part.Parent then
			c.setBase(Mesh.along(top - Vector3.yAxis * CRYSTAL * 0.5, Vector3.yAxis, a * 2))
		end
		nextSpark -= dt
		local spark = nextSpark <= 0
		if spark then
			nextSpark = 0.08
		end
		for i, ray in ipairs(rays) do
			local b = a + (i - 1) / n * math.pi * 2
			local d = Vector3.new(math.cos(b), 0, math.sin(b))
			local hit = workspace:Raycast(from, d * range, params)
			local e = if hit then hit.Position else from + d * range
			-- a ray grows out over the first 0.1 s
			local grow = math.min(t / 0.1, 1)
			ray.set(top, top:Lerp(e, grow))
			if spark and hit and grow >= 1 then
				PK.strike(e, hit.Normal, PK.fanColor(i, n), budget, 0.55)
			end
		end
		return true
	end)
	if light then
		task.delay(time, function()
			Kit.fade(light, 0.3)
		end)
	end
end

-- data: caster, spell, hits = { { victim, point, beam, outcome } }
function PrismSlam.spokeHit(data)
	for _, h in ipairs(data.hits or {}) do
		if h.point then
			Kit.starFlash(h.point, PK.WHITE, 2.4, 2, { pop = false })
		end
	end
end

-- ===== a struck body =====

function PrismSlam.hit(point: Vector3, el, data)
	PK.hit(point, el, data)
end

return PrismSlam
