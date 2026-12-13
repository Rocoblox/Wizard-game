-- Crystal Shock Slam look (Epic wave 2, Frost + Lightning + Slam: "ground pound around you, made of Crystal Shock";
-- Slow, Shock). Server: Forms/Slam.luau with option Crystals (Forms/ShockCrystals.luau, Shape "ring": a moment after
-- the blow a ring of shock crystals punches up round the caster and stands). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Crystal Shock's palette and pieces (Fx/CrystalShockKit.luau), its own
-- shape: the floor freezes in a flash and discharges outward like a struck plate, then a fence of charged quartz
-- stands round the caster. Nothing big and bright stays on the caster: the ring stands Crystals.Ring studs out.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalShockSlam": a hop with both fists raised over the head) frost veins spread in a ring round
--            the feet with little arcs crackling over them, faster and faster, a cold floor light growing.
--   impact   both fists hit: a white disc of frost on the floor, a white + gold star at the feet, a short cold dim
--            (0.15 s, world only), a jagged white electric ring racing out to the edge of the slam with a gold one
--            behind it, forks of lightning running out over the ground, a frost sheet and a dark Lichtenberg burn,
--            ice chips and gold sparks thrown up.
--   ring     ~0.25 s later the crystals punch up in a ring round the caster (the server's Crystals), arcs leaping
--            crystal to crystal round the ring and current running up inside them until they pop one by one.
--   hit      the body flashes electric blue with current crawling over it (once a second at most), ice chips.
--
-- Interface: charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the same
-- handle), impact(data) (Fx/Slam.luau Own), crystals / touch (SpellStep), hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local CSK = require(script.Parent.CrystalShockKit)

local CrystalShockSlam = {}

local WHITE = CSK.WHITE
local ARC = CSK.ARC

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge =====

function CrystalShockSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local inner = CSK.groundCharge(data, wu, {
		points = function()
			local pts = {}
			local a0 = math.random() * math.pi * 2
			for i = 1, 6 do
				local a = a0 + i / 6 * math.pi * 2
				table.insert(pts, feet + Vector3.new(math.cos(a), 0, math.sin(a)) * (2 + math.random() * 1))
			end
			return pts
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		lightRange = 12,
		vein = 3.4,
	})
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
	end
	active[char] = handle
	return handle
end

-- ===== impact =====

function CrystalShockSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: the floor freezes white, a star at the feet, a short cold dim
	Frost.groundFlash(center, n, r * 0.9)
	Kit.starFlash(center + n * 0.8, WHITE, 4, 2, { pop = false })
	Kit.starFlash(center + n * 1, el.Secondary, 7, 3)
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, world = 0.2, tint = el.Light })
	Kit.floorLight(center, el.Light, r * 1.1, 2, 0.7, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("ZapStrike", center)
	Common.sound("ShardImpact", center)
	Common.shake(0.5, 0.3, center, 50)

	-- the discharge racing out over the floor: a white electric ring, a gold one behind it, forks along the ground
	Shock.ring(center + n * 0.12, n, 1.5, r, 0.32, { color = WHITE, rim = ARC, dark = el.Dark })
	task.delay(0.05, function()
		Shock.ring(center + n * 0.1, n, 1, r * 0.8, 0.3, { color = el.Secondary, rim = false, alpha = 0.3 })
	end)
	local forks = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 2
	local a0 = math.random() * math.pi * 2
	for i = 1, forks do
		local a = a0 + i / forks * math.pi * 2 + (math.random() - 0.5) * 0.4
		local out = Frost.outDir(n, a)
		task.delay(0.02 * i, function()
			Shock.fork(
				center + n * 0.2,
				center + out * r * (0.75 + math.random() * 0.2) + n * 0.2,
				0.22,
				ARC,
				0,
				0.14,
				true
			)
		end)
	end
	-- the leftovers: a frost sheet over a dark Lichtenberg burn
	task.delay(0.04, function()
		Frost.frostSheet(center, n, r * 1.5, 3.5, el)
		Shock.burn(center, n, r * 0.9, el, { life = 3.5 })
	end)
	-- +2 frames: chips and gold sparks thrown up, a puff of frost at the feet
	Kit.afterFrames(2, function()
		Frost.puff(center + n * 0.6, 2, 1.4, budget)
		Kit.sparks(
			center + n,
			18,
			{ el = el, core = WHITE, color = el.Secondary, dir = n, spread = 70, gravity = 40, budget = budget }
		)
		local _, att = Common.anchor(CFrame.lookAt(center + n * 0.5, center + n * 2), 1.5)
		Frost.chips(att, budget:take("particles", 24), {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(10, 20),
		})
		Shock.splash(center + n * 1.2, 6, budget, 2)
	end)
end

-- ===== the ring of crystals, a struck body =====

CrystalShockSlam.crystals = CSK.field
CrystalShockSlam.touch = CSK.touch

function CrystalShockSlam.hit(point: Vector3, el, data)
	CSK.hit(point, el, data)
end

return CrystalShockSlam
